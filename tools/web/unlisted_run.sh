#!/bin/bash
# unlisted_run.sh PORT OUT [FLOW...] : Share with no account (uxfixW, supabase/unlisted_links.sql) proved on a
# local relay with the real API's code, before the SQL is applied: its two tables held in the relay
# (held_tables.mjs), its links' account and the console's owner throwaways at resend.dev made for the run, never
# the owner's and never production data. Serves the export in build/web (tools/export.sh web first).
#
#   set -a; . ./.env; set +a
#   heavy bash tools/web/unlisted_run.sh 16290 bench/results/X share first_build tabsfloor
#
# FLOW: share (share_flow --signed-out), first_build (first_build_flow --to-end, its last steps' Share it
# signed out: uxaudit11's German sharer at 1024 light, the keep's pause waited on the Save card), tabsfloor
# (tabsfloor_flow); all three when none is named. Each one's log and pictures in OUT/<flow>/.
# The relay is stopped and the throwaways deleted at the end (share_flow deletes the links' account with every
# test link it holds; a run without it takes them down here). Exits 1 when any flow failed.
set -u
port="${1:?PORT}"; out="${2:?OUT}"; shift 2
flows=("$@"); [ ${#flows[@]} -eq 0 ] && flows=(first_build tabsfloor share)
cd "$(dirname "$0")/../.." || exit 1
[ -d build/web ] || { echo "unlisted_run: no build/web (tools/export.sh web)"; exit 2; }
mkdir -p "$out"; out=$(cd "$out" && pwd)
rand=$(head -c4 /dev/urandom | od -An -tx1 | tr -d ' \n')
links="delivered+bw-unlisted-links-$rand@resend.dev"
master="delivered+bw-unlisted-master-$rand@resend.dev"
UNLISTED_OWNER_EMAIL="$links" MASTER_EMAIL="$master" node tools/web/relay_server.mjs "$port" --live-db --static=build/web \
  --hold=unlisted_links,unlisted_shares > "$out/relay.log" 2>&1 &
relay=$!
trap 'kill $relay 2>/dev/null' EXIT
for _ in $(seq 1 120); do curl -s -o /dev/null "http://127.0.0.1:$port/" && break; read -t 0.5 <> <(:) || true; done
# One link made first, as a deployment's function has made one before a person's: a fresh relay's first publish
# reads the parts table and the library's index (4 s more than the next, measured 12-11), which no flow is about.
node --input-type=module -e "
  import { randomBytes } from 'node:crypto';
  const r = await fetch('http://127.0.0.1:$port/api/share?op=unlisted', { method: 'POST',
    headers: { 'content-type': 'application/json' }, body: JSON.stringify({ claim: randomBytes(32).toString('hex'),
    name: 'Warm the relay', model: '0 Warm\n0 Name: warm.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n' }) });
  console.log('unlisted_run: the relay warmed by one link (' + r.status + ')');
" 2>&1 | tail -1
failed=0
shared=0
for flow in "${flows[@]}"; do
  mkdir -p "$out/$flow"
  code=0
  case "$flow" in
    share) node tools/web/share_flow.mjs --signed-out --url="http://127.0.0.1:$port/app" --links-owner="$links" \
             --master="$master" --out="$out/$flow" > "$out/$flow/run.log" 2>&1 || code=$? ;;
    first_build) node tools/web/first_build_flow.mjs --to-end --sizes=1024x768:light --end-size=1024x768:light \
             --lang=de --url="http://127.0.0.1:$port" \
             --out="$out/$flow" > "$out/$flow/run.log" 2>&1 || code=$? ;;
    tabsfloor) node tools/web/tabsfloor_flow.mjs --url="http://127.0.0.1:$port/app" --out="$out/$flow" \
             > "$out/$flow/run.log" 2>&1 || code=$? ;;
    *) echo "unlisted_run: no flow $flow"; continue ;;
  esac
  # share_flow deletes the links' account at its end: a flow after it would make it again.
  [ "$flow" = share ] && shared=1 || shared=0
  echo "$flow: exit $code ($(tail -1 "$out/$flow/run.log"))"
  [ $code -ne 0 ] && failed=1
done
# Unless share_flow ran last, the links' account (and its test links) is taken down here.
if [ $shared -eq 0 ]; then
  node --input-type=module -e "
    import { deleteAccount, mintSession } from './tools/web/session.mjs';
    const site = 'http://127.0.0.1:$port', email = '$links';
    const { access_token: t } = await mintSession(email).catch(() => ({}));
    if (t) {
      const mine = await (await fetch(site + '/api/share?op=mine', { headers: { authorization: 'Bearer ' + t } })).json();
      for (const one of mine.shared || []) if (one.published) await fetch(site + '/api/share?op=unpublish&id=' + one.id,
        { method: 'POST', headers: { authorization: 'Bearer ' + t, 'content-type': 'application/json' }, body: '{}' });
    }
    console.log('the links account deleted:', await deleteAccount(email));
    await deleteAccount('$master');
  " 2>&1 | tail -2
fi
exit $failed
