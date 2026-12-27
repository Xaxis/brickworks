#!/bin/bash
# challengedoor_run.sh PORT OUT [challengedoor_flow args...] : a month with no entries entered from the home's card
# in one sitting (challengedoor), on a local relay with the real API's code and its writes on (--live-db), its
# console owner a throwaway at resend.dev made for the run (MASTER_EMAIL), so the month and the week it sets are
# the checks' own test ones, which only a page asked with tests=1 shows; never the owner's account, never a live
# challenge row and never brickworks.diy. The site is put together from this checkout (tools/site.py) with the
# export in build/web beside it (tools/export.sh web first): the site's home at /, the export's page at /app
# (relay_server.mjs serves app.html there), so the home's Start goes into the studio on one origin.
#
#   set -a; . ./.env; set +a
#   heavy bash tools/web/challengedoor_run.sh 14191 bench/results/X
#
# RELAY_TREE=<another checkout> serves that one's API, site and build/web instead (the code before, walked with this
# flow: give it this checkout's relay_server.mjs). Take the live database's lock around it (tools/release/live_db.sh
# --alone): the console's test challenges are one at a time. The relay is stopped at the end; the flow deletes
# what it made. Exits as the flow does.
set -u
port="${1:?PORT}"; out="${2:?OUT}"; shift 2
here="$(cd "$(dirname "$0")/../.." && pwd)"
tree="${RELAY_TREE:-$here}"
[ -d "$tree/build/web" ] || { echo "challengedoor_run: no $tree/build/web (tools/export.sh web)"; exit 2; }
mkdir -p "$out"; out=$(cd "$out" && pwd)
site="$out/site"
rm -rf "$site"
(cd "$tree" && python3 tools/site.py "$site") > "$out/site.log" 2>&1 || { echo "challengedoor_run: tools/site.py failed"; exit 2; }
# The export beside the site: its page as app.html, every other file as it is (the .br copies are never sent here).
for f in "$tree"/build/web/*; do
  name=$(basename "$f")
  case "$name" in
    *.br) ;;
    index.html) cp "$f" "$site/app.html" ;;
    *) cp -r "$f" "$site/" ;;
  esac
done
rand=$(head -c4 /dev/urandom | od -An -tx1 | tr -d ' \n')
export MASTER_EMAIL="delivered+bw-cdoor-owner-$rand@resend.dev"
(cd "$tree" && exec node tools/web/relay_server.mjs "$port" --live-db --static="$site") > "$out/relay.log" 2>&1 &
relay=$!
trap 'kill $relay 2>/dev/null; rm -rf "$site"' EXIT
for _ in $(seq 1 120); do curl -s -o /dev/null "http://127.0.0.1:$port/" && break; read -t 0.5 <> <(:) || true; done
cd "$here" || exit 1
node tools/web/challengedoor_flow.mjs --url="http://127.0.0.1:$port" --out="$out" "$@" 2>&1 | tee "$out/run.log"
exit "${PIPESTATUS[0]}"
