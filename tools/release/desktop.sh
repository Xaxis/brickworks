#!/bin/bash
# desktop.sh: the desktop app for Linux, macOS and Windows from one commit, in one command.
#
#   tools/release/desktop.sh VERSION [--ref=REF] [--notes=FILE] [--sign] [--plan]
#       Builds REF (default origin/main) as VERSION in a worktree of its own,
#       .claude/worktrees/desk-VERSION, with that commit's own tools:
#       - the version commit, when REF is not already VERSION (local, never pushed),
#         its section opening with --notes' paragraph: the words a person reads
#         first in the release's notes, the update feed and the download page.
#         [Unreleased] is the web's changelog, where they would show before the
#         release is out. A release whose section opens on a heading is refused
#         before anything is built (0.20.0's first opened on "### Added");
#       - the three exports at once, each platform a heavy job of its own
#         (release.py build --parallel): AppImage, .deb and tar.xz; a universal
#         disk image to drag to Applications, ad-hoc signed; the NSIS per-user
#         installer; and the two zips kept for one release;
#       - beside the build, the editor at the same commit renders the car at
#         Best: the picture the package's Best is held to, so a look changed
#         on purpose is never judged against a stale one (it says when the
#         committed tools/release/best_car.png has gone stale);
#       - SHA256SUMS checked, latest.json signed and checked, releases.json, all
#         written beside the packages and uploaded nowhere;
#       - every Linux smoke at once: the tar.xz in a window, path-traced Best
#         held to the editor's; the AppImage; then the .deb with GNOME's
#         thumbnailer; and the update chain: the last release's AppImage
#         (fetched, its SHA-256 checked) served a signed test feed of this
#         build, through every refusal to Update and restart;
#       - macOS and Windows read back here, as nothing of theirs runs on this
#         machine: the disk image's slices, signatures and bundle; the
#         installer's own script and files decoded (no Wine: the owner, 12-10);
#       - dist/VERSION/summary.txt: a line per step, the per-system table,
#         what only a real Mac and Windows prove, and READY desk-VERSION or
#         NOT READY.
#       Exit 0 only when every step held. It uploads, publishes, tags and links
#       nothing: publishing is docs/RELEASING.md's steps 4 to 7, by hand, once
#       the owner turns desktop on (the download page says coming soon, 11-07).
#   tools/release/desktop.sh VERSION --resume[=STEP,STEP]
#       The build in .claude/worktrees/desk-VERSION checked again, not built
#       again: the steps that failed (or those named, of sums, latest,
#       releases, readback-macos, readback-windows, smoke-tar.xz,
#       smoke-AppImage, smoke-deb, update-chain, best-reference) run with that
#       worktree's tools, their lines in the summary replaced, and
#       summary.txt written again, READY only when every step's last run held.
#   tools/release/desktop.sh nightly [--ref=REF] [--plan]
#       The same from origin/pre261 as 0.0.MDD (0.0.1206 on 6 December), a
#       throwaway that never ships, its changelog section opening with the
#       merges since the last published release (release.py notes --nightly),
#       as a release's opens with --notes. The build moves to build/desktop-nightly/
#       (the last 3 kept), the worktree goes, and build/desktop-nightly/status
#       holds one line: what was built and whether it is fit to ship.
#   tools/release/desktop.sh status          that line, and the builds kept
#   tools/release/desktop.sh install-timer [HH:MM]
#       the systemd user timer that runs nightly each day (default 03:30, this
#       machine's time: before brickworks-nightly's 18:00 battery takes the queue)
#
#   Signing is on by itself for each system whose identities .env holds
#   (docs/SIGNING.md): macOS with APPLE_SIGN_P12, APPLE_SIGN_P12_PASSWORD and
#   APPLE_NOTARY_KEY, _KEY_ID and _ISSUER (Developer ID, hardened runtime,
#   notarised and stapled, through rcodesign); Windows with AZURE_TENANT_ID,
#   AZURE_CLIENT_ID, AZURE_CLIENT_SECRET, AZURE_SIGNING_ENDPOINT,
#   AZURE_SIGNING_ACCOUNT and AZURE_SIGNING_PROFILE (Azure Trusted Signing,
#   through jsign) or a WINDOWS_SIGN_COMMAND of the owner's. Half a set is
#   refused. Without them: ad hoc on macOS and unsigned on Windows, said as
#   "unsigned: no ..." in the plan and the summary.
#   --sign      refuse to build unless both systems will be signed.
#   --unsigned  sign nothing, whatever .env holds.
#   --plan   say what it would do, and do nothing.
#
# The run's own heavy jobs queue like any others (BOX_HEAVY_WAIT 6 h); desktop.sh
# itself takes no slot. Measured: docs/RELEASING.md, "Cutting one".
set -u
REPO=${BW_REPO:-$(dirname "$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)")}
[ -d "$REPO/.git" ] || { echo "desktop: run it in the Brickworks checkout, or set BW_REPO" >&2; exit 2; }
NIGHTLY=${BW_DESK_NIGHTLY:-$REPO/build/desktop-nightly}
KEEP=${BW_DESK_KEEP:-3}
export BOX_HEAVY_WAIT=${BOX_HEAVY_WAIT:-21600}

