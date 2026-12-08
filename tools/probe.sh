#!/bin/bash
# probe.sh NAME [ARGS…] : run one probe the way its own header says.
#
# A probe's header gives its command: headless, or in a window at a size.
# Run from memory, share_view_probe went headless twice and failed where
# it passes in a window; the second time it kept m82's hold (2026-10-18).
# So the header decides here. NAME is the probe's file name without .gd
# (share_view_probe), and ARGS go to the probe after its `--`.
#
# Headless runs go in a CPU slot (`heavy`); a window gets the GPU lease
# and Xvfb as tools/check.sh gives it, with MESA_VK_WSI_DEBUG=sw so the
# GPU draws rather than lavapipe. A header naming no size gets 1400x900.
# BOX_HEAVY_PRIORITY passes through for a release's own probes.
#
# Every run gets its own data folder (XDG_DATA_HOME), printed first: a
# probe's user:// is never the owner's app data, and never another run's.
# It is removed when the probe passes and kept when it fails.
# PROBE_DATA=DIR names one instead. The exit is the probe's, 1 when
# the script failed to load (Godot exits 0 for that) or two scripts are one
# class_name, 2 when it was not run (heavy or gpu gave it no slot: "NEVER
# RAN"), 3 when the probe skipped itself, and 4 when it exited 0 with no
# check's result printed (one of the measures named below excepted).
#
# Runs at once in one checkout are safe: a probe never writes .godot. Its
# class list is brought up to date first when it is behind the scripts
# (tools/fresh_import.sh, one import a checkout), and the probe is not run
# when no import can: two scripts of one class_name, or a failed import.
# PROBE_LISTED=1 with no ARGS runs the probe as tools/suite lists it
# (NAME:ARGS): a release names its probes bare, and rel-m234's
# open_menu_reach, which the suite runs with --phone, laid the desktop out
# in a phone's window and held it (2026-11-01). @out anywhere in ARGS
# (--pictures=@out) is a folder of the run's own, in its data folder.
# PROBE_DRY=1 prints the command and runs nothing. PROBE_SIZE=WxH runs
# a windowed probe in a window of that size instead of its header's (Xvfb
# has no window manager, so a probe cannot resize its own window).
# PROBE_COMPAT=1 runs a windowed probe on Compatibility, the web's renderer,
# on the card through Mesa's zink: Xvfb has no OpenGL of its own, and
# without zink llvmpipe draws it in software (look_probe's header).
# PROBE_TIMEOUT=SECONDS bounds the run, inside heavy, so the time spent
# queued for a slot is never counted: `timeout N probe.sh` counts the
# queue, and on 11-22 every probe of a gate run died at exit 124 that way
# without starting. heavy's own BOX_HEAVY_WAIT bounds the queue.
# And every run is watched, inside heavy too (tools/probe_watch.py): one
# that printed a script error and then nothing for PROBE_GRACE seconds (120)
# fails at exit 1, and one that printed nothing for PROBE_SILENCE seconds
# (3600) NEVER RAN to its end, exit 124, each said once in the watchdog's
# words. A script error in a coroutine ends that function, not Godot: rel-m373's
# surface_probe held heavy's solo slot 7 h 20 min after its error (12-03).
# One that printed one script error more than 50 times is stopped at once,
# failed, and its output is capped at 200 MB (the watchdog's REPEATS and
# CAP): lookrules2's phonelook2 spun an hour on a stack overflow and wrote
# 96 GB, filling the disk (12-07).
# Its last line is always its verdict with its counts, "probe.sh: NAME: K
# ok, F FAIL: passed" or "...: failed (exit N)", and F is never 0 for a run
# that failed: one that never ran to its end, printed a script error, ran
# out of disk (Errno 28) or proved nothing counts as one FAIL at the least.
# The lead read "phonelook2: 0 FAIL" from the run above, which never ended.
set -u
# Read whole before it runs: bash reads a script as it goes, and the
# release's own edit to this file, made while a probe ran, cut that run off
# after its probe passed (exit 1, "ution: command not found", 2026-11-01).
{
name=${1:?usage: probe.sh NAME [ARGS…]}; shift
name=${name%.gd}; name=${name##*/}
cd "$(dirname "$0")/.." || exit 1
# Godot's own file log (user://logs/godot.log) repeats what the watcher reads on stdout, and nothing caps it: probes
# spinning on varied output wrote 90, 53 and 47 GB of it into /tmp/probe-data.* and filled the disk three times on
# 12-07. The project's override.cfg turns it off for every Godot run in this tree; the exports leave the file out,
# so a person's app still keeps its log.
grep -qs 'enable_file_logging.pc=false' override.cfg || printf '[debug]\nfile_logging/enable_file_logging.pc=false\n' >> override.cfg
# A timeout round this script counts heavy's queue: refused here, at once.
# shellcheck source=release/queue_wrap.sh
. tools/release/queue_wrap.sh
[ -n "${PROBE_DRY:-}" ] || queue_wrap_check || exit 2
file="src/dev/$name.gd"
# The suite's lists name most probes without "_probe" (tested_seeds), and
# probe.sh was handed those names twice in one night (2026-10-27).
[ -f "$file" ] || [ ! -f "src/dev/${name}_probe.gd" ] || { name=${name}_probe; file="src/dev/$name.gd"; }
[ -f "$file" ] || { echo "probe.sh: no $file" >&2; exit 2; }
# The `--` before ARGS is this script's, and the verify recipes write one
# too (probe.sh X -- --shots=DIR): passed on, it reached the probe as its
# first argument, which a flag's probe never noticed and connector_probe
# read as its relay's port, failing every check, read twice as the code's
# (2026-11-03).
[ "${1:-}" != -- ] || shift
if [ -n "${PROBE_LISTED:-}" ] && [ $# -eq 0 ]; then
  listed=$(sed 's/#.*//' tools/suite/windowed.txt tools/suite/headless.txt 2>/dev/null \
    | awk -v n="${name%_probe}" '{ split($1, p, ":"); s = p[1]; sub(/_probe$/, "", s) } s == n && $1 ~ /:/ { print; exit }')
  if [ -n "$listed" ]; then
    read -r -a listed <<< "${listed#*:}"; set -- "${listed[@]}"
    echo "probe.sh: given $* as tools/suite lists it"
  fi
fi

# The header's command: the line naming this script, and the lines it
# continues with a backslash. A header may name a headless form besides its
# window, a command with --headless whose arguments after its `--` are its
# own: a run given every one of those runs so. booklet_edit is windowed and
# its file-and-edits half (--no-booklet) headless, which the suite lists as
# booklet_edit:--no-booklet for the release train, which runs headless
# probes alone: four releases shipped past the windowed whole (mergekeep,
# 2026-11-18).
blocks=$(awk -v s="--script $file" '
  NR > 80 { exit }
  /^##/ { line = $0; sub(/^##[ \t]*/, "", line)
          if (cont) cmd = cmd " " line; else cmd = line
          if (index(line, s)) print cmd
          cont = (line ~ /\\$/); next }
  { cont = 0 }' "$file")
block=$(head -n 1 <<< "$blocks")
while IFS= read -r one; do
  case " $one " in *" --headless "*) ;; *) continue ;; esac
  own=${one#*"--script $file"}
  case "$own" in " -- "?*) own=${own# -- } ;; *) continue ;; esac
  read -r -a own <<< "$own"
  given=" $* "
  for word in "${own[@]}"; do
    case "$given" in *" $word "*) ;; *) continue 2 ;; esac
  done
  block=$one
  break
