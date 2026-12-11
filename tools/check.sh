#!/usr/bin/env bash
# Everything that can be checked without a person looking at it.
#
#   tools/check.sh              the offline suite
#   tools/check.sh --network    also the checks that need the internet
#   tools/check.sh --lists      only whether every probe is in a list, that the site asks
#                               nothing in the browser's own dialogs, and that no call
#                               names a method that is not there (tools/callcheck.py), in seconds
#   tools/check.sh --dry-run    each check's command in the order it runs, none run
#
# Three layers, because they fail in different ways.
#
# The Python suite covers the offline pipeline: parsing LDraw, winding,
# connectivity, occupancy, the design validator. The Godot probes cover
# what only exists at run time — search ranking, whether a model
# survives a save, whether the step order can actually be followed,
# whether a part is the size it claims. And a parse check, which catches
# the class of mistake that makes every other check fail at once.
#
# Every probe in src/dev is run here, or named in tools/suite/out.txt with
# why not (anything that spends money, among others), and the run stops
# before it starts when one is in neither. A new probe goes on a line of its
# own in tools/suite/headless.txt, windowed.txt or out.txt.
set -uo pipefail
# Guarded: a cd that fails leaves the script running against
# whatever directory it was started from, which for a deploy means
# shipping something else entirely.
cd "$(dirname "$0")/.." || exit 1