say() { printf '%s\n' "$*"; }
die() {
  say "desktop: $*" >&2
  if [ "${KIND:-}" = nightly ] && [ -z "${PLAN:-}" ]; then
    mkdir -p "$NIGHTLY"
    say "$(date -u +%FT%TZ) desktop nightly ${VERSION:-} of ${REF:-}: NOT READY: $*" > "$NIGHTLY/status"
    # A night's worktree goes with it: the next night's has another name.
    [ -n "${CREATED:-}" ] && git -C "$REPO" worktree remove --force "$WT" && git -C "$REPO" branch -D -q "$NAME"
  fi
  exit 2
}

# An identity by name, in the shell or in .env; its value is never read here.
have() { [ -n "${!1:-}" ] || grep -Eq "^(export )?$1=." "$REPO/.env" 2>/dev/null; }

usage() { sed -n '2,/^set -u/p' "${BASH_SOURCE[0]}" 2>/dev/null | sed '$d' | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

KIND='' VERSION='' REF='' SIGN='' UNSIGNED='' PLAN='' RESUME='' NOTES=''
# The steps a resume may run again: what checks a build, never the build.
CHECKS=" sums latest releases readback-macos readback-windows smoke-tar.xz smoke-AppImage smoke-deb update-chain best-reference desk-files "
case "${1:-}" in
  ""|-h|--help|help) usage 0 ;;
  status)
    [ -r "$NIGHTLY/status" ] && cat "$NIGHTLY/status" || say "no desktop nightly has run (tools/release/desktop.sh install-timer)"
    for kept in "$NIGHTLY"/2*/; do
      [ -d "$kept" ] && say "  ${kept%/}: $(tail -n 1 "$kept/summary.txt" 2>/dev/null)"
    done
    exit 0 ;;
  install-timer)
    at=${2:-03:30}
    case "$at" in [0-2][0-9]:[0-5][0-9]) ;; *) die "install-timer HH:MM" ;; esac
    u=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user
    launcher=${XDG_DATA_HOME:-$HOME/.local/share}/brickworks/desktop-nightly.sh
    mkdir -p "$u" "$(dirname "$launcher")"
    # The night runs the desktop.sh of the commit it builds, read from git,
    # and nothing of this checkout's working tree. BW_DESK_FROM (a ref) and
    # BW_DESK_ARGS (--plan) can be set in ~/.config/brickworks/desktop-nightly.env.
    printf '%s\n' '#!/bin/bash' \
      "# Written by tools/release/desktop.sh install-timer; run by brickworks-desktop-nightly.service." \
      "cd '$REPO' || exit 1" \
      'from=${BW_DESK_FROM:-origin/pre261}' \
      'git fetch -q origin' \
      'script=$(mktemp --suffix=-desktop.sh)' \
      'trap '"'"'rm -f "$script"'"'"' EXIT' \
      'if ! git show "$from:tools/release/desktop.sh" > "$script" 2>/dev/null; then' \
      "  mkdir -p '$NIGHTLY'" \
      "  echo \"\$(date -u +%FT%TZ) desktop nightly: \$from has no tools/release/desktop.sh yet\" > '$NIGHTLY/status'" \
      '  exit 0' \
      'fi' \
      '# Nothing of Windows'"'"' runs on this machine (the owner, 12-10): a desktop.sh from before' \
      '# desktopback installed the Windows installer under Wine, fetching Wine to do it.' \
      "if grep -qE '^ *step smoke-setup[.]exe ' \"\$script\"; then" \
      "  mkdir -p '$NIGHTLY'" \
      "  echo \"\$(date -u +%FT%TZ) desktop nightly: \$from's desktop.sh still runs the Windows installer under Wine; not run\" > '$NIGHTLY/status'" \
      '  exit 0' \
      'fi' \
      "BW_REPO='$REPO' bash \"\$script\" nightly --ref=\"\$from\" \${BW_DESK_ARGS:-}" > "$launcher"
    printf '%s\n' "[Unit]" "Description=Brickworks: the desktop app for Linux, macOS and Windows from pre261 (tools/release/desktop.sh nightly)" "" \
      "[Service]" "Type=oneshot" "WorkingDirectory=$REPO" \
      "EnvironmentFile=-%h/.config/brickworks/desktop-nightly.env" \
      "ExecStart=/bin/bash $launcher" "TimeoutStartSec=8h" > "$u/brickworks-desktop-nightly.service"
    printf '%s\n' "[Unit]" "Description=Brickworks desktop build each night" "" "[Timer]" "OnCalendar=*-*-* $at:00" "Persistent=false" "" \
      "[Install]" "WantedBy=timers.target" > "$u/brickworks-desktop-nightly.timer"
    systemctl --user daemon-reload && systemctl --user enable --now brickworks-desktop-nightly.timer \
      && systemctl --user list-timers brickworks-desktop-nightly.timer --no-pager | head -2
    exit $? ;;
  # The machine's own date, as release.py version --set dates the changelog.
  nightly) KIND=nightly; VERSION=0.0.$(date +%-m%d); REF=origin/pre261 ;;
  [0-9]*.[0-9]*.[0-9]*) KIND=release; VERSION=$1; REF=origin/main ;;
  *) usage 2 ;;