done <<< "$blocks"
if [ -z "$block" ]; then
  echo "probe.sh: $file's header gives no command (--script $file); write one there first" >&2
  exit 2
fi

if [ -z "${PROBE_DRY:-}" ]; then
  tools/fresh_import.sh; code=$?
  # Two scripts of one class_name (3) is the code's fault: failed, not "not
  # run", which a gate takes for a rerun that ends the same (forev F4, 11-30).
  if [ "$code" = 3 ]; then
    echo "probe.sh: $name failed: two scripts are one class_name (above), which no import or rerun mends"
    exit 1
  elif [ "$code" != 0 ]; then
    echo "probe.sh: $name not run: its class list cannot be brought up to date; fix the import's error above, then run it again"
    exit 2
  fi
fi

data=${PROBE_DATA:-}; made=
if [ -z "$data" ] && [ -z "${PROBE_DRY:-}" ]; then
  data=$(mktemp -d "${TMPDIR:-/tmp}/probe-data.$name.XXXXXX"); made=1
fi
echo "probe.sh: $name, data in $data"
core="$HOME/.claude/claude-core/bin"
heavy=(); [ -x "$core/heavy" ] && heavy=("$core/heavy")
gpu=(); [ -x "$core/gpu" ] && gpu=("$core/gpu")
limit=(); [ -n "${PROBE_TIMEOUT:-}" ] && limit=(timeout "$PROBE_TIMEOUT")
# Round Godot alone, inside heavy, gpu and xvfb-run: a slot's wait never counts.
watch=(python3 -I "$PWD/tools/probe_watch.py" --label "probe.sh: $name"
  ${PROBE_GRACE:+--grace "$PROBE_GRACE"} ${PROBE_SILENCE:+--silence "$PROBE_SILENCE"} --)
