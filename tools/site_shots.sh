#!/usr/bin/env bash
# Every picture and video of the app on brickworks.diy and in its docs, taken
# again from the app as this checkout's HEAD has it, by one command:
#
#   tools/site_shots.sh              all of them, then the pages' words and the stamp
#   tools/site_shots.sh --check      what is missing or older than the studio's layout
#
# The owner, 2026-12-07: once the app's UI/UX is right, "comprehensively update
# the homepage and the rest of the site anywhere screenshots and videos might
# be found". Each kind is set up by its tool from a list and played in the real
# app on the GPU, never by hand:
#   1. the home's loop, desktop and phone    tools/site/hero_capture.py (hero_capture.json)
#   2. the compare page's clips              tools/site/hero_capture.py (compare_capture.json)
#   3. the site's stills, a line each        tools/site/site_shots.py (shots.jsonl)
#   4. the docs' pictures of the app         tools/docs_shots.py (docs-site/pictures/*.json)
#   5. the docs' pictures of the home page, which show step 1's poster (a browser, under heavy)
# All from one locked snapshot of HEAD, so what is edited meanwhile is not in
# them; each run is one tools/probe.sh call for one cut, one still or at most
# four of a page's docs pictures, so the box's one GPU is never held for long
# (common_rules: one gpu call per window run). A picture whose pixels did not
# change keeps its bytes. Then the language copies and the docs are written
# again (the loop's captions are timed into the page), and tools/site/shots.stamp
# records the studio's layout they were taken at: docs_site --check fails when
# docs/STUDIO_LAYOUT.md has moved on since.
#
# Every release that changes the app's look runs this and ships what it makes
# (memory brickworks-social-site). Look at the sheets before committing: the
# run's folder is printed at the end. Commit first: it takes HEAD.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
if [ "${1:-}" = --check ]; then
  bad=0
  python3 tools/site/site_shots.py --check || bad=1
  python3 tools/site/hero_capture.py --check || bad=1
  python3 tools/docs_shots.py --check || bad=1
  python3 tools/site/home_cards.py --check || bad=1
  exit $bad
fi
run="${SITE_SHOTS_OUT:-$(mktemp -d "${TMPDIR:-/tmp}/site_shots.XXXXXX")}"
mkdir -p "$run"
# Each probe waits its turn for as long as it takes: a release train can hold
# the queue for hours (common_rules: BOX_HEAVY_WAIT).
export BOX_HEAVY_WAIT="${BOX_HEAVY_WAIT:-21600}"
snap="$(python3 tools/site/site_shots.py --make-snapshot | tail -n 1)"
[ -d "$snap" ] || { echo "site_shots: no snapshot of HEAD"; exit 1; }
trap 'python3 tools/site/site_shots.py --retire="$snap"' EXIT
failed=()
step() {
  local name="$1"; shift
  echo "site_shots: $name"
  if ! "$@" > "$run/$name.log" 2>&1; then
    failed+=("$name")
    echo "site_shots: $name FAILED, see $run/$name.log"
  fi
  tail -n 2 "$run/$name.log"
}
for cut in desktop phone; do
  step "hero-$cut" python3 tools/site/hero_capture.py --only="$cut" --snapshot="$snap" --sheets="$run/sheets"
done
# And in each of the studio's languages, for the home's copies: /de's loop is
# the studio in German (uxaudit9 #9).
for po in locale/*.po; do
  lang="$(basename "$po" .po)"
  for cut in desktop phone; do
    step "hero-$lang-$cut" python3 tools/site/hero_capture.py --only="$cut" --lang="$lang" --snapshot="$snap" \
      --sheets="$run/sheets/$lang"
  done
done
# Its cuts: a cut the app cannot yet play as a selling clip waits under "held",
# untaken (the orrery's Simulate did, 12-07, until its stop check was quick).
for cut in $(python3 -c 'import json; print(*json.load(open("tools/site/compare_capture.json"))["cuts"])'); do
  step "compare-$cut" python3 tools/site/hero_capture.py --plan=tools/site/compare_capture.json --only="$cut" \
    --snapshot="$snap" --sheets="$run/sheets"
done
for id in $(python3 tools/site/site_shots.py --ids); do
  step "still-$id" python3 tools/site/site_shots.py --only="$id" --snapshot="$snap" --out="$run/stills/$id"
done
n=0
for ids in $(python3 tools/site/site_shots.py --docs-chunks); do
  n=$((n + 1))
  step "docs-$n" python3 tools/docs_shots.py --app --only="$ids" --snapshot="$snap" --out="$run/docs/$n"
done
# The home's picture cards, cut from the docs' pictures just taken.
step home-cards python3 tools/site/home_cards.py
step docs-home python3 tools/docs_shots.py --site --only=home-first-screen,home-phone --out="$run/docs/home"
step lang python3 tools/site_lang.py
step docs python3 tools/docs_site.py --write
if [ ${#failed[@]} -eq 0 ]; then
  python3 tools/site/site_shots.py --stamp
else
  echo "site_shots: not stamped: ${failed[*]} failed"
fi
echo "site_shots: the run is in $run (sheets/, stills/*/sheet.png, docs/*/diff/index.html)"
[ ${#failed[@]} -eq 0 ]
