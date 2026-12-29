#!/bin/bash
# train.sh : a release staged in one command, which ships when its turn comes.
#
#   train.sh stage TAG BRANCH [--after PREV] [--checks "..."] [--probes "..." | --probes all | --probes none --why "..."]
#                             [--units "..."] [--title "..."] [--accept CHECK "REASON"]... [--web | --full]
#                             [--every-check | --only-checks] [--gate-ok "tests/a.py ..."] [--plan]
#   train.sh status [TAG...]
#   train.sh hold TAG [REASON]          train.sh release TAG
#   train.sh reship TAG [--probes "..."] [--accept CHECK "REASON"]... [CHECK...]
#   train.sh next [--checks "..."] [--title "..."] [--accept CHECK "REASON"]... [--probes "..." [--why "..."]]
#                 [--web | --full] [--past TAG] [--from REF] [--plan] [--quiet]
#
# stage writes TAG's spec in $RELEASE_OUT/TAG.train/, a file each (branch,
# after, checks, probes, units, title), and starts the train detached
# (setsid: a background job dies with the Claude session that began it). It
# logs to $RELEASE_OUT/TAG_train.out. Its checks are those named and every
# one flows_for.py finds for what BRANCH changed, and it says which it
# added. Each file is read only when its step comes, so a unit merged into
# BRANCH meanwhile brings its checks by an edit of TAG.train/checks, until
# the ship begins.
#
# Its probes, with no --probes, are every one tools/suite/headless.txt
# lists in BRANCH's tree (never windowed.txt's or out.txt's), and it says
# how many, and why in TAG.train/probes.why. --probes "a b" names exactly
# those. --probes none runs none, and wants --why "the reason", which the
# log and status say; --probes "" is refused. Staged with --probes "" every
# time, rel-m25x ran no probe, and between v0.15.0 and rel-m256 eight suite
# probes went red on main unseen until desktop016 ran the suite. All 209
# took 19m30s four at a time, beside a battery of about two hours, and
# failed the six headless ones of the eight; those featuremap affected
# reached would have caught three, as its graph followed res:// paths and
# not a class used by its class_name (2026-11-04; it does since claude-core
# e6df180).
#
# The train waits until PREV's ship says brickworks.diy serves it, never on
# PREV's process: what ship.sh does after that touches only the live site.
# It stops if PREV held, failed or never began, and gives up at its deadline
# (TRAIN_WAIT, 6 hours from staging; TAG.train/deadline, editable). Then it
# makes the release worktree from origin/main (release_wt.sh), merges BRANCH
# as the user (merge_unit.sh), refuses a tree left dirty or mid-merge, runs
# check.sh --lists, then the probes and the ship side by side (ship.sh, which
# promotes the very preview its checks passed, and moves main only once
# every probe has passed: $RELEASE_OUT/TAG.probes). Once brickworks.diy
# serves the release it retires the release's worktree, and each unit's
# whose work is all on main. A hold ($RELEASE_OUT/HOLD for all, TAG.hold for
# one) stops it before the merge and again before the probes and the ship,
# until lifted; ship.sh itself stops at it before main moves.
#
# reship ships a release whose train stopped after its ship began, from the
# worktree it kept (with any fix committed there): the checks named, on the
# same preview when only checks or release tools changed since (SHIP_REUSE),
# beside the probes that did not pass (or those --probes names). Its record
# stays the train's, so a release staged after it waits for it to serve:
# shipped by hand, rel-m227 left its train's "stopped" for rel-m228 to stop
# on (2026-10-31).
#
# A check that fails on the preview, beside others and then alone, runs on
# brickworks.diy as it is (ship.sh, TAG_stale.out), and status says whether
# it already fails there: a check gone stale since an earlier release holds
# the one that next names it. --accept CHECK REASON ships past one that
# fails there too, as the same script, never one that passes there; the
# train's log, its status and the release's merge message name it, its two
# failures and the reason. Given at reship, the merge's message is written
# again (the trees as they were), so its preview is made afresh.
#
# The web lane: a release whose app is the one brickworks.diy runs, as
# BRANCH changed no file a web export is made from (live_export.sh app:
# src/, scripts, scenes, assets, project.godot...), ships on the export
# brickworks.diy serves (live_export.sh, kept as each release goes live):
# its merge has no import, it runs no probe, and ship.sh makes its preview
# from that export with this tree's pages and API, then the same checks,
# live database lock, stale check, accept and promotion, and the same
# record for /admin › Site. It is chosen when BRANCH changed no such file,
# none is named with --probes and an export is kept; --web asks for it and
# is refused otherwise, --full never takes it. Its merge is checked again:
# an app file that differs from the export's tree stops it, to be staged
# again with --full. Its tree is never imported, so it never names a check
# that runs the engine from it (preview_checks.sh's ENGINE_CHECKS, together):
# refused when named, left out and said when lean.py adds one, at staging,
# once merged and at a reship. The social desk's train ran all 294 probes and its
# export for a change to web/ and api/ alone, and the lead shipped it by
# hand instead (fastlane, 2026-11-18). --plan says what a stage would run
# and stages nothing.
#
# next stages the release of what origin/pre261 holds that no train carries
# yet, the moment it is merged: the merge runner calls it after each push.
# Its tag is the one after the highest staged, its branch relNNNsrc pinned
# at origin/pre261, --after the newest train, its title the merges' own
# lines, and its checks (--only-checks) the always-three, those named, each
# merged unit's own (the queue's NAME.checks beside its NAME.line), and for
# a unit that named none lean.py's choice for its own merge, when that is
# short (TRAIN_NEXT_LEAN_MAX, 12); a longer one is a file every page loads,
# so it stages nothing and asks for them (exit 4). The newest train still
# waiting for the one before it, its merge not made, takes the newer
# origin/pre261 at its turn instead of a second train (its branch moved,
# its checks and title added to), when its lane can: a web-lane train
# never takes an app file. One stopped after its merge is the lead's to
# reship: next stages nothing past it (exit 3) unless told --past TAG; one
# that stopped before its merge is staged again. --plan says what it would
# do. Between two units merged and their release staged, the lead's hand
# took a median of 46 minutes and up to 16 hours in the week to 12-29 (83
# hours with work merged and no train staged), and units' median from
# queued to live went from 2.9 to 8.5 hours (landing_times.py, landfast).
#
# This replaces the chain scripts the lead wrote by hand for each release,
# rel-m214 to m218, and the promote job beside them that ship.sh now does.
set -u
HERE=${TRAIN_HOME:-$(cd "$(dirname "$0")" && pwd)}
export TRAIN_HOME="$HERE"
R=$(dirname "$(git -C "$HERE" rev-parse --path-format=absolute --git-common-dir)")
RO=$(realpath -m "${RELEASE_OUT:-$R/bench/results/release-out}")
export RELEASE_OUT="$RO"
WT=$R/.claude/worktrees
LIVE=${TRAIN_LIVE:-https://brickworks.diy/app}
SITE=${TRAIN_SITE:-https://brickworks.diy}
POLL=${TRAIN_POLL:-15}

usage() { sed -n '4,11p' "$HERE/train.sh"; exit 2; }

# TAG's train if it is running, by the pid it wrote, and only while that pid
# still runs this train: a pid is reused once its process ends.
runner() {
  local pid
  pid=$(cat "$RO/$1.train/pid" 2>/dev/null) || return 1
  case "$(tr '\0' ' ' 2>/dev/null < "/proc/$pid/cmdline")" in
    *"train.sh run $1 ") echo "$pid" ;;
    *) return 1 ;;
  esac
}

# TAG's train if it runs on, as runner says. One that has written its
# result is only ending: the result is its last write, and its shell exits
# once its work has. This waits for that (a minute at most) rather than
# refuse a restage or a reship: asked the moment the result said stopped,
# a reship was refused, "t-m6's train runs", in rel-m298's ci_gate at load
# 50, and in challengepage's (2026-11-13).
running() {
  local pid n=0
  while pid=$(runner "$1"); do
    [ -e "$RO/$1.train/result" ] && [ "$n" -lt 600 ] || { echo "$pid"; return 0; }
    n=$((n + 1)); sleep 0.1
  done
  return 1
}

# The build brickworks.diy/app names, /b/SHA/: the page itself says which.
serving() { curl -s --max-time 20 "$LIVE" 2>/dev/null | grep -oE '/b/[0-9a-f]{7,40}/' | head -1; }

# A spec file's words, into the array named.
words() { read -r -d '' -a "$1" < "$SPEC/$2" || true; }

# The probes a tools/suite list names, one a line, as check.sh reads it:
# NAME or NAME:ARGS, and from a # to the line's end a comment.
suite_names() { sed -E 's/(^|[[:space:]])#.*//' | awk 'NF { split($1, p, ":"); print p[1] }'; }

# The checks a preview_checks.sh, on stdin, says run the engine from the tree
# they are given (ENGINE_CHECKS): only an imported tree can, and the web
# lane's never is, so it never names one. comments_flow made its models with
# godot so, wrote nothing in rel-m331's tree and died on ENOENT at the ship,
# and reship --accept could not ship past it (2026-11-24).
engine_checks() { sed -n 's/^ENGINE_CHECKS="\([a-z_0-9 ]*\)".*/\1/p' | head -1; }
# The checks every release runs (preview_checks.sh's STANDARD_CHECKS: a
# person's start, nullfn 2026-12-12), added to any list, --only-checks's too.
standard_checks() { sed -n 's/^STANDARD_CHECKS="\([a-z_0-9 ]*\)".*/\1/p' | head -1; }
ENGINE_WHY="it runs the desktop app from the release's tree, which the web lane never imports"

