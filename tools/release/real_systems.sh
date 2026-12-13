#!/bin/bash
# real_systems.sh VERSION [--go] [--out=DIR] : a desktop build started on real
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
#   3. waits for the run (at most 90 minutes), saves its log, each job's verdict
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
VERSION='' GO=0 OUT=''
for arg in "$@"; do
  case $arg in
    --go) GO=1 ;;
    --out=*) OUT=${arg#--out=} ;;
    -h|--help) sed -n '2,/^set -u/{/^set -u/d;s/^# \{0,1\}//;p}' "$0"; exit 0 ;;
    [0-9]*.[0-9]*.[0-9]*) VERSION=$arg ;;
    *) echo "real_systems: no such argument $arg (VERSION [--go] [--out=DIR])" >&2; exit 2 ;;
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

steps=(
  "cd $WT && python3 tools/release.py publish --draft --target=$COMMIT"
  "env -u GITHUB_TOKEN gh workflow run release.yml -R $DEST -f tag=$TAG"
  "env -u GITHUB_TOKEN gh run watch <the run> -R $DEST --exit-status; its log, verdicts and pictures into $OUT"
)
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

echo "── 2. the workflow ──"
since=$(date -u +%FT%TZ)
echo "  run: ${steps[1]}"
gh_ workflow run release.yml -R "$DEST" -f tag="$TAG" || fail "the dispatch was refused"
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
timeout 5400 env -u GITHUB_TOKEN gh run watch "$run" -R "$DEST" --interval 30 > "$OUT/watch.log" 2>&1
watched=$?
gh_ run view "$run" -R "$DEST" --log > "$OUT/run.log" 2>&1
gh_ run download "$run" -R "$DEST" -D "$OUT/artifacts" > /dev/null 2>&1
gh_ run view "$run" -R "$DEST" --json jobs \
  --jq '.jobs[] | "  \(if .conclusion == "success" then "ok  " else "FAIL" end)  \(.name): \(.conclusion // .status)"' \
  | tee "$OUT/verdicts.txt"
echo "  the log: $OUT/run.log; pictures: $OUT/artifacts"
[ $watched -eq 0 ] && grep -q . "$OUT/verdicts.txt" && ! grep -q FAIL "$OUT/verdicts.txt" \
  && { echo "Brickworks $VERSION starts on every system release.yml runs; $TAG is still a draft"; exit 0; }
echo "Brickworks $VERSION: not every system passed (or the watch ended at 90 minutes); $TAG is still a draft"
exit 1
