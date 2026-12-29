#!/usr/bin/env bash
# Put the web build on Vercel and prove it runs there.
#   tools/deploy.sh                 a preview URL, for looking at
#   tools/deploy.sh --prod          the one the domain points at
#   tools/deploy.sh --promote=URL   the domain onto URL, a deployment of this
#                                   commit already made and checked (a
#                                   release's preview), with no new build
#   tools/deploy.sh --unit          a unit's preview (unit_preview.sh), without
#                                   the secrets unreviewed code is not to hold
#   tools/deploy.sh --unit --billing-stand-in
#                                   and with plans on in test mode against the
#                                   stand-in Admission, in its functions'
#                                   own process (api/_billing.js), for
#                                   tools/web/billing_flow.mjs
#   tools/deploy.sh --unit --billing-test
#                                   and with plans on in test mode against
#                                   the real Admission: ADMISSION_TEST_KEY
#                                   and, when set, ADMISSION_TEST_WEBHOOK_SECRET
#                                   from .env, for this deployment alone
#   tools/deploy.sh --unit --beta-open
#                                   and with the beta open (BRICKWORKS_BETA,
#                                   api/_beta.js), for tools/web/beta_flow.mjs
#   tools/deploy.sh --no-export     deploy what is already in build/web
#   tools/deploy.sh --no-check      skip the browser proof (not advised)
#   tools/deploy.sh --no-fit        skip the fit check alone (tools/web/fit_check.mjs): for the
#                                   web lane, whose app is byte for byte the export
#                                   brickworks.diy already serves, which passed it there
#                                   (tools/release/ship.sh); the app's start and the landing
#                                   page are still proved
#   tools/deploy.sh --dir=DIR       deploy a build from elsewhere (a kept build: build/kept/<id>/web);
#                                   implies --no-export
#
# Needs VERCEL_TOKEN, from .env here or from the environment (CI). Never commit it.
# DEPLOY_TIMES=1 says each step's seconds as it ends, the export's too.
#
# The build goes under /b/<sha>/ and /app serves its page, so every file can be
# cached forever and a player who comes back after a deploy can never end up
# running a new pack against an old engine. The engine itself goes under
# /e/<hash of its bytes>/, so one who comes back keeps it while it is the same. The threaded build needs the page to
# be cross-origin isolated, so the headers below are not optional: without them
# the engine refuses to start, which is why the proof at the end loads the real
# URL in a real browser rather than trusting that we sent them.
set -uo pipefail
# Guarded: a cd that fails leaves the script running against
# whatever directory it was started from, which for a deploy means
# shipping something else entirely.
cd "$(dirname "$0")/.." || exit 1

prod=0; unit=0; stand_in=0; billing_test=0; beta_open=0; do_export=1; do_check=1; do_fit=1; dir=build/web; promote=""
for a in "$@"; do
  case "$a" in
    --prod) prod=1 ;;
    --promote=*) promote="${a#--promote=}" ;;
    --unit) unit=1 ;;
    --billing-stand-in) stand_in=1 ;;
    --billing-test) billing_test=1 ;;
    --beta-open) beta_open=1 ;;
    --no-export) do_export=0 ;;
    --no-check) do_check=0 ;;
    --no-fit) do_fit=0 ;;
    --dir=*) dir="${a#--dir=}"; do_export=0 ;;
    *) echo "deploy: unknown option $a"; exit 2 ;;
  esac
done
if [ "$prod" = 1 ] && [ "$unit" = 1 ]; then echo "deploy: --unit is a preview, never --prod"; exit 2; fi
if [ -n "$promote" ] && [ $# -gt 1 ]; then echo "deploy: --promote=URL takes no other option"; exit 2; fi
if [ "$stand_in" = 1 ] && [ "$unit" = 0 ]; then echo "deploy: --billing-stand-in is a unit's preview's alone (--unit)"; exit 2; fi
if [ "$billing_test" = 1 ] && [ "$unit" = 0 ]; then echo "deploy: --billing-test is a unit's preview's alone (--unit)"; exit 2; fi
if [ "$billing_test" = 1 ] && [ "$stand_in" = 1 ]; then echo "deploy: --billing-test or --billing-stand-in, not both"; exit 2; fi
if [ "$beta_open" = 1 ] && [ "$unit" = 0 ]; then echo "deploy: --beta-open is a unit's preview's alone (--unit)"; exit 2; fi
# Production is the release train's: ship.sh sets SHIP_DEPLOY for its
# --promote and --prod. A unit's own --prod put 0.15.0's download page on
# brickworks.diy with none of its checks run (2026-11-03). By hand, the lead
# names why in PROD_BY_HAND.
if { [ "$prod" = 1 ] || [ -n "$promote" ]; } && [ -z "${SHIP_DEPLOY:-}" ] && [ -z "${PROD_BY_HAND:-}" ]; then
  echo "deploy: production is the release train's (tools/release/ship.sh); a web change ships on a train. By hand: PROD_BY_HAND=\"why\" tools/deploy.sh $*"
  exit 2
fi

# Each step's seconds as it ends, with DEPLOY_TIMES=1: since SINCE (an
# $EPOCHREALTIME) or the step before.
step_at=$EPOCHREALTIME
took() {
  [ "${DEPLOY_TIMES:-}" = 1 ] || return 0
  local now=$EPOCHREALTIME
  awk -v a="$now" -v b="${2:-$step_at}" -v n="$1" 'BEGIN { printf "deploy time: %s %.1f s\n", n, a - b }'
  step_at=$now
}

[ -f .env ] && set -a && . ./.env && set +a
# A test key only, by its shape (api/_billing.js KEYS): a live key never
# reaches a preview, whatever .env holds. Never printed.
if [ "$billing_test" = 1 ] && ! [[ "${ADMISSION_TEST_KEY:-}" =~ ^adm_test_[0-9A-Za-z]{32}$ ]]; then
  echo "deploy: --billing-test needs an adm_test_ key in ADMISSION_TEST_KEY (.env)"; exit 2
fi
if [ "$billing_test" = 1 ] && [ -n "${ADMISSION_TEST_WEBHOOK_SECRET:-}" ] \
    && ! [[ "$ADMISSION_TEST_WEBHOOK_SECRET" =~ ^adm_whsec_ ]]; then
  echo "deploy: ADMISSION_TEST_WEBHOOK_SECRET is not an adm_whsec_ secret"; exit 2
fi
if [ -z "${VERCEL_TOKEN:-}" ]; then echo "deploy FAILED: no VERCEL_TOKEN (.env or environment)"; exit 1; fi

# The domain onto deployment $1, a build of commit $2, done only once
# brickworks.diy names that build.
go_live() {
  local url=$1 sha=$2 log scope live=""
  log="$(mktemp "${TMPDIR:-/tmp}/brickworks-promote.XXXXXX")"
  echo "deploy: promoting the checked build"
  # --scope, which deploy does not need and promote does: deploy reads
  # the team out of .vercel/project.json and promote looks the
  # deployment up under whatever the token's default team is, which is
  # not this one. "Deployment belongs to a different team" is what that
  # looks like.
  scope="$(sed -n 's/.*"orgId":"\([^"]*\)".*/\1/p' .vercel/project.json)"
  if ! npx --yes vercel@48 promote "$url" --yes --scope "$scope" \
      --token "$VERCEL_TOKEN" >"$log" 2>&1; then
    tail -20 "$log"; rm -f "$log"; echo "deploy FAILED: could not promote $url"; return 1
  fi
  rm -f "$log"
  # Promoted is not the same as live. The domain went on answering with
  # the previous build for seconds to a minute after promote returned,
  # twice, and a check run straight after "done" measured the old build
  # and nearly reported it as the new one. Done means the domain says so.
  for _ in $(seq 1 60); do
    # /app is the page itself now, which names its build's files; a
    # deployment from before that redirected to /b/<sha>/ instead.
    live="$(curl -s --max-time 20 https://brickworks.diy/app | grep -oE '/b/[0-9a-f]{7,40}/' | head -1 || true)"
    [ -z "$live" ] && live="$(curl -s -o /dev/null -w '%{redirect_url}' https://brickworks.diy/app || true)"
    case "$live" in */b/"$sha"/*) break ;; esac
    sleep 3
  done
  case "$live" in
    */b/"$sha"/*) echo "deploy: brickworks.diy serves $sha" ;;
    *) echo "deploy FAILED: promoted, but brickworks.diy still serves ${live:-nothing} after 3 minutes"; return 1 ;;
  esac
  echo "deploy done $url"
  echo "             https://brickworks.diy"
}

# --promote=URL: the build a release's checks passed goes live itself. Its
# preview is a production build no domain points at yet (--prod
# --skip-domain, below), so this takes seconds, where --prod built and
# uploaded the same commit again and checked that, minutes on a busy box,
# and sent live a build the checks never saw (m214, 2026-10-30). Only a
# build of this checkout's commit, by the version.json it serves, so never
# one "-dirty". Never a unit's preview (--unit), which lacks secrets
# production needs: ship.sh promotes only the preview it made itself.
if [ -n "$promote" ]; then
  sha="$(git rev-parse --short HEAD)"
  built="$(curl -s --max-time 30 ${VERCEL_BYPASS:+-H "x-vercel-protection-bypass: $VERCEL_BYPASS"} \
    "$promote/version.json" | sed -n 's/.*"commit": *"\([^"]*\)".*/\1/p')"
  # Or of a commit before this one when only the checks or the release
  # tools changed since (a release's reused preview, release/deploy_reads.sh).
  if [ "$built" != "$sha" ]; then
    . "$(dirname "$0")/release/deploy_reads.sh"
    [ -n "$built" ] && unread_since "$built" HEAD \
      || { echo "deploy FAILED: $promote is a build of ${built:-nothing it names}, not $sha"; exit 1; }
    echo "deploy: $promote is a build of $built; since then only checks and release tools"
  fi
  go_live "$promote" "$built"; exit
fi

# Every part the catalogue names must be in object storage before a build
# that names it ships: the web build fetches meshes from there, not from the
# deploy. On 2026-10-11 a catalogue with 2,376 rebuilt meshes went out
# before they were uploaded, and every Technic beam from 7 up failed to load
# on the live site until they were. Uploads only what is missing.
echo "deploy: part meshes in object storage"
if ! python3 tools/storage_parts.py >/tmp/deploy_storage_$$.log 2>&1; then
  tail -5 /tmp/deploy_storage_$$.log
  echo "deploy FAILED: could not put the part meshes in object storage"; rm -f /tmp/deploy_storage_$$.log; exit 1
fi
tail -2 /tmp/deploy_storage_$$.log | sed 's/^/  /'; rm -f /tmp/deploy_storage_$$.log
took "part meshes in storage"
# Project and org come from .vercel/project.json, written by `vercel link`.

if [ "$do_export" = 1 ]; then
  tools/export.sh web || exit 1
  took "export"
fi
[ -f "$dir/index.html" ] || { echo "deploy FAILED: no build in $dir (tools/export.sh web)"; exit 1; }

sha="$(git rev-parse --short HEAD)"
# Dirty means a change to something that ships. Docs, tools, tests and the
# verify skill do not, and a roadmap edited while a deploy sat in the
# machine's queue stamped two builds "-dirty" whose code was exactly HEAD.
[ -n "$(git status --porcelain --untracked-files=no -- . \
    ':!docs' ':!tools' ':!tests' ':!.claude' ':!*.md')" ] && sha="$sha-dirty"

rm -rf .vercel/output
mkdir -p ".vercel/output/static/b/$sha"
# The .gz siblings are for a server that negotiates; Vercel does its own.
# The .br of the engine, its packs and its script go too, and are what a
# browser taking brotli is sent (the route below): Vercel compressed them
# on the fly, which sent the wasm as 9.6 MB and the pack as 21 MB, where
# export.sh's brotli 11 makes 6.9 and 15 (load250, 2026-10-24).
SENT_BR="index.wasm index.pck index.data.pck index.code.bin index.parts.bin index.primitives.bin index.hdri.bin index.fonts.bin index.js"
# And each language's words (index.de.bin...: tools/web/pck_split.py), the
# visitor's fetched beside the engine's files.
WORDS_BR=""
for f in "$dir"/index.[a-z][a-z].bin; do
  [ -f "$f" ] && WORDS_BR="$WORDS_BR $(basename "$f")"
done
SENT_BR="$SENT_BR$WORDS_BR"
for f in "$dir"/*; do
  case "$f" in *.gz|*/build.json) continue ;; esac
  case "$f" in *.br) case " $SENT_BR " in *" $(basename "$f" .br) "*) ;; *) continue ;; esac ;; esac
  [ -d "$f" ] && continue           # knowledge/, copied below
  cp "$f" ".vercel/output/static/b/$sha/"