stage() {
  [ $# -ge 2 ] || usage
  local tag=$1 branch=$2 after="" checks="" probes="" named_probes="" said="" units="" title="" accepts="" pid gate_ok=""
  local lane="" plan="" every="" only=""
  shift 2
  case "$tag" in ""|*[!A-Za-z0-9._-]*) echo "train: '$tag' is not a tag"; exit 2 ;; esac
  while [ $# -gt 0 ]; do
    case "$1" in
      --web|--full) [ -z "$lane" ] || [ "$lane" = "${1#--}" ] || { echo "train: --web or --full, not both"; exit 2; }
        lane=${1#--}; shift; continue ;;
      --plan) plan=1; shift; continue ;;
      --every-check) every=1; shift; continue ;;
      # Exactly the checks named, at staging and at the ship: lean.py named 96
      # and 107 for rel-m326's and rel-m327's fixes, and the lead's trim of
      # TAG.train/checks was read again and widened once the merge was made, so
      # the lead stopped each train and ran the proving checks by hand (2026-11-23).
      --only-checks) only=1; shift; continue ;;
    esac
    [ $# -ge 2 ] || { echo "train: $1 wants a value"; exit 2; }
    case "$1" in
      --after) after=$2 ;; --checks) checks=$2 ;; --probes) probes=$2; named_probes=1 ;;
      --why) said=${2//[$'\t\n']/ } ;; --units) units=$2 ;; --title) title=$2 ;; --gate-ok) gate_ok=$2 ;;
      --accept) [ $# -ge 3 ] && [ -n "$3" ] || { echo "train: --accept wants a check and the reason"; exit 2; }
        accepts+="$2"$'\t'"${3//[$'\t\n']/ }"$'\n'; shift ;;
      *) echo "train: no option $1"; exit 2 ;;
    esac
    shift 2
  done
  # No probe runs only when the lead says so, and why: --probes "" said
  # nothing, and every release from v0.15.0 to rel-m256 ran none.
  if [ -n "$named_probes" ] && [ -z "${probes//[[:space:]]/}" ]; then
    echo "train: --probes \"\" names no probe: leave --probes out for every headless one $branch lists, or say --probes none --why \"the reason\""; exit 2
  fi
  local all_probes=""
  [ "$probes" = all ] && { all_probes=1; named_probes=""; probes=""; }
  [ -z "$every" ] || [ -z "$only" ] || { echo "train: --every-check or --only-checks, not both"; exit 2; }
  if [ "$probes" = none ]; then
    [ -n "${said//[[:space:]]/}" ] || { echo "train: --probes none wants --why \"the reason\", which its log says"; exit 2; }
    probes=""; said="none: $said"
  elif [ -n "$said" ]; then
    echo "train: --why is the reason for --probes none"; exit 2
  elif [ -n "$named_probes" ]; then
    said="named at staging"
  fi
  git -C "$R" rev-parse -q --verify "$branch^{commit}" >/dev/null || { echo "train: no branch $branch"; exit 2; }
  # The local branch is what merges. One behind origin's left out a gate fix
  # pushed from another tree, and rel-m335 would have held at the same gate
  # rel-m334 did (2026-11-24). A branch origin has moved past is refused.
  if git -C "$R" rev-parse -q --verify "refs/remotes/origin/$branch" >/dev/null; then
    timeout 120 git -C "$R" fetch -q origin "$branch" 2>/dev/null
    if ! git -C "$R" merge-base --is-ancestor "origin/$branch" "$branch"; then
      echo "train: $branch is behind origin/$branch ($(git -C "$R" rev-parse --short "$branch") vs $(git -C "$R" rev-parse --short "origin/$branch")): fast-forward it first (git -C <its worktree> merge --ff-only origin/$branch)"
      exit 2
    fi
  fi
  # A name the branch has no check or probe for fails the release an hour
  # on, "no such check": share, build and sets held rel-m222, as one held
  # m87 (2026-10-30). Named against the branch's own lists, where it has them.
  local known name unknown=""
  if known=$(git -C "$R" show "$branch:tools/release/preview_checks.sh" 2>/dev/null); then
    known=$(grep -oE '^[[:space:]]*\[[a-z_0-9]+\]=' <<< "$known" | tr -d '[]= \t')
    for name in $checks $(cut -f1 <<< "$accepts"); do grep -qx "$name" <<< "$known" || unknown+=" check $name,"; done
  fi
  if git -C "$R" cat-file -e "$branch:src/dev" 2>/dev/null; then
    for name in $probes; do
      git -C "$R" cat-file -e "$branch:src/dev/$name.gd" 2>/dev/null \
        || git -C "$R" cat-file -e "$branch:src/dev/${name}_probe.gd" 2>/dev/null || unknown+=" probe $name,"
    done
    # A probe tools/suite/out.txt keeps out of runs skips itself here, and a
    # skip fails: together, which wants the relay, held rel-m225 (2026-10-30).
    # The list names a probe without its _probe, which a name may carry:
    # connector_probe passed here and held rel-m252 (2026-11-03).
    out=$(git -C "$R" show "$branch:tools/suite/out.txt" 2>/dev/null)
    for name in $probes; do
      why=$(awk -v n="$name" '$1 == n || $1 "_probe" == n { sub(/^[^#]*# */, ""); print; exit }' <<< "$out")
      hint=""; case $why in *relay*) hint="; tools/relay_probe.sh runs it by hand" ;; esac
      [ -z "$why" ] || unknown+=" runnable probe $name ($why$hint),"
    done
  fi
  [ -z "$unknown" ] || { echo "train: $branch has no${unknown%,}"; exit 2; }
  # The checks its own change reaches against the build brickworks.diy
  # serves, less those proven since on a preview from which nothing reaches
  # them, and the probes the same way (lean.py, the train's own, deciding by
  # the branch's own flows_for.py and feature map). Every check every file
  # named since an older base, and every headless probe, ran 146 checks and
  # 293 probes for rel-m319's 24 units and took 13 hours over 8 attempts
  # (2026-11-23). The lead's list was the only one before flows_for, and
  # rel-m237 changed the words a session hears first without model_view,
  # which pinned them (mcpview, 2026-11-02). Worked out here against main
  # with BRANCH merged, for the plan and the log, and again once it is merged
  # (lean_now), against the build live then.
  local base mb tree out code flows="" added="" told="lean.py" live_sha head_tree lean_probes="" carried_n=0 reached_n=0 probes_by_lean=""
  # origin/main, which the release's tree is made from, not the main
  # checkout's `main`: it lagged at rel-m387 while releases went live by hand
  # (2026-12-09). The build brickworks.diy serves, else origin/main fetched
  # now (live_base.sh), is what the files differ from.
  live_sha=$("$HERE/live_base.sh" "$R") || { echo "train: no commit to compare $branch with (live_base.sh)"; exit 2; }
  live_sha=$(git -C "$R" rev-parse --short "$live_sha")
  base=$(git -C "$R" merge-base "$branch" origin/main) || { echo "train: $branch shares nothing with origin/main"; exit 2; }
  if [ -n "$after" ] && mb=$(git -C "$R" merge-base "$branch" "$after" 2>/dev/null) \
      && git -C "$R" merge-base --is-ancestor "$base" "$mb"; then base=$mb; fi
  head_tree=$(git -C "$R" merge-tree --write-tree origin/main "$branch" 2>/dev/null | head -1)
  local -a files=()
  if [ -n "$head_tree" ]; then
    mapfile -t files < <(git -C "$R" diff --name-only "$live_sha" "$head_tree")
  else
    told="lean.py (origin/main and $branch do not merge cleanly, so the files since $(git -C "$R" rev-parse --short "$base")):"
    head_tree=$branch
    mapfile -t files < <(git -C "$R" diff --name-only "$base...$branch")
  fi
  git -C "$R" cat-file -e "$branch:tools/release/flows_for.py" 2>/dev/null || told="$branch has no flows_for.py:"
  if [ ${#files[@]} -gt 0 ] && [ "${told:0:7}" = lean.py ]; then
    tree=$(mktemp -d) || exit 1
    # shellcheck disable=SC2046  # the paths flows_for and the feature map read that the release has
    git -C "$R" archive "$head_tree" $(git -C "$R" ls-tree --name-only "$head_tree" -- web api src tools/web tools/release tools/deploy.sh tools/suite .claude/skills/verify) \
      | tar -x -C "$tree"
    out=$(python3 "$HERE/lean.py" checks --live "$live_sha" --head "$head_tree" --parents "$(git -C "$R" rev-parse origin/main "$branch" | paste -sd' ')" \
      --tree "$tree" --named "$checks" ${every:+--every} 2>&1); code=$?
    [ "$code" = 0 ] || { rm -rf "$tree"; echo "train: lean.py failed on $branch:"; echo "$out" | tail -3; exit 2; }
    flows=$(sed -n 's/^checks: \([a-z_0-9 ]*\)$/\1/p' <<< "$out")
    reached_n=$(sed -n 's/^reached (\([0-9]*\)).*/\1/p' <<< "$out")
    carried_n=$(grep -c '^carried ' <<< "$out")
    if [ -z "$named_probes" ] && [ -z "$all_probes" ] && git -C "$R" cat-file -e "$branch:tools/suite/headless.txt" 2>/dev/null; then
      lean_probes=$(python3 "$HERE/lean.py" probes --live "$live_sha" --head "$head_tree" --parents "$(git -C "$R" rev-parse origin/main "$branch" | paste -sd' ')" \
        --tree "$tree" 2>&1) || { rm -rf "$tree"; echo "train: lean.py could not choose the probes:"; echo "$lean_probes" | tail -3; exit 2; }
    fi
    rm -rf "$tree"
  fi
  # The lane: web when nothing the export is made from changed, and an
  # export brickworks.diy serves is kept to ship on (live_export.sh).
  local app="" kept="" ex_from="" ex_tag="" why_lane="" merged_tree
  app=$(cd "$R" && bash "$HERE/live_export.sh" app "$base" "$branch" | head -3 | paste -sd' ')
  kept=$(bash "$HERE/live_export.sh" show) && read -r _ ex_from ex_tag <<< "$kept"
  if [ -z "$app" ] && [ -n "$kept" ] && [ -z "$after" ]; then
    # Nothing staged before it: the tree it will ship is main's with BRANCH merged.
    merged_tree=$(git -C "$R" merge-tree --write-tree main "$branch" 2>/dev/null | head -1)
    [ -n "$merged_tree" ] && app=$(cd "$R" && bash "$HERE/live_export.sh" app "$ex_from" "$merged_tree" | head -3 | paste -sd' ')
    [ -z "$app" ] || app="$app (main's, since $ex_tag's export)"
  fi
  if [ "$lane" = full ]; then
    why_lane="full: asked (--full)"
  elif [ -n "$app" ]; then
    [ "$lane" = web ] && { echo "train: not the web lane: app files differ from the export brickworks.diy serves: $app"; exit 2; }
    lane=full; why_lane="full: an app file changed: $app"
  elif [ -z "$kept" ]; then
    [ "$lane" = web ] && { echo "train: not the web lane: no export brickworks.diy serves is kept ($RO/live_web): a release with an export makes one, or live_export.sh keep TAG SHA DIR"; exit 2; }
    lane=full; why_lane="full: no export is kept for the web lane ($RO/live_web)"
  elif [ -n "$named_probes" ] && [ -n "$probes" ]; then
    [ "$lane" = web ] && { echo "train: the web lane runs no probe: its app is the live export's (--probes names some)"; exit 2; }
    lane=full; why_lane="full: --probes named"
  else
    lane=web; why_lane="web: no app file changed; ships on $ex_tag's export (made from ${ex_from:0:9}), no import or probe"
    [ -z "$after" ] || why_lane+=", checked again once $after serves"
    probes=""; named_probes=1; said="none: the web lane, its app the live export's"
  fi
  # With no --probes, the headless probes the branch lists that its change
  # reaches (each whose own source names what it changed, lean.py), less
  # those proven since; every one each night on pre261 (nightly.sh).
  # featuremap affected reaches every probe from any script (each loads
  # src/main.gd, which loads everything), so it is no choice. --probes all is
  # every headless one, as check.sh reads the list: picked by what
  # featuremap affected reached on 11-04, three of the six that went red
  # would have run, as its graph missed a class used by its name (it follows
  # them since claude-core e6df180), and all 209 took about 20 minutes
  # beside a battery of two hours (2026-11-04).
  if [ -z "$named_probes" ] && [ -z "$all_probes" ] && [ -n "$lean_probes" ]; then
    local nheadless
    probes_by_lean=1
    probes=$(sed -n 's/^probes: //p' <<< "$lean_probes")
    nheadless=$(git -C "$R" show "$branch:tools/suite/headless.txt" | suite_names | wc -l)
    said="lean: $(wc -w <<< "$probes") of $nheadless headless reach its change (lean.py), $(grep -c '^carried ' <<< "$lean_probes") carried; every one nightly"
    [ -n "${probes// /}" ] || { probes=""; said="none: its change reaches no headless probe (lean.py); every one nightly"; }
    named_probes=1
  fi
  if [ -z "$named_probes" ]; then
    local list n windowed
    list=$(git -C "$R" show "$branch:tools/suite/headless.txt" 2>/dev/null) \
      || { echo "train: $branch has no tools/suite/headless.txt: name the probes (--probes \"a b\"), or say --probes none --why \"the reason\""; exit 2; }
    probes=$(suite_names <<< "$list" | paste -sd' ')
    n=$(wc -w <<< "$probes")
    windowed=$(git -C "$R" show "$branch:tools/suite/windowed.txt" 2>/dev/null | suite_names | wc -l)
    said="all $n headless${all_probes:+ (--probes all)}"
    [ "$windowed" = 0 ] || said+=" ($windowed windowed left to the suite)"
  fi
  local named_checks=$checks
  [ -z "$only" ] || flows=""
  for name in $flows; do case " $checks " in *" $name "*) ;; *) added+=" $name" ;; esac; done
  local standard
  standard=$(git -C "$R" show "$branch:tools/release/preview_checks.sh" 2>/dev/null | standard_checks)
  for name in $standard; do case " $checks$added " in *" $name "*) ;; *) added+=" $name" ;; esac; done
  local -a named=()
  read -r -a named <<< "$checks$added"
  checks="${named[*]}"
  # On the web lane a check that runs the engine is refused when named, and
  # left out, and said, when lean.py adds it.
  local left_out="" engine=""
  if [ "$lane" = web ]; then
    engine=$(git -C "$R" show "$branch:tools/release/preview_checks.sh" 2>/dev/null | engine_checks)
    for name in $engine; do
      case " $named_checks " in *" $name "*)
        echo "train: the web lane cannot run $name: $ENGINE_WHY. Stage it with --full, or name the checks without it"; exit 2 ;;
      esac
      case " $checks " in *" $name "*)
        left_out+=" $name"; checks=" $checks "; checks=${checks// $name / }; added=" $added "; added=${added// $name / } ;;
      esac
    done
    read -r -a named <<< "$checks"; checks="${named[*]}"
    read -r -a named <<< "$added"; added=${named[*]:+ ${named[*]}}
  fi
  local left_said=""
  [ -z "$left_out" ] || left_said="  left out:$left_out: $ENGINE_WHY (--full runs it)"
  if [ -n "$plan" ]; then
    echo "train: $tag, planned (--plan): nothing staged or run"
    echo "  lane: $why_lane"
    echo "  merges $branch at $(git -C "$R" rev-parse --short "$branch")${after:+ once $after serves}"
    echo "  $told against the build brickworks.diy serves ($live_sha): ${#files[@]} files differ; reaches ${reached_n:-0} checks, ${carried_n:-0} carried by proof since${every:+ (--every-check: none carried)}; adds${added:- no check} to those named"
    [ -z "$after" ] || echo "  (worked out against main with $branch merged; chosen again once $after serves and $branch is merged)"
    echo "  checks: ${checks:-none named} (and site, frames)"
    [ -z "$left_said" ] || echo "$left_said"
    echo "  probes: ${said}${probes:+: $(wc -w <<< "$probes") ($(cut -d' ' -f1-8 <<< "$probes")...)}"
    [ -z "$accepts" ] || echo "  it may ship past $(cut -f1 <<< "${accepts%$'\n'}" | paste -sd' '), should each fail on $SITE too"
    return 0
  fi
  if pid=$(running "$tag"); then
    echo "train: $tag's train runs (pid $pid): edit $RO/$tag.train/, or stop it (kill -- -$pid) first"; exit 1
  fi
  clear_attempt "$tag" "$branch" || exit 1
  SPEC=$RO/$tag.train
  mkdir -p "$SPEC" || exit 1
  rm -f "$SPEC"/{pid,step,result,sha,tip,shipped,reship,probes.staged} "$RO/$tag.probes"
  echo "$branch" > "$SPEC/branch"; echo "$after" > "$SPEC/after"
  echo "$checks" > "$SPEC/checks"; echo "$probes" > "$SPEC/probes"; echo "$units" > "$SPEC/units"
  # What the lead named, kept through lean_now's choice once it is merged,
  # and whether it carries proof over (every: --every-check), and whether
  # the probes were named (lean_now leaves those as they are).
  echo "$gate_ok" > "$SPEC/gate_ok"
  echo "$named_checks" > "$SPEC/named"; echo "${every:+every}${only:+only}" > "$SPEC/lean"; echo "$checks" > "$SPEC/checks.planned"
  if [ -n "$probes_by_lean" ] && [ "${said:0:20}" != "none: the web lane, " ]; then echo lean > "$SPEC/probes.lean"; else echo named > "$SPEC/probes.lean"; fi
  echo "$said" > "$SPEC/probes.why"
  echo "$why_lane" > "$SPEC/lane"
  echo "${title:-$branch}" > "$SPEC/title"
  printf '%s' "$accepts" > "$SPEC/accept"
  echo $(( $(date +%s) + ${TRAIN_WAIT:-21600} )) > "$SPEC/deadline"
  # This is TAG's latest attempt: a result an attempt before left would tell
  # the release staged after it that this one had ended (m178 held on
  # m177's, 2026-10-26). So would what it shipped past and how its failures
  # fared on brickworks.diy.
  rm -f "$RO/$tag.done" "$RO/$tag.gave_up" "$RO/${tag}_accepted" "$RO/${tag}"_stale.{out,asked,build,changed,failing,never} "$RO/${tag}_ab.asked" \
    "$RO/${tag}_export.sha"
  for log in lead train; do
    [ -e "$RO/${tag}_$log.out" ] && mv -f "$RO/${tag}_$log.out" "$RO/${tag}_$log.prev.out"
  done
  # The train runs from a copy: a release fast-forwards the main checkout,
  # this script with it, and bash reads a script as it goes.
  cp "$HERE/train.sh" "$SPEC/train.sh" || exit 1
  # Never with next's lock (fd 9): a train that kept it would hold every next until it ended.
  setsid -f nohup bash "$SPEC/train.sh" run "$tag" > "$RO/${tag}_train.out" 2>&1 < /dev/null 9>&-
  echo "train: $tag staged: ${after:+waits for $after to serve, then }merges $branch and ships"
  echo "  spec $SPEC/ (editable until it ships), log $RO/${tag}_train.out"
  # Each said alone: ${x:-...} is x itself once x is set, which put the
  # checks added after the line that added them (2026-11-04).
  if [ -n "$only" ]; then added="adds none: exactly those named (--only-checks), at the ship too"
  elif [ -n "$added" ]; then added="adds$added to the checks named"; else added="adds no check to those named"; fi
  echo "  $told against the build brickworks.diy serves ($live_sha): ${#files[@]} files differ, ${reached_n:-0} checks reached, ${carried_n:-0} carried; $added"
  echo "  lane: $why_lane"
  [ -z "$left_said" ] || echo "$left_said"
  if [ -n "$named_probes" ] && [ -n "$probes" ]; then echo "  probes: $said: $probes"; else echo "  probes: $said"; fi
  [ -z "$accepts" ] || echo "  it may ship past $(cut -f1 <<< "${accepts%$'\n'}" | paste -sd' '), should each fail on $SITE too"
}