# The lists, one probe a line: NAME, or NAME:ARGS for what it is given after
# its `--`, and from a # to the line's end a comment.
#   tools/suite/headless.txt   run headless, in that order
#   tools/suite/windowed.txt   run in a window by tools/probe.sh, in that order
#   tools/suite/out.txt        not run, each with why
# Files and not arrays here, which every unit adding a probe appended to on
# one line, so that any two of them conflicted: four were settled by hand on
# 2026-10-22. The files merge a probe at a time (tools/merge_lists.py), keeping
# both sides' new lines.
suite_list() { sed -E 's/(^|[[:space:]])#.*//; s/^[[:space:]]+//; s/[[:space:]]+$//; /^$/d' "tools/suite/$1.txt"; }
mapfile -t headless < <(suite_list headless)
mapfile -t windowed < <(suite_list windowed)
mapfile -t out < <(suite_list out)
# A probe in no list never ran: the lists were kept by hand, and 85 of 214
# were in none, two of them failing on main for days with nothing said
# (claude_undo, surface; 2026-10-22). So the run stops here, before it
# starts, naming each. And a name in a list with no probe of that name.
probes=$(ls src/dev/*_probe.gd | sed 's#^src/dev/##; s#_probe\.gd$##' | sort)
listed=$({ printf '%s\n' "${headless[@]%%:*}" "${windowed[@]%%:*}" "${out[@]}"
  # and those run by hand below, each by its script
  grep -v '^\s*#' tools/check.sh | grep -oE 'src/dev/[a-z0-9_]+_probe\.gd' \
    | sed 's#^src/dev/##; s#_probe\.gd$##'
  grep -oE '^\s*([A-Z_]+=[^ ]+ )*probe [a-z0-9_]+' tools/check.sh | awk '{print $NF}'
} | sort -u)
unlisted=$(comm -23 <(echo "$probes") <(echo "$listed"))
unknown=$(comm -13 <(echo "$probes") <(echo "$listed"))
# A union, as these merged until 2026-11-05, kept a line one side took out
# when the other added one beside it, and kept an edited line twice; a merge
# settled by hand still can. So a name twice in one list, or out and run
# both, stops the run as well.
twice=$({ printf '%s\n' "${headless[@]%%:*}" | sort | uniq -d
  printf '%s\n' "${windowed[@]%%:*}" | sort | uniq -d
  printf '%s\n' "${out[@]}" | sort | uniq -d
  comm -12 <(printf '%s\n' "${out[@]}" | sort -u) \
    <(printf '%s\n' "${headless[@]%%:*}" "${windowed[@]%%:*}" | sort -u)
} | sort -u)
# A script that is not a probe sharing a probe's name: tools/probe.sh NAME
# runs src/dev/NAME.gd first, so the probe never ran by that name (webload's
# export step all_order.gd beside all_order_probe.gd, 2026-10-30).
shadowed=$(for p in $probes; do [ -f "src/dev/$p.gd" ] && echo "$p"; done)
if [ -n "$unlisted$unknown$twice$shadowed" ]; then
  [ -z "$unlisted" ] || echo "check: in no list in tools/suite, so never run:" $unlisted
  [ -z "$unknown" ] || echo "check: listed in tools/suite, but no src/dev/NAME_probe.gd:" $unknown
  [ -z "$twice" ] || echo "check: twice in a list in tools/suite, or both out and run:" $twice
  [ -z "$shadowed" ] || echo "check: tools/probe.sh runs src/dev/NAME.gd, not the probe, for:" $shadowed "(rename the script)"
  echo "  put each probe on one line of tools/suite/headless.txt or windowed.txt, or of out.txt with why it is not"
  exit 1
fi
# The site and /admin ask and tell in their own dialog (web/kit.js ask and
# tell, docs/DESIGN_SYSTEM.md "Ask"), never the browser's confirm(), alert()
# or prompt(): those look like another program's and speak its language, and
# 28 of them were on the site and in the console until 2026-11-23 (owner:
# "not our consistent ui/ux modal dialog"). Each one named by file and line;
# a method of that name (this.confirm(), offered.prompt()) is not one.
# web/de, fr and es are made from the English (tools/site_lang.py).
natives=$({ git ls-files -co --exclude-standard -- 'web/*.js' 'web/*.mjs' 'web/*.html' 'api/*.js'; } \
  | grep -vE '^web/(de|fr|es)/' | sort -u \
  | xargs -r grep -nE '(^|[^.[:alnum:]_$])((window|globalThis|self|top|parent)\.)?(confirm|alert|prompt)\(' \
  | grep -vE '^[^:]+:[0-9]+:[[:space:]]*(//|\*|/\*)' \
  | grep -vE '^[^:]+:[0-9]+:[[:space:]]*(async[[:space:]]+)?(confirm|alert|prompt)\([^)]*\)[[:space:]]*\{')
if [ -n "$natives" ]; then
  echo "check: the browser's own dialog, where the site's ask or tell belongs (web/kit.js):"
  echo "$natives" | cut -c1-200 | sed 's/^/  /'
  exit 1
fi
# No call names a method that is not there. handkeep2 took Builder._lift_on_top
# out and left `builder._lift_on_top()` on a typed member and
# `_builder.call("_lift_on_top")` in a probe: Godot's own check passed both,
# and a release train went red on six probes (2026-11-26). Read over every
# script, as a removed method's callers are in scripts nobody touched; a
# deliberate one is marked `# callcheck: dynamic, why` (tools/callcheck.py).
if ! called=$(python3 tools/callcheck.py 2>&1); then
  echo "$called" | tail -40
  exit 1
fi
# No count said with an English "s" ("%d set%s"): German, French and Spanish
# drew one form for every count (plurals, 2026-12-04). Language.count and
# Counted, each an entry with a form for each count (tools/plural_check.py).
if ! plurals=$(python3 tools/plural_check.py 2>&1); then
  echo "$plurals" | tail -40
  exit 1
fi
# The app's look comes from its theme and nowhere else (docs/APP_DESIGN_SYSTEM.md):
# a control takes a role (theme_type_variation) from ui/theme, a dialog is a
# BwDialog. On 12-06 every unit had styled its own controls (the owner:
# panels and modals "inconsistent and ugly"): 1,736 colours, sizes and boxes
# set on one control at a time, 179 boxes drawn by hand and 97 places using
# the engine's own grey dialogs, in the app's code (src/ but its probes).
# So none of the three may grow; a unit that moves a screen onto the theme
# lowers the ceiling here in the same commit.
ratchet() {  # NAME CEILING PATTERN [GLOBS...]: one count of the app's code against its ceiling
  local name=$1 most=$2 pattern=$3; shift 3
  local now
  now=$(grep -rhoE "$pattern" src "$@" --exclude-dir=dev | wc -l)
  if [ "$now" -gt "$most" ]; then
    echo "check: $now $name in src/ (its probes aside), more than the $most there were: use the theme's roles and components instead (docs/APP_DESIGN_SYSTEM.md). In the files this branch changed:"
    # Those changed since pre261 and those not yet committed, with their counts.
    local base changed
    base=$(git merge-base HEAD origin/pre261 2>/dev/null || git rev-parse HEAD)
    changed=$( { git diff --name-only "$base" -- src; git ls-files -o --exclude-standard -- src; } | grep -v '^src/dev/' | sort -u)
    [ -z "$changed" ] || echo "$changed" | xargs -r grep -cHE "$pattern" 2>/dev/null | grep -v ':0$' | sed 's/^/  /'
    return 1
  fi
}
ratchet "colours, sizes and boxes set on one control (add_theme_*_override, theme_override_)" 1184 \
  'add_theme_[a-z_]+_override\(|theme_override_(colors|constants|fonts|font_sizes|icons|styles)/' \
  --include='*.gd' --include='*.tscn' || exit 1
ratchet "boxes drawn by hand (StyleBoxFlat.new, a StyleBoxFlat in a scene)" 86 \
  'StyleBoxFlat\.new\(|type="StyleBoxFlat"' --include='*.gd' --include='*.tscn' || exit 1
# The app makes none of the engine's dialogs (lookrules2, 12-07: 16 to 7, the
# rest words in comments). The 7 left are each about the one it cannot make
# itself, the file chooser (FileDialog, a ConfirmationDialog, where a desktop
# has no chooser of its own) and the questions that chooser asks itself
# (replace the file? a new folder's name), which are its internal children:
#   look.gd     the "AcceptDialog" theme type their faces come from; the OK of
#               one with a second button marked as the default
#   touch_sizing.gd  their words wrapped and buttons a fingertip tall, their
#               frame, a Cancel kept above the keyboard, their words read, a
#               menu told from a dialog
ratchet "uses of the engine's own dialogs (AcceptDialog, ConfirmationDialog)" 7 \
  '\b(AcceptDialog|ConfirmationDialog)\b' --include='*.gd' --include='*.tscn' || exit 1
# A texture asked for its image reads it back from the GPU, which on the web waits for a whole frame each time:
# Welcome back's twelve tiles held a returning visitor's first screen 2.7-20.6 s that way (rel-m415). Renders and
# captures need theirs; anything else keeps the Image it decoded (ModelLibrary.picture's "corner" meta).
ratchet "pictures read back from the GPU (get_image())" 23 '\.get_image\(\)' --include='*.gd' || exit 1
# --lists: only these, which a merge can ask in seconds.
case " $* " in *" --lists "*) echo "check: every probe in src/dev is in a list, the site asks in its own dialog, every call names a method that is there, and the app's hand-set looks did not grow"; exit 0 ;; esac
network=0 dry=0
for argument in "$@"; do
  case "$argument" in
    --network) network=1 ;;
    --dry-run) dry=1 ;;
    *) echo "check: unknown option $argument"; exit 2 ;;
  esac
done
# Never the person's own app data (~/.local/share/godot/app_userdata/
# Brickworks, their models and settings): a Godot left to the default
# XDG_DATA_HOME reads and writes there. doctor.sh's parse check ran so
# (2026-10-20), and check.sh relied on whoever called it. A run here gets
# a data folder of its own unless it was given one, and removes it when it
# ends: 25 left in /tmp, some 230 MB, filled the disk (2026-11-10). heavy
# runs this script again in its slot (below), so the folder is made in the
# run that does the work, whose exit removes it.
if [ -z "${BOX_HEAVY_HELD:-}" ] && [ -x "$HOME/.claude/claude-core/bin/heavy" ] && [ "$dry" = 0 ]; then
  :
elif [ -z "${XDG_DATA_HOME:-}" ] || [ "$XDG_DATA_HOME" = "$HOME/.local/share" ]; then
  XDG_DATA_HOME="$(mktemp -d "${TMPDIR:-/tmp}/brickworks-check-data.XXXXXX")"
  export XDG_DATA_HOME
  check_data=$XDG_DATA_HOME
  trap 'rm -rf -- "$check_data"' EXIT
  echo "  (app data for this run: $XDG_DATA_HOME)"
fi
# Nor the person's desktop, which this shell may carry: a run here opens no
# link and no folder (Outside, in the app), and no window falls back to
# their Wayland screen when its X11 will not open.
export BRICKWORKS_OPEN_NOTHING=1
unset WAYLAND_DISPLAY
# Nor their keyring: a key a check keeps goes to its data folder's file
# (KeyStore), unless a check asks for a keyring of its own by name.
export BRICKWORKS_KEYCHAIN=${BRICKWORKS_KEYCHAIN:-off}

# In this machine's queue for heavy jobs, where it has one. Several
# projects share the box, and the windowed probes starve above a load of
# about twelve: run beside another project's encode, the suite measures
# the encode. `heavy` waits for a slot and runs at batch priority.
heavy="$HOME/.claude/claude-core/bin/heavy"
if [ -z "${BOX_HEAVY_HELD:-}" ] && [ -x "$heavy" ] && [ "$dry" = 0 ]; then
  exec "$heavy" "$PWD/tools/check.sh" "$@"
fi

fail=0
# Checks that ran but left something out, which is neither a pass nor a
# failure and has to be said out loud either way.
skipped=0
# And checks that never finished. A run with one of these in it has not
# proven what it set out to, whatever the rest of it says.
unproven=0
# The checks that failed, counted for the last line (any FAIL below sets fail).
failed=0

run() {
  local label="$1"; shift
  # --dry-run: the command, each argument as the shell would read it back.
  if [ "$dry" = 1 ]; then printf '  dry   %s:' "$label"; printf ' %q' "$@"; echo; return; fi
  local output status took started=$SECONDS
  # Once, not twice. This used to run each probe a second time to read
  # its exit code, which doubled the slowest part of the suite to save
  # a variable.
  # Bounded, because a probe that hangs stops the whole run rather than
  # failing it. One did: it forced a draw from inside a frame, deadlocked
  # on a busy machine, and the suite sat at "on screen" until somebody
  # noticed. The windowed probes also starve on a machine shared with
  # other projects' suites — above about load twelve they wait for frames
  # that never come — and that is not a pass either. Ten minutes: a probe
  # that needs longer on a calm box is not in the suite (out, above).
  # And one that printed a script error and then fell quiet ends 120 s on,
  # failed (tools/probe_watch.py): a coroutine's error ends its function,
  # not Godot, which then idles to the bound (surface_probe, 12-03).
  output=$(timeout "${PROBE_SECONDS:-600}" python3 -I tools/probe_watch.py --label "check.sh: $label" \
    -- "$@" 2>&1); status=$?
  # Each line says how long, so a probe growing toward the bound is seen.
  took="($((SECONDS - started))s)"
  # Godot exits 0 when a script fails to parse. So a probe with a typo
  # in it reported as passing, and did so for as long as it took
  # somebody to read the file — the stability probe had not run since
  # `_grams` was renamed, and the suite called it ok every time.
  # Read from a here-string, never `echo | grep -q`: under pipefail grep -q
  # stops at its first match, echo dies of SIGPIPE on output past the pipe's
  # 64 KB, the pipe says 141, and the error it found reads as none.
  if grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script' <<< "$output"; then
    status=1
  fi
  # And a probe that skipped itself exits 0 having checked nothing, which
  # tools/probe.sh fails with 3: a joint check "passed" so with its parts'
  # exact shapes gone (2026-10-19). pages3 has a digit in its name.
  if [ "$status" = 0 ] && grep -qE '^[a-z0-9_ ]+probe: SKIPPED' <<< "$output"; then
    status=3
  fi
  # A full disk took what it wrote, whatever its exit (lookrules3, 12-07).
  if [ "$status" = 0 ] && grep -qE 'Errno 28|No space left on device' <<< "$output"; then
    status=1
  fi
  if [ "$status" = 124 ]; then
    # Nothing was proven either way, and it counts as a FAIL: a line of
    # dashes read as no failure, and "0 FAIL" from a run that never ended
    # was taken for a pass (phonelook2, 12-07).
    printf '  FAIL  %s NEVER RAN to its end: TIMED OUT after %ss\n' "$label" "${PROBE_SECONDS:-600}"
    printf '          nothing was proven. Check the load: these starve above about 12\n'
    unproven=$((unproven + 1))
    failed=$((failed + 1))
    fail=1
  elif [ "$status" = 0 ]; then
    printf '  ok    %s  %s\n' "$label" "$took"
  else
    printf '  FAIL  %s (exit %s)  %s\n' "$label" "$status" "$took"
    failed=$((failed + 1))
    # Godot says a crash and a script error in capitals, which this filter
    # once missed: bigmodel failed m87's suite with nothing said under it,
    # and passed alone (2026-10-19). Every probe ends on the same leak
    # lines, so those are left out; with nothing else, its last lines.
    said=$(grep -E 'FAIL|ERROR|Error|error|crash|signal|SKIPPED' <<< "$output" \
      | grep -vE 'were leaked at exit|RID allocations|object\.cpp' | head -8)
    [ -n "$said" ] || said=$(echo "$output" | tail -5)
    echo "$said" | sed 's/^/          /'
    fail=1
  fi
}

# probe NAME [ARGS...]: headless, ARGS given after the probe's `--`.
probe() {
  local name=$1; shift
  run "$name" godot --headless --path . --script "src/dev/${name}_probe.gd" ${1:+-- "$@"}
}

# Not probes, and the parse alone takes minutes: none of it in a dry run.
if [ "$dry" = 0 ]; then
  echo "── the project parses ──"
  # The class list in .godot is made from the tree, and a checkout that
  # reached its commit by a merge or a fast-forward keeps the old one. Main
  # at 2789cd0 "failed to parse" on five class names the last merges had
  # added (2026-10-16): the cache was stale, not the code. So it is brought
  # up to date first, and the parse reads the code.
  timeout 900 godot --headless --path . --import >/dev/null 2>&1
  # A parse error takes every probe down with it, and the message from a
  # probe that could not load says nothing about which file is wrong.
  parse=$(godot --headless --path . --quit 2>&1); parsed=$?
  if grep -qE 'SCRIPT ERROR|Parse Error' <<< "$parse"; then
    grep -E 'SCRIPT ERROR|Parse Error|at:' <<< "$parse" | head -10 | sed 's/^/  /'
    echo "  FAIL  the project does not parse — nothing below would mean anything"
    exit 1
  fi
  # A Godot that crashed or was killed says no error either: "no script
  # errors" only from a load that ran to its end.
  if [ "$parsed" != 0 ]; then
    tail -3 <<< "$parse" | sed 's/^/  /'
    echo "  FAIL  the project's load NEVER RAN to its end (godot exit $parsed), so its parse is unknown"
    exit 1
  fi
  echo "  ok    no script errors"

  echo "── the version ──"
  # One version, read from three places: VERSION, project.godot (which the
  # macOS and Windows packages take theirs from) and CHANGELOG.md. A release
  # with two of them disagreeing says one thing on the page and another in
  # the app.
  if ! python3 tools/release.py version; then
    fail=1
  fi

  echo "── python ──"
  # A machine with no pytest still runs the file. Ubuntu 24.04 ships no pip
  # and no ensurepip, and apt wants a password, so "install pytest" is not
  # something a check script can do on its own: tools/minitest.py runs the
  # same file instead. Tests that need numpy skip by name.
  if python3 -c 'import pytest' 2>/dev/null; then
    suite=(python3 -m pytest tests/ -q)
  else
    # Every test file, not a list: a list kept by hand had missed 12 of 31,
    # the library's and the site's contrast among them (2026-10-22).
    suite=(python3 tools/minitest.py tests/test_*.py)
  fi
  pyout=$("${suite[@]}" 2>&1); pystatus=$?
  # The verdict is printed either way, because a check that silently skipped
  # twenty-five measurements reads exactly like one that made them.
  verdict=$(echo "$pyout" | grep -oE '[0-9]+ passed[^(]*' | tail -1 | sed 's/ *$//')
  [ -n "$verdict" ] || verdict="no verdict line — read the output"
  if [ "$pystatus" = 0 ]; then
    printf '  ok    pipeline — %s\n' "$verdict"
    if echo "$verdict" | grep -q skipped; then
      skipped=$((skipped + 1))
      echo "$pyout" | grep '^SKIP' | sed 's/^SKIP  //;s/ —.*//' | sort -u \
        | head -3 | sed 's/^/          skipped: /'
    fi
  else
    printf '  FAIL  pipeline — %s\n' "$verdict"
    said=$(echo "$pyout" | awk -f tools/failures.awk)
    [ -n "$said" ] || said=$(echo "$pyout" | grep -E 'FAIL|Error|error' | head -10 | sed 's/^/  /')
    echo "$said" | sed 's/^/        /'
    fail=1
  fi
fi

echo "── godot probes ──"
for spec in "${headless[@]}"; do
  name=${spec%%:*}; args=()
  [ "$spec" = "$name" ] || read -r -a args <<< "${spec#*:}"
  probe "$name" "${args[@]}"
done
# Keys kept in the system's keychain (KeyStore), made-up ones, in a keyring
# of the run's own and never the person's: a D-Bus session with a GNOME
# Keyring of its own, gone when it ends.
run "keychain" tools/keyring_session.sh godot --headless --path . \
  --script src/dev/keychain_probe.gd

# Needs a real window: the previews are drawn by a SubViewport, and a
# headless run has no rendering device to draw them with. It flashes a
# window open for a few seconds, which is why it is last.
echo "── on screen ──"

# A window even when nobody is logged in.
#
# These need a rendering device. The desktop session is the obvious
# one and it is not always there: a run from a detached shell, or after
# the screen locks, or on a machine nobody is sitting at, finds no
# display and every one of them fails for a reason that has nothing to do with
# the code — "X11 Display is not available", which reads like a broken
# probe. Xvfb gives them one, and the pictures come out the same: a
# frame costs 124 ms there against 989 ms on the compositor, so it is
# faster as well.
#
# Xvfb cannot hand the GPU driver a buffer to present (it has no DRI3), so
# Godot quietly fell back to lavapipe there and drew on the CPU.
# MESA_VK_WSI_DEBUG=sw has Mesa copy each frame to Xvfb itself, and the
# real GPU draws: a 10-frame scene took 0.33 s of CPU against 8.6 s.
#
# Xvfb whenever there is one, then, and a desktop's display only where there
# is not: an agent's shell carries the owner's DISPLAY, and a window there
# is on their screen.
screen=()
if command -v xvfb-run >/dev/null 2>&1; then
  screen=(env MESA_VK_WSI_DEBUG=sw xvfb-run -a --server-args="-screen 0 1400x900x24")
elif ! timeout 5 xdpyinfo >/dev/null 2>&1; then
  echo "        no display and no xvfb-run — these will fail"
fi
# And on the GPU, under the box's lease. The godot wrapper draws in
# software unless the run holds it, so once the lease came in every window
# here drew on llvmpipe inside a CPU slot: at load 50, fifteen of them timed
# out with the box's GPU idle all day (2026-10-16). A lease is a window's
# own, two at a time across the box; `gpu` waits for one.
lease=()
if [ -x "$HOME/.claude/claude-core/bin/gpu" ]; then
  lease=("$HOME/.claude/claude-core/bin/gpu")
fi
screen=("${lease[@]}" "${screen[@]}")

run "colour" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/colour_probe.gd
# Whether a colour on screen is the colour it is (black was navy, and on
# the web every grey was white), and whether chrome, glitter, rubber and
# the other finishes are each drawn as themselves. Both ask the pixels;
# both leave pictures in shots/ worth a look. The plain `godot` here is
# the Compatibility renderer, which is the web build's.
run "true colour" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/true_colour_probe.gd
run "finishes" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/finish_probe.gd
# And whether a glossy face catching the light keeps its colour: the
# eleventh Orthanc's dark grey rock was drawn ringed in white.
run "highlights" "${screen[@]}" godot --path . --resolution 1200x800 \
  --script src/dev/highlight_probe.gd
# Same reason, and one more: the picture the assistant is shown only
# exists where there is something to draw with, so a headless suite
# would never once exercise the path the app actually takes.
run "model shot" "${screen[@]}" godot --path . --resolution 1200x800 \
  --script src/dev/shot_probe.gd
# The booklet: every picture drawn, framed on the model, a parts box with
# a picture of each part, callouts with arrows, the turn sign, the
# timeline's numbers. Leaves shots/booklet/*.html to open and look at.
run "booklet" "${screen[@]}" godot --path . --resolution 1200x800 \
  --script src/dev/booklet_probe.gd
# The design that froze the owner's computer: their 4,242-part Falcon Heavy,
# made through the connector's own answer_rpc in the real scene, every frame
# timed, then twice over and turned round.
run "a big design" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/freeze_probe.gd
run "axis gizmo" "${screen[@]}" godot --path . --resolution 1200x800 \
  --script src/dev/gizmo_probe.gd
# Also a window: what a dragged box catches depends on where each brick
# lands on screen, which needs a camera with a viewport to project into.
run "box select" "${screen[@]}" godot --path . --resolution 1200x800 \
  --script src/dev/marquee_probe.gd
# The view centred on the model's part of the window rather than on the
# window behind the columns, and every click still finding the part drawn
# under it, with either column folded: once in a laptop's window, and once
# at two pixels to the unit, which needs a screen bigger than most desktops.
run "centred on the model" "${screen[@]}" godot --path . --resolution 1280x720 \
  --script src/dev/centring_probe.gd
if command -v xvfb-run >/dev/null 2>&1; then
  run "centred, at 2x" "${lease[@]}" env MESA_VK_WSI_DEBUG=sw xvfb-run -a \
    --server-args="-screen 0 2600x1500x24" godot --path . --resolution 2560x1440 \
    --script src/dev/centring_probe.gd -- --ratio=2
fi
# And the one that asks whether the controls feel right rather than
# whether they are wired: it drives the real scene with the gestures a
# person reaches for by habit. It found left-drag placing a brick,
# which every binding test had passed over because there was no
# binding to test.
run "feel" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/feel_probe.gd
# Building by hand as a person does with Studio or Mecabricks: copy,
# paste, duplicate, move and turn a selection, select by colour or
# connection, hide, the edit bar, replace, mirror, the undo history, under
# a part and on side studs — every step a key or a click. Pictures in
# shots/handbuild/.
run "by hand" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/handbuild_probe.gd
# A tooltip never takes a click meant for what is under it: Account's Open
# in Claude over Disconnect Claude took the click every time on the web.
# The stacks alone: the sweep of every panel rests on each control in turn,
# half an hour in software, and is run by hand (building.md).
run "tooltips" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/tooltip_probe.gd -- --no-sweep
# Sub-assemblies as a kit is built: made, taken whole, copied and mirrored
# with the copies following an edit inside, nested, saved and read back.
# In a window, the smallest a laptop's is: it builds by clicking, and the
# model tree and the properties once covered the model there.
run "sub-assemblies" "${screen[@]}" godot --path . --resolution 1100x700 \
  --script src/dev/assembly_probe.gd
# A hose and a chain laid by clicking their connectors, a bend dragged and
# refused past what the tube goes round, undone; saved, reopened and
# reshaped from its pieces. Pictures in shots/flex/.
run "hose and chain" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/flex_ui_probe.gd
# Seeing inside: a room cut open with K and the strip's slider, x-ray of a
# part inside it and of a sub-assembly, a click reaching it through both,
# the timeline with both on, the booklet made with both on the same as with
# both off, and Orthanc timed. Pictures in shots/see_inside/.
run "see inside" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/see_inside_probe.gd
# The minifigure builder, used by clicking: slots, parts, colours, a
# name, Place in model, a click on a stud. Its live figure and its
# thumbnails are drawn, so it needs a window; it leaves pictures of the
# builder and of a row of figures in shots/minifig_*.png.
run "minifig builder" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/minifig_ui_probe.gd
# A picture still coming looks like it is coming: the bin's and the
# builder's tiles wait as placeholders, become their pictures without
# moving, are drawn in sight first, and say "no preview" for a part with
# no geometry. Drawn by a SubViewport, so a window. Pictures of each state
# in shots/placeholders/.
run "placeholders" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/placeholder_probe.gd
# The element maker pressed from the parts bin, its preview drawn, and
# made parts beside the library's: shots/element_dialog.png and
# shots/element_beside.png are worth a look.
run "make a part" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/element_shot_probe.gd
# Prints drawn in the figure builder with the mouse: a face, a jacket,
# trousers and a tile, saved, worn and placed. The canvas's live preview
# and the figure are drawn, so a window; shots/print_*.png are the proof.
run "draw a print" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/print_ui_probe.gd
# Prints and stickers on any part, from the parts bin: a photograph on a
# tile, a logo on a slope, a sticker across two tiles, saved and opened
# again. shots/studio_*.png are the proof.
run "prints and stickers" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/studio_ui_probe.gd
# A hairstyle and a club sculpted in the figure builder with the mouse,
# worn, held and placed; shots/mould_*.png are the proof.
run "make a mould" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/mould_ui_probe.gd
# A 3D model brought in and laid in bricks, by pressing I and clicking:
# its panel's picture of the model is drawn, so a window. shots/brickify_*.png.
run "brickify" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/brickify_ui_probe.gd
# A crane posed on its sliders and animated: each joint's angle read off
# the renderer's own copy, frame by frame, against the keys; the frames,
# the WebP and the MP4 kept. Pictures in shots/pose/.
run "pose and animate" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/pose_probe.gd
# Tools, Colour the hidden parts…: the parts nobody sees, found by drawing
# the model from 128 sides (a closed box's inside exactly, what is behind a
# gap or a window seen), coloured on the castle through the panel's Apply,
# the outside the same pixel for pixel from eight sides, one undo, and a
# real set asked about first. Pictures in shots/hidden_colours/.
run "hidden colours" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/hidden_colours_probe.gd
# With the assistant off, a complete CAD with no word of AI anywhere, and
# whole again when it is turned on. Never in the suite until 2026-10-19,
# when it was found failing on main: a picture's base64 in the booklet.
run "no AI" "${screen[@]}" godot --path . --resolution 1280x800 \
  --script src/dev/noai_probe.gd
run "no AI, then the assistant back" "${screen[@]}" godot --path . --resolution 1280x800 \
  --script src/dev/noai_probe.gd -- --assistant=on
# The window's commands as MCP tools again, with a window this time: a
# render comes back with its picture, and the picture and the booklet are
# written where Export writes (the probe's own folder, not Downloads).
run "the menus over MCP, on screen" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/app_tools_probe.gd
# Nothing in the builder can be used until someone is signed in: with
# nowhere to sign in (the deployment pointed at a dead port, so offline and
# free) the sign-in screen is up, a click places nothing and a key changes
# nothing; let in, the same click and key work. The real form against the
# real functions is the same probe with `-- live` (see account.md).
run "sign-in screen" "${screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/gate_probe.gd
# And whether the pointer says what the mouse will do. The shape is read
# back from the display server, and a headless one has no cursor at all:
# it answers "arrow" whatever was asked for, so this passes nothing there.
#
# On Xvfb even when there is a desktop, because it moves the system's
# pointer (see _move_to in the probe), and on a desktop that pointer is
# the hand of whoever is sitting at it.
cursor_screen=("${screen[@]}")
if command -v xvfb-run >/dev/null 2>&1; then
  cursor_screen=("${lease[@]}" env MESA_VK_WSI_DEBUG=sw xvfb-run -a --server-args="-screen 0 1400x900x24")
fi
run "cursors" "${cursor_screen[@]}" godot --path . --resolution 1400x900 \
  --script src/dev/cursor_probe.gd
# Nothing drawn while nothing changes, and every change drawn: a turn
# easing to rest, a drag, an edit, each step of the build animation, the
# ghost, a lit button, a part's picture. The app drew every frame for
# nobody. On Xvfb for the same reason as the cursors: it moves the pointer.
# At the browser checks' window size: at 1400 x 900 a shimmering tile the
# bin clipped away was off the window, and at 1280 x 860 it drew every frame.
run "draws only what changed" "${cursor_screen[@]}" godot --path . --resolution 1280x860 \
  --script src/dev/idle_probe.gd
# ...and on a big model, where work a few frames long that redraws the
# window for nothing is seconds of drawing in software: the first part in
# hand drew the castle for 23 s with the pointer still.
run "draws only what changed, big" "${cursor_screen[@]}" godot --path . --resolution 1280x860 \
  --script src/dev/idle_probe.gd -- --model=res://models/castle.ldr
# And the rest, each in the window its header asks for.
for spec in "${windowed[@]}"; do
  name=${spec%%:*}; args=()
  [ "$spec" = "$name" ] || read -r -a args <<< "${spec#*:}"
  args=("${args[@]/#@out/$XDG_DATA_HOME/$name}")
  run "$name" tools/probe.sh "${name}_probe" "${args[@]}"
done

# Two processes and a socket between them, which is a different kind of
# failure from anything a single probe can have: the app's half can be
# perfect while the relay answers tools/list with an empty array, and a
# session then sees a server with no tools and nothing to explain it.
echo "── over MCP ──"
run "a session drives the app" python3 tools/mcp_check.py

if [ "$network" = 1 ]; then
  echo "── network ──"
  # The store (.env's PARTS_URL) as this machine's copy of it serves it, over
  # HTTP as the bucket does: each object from Supabase at most once, which
  # bills every byte it serves (tools/web/storage_mirror.mjs).
  parts_url=$(sed -n 's/^PARTS_URL=//p' .env 2>/dev/null | tr -d "\"'")
  if [ "$dry" = 0 ]; then
    mirror_said=$(mktemp "${TMPDIR:-/tmp}/storage-mirror.XXXXXX")
    node tools/web/storage_mirror.mjs serve > "$mirror_said" 2>&1 < /dev/null &
    mirror=$!
    for _ in $(seq 100); do grep -q '^http' "$mirror_said" && break; sleep 0.1; done
    mirrored=$(grep -m1 '^http' "$mirror_said")
    [ -n "$mirrored" ] && parts_url=$mirrored || echo "  (no copy of the store: $(head -c 300 "$mirror_said"); the bucket itself)"
  fi
  PARTS_URL=$parts_url probe remote
  probe reference_lookup
  PARTS_URL=$parts_url run "open (over the wire)" godot --path . --script src/dev/open_probe.gd
  # The model library as the app opens it, from the store, and the gallery as
  # a session reads it, from the hosted gallery.
  run "the library from the store" godot --headless --path . \
    --script src/dev/library_open_probe.gd -- --base="$parts_url"
  if [ "$dry" = 0 ]; then
    kill "$mirror" 2>/dev/null; wait "$mirror" 2>/dev/null
    grep 'storage mirror:' "$mirror_said"; rm -f "$mirror_said"
  fi
  probe gallery_tool
fi

[ "$dry" = 0 ] || exit 0
echo ""
if [ "$unproven" != 0 ]; then
  # Said first and counted as a failure of the run, because "everything
  # else passed" about a run that could not finish is how a hang gets
  # read as a pass.
  echo "$unproven check(s) NEVER FINISHED — nothing is proven about them  (${SECONDS}s)"
  echo "  if the machine is busy, run them again when it is not:"
  echo "    uptime; tools/check.sh"
fi
# The last line counts every failure, a check that never finished among
# them: never "0 FAIL" for a run that failed.
[ "$fail" = 0 ] || [ "$failed" -gt 0 ] || failed=1
if [ "$fail" = 0 ]; then
  if [ "$skipped" = 0 ]; then
    echo "all checks pass, 0 FAIL  (${SECONDS}s)"
  else
    echo "checks pass, 0 FAIL, $skipped of them with tests skipped  (${SECONDS}s)"
  fi
else
  never=""; [ "$unproven" = 0 ] || never=", $unproven of them NEVER FINISHED"
  echo "something failed: $failed FAIL$never  (${SECONDS}s)"
fi
exit $fail
