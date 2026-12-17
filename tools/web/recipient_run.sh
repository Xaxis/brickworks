#!/bin/bash
# recipient_run.sh PORT OUT [recipient_flow args...] : the person a shared link reaches (loop2), walked on a local
# relay with the real API's code: a stranger's link made with no account (Share, signed out), its links' account a
# throwaway at resend.dev made for the run, its two tables held in the relay (held_tables.mjs), nobody signed in,
# never the owner's account and never brickworks.diy. Serves the export in build/web (tools/export.sh web first).
#
#   set -a; . ./.env; set +a
#   heavy bash tools/web/recipient_run.sh 16370 bench/results/X              (desk and phone)
#   heavy bash tools/web/recipient_run.sh 16370 bench/results/X --sides=phone --before
#
# RELAY_TREE=<another checkout> serves that one's API and build/web instead (an older build, walked with this
# flow). The relay is stopped and the links' account deleted at the end, with every link it holds (the
# stranger's and the recipient's own). Exits as the flow does.
set -u
port="${1:?PORT}"; out="${2:?OUT}"; shift 2
here="$(cd "$(dirname "$0")/../.." && pwd)"
tree="${RELAY_TREE:-$here}"
[ -d "$tree/build/web" ] || { echo "recipient_run: no $tree/build/web (tools/export.sh web)"; exit 2; }
mkdir -p "$out"; out=$(cd "$out" && pwd)
rand=$(head -c4 /dev/urandom | od -An -tx1 | tr -d ' \n')
links="delivered+bw-recipient-links-$rand@resend.dev"
(cd "$tree" && UNLISTED_OWNER_EMAIL="$links" exec node tools/web/relay_server.mjs "$port" --live-db --static=build/web \
  --hold=unlisted_links,unlisted_shares,link_watch,link_mail) > "$out/relay.log" 2>&1 &
relay=$!
trap 'kill $relay 2>/dev/null' EXIT
for _ in $(seq 1 120); do curl -s -o /dev/null "http://127.0.0.1:$port/" && break; read -t 0.5 <> <(:) || true; done
cd "$here" || exit 1
node tools/web/recipient_flow.mjs --url="http://127.0.0.1:$port" --out="$out" "$@" 2>&1 | tee "$out/run.log"
code=${PIPESTATUS[0]}
# The links' account, and every link it holds, taken down.
node --input-type=module -e "
  import { deleteAccount, mintSession } from './tools/web/session.mjs';
  const site = 'http://127.0.0.1:$port', email = '$links';
  const { access_token: t } = await mintSession(email).catch(() => ({}));
  let down = 0;
  if (t) {
    const mine = await (await fetch(site + '/api/share?op=mine', { headers: { authorization: 'Bearer ' + t } })).json();
    for (const one of mine.shared || []) if (one.published) {
      await fetch(site + '/api/share?op=unpublish&id=' + one.id, { method: 'POST',
        headers: { authorization: 'Bearer ' + t, 'content-type': 'application/json' }, body: '{}' });
      down += 1;
    }
  }
  console.log('recipient_run: ' + down + ' links taken down; the links account deleted:', await deleteAccount(email));
" 2>&1 | tail -1 | tee -a "$out/run.log"
exit "$code"