# An attempt before that stopped leaves its worktree, kept for the lead to
# read, and its merge on a branch of TAG's name. Restaging takes both when
# they hold nothing but that merge; rel-m221 was cleared by hand before each
# of its restages (2026-10-30).
clear_attempt() {
  local tag=$1 branch=$2 own
  local ref="refs/heads/$tag"
  git -C "$R" rev-parse -q --verify "$ref" >/dev/null || ref=""
  [ -e "$WT/$tag" ] || [ -n "$ref" ] || return 0
  if [ -e "$WT/$tag" ] && [ -n "$(git -C "$WT/$tag" status --porcelain --untracked-files=no)" ]; then
    echo "train: $WT/$tag has changes of its own: retire it (retire_wt.sh $tag) or stage another tag"; return 1
  fi
  if [ -n "$ref" ]; then
    own=$(git -C "$R" log --oneline --no-merges "$ref" --not "${TRAIN_BASE:-origin/main}" "$branch" | head -3)
    [ -z "$own" ] || { echo "train: a branch $tag has commits $branch lacks:"; echo "$own"; return 1; }
  fi
  if [ -e "$WT/$tag" ]; then
    bash "$HERE/retire_wt.sh" "$tag" >/dev/null || { echo "train: retire_wt.sh kept $WT/$tag"; return 1; }
  fi
  [ -z "$ref" ] || git -C "$R" branch -q -D "$tag" || return 1
  echo "train: cleared $tag's attempt before (its merge alone)"
}

# --- next: the release of what is merged, staged as it merges ---

# What every release next stages runs, whatever it carries: a person's first
# build and both ways to share (12-11: sharesimple found a two-day-old app
# bug no named list had run). personstart (STANDARD_CHECKS), site and frames
# come on top, as on every release.
NEXT_CHECKS=${TRAIN_NEXT_CHECKS:-first_build share_flow sharesimple}
# lean.py's choice for a unit that named no checks is taken only when short:
# site.css alone reaches 106 (rel549src, 2026-12-29), and rel-m513's reship
# of 126 ran 10 hours at load 100 (2026-12-20).
NEXT_LEAN_MAX=${TRAIN_NEXT_LEAN_MAX:-12}
PREFIX=${TRAIN_PREFIX:-rel-m}
MAIN=${TRAIN_BASE:-origin/main}