esac
shift
for arg in "$@"; do
  case "$arg" in
    --ref=*) REF=${arg#--ref=} ;;
    --notes=*) NOTES=$(realpath -e "${arg#--notes=}") && [ -s "$NOTES" ] || die "--notes: no paragraph in ${arg#--notes=}" ;;
    --sign) SIGN=1 ;;
    --unsigned) UNSIGNED=1 ;;
    --plan) PLAN=1 ;;
    --resume) RESUME=failed ;;
    --resume=*) RESUME=${arg#--resume=} ;;
    *) die "unknown argument $arg (tools/release/desktop.sh --help)" ;;
  esac
done
[ "$KIND" = nightly ] && [ -n "$SIGN" ] && die "a nightly is never signed: it never ships"
[ "$KIND" = nightly ] && [ -n "$RESUME" ] && die "a nightly is never resumed: the next night builds again"
[ -n "$NOTES" ] && [ -n "$RESUME" ] && die "--notes goes into a build's version commit; a resume builds nothing"
[[ $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "$VERSION is not X.Y.Z (numbers only: a Mac bundle's version and Windows' four parts take nothing else)"

# Signing turns on by itself once the owner's identities are in .env
# (docs/SIGNING.md), each system on its own: macOS with the whole Developer ID
# set (the certificate and the App Store Connect key that notarises: signed
# but not notarised, a Mac still warns), Windows with Azure Trusted Signing's
# names or a WINDOWS_SIGN_COMMAND of the owner's. Half a set is refused, so a
# release is never signed in a way that still warns. --sign requires both;
# --unsigned and a nightly sign nothing.
MAC_NAMES="APPLE_SIGN_P12 APPLE_SIGN_P12_PASSWORD APPLE_NOTARY_KEY APPLE_NOTARY_KEY_ID APPLE_NOTARY_ISSUER"
AZURE_NAMES="AZURE_TENANT_ID AZURE_CLIENT_ID AZURE_CLIENT_SECRET AZURE_SIGNING_ENDPOINT AZURE_SIGNING_ACCOUNT AZURE_SIGNING_PROFILE"
missing() { local name; for name in "$@"; do have "$name" || printf '%s ' "$name"; done; }
mac_missing=$(missing $MAC_NAMES) azure_missing=$(missing $AZURE_NAMES)
mac_sign='' win_sign=''
if [ "$KIND" != nightly ] && [ -z "$UNSIGNED" ]; then
  if [ -z "$mac_missing" ]; then mac_sign=1
  elif [ "$mac_missing" != "$MAC_NAMES " ]; then die "macOS: half a Developer ID set in .env, no ${mac_missing% } (docs/SIGNING.md)"
  fi
  if have WINDOWS_SIGN_COMMAND || [ -z "$azure_missing" ]; then win_sign=1
  elif [ "$azure_missing" != "$AZURE_NAMES " ]; then die "Windows: half an Azure Trusted Signing set in .env, no ${azure_missing% } (docs/SIGNING.md)"
  fi
fi
if [ -n "$SIGN" ]; then
  [ -n "$mac_sign" ] || die "--sign: no Developer ID set in the shell or .env: ${mac_missing% } (docs/SIGNING.md)"
  [ -n "$win_sign" ] || die "--sign: no Azure Trusted Signing set or WINDOWS_SIGN_COMMAND in the shell or .env (docs/SIGNING.md)"
fi
grep -Eq '^(export )?WINDOWS_SIGN_COMMAND=.*osslsigncode' "$REPO/.env" 2>/dev/null && [ -n "$win_sign" ] \
  && ! command -v osslsigncode >/dev/null && die "WINDOWS_SIGN_COMMAND runs osslsigncode, which is not installed"
if [ -n "$mac_sign$win_sign" ]; then export BRICKWORKS_RELEASE_SIGN=1; else export BRICKWORKS_RELEASE_SIGN=0; fi
signing="macOS: $([ -n "$mac_sign" ] && echo "signed with the Developer ID, notarised and stapled (rcodesign)" \
  || echo "unsigned: no Developer ID in .env (ad hoc: Open Anyway at first launch)"); Windows: $([ -n "$win_sign" ] \
  && { have WINDOWS_SIGN_COMMAND && echo "signed by WINDOWS_SIGN_COMMAND" || echo "signed by Azure Trusted Signing (jsign)"; } \
  || echo "unsigned: no Azure Trusted Signing in .env (SmartScreen asks once)")"

NAME=desk-$VERSION
WT=$REPO/.claude/worktrees/$NAME
VERSION_COMMIT=
if [ -n "$RESUME" ]; then
  # The commit the build was made from, as it made it: below its version
  # commit, when it made one.
  [ -s "$WT/build/desk/steps" ] && [ -d "$WT/dist/$VERSION" ] \
    || die "no build of $VERSION to resume in $WT: tools/release/desktop.sh $VERSION builds one"
  SHA=$(git -C "$WT" rev-parse HEAD) || die "no commit in $WT"
  case "$(git -C "$WT" log -1 --format=%s)" in
    "Desktop $VERSION of "*) VERSION_COMMIT=${SHA:0:9}; SHA=$(git -C "$WT" rev-parse HEAD~1) ;;
  esac
  REF="$NAME (resumed)"
  if [ "$RESUME" = failed ]; then
    RESUME=$(awk '$2 != 0 { printf "%s%s", sep, $1; sep = "," }' "$WT/build/desk/steps")
    [ -n "$RESUME" ] || die "every step of $NAME held already: nothing to resume"
  fi
  for name in ${RESUME//,/ }; do
    case "$CHECKS" in *" $name "*) ;; *) die "$name is not a step a resume runs (one of:$CHECKS)" ;; esac
  done