done
for name in $SENT_BR; do
  [ -f ".vercel/output/static/b/$sha/$name.br" ] || { echo "deploy FAILED: no $name.br in $dir (tools/export.sh web)"; exit 1; }
done
# The real-set index beside the build (export.sh web), fetched by the app
# the first time a design asks for a technique; under /b/<sha>/, so cached
# forever like the rest of the build.
if [ ! -f "$dir/knowledge/snippets.json.gz" ] || [ ! -f "$dir/knowledge/part_looks.json" ]; then
  echo "deploy FAILED: no knowledge/ beside the build in $dir (tools/export.sh web)"; exit 1
fi
mkdir -p ".vercel/output/static/b/$sha/knowledge"
cp "$dir"/knowledge/* ".vercel/output/static/b/$sha/knowledge/"
# What this build is and when it went out, read by the app's Help panel.
# The owner, looking at the live site, could not tell when it had last
# been deployed.
printf '{"commit": "%s", "deployed": "%s"}\n' "$sha" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  > ".vercel/output/static/b/$sha/version.json"
# And the same at the root, which is the build live wherever this deployment
# is: a tab open since an earlier deploy asks it now and then, never cached
# (the route below), and offers to reload once it names another build
# (src/boot/shell.html). People keep a tab open for hours.
cp ".vercel/output/static/b/$sha/version.json" .vercel/output/static/version.json

# The app is served at /app itself, not redirected to /b/<sha>/, so the
# address bar says brickworks.diy/app rather than a build hash. The page
# Godot exports names its files relative to itself, which from /app would
# mean /index.js; a <base> would fix that in one line, but the security
# policy below says base-uri 'none' and stays that strict, so each name is
# made absolute instead (tools/web/place_build.py). The engine's own files
# (its script and its wasm) go to /e/<hash of their bytes>/, the same
# address every release with the same engine, so a person back after a
# release fetches only the release's packs, not the 6.9 MB engine again
# (webstart10, 2026-11-16); the rest stays under /b/<sha>/. Both are cached
# forever. Fails rather than ship a page that would load nothing.
#
# And the engine without threads, which the page starts on an iPhone or
# iPad while the owner's switch phone_nothreads is on (nothreads,
# 2026-11-19; docs/PHONE.md): export.sh web makes it beside the build, in
# DIR-nothreads. Only its engine goes, at its own /e/<hash>/; its packs are
# the build's, byte for byte, or nothing is deployed (place_build.py).
# Without it the page has the one engine, and iPhones the threaded one
# whatever the switch says.
nothreads_dir="${dir%/}-nothreads"
second=()
if [ -f "$nothreads_dir/index.html" ]; then
  second=("$nothreads_dir")
else
  echo "deploy: no engine without threads in $nothreads_dir (tools/export.sh web): iPhones and iPads get the threaded one, whatever the switch says"
fi
engines="$(python3 tools/web/place_build.py .vercel/output/static "$sha" ${second[@]+"${second[@]}"})" || {
  echo "deploy FAILED: could not point the app's page at /b/$sha/ and its engine at /e/"; exit 1; }
read -r engine engine_nt <<< "$engines"
echo "deploy: the engine at /e/$engine/, the build at /b/$sha/"
[ -n "${engine_nt:-}" ] && echo "deploy: the engine without threads at /e/$engine_nt/, for iPhones and iPads while phone_nothreads is on"

# And the builds live before this one, for the tabs still running them: a
# studio open across a release asks its own /b/<sha>/ for what it fetches
# after its start (the late code, primitives, the booklet's type, a
# language...), and found it gone (oldtabs, 2026-12-22). The last
# KEEP_BUILDS (4) live builds go too, as brotli (~21 MB each), from this
# box's cache or once from the live site (tools/web/keep_builds.py says why
# this and not Skew Protection). Never a unit's preview, which never goes
# live. A tab older than those is told its build is gone and reloads into
# its models (src/boot/shell.html, UpdateOffer).
kept_overrides=""
if [ "$unit" = 0 ]; then
  kept_overrides="$(timeout 900 python3 tools/web/keep_builds.py .vercel/output/static "$sha" </dev/null)" || {
    kept_overrides=""; echo "deploy: no earlier builds kept (tools/web/keep_builds.py failed): a tab open across this release meets its build gone"; }
  took "earlier builds kept"
fi

# The serverless endpoints, packaged the way the Build Output API wants
# them. A prebuilt deploy has no build step to discover api/, so each is
# assembled here: a directory per route, the handler inside it, and a
# .vc-config.json saying how to run it.
#
# Every route gets its own copy of the shared modules — the ones named
# with a leading underscore, which are imports rather than routes. A
# function directory is its own bundle with nothing outside it on the
# path, so a route importing a shared ./_*.js finds nothing unless the
# file is sitting beside it.
#
# Six routes. /api/account says where the parts are (PARTS_URL) and
# where to sign in (SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY); without those
# the app asks nobody to sign in. /api/otp emails a sign-in code
# (SUPABASE_SECRET_KEY, RESEND_API_KEY, EMAIL_FROM, EMAIL_FROM_FALLBACK).
# /api/admin is the owner's account list (MASTER_EMAIL). /api/mcp, the
# Claude connector's relay, needs SUPABASE_URL and SUPABASE_SECRET_KEY for
# its queue; without them it says the connector is not configured.
# /api/oauth is how Claude signs in to it (the same keys); the paths OAuth
# clients look for are mapped onto it in the routes below. /api/collection
# keeps what a person owns (the same keys, supabase/collection.sql), and
# reads the Rebrickable and BrickLink joins it maps imports through from
# the index tools/collection_data.py writes, put beside it here.
# /api/share is a model shared by link (the same keys, and the publishable
# one for a visitor's read): /m/<id>, its pictures (.png, .cutout.png for
# its page, and .webp for the gallery's cards), its clip (.mp4 or .webm,
# supabase/model_clips.sql) and its card are mapped onto it, and the LDraw library's sets, each a page at /library/<id> with its
# pictures (.webp the card's, .cutout.webp the page's, .cover.webp the app's
# cover), its file (.mpd) and its parts (api/_library.js; /library is
# web/library.html, and /library?theme=<name> a theme's own page drawn by the
# function, op=library_hub, from web/library.html beside it); and every set in Rebrickable's catalogue, each a page
# at /library/set/<number> with its parts, its own picture (.webp the
# card's, .page.webp the page's: Rebrickable's, in the parts bucket under
# sets/, tools/set_pictures.py) or one drawn from its parts where it has
# none (.jpg), and the sets' sitemaps under /sitemaps/ (api/_sets.js). /api/people is who shares them and what is done with them
# (supabase/people.sql): profiles at /u/<handle>, collections at /c/<id>,
# likes and favourites; the site's header and footer beside it too, as
# _site.html. The viewer is /app?view=<id>: /app is the app's page itself,
# query and all, so it needs no route of its own. Vercel's cron calls /api/share/sweep at
# 04:17 UTC every day, with CRON_SECRET (set on the project, and in .env
# for share_probe): it takes away the files of models whose row went with
# a deleted account. At 04:47 it calls /api/otp/canary (api/_canary.js), the
# same way: a public sign-up, an unconfirmed address and a new person's code
# played through, the owner mailed if one fails. At 00:07 it calls
# /api/share/feature, which keeps the day's choice of the gallery's front
# (api/_featured.js), and on Mondays at 05:37 /api/share/omr, the week's
# look at LDraw's OMR for sets the library has not got (api/_omr_watch.js);
# each under its own lock, each run written down (supabase/gallery_crons.sql).
# At 05:07 the beta's daily run (/api/plans/beta-daily, api/_beta.js): a
# tester's month given once Pro launches, a reminder three days before one
# ends, and declined applications erased after 90 days. Every quarter hour
# /api/plans/social-due (api/_social.js): the owner's social desk sends what
# the owner pressed Schedule on whose time came, and reads what came in. At
# 8, 23, 38 and 53 past each hour /api/plans/announce-due (api/_announce.js):
# the owner's scheduled announcements whose time came, and their mail.
# At 03:27 /api/plans/tally-daily (api/_analytics.js): yesterday's counts of
# how the site and the studio were used rolled up, rows past 30 days gone.
# Every five minutes /api/plans/owner-notify (api/_notify.js): the owner's
# notifications mailed as they set them in /admin › Notifications.
# At 41 past each hour /api/share/prompts (api/_prompts.js): the weekly
# quick build's house work, each template published, the house's two
# entries, and once a week ends the stack of its entries.
# Mondays at 06:07 /api/plans/weekly-draft (api/_weekly.js): the week's
# mail drafted under /admin › Announcements for the owner's press, to those
# who asked for news; it never sends.
# Its pages send their own
# security policy; the app's below does not change, since the viewer talks
# only to its own site.
# Packaged by tools/package_api.sh, as the checks that run a function as it
# is deployed package it: each with the catalogue's facts beside it, checked.
pack=("--export=$dir"); [ "$stand_in" = 1 ] && pack+=(--stand-in)
tools/package_api.sh .vercel/output/functions "${pack[@]}" || exit 1

# What is in every set, and the official models' parts lists, for My
# collection (tools/collection_data.py, src/dev/collection_models.gd). Not in
# the pack, which everybody waits for: 26 MB in 258 files, and the app
# fetches the one shard a typed set is in (SetInventories), and every set's
# parts at once (all_sets.bin, 1.9 MB) only as What can I build? opens
# (SetRanking). Same origin, so the content security policy needs nothing
# new for it.
if [ ! -f assets/generated/sets/index.json ] || [ ! -f assets/generated/sets/models.json ] \
    || [ ! -f assets/generated/sets/all_sets.bin ]; then
  echo "deploy FAILED: no set inventories in assets/generated/sets (tools/collection_data.py, src/dev/collection_models.gd)"; exit 1
fi
mkdir -p .vercel/output/static/sets
cp assets/generated/sets/*.json assets/generated/sets/all_sets.bin .vercel/output/static/sets/
echo "deploy: $(ls -1 .vercel/output/static/sets | wc -l | tr -d ' ') set inventory files at /sets/"

# Geometry the app fetches when someone picks a part the build does not
# carry. Served from /parts/ at the deployment root rather than under
# /b/<sha>/, because it is the same bytes every deploy and the browser
# should keep it across them.
if [ -d assets/web/remote ]; then
  mkdir -p .vercel/output/static/parts
  cp assets/web/remote/*.lbm .vercel/output/static/parts/ 2>/dev/null || true
  # And their exact shapes for the build check, fetched from beside them.
  cp assets/web/remote/*.bwx .vercel/output/static/parts/ 2>/dev/null || true
  count=$(ls -1 .vercel/output/static/parts 2>/dev/null | wc -l | tr -d ' ')
  echo "deploy: $count parts served on demand"
fi

# The landing page sits at the root and the application at /app. Before
# this, / redirected straight into the build, so there was nowhere to
# say what the thing is.
#
# Everything in web/, not just the page. It copied index.html alone,
# which meant the favicon, the manifest and the Open Graph image —
# every file the page references by an absolute path — were simply
# absent from the deployment, and a shared link showed no picture.
# tools/site.py does the copying (leaving out working files whose names
# start with an underscore) and writes the changelog page from
# CHANGELOG.md, so it cannot say anything the release notes do not.
# The home page's head carries Search Console's and Bing's verification
# tags exactly when Vercel's production variables hold
# GOOGLE_SITE_VERIFICATION and BING_SITE_VERIFICATION (searchreach): read
# from Vercel here, never from .env, and never for a unit's preview. A
# read that fails is said and leaves the tags out.
unset GOOGLE_SITE_VERIFICATION BING_SITE_VERIFICATION
if [ "$unit" = 0 ]; then
  while IFS= read -r line; do
    # "${line?}": the line is NAME=value, exported as it is read (shellcheck SC2163 took it for a name).
    case "$line" in GOOGLE_SITE_VERIFICATION=*|BING_SITE_VERIFICATION=*) export "${line?}" ;; esac
  done < <(timeout 120 python3 tools/release/site_verification.py 2> >(sed 's/^/deploy: /' >&2) </dev/null)
fi
python3 tools/site.py .vercel/output/static | sed 's/^/deploy: /' || {
  echo "deploy FAILED: could not put the website together (tools/site.py)"; exit 1; }
[ -f .vercel/output/static/index.html ] && [ -f .vercel/output/static/404.html ] || {
  echo "deploy FAILED: the website has no index.html or 404.html"; exit 1; }
# The home page's first screen in the page as it is served (landing,
# 2026-11-22): the shelf's real models, their pictures copied beside the
# page, and the month's challenge, from the live gallery, else from
# web/_home.json. It never fails the deploy for an answer it could not
# read: the page then asks for them itself (web/landing.js).
# From the same answers, the gallery's first card (seo2): this week's pick
# drawn into each language's gallery.html, its picture beside the page, so
# the first screen's largest picture waits on no list (web/models.js).
HOME_FROM="${HOME_FROM:-https://brickworks.diy}"
timeout 300 node tools/web/home_shelf.mjs .vercel/output/static --from="$HOME_FROM" </dev/null | sed 's/^/deploy: /' || {
  echo "deploy FAILED: could not write the home page's first screen (tools/web/home_shelf.mjs)"; exit 1; }
# /library's every theme as plain links to each theme's own page (seo2), from
# the catalogue this deploy ships: what puts every set three clicks from the home.
timeout 120 node tools/web/library_themes.mjs .vercel/output/static </dev/null | sed 's/^/deploy: /'
[ "${PIPESTATUS[0]}" = 0 ] || { echo "deploy FAILED: could not write /library's themes (tools/web/library_themes.mjs)"; exit 1; }
# The beta's state in every page served as a file, as the server's own pages
# say it (pagefinish): the strip's room held or not from the first frame, so a
# first visit to /profile or the home never jumps when the answer comes. The
# live site's, whose pages these become when promoted; a unit's --beta-open
# its own. Last of the page writers; a beta not read stamps nothing (said).
if [ "$beta_open" = 1 ]; then beta_said=(--beta=open); else beta_said=(--from="$HOME_FROM"); fi
timeout 60 node tools/web/beta_stamp.mjs .vercel/output/static "${beta_said[@]}" </dev/null | sed 's/^/deploy: /'
[ "${PIPESTATUS[0]}" = 0 ] || { echo "deploy FAILED: could not write the beta into the pages (tools/web/beta_stamp.mjs)"; exit 1; }

# The site's pages at addresses without .html: /download, not
# /download.html. The owner, 2026-10-12: "do you realize how oldschool
# that is?" Every page but three is served at its bare name (the
# override), and its old .html address answers with a permanent redirect
# to it, so a link anyone kept still lands. The three: index.html is /,
# 404.html is what any unknown address gets, with a 404, and
# authorize.html is only ever /oauth/authorize, where Claude sends people.
pages=""
# The .br files keep their own file's type: instantiateStreaming takes a
# wasm only as application/wasm.
overrides="\"e/$engine/index.wasm.br\": { \"contentType\": \"application/wasm\" },
    \"e/$engine/index.js.br\": { \"contentType\": \"application/javascript; charset=utf-8\" },
    \"b/$sha/index.pck.br\": { \"contentType\": \"application/octet-stream\" },
    \"b/$sha/index.data.pck.br\": { \"contentType\": \"application/octet-stream\" },
    \"b/$sha/index.parts.bin.br\": { \"contentType\": \"application/octet-stream\" },
    \"b/$sha/index.primitives.bin.br\": { \"contentType\": \"application/octet-stream\" },
    \"b/$sha/index.hdri.bin.br\": { \"contentType\": \"application/octet-stream\" },
    \"b/$sha/index.fonts.bin.br\": { \"contentType\": \"application/octet-stream\" },
    \"b/$sha/index.code.bin.br\": { \"contentType\": \"application/octet-stream\" }"
for name in $WORDS_BR; do
  overrides="$overrides,
    \"b/$sha/$name.br\": { \"contentType\": \"application/octet-stream\" }"
done
if [ -n "${engine_nt:-}" ]; then
  overrides="$overrides,
    \"e/$engine_nt/index.wasm.br\": { \"contentType\": \"application/wasm\" },
    \"e/$engine_nt/index.js.br\": { \"contentType\": \"application/javascript; charset=utf-8\" }"
fi
# The earlier builds' (keep_builds.py), the same.
[ -n "$kept_overrides" ] && overrides="$overrides,
    $kept_overrides"
for page in .vercel/output/static/*.html; do
  name=$(basename "$page" .html)
  case "$name" in index|404|authorize) continue ;; esac
  pages="$pages${pages:+|}$name"
  overrides="$overrides${overrides:+,}\"$name.html\": { \"path\": \"$name\", \"contentType\": \"text/html; charset=utf-8\" }"
done
echo "deploy: pages at /${pages//|/, /}"
# So a route that rewrites to one of these pages names its bare address
# (/live, /de/together): its .html file is found at nothing else, and a dest
# of /live.html answered every watch page with the site's 404 until
# invitepage found it (2026-12-09; tests/test_invite_page.py).
# The landing page and the download page in German, French and Spanish
# (tools/site_lang.py): /de is de/index.html, /de/download de/download.html,
# each .html address and a trailing slash redirected below. A folder of
# the site with an index.html of its own is a language's. Its 404.html is
# what any unknown address in it gets, with a 404 (/de/<it>), and its
# oauth/authorize.html is /de/oauth/authorize, as the English ones are.
langs=""
for home in .vercel/output/static/*/index.html; do
  [ -e "$home" ] || continue
  lang=$(basename "$(dirname "$home")")
  langs="$langs${langs:+|}$lang"
  for page in ".vercel/output/static/$lang"/*.html; do
    name=$(basename "$page" .html)
    [ "$name" = 404 ] && continue
    where="$lang/$name"
    [ "$name" = index ] && where="$lang"
    overrides="$overrides,\"$lang/$name.html\": { \"path\": \"$where\", \"contentType\": \"text/html; charset=utf-8\" }"
  done
done
[ -n "$langs" ] || { echo "deploy FAILED: tools/site.py wrote no language's pages (de/, fr/, es/)"; exit 1; }
echo "deploy: the landing and download pages in /${langs//|/, /}"
# The documentation (tools/docs_site.py, run by tools/site.py): /docs is
# docs.html, a page like the others above, and each of its pages is
# /docs/<name>, from docs/<name>.html, its .html address redirected below.
docs=0
for page in .vercel/output/static/docs/*.html; do
  [ -e "$page" ] || continue
  name=$(basename "$page" .html)
  overrides="$overrides,\"docs/$name.html\": { \"path\": \"docs/$name\", \"contentType\": \"text/html; charset=utf-8\" }"
  docs=$((docs + 1))
done
[ "$docs" -gt 0 ] || { echo "deploy FAILED: tools/site.py wrote no documentation pages (docs/)"; exit 1; }
# And each one's copy in each language (tools/docs_site.py: its frame in the
# language, its words English): /de/docs is de/docs.html, a language's page
# as above; /de/docs/<name> is de/docs/<name>.html.
for page in .vercel/output/static/*/docs/*.html; do
  [ -e "$page" ] || continue
  name=$(basename "$page" .html)
  lang=$(basename "$(dirname "$(dirname "$page")")")
  overrides="$overrides,\"$lang/docs/$name.html\": { \"path\": \"$lang/docs/$name\", \"contentType\": \"text/html; charset=utf-8\" }"
done
# A docs page that moved (docs-site/_moved.json) answers at its old address
# with a 308 to its new one, so a link anyone kept still lands. A section
# that moved ("page#anchor") is the old page's to send on: no fragment
# reaches the server.
# Each language's copy of it too (/de/docs/<old> to /de/docs/<new>).
docs_moved=$(python3 -c 'import json, sys; m = json.load(open("docs-site/_moved.json"))
print("".join("    { \"src\": \"/docs/%s(/|[.]html)?\", \"status\": 308, \"headers\": { \"Location\": \"/docs/%s\" } },\n" % (a, b)
               + "    { \"src\": \"/(%s)/docs/%s(/|[.]html)?\", \"status\": 308, \"headers\": { \"Location\": \"/$1/docs/%s\" } },\n"
               % (sys.argv[1], a, b)
               for a, b in sorted(m.items()) if not a.startswith("$") and "#" not in a), end="")' "$langs") || {
  echo "deploy FAILED: could not read docs-site/_moved.json"; exit 1; }
echo "deploy: $docs documentation pages at /docs/"

# What the pages may load and, above all, where they may send anything.
#
# The app holds a person's own AI keys in the browser, in the site's
# storage, which any script running on any page of this site could read. So
# no script runs here but the site's own: script-src is this origin and the
# hashes of the app page's inline scripts, nothing else, on every page. The
# visit counter is Overlook's script, served from here as web/ov/s.js
# (tools/web/overlook_copy.sh), so a change on Overlook's server can never
# run beside a key; its hits still go to Overlook, which connect-src allows.
# No Trusted Types: Godot's JavaScript bridge evaluates every request as a
# string (eval, ~90 places), so a policy would have to pass all of them, and
# the booklet is written into its own tab with document.write, which that
# tab would refuse.
#
# Then a short list of places a page can talk to at all, so even a script
# that should never have run has nowhere to send a key: itself, the
# counter, Wikimedia (reference pictures), Rebrickable (a person's own sets
# and parts lists, read with their own Rebrickable key: My collection),
# Brickognize (a photo the person chose, to find the part in it: the parts
# bin's camera, src/net/brickognize.gd), the parts store and the sign-in
# service; and for the app, the AI providers a person's own key goes to
# (ProviderSettings' presets, read from the source so a new one is never
# refused) and servers on the person's own computer (Ollama, LM Studio).
# 'unsafe-eval' stays on the app alone, for Godot's JavaScript bridge (its
# size, its address, the clipboard), and 'wasm-unsafe-eval' for the engine.
#
# The sign-in service is Supabase (SUPABASE_URL), where a code is
# redeemed and a session renewed. Named on its own: it was reachable only
# because the parts store happens to be in the same project, and moving
# the parts would have broken every sign-in without a word.
#
# The hash is of the page as served, after its file names were made
# absolute above, not of the page the export wrote. And of every earlier
# build kept beside it (keep_builds.py): one header serves all of b/, so a
# tab sent back to its own build ran none of that page's scripts once the
# shell's changed (12-23: the kept 09ef66068 and e9549332f started nothing
# on brickworks.diy; rel-m528's personstart part 4 named it).
inline_hashes="$(python3 - ".vercel/output/static/b" "$sha" <<'PY'
import base64, hashlib, pathlib, re, sys
root, sha = pathlib.Path(sys.argv[1]), sys.argv[2]
pages = [root / sha / "index.html"] + sorted(p for p in root.glob("*/index.html") if p.parent.name != sha)
seen = []
for page in pages:
    for body in re.findall(r"<script>(.*?)</script>", page.read_text(encoding="utf-8"), re.S):
        made = "'sha256-%s'" % base64.b64encode(hashlib.sha256(body.encode()).digest()).decode()
        if made not in seen:
            seen.append(made)