# TAG's number (rel-m549: 549), or nothing.
tag_n() { local n=${1#"$PREFIX"}; [ "$n" != "$1" ] && [[ "$n" =~ ^[0-9]+$ ]] && echo "$n"; }

# Where TAG's train stands: live; waiting (staged, its merge not made);
# shipping (merged, its ship or a reship under way); "stopped: why" (after
# its merge, the lead's to reship); "unbegun: why" (stopped before it).
train_state() {
  local d=$RO/$1.train res
  res=$(cat "$d/result" 2>/dev/null)
  [ "$res" = live ] && { echo live; return; }
  if runner "$1" >/dev/null; then
    if [ -e "$d/tip" ]; then echo shipping; else echo waiting; fi
    return
  fi
  # Staged this minute: its runner writes its pid as it begins.
  if [ -z "$res" ] && [ ! -e "$d/pid" ] && [ $(( $(date +%s) - $(stat -c %Y "$d/branch" 2>/dev/null || echo 0) )) -lt 60 ]; then
    echo waiting; return
  fi
  res=${res:-its train is not running and wrote no result}
  if [ -e "$d/tip" ]; then echo "stopped: $res"; else echo "unbegun: $res"; fi
}

# The merges FROM holds past BASE and main, oldest first, one a line: "MERGE
# UNIT<tab>SUBJECT". A merge of main back into the branch carries nothing
# main lacks, and is left out.
new_merges() {
  local merge p2 subject
  git -C "$R" log --reverse --first-parent --merges --format='%H %P%x09%s' "$1" "^$2" "^$MAIN" \
    | while IFS=$'\t' read -r merge subject; do
        read -r merge _ p2 <<< "$merge"
        [ -n "${p2:-}" ] || continue
        git -C "$R" merge-base --is-ancestor "$p2" "$MAIN" && continue
        printf '%s %s\t%s\n' "$merge" "$p2" "$subject"
      done
}

# The queue's item for a unit's sha (its NAME.line says NAME|SHA|...), as
# the path without .line.
queue_item() {
  local f sha
  for f in "${TRAIN_QUEUE:-$R/bench/results/lead-2026-11-05/q}"/*.line; do
    [ -e "$f" ] || continue
    IFS='|' read -r _ sha _ < "$f"
    [ ${#sha} -ge 7 ] && [ "${1:0:${#sha}}" = "$sha" ] && { echo "${f%.line}"; return 0; }
  done
  return 1
}

# The checks lean.py finds one merge's own change reaches, against the side it merged into.
lean_merge() {
  local tree out code
  tree=$(mktemp -d) || return 1
  # shellcheck disable=SC2046  # the paths flows_for and the feature map read
  git -C "$R" archive "$1" $(git -C "$R" ls-tree --name-only "$1" -- web api src tools/web tools/release tools/deploy.sh tools/suite .claude/skills/verify) \
    | tar -x -C "$tree"
  out=$(python3 "$HERE/lean.py" checks --live "$(git -C "$R" rev-parse "$1^1")" --head "$1" --tree "$tree" --named "" 2>&1); code=$?
  rm -rf "$tree"
  [ "$code" = 0 ] || { echo "$out" | tail -3 >&2; return 1; }
  sed -n 's/^checks: //p' <<< "$out"
}

# A release's title from its merges' lines: "Merge: " off, joined, the first
# letter raised; past 300 characters the rest are counted.
next_title() {
  local s out="" more=0
  while IFS= read -r s; do
    s=${s#Merge: }; [ -n "$s" ] || continue
    if [ ${#out} -lt 300 ]; then out+="${out:+; }$s"; else more=$((more + 1)); fi
  done
  [ "$more" -eq 0 ] || out+="; and $more more"
  echo "${out^}"
}

# Words, each once, in the order first met.
uniq_words() { tr ' \t' '\n\n' <<< "$*" | awk 'NF && !seen[$0]++' | paste -sd' '; }

# The waiting train TAG takes FROM at its turn: its checks first (more
# checks on what it carries are harmless), then its branch, then its title
# once the move held. 1 when it cannot: the branch is not its own, its lane
# is the web's and an app file changed, or it began its merge meanwhile.
extend() {
  local t=$1 src=$2 old=$3 add=$4 more=$5 d=$RO/$1.train br app n engine tip
  local -a cur=() nam=()
  br=$(cat "$d/branch")
  case "$br" in
    *src) ;;
    *) echo "train: next: $t merges $br, which is not a branch of its own: a train after it"; return 1 ;;
  esac
  if git -C "$R" worktree list --porcelain | grep -qx "branch refs/heads/$br"; then
    echo "train: next: $br is checked out in a worktree: a train after $t"; return 1
  fi
  if (SPEC=$d; web_lane); then
    app=$(cd "$R" && bash "$HERE/live_export.sh" app "$old" "$src" | head -3 | paste -sd' ')
    [ -z "$app" ] || { echo "train: next: $t is on the web lane and an app file changed since ($app): a train after it"; return 1; }
    engine=$(git -C "$R" show "$src:tools/release/preview_checks.sh" 2>/dev/null | engine_checks)
    for n in $add; do
      case " $engine " in *" $n "*) echo "train: next: $t is on the web lane and $n runs the engine: a train after it"; return 1 ;; esac
    done
  fi
  if [ -n "$plan" ]; then
    echo "train: next: $t, waiting for $(cat "$d/after" 2>/dev/null) to serve, would take $from at $(git -C "$R" rev-parse --short "$src") (planned, --plan: nothing changed)"
    echo "  checks it would add: $(uniq_words "$add")"
    echo "  title it would add: $more"
    return 0
  fi
  read -r -a cur < "$d/checks"; read -r -a nam < "$d/named"
  for n in $add; do
    case " ${cur[*]} " in *" $n "*) ;; *) cur+=("$n") ;; esac
    case " ${nam[*]} " in *" $n "*) ;; *) nam+=("$n") ;; esac
  done
  echo "${cur[*]}" > "$d/checks.$$" && mv -f "$d/checks.$$" "$d/checks"
  echo "${nam[*]}" > "$d/named.$$" && mv -f "$d/named.$$" "$d/named"
  git -C "$R" branch -f "$br" "$src" >/dev/null || return 1
  # A train reads its branch and then writes its tip: a moment to let one
  # that read the branch before the move say so.
  sleep "${TRAIN_NEXT_SETTLE:-2}"
  tip=$(cat "$d/tip" 2>/dev/null)
  if [ -n "$tip" ] && [ "$tip" != "$(git -C "$R" rev-parse "$src")" ]; then
    echo "train: next: $t began its merge at ${tip:0:9} as its branch moved: a train after it"; return 1
  fi
  echo "$(cat "$d/title"); $more" > "$d/title.$$" && mv -f "$d/title.$$" "$d/title"
  echo "train: next: $t takes $from at $(git -C "$R" rev-parse --short "$src") at its turn, no second train"
  echo "  checks: $(cat "$d/checks") (and site, frames)"
  echo "  title: $(cat "$d/title")"
  return 0
}

next() {
  local from=${TRAIN_SOURCE:-origin/pre261} asked="" title="" past="" plan="" quiet="" pass=()
  while [ $# -gt 0 ]; do
    case "$1" in
      --plan) plan=1; shift; continue ;;
      --quiet) quiet=1; shift; continue ;;
      --web|--full) pass+=("$1"); shift; continue ;;
    esac
    [ $# -ge 2 ] || { echo "train: $1 wants a value"; exit 2; }
    case "$1" in
      --from) from=$2 ;; --checks) asked=$2 ;; --title) title=$2 ;; --past) past=$2 ;;
      --probes|--why) pass+=("$1" "$2") ;;
      --accept) [ $# -ge 3 ] && [ -n "$3" ] || { echo "train: --accept wants a check and the reason"; exit 2; }
        pass+=("$1" "$2" "$3"); shift ;;
      *) echo "train: no option $1"; exit 2 ;;
    esac
    shift 2
  done
  mkdir -p "$RO" || exit 1
  # One at a time: the merge runner's and the lead's would take one tag.
  exec 9>> "$RO/next.lock"
  flock -w 900 9 || { echo "train: next: another next holds $RO/next.lock"; exit 1; }
  timeout 120 git -C "$R" fetch -q origin 2>/dev/null
  local src
  src=$(git -C "$R" rev-parse -q --verify "$from^{commit}") || { echo "train: next: no $from"; exit 2; }

  # The newest train and the highest tag a train or a branch has had.
  local f n top=0 high=0 newest="" st="" after="" base=$MAIN restage=""
  for f in "$RO/$PREFIX"*.train "$RO/$PREFIX"*_train.out; do
    n=$(basename "$f"); n=${n%.train}; n=${n%_train.out}
    n=$(tag_n "$n") || continue
    [ "$n" -gt "$high" ] && high=$n
    case "$f" in *.train) [ "$n" -gt "$top" ] && top=$n ;; esac
  done
  for f in $(git -C "$R" for-each-ref --format='%(refname:short)' "refs/heads/$PREFIX*"); do
    n=$(tag_n "$f") && [ "$n" -gt "$high" ] && high=$n
  done
  if [ "$top" -gt 0 ]; then newest=$PREFIX$top; st=$(train_state "$newest"); fi
  local live_before=""
  # The last release live before N, and its tip, for a train past N.
  past_of() {
    local k
    for (( k = $1 - 1; k > 0; k-- )); do
      [ "$(cat "$RO/$PREFIX$k.train/result" 2>/dev/null)" = live ] && { echo "$PREFIX$k"; return; }
    done
  }
  case "$st" in
    "") ;;
    live|shipping) after=$newest; base=$(cat "$RO/$newest.train/tip") ;;
    waiting) after=$newest; base=$(git -C "$R" rev-parse -q --verify "$(cat "$RO/$newest.train/branch")^{commit}") \
               || base=$MAIN ;;
    stopped:*|unbegun:*)
      if [ -n "$past" ] && [ "$past" = "$newest" ]; then
        live_before=$(past_of "$top"); after=$live_before
        [ -z "$live_before" ] || base=$(cat "$RO/$live_before.train/tip")
      elif [ "$past" != "" ]; then
        echo "train: next: --past names $past, but the newest train is $newest"; exit 2
      elif [ "${st%%:*}" = stopped ]; then
        echo "train: next: $newest ended after its merge (${st#stopped: }); nothing staged past it: reship it (train.sh reship $newest), or give it up (train.sh next --past $newest)"
        exit 3
      else
        # Stopped before its merge: staged again, after the train it was staged after, unless that one stopped.
        after=$(cat "$RO/$newest.train/after" 2>/dev/null)
        if [ -n "$after" ]; then
          local was; was=$(SPEC=$RO/$newest.train; prev_state "$after")
          case "$was" in failed:*)
            echo "train: next: $newest stopped before its merge (${st#unbegun: }) and $after ${was#failed: }: reship $after, or give it up (train.sh next --past $newest)"
            exit 3 ;;
          esac
          [ -e "$RO/$after.train/tip" ] && base=$(cat "$RO/$after.train/tip")
        fi
        restage=$newest
      fi ;;
  esac

  # What it would carry: the merges past base, and commits made on the branch itself.
  local merges direct
  merges=$(new_merges "$src" "$base")
  direct=$(git -C "$R" log --first-parent --no-merges --format=%s "$src" "^$base" "^$MAIN")
  if [ -z "$merges" ] && [ -z "$direct" ]; then
    [ -n "$quiet" ] || echo "train: next: nothing to release: ${newest:-main} carries $from ($(git -C "$R" rev-parse --short "$src"))"
    exit 0
  fi

  # The checks: the always-three, those named, and each unit's own.
  local checks="$NEXT_CHECKS $asked" mu m u s item who c over="" units=""
  while IFS=$'\t' read -r mu s; do
    [ -n "$mu" ] || continue
    read -r m u <<< "$mu"
    item=$(queue_item "$u") || item=""
    who=${item##*/}; who=${who:-${u:0:9}}
    units+=" $who"
    if [ -n "$item" ] && [ -s "$item.checks" ]; then
      checks+=" $(tr '\n' ' ' < "$item.checks")"
    elif [ -z "$asked" ]; then
      c=$(lean_merge "$m") || { echo "train: next: lean.py could not choose $who's checks (${m:0:9})"; exit 2; }
      if [ "$(wc -w <<< "$c")" -gt "$NEXT_LEAN_MAX" ]; then over+=" $who ($(wc -w <<< "$c"))"; else checks+=" $c"; fi
    fi
  done <<< "$merges"
  if [ -n "$over" ]; then
    echo "train: next: lean.py reaches more than $NEXT_LEAN_MAX checks for$over and none are named: name those that drive the change (the queue's NAME.checks beside NAME.line, or train.sh next --checks \"...\"); nothing staged"
    exit 4
  fi
  checks=$(uniq_words "$checks")
  local said
  said=$(cut -f2 <<< "$merges" | next_title)
  [ -n "$said" ] || said=$(next_title <<< "$direct")

  if [ "$st" = waiting ] && [ ${#pass[@]} -eq 0 ] && [ -z "$title" ]; then
    extend "$newest" "$src" "$base" "$checks" "${said,}" && exit 0
  fi
  local tag br
  if [ -n "$restage" ]; then tag=$restage; else tag=$PREFIX$((high + 1)); fi
  br="${PREFIX%-m}$(tag_n "$tag")src"
  title=${title:-$said}
  echo "train: next: $tag carries$units$( [ -z "$direct" ] || echo " and $(wc -l <<< "$direct") commit(s) of $from's own") (${from} at $(git -C "$R" rev-parse --short "$src"))${after:+, after $after}${restage:+, staged again (it stopped before its merge)}"
  if [ -n "$plan" ]; then
    stage "$tag" "$src" ${after:+--after "$after"} --only-checks --checks "$checks" --title "$title" "${pass[@]}" --plan
    return
  fi
  git -C "$R" branch -f "$br" "$src" >/dev/null || exit 1
  stage "$tag" "$br" ${after:+--after "$after"} --only-checks --checks "$checks" --title "$title" "${pass[@]}"
}

hold() {
  [ $# -ge 1 ] || usage
  local tag=$1; shift
  echo "${*:-held by hand}, $(date -u +%FT%H:%MZ)" > "$RO/$tag.hold"
  echo "train: $tag held: its train waits before its merge or its ship, and a ship under way stops before main moves"
}

release() {
  [ $# -eq 1 ] || usage
  rm -f "$RO/$1.hold"
  echo "train: $1 released"
  [ -e "$RO/HOLD" ] && echo "train: but $RO/HOLD still holds every release ($(cat "$RO/HOLD"))"
  return 0
}

reship() {
  [ $# -ge 1 ] || usage
  local tag=$1 probes="" asked="" checks=() named=() pid res f n code fails accepts="" why there
  shift
  local SPEC=$RO/$tag.train
  while [ $# -gt 0 ]; do
    case "$1" in
      --probes) [ $# -ge 2 ] || { echo "train: --probes wants a value"; exit 2; }
        probes=$2; asked=1; shift 2 ;;
      --accept) [ $# -ge 3 ] && [ -n "$3" ] || { echo "train: --accept wants a check and the reason"; exit 2; }
        accepts+="$2"$'\t'"${3//[$'\t\n']/ }"$'\n'; shift 3 ;;
      -*) echo "train: no option $1"; exit 2 ;;
      *) checks+=("$1"); shift ;;
    esac
  done
  [ -d "$SPEC" ] || { echo "train: $tag was never staged"; exit 2; }
  if pid=$(running "$tag"); then echo "train: $tag's train runs (pid $pid)"; exit 1; fi
  res=$(cat "$SPEC/result" 2>/dev/null)
  [ "$res" = live ] && { echo "train: $tag is live"; exit 1; }
  # Stopped before its ship, it has no build to reuse and maybe no merge.
  [ -e "$SPEC/shipped" ] && [ -d "$WT/$tag" ] \
    || { echo "train: $tag stopped before its ship (${res:-no result}): stage it again"; exit 1; }
  # On the web lane never a check that runs the engine (stage): refused
  # named here, and left out, said, where lean.py would add it below.
  local engine=""
  if web_lane; then
    engine=$(engine_checks 2>/dev/null < "$WT/$tag/tools/release/preview_checks.sh")
    for n in "${checks[@]}"; do
      case " $engine " in *" $n "*)
        echo "train: the web lane cannot run $n: $ENGINE_WHY. Stage it again with --full, or reship without it"; exit 2 ;;
      esac
    done
  fi
  # Shipped past only where it fails on brickworks.diy too, as the same
  # script: one that passes there is this release's own to fix. progress
  # failed on rel-m249's preview and worse on brickworks.diy, untouched by
  # it, and the lead could ship past it only by naming another check
  # (2026-11-02).
  while IFS=$'\t' read -r n why; do
    [ -n "$n" ] || continue
    passed_here "$tag" "$n" && { echo "train: $n passed on $tag's preview: there is nothing to ship past"; exit 1; }
    fails_there "$tag" "$n" && continue
    # One that cannot run there (ship.sh's TAG_stale.never) is the lead's
    # judgement alone.
    grep -qx "$n" "$RO/${tag}_stale.never" 2>/dev/null && continue
    f=$(grep -m1 "^$n exit=" "$RO/${tag}_stale.out" 2>/dev/null | cut -c1-140)
    line_passed "$f" && f="PASSED $f"
    case "$f" in
      "PASSED "*) echo "train: $n passes on $SITE (${f#PASSED }): its failure is $tag's, not one to ship past" ;;
      "") echo "train: $n has no run on $SITE: it did not fail on $tag's preview, or its run there has not ended" ;;
      *) if grep -qx "$n" "$RO/${tag}_stale.changed" 2>/dev/null; then
           echo "train: $n's script changed since the build $SITE serves, so its failure there is not the same check's ($f)"
         else echo "train: $n did not run on $SITE ($f)"; fi ;;
    esac
    exit 1
  done <<< "$accepts"
  if [ -n "$accepts" ]; then
    W=$WT/$tag; TIP=$(cat "$SPEC/tip")
    [ -z "$(git -C "$W" status --porcelain --untracked-files=no)" ] || { echo "train: $W has changes not committed"; exit 1; }
    while IFS=$'\t' read -r n why; do
      [ -n "$n" ] || continue
      grep -v "^$n"$'\t' "$SPEC/accept" > "$SPEC/accept.$$" 2>/dev/null; mv -f "$SPEC/accept.$$" "$SPEC/accept"
      printf '%s\t%s\n' "$n" "$why" >> "$SPEC/accept"
      grep -q "^$n: " "$RO/${tag}_accepted" 2>/dev/null && continue
      there=$(grep -m1 "^$n exit=" "$RO/${tag}_stale.out" 2>/dev/null | cut -c1-200)
      grep -qx "$n" "$RO/${tag}_stale.never" 2>/dev/null && there="never run (the lead judged it)"
      printf '%s: %s\n  here: %s\n  there: %s\n' "$n" "$why" "$(failed_here "$tag" "$n" | cut -c1-200)" \
        "$there" >> "$RO/${tag}_accepted"
    done <<< "$accepts"
    remerge || { echo "train: could not write $W's merge message again"; exit 1; }
    echo "train: $tag's merge now says: $(git -C "$W" log -1 --format=%B "$(merge_of)" | sed -n '3,$p' | paste -sd' ')"
  fi
  # By default the checks that did not pass in the attempt before: each it
  # asked for (a reship's, or as staged) with no pass in its battery or
  # alone after it, and none it ships past. Named none, rel-m242's reship
  # ran site and frames alone, and would have shipped past the check that
  # held it (2026-11-01).
  # With proof of the attempt before (ship.sh writes it, lean.py reads it),
  # what the fix since reaches is run again too, and what it does not and
  # passed is not: the lead named flows_for on each fix by hand
  # (reship-only-what-changed, 2026-11-16).
  # Staged --only-checks, exactly those named at the reship too: lean.py
  # added the 112 others its change reaches to rel-m513's reship, which ran
  # 126 checks for 10 hours on a box at load 100 (2026-12-20).
  local lean_out="" live only=""
  [ "$(cat "$SPEC/lean" 2>/dev/null)" = only ] && only=1
  if [ ${#checks[@]} -eq 0 ] && [ -z "$only" ] && ls "$RO/proofs/checks/$tag".* >/dev/null 2>&1; then
    live=$("$HERE/live_base.sh" "$R")
    words named named
    local left=()
    for n in "${named[@]}"; do passed_here "$tag" "$n" || left+=("$n"); done
    lean_out=$(python3 "$HERE/lean.py" checks --live "$live" --head "$(git -C "$WT/$tag" rev-parse HEAD)" --tree "$WT/$tag" \
      --named "${left[*]}" 2>&1) || { echo "$lean_out" | tail -3; echo "train: lean.py could not choose the checks"; exit 1; }
    for n in $(sed -n 's/^checks: //p' <<< "$lean_out"); do
      grep -q "^$n: " "$RO/${tag}_accepted" 2>/dev/null || checks+=("$n")
    done
    echo "train: lean.py: $(sed -n 's/^reached (\([0-9]*\)).*/\1/p' <<< "$lean_out") reached, $(grep -c '^carried ' <<< "$lean_out") carried by what passed before"
  fi
  if [ ${#checks[@]} -eq 0 ] && [ -z "$lean_out" ]; then
    f=checks; [ -s "$SPEC/reship" ] && [ -z "$only" ] && f=reship
    words named "$f"
    for n in "${named[@]}"; do
      passed_here "$tag" "$n" || grep -q "^$n: " "$RO/${tag}_accepted" 2>/dev/null || checks+=("$n")
    done
  fi
  # And the probes that did not pass: each named whose answer is missing
  # or failed.
  if [ -z "$asked" ]; then
    words named probes
    for n in "${named[@]}"; do
      f=$RO/${tag}_probe_$n.exit
      if [ -e "$f" ] && [ "$f" -nt "$SPEC/shipped" ] && read -r code fails < "$f" && probe_ok "$code" "$fails"; then
        continue
      fi
      probes+=" $n"
    done
    probes=${probes# }
  fi
  if [ -n "$engine" ]; then
    local runs=()
    for n in "${checks[@]}"; do
      case " $engine " in *" $n "*) echo "train: leaves out $n: $ENGINE_WHY (--full runs it)" ;; *) runs+=("$n") ;; esac
    done
    checks=("${runs[@]}")
  fi
  echo "${checks[*]}" > "$SPEC/reship"
  [ -e "$SPEC/probes.staged" ] || cp "$SPEC/probes" "$SPEC/probes.staged"
  echo "$probes" > "$SPEC/probes"
  # Why these, as the log and status say: not why those staged were.
  if [ -n "$asked" ] && [ -n "$probes" ]; then echo "named at reship" > "$SPEC/probes.why"
  elif [ -n "$asked" ]; then echo "none named at reship" > "$SPEC/probes.why"
  elif [ -n "$probes" ]; then echo "those that did not pass before" > "$SPEC/probes.why"
  elif [ ${#named[@]} -gt 0 ]; then echo "each passed before" > "$SPEC/probes.why"; fi
  # No pid and no result, as staged: a release staged after it waits.
  rm -f "$SPEC"/{pid,step,result} "$RO/$tag.done" "$RO/$tag.gave_up" "$RO/$tag.probes"
  for f in lead train; do
    [ -e "$RO/${tag}_$f.out" ] && mv -f "$RO/${tag}_$f.out" "$RO/${tag}_$f.prev.out"
  done
  cp "$HERE/train.sh" "$SPEC/train.sh" || exit 1
  setsid -f nohup bash "$SPEC/train.sh" run "$tag" > "$RO/${tag}_train.out" 2>&1 < /dev/null
  echo "train: $tag reships from $WT/$tag: ${checks[*]:-no checks} (and site, frames), probes: ${probes:- none}"
  echo "  log $RO/${tag}_train.out"
}

# line_passed and line_ran: how a battery's line is read, as preview_lib.sh's
# of the same names (this script runs a frozen copy of itself, so it keeps its
# own; tests/test_failopen3.py holds the copies to one answer). Passed: exit
# 0, no FAIL counted, and a line of its own printed (not said=0). Ran: a
# verdict either way, not 75, 125 or 127 (never begun) nor said=0 at exit 0.
line_passed() {
  local head=" ${1%% :: *} "
  case "$head" in *" exit=0 "*) ;; *) return 1 ;; esac
  case "$head" in *" fails="[!0]*|*" fails=0"[0-9]*|*" said=0 "*) return 1 ;; esac
  return 0
}
line_ran() {
  local head=" ${1%% :: *} "
  [ -n "$1" ] || return 1
  case "$head" in *" exit=75 "*|*" exit=125 "*|*" exit=127 "*) return 1 ;; esac
  case "$head" in *" exit=0 "*" said=0 "*) return 1 ;; esac
  return 0
}

# Whether CHECK passed on TAG's preview, in its battery or alone after it:
# exit 0, no FAIL counted, a line of its own printed (line_passed, written out
# here whole so the function stands alone). " exit=0 " alone took "io exit=0
# fails=2" for a pass, and the reship left that check out (forev2 G5, 12-01).
passed_here() {
  local f line head
  for f in "$RO/${1}_pv.out" "$RO/${1}_alone_$2.out"; do
    [ "$f" = "$RO/${1}_pv.out" ] || [ "$f" -nt "$RO/${1}_pv.out" ] || continue
    line=$(grep -m1 "^$2 exit=" "$f" 2>/dev/null); head=" ${line%% :: *} "
    case "$head" in *" exit=0 "*) ;; *) continue ;; esac
    case "$head" in *" fails="[!0]*|*" fails=0"[0-9]*|*" said=0 "*) continue ;; esac
    return 0
  done
  return 1
}