else
  case "$REF" in origin/*) git -C "$REPO" fetch -q origin "${REF#origin/}" || die "could not fetch $REF" ;; esac
  SHA=$(git -C "$REPO" rev-parse --verify -q "$REF^{commit}") || die "no commit $REF"
fi
SHORT=${SHA:0:9}
on_main=no; git -C "$REPO" merge-base --is-ancestor "$SHA" origin/main 2>/dev/null && on_main=yes
case "$KIND" in
  nightly) publishable="no: a nightly never ships" ;;
  *) [ $on_main = yes ] && publishable="once the owner turns desktop on (docs/RELEASING.md, steps 4-7, by hand)" \
       || publishable="no: $SHORT is not on origin/main, and a release ships only what the site has run" ;;
esac

say "desktop: Brickworks $VERSION ($KIND) from $REF = $SHORT, on origin/main: $on_main"
if [ -n "$RESUME" ]; then
  say "  resumed: ${RESUME//,/, } run again in ${WT#"$REPO"/} with its own tools, nothing built;"
  say "  their lines in dist/$VERSION/summary.txt replaced and the verdict written again"
else
  say "  1. the worktree .claude/worktrees/$NAME at $SHORT, and the version commit there if $SHORT is not $VERSION already${NOTES:+, its section opening with ${NOTES#"$REPO"/}}"
  [ "$KIND" = release ] && say "     refused before any build if $VERSION's section opens on a heading, not a paragraph a person reads first"
  [ "$KIND" = nightly ] && [ -z "$NOTES" ] && say "     its section opening with the merges since the last published release (release.py notes --nightly)"
  say "  2. release.py build --parallel: staged once, then linux, mac and windows each a heavy job of its own"
  say "     beside it: the worktree imported and the editor's Best of the car, the picture the package's is held to"
  say "  3. SHA256SUMS checked; latest.json signed and checked; releases.json; all beside the packages, uploaded nowhere"
  say "  4. at once: smoke tar.xz --window (Best against the editor's), AppImage, then .deb; the update chain from the"
  say "     last release's AppImage; macOS and Windows read back (the disk image; the installer's script and files)"
  say "  5. dist/$VERSION/summary.txt$([ "$KIND" = nightly ] && echo ", kept in ${NIGHTLY#$REPO/}/ (the last $KEEP) with a status line; the worktree removed")"
fi
say "  signing: $signing"
say "  publishable: $publishable"
say "  nothing is uploaded, published, tagged or linked"
[ -n "$PLAN" ] && exit 0

mkdir -p "$REPO/build"
exec 9> "$REPO/build/desktop.lock"
flock -n 9 || die "another desktop build is running on this machine ($REPO/build/desktop.lock)"
STARTED=$(date +%s)
[ "$KIND" = nightly ] && mkdir -p "$NIGHTLY" \
  && say "$(date -u +%FT%TZ) desktop nightly $VERSION of $REF $SHORT: running since $(date -u +%H:%MZ)" > "$NIGHTLY/status"

# -- the worktree, at the commit --------------------------------------------
if [ "$KIND" = nightly ]; then
  # A night that was killed part way leaves its worktree; this one holds the
  # lock, so no other desktop build is using any.
  for old in "$REPO"/.claude/worktrees/desk-0.0.*; do
    [ -d "$old" ] || continue
    git -C "$REPO" worktree remove --force "$old" && git -C "$REPO" branch -D -q "$(basename "$old")"
  done
fi
if [ -z "$RESUME" ]; then
  [ -e "$WT" ] && die "$WT is there already: publish that build or retire it (tools/release/retire_wt.sh $NAME), resume its checks (--resume), or build another version"
  if git -C "$REPO" rev-parse -q --verify "refs/heads/$NAME" >/dev/null; then
    # A release's branch may hold a version commit that main has not taken yet.
    [ "$KIND" = nightly ] || die "the branch $NAME is there already: merge its version commit or delete it, then build again"
    git -C "$REPO" branch -D -q "$NAME"
  fi
  git -C "$REPO" worktree add -q -b "$NAME" "$WT" "$SHA" || die "git worktree add $WT failed"
  CREATED=1
  # The untracked library and keys a build reads, from the main checkout, as release_wt.sh links them.
  for d in assets/generated vendor node_modules; do ln -sfnT "$REPO/$d" "$WT/$d"; done
  ln -sfn "$REPO/.env" "$WT/.env"
  ln -sfnT "$REPO/tools/web/node_modules" "$WT/tools/web/node_modules"
fi
cd "$WT" || die "no $WT"
LOGS=$WT/build/desk
mkdir -p "$LOGS"
STEPS=$LOGS/steps
OUT=$WT/dist/$VERSION
if [ -n "$RESUME" ]; then
  # The steps run again lose their old lines; every other line stays as it ran.
  awk -v again=",$RESUME," 'index(again, "," $1 ",") == 0' "$STEPS" > "$STEPS.kept" && mv "$STEPS.kept" "$STEPS"
else
  : > "$STEPS"
fi
# Whether step [name] runs: every step of a build, only the named ones of a resume.
runs() { [ -z "$RESUME" ] || case ",$RESUME," in *",$1,"*) true ;; *) false ;; esac; }

# step NAME CMD...: run it, its output in $LOGS/NAME.log, "NAME EXIT SECONDS" in $STEPS.
step() {
  local name=$1 t0
  shift
  t0=$(date +%s)
  say "── $name, $(date -u +%H:%M:%SZ) ──"
  "$@" > "$LOGS/$name.log" 2>&1 < /dev/null
  local code=$?
  printf '%s %s %s\n' "$name" "$code" "$(( $(date +%s) - t0 ))" >> "$STEPS"
  say "   $name: exit $code in $(( $(date +%s) - t0 )) s: $(grep -v '^ *$' "$LOGS/$name.log" | tail -n 1)"
  return $code
}

# The update chain's old copy: the last release's AppImage, which installed
# copies run today, fetched once and held to web/releases.json's SHA-256
# (release.py previous); then tools/update_check.py serves it a signed test
# feed of this build and drives it through every refusal to Update and restart.
update_chain() {
  local old heavy=$HOME/.claude/claude-core/bin/heavy
  old=$(python3 tools/release.py previous --kind=AppImage | tail -n 1) && [ -s "$old" ] || return 1
  say "the copy people have: $old, its SHA-256 the one web/releases.json gives"
  [ -x "$heavy" ] || heavy=
  ${heavy:+"$heavy"} python3 tools/update_check.py run --old "$old" \
    --new "$OUT/$P-linux-x86_64.AppImage" --log="$LOGS/update-app.log"
}

# A nightly's section says what it is: pre261's [Unreleased] is empty whenever
# a release has just taken it, and `release.py version` rightly refuses a
# section that says nothing (12-20's nightly stopped there, 8 minutes in). Its
# words are its own, from the merges since the last published release.
if [ -z "$RESUME" ] && [ "$KIND" = nightly ] && [ -z "$NOTES" ]; then
  NOTES=$LOGS/notes.txt
  python3 tools/release.py notes --nightly HEAD > "$NOTES" 2> "$LOGS/notes.log" && [ -s "$NOTES" ] \
    || die "release.py notes --nightly wrote nothing ($LOGS/notes.log)"
fi
if [ -z "$RESUME" ] && [ "$(cat VERSION)" != "$VERSION" ]; then
  step version-set python3 tools/release.py version --set "$VERSION" ${NOTES:+--notes="$NOTES"} || die "release.py version --set $VERSION failed ($LOGS/version-set.log)"
  author=$(bash tools/release/author.sh) || die "no commit author (tools/release/author.sh)"
  git -c user.name=Xaxis -c "user.email=$author" commit -q -m "Desktop $VERSION of $SHORT: the version a build needs, on a local branch that is never pushed" \
    -- VERSION project.godot CHANGELOG.md || die "the version commit failed"
  VERSION_COMMIT=$(git rev-parse --short=9 HEAD)
fi
# A release's words for a person, before anything is built: its section's
# opening paragraph, which its notes, the feed and the download page read
# first. Refused, the worktree this run made goes, so the next run can start.
if [ -z "$RESUME" ] && [ "$KIND" = release ]; then
  unmade() { cd "$REPO" && git worktree remove --force "$WT" && git branch -D -q "$NAME"; }
  [ -n "$NOTES" ] && [ -z "$VERSION_COMMIT" ] && { unmade; die "--notes: $SHORT is $VERSION already, its section as it was written"; }
  if ! python3 tools/release.py version --opening "$VERSION" > "$LOGS/opening.log" 2>&1; then
    said=$(cat "$LOGS/opening.log"); unmade; die "${said#*FAIL  }"
  fi
fi

# -- the editor's Best, beside the build ----------------------------------------
# The smoke holds the package's path-traced Best to the editor's at this very
# commit: the committed tools/release/best_car.png goes stale whenever Best's
# look changes on purpose (desktopship, 12-06: the package scored SSIM 0.889
# against it and 1.000 against the editor at its own commit). The editor needs
# this worktree imported; the build stages and imports a copy of its own.
BEST=$LOGS/best-editor.png
best_job=
# And the person's own file, which this worktree's code saves: a model opened
# from a file, edited and saved, holds the edit in that file. 0.20.0's first
# build wrote a hidden copy and never the file (desktopwalk #1, 12-15), and no
# step here saw it: the smokes write back only what they opened, unedited.
if runs best-reference || runs desk-files; then
  ( step import bash tools/fresh_import.sh || exit 1
    if runs best-reference; then step best-reference python3 tools/release.py best-reference --out="$BEST"; fi
    if runs desk-files; then step desk-files bash tools/probe.sh desk_files_probe; fi ) &
  best_job=$!
fi

# -- build -------------------------------------------------------------------
ok=1
if [ -n "$RESUME" ]; then
  # A resume checks the packages there are, never ones a failed build left.
  awk '$1 == "build" && $2 == 0 { found = 1 } END { exit !found }' "$STEPS" \
    || die "$NAME's build itself did not hold: build again, a resume only checks"
elif step version python3 tools/release.py version; then
  # Godot's own data for this build, with the machine's export templates in it.
  templates=${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates
  mkdir -p "$LOGS/xdg/godot"
  ln -sfnT "$templates" "$LOGS/xdg/godot/export_templates"
  XDG_DATA_HOME=$LOGS/xdg step build python3 tools/release.py build --parallel || ok=
else
  ok=
fi

# -- what it made, checked ----------------------------------------------------
P=Brickworks-$VERSION
if [ -n "$ok" ]; then
  runs sums && step sums bash -c "cd '$OUT' && sha256sum -c SHA256SUMS"
  runs latest && step latest bash -c "python3 tools/release.py latest --write && python3 tools/release.py latest --check '$OUT/latest.json'"
  runs releases && step releases python3 tools/release.py manifest --local --out="$OUT/releases.json"
  rb_args=(); [ -n "$mac_sign" ] && rb_args=(--developer-id)
  win_args=(); [ -n "$win_sign" ] && win_args=(--developer-id)
  runs readback-macos && step readback-macos python3 tools/release.py readback "$OUT" --system=macos "${rb_args[@]}"
  [ -n "$best_job" ] && wait "$best_job"
  best_args=(); [ -s "$BEST" ] && best_args=(--best-reference="$BEST") && cp "$BEST" "$OUT/best-editor.png"
  # The smokes at once: each queues on heavy by itself, the window on the GPU too.
  a='' b='' c='' d=''
  if runs smoke-tar.xz; then
    step smoke-tar.xz python3 tools/release.py smoke "$OUT/$P-linux-x86_64.tar.xz" --window "${best_args[@]}" &
    a=$!
  fi
  if runs smoke-AppImage; then
    step smoke-AppImage python3 tools/release.py smoke "$OUT/$P-linux-x86_64.AppImage" &
    b=$!
  fi
  # Nothing of Windows' runs here: its installer's own script and files, decoded.
  if runs readback-windows; then
    step readback-windows python3 tools/release.py readback "$OUT" --system=windows "${win_args[@]}" &
    c=$!
  fi
  # The update chain: the copy people have now, served a signed feed of this
  # build by a test server (tools/update_check.py), finds it, refuses every
  # forgery and lands it with the model kept. A nightly's 0.0.MDD is older
  # than any release, so a nightly skips it.
  if [ "$KIND" = release ] && runs update-chain; then
    step update-chain update_chain &
    d=$!
  fi
  for job in $a $b $c $d; do wait "$job"; done
  # The .deb's after them: GNOME's thumbnailer must draw each model in 3 s, and
  # beside the others (a path-traced window, an installer decoded) it took
  # 3.3 to 3.7 s where alone it takes 2 (the first nightly, 12-06).
  runs smoke-deb && step smoke-deb python3 tools/release.py smoke "$OUT/$P-linux-amd64.deb"
  for shot in shots/release-linux.png shots/release-linux-best.png; do
    [ -f "$shot" ] && cp "$shot" "$OUT/"
  done
elif [ -n "$best_job" ]; then
  wait "$best_job"
fi

# -- the summary ---------------------------------------------------------------
# A step's verdict: ok, FAIL, or not run.
st() { awk -v n="$1" '$1 == n { s = ($2 == 0 ? "ok" : "FAIL") } END { print (s ? s : "not run") }' "$STEPS"; }
missing=()
for f in "$P-linux-x86_64.AppImage" "$P-linux-amd64.deb" "$P-linux-x86_64.tar.xz" "$P-macos-universal.dmg" \
         "$P-macos-universal.zip" "$P-windows-x86_64-setup.exe" "$P-windows-x86_64.zip" \
         SHA256SUMS build.json latest.json releases.json; do
  [ -s "$OUT/$f" ] || missing+=("$f")
done
failed=$(awk '$2 != 0 { printf "%s%s", sep, $1; sep = ", " }' "$STEPS")
[ -n "$ok" ] || failed=${failed:-build}
minutes=$(( ($(date +%s) - STARTED + 30) / 60 ))
mkdir -p "$OUT"
# Where the logs will be: a night's go with its build, as its worktree goes.
logs_at=${LOGS#$REPO/}
if [ "$KIND" = nightly ]; then
  kept=$NIGHTLY/$(date -u +%Y%m%d-%H%M)-$SHORT-$VERSION
  logs_at=${kept#$REPO/}/logs
fi
{
  say "Brickworks $VERSION, a $KIND build of $REF = $SHORT${VERSION_COMMIT:+ (version commit $VERSION_COMMIT, local)}, $(date -u +%FT%TZ)"
  [ -n "$RESUME" ] && say "resumed: ${RESUME//,/, } run again by desktop.sh --resume; every other step as the build ran it"
  say "signing: $signing"
  say "publishable: $publishable"
  say "steps:"
  awk '{ printf "  %s  %-16s %5d s\n", ($2 == 0 ? "ok  " : "FAIL"), $1, $3 }' "$STEPS"
  say "systems:"
  say "  Linux x86_64     run here: window + Best $(st smoke-tar.xz), AppImage $(st smoke-AppImage), .deb $(st smoke-deb), update from the last release $(st update-chain)"
  say "  macOS universal  read back here $(st readback-macos): slices, signatures, bundle, disk image; a Mac's launch is release.yml's"
  say "  Windows x86_64   read back here $(st readback-windows): the installer's script and files; Windows' install and launch are release.yml's"
  say "  Best's picture   the editor's at this commit $(st best-reference)$([ -s "$OUT/best-editor.png" ] && echo ": dist/$VERSION/best-editor.png")"
  [ -s "$LOGS/best-reference.log" ] && grep -E '^  (ok|--) ' "$LOGS/best-reference.log" | sed 's/^/  /'
  say "  Your own file    an opened model edited and saved holds the edit in that file $(st desk-files)"
  [ "$KIND" = release ] && say "real Macs and Windows: tools/release/real_systems.sh $VERSION says what it would do; --go uploads a draft and runs the releases repository's workflow"
  say "packages:"
  python3 -c 'import json, sys
for f in json.load(open(sys.argv[1]))["files"]:
    print("  %-48s %8.1f MB" % (f["name"], f["size"] / 1e6))' "$OUT/build.json" 2>/dev/null || say "  none read back"
  [ ${#missing[@]} -gt 0 ] && say "missing: ${missing[*]}"
  if [ -z "$failed" ] && [ ${#missing[@]} -eq 0 ]; then
    say "READY $NAME in $minutes min: every package built, checked and smoked; nothing uploaded"
  else
    say "NOT READY $NAME after $minutes min: ${failed:-}${failed:+ failed}${missing:+; ${#missing[@]} files missing} (logs in $logs_at)"
  fi
} > "$OUT/summary.txt"
cat "$OUT/summary.txt"
verdict=$(tail -n 1 "$OUT/summary.txt")

if [ "$KIND" = nightly ]; then
  mkdir -p "$kept"
  mv "$OUT"/* "$kept/"
  mkdir -p "$kept/logs"
  find "$LOGS" -maxdepth 1 -type f -exec cp {} "$kept/logs/" \;
  cp build/release/*.log "$kept/logs/" 2>/dev/null
  cd "$REPO" || exit 2
  git worktree remove --force "$WT" && git branch -D -q "$NAME"
  # The last KEEP builds, oldest first out.
  ls -1d "$NIGHTLY"/2*/ 2>/dev/null | head -n -"$KEEP" | while read -r old; do rm -rf "$old"; done
  say "$(date -u +%FT%TZ) desktop nightly $VERSION of $REF $SHORT: $verdict; ${kept#$REPO/}" > "$NIGHTLY/status"
  cat "$NIGHTLY/status"
  # The console's Launch board (/admin#launch) hears the week's verdict and the newest build of each system;
  # it never fails the nightly. The built ref's own copy: this worktree is gone, and the main checkout may lag.
  facts_py=$(mktemp "${TMPDIR:-/tmp}/launch_facts.XXXXXX.py")
  if git -C "$REPO" show "$REF:tools/launch_facts.py" > "$facts_py" 2>/dev/null; then
    timeout 180 python3 "$facts_py" --quiet --repo="$REPO" </dev/null || say "launch_facts: not written"
  fi
  rm -f "$facts_py"
else
  say "the build stays in ${WT#$REPO/}/dist/$VERSION. To publish, once the owner turns desktop on: docs/RELEASING.md, steps 4-7, from that worktree."
fi
case "$verdict" in READY*) exit 0 ;; *) exit 1 ;; esac