print(" ".join(seen))
PY
)" || { echo "deploy FAILED: could not hash the app's inline scripts (b/*/index.html)"; exit 1; }
origin_of() {
  python3 -c 'import sys, urllib.parse as u; p = u.urlparse(sys.argv[1]); print(f"{p.scheme}://{p.netloc}")' "$1"
}
parts_origin=""
[ -n "${PARTS_URL:-}" ] && parts_origin="$(origin_of "$PARTS_URL")"
signin_origin=""
[ -n "${SUPABASE_URL:-}" ] && signin_origin="$(origin_of "$SUPABASE_URL")"
# And its Realtime, by its own scheme: a watch page hears a build's parts
# land on it (buildlive, web/live.js).
realtime_origin=""
[ -n "$signin_origin" ] && realtime_origin="${signin_origin/#https:/wss:}"
# Once each, even when they are the same place, as they are today.
connect_extra="$(printf '%s\n' "$parts_origin" "$signin_origin" "$realtime_origin" | awk 'NF && !seen[$0]++' | tr '\n' ' ')"
providers="$(python3 - src/ai/provider_settings.gd <<'PY'
import re, sys, urllib.parse as u
seen = []
for base in re.findall(r'"base": "(https://[^"]+)"', open(sys.argv[1], encoding="utf-8").read()):
    origin = "https://" + u.urlparse(base).netloc
    if origin not in seen:
        seen.append(origin)