# Whether CHECK ran on brickworks.diy after TAG's preview and failed there,
# as the script live's build has (ship.sh's TAG_stale.failing). A train
# staged before ran every check there at its staging: TAG_stale.out, read
# by the same rule: ran to a verdict there, and not passed.
fails_there() {
  [ -e "$RO/${1}_stale.failing" ] && { grep -qx "$2" "$RO/${1}_stale.failing"; return; }
  local line
  line=$(grep -m1 "^$2 exit=" "$RO/${1}_stale.out" 2>/dev/null)
  line_ran "$line" && ! line_passed "$line" || return 1
  ! grep -qx "$2" "$RO/${1}_stale.changed" 2>/dev/null
}

# CHECK's last line on TAG's preview: alone, or in its battery.
failed_here() {
  if [ "$RO/${1}_alone_$2.out" -nt "$RO/${1}_pv.out" ]; then grep -m1 "^$2 exit=" "$RO/${1}_alone_$2.out"
  else grep -m1 "^$2 exit=" "$RO/${1}_pv.out"; fi
}

# The release's merge message: its title, and each check it ships past
# where that fails on brickworks.diy too, with the lead's reason.
merge_message() {
  local n why
  echo "Merge: $(cat "$SPEC/title")"
  [ -s "$SPEC/accept" ] || return 0
  echo
  # One that cannot run there (ship.sh's TAG_stale.never) was never seen failing there: it is the lead's
  # judgement alone, and its line says so (rel-m532's devicewalk read "fails on brickworks.diy too").
  while IFS=$'\t' read -r n why; do
    if grep -qx "$n" "$RO/$(basename "$SPEC" .train)_stale.never" 2>/dev/null; then
      echo "Ships past $n, which cannot run on brickworks.diy, as the lead judged: $why"
    else
      echo "Ships past $n where it fails on brickworks.diy too: $why"
    fi
  done < "$SPEC/accept"
}

# The commit in W that merged BRANCH's tip.
merge_of() { git -C "$W" log --first-parent --format='%H %P' HEAD | awk -v t="$TIP" '$3 == t {print $1; exit}'; }

# W's commits from its merge to HEAD made again, each with its tree,
# author and other parents, the merge with merge_message's words. The trees
# are the same, the commit is not: its preview is made afresh, as the build
# brickworks.diy serves names the commit main is at.
remerge() {
  local merge c new
  merge=$(merge_of); [ -n "$merge" ] || return 1
  new=$(again "$merge" "$(merge_message)") || return 1
  for c in $(git -C "$W" rev-list --reverse --first-parent "$merge..HEAD"); do
    new=$(again "$c" "$(git -C "$W" log -1 --format=%B "$c")" "$new") || return 1
  done
  git -C "$W" reset -q --soft "$new"
}

# again COMMIT MESSAGE [PARENT]: COMMIT made again with MESSAGE, PARENT its first parent.
again() {
  local p first=${3:-} args=()
  for p in $(git -C "$W" rev-parse "$1^@"); do args+=(-p "${first:-$p}"); first=""; done
  GIT_AUTHOR_NAME=$(git -C "$W" log -1 --format=%an "$1") GIT_AUTHOR_EMAIL=$(git -C "$W" log -1 --format=%ae "$1") \
    GIT_AUTHOR_DATE=$(git -C "$W" log -1 --format=%aD "$1") \
    git -C "$W" -c user.name=Xaxis -c "user.email=$(bash "$HERE/author.sh")" commit-tree "$1^{tree}" "${args[@]}" -m "$2"
}

# --- the train itself (stage starts it as `run TAG`) ---

# Whether TAG ships in the web lane, as staged (TAG.train/lane).
web_lane() { case "$(cat "$SPEC/lane" 2>/dev/null)" in web:*) return 0 ;; esac; return 1; }

say() { echo "$(date -u +%H:%M:%SZ) $TAG: $*"; }

# The step it is on, in TAG.train/step (status reads it), said once. The
# work takes none once the shell that waits for it is gone (killed outright,
# its pid alone): the train is not running, as status and a train behind say.
step() {
  kill -0 "$$" 2>/dev/null || exit 1
  [ "$(cut -d' ' -f2- "$SPEC/step" 2>/dev/null)" = "$*" ] && return
  echo "$(date -u +%H:%MZ) $*" > "$SPEC/step"; say "$*"
}

past_deadline() { [ "$(date +%s)" -gt "$(cat "$SPEC/deadline" 2>/dev/null || echo 0)" ]; }

# The end, in TAG.train/result. Before the ship begins, TAG.gave_up too, as
# ship_after.sh writes: ship.sh writes TAG.done once it has begun.
finish() {
  # TAG.gave_up before the result, each written whole, and prev_state reads
  # the result first.
  if ! [ -e "$SPEC/shipped" ] && [ "$1" != live ]; then
    echo "$1" > "$RO/$TAG.gave_up.$$" && mv "$RO/$TAG.gave_up.$$" "$RO/$TAG.gave_up"
  fi
  # The result last: once it is there the train writes nothing more, and
  # only its shell's exit is to come (running, above).
  step "${1}"
  echo "$1" > "$SPEC/result.$$" && mv "$SPEC/result.$$" "$SPEC/result"
  [ "$1" = live ] && exit 0
  exit 1
}
stop() { finish "stopped: $*"; }