# @out anywhere in an argument: only one that began with it was the run's,
# so radial_menu's --pictures=@out wrote into the checkout's own @out/ (12-07).
tail=(); [ $# -gt 0 ] && tail=(-- "${@//@out/$data/$name}")
# This shell's desktop is the owner's, and nothing a probe does opens on it.
# A probe's run opens no link and no folder (Outside, in the app), and
# BRICKWORKS_OPEN_NOTHING says so to a run of the app's own scene. Should
# anything get round that, the programs a desktop opens links and folders
# with are stubs here, first on PATH, that write down what they were asked,
# open nothing, and fail the run. A probe that pressed Documentation opened
# a browser on the owner's screen for seven minutes (2026-10-29). And no
# WAYLAND_DISPLAY: Godot falls back to Wayland when X11 will not open, and
# this shell's Wayland is the owner's screen.
stubs=STUBS
if [ -z "${PROBE_DRY:-}" ]; then
  stubs=$(mktemp -d "${TMPDIR:-/tmp}/probe-stubs.$name.XXXXXX")
  trap 'rm -rf "$stubs"' EXIT
fi
asked="$stubs/asked"
for opener in xdg-open gio gvfs-open kde-open kde-open5 exo-open gnome-open; do
  [ -n "${PROBE_DRY:-}" ] && break
  printf '#!/bin/sh\necho "%s $*" >>"%s"\n' "$opener" "$asked" >"$stubs/$opener"
  chmod +x "$stubs/$opener"
done
# Nor the person's keyring: a key a probe keeps goes to its data folder's
# file (KeyStore), unless the run names a keyring (keychain_probe, inside
# tools/keyring_session.sh, which is a keyring of its own).
# Nor the person's Documents or Pictures: Godot asks xdg-user-dir for them,
# and a walk wrote car_instructions.html and .pdf into the owner's real
# ~/Documents (appux5, 2026-11-06). Each run gets its own, in its data folder.
if [ -z "${PROBE_DRY:-}" ]; then
  # shellcheck disable=SC2016  # $1 and $d are the stub's own, expanded when it runs
  printf '#!/bin/sh\nd="%s/home/${1:-HOME}"\nmkdir -p "$d" && echo "$d"\n' "$data" >"$stubs/xdg-user-dir"
  chmod +x "$stubs/xdg-user-dir"
fi
# shots/ is written by most probes: without a .gdignore, Godot imports every
# picture there before the next run starts (9 of 13 runs, 9-17 s each, appux5).
mkdir -p shots
[ -e shots/.gdignore ] || touch shots/.gdignore
held=(env -u WAYLAND_DISPLAY PATH="$stubs:$PATH" BRICKWORKS_OPEN_NOTHING=1
  BRICKWORKS_KEYCHAIN="${BRICKWORKS_KEYCHAIN:-off}")

case " $block " in
  *" --headless "*)
    how="headless"
    cmd=("${heavy[@]}" "${limit[@]}" "${held[@]}" XDG_DATA_HOME="$data"
      "${watch[@]}" godot --headless --path . --script "$file" "${tail[@]}") ;;
  *)
    size=$(grep -oE -- '--resolution [0-9]+x[0-9]+' <<<"$block" | head -1 | cut -d' ' -f2)
    size=${PROBE_SIZE:-${size:-1400x900}}
    how="in a ${size} window on the GPU"
    compat=(); engine=()
    if [ -n "${PROBE_COMPAT:-}" ]; then
      how="$how, on Compatibility through zink"
      compat=(GALLIUM_DRIVER=zink MESA_LOADER_DRIVER_OVERRIDE=zink MESA_VK_DEVICE_SELECT=1002:73df
        MESA_VK_DEVICE_SELECT_FORCE_DEFAULT_DEVICE=1)
      engine=(--rendering-method gl_compatibility)
    fi
    cmd=("${heavy[@]}" "${gpu[@]}" "${limit[@]}" "${held[@]}" XDG_DATA_HOME="$data" MESA_VK_WSI_DEBUG=sw
      "${compat[@]}" xvfb-run -a --server-args="-screen 0 ${size}x24"
      "${watch[@]}" godot --path . "${engine[@]}" --resolution "$size" --script "$file" "${tail[@]}") ;;
