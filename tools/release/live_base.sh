#!/bin/bash
# live_base.sh [REPO] : the commit brickworks.diy serves, the full sha, which
# the release tools diff against: what a release changes is what it changes
# from what is live. Read from the site's /version.json ("commit", which
# tools/deploy.sh writes for the build it promotes; LIVE_VERSION_URL names
# another). When the repository does not know that commit, or the site does
# not answer, origin/main fetched now.
#
# The local `main` branch is not it: ship.sh diffed against it, and the main
# checkout's `main` stayed at rel-m387 (b14d3fd7e, 12-07) while releases went
# live by hand, so rel-m410's parse gate read the 506 scripts changed since
# then, not the 137 changed since rel-m409 (trainfast, 2026-12-09).
R=${1:-.}
live=$(curl -s --max-time 20 "${LIVE_VERSION_URL:-https://brickworks.diy/version.json}" 2>/dev/null \
  | sed -n 's/.*"commit": *"\([0-9a-f]\{7,40\}\)".*/\1/p' | head -1)
if [ -n "$live" ] && git -C "$R" rev-parse -q --verify "$live^{commit}" 2>/dev/null; then exit 0; fi
timeout 120 git -C "$R" fetch -q origin main 2>/dev/null
git -C "$R" rev-parse -q --verify "origin/main^{commit}" || { echo "live_base: neither the build brickworks.diy serves nor origin/main is known in $R" >&2; exit 1; }