# Where PREV stands: "live", "failed: why", or nothing while it is to come.
# Its result is read first: ship.sh's TAG.done and the train's TAG.gave_up
# are written before it, so a result read finds them too. Read after
# gave_up, a train behind that looked at gave_up just before the two were
# written took the result alone, "t-m7's train ended" where it says "never
# shipped" (a ci_gate at load 22, 2026-10-30; 25 of 400 in a loop of the
# two writes against the reads, 2026-11-03).
prev_state() {
  local p=$1 code res
  res=$(cat "$RO/$p.train/result" 2>/dev/null)
  grep -q '^SHIP: deploy: brickworks.diy serves' "$RO/${p}_lead.out" 2>/dev/null && { echo live; return; }
  code=$(cat "$RO/$p.done" 2>/dev/null)
  [ "$code" = 0 ] && { echo live; return; }
  [ -n "$code" ] && { echo "failed: $p's ship ended exit $code, and brickworks.diy never served it"; return; }
  [ -e "$RO/$p.gave_up" ] && { echo "failed: $p never shipped: $(cat "$RO/$p.gave_up")"; return; }
  [ -d "$RO/$p.train" ] || return
  [ -n "$res" ] && { echo "failed: $p's train ended: $res"; return; }
  # A train killed, or lost with the machine, writes no result.
  [ -e "$RO/$p.train/pid" ] && ! runner "$p" >/dev/null && [ ! -e "$RO/$p.train/result" ] \
    && echo "failed: $p's train is not running and wrote no result"
}

# Waits while a hold is set, before $1 (the merge, the ship).
unheld() {
  local h
  while :; do
    h=""
    for f in "$RO/HOLD" "$RO/$TAG.hold"; do [ -e "$f" ] && h="$f: $(cat "$f")" && break; done
    [ -z "$h" ] && return
    past_deadline && stop "held before $1 at its deadline ($h)"
    step "held before $1 by $h"
    sleep "$POLL"
  done
}

# Never ships a half-merged tree: a held merge_unit once left a unit's files
# staged in rel-m214. The sha is the one ship.sh and the deploy will name.
tree_ok() {
  local dirty
  git -C "$W" rev-parse -q --verify MERGE_HEAD >/dev/null && stop "$W is mid-merge"
  [ -e "$(git -C "$W" rev-parse --git-dir)/merging" ] && stop "a merge in $W is still running its gates"
  dirty=$(git -C "$W" status --porcelain --untracked-files=no)
  [ -z "$dirty" ] || { echo "$dirty" | head -5; stop "$W has uncommitted changes"; }
  git -C "$W" merge-base --is-ancestor "$TIP" HEAD || stop "$BRANCH at ${TIP:0:8} is not merged in $W"
  git -C "$W" rev-parse --short HEAD > "$SPEC/sha"
}

# The release's worktree, and each unit's whose work is all on main. A unit
# still working past what shipped keeps its worktree: site357 went on to
# pagination after its pages were merged into rel-m215 (2026-10-30), and a
# retire between two of its commands would take files it had not added.
retire() {
  local w d head extra
  cd "$R" || return
  bash "$HERE/retire_wt.sh" "$TAG" 2>&1 | tail -1
  words units units
  for w in "${units[@]}"; do
    d=$WT/$w
    head=$(git -C "$d" rev-parse HEAD 2>/dev/null) || { say "unit $w: no worktree"; continue; }
    git -C "$R" merge-base --is-ancestor "$head" main || { say "kept $w: it has work main lacks"; continue; }
    extra=$(git -C "$d" ls-files --others --exclude-standard | grep -vE '\.(uid|import)$' | head -3 | paste -sd' ')
    [ -z "$extra" ] || { say "kept $w: files git does not track ($extra)"; continue; }
    git -C "$R" worktree unlock "$d" 2>/dev/null
    bash "$HERE/retire_wt.sh" "$w" 2>&1 | tail -1
  done
}

# One probe in the release's tree, its log and "exit FAILs" in release-out.
probe_one() {
  local log="$RO/${TAG}_probe_$1.log" code
  # An answer left by an attempt before is never read as this one's.
  rm -f "$RO/${TAG}_probe_$1.exit"
  # As tools/suite lists it: open_menu_reach run bare held rel-m234.
  (cd "$W" && PROBE_LISTED=1 bash tools/probe.sh "$1") > "$log" 2>&1
  code=$?
  # A run that failed is one FAIL at the least (never ran to its end, a
  # script error, a full disk): "exit=1 FAIL=0" was read as 0 FAIL (12-07).
  local fails; fails=$(grep -cE '^\s*FAIL' "$log")
  [ "$code" = 0 ] || [ "$fails" -gt 0 ] || fails=1
  echo "$code $fails" > "$RO/${TAG}_probe_$1.exit"
}

# A probe's answer: "CODE FAILS", or "none 1" when its run wrote none (killed
# before its end): a missing answer is a FAIL, never "FAIL=0". Read into the
# caller's code and fails, never left at the probe before's: a read of a
# missing file kept them, and a probe that never answered passed as the one
# before it had.
probe_read() {
  code=none fails=1
  read -r code fails 2>/dev/null < "$RO/${TAG}_probe_$1.exit" || { code=none fails=1; }
}

# What a probe's exit was, in words: never ran (no slot, killed, no answer)
# apart from failed.
probe_words() {
  local never
  never=$(grep -m1 -E '^probe.sh: .* (NEVER RAN|proved nothing)' "$RO/${TAG}_probe_$1.log" 2>/dev/null | cut -c1-160)
  [ "$2" = none ] && never="it wrote no answer: it NEVER RAN to its end"
  echo "${never:+ ($never)}"
}

# Either holds: probe.sh exits 1 for a script that did not load, 2 for a
# probe not run, 3 for one that skipped itself and 4 for one that ran no
# check, none with a FAIL line.
probe_ok() { [ "$1" = 0 ] && [ "$2" = 0 ]; }

# The probes' file, which ship.sh reads, written whole.
answer() { echo "$1" > "$RO/$TAG.probes.$$" && mv -f "$RO/$TAG.probes.$$" "$RO/$TAG.probes"; }

# The probes, beside the ship (run starts them as `probes TAG`, in a process
# group of their own, which it stops should the ship end first). Each has
# its own data folder and X server, and heavy and gpu queue them. One that
# fails beside others runs again alone before it counts, as ship.sh's checks
# do. They take the release's priority (BOX_HEAVY_PRIORITY): heavy holds a
# project's ordinary jobs back while its priority job runs, so ordinary
# probes would wait out the ship. Through rel-m226's gates, preview and
# checks (2026-10-30) the GPU's two slots were busy 23 of 119 minutes, every
# agent's probes held back; through its ordinary probes before, 98 of 100,
# and those probes spent 113 of their 148 minutes waiting for the GPU behind
# other agents'. TRAIN_PROBES_AT_ONCE at a time (6): the windowed ones share
# the GPU's two slots, and with both theirs, rel-m226's 35 (30 GPU minutes)
# are modelled at 19.2 minutes 2 at a time, 17.4 at 3 and 16.8 at 4 or more;
# the headless ones, all a train runs, share only the CPU, which at nice 0
# (ship.sh's BOX_HEAVY_NICE) is the release's before its units' (rel-m319's
# 200 ran 141 minutes 4 at a time at nice 10, 2026-11-23).
probes() {
  TAG=$1; SPEC=$RO/$TAG.train; W=$WT/$TAG
  local probe code fails at_once bad="" why ok=()
  export BOX_HEAVY_PRIORITY=1 BOX_HEAVY_NICE=${BOX_HEAVY_NICE:-0}
  words probes probes
  at_once=${TRAIN_PROBES_AT_ONCE:-6}
  why=$(cat "$SPEC/probes.why" 2>/dev/null)
  if [ ${#probes[@]} -eq 0 ]; then
    say "runs no probe: ${why:-none named}"; rm -f "$RO/$TAG.probes"; return
  fi
  say "probes, $at_once at a time${why:+ ($why)}: ${probes[*]}"
  for probe in "${probes[@]}"; do
    while [ "$(jobs -rp | wc -l)" -ge "$at_once" ]; do wait -n; done
    probe_one "$probe" &
  done
  wait
  for probe in "${probes[@]}"; do
    probe_read "$probe"
    if [ "$at_once" -gt 1 ] && ! probe_ok "$code" "$fails"; then
      say "probe $probe exit=$code FAIL=$fails beside others$(probe_words "$probe" "$code"): again alone"
      mv -f "$RO/${TAG}_probe_$probe.log" "$RO/${TAG}_probe_$probe.beside.log"
      probe_one "$probe"
      probe_read "$probe"
    fi
    say "probe $probe exit=$code FAIL=$fails$(probe_ok "$code" "$fails" || probe_words "$probe" "$code")"
    if probe_ok "$code" "$fails"; then ok+=("$probe"); else bad="$bad $probe"; fi
  done
  # What passed, as proof for the release after (lean.py): its commit is
  # the release's, which the probes ran in.
  [ ${#ok[@]} -eq 0 ] || say "$(python3 "$HERE/lean.py" record probes "$TAG" "$(git -C "$W" rev-parse HEAD)" \
    "$(git -C "$W" rev-parse HEAD)" --passed "${ok[*]}" 2>&1)"
  [ -z "$bad" ] || { answer "failed:$bad"; exit 1; }
  rm -f "$RO/$TAG.probes"
  say "every probe passed"
}

run() {
  TAG=$1; SPEC=$RO/$TAG.train; W=$WT/$TAG
  cd "$R" || exit 1
  # Written whole: a train behind that read it half-written would find this
  # one not running, and stop.
  echo $$ > "$SPEC/pid.$$" && mv -f "$SPEC/pid.$$" "$SPEC/pid"
  rm -f "$SPEC/probes.pid"
  LIVE_REL="$(git -C "$R" rev-parse --path-format=absolute --git-common-dir)/live-db.release"
  TRAIN_PID=$$
  # Killed (kill -- -PID ends its work too), it says so and stops the
  # probes, which run in a group of their own: no result would leave the
  # release staged after it waiting until its deadline. nohup has HUP
  # ignored. The work runs in a subshell ($$ is this shell's there) while
  # this one only waits: bash 5.2 runs a trap that has come due as it
  # begins to parse a "$(...)" it expands, the trap's own parse fails
  # there, and the shell dies of it with nothing written. t-m7's did so in
  # a ci_gate at load 34, and a release staged behind said only that it
  # "wrote no result" (2026-11-03).
  work &
  WORK=$!
  trap killed TERM INT
  wait "$WORK"
}

# Until its battery on the preview is done no unit's battery begins a
# check on the live database (preview_checks.sh): a unit's together run,
# taken while the release merged and probed, held rel-m233's oauth 33
# minutes, and a lock cannot be taken back from a run already in it
# (2026-10-31). A file named for the train's pid says so, which ship.sh
# takes away once that battery is done (SHIP_LIVE_MARK); once the pid is
# gone, or names another process (the start time it holds,
# live_db_lib.sh), the file says nothing. Made once the release before has
# served and no hold stops it, never while waiting: rel-m320's mark, made as it began to
# wait, kept rel-m319's runs on brickworks.diy (a unit's place in line)
# behind it while rel-m320 waited for rel-m319 to serve, until the lead
# moved it aside (2026-11-23).
mark_live_db() {
  mkdir -p "$LIVE_REL" && awk '{ sub(/.*\) /, ""); print $20 }' "/proc/$TRAIN_PID/stat" > "$LIVE_REL/$TRAIN_PID"
}

# Stopped by hand: its work ended first, so nothing of it writes after this.
killed() {
  local p
  kill -TERM "$WORK" 2>/dev/null; wait "$WORK"
  p=$(cat "$SPEC/probes.pid" 2>/dev/null) && kill -TERM -- "-$p" 2>/dev/null
  stop "killed"
}

# The checks and probes the release as merged must run (lean.py): what its
# change against the build brickworks.diy serves now reaches, less what was
# proven since, and the lead's named (TAG.train/named) whatever. The plan at
# staging was worked out against main with BRANCH merged; main may have
# moved since, a release before it gone live, and units merged into BRANCH.
lean_now() {
  local live out head every="" n
  # The lead's, and any a unit merged meanwhile added by an edit of
  # TAG.train/checks: a name there the plan did not have.
  local -a named=() planned=() edited=()
  words named named; words edited checks
  [ -e "$SPEC/checks.planned" ] && words planned checks.planned
  for n in "${edited[@]}"; do
    case " ${planned[*]} ${named[*]} " in *" $n "*) ;; *) named+=("$n") ;; esac
  done
  live=$("$HERE/live_base.sh" "$R")
  head=$(git -C "$W" rev-parse HEAD)
  [ "$(cat "$SPEC/lean" 2>/dev/null)" = every ] && every=1
  if [ "$(cat "$SPEC/lean" 2>/dev/null)" = only ]; then
    say "checks: exactly those named (--only-checks): $(cat "$SPEC/checks")"
  else
    # site, and frames when the app is its own, ship.sh adds whatever is named.
    out=$(python3 "$HERE/lean.py" checks --live "$live" --head "$head" --tree "$W" --named "${named[*]}" \
      ${every:+--every} 2>&1) || { echo "$out" | tail -3; stop "lean.py could not choose the checks"; }
    echo "$out" > "$RO/${TAG}_lean.out"
    sed -n 's/^checks: //p' <<< "$out" > "$SPEC/checks"
    say "checks, for what it changes against ${live:0:9} (lean.py, ${TAG}_lean.out): $(sed -n 's/^reached (\([0-9]*\)).*/\1/p' <<< "$out") reached, $(grep -c '^carried ' <<< "$out") carried: $(cat "$SPEC/checks")"
  fi
  if web_lane; then
    # Never one that runs the engine (stage): named since, by an edit of
    # TAG.train/checks, it stops here, never at the ship.
    local engine kept=() listed=()
    engine=$(engine_checks 2>/dev/null < "$W/tools/release/preview_checks.sh")
    words listed checks
    for n in "${listed[@]}"; do
      case " $engine " in
        *" $n "*) case " ${named[*]} " in *" $n "*) stop "$n is named, and $ENGINE_WHY: stage it again with --full" ;; esac
          say "leaves out $n: $ENGINE_WHY (--full runs it)" ;;
        *) kept+=("$n") ;;
      esac
    done
    echo "${kept[*]}" > "$SPEC/checks"
    return
  fi
  [ "$(cat "$SPEC/probes.lean" 2>/dev/null)" = lean ] || return 0
  out=$(python3 "$HERE/lean.py" probes --live "$live" --head "$head" --tree "$W" 2>&1) \
    || { echo "$out" | tail -3; stop "lean.py could not choose the probes"; }
  echo "$out" >> "$RO/${TAG}_lean.out"
  sed -n 's/^probes: //p' <<< "$out" > "$SPEC/probes"
  echo "lean: $(wc -w < "$SPEC/probes") reach its change (lean.py), $(grep -c '^carried ' <<< "$out") carried; every one nightly" > "$SPEC/probes.why"
}