print(" ".join(seen))
PY
)" || { echo "deploy FAILED: could not read the providers' addresses (src/ai/provider_settings.gd)"; exit 1; }
for host in https://api.anthropic.com https://api.openai.com; do
  case " $providers " in *" $host "*) ;;
    *) echo "deploy FAILED: the providers' addresses read as '$providers', without $host"; exit 1;; esac
done
reach="'self' https://overlook.technology https://commons.wikimedia.org https://upload.wikimedia.org https://rebrickable.com https://api.brickognize.com ${connect_extra}"
closed="object-src 'none'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'"
# blob: in the site's connect-src: a model page's In your room writes its GLB
# in the page and hands <model-viewer> its blob: address (web/room.js).
# And the hashes of the site's own inline scripts, the pages as served (the
# app's build and engine, under b/ and e/, have their own): the gallery's
# one line that marks an address that asks anything before the first frame,
# so the pick it was served with never shows there (seo2). Any other inline
# script a page carries is allowed by its bytes alone, never by 'unsafe-inline'.
site_hashes="$(python3 - .vercel/output/static <<'PY'
import base64, hashlib, pathlib, re, sys
root = pathlib.Path(sys.argv[1])
seen = []
for page in sorted(root.rglob("*.html")):
    if page.relative_to(root).parts[0] in ("b", "e"):
        continue
    for body in re.findall(r"<script>(.*?)</script>", page.read_text(encoding="utf-8", errors="replace"), re.S):
        made = "'sha256-%s'" % base64.b64encode(hashlib.sha256(body.encode()).digest()).decode()
        if made not in seen:
            seen.append(made)
