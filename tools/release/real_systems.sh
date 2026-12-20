#!/bin/bash
# real_systems.sh VERSION [--go] [--out=DIR] [--upgrade-from=OLD] : a desktop build started on real
# Macs, a real Windows and a stock Ubuntu, which this machine cannot do (it
# starts no Mac app and, since the owner's word on 12-10, runs nothing of
# Windows'). The run is tools/release/releases_repo/release.yml in the public
# repository Xaxis/brickworks-releases, where Actions cost nothing.
#
# Without --go it changes nothing anywhere. It checks the build that
# `tools/release/desktop.sh VERSION` left in .claude/worktrees/desk-VERSION
# (dist/VERSION/summary.txt READY, every file as SHA256SUMS says) and that
# GitHub has no release vVERSION yet, then prints, word for word, each step
# --go takes:
#   1. release.py publish --draft --target=COMMIT, from that worktree: every
#      package, SHA256SUMS and latest.json uploaded to a DRAFT release vVERSION
#      on Xaxis/brickworks-releases, and GitHub's SHA-256 of each compared with
#      dist/. Nobody else sees a draft; it has no tag yet, and no installed copy
#      reads it (the updater reads the newest published release only).
#   2. gh workflow run release.yml -R Xaxis/brickworks-releases -f tag=vVERSION.
#      Four jobs, each downloading its own packages from the draft and running
#      Xaxis/brickworks main's tools/release.py smoke on them, installed as a
#      person installs them:
#      - macos-15 (Apple silicon) and macos-15-intel: the disk image mounted and
#        Brickworks.app copied to /Applications; --about; the example car opened
#        and written back; bricks placed over MCP; an .ldr, .mpd, .io and .lxf
#        opened as Launch Services hands them over, and two double-clicked, the
#        second with the app open; codesign --verify on the image and the copy;
#        spctl's verdict (rejected while ad-hoc signed: the Open Anyway step);
#        a picture of the disk image's window. The zip the same way.
#      - windows-2022: setup.exe /S installed for the person; the Apps entry and
#        the four file types; --about; the car; MCP; the double-clicks through
#        the shell; Uninstall /S leaving no file, Apps entry or file type;
#        Authenticode's verdict on each .exe. The zip the same way.
#      - ubuntu-24.04: the .deb smoked, then apt install, xdg-mime's defaults,
#        --about, and apt remove leaving nothing.
#      On a Mac and Windows it also opens brickworks:// links (the window up,
#      and none), times the first start in an empty home and the second,
#      reads the Mac's menu bar, has Windows' window moved, closed and opened
#      again where it was left, and holds every signature to what the build
#      made: accepted by Gatekeeper and Authenticode when signed, "unsigned:
#      no ..." said when not (docs/SIGNING.md).
#   With --upgrade-from=OLD (a build desktop.sh left in desk-OLD, or the one
#   published), before step 2: OLD's disk image, installer and .deb each laid
#   with this build's as the update (tools/update_check.py lay, its manifests
#   signed here with the update keys), packed without this build's package
#   (the runner takes that from the draft) and uploaded to a second draft,
#   upgrade-check-vVERSION; step 2 names it (-f laid=...), so the upgrade
#   jobs install OLD as a person installs it and have the app update itself
#   to VERSION (Off, every refusal, Update and restart, Restart, Reinstall,
#   Automatic, a copy that cannot start put back). That draft is deleted
#   however the run ends.
#   3. waits for the run (at most 120 minutes), saves its log, each job's verdict
#      and the pictures it kept in OUT (default
#      bench/results/real-systems-VERSION/), and prints the verdicts.
# It never publishes, tags, deletes, or changes the download page. The draft
# stays a draft: publishing it is docs/RELEASING.md's step 5 and the owner's
# call; withdrawing it is `gh release delete vVERSION -R Xaxis/brickworks-releases
# --yes`. The dispatch is a GitHub Actions run: free on a public repository,
# the owner's say all the same (global rules: GitHub Actions minutes are the
# owner's money), so --go refuses unless the caller sets GHA_OWNER_ASKED=1, as
# guard-bash asks of a dispatch typed by hand:
#   GHA_OWNER_ASKED=1 tools/release/real_systems.sh VERSION --go
set -u
DEST=Xaxis/brickworks-releases
REPO=${BW_REPO:-$(dirname "$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)")}
[ -d "$REPO/.git" ] || { echo "real_systems: run it in the Brickworks checkout, or set BW_REPO" >&2; exit 2; }
VERSION='' GO=0 OUT='' OLD=''
for arg in "$@"; do
  case $arg in
    --go) GO=1 ;;
    --out=*) OUT=${arg#--out=} ;;
    --upgrade-from=*) OLD=${arg#--upgrade-from=} ;;
    -h|--help) sed -n '2,/^set -u/{/^set -u/d;s/^# \{0,1\}//;p}' "$0"; exit 0 ;;
    [0-9]*.[0-9]*.[0-9]*) VERSION=$arg ;;
    *) echo "real_systems: no such argument $arg (VERSION [--go] [--out=DIR] [--upgrade-from=OLD])" >&2; exit 2 ;;
  esac