work() {
  local code out ship ended="" bad="" reshipping="" served made head
  # The merge's import and gates at the release's priority, as its probes
  # and ship.sh are: rel-m231's merge waited behind an agent's solo checks
  # (2026-10-31). And its CPU before its units' (ship.sh, BOX_HEAVY_NICE).
  export BOX_HEAVY_PRIORITY=1 BOX_HEAVY_NICE=${BOX_HEAVY_NICE:-0}

  # Timed from its merge (merged sets it) or its reship, for a rehearsal
  # (TRAIN_REHEARSE) and ship.sh's own line.
  TRAIN_T0=$EPOCHSECONDS
  if [ -e "$SPEC/reship" ]; then
    # Its merge is made and the release before it served (reship).
    reshipping=1
    mark_live_db
    BRANCH=$(cat "$SPEC/branch"); TIP=$(cat "$SPEC/tip")
    step "reships $W at $(git -C "$W" rev-parse --short HEAD)"
    tree_ok
  else
    merged
    lean_now
  fi

  # The web lane ships on the export brickworks.diy serves, as it is now:
  # one an export lane made since staging, if one went live first. Any app
  # file its merge brings that differs from that export's tree stops it.
  local ship_export=()
  if web_lane; then
    local kept ex_dir ex_from ex_tag app
    kept=$(bash "$HERE/live_export.sh" show) || stop "the web lane, and no export brickworks.diy serves is kept ($RO/live_web): stage it again with --full"
    read -r ex_dir ex_from ex_tag <<< "$kept"
    app=$(cd "$W" && bash "$HERE/live_export.sh" app "$ex_from" HEAD | head -3 | paste -sd' ')
    [ -z "$app" ] || stop "the web lane, but app files differ from $ex_tag's export (made from ${ex_from:0:9}): $app: stage it again with --full"
    say "the web lane: ships on $ex_tag's export (made from ${ex_from:0:9}), no import or probe"
    ship_export=(SHIP_EXPORT="$ex_dir" SHIP_EXPORT_FROM="$ex_from")
  fi

  step "check.sh --lists"
  out=$(cd "$W" && bash tools/check.sh --lists 2>&1) || { echo "$out" | tail -3; stop "check.sh --lists fails in $W"; }

  unheld "the probes and the ship"
  tree_ok
  if [ -n "$reshipping" ]; then words checks reship; else words checks checks; fi
  # Ship begun: from here ship.sh writes TAG.done, and shipped is what it was given.
  echo "${checks[*]}" > "$SPEC/shipped"
  # The probes and the ship side by side. One after the other, rel-m226's
  # 35 probes took 50 minutes and its ship an hour more (2026-10-30), while
  # the GPU the probes wait for sat idle through the ship. ship.sh moves
  # main only once the probes' file is gone, every probe passed; it says
  # "running TRAIN_PID: NAMES" until then, or "failed: NAMES".
  answer "running $$: $(cat "$SPEC/probes")"
  setsid bash "$SPEC/train.sh" probes "$TAG" &
  PROBES=$!
  echo "$PROBES" > "$SPEC/probes.pid"
  step "ships $(cat "$SPEC/sha") with ${#checks[@]} checks named (and site, frames), its probes beside it"
  env LIVE_WAIT="${LIVE_WAIT:-10800}" SHIP_PROBES="$RO/$TAG.probes" SHIP_LIVE_MARK="$LIVE_REL/$TRAIN_PID" \
    ${TRAIN_REHEARSE:+SHIP_REHEARSE=1} SHIP_T0="$TRAIN_T0" \
    SHIP_GATE_OK="${SHIP_GATE_OK:-} $(cat "$SPEC/gate_ok" 2>/dev/null)" \
    SHIP_STALE=1 SHIP_ACCEPT="$SPEC/accept" ${reshipping:+SHIP_REUSE=1} "${ship_export[@]}" \
    bash "$W/tools/release/ship.sh" "$W" "$TAG" "${checks[@]}" > "$RO/${TAG}_lead.out" 2>&1 &
  ship=$!
  wait -n -p ended "$PROBES" "$ship"; code=$?
  if [ "$ended" = "$PROBES" ]; then
    # Ended with no answer (killed, or lost its X server): the ship waits
    # while the file says running.
    grep -q '^running' "$RO/$TAG.probes" 2>/dev/null && answer "failed: (their run ended, exit $code, with no answer)"
    wait "$ship"; code=$?
  else
    # The ship ended first, so nothing waits for the probes: stopped.
    kill -TERM -- "-$PROBES" 2>/dev/null; wait "$PROBES"
    grep -q '^running' "$RO/$TAG.probes" 2>/dev/null && answer "stopped: the ship ended first"
  fi
  rm -f "$SPEC/probes.pid"
  tail -n 4 "$RO/${TAG}_lead.out"
  # A rehearsal: timed from its merge to where main would move, then gone.
  if [ -n "${TRAIN_REHEARSE:-}" ]; then
    local said; said=$(grep '^SHIP: rehearsed' "$RO/${TAG}_lead.out" | tail -1)
    cd "$R" && bash "$HERE/retire_wt.sh" "$TAG" 2>&1 | tail -1; git -C "$R" branch -q -D "$TAG" 2>/dev/null
    [ -n "$said" ] || finish "rehearsal ended exit $code: $(grep '^SHIP:' "$RO/${TAG}_lead.out" | tail -1 | cut -c1-160)"
    finish "rehearsed: ${said#SHIP: rehearsed: }; $(( EPOCHSECONDS - TRAIN_T0 )) s from its merge"
  fi
  # The build it serves: this commit's, or, reshipped on the preview made
  # before a check's fix, that preview's commit (ship.sh reused it).
  served=$(cat "$SPEC/sha")
  made=$(cat "$RO/${TAG}_preview.sha" 2>/dev/null) && made=$(git -C "$W" rev-parse --short "$made" 2>/dev/null) \
    && [ -n "$reshipping" ] && served="($served|$made)"
  # Or the commit ship.sh put on top to say what it shipped past after an
  # A/B, built afresh should the preview's promotion not go.
  head=$(git -C "$W" rev-parse --short HEAD 2>/dev/null) && [ "$head" != "$(cat "$SPEC/sha")" ] \
    && served="($served|$head)"
  if ! grep -qE "^SHIP: deploy: brickworks.diy serves $served\b" "$RO/${TAG}_lead.out"; then
    bad=$(sed -n 's/^failed://p' "$RO/$TAG.probes" 2>/dev/null)
    [ -z "$bad" ] || finish "stopped: probes failed:$bad (${TAG}_probe_NAME.log)"
    finish "not live: ship.sh ended exit $code: $(grep '^SHIP:' "$RO/${TAG}_lead.out" | tail -1 | cut -c1-160)"
  fi
  if [ -s "$RO/${TAG}_accepted" ]; then
    say "shipped past what fails on brickworks.diy too, or is no worse there by turns:"; sed 's/^/  /' "$RO/${TAG}_accepted"
  fi
  # Old releases' output to the archive (moved, never deleted): release-out
  # held 61 GB in 25,000 entries at 93% of the disk (2026-11-11). Before the
  # retire: a reship run from the release's own worktree has HERE in it, and
  # rel-m505's archive was "No such file" once retire had removed it.
  say "$(bash "$HERE/archive_out.sh" 2>&1 | tail -1)"
  step "live; retiring"
  retire
  # Live, whatever the live checks after said: main has it and brickworks.diy serves it.
  [ "$code" = 0 ] || say "live, but ship.sh ended exit $code: its live checks ($RO/${TAG}_live.out)"
  finish live
}

# The wait for the release before, then TAG's worktree from main with BRANCH
# merged: what a train does before its probes and its ship.
merged() {
  local prev st base
  while prev=$(cat "$SPEC/after" 2>/dev/null) && [ -n "$prev" ]; do
    st=$(prev_state "$prev")
    case "$st" in
      live) say "$prev: brickworks.diy serves it"; break ;;
      failed:*) stop "${st#failed: }" ;;
    esac
    past_deadline && stop "gave up waiting for $prev at the deadline"
    step "waits for $prev to serve (until $(date -u -d "@$(cat "$SPEC/deadline")" +%H:%MZ))"
    sleep "$POLL"
  done

  unheld "the merge"
  mark_live_db
  base=${TRAIN_BASE:-origin/main}
  timeout 300 git -C "$R" fetch -q origin 2>&1 | tail -1
  [ -e "$W" ] && stop "$W exists"
  # A branch of this name left by an attempt before: only one whose work is
  # all on main goes (-d, never -D).
  if git -C "$R" rev-parse -q --verify "refs/heads/$TAG" >/dev/null; then
    git -C "$R" branch -d "$TAG" >/dev/null 2>&1 || stop "a branch $TAG has work main lacks"
  fi
  step "makes $W from $base ($(git -C "$R" rev-parse --short "$base" 2>/dev/null))"
  bash "$HERE/release_wt.sh" "$TAG" "$base" || stop "release_wt.sh could not make $W"

  BRANCH=$(cat "$SPEC/branch")
  # Its tip as it is now: a commit to BRANCH after this goes in the next
  # release instead of stopping this one, as one the lead made while rel-m221
  # merged stopped it (2026-10-30).
  TIP=$(git -C "$R" rev-parse -q --verify "$BRANCH^{commit}") || stop "no branch $BRANCH"
  echo "$TIP" > "$SPEC/tip"
  TRAIN_T0=$EPOCHSECONDS
  step "merges $BRANCH at ${TIP:0:8}"
  # The web lane's merge has no import: its app is the live export's.
  local only=""; web_lane && only=1
  if ! env MERGE_GATES=ship ${only:+MERGE_ONLY=1} bash "$HERE/merge_unit.sh" "$W" "$TIP" "$(merge_message)" \
      > "$RO/${TAG}_merge.log" 2>&1; then
    tail -5 "$RO/${TAG}_merge.log"
    git -C "$W" merge --abort 2>/dev/null; git -C "$W" reset -q --hard HEAD
    stop "the merge of $BRANCH held ($RO/${TAG}_merge.log); $W is back where it began"
  fi
  tree_ok
  say "merged: $(git -C "$W" log --oneline -1 | cut -c1-100)"
}

# --- status: what is live since when, what is in flight at which step, and when it should serve ---

hm() { date -u -d "@$1" +%H:%MZ; }
ago() {
  local m=$(( ( $(date +%s) - $1 ) / 60 ))
  if [ "$m" -ge 60 ]; then echo "$(( m / 60 ))h$(printf %02d $(( m % 60 )))m"; else echo "${m}m"; fi
}