print(" ".join(seen))
PY
)" || { echo "deploy FAILED: could not hash the site's inline scripts"; exit 1; }
site_csp="default-src 'self'; script-src 'self' ${site_hashes}; worker-src 'self' blob:; connect-src ${reach} blob:; img-src 'self' data: blob:; style-src 'self' 'unsafe-inline'; font-src 'self' data:; media-src 'self' blob:; ${closed}"
# The app may be framed by the site's own pages, and only by them: the home
# page's feed opens the studio in a post (Try it here, web/landing.js
# tryHere; homefeed, 2026-11-23). Every page of the origin is the site's,
# with no script but its own, so nothing else can frame it.
app_closed="object-src 'none'; base-uri 'none'; form-action 'none'; frame-ancestors 'self'"
csp="default-src 'self'; script-src 'self' 'unsafe-eval' 'wasm-unsafe-eval' ${inline_hashes}; worker-src 'self' blob:; connect-src ${reach} ${providers} http://127.0.0.1:* http://localhost:*; img-src 'self' data: blob:; style-src 'self' 'unsafe-inline'; font-src 'self' data:; media-src 'self' blob:; ${app_closed}"
# Where Claude sends someone to sign in (web/authorize.html). Stricter than
# the app's: no eval, and it talks only to itself and the sign-in service.
# And none of the cross-origin isolation headers: the app's threaded build
# needs those, and a page claude.ai opens must not cut itself off from the
# window that opened it, which Cross-Origin-Opener-Policy would.
authorize_csp="default-src 'self'; script-src 'self'; connect-src 'self' ${signin_origin}; img-src 'self' data:; style-src 'self' 'unsafe-inline'; object-src 'none'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'"
# A Build together link's own page (/together/<secret>, web/together.html;
# invitepage, 2026-12-09) has the session's secret in its address: never
# kept by the browser or a cache, never listed by a search engine, and the
# address never sent on to wherever a link on it goes. The rest is every
# site page's (the catch-all below, which a route that answers does not reach).
invite_headers="{ \"Cache-Control\": \"no-store\", \"X-Robots-Tag\": \"noindex, nofollow\",
        \"Referrer-Policy\": \"no-referrer\", \"X-Content-Type-Options\": \"nosniff\",
        \"Cross-Origin-Opener-Policy\": \"same-origin-allow-popups\", \"Cross-Origin-Embedder-Policy\": \"require-corp\",
        \"Cross-Origin-Resource-Policy\": \"same-origin\", \"Content-Security-Policy\": \"$site_csp\" }"

# The site's other pages may open a window that answers them: orangecheck's
# sign-in window hands the page its token through window.opener, which
# Cross-Origin-Opener-Policy: same-origin cuts (2026-10-23,
# api/orangecheck.js). So they send same-origin-allow-popups, and only the
# app keeps same-origin (/app and the build under /b/): cross-origin
# isolation, which its threads need, asks for exactly that.