done
[ -n "$VERSION" ] || { sed -n '2,/^set -u/{/^set -u/d;s/^# \{0,1\}//;p}' "$0"; exit 2; }
TAG=v$VERSION
WT=$REPO/.claude/worktrees/desk-$VERSION
DIST=$WT/dist/$VERSION
OUT=${OUT:-$REPO/bench/results/real-systems-$VERSION}
gh_() { env -u GITHUB_TOKEN gh "$@"; }
fail() { echo "real_systems: $*" >&2; exit 1; }

echo "real_systems: Brickworks $VERSION on real Macs, Windows and Ubuntu, in $DEST's release.yml"
[ -d "$DIST" ] || fail "no build in $DIST: tools/release/desktop.sh $VERSION makes it"
tail -n 1 "$DIST/summary.txt" 2>/dev/null | grep -q '^READY ' \
  || fail "$DIST/summary.txt does not end READY: $(tail -n 1 "$DIST/summary.txt" 2>/dev/null)"
(cd "$DIST" && sha256sum --quiet -c SHA256SUMS) || fail "a file in $DIST is not what SHA256SUMS says"
COMMIT=$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["commit"])' "$DIST/build.json") \
  || fail "no commit in $DIST/build.json"
echo "  the build: $DIST, READY, from commit $COMMIT"
gh_ auth status >/dev/null 2>&1 || fail "gh is not logged in (gh auth login)"
if gh_ release view "$TAG" -R "$DEST" --json isDraft >/dev/null 2>&1; then
  fail "$DEST already has a release $TAG ($(gh_ release view "$TAG" -R "$DEST" --json isDraft --jq 'if .isDraft then "a draft" else "published" end')): run the workflow on it by hand, or delete the draft first"
fi
echo "  $DEST has no $TAG yet"

# The upgrade's packages: the last release's disk image, installer and .deb.
LAIDTAG='' LAID='' OLDDIST='' LAID_KINDS="macos:-macos-universal.dmg windows:-windows-x86_64-setup.exe ubuntu:-linux-amd64.deb"
if [ -n "$OLD" ]; then
  OLDDIST=$REPO/.claude/worktrees/desk-$OLD/dist/$OLD
  [ -d "$OLDDIST" ] || fail "--upgrade-from=$OLD: no build in $OLDDIST"
  (cd "$OLDDIST" && sha256sum --quiet -c --ignore-missing SHA256SUMS) || fail "a file in $OLDDIST is not what its SHA256SUMS says"
  for kind in $LAID_KINDS; do
    [ -f "$OLDDIST/Brickworks-$OLD${kind#*:}" ] || fail "--upgrade-from=$OLD: no Brickworks-$OLD${kind#*:} in $OLDDIST"
  done
  LAIDTAG=upgrade-check-$TAG LAID=$WT/build/laid
  gh_ release view "$LAIDTAG" -R "$DEST" >/dev/null 2>&1 && fail "$DEST already has $LAIDTAG: delete it first"
  echo "  the upgrade: from $OLD ($OLDDIST)"
fi

steps=(
  "cd $WT && python3 tools/release.py publish --draft --target=$COMMIT"
  "env -u GITHUB_TOKEN gh workflow run release.yml -R $DEST -f tag=$TAG${LAIDTAG:+ -f laid=$LAIDTAG}"
  "env -u GITHUB_TOKEN gh run watch <the run> -R $DEST --exit-status; its log, verdicts and pictures into $OUT"
)
[ -n "$OLD" ] && steps=("${steps[0]}"
  "cd $WT && tools/update_check.py lay --old $OLDDIST/Brickworks-$OLD<.dmg, -setup.exe, .deb> --new $DIST/<the same> --port=8697 --out=$LAID/laid-<macos, windows, ubuntu>; each packed without this build's package and uploaded to a draft $LAIDTAG, deleted after"
  "${steps[1]}" "${steps[2]}")
if [ "$GO" != 1 ]; then
  echo "dry run: nothing uploaded, dispatched or changed. --go does, in order:"
  for s in "${steps[@]}"; do echo "  $s"; done
  echo "then the draft stays a draft (gh release delete $TAG -R $DEST --yes withdraws it)"
  echo "run it as: GHA_OWNER_ASKED=1 tools/release/real_systems.sh $VERSION --go"
  exit 0