esac
echo "probe.sh: $how, as its header says"
if [ -n "${PROBE_DRY:-}" ]; then echo "${cmd[*]}"; exit 0; fi

# Godot exits 0 when the script fails to load, and prints nothing more:
# a probe with a typo reports success. Read for that, as check.sh does.
out=$(mktemp "${TMPDIR:-/tmp}/probe-out.$name.XXXXXX")
"${cmd[@]}" 2>&1 | tee "$out"
code=${PIPESTATUS[0]}
# The watchdog's line, when it ended the run, is the run's whole verdict.
watched=$(grep -F "probe.sh: $name " "$out" | grep -m1 -F 'so the watchdog (tools/probe_watch.py) ended it')
if [ -z "$watched" ] && grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script' "$out"; then
  echo "probe.sh: $name printed a script error (above), so it failed"
  [ "$code" = 0 ] && code=1
fi
# A disk that filled while it ran took what it wrote (pictures, files, its
# log): lookrules3's final runs all died so on 12-07, and an exit 0 on a full
# disk proves nothing either.
if grep -qE 'Errno 28|No space left on device' "$out"; then
  echo "probe.sh: $name ran out of disk (No space left on device, above), so it failed"
  [ "$code" = 0 ] && code=1
fi
# A change made as a run's or a call's maker while it was at work, with no
# ledger of theirs open, is in no step and no undo takes it back
# (BrickWorld.at_work): a choose_sketch whose run read its maker after a wait
# laid a whole design so (savereview6 F1). Whatever the probe checked.
if grep -q 'IN NO STEP:' "$out"; then
  echo "probe.sh: $name changed a part in no step (IN NO STEP above), so it failed"
  [ "$code" = 0 ] && code=1
fi
# The window's model changed by the app's own code outside its document's
# edit, or by an edit planned in another model before a wait
# (ModelDocument.edit, docedit): the line above names the call site.
# Whatever the probe checked.
if grep -q 'EDIT TRIPWIRE:' "$out"; then
  echo "probe.sh: $name changed the model outside its document's edit (EDIT TRIPWIRE above), so it failed"
  [ "$code" = 0 ] && code=1
fi
# A frame whose layout went past the settle guard's ceiling (src/ui/settle_guard.gd):
# the line names the control and the function. Three such loops reached releases
# in a day (layoutloop, 12-08). Whatever the probe checked.
if [ -z "$watched" ] && grep -q 'LAYOUT LOOP:' "$out"; then
  echo "probe.sh: $name had a layout that never settles (LAYOUT LOOP above), so it failed"
  [ "$code" = 0 ] && code=1
fi
# And a probe that skipped itself exits 0 having checked nothing: covers2's
# joint check "passed" that way with its parts' exact shapes gone, which
# would have shipped 942 parts with no shape to judge a move by (2026-10-19).
if [ "$code" = 0 ] && grep -qE '^[a-z0-9_ ]+probe: SKIPPED' "$out"; then
  echo "probe.sh: $name skipped itself (above), which proves nothing, so it failed"
  code=3
fi
# Passed only on a mark that a check ran: a line of a check's own (ok or PASS
# with the check's words, pass or RESULT first), or a count of one or more
# (N of M checks pass, N cases). A probe that quit 0 before its first check
# said nothing a FAIL count could see, and every gate read it as passed. A
# summary counts nothing, so it is no mark: "all checks passed" and "0
# failed" are printed by a probe whose early way out checked nothing, and
# "NAME: PASS" or "0 of 0 checks pass" alike (forev F2, 11-30). Every green
# release and nightly run to 11-30 (16,016) has a mark but rel-m228's
# `command`; store's is "round trip is lossless", said only at its end.
# Only the measures named here, whose good run prints no verdict line by
# design (a person or another tool judges what they print, picture or
# write), are not asked for one (forev F3): their run's end is their
# result. They were every name tools/suite/out.txt lists, but out.txt says
# why a probe is out of the suite (money, the relay's keys, its length), not
# that it gives no verdict: 49 of its 62 are checks, and connector_probe
# that quit 0 having checked nothing passed as "a measure" (forev2 G2,
# 12-01). A measure that grows an ok line leaves this list; tests/
# test_failopen3.py holds each name to a probe that is there.
measures=" bakeoff harvest roundtrip daylight technique_sheet gallery anim_walk hairreview_carry
  simplereview_off simplereview2_full simplereview2_header fastreview_reopen open_time "