# A ship's minutes from begun to served, the median of the last five that
# served: begun when its _lead.out was made, served when its deploy ended.
ship_minutes() {
  local e f t b
  stat -c '%Y %n' "$RO"/*_prod.log 2>/dev/null | sort -rn | head -10 | while read -r e f; do
    t=$(basename "$f" _prod.log)
    grep -q '^SHIP: deploy: brickworks.diy serves' "$RO/${t}_lead.out" 2>/dev/null || continue
    b=$(stat -c %W "$RO/${t}_lead.out")
    [ "$b" -gt 0 ] && [ "$e" -gt "$b" ] && echo $(( (e - b + 59) / 60 ))
  done | head -5 | sort -n | awk '{m[NR] = $1} END {if (NR) print m[int((NR + 1) / 2)]}'
}

# When TAG should serve, or nothing: a ship under way (a train's or one
# begun by hand) from its start and the median ship.
eta_of() {
  [ -n "${ETA[$1]:-}" ] && { echo "${ETA[$1]}"; return; }
  local f=$RO/${1}_lead.out b
  [ -n "$SHIP_MIN" ] && [ -e "$f" ] && [ ! -e "$RO/$1.done" ] || return
  grep -q '^SHIP: deploy: brickworks.diy serves' "$f" && return
  b=$(stat -c %W "$f")
  [ "$b" -gt 0 ] && echo $(( b + SHIP_MIN * 60 ))
}

# The battery's line: TAG's checks passed of TOTAL (0: not known), those that
# failed, and how many are still to run.
checks_line() {
  local t=$1 total=$2 pv=$RO/${1}_pv.out passed failed="" n ran
  local line
  passed=0; ran=$(grep -c ' exit=' "$pv")
  # Each line read as line_passed reads it: " exit=0 " alone counted "exit=0
  # fails=2" among the passed (forev2 G5).
  while IFS= read -r line; do
    n=${line%% *}
    if line_passed "$line"; then passed=$((passed + 1)); continue; fi
    if line_passed "$(grep -m1 "^$n exit=" "$RO/${t}_alone_$n.out" 2>/dev/null)"; then failed="$failed $n (passed alone)"; else failed="$failed $n"; fi
  done < <(grep -E '^[a-z_0-9]+ exit=' "$pv")
  if [ "$total" -gt 0 ]; then
    echo "  checks: $passed of $total passed${failed:+; failed:$failed}$( [ "$ran" -lt "$total" ] && echo "; $(( total - ran )) to run")"
  else
    echo "  checks: $passed passed so far${failed:+; failed:$failed}"
  fi
}

# The probes beside TAG's ship: passed of all named, those that failed, and
# how many are still to run, from this attempt's answers.
probes_line() {
  local t=$1 d=$RO/$1.train f n code fails passed=0 failed="" ran=0 total
  total=$(wc -w < "$d/probes")
  [ "$total" -gt 0 ] || { echo "  probes: none run, $(cat "$d/probes.why" 2>/dev/null || echo "none named")"; return 0; }
  for f in "$RO/${t}"_probe_*.exit; do
    [ -e "$f" ] && [ "$f" -nt "$d/shipped" ] || continue
    n=${f#"$RO/${t}_probe_"}; n=${n%.exit}
    read -r code fails < "$f"; ran=$((ran + 1))
    if probe_ok "$code" "$fails"; then passed=$((passed + 1)); else failed="$failed $n"; fi
  done
  echo "  probes: $passed of $total passed${failed:+; failed:$failed}$( [ "$ran" -lt "$total" ] && echo "; $(( total - ran )) to run")"
}

# What failed on TAG's preview, as it ran on brickworks.diy after (ship.sh):
# which already fail there, which fail as a script changed since live's
# build, which pass there, and which did not run there. Then what it may
# ship past, and what it shipped past.
stale_line() {
  local t=$1 f=$RO/${1}_stale.out n line build parts=() fails="" changed="" passes="" other="" why
  if [ -s "$RO/${t}_stale.asked" ]; then
    build=$(cat "$RO/${t}_stale.build" 2>/dev/null); build=${build#/b/}; build=${build%/}
    if [ -e "$RO/${t}_stale.failing" ] || grep -qx "done" "$f" 2>/dev/null; then
      for n in $(cat "$RO/${t}_stale.asked"); do
        line=$(grep -m1 "^$n exit=" "$f" 2>/dev/null)
        if fails_there "$t" "$n"; then fails+=" $n"
        elif line_passed "$line"; then passes+=" $n"
        elif [ -n "$line" ] && grep -qx "$n" "$RO/${t}_stale.changed" 2>/dev/null; then changed+=" $n"
        else other+=" $n"; fi
      done
      [ -n "$fails" ] && parts+=("already failing there:$fails")
      [ -n "$changed" ] && parts+=("failing there, changed since:$changed")
      [ -n "$passes" ] && parts+=("passing there:$passes")
      [ -n "$other" ] && parts+=("not run there:$other")
    else
      parts+=("$(grep -c ' exit=' "$f" 2>/dev/null) of $(wc -w < "$RO/${t}_stale.asked") run there so far")
    fi
    echo "  on $SITE${build:+ (serving $build)}: $(printf '%s; ' "${parts[@]}" | sed 's/; $//') (${t}_stale_NAME.log)"
  fi
  # A timing check run by turns on the preview and there (live_ab.sh): its
  # runs as they end, then the verdict and both sides' numbers.
  for n in $(cat "$RO/${t}_ab.asked" 2>/dev/null); do
    f=$RO/${t}_ab_$n
    if [ -s "$f.judge" ]; then
      echo "  by turns with $SITE, $n $(head -1 "$f.judge")"; sed '1d; s/^/    /' "$f.judge"
    else
      echo "  by turns with $SITE, $n: $(grep -c . "$f.runs" 2>/dev/null) of $(wc -w < "$f.order" 2>/dev/null || echo "?") run ($(cat "$f.order" 2>/dev/null))"
      sed 's/^/    /' "$f.runs" 2>/dev/null
    fi
  done
  if [ -s "$RO/$t.train/accept" ]; then
    while IFS=$'\t' read -r n why; do
      grep -q "^$n: " "$RO/${t}_accepted" 2>/dev/null || echo "  may ship past $n should it fail on $SITE too: $why"
    done < "$RO/$t.train/accept"
  fi
  if [ -s "$RO/${t}_accepted" ]; then
    echo "  ships past what fails on $SITE too, or is no worse there by turns:"; sed 's/^/    /' "$RO/${t}_accepted"
  fi
  return 0
}

# A ship begun by hand, not by a train: what it last said, its checks so far,
# and when it should serve.
show_hand() {
  local t=$1 f=$RO/${1}_lead.out pv=$RO/${1}_pv.out last eta
  last=$(grep '^SHIP:' "$f" | tail -1 | cut -c7-140)
  echo "$t: shipping, begun by hand at $(hm "$(stat -c %W "$f")")"
  echo "  ship: ${last:-its gates (ci_gate, the import, the parse gate, the tool list)}"
  [ -e "$pv" ] && [ "$(stat -c %W "$pv")" -ge "$(stat -c %W "$f")" ] && checks_line "$t" 0
  eta=$(eta_of "$t")
  [ -n "$eta" ] && { ETA[$t]=$eta; echo "  eta: serves about $(hm "$eta")"; }
  return 0
}

show() {
  local t=$1 d=$RO/$1.train after pid res total sha
  [ -d "$d" ] || { echo "$t: not staged"; return; }
  after=$(cat "$d/after" 2>/dev/null)
  if pid=$(runner "$t"); then pid="running (pid $pid)"; else pid="ended"; fi
  echo "$t: $(cat "$d/branch")${after:+ after $after}, $pid"
  [ -s "$d/lane" ] && echo "  lane: $(cut -c1-160 "$d/lane")"
  res=$(cat "$d/result" 2>/dev/null)
  if [ -n "$res" ]; then
    echo "  result: $res"
  else
    echo "  step: $(cat "$d/step" 2>/dev/null || echo "not begun")"
  fi
  [ -z "$res" ] && [ -e "$d/shipped" ] && [ -s "$RO/${t}_lead.out" ] \
    && echo "  ship: $(grep '^SHIP:' "$RO/${t}_lead.out" | tail -1 | cut -c7-140)"
  # The checks of this attempt's battery only: one before left its own.
  if [ -e "$d/shipped" ] && [ "$RO/${t}_pv.out" -nt "$d/shipped" ]; then
    total=$( (cat "$d/shipped"; echo site frames) | tr ' ' '\n' | grep -v '^$' | sort -u | wc -l)
    checks_line "$t" "$total"
  fi
  [ -e "$d/shipped" ] && probes_line "$t"
  stale_line "$t"
  # Shipping: its start and the median ship. Before that, a lower bound:
  # no sooner than the release before it serves, and a ship after.
  local eta prev_eta now; now=$(date +%s)
  if [ -z "$res" ] && [ -n "$SHIP_MIN" ]; then
    if [ -e "$d/shipped" ]; then
      eta=$(eta_of "$t")
      if [ -n "$eta" ] && [ "$eta" -ge "$now" ]; then echo "  eta: serves about $(hm "$eta")"
      elif [ -n "$eta" ]; then echo "  eta: was $(hm "$eta"), $(ago "$eta") past a median ship"; fi
    else
      eta=$now
      prev_eta=$( [ -n "$after" ] && eta_of "$after")
      [ -n "$prev_eta" ] && [ "$prev_eta" -gt "$eta" ] && eta=$prev_eta
      eta=$(( eta + SHIP_MIN * 60 ))
      echo "  eta: serves $(hm "$eta") at the earliest"
    fi
    [ -n "$eta" ] && ETA[$t]=$eta
  fi
  sha=$(cat "$d/sha" 2>/dev/null)
  case "$LIVE_NOW" in
    "") echo "  live: brickworks.diy did not answer" ;;
    "${sha:-none}"*) echo "  live: brickworks.diy serves it ($sha)" ;;
    *) echo "  live: not yet${sha:+ ($sha)}; brickworks.diy serves $LIVE_NOW" ;;
  esac
}

status() {
  local tags=() d t f lt m since=0 who=""
  local -A ETA=()
  LIVE_NOW=$(serving); LIVE_NOW=${LIVE_NOW#/b/}; LIVE_NOW=${LIVE_NOW%/}
  SHIP_MIN=$(ship_minutes)
  # What is live, and since when: the release whose ship said it serves this
  # build, from the end of its deploy.
  if [ -z "$LIVE_NOW" ]; then
    echo "live: brickworks.diy did not answer"
  else
    for f in $(grep -l "^SHIP: deploy: brickworks.diy serves ${LIVE_NOW:0:7}" "$RO"/*_lead.out "$RO"/*_ship.log 2>/dev/null); do
      lt=$(basename "$f"); lt=${lt%_lead.out}; lt=${lt%_ship.log}
      m=$(stat -c %Y "$RO/${lt}_prod.log" 2>/dev/null || stat -c %Y "$f")
      [ "$m" -gt "$since" ] && since=$m && who=$lt
    done
    [ -n "$who" ] && who=", ${who}'s, since $(hm "$since") ($(ago "$since") ago)"
    echo "live: brickworks.diy serves $LIVE_NOW$who"
  fi
  [ -n "$SHIP_MIN" ] && echo "a ship takes about $SHIP_MIN min from begun to served (the median of the last five)"
  if [ $# -gt 0 ]; then
    tags=("$@")
  else
    # Running, or ended in the last 12 hours.
    for d in "$RO"/*.train; do
      [ -d "$d" ] || continue
      t=$(basename "$d" .train)
      runner "$t" >/dev/null || [ $(( $(date +%s) - $(stat -c %Y "$d/step" 2>/dev/null || echo 0) )) -lt 43200 ] || continue
      tags+=("$t")
    done
    # And a ship begun by hand that has not ended (ship.sh writes TAG.done as it ends).
    for f in "$RO"/*_lead.out; do
      [ -e "$f" ] || continue
      t=$(basename "$f" _lead.out)
      [ -d "$RO/$t.train" ] || [ -e "$RO/$t.done" ] && continue
      [ $(( $(date +%s) - $(stat -c %Y "$f") )) -lt 43200 ] && tags+=("$t")
    done
  fi
  [ ${#tags[@]} -gt 0 ] || { echo "train: none staged or running in $RO"; return; }
  for t in $(printf '%s\n' "${tags[@]}" | sort -V); do
    if [ -d "$RO/$t.train" ] || [ ! -e "$RO/${t}_lead.out" ]; then show "$t"; else show_hand "$t"; fi
  done
  for h in "$RO"/HOLD "$RO"/*.hold; do [ -e "$h" ] && echo "hold: $(basename "$h"): $(cat "$h")"; done
  return 0
}

cmd=${1:-}; shift || true
case "$cmd" in
  stage) stage "$@" ;;
  status) status "$@" ;;
  hold) hold "$@" ;;
  release) release "$@" ;;
  reship) reship "$@" ;;
  next) next "$@" ;;
  run|probes) [ $# -eq 1 ] || usage; "$cmd" "$1" ;;
  *) usage ;;
esac