# Addresses that are not pages, said once each. An unknown one used to be
# redirected to the landing page, which told a mistyped link nothing and
# told a search engine every typo was the home page. It gets the 404 page,
# with a 404, now. The app is /app itself (a rewrite, so the address bar
# keeps it, ?view= and ?model= and all), never cached, since it is what
# names the build; the build it names under /b/<sha>/ is cached forever.
# /pricing, in English and each language, is the plans page's name before
# the owner asked for Plans (2026-11-03), so a link that guessed it lands.
# /beta-hub, in English and each language, was the testers' hub until it
# became the beta's own page (betahome, 2026-11-09): kept links land there.
# /beta-admin was the owner's page of the beta until the console took it in
# (console1, 2026-11-12): it lands on the console's Beta.
# The engine without threads (above) sent as the engine is: its brotli, to a
# browser that takes it.
nothreads_routes=""
if [ -n "${engine_nt:-}" ]; then
  nothreads_routes="{ \"src\": \"/e/$engine_nt/(index[.](wasm|js))\",
      \"has\": [ { \"type\": \"header\", \"key\": \"accept-encoding\", \"value\": \".*br.*\" } ],
      \"dest\": \"/e/$engine_nt/\$1.br\",
      \"headers\": { \"Content-Encoding\": \"br\", \"Vary\": \"Accept-Encoding\" } },
    { \"src\": \"/e/$engine_nt/(index[.](wasm|js))\",
      \"headers\": { \"Vary\": \"Accept-Encoding\" },
      \"continue\": true },"
fi
cat > .vercel/output/config.json <<EOF
{
  "version": 3,
  "crons": [ { "path": "/api/share/sweep", "schedule": "17 4 * * *" },
             { "path": "/api/otp/canary", "schedule": "47 4 * * *" },
             { "path": "/api/share/feature", "schedule": "7 0 * * *" },
             { "path": "/api/share/omr", "schedule": "37 5 * * 1" },
             { "path": "/api/plans/beta-daily", "schedule": "7 5 * * *" },
             { "path": "/api/plans/social-due", "schedule": "*/15 * * * *" },
             { "path": "/api/plans/tally-daily", "schedule": "27 3 * * *" },
             { "path": "/api/plans/owner-notify", "schedule": "*/5 * * * *" },
             { "path": "/api/plans/announce-due", "schedule": "8,23,38,53 * * * *" },
             { "path": "/api/share/prompts", "schedule": "41 * * * *" },
             { "path": "/api/plans/weekly-draft", "schedule": "7 6 * * 1" } ],
  "overrides": { $overrides },
  "routes": [
    { "src": "/index[.]html", "status": 308, "headers": { "Location": "/" } },
    { "src": "/authorize[.]html", "status": 308, "headers": { "Location": "/oauth/authorize" } },
    { "src": "/sets/?", "status": 308, "headers": { "Location": "/library" } },
    { "src": "/($langs)/oauth/authorize[.]html", "status": 308, "headers": { "Location": "/\$1/oauth/authorize" } },
    { "src": "/challenges/?", "status": 308, "headers": { "Location": "/challenge" } },
    { "src": "/pricing([.]html|/)?", "status": 308, "headers": { "Location": "/plans" } },
    { "src": "/($langs)/pricing([.]html|/)?", "status": 308, "headers": { "Location": "/\$1/plans" } },
    { "src": "/beta-hub([.]html|/)?", "status": 308, "headers": { "Location": "/beta" } },
    { "src": "/($langs)/beta-hub([.]html|/)?", "status": 308, "headers": { "Location": "/\$1/beta" } },
    { "src": "/beta-admin([.]html|/)?", "status": 308, "headers": { "Location": "/admin#beta" } },
    { "src": "/collections([.]html)?/?", "dest": "/api/people?op=moved&to=gallery-lists" },
    { "src": "/($langs)/collections([.]html)?/?", "dest": "/api/people?op=moved&to=gallery-lists&lang=\$1" },
    { "src": "/([A-Za-z0-9_-]+)[.]html", "status": 308, "headers": { "Location": "/\$1" } },
$docs_moved
    { "src": "/docs/([A-Za-z0-9_-]+)[.]html", "status": 308, "headers": { "Location": "/docs/\$1" } },
    { "src": "/($langs)/docs/([A-Za-z0-9_-]+)([.]html|/)", "status": 308, "headers": { "Location": "/\$1/docs/\$2" } },
    { "src": "/($langs)/index([.]html)?/?", "status": 308, "headers": { "Location": "/\$1" } },
    { "src": "/($langs)/([A-Za-z0-9_-]+)([.]html|/)", "status": 308, "headers": { "Location": "/\$1/\$2" } },
    { "src": "/($langs)/", "status": 308, "headers": { "Location": "/\$1" } },
    { "src": "/(app|$pages)/", "status": 308, "headers": { "Location": "/\$1" } },
    { "src": "/api/share/sweep", "dest": "/api/share?op=sweep" },
    { "src": "/api/otp/canary", "dest": "/api/otp?op=canary" },
    { "src": "/api/share/feature", "dest": "/api/share?op=feature" },
    { "src": "/api/share/prompts", "dest": "/api/share?op=prompts" },
    { "src": "/api/share/omr", "dest": "/api/share?op=omr" },
    { "src": "/api/plans/beta-daily", "dest": "/api/plans?op=beta_daily" },
    { "src": "/api/plans/social-due", "dest": "/api/plans?op=social_due" },
    { "src": "/api/plans/tally-daily", "dest": "/api/plans?op=tally_daily" },
    { "src": "/api/plans/owner-notify", "dest": "/api/plans?op=owner_notify" },
    { "src": "/api/plans/announce-due", "dest": "/api/plans?op=announce_due" },
    { "src": "/api/plans/weekly-draft", "dest": "/api/plans?op=weekly_draft" },
    { "src": "/auth/(google|github)/?", "dest": "/api/otp?op=way_start&with=\$1" },
    { "src": "/auth/callback/(google|github)/?", "dest": "/api/otp?op=way_back&with=\$1" },
    { "src": "/sitemap[.]xml", "dest": "/api/share?op=sitemap" },
    { "src": "/mail/p/([0-9a-f]{32}[.](png|jpg|webp|gif))", "dest": "/api/people?op=mail_picture&name=\$1" },
    { "src": "/api/(.*)", "dest": "/api/\$1" },
    { "src": "/[.]well-known/oauth-protected-resource(/.*)?", "dest": "/api/oauth?op=resource" },
    { "src": "/[.]well-known/oauth-authorization-server(/.*)?", "dest": "/api/oauth?op=metadata" },
    { "src": "/oauth/register/?", "dest": "/api/oauth?op=register" },
    { "src": "/oauth/token/?", "dest": "/api/oauth?op=token" },
    { "src": "/oauth/revoke/?", "dest": "/api/oauth?op=revoke" },
    { "src": "/oauth/authorize/?", "dest": "/authorize.html",
      "headers": {
        "Content-Security-Policy": "$authorize_csp",
        "X-Content-Type-Options": "nosniff",
        "Referrer-Policy": "no-referrer",
        "Cache-Control": "no-store" } },
    { "src": "/($langs)/oauth/authorize/?", "dest": "/\$1/oauth/authorize.html",
      "headers": {
        "Content-Security-Policy": "$authorize_csp",
        "X-Content-Type-Options": "nosniff",
        "Referrer-Policy": "no-referrer",
        "Cache-Control": "no-store" } },
    { "src": "/sets/(.*[.](json|bin))", "headers": {
        "Cache-Control": "public, max-age=3600, stale-while-revalidate=86400" } },
    { "src": "/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})/?", "dest": "/api/share?op=page&id=\$1&v=\$2" },
    { "src": "/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})[.]mpd", "dest": "/api/share?op=file&id=\$1&v=\$2" },
    { "src": "/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})/parts[.](json|xml|csv|png)", "dest": "/api/share?op=parts&id=\$1&v=\$2&as=\$3" },
    { "src": "/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})/parts-(pab|pab-[1-9][0-9]{0,2})[.]csv", "dest": "/api/share?op=parts&id=\$1&v=\$2&as=\$3" },
    { "src": "/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})/scene[.]json", "dest": "/api/share?op=scene&id=\$1&v=\$2" },
    { "src": "/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})/room[.]json", "dest": "/api/share?op=room&id=\$1&v=\$2" },
    { "src": "/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})[.]png", "dest": "/api/share?op=image&id=\$1&v=\$2" },
    { "src": "/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})[.]cutout[.]png", "dest": "/api/share?op=cutout&id=\$1&v=\$2" },
    { "src": "/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})[.]cutout[.]webp", "dest": "/api/share?op=cutout&id=\$1&v=\$2&as=webp" },
    { "src": "/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})[.]webp", "dest": "/api/share?op=thumb&id=\$1&n=\$2" },
    { "src": "/m/([A-Za-z0-9]{10})/?", "dest": "/api/share?op=page&id=\$1" },
    { "src": "/m/([A-Za-z0-9]{10})[.]png", "dest": "/api/share?op=image&id=\$1" },
    { "src": "/m/([A-Za-z0-9]{10})[.]cutout[.]png", "dest": "/api/share?op=cutout&id=\$1" },
    { "src": "/m/([A-Za-z0-9]{10})[.]cutout[.]webp", "dest": "/api/share?op=cutout&id=\$1&as=webp" },
    { "src": "/m/([A-Za-z0-9]{10})[.]webp", "dest": "/api/share?op=thumb&id=\$1" },
    { "src": "/m/([A-Za-z0-9]{10})[.](mp4|webm)", "dest": "/api/share?op=clip&id=\$1&as=\$2" },
    { "src": "/m/([A-Za-z0-9]{10})[.]mpd", "dest": "/api/share?op=file&id=\$1" },
    { "src": "/m/([A-Za-z0-9]{10})/parts[.](json|xml|csv|png)", "dest": "/api/share?op=parts&id=\$1&as=\$2" },
    { "src": "/m/([A-Za-z0-9]{10})/parts-(pab|pab-[1-9][0-9]{0,2})[.]csv", "dest": "/api/share?op=parts&id=\$1&as=\$2" },
    { "src": "/m/([A-Za-z0-9]{10})/scene[.]json", "dest": "/api/share?op=scene&id=\$1" },
    { "src": "/m/([A-Za-z0-9]{10})/steps/?", "dest": "/api/share?op=steps&id=\$1" },
    { "src": "/m/([A-Za-z0-9]{10})/room[.]json", "dest": "/api/share?op=room&id=\$1" },
    { "src": "/m/([A-Za-z0-9]{10})/changes[.]json", "dest": "/api/share?op=changes&id=\$1" },
    { "src": "/m/([A-Za-z0-9]{10})/embed/?", "dest": "/api/share?op=embed&id=\$1" },
    { "src": "/oembed/?", "dest": "/api/share?op=oembed" },
    { "src": "/u/([a-z0-9-]{3,24})/?", "dest": "/api/people?op=page&handle=\$1" },
    { "src": "/c/([A-Za-z0-9]{10})/?", "dest": "/api/people?op=list_page&id=\$1" },
    { "src": "/live/[A-Za-z0-9]{12}/?", "dest": "/live" },
    { "src": "/together/[A-Za-z0-9_-]{32}/?", "dest": "/together",
      "headers": $invite_headers },
    { "src": "/library/fig/(fig-[0-9]{6})[.]page[.]webp", "dest": "/api/share?op=fig_photo&fig=\$1&as=page" },
    { "src": "/library/fig/(fig-[0-9]{6})[.]webp", "dest": "/api/share?op=fig_photo&fig=\$1&as=card" },
    { "src": "/library/fig/(fig-[0-9]{6})/?", "dest": "/api/share?op=catalog_fig&fig=\$1" },
    { "src": "/($langs)/library/fig/(fig-[0-9]{6})/?", "dest": "/api/share?op=catalog_fig&fig=\$2&lang=\$1" },
    { "src": "/library/set/([A-Za-z0-9][A-Za-z0-9.-]{0,29})/parts[.](json|xml|csv)", "dest": "/api/share?op=catalog_parts&set=\$1&as=\$2" },
    { "src": "/library/set/([A-Za-z0-9][A-Za-z0-9.-]{0,29})[.]jpg", "dest": "/api/share?op=catalog_picture&set=\$1" },
    { "src": "/library/set/([A-Za-z0-9][A-Za-z0-9.-]{0,29})[.]page[.]webp", "dest": "/api/share?op=catalog_photo&set=\$1&as=page" },
    { "src": "/library/set/([A-Za-z0-9][A-Za-z0-9.-]{0,29})[.]webp", "dest": "/api/share?op=catalog_photo&set=\$1&as=card" },
    { "src": "/library/set/([A-Za-z0-9][A-Za-z0-9.-]{0,29})/?", "dest": "/api/share?op=catalog_set&set=\$1" },
    { "src": "/($langs)/library/set/([A-Za-z0-9][A-Za-z0-9.-]{0,29})/?", "dest": "/api/share?op=catalog_set&set=\$2&lang=\$1" },
    { "src": "/($langs)/m/([A-Za-z0-9]{10})/v/([1-9][0-9]{0,5})/?", "dest": "/api/share?op=page&id=\$2&v=\$3&lang=\$1" },
    { "src": "/($langs)/m/([A-Za-z0-9]{10})/?", "dest": "/api/share?op=page&id=\$2&lang=\$1" },
    { "src": "/($langs)/m/([A-Za-z0-9]{10})/steps/?", "dest": "/api/share?op=steps&id=\$2&lang=\$1" },
    { "src": "/($langs)/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})/steps/?", "dest": "/api/share?op=set_steps&id=\$2&lang=\$1" },
    { "src": "/($langs)/m/([A-Za-z0-9]{10})/embed/?", "dest": "/api/share?op=embed&id=\$2&lang=\$1" },
    { "src": "/($langs)/u/([a-z0-9-]{3,24})/?", "dest": "/api/people?op=page&handle=\$2&lang=\$1" },
    { "src": "/($langs)/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})/?", "dest": "/api/share?op=set&id=\$2&lang=\$1" },
    { "src": "/($langs)/c/([A-Za-z0-9]{10})/?", "dest": "/api/people?op=list_page&id=\$2&lang=\$1" },
    { "src": "/($langs)/live/[A-Za-z0-9]{12}/?", "dest": "/\$1/live" },
    { "src": "/($langs)/together/[A-Za-z0-9_-]{32}/?", "dest": "/\$1/together",
      "headers": $invite_headers },
    { "src": "/village/?", "dest": "/api/share?op=village_page" },
    { "src": "/village/scene[.]json", "dest": "/api/share?op=village_scene" },
    { "src": "/village[.]png", "dest": "/api/share?op=village_picture" },
    { "src": "/village/([1-9][0-9]{0,5})[.]png", "dest": "/api/share?op=village_picture&house=\$1" },
    { "src": "/($langs)/village/?", "dest": "/api/share?op=village_page&lang=\$1" },
    { "src": "/talk/?", "dest": "/api/people?op=talk_page" },
    { "src": "/talk[.]rss", "dest": "/api/people?op=talk_rss" },
    { "src": "/talk/new/?", "dest": "/api/people?op=talk_page&new=1" },
    { "src": "/talk/b/(show|help|ideas|challenges|news)/?", "dest": "/api/people?op=talk_page&board=\$1" },
    { "src": "/talk/b/(show|help|ideas|challenges|news)[.]rss", "dest": "/api/people?op=talk_rss&board=\$1" },
    { "src": "/talk/t/([1-9][0-9]{0,11})(?:/[a-z0-9-]{0,80})?/?", "dest": "/api/people?op=talk_page&thread=\$1" },
    { "src": "/talk/p/([A-Za-z0-9]{12})[.]jpg", "dest": "/api/people?op=talk_photo&id=\$1" },
    { "src": "/talk/p/([A-Za-z0-9]{12})[.]card[.]jpg", "dest": "/api/people?op=talk_photo&id=\$1&size=card" },
    { "src": "/($langs)/talk/?", "dest": "/api/people?op=talk_page&lang=\$1" },
    { "src": "/($langs)/talk[.]rss", "dest": "/api/people?op=talk_rss&lang=\$1" },
    { "src": "/($langs)/talk/new/?", "dest": "/api/people?op=talk_page&new=1&lang=\$1" },
    { "src": "/($langs)/talk/b/(show|help|ideas|challenges|news)/?", "dest": "/api/people?op=talk_page&board=\$2&lang=\$1" },
    { "src": "/($langs)/talk/b/(show|help|ideas|challenges|news)[.]rss", "dest": "/api/people?op=talk_rss&board=\$2&lang=\$1" },
    { "src": "/($langs)/talk/t/([1-9][0-9]{0,11})(?:/[a-z0-9-]{0,80})?/?", "dest": "/api/people?op=talk_page&thread=\$2&lang=\$1" },
    { "src": "/sitemaps/index[.]xml", "dest": "/api/share?op=sitemap_index" },
    { "src": "/sitemaps/sets-([1-9][0-9]{0,2})[.]xml", "dest": "/api/share?op=sitemap_sets&n=\$1" },
    { "src": "/sitemaps/sets-($langs)-([1-9][0-9]{0,2})[.]xml", "dest": "/api/share?op=sitemap_sets&lang=\$1&n=\$2" },
    { "src": "/sitemaps/models-($langs)[.]xml", "dest": "/api/share?op=sitemap_models&lang=\$1" },
    { "src": "/sitemaps/figs-([1-9][0-9]{0,2})[.]xml", "dest": "/api/share?op=sitemap_figs&n=\$1" },
    { "src": "/sitemaps/figs-($langs)-([1-9][0-9]{0,2})[.]xml", "dest": "/api/share?op=sitemap_figs&lang=\$1&n=\$2" },
    { "src": "/sitemaps/talk[.]xml", "dest": "/api/people?op=talk_sitemap" },
    { "src": "/sitemaps/challenges[.]xml", "dest": "/api/people?op=challenge_sitemap" },
    { "src": "/sitemaps/themes[.]xml", "dest": "/api/share?op=sitemap_themes" },
    { "src": "/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})/?", "dest": "/api/share?op=set&id=\$1" },
    { "src": "/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})[.]webp", "dest": "/api/share?op=set_cover&id=\$1" },
    { "src": "/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})[.](cutout|cover)[.]webp", "dest": "/api/share?op=set_cover&id=\$1&as=\$2" },
    { "src": "/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})[.]mpd", "dest": "/api/share?op=set_file&id=\$1" },
    { "src": "/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})/parts[.](json|xml|csv)", "dest": "/api/share?op=set_parts&id=\$1&as=\$2" },
    { "src": "/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})/parts-(pab|pab-[1-9][0-9]{0,2})[.]csv", "dest": "/api/share?op=set_parts&id=\$1&as=\$2" },
    { "src": "/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})/scene[.]json", "dest": "/api/share?op=set_scene&id=\$1" },
    { "src": "/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})/steps/?", "dest": "/api/share?op=set_steps&id=\$1" },
    { "src": "/library/([a-z]{2,8}-[A-Za-z0-9_-]{1,120})/room[.]json", "dest": "/api/share?op=set_room&id=\$1" },
    { "src": "/parts/(.*[.](lbm|bwx))", "headers": {
        "Cache-Control": "public, max-age=31536000, immutable" } },
    { "src": "/model-viewer-[0-9.]+/(.*)", "headers": {
        "Cache-Control": "public, max-age=31536000, immutable" }, "continue": true },
    { "src": "/(.*)",
      "headers": {
        "Cross-Origin-Opener-Policy": "same-origin-allow-popups",
        "Cross-Origin-Embedder-Policy": "require-corp",
        "Cross-Origin-Resource-Policy": "same-origin",
        "X-Content-Type-Options": "nosniff",
        "Referrer-Policy": "no-referrer",
        "Content-Security-Policy": "$site_csp"
      },
      "continue": true },
    { "src": "/challenge/?", "has": [ { "type": "query", "key": "id", "value": "[1-9][0-9]{0,15}" } ],
      "dest": "/api/people?op=challenge_page" },
    { "src": "/challenge[.]png", "dest": "/api/people?op=challenge&picture=1" },
    { "src": "/($langs)/challenge/?", "has": [ { "type": "query", "key": "id", "value": "[1-9][0-9]{0,15}" } ],
      "dest": "/api/people?op=challenge_page&lang=\$1" },
    { "src": "/challenge/([1-9][0-9]{0,15})[.]png", "dest": "/api/people?op=challenge_card&id=\$1" },
    { "src": "/($langs)/challenge/([1-9][0-9]{0,15})[.]png", "dest": "/api/people?op=challenge_card&id=\$2&lang=\$1" },
    { "src": "/library/?", "has": [ { "type": "query", "key": "theme", "value": ".+" } ],
      "dest": "/api/share?op=library_hub" },
    { "src": "/($langs)/library/?", "has": [ { "type": "query", "key": "theme", "value": ".+" } ],
      "dest": "/api/share?op=library_hub&lang=\$1" },
    { "src": "/(app|b/.*|e/.*)",
      "headers": { "Cross-Origin-Opener-Policy": "same-origin",
        "Content-Security-Policy": "$csp" },
      "continue": true },
    { "src": "/b/([^/]+)/(.*)",
      "headers": { "Cache-Control": "public, max-age=31536000, immutable",
        "X-Robots-Tag": "noindex" },
      "continue": true },
    { "src": "/e/([^/]+)/(.*)",
      "headers": { "Cache-Control": "public, max-age=31536000, immutable",
        "X-Robots-Tag": "noindex" },
      "continue": true },
    { "src": "/e/$engine/(index[.](wasm|js))",
      "has": [ { "type": "header", "key": "accept-encoding", "value": ".*br.*" } ],
      "dest": "/e/$engine/\$1.br",
      "headers": { "Content-Encoding": "br", "Vary": "Accept-Encoding" } },
    { "src": "/e/$engine/(index[.](wasm|js))",
      "headers": { "Vary": "Accept-Encoding" },
      "continue": true },
    $nothreads_routes
    { "src": "/b/$sha/(index[.](wasm|pck|js|data[.]pck|(parts|primitives|hdri|fonts|code|[a-z][a-z])[.]bin))",
      "has": [ { "type": "header", "key": "accept-encoding", "value": ".*br.*" } ],
      "dest": "/b/$sha/\$1.br",
      "headers": { "Content-Encoding": "br", "Vary": "Accept-Encoding" } },
    { "src": "/b/$sha/(index[.](wasm|pck|js|data[.]pck|(parts|primitives|hdri|fonts|code|[a-z][a-z])[.]bin))",
      "headers": { "Vary": "Accept-Encoding" },
      "continue": true },
    { "src": "/b/([^/]+)/(index[.](pck|data[.]pck|(parts|primitives|hdri|fonts|code|[a-z][a-z])[.]bin))",
      "has": [ { "type": "header", "key": "accept-encoding", "value": ".*br.*" } ],
      "dest": "/b/\$1/\$2.br",
      "headers": { "Content-Encoding": "br", "Vary": "Accept-Encoding" } },
    { "src": "/e/([^/]+)/(index[.](wasm|js))",
      "has": [ { "type": "header", "key": "accept-encoding", "value": ".*br.*" } ],
      "dest": "/e/\$1/\$2.br",
      "headers": { "Content-Encoding": "br", "Vary": "Accept-Encoding" } },
    { "src": "/img/(.*)",
      "headers": { "Cache-Control": "public, max-age=86400, stale-while-revalidate=2592000" },
      "continue": true },
    { "src": "/(site|directory)[.][0-9a-f]{10}[.]css",
      "headers": { "Cache-Control": "public, max-age=31536000, immutable" },
      "continue": true },
    { "src": "/($langs)/words[.]js",
      "has": [ { "type": "query", "key": "v", "value": "[0-9a-f]{10}" } ],
      "headers": { "Cache-Control": "public, max-age=31536000, immutable" },
      "continue": true },
    { "src": "/minifig/(.*)",
      "headers": { "Cache-Control": "public, max-age=86400, stale-while-revalidate=2592000" },
      "continue": true },
    { "src": "/version[.]json",
      "headers": { "Cache-Control": "no-store" },
      "continue": true },
    { "src": "/app", "dest": "/b/$sha/index.html",
      "headers": { "Cache-Control": "no-cache" } },
    { "src": "/b/([^/]+)/?$", "dest": "/b/\$1/index.html" },
    { "handle": "filesystem" },
    { "src": "/parts/(.*)", "status": 404,
      "headers": { "Content-Type": "text/plain" } },
    { "src": "/sets/(.*)", "status": 404,
      "headers": { "Content-Type": "text/plain" } },
    { "src": "/($langs)/.*", "status": 404, "dest": "/\$1/404.html" },
    { "src": "/(.*)", "status": 404, "dest": "/404.html" }
  ]
}
EOF

# .vercel/project.json is written by `vercel link` and says which project
# this deploys to. Without it the CLI would prompt, which a script cannot
# answer, so fail with the fix rather than hang.
if [ ! -f .vercel/project.json ]; then
  echo "deploy FAILED: no .vercel/project.json — run:"
  echo "  npx vercel@48 link --yes --project brickworks --token \$VERCEL_TOKEN"
  exit 1
fi

# Vercel takes at most about 15,000 files a deployment, and past it the CLI
# dies part way with a stack trace (the part geometry was 13,100 of them,
# 2026-10-11): counted here, so a deploy that would go past says so first.
files=$(find .vercel/output -type f | wc -l | tr -d ' ')
echo "deploy: $files files"
[ "$files" -le 15000 ] || { echo "deploy FAILED: $files files, past the 15,000 Vercel takes"; exit 1; }
took "the deployment put together"
echo "deploy $sha -> vercel ($([ "$prod" = 1 ] && echo "production, after checking" || echo preview))"
log="$(mktemp "${TMPDIR:-/tmp}/brickworks-deploy.XXXXXX")"
# Always uploaded unpromoted, even when the domain is the destination.
#
# --prod alone promotes on upload, so the check that follows runs against a
# build that is already the one everybody is getting. It did its job
# once — caught a parse error that stopped the app loading at all — and
# reported it as "deploy FAILED" after the broken build had been live
# for two minutes. A check that runs after the promotion is not a gate,
# it is a postmortem.
#
# --archive=tgz sends one tarball rather than a file at a time. Both of
# this deploy's failures were in the per-file uploader: it aborted Node
# outright on fourteen thousand files, and then twice returned a 500 as
# an HTML page that the CLI tried to parse as JSON. Neither is
# something this end can fix, and neither happens with one upload.
#
# --prod --skip-domain: a production build that no domain points at until
# it is promoted. Vercel builds a team's production deployments before its
# previews, and while the team's other projects deployed to production one
# after another, a preview of this one sat queued for 49 minutes, twice,
# until the release gave up (m112, 2026-10-20). Staged, it waits its turn
# as production does, and promoting it moves the domain onto this build
# rather than queueing a second one. Preview and production differ only in
# a key no page or API here reads, so the checks see what production runs.
#
# So every deployment gets every production secret, and a unit's preview
# runs code nobody has reviewed. --unit withholds the nine it never needs:
# OC_SIGNING_SECRET, which orangecheck asked be kept from unreviewed branch
# code, since their review covers what ships (2026-10-23), and for the same
# reason OC_CONNECT_KEY, which makes and deletes orangecheck accounts
# (2026-10-24, api/_oc.js provision); RESEND_API_KEY,
# so unreviewed code cannot send mail from brickworks.diy (2026-10-24; a
# test inbox still signs in, api/otp.js deliver); and ANTHROPIC_API_KEY,
# which nothing has read since the proxy that spent it went (2026-10-09); and
# CLAUDE_KEY_SECRET, which opens the owner's own Anthropic key sealed in the
# database (api/_claude.js), so unreviewed code holding the database cannot
# open it too (2026-11-18; the checks' pool seals with its own fixed secret);
# and GOOGLE_* and GITHUB_*, the clients signing in with Google and GitHub
# are (api/_ways.js), so unreviewed code never holds their secrets, and a
# preview never offers a way whose provider refuses its address as the
# way back (signinreview F10, 2026-11-24).
# --env NAME= sets one to nothing for this deployment
# alone, over the project's value. Never --env NAME: that sends the value
# in .env. A release's preview and production are reviewed code, and keep
# both.
withheld=(OC_SIGNING_SECRET OC_CONNECT_KEY RESEND_API_KEY ANTHROPIC_API_KEY CLAUDE_KEY_SECRET
  GOOGLE_CLIENT_ID GOOGLE_CLIENT_SECRET GITHUB_CLIENT_ID GITHUB_CLIENT_SECRET)
blank=()
if [ "$unit" = 1 ]; then
  for k in "${withheld[@]}"; do blank+=(--env "$k="); done
  # Resend's webhook (api/_console_mail.js): the checks' own signing secret,
  # nobody's real one, with which a preview keeps only mail to Resend's
  # test inboxes, so a check can play Resend's part.
  blank+=(--env "RESEND_WEBHOOK_SECRET=whsec_YnJpY2t3b3JrcyBjaGVja3MgbWFpbCBzdGFuZC1pbiwgbm9ib2R5IHMgcmVhbCBvbmU=")
  echo "deploy: a unit's preview, without ${withheld[*]}, with the checks' own mail webhook secret"
fi
# Plans on for this deployment alone, never on the project (api/_billing.js):
# test mode, the stand-in's own key and webhook secret (a test's, nobody's
# real one: tests/fixtures/billing/fake_admission.mjs), and the stand-in
# asked for by name, so no request leaves the function for Admission.
if [ "$stand_in" = 1 ]; then
  blank+=(--env BRICKWORKS_BILLING=test --env ADMISSION_KEY=adm_test_00000000000000000000000000000000
    --env ADMISSION_URL=stand-in --env ADMISSION_WEBHOOK_SECRET=adm_whsec_standin0000000000000000000000
    --env ADMISSION_READ_TOKEN=adm_owner_00000000000000000000000000000000)
  echo "deploy: plans on in test mode, against the stand-in Admission"
fi
# Or against the real Admission in test mode (billtest358, 2026-10-29): its
# test key, Stripe's sandbox, no money. ADMISSION_URL set to nothing, so
# the client asks admission.sh whatever the project holds. The webhook
# secret only when .env has one (Admission's test webhook, pointed at this
# preview with the protection bypass on its URL); without it the webhook
# answers 404 here and the rest still runs.
if [ "$billing_test" = 1 ]; then
  blank+=(--env BRICKWORKS_BILLING=test --env "ADMISSION_KEY=$ADMISSION_TEST_KEY" --env ADMISSION_URL=
    --env "ADMISSION_WEBHOOK_SECRET=${ADMISSION_TEST_WEBHOOK_SECRET:-}")
  echo "deploy: plans on in test mode, against Admission's test mode$([ -n "${ADMISSION_TEST_WEBHOOK_SECRET:-}" ] && echo ", its webhook signed" || echo ", no webhook secret")"
fi
# The beta open for this deployment alone (api/_beta.js), never on the
# project: production's stays off until the owner says.
if [ "$beta_open" = 1 ]; then
  blank+=(--env BRICKWORKS_BETA=open)
  echo "deploy: the beta open"
fi
npx --yes vercel@48 deploy --prebuilt --prod --skip-domain --yes --archive=tgz \
  ${blank[@]+"${blank[@]}"} --token "$VERCEL_TOKEN" >"$log" 2>&1
code=$?
url="$(grep -oE 'https://[a-zA-Z0-9.-]+\.vercel\.app' "$log" | tail -1)"
if [ $code -ne 0 ] || [ -z "$url" ]; then
  tail -20 "$log"; echo "deploy FAILED"; rm -f "$log"; exit 1
fi
echo "deploy ok $url"
took "upload"

if [ "$do_check" = 1 ]; then
  # The same proof a local build gets, against what the host actually serves:
  # the title, a new game played through the loading page, and a reload that
  # must find the save still there.
  if [ ! -d tools/web/node_modules/playwright ]; then
    npm install --prefix tools/web --no-audit --no-fund >/dev/null || { echo "deploy FAILED: npm install"; exit 1; }
    npx --prefix tools/web playwright install chromium-headless-shell >/dev/null 2>&1 || true
  fi
  mkdir -p shots
  # The three run side by side, each in a browser of its own, and are read
  # in the order they ran in one after another, with the same gates and
  # words: the first that fails is the one said. One after another they
  # were five of a release's eleven minutes (fastship, 2026-11-23).
  checks="$(mktemp -d "${TMPDIR:-/tmp}/brickworks-checks.XXXXXX")"
  running=(); declare -A pid_of=()
  # Stops whichever checks still run (their browsers with them), for a gate
  # already failed or a deploy stopped.
  stop_checks() {
    local p
    for p in ${running[@]+"${running[@]}"}; do
      pkill -TERM -P "$p" 2>/dev/null; kill -TERM "$p" 2>/dev/null
    done
    wait 2>/dev/null; running=(); rm -rf "$checks"
  }
  trap 'stop_checks; exit 143' TERM INT HUP
  # run_check NAME CMD...: CMD in the background, its words kept to be said
  # in turn, and its seconds with DEPLOY_TIMES=1.
  run_check() {
    local name=$1; shift
    ( since=$EPOCHREALTIME; "$@"; code=$?; took "check: $name" "$since"; exit $code ) \
      >"$checks/$name.log" 2>&1 </dev/null &
    running+=($!); pid_of[$name]=$!
  }
  # The status first, then the page in a browser, as before.
  landing_page() {
    local code
    code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 30 \
      ${VERCEL_BYPASS:+-H "x-vercel-protection-bypass: $VERCEL_BYPASS"} "$url/")
    echo "$code" > "$checks/landing.code"
    [ "$code" = "200" ] || return 1
    VERCEL_BYPASS="${VERCEL_BYPASS:-}" node tools/web/landing_check.mjs --url="$url/"
  }
  # tools/web/check.mjs, with the arguments it actually takes. This said
  # web.mjs and passed --play --reload, none of which exist, so the proof
  # at the end of every deploy was a MODULE_NOT_FOUND printed under a
  # line reading "deploy FAILED" — a check that could only ever fail is
  # worth less than no check, because its failure says nothing.
  # /app, not /. The root is the landing page now, and pointing the
  # check at it meant waiting two minutes for a canvas that was never
  # going to appear on a page of prose.
  run_check app node tools/web/check.mjs --url="$url/app" --out=shots/deploy.png \
      ${VERCEL_BYPASS:+--bypass="$VERCEL_BYPASS"}
  # And that it fits the page. At two device pixels to the point the
  # toolbar ran off at "He…" and the assistant was off the page, on every
  # Retina screen, while every check here passed at one.
  [ "$do_fit" = 1 ] && run_check fit node tools/web/fit_check.mjs --url="$url/app" --quick --out=shots/fit \
      ${VERCEL_BYPASS:+--bypass="$VERCEL_BYPASS"}
  # The landing page is what most people meet first, so a deploy that
  # serves the app but not the page is still a broken deploy.
  run_check landing landing_page

  wait "${pid_of[app]}"; code=$?; cat "$checks/app.log"
  [ $code -eq 0 ] || { stop_checks; echo "deploy FAILED: the build does not run at $url/app"; exit 1; }
  # It says 2 when the app did not start at a size, which on a loaded
  # machine is not the layout.
  if [ "$do_fit" = 1 ]; then
    wait "${pid_of[fit]}"; code=$?; cat "$checks/fit.log"
    case $code in
      0) ;;
      2) stop_checks; echo "deploy FAILED: the app did not start at every size at $url/app"; exit 1 ;;
      *) stop_checks; echo "deploy FAILED: the app does not fit the page at $url/app"; exit 1 ;;
    esac
  else
    echo "deploy: no fit check (--no-fit)"
  fi
  wait "${pid_of[landing]}"; code=$?; cat "$checks/landing.log"
  landing=$(cat "$checks/landing.code" 2>/dev/null)
  if [ "$landing" != "200" ]; then
    stop_checks; echo "deploy FAILED: the landing page answers $landing at $url/"; exit 1
  fi
  # A status code cannot see a page that renders wrong. This one loads it
  # in a browser at phone width and at laptop width: the page had been
  # scrolling sideways on every phone for as long as it has existed,
  # because five header links are 405px in a 358px bar and nothing
  # wrapped them, and a 200 said nothing about it.
  if [ $code -ne 0 ]; then
    stop_checks; echo "deploy FAILED: the landing page does not hold together at $url/"
    exit 1
  fi
  stop_checks; trap - TERM INT HUP
  took "checks, side by side"
  echo "deploy: landing page ok, app runs"
fi
if [ "$prod" = 1 ]; then
  # Promoted only now, with the same build that just passed. Nothing
  # is rebuilt in between, so what goes to the domain is the artefact
  # that was checked rather than another one like it.
  go_live "$url" "$sha" || exit 1
else
  echo "deploy done $url"
fi
rm -f "$log"