check='^[[:space:]]*(([A-Za-z0-9_ ]*[: ][[:space:]]*)?(ok|PASS)|pass|RESULT)[[:space:]:]+[^[:space:]]'
summary='(ok|PASS|pass|RESULT)[[:space:]:]+\(?[0-9]+ fail'
measure=""
case "$measures" in *[[:space:]]"${name%_probe}"[[:space:]]*) measure=1 ;; esac
if [ "$code" = 0 ] && [ -n "$measure" ]; then
  echo "probe.sh: $name is a measure (no verdict line by design, probe.sh's measures): its exit is its run's end"
elif [ "$code" = 0 ] && ! { grep -E "$check" "$out" | grep -qvE "$summary"; } \
    && ! grep -qE '[1-9][0-9]* of [0-9]+ checks? pass|[1-9][0-9]* cases|lossless' "$out"; then
  echo "probe.sh: $name exited 0 with no check's result (no ok or PASS line with its check's words, no count of one or more), so it proved nothing: failed"
  code=4
fi
# Never ran, or never ran to its end, said apart from failed: at a load of
# 100+ heavy gives no slot in hours (exit 2, on stderr), and a gate that read
# only FAIL lines took a run that never began for a pass (2026-11-30).
if [ "$code" != 0 ] && [ -z "$watched" ]; then
  slot=$(grep -m1 -E '^(heavy: no slot within|gpu: no lease within) ' "$out")
  if [ -n "$slot" ]; then
    echo "probe.sh: $name NEVER RAN ($slot): nothing of it was checked"; code=2
  elif [ "$code" = 124 ]; then
    echo "probe.sh: $name NEVER RAN to its end: PROBE_TIMEOUT (${PROBE_TIMEOUT:-?} s) stopped it"
  elif [ "$code" -gt 128 ] && [ "$code" -lt 160 ]; then
    echo "probe.sh: $name NEVER RAN to its end: ended by signal $((code - 128)) (killed or crashed)"
  elif [ "$code" -gt 224 ]; then
    # heavy passes a job's death by a signal on as 256 minus the signal.
    echo "probe.sh: $name NEVER RAN to its end: ended by signal $((256 - code)) (killed or crashed)"
  fi
fi
oks=$(grep -cE '^[[:space:]]*(ok|PASS)([[:space:]:]|$)' "$out")
fails=$(grep -cE '^[[:space:]]*FAIL([[:space:]:]|$)' "$out")
# A FAIL line is a failure whatever the exit, as run_probes.sh reads it.
if [ "$code" = 0 ] && [ "$fails" -gt 0 ]; then
  echo "probe.sh: $name printed $fails FAIL line(s) (above) and exited 0, so it failed"
  code=1
fi
rm -f "$out"
if [ -s "$asked" ]; then
  echo "probe.sh: $name went round Outside to the desktop's opener, which would have opened these on the owner's screen, so it failed:"
  sed 's/^/  /' "$asked"
  [ "$code" = 0 ] && code=1
fi
# A folder made here goes when the probe passed, and stays to be read when
# it failed. One named by PROBE_DATA is the caller's.
if [ -n "$made" ]; then
  if [ "$code" = 0 ]; then rm -rf "$data"; else echo "probe.sh: its data kept in $data"; fi
fi
# The run's last line, its verdict and counts: a reader of FAIL counts alone
# never reads a run that failed as 0 FAIL (above, and the header).
if [ "$code" = 0 ]; then
  echo "probe.sh: $name: $oks ok, $fails FAIL: passed"
else
  [ "$fails" -gt 0 ] || fails=1
  echo "probe.sh: $name: $oks ok, $fails FAIL: failed (exit $code)"
fi
exit "$code"
}