fi
[ "${GHA_OWNER_ASKED:-}" = 1 ] \
  || fail "--go uploads a draft and dispatches a GitHub Actions run: GHA_OWNER_ASKED=1 says the owner asked for it"

echo "── 1. the draft ──"
echo "  run: ${steps[0]}"
(cd "$WT" && python3 tools/release.py publish --draft --target="$COMMIT") || fail "the draft upload failed"

if [ -n "$OLD" ]; then
  echo "── 1b. the upgrade from $OLD, laid ──"
  # The scenarios' draft and the laid files go however the run ends.
  made_laid=0
  forget_laid() {
    [ $made_laid = 1 ] && gh_ release delete "$LAIDTAG" -R "$DEST" --yes >/dev/null 2>&1 \
      && echo "  deleted the draft $LAIDTAG"
    rm -rf "$LAID"
  }
  trap forget_laid EXIT
  rm -rf "$LAID" && mkdir -p "$LAID" || fail "cannot make $LAID"
  for kind in $LAID_KINDS; do
    name=${kind%%:*} old=$OLDDIST/Brickworks-$OLD${kind#*:} new=$DIST/Brickworks-$VERSION${kind#*:}
    (cd "$WT" && python3 tools/update_check.py lay --old "$old" --new "$new" --port=8697 --out="$LAID/laid-$name") \
      || fail "laying the upgrade for $name failed"
    # The copy that cannot start is OLD under the new name (update_check
    # broken): one file twice, so a hard link, which tar keeps once.
    cmp -s "$LAID/laid-$name/files/${old##*/}" "$LAID/laid-$name/files/broken/${new##*/}" \
      && ln -f "$LAID/laid-$name/files/${old##*/}" "$LAID/laid-$name/files/broken/${new##*/}"
    tar -cf "$LAID/laid-$name.tar" -C "$LAID/laid-$name" --anchored --exclude="./files/${new##*/}" . \
      || fail "packing laid-$name failed"
  done
  ls -l "$LAID"/laid-*.tar
  made_laid=1
  gh_ release create "$LAIDTAG" -R "$DEST" --draft --title "Update scenarios for $TAG (temporary)" \
    --notes "The updater's scenarios for $TAG's run, from $OLD: deleted after it." "$LAID"/laid-*.tar \
    || fail "the upload of the scenarios failed"
fi

echo "── 2. the workflow ──"
since=$(date -u +%FT%TZ)
echo "  run: ${steps[${#steps[@]}-2]}"
gh_ workflow run release.yml -R "$DEST" -f tag="$TAG" ${LAIDTAG:+-f laid="$LAIDTAG"} || fail "the dispatch was refused"
run=''
for _ in $(seq 1 30); do
  run=$(gh_ run list -R "$DEST" --workflow release.yml --event workflow_dispatch --limit 5 \
          --json databaseId,createdAt --jq "[.[] | select(.createdAt >= \"$since\")][0].databaseId // empty")
  [ -n "$run" ] && break
  read -rt 4 <> <(:) || true
done
[ -n "$run" ] || fail "no run of release.yml started after $since"
echo "  https://github.com/$DEST/actions/runs/$run"

echo "── 3. the run ──"
mkdir -p "$OUT"
timeout 7200 env -u GITHUB_TOKEN gh run watch "$run" -R "$DEST" --interval 30 > "$OUT/watch.log" 2>&1
watched=$?
gh_ run view "$run" -R "$DEST" --log > "$OUT/run.log" 2>&1
gh_ run download "$run" -R "$DEST" -D "$OUT/artifacts" > /dev/null 2>&1
gh_ run view "$run" -R "$DEST" --json jobs \
  --jq '.jobs[] | "  \(if .conclusion == "success" then "ok  " elif .conclusion == "skipped" then "--  " else "FAIL" end)  \(if .conclusion == "skipped" then "the upgrade jobs (no --upgrade-from)" else .name end): \(.conclusion // .status)"' \
  | tee "$OUT/verdicts.txt"
echo "  the log: $OUT/run.log; pictures: $OUT/artifacts"
[ $watched -eq 0 ] && grep -q . "$OUT/verdicts.txt" && ! grep -q FAIL "$OUT/verdicts.txt" \
  && { echo "Brickworks $VERSION starts on every system release.yml runs; $TAG is still a draft"; exit 0; }
echo "Brickworks $VERSION: not every system passed (or the watch ended at 120 minutes); $TAG is still a draft"
exit 1
