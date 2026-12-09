#!/bin/bash
# merge_unit.sh WORKTREE REF "MESSAGE"
# Merge an agent's unit into a staging worktree as the user. The feature map
# is regenerated into the merge commit, and Godot re-imports so new
# class_names resolve; forgetting that broke probes after merges twice.
#
# Several units at once: MERGE_ONLY=1 for each but the last, which runs the
# gates once for all of them given MERGE_BASE=<the commit before the first>.
# Each merge's import and gates waited 15 minutes for heavy, so three units
# took most of an hour (2026-10-30).
#
# Exit 8: a gate (the Python suite, the parse gate, the tool list) never ran
# to its end (heavy gave no slot, it was killed, it gave no verdict), as
# its words above say; 3 and 7 are a script or a test that failed.
set -u
# Before the cd below: $0 may be relative to where it was called from.
HERE=$(cd "$(dirname "$0")" && pwd)
REF=$2; MSG=$3
# Absolute, since the parse gate is handed it after the cd.
W=$(cd "$1" && pwd) || exit 1
cd "$W" || exit 1
# Held until the last gate is done: ship.sh refuses a worktree whose merge
# is still checking, as m26 was shipped while its tool list was (2026-10-14).
LOCK="$(git rev-parse --git-dir)/merging"; touch "$LOCK"; trap 'rm -f "$LOCK"' EXIT
# The author every commit must carry (Vercel seat-checks it): never written here.
AUTHOR=$(bash "$HERE/author.sh") || exit 1
ID=(-c user.name=Xaxis -c "user.email=$AUTHOR")
# Untracked files Godot's import made (.uid) that the branch also carries
# would stop the merge: take them out first. The branch's committed one
# wins even when it differs: the import here made its own for a script the
# release already had untracked, and git refused lib219 silently (m164,
# 2026-10-24). The import below writes any that are missing.
for f in $(git diff --name-only HEAD...$REF -- '*.uid' 2>/dev/null); do
  if [ -f "$f" ] && ! git ls-files --error-unmatch "$f" >/dev/null 2>&1; then rm "$f"; fi
done
# The lists' driver given here as well as in .git/config, so a fresh clone
# merges them an entry at a time too (tools/merge_lists.py).
LISTS=(-c merge.lists.name="one entry a line" -c merge.lists.driver="python3 tools/merge_lists.py %O %A %B %P")
merged=0; out=$(git "${ID[@]}" "${LISTS[@]}" merge --no-ff --no-commit "$REF" 2>&1) && merged=1
# A merge that would not start (an untracked file in the way) leaves no
# conflicts to resolve: say why rather than commit nothing.
if [ $merged = 0 ] && ! git rev-parse -q --verify MERGE_HEAD >/dev/null; then
  echo "MERGE: did not start"; echo "$out" | tail -5; exit 3
fi
# A unit begun before a version was cut: its changelog entries go under
# [Unreleased], not the dated section git merges them into, with or
# without a conflict. Before the docs union below, which would keep both.
python3 "$HERE/changelog_merge.py" "$REF"
if [ $merged = 0 ]; then
  # The cached tool list is generated: take either side, write it again below.
  if git diff --name-only --diff-filter=U | grep -qx tools/mcp_tools.json; then
    git checkout --ours tools/mcp_tools.json && git add tools/mcp_tools.json
  fi
  # So are Analytics' names (tools/insights_names.py, from the code that counts
  # each one): two units that each add a name conflict there every time
  # (keepbytes, then webstart12, 2026-11-19). Either side, written again below.
  if git diff --name-only --diff-filter=U | grep -qx api/_insights_names.js; then
    git checkout --ours api/_insights_names.js && git add api/_insights_names.js
  fi
  # Docs and the generated feature map: the same union every time.
  for f in $(git diff --name-only --diff-filter=U | grep -E '\.md$'); do
    out=$(python3 "$HERE/resolve_docs.py" "$f") && { echo "$out" | grep DOUBLED; git add "$f"; }
  done
  # The site pictures' stamp (tools/site/shots.stamp) names the docs/STUDIO_LAYOUT.md the pictures were taken
  # at: two units that each restamp it conflict there every time (uxfixI3 and uxfixI, 2026-12-09). Either side,
  # then stamped again from the layout just merged above.
  if git diff --name-only --diff-filter=U | grep -qx tools/site/shots.stamp; then
    git checkout --ours tools/site/shots.stamp && python3 tools/site/site_shots.py --stamp >/dev/null \
      && git add tools/site/shots.stamp
  fi
  # The languages' word lists: each unit appends its block at the end, so two units
  # conflict there every time (quiet, then whatsthis, 2026-11-06). Both blocks are
  # kept when no entry is then twice (resolve_po.py); otherwise it stays a conflict.
  for f in $(git diff --name-only --diff-filter=U | grep -E '^locale/.*\.po$'); do
    python3 "$HERE/resolve_po.py" "$f" && git add "$f"
  done
  # The site's word lists and the docs' picture lists: JSON that every unit appends a block to, so two units
  # conflict there at every merge (remixdiff after claudelink, 2026-11-23: 85 files held with the translated
  # pages). Settled by meaning (resolve_json.py: both sides' new keys and ids kept, a value both changed stays a
  # conflict); the translated pages are then written again from the merged words, so either side will do.
  for f in $(git diff --name-only --diff-filter=U | grep -E '^(web/_lang|docs-site/pictures)/.*\.json$'); do
    python3 "$HERE/resolve_json.py" "$f" && git add "$f"
  done
  gen=$(git diff --name-only --diff-filter=U | grep -E '^web/(de|fr|es)/.*\.html$')
  if [ -n "$gen" ] && ! git diff --name-only --diff-filter=U | grep -qE '^web/_lang/'; then
    git checkout --ours -- $gen && python3 tools/site_lang.py >/dev/null && git add web/de web/fr web/es
  fi
  # The docs pictures' lock: two branches that each retake pictures conflict there every time (docshots2, then
  # captions, 12-08); git has already chosen each .webp, so each line is the one whose bytes are the .webp kept.
  if git diff --name-only --diff-filter=U | grep -qx docs-site/img/shots.lock; then
    python3 "$HERE/resolve_shots_lock.py" docs-site/img/shots.lock && git add docs-site/img/shots.lock
  fi
  if git diff --name-only --diff-filter=U | grep -qx .claude/skills/verify/features.json; then
    git checkout --theirs .claude/skills/verify/features.json && git add .claude/skills/verify/features.json
  fi
  if git diff --name-only --diff-filter=U | grep -q .; then
    echo "CONFLICTS:"; git diff --name-only --diff-filter=U; exit 2
  fi
fi
# A browser flow the merge brings in that preview_checks.sh doesn't name holds
# the ship (ship.sh's unwired_flows): rel-m267 was held for bintiles'
# bin_keys_flow.mjs after a whole day's merges (2026-11-06). Stop here, as a
# conflict does, with the merge left to finish once it's named.
# Named in the merge's own preview_checks.sh (the index, here in $W), not this
# script's: a train runs this from the main checkout, whose copy is main's, so
# booksafe's flow, named in the same release, held rel-m268 (2026-11-06).
named=$(git show :tools/release/preview_checks.sh 2>/dev/null || cat "$HERE/preview_checks.sh")
for f in $(git diff --cached --name-only --diff-filter=A -- 'tools/web/*_flow.mjs'); do
  grep -qF "$(basename "$f")" <<< "$named" \
    || { echo "UNWIRED: $(basename "$f") is in no preview check: name it in tools/release/preview_checks.sh, or mark it there '# local only: $(basename "$f")', then commit the merge"; exit 5; }
done
if [ -f tools/insights_names.py ]; then
  python3 tools/insights_names.py >/dev/null && git add api/_insights_names.js \
    || { echo "INSIGHTS: tools/insights_names.py failed on the merge"; exit 6; }
fi
~/.claude/claude-core/bin/featuremap generate --write >/dev/null 2>&1
git add .claude/skills/verify/features.json 2>/dev/null
git "${ID[@]}" commit -q -m "$MSG" || exit 1
git log --oneline -1
[ "${MERGE_ONLY:-}" = 1 ] && exit 0
BASE=${MERGE_BASE:-HEAD^1}
# Imported in every mode: a probe run on the staged worktree before it
# ships finds no class_names without it (rel-m79's grab_probe, "Could not
# find type BrickWorld", the third time a missed import cost a run).
mkdir -p .scratch-data
~/.claude/claude-core/bin/heavy env XDG_DATA_HOME="$PWD/.scratch-data" timeout 900 godot --headless --path . --import > .scratch-data/import.log 2>&1
# An import ended early (its timeout, or a pass that leaves some out) still
# writes the class list, and a probe needing a font or a picture fails far
# from the cause: rel-m222's booklet_pdf, its font "cannot be read" after
# its train's import ran out its 900 s (2026-10-30). fresh_import imports
# again what is unmade, or says what is and stops here.
tools/fresh_import.sh || { echo "$(basename "$0"): $PWD is not imported whole; its import said:"; tail -5 .scratch-data/import.log | sed 's/^/  /'; exit 1; }
echo "imported"
# A unit that did not commit the .uid its import made beside a new script
# or shader brings the script alone; this import made one, and it goes in
# the merge (tests/test_script_uids.py fails a release without it).
uids=$(git ls-files --others --exclude-standard -- '*.gd.uid' '*.gdshader.uid' '*.gdshaderinc.uid')
if [ -n "$uids" ]; then
  echo "$uids" | xargs -d '\n' git add -- && git "${ID[@]}" commit -q --amend --no-edit \
    && echo "with the .uid of $(echo "$uids" | wc -l) new scripts: $(git log --oneline -1)"
fi
# A probe the merge brings in that no suite list names fails the merge here,
# not hours later in a full suite (drag_cost and seated, then step_link). So
# does a call to a method the merge left nowhere (tools/callcheck.py): one
# unit took Builder._lift_on_top out while another's code still called it,
# and six probes went red on the train (2026-11-26).
if grep -q -- '--lists' tools/check.sh 2>/dev/null && ! lists=$(tools/check.sh --lists 2>&1); then
  if grep -q '^callcheck:' <<< "$lists"; then
    echo "$lists" | tail -40
    echo "merge_unit: each call above names a method that is not there; put it back or change the caller, or mark a deliberate one '# callcheck: dynamic, why'"
  else
    echo "$lists" | tail -2; echo "merge_unit: name it once in tools/suite (headless.txt, windowed.txt or out.txt)"
  fi
  exit 4
fi
# The release gate's shellcheck, here, where a unit's script is merged:
# ENGINE_CHECKS (webflows) passed every merge gate and held rel-m334 at
# ci_gate (2026-11-24).
# Found where ci_gate.sh finds it: ~/.local/bin is not on a systemd unit's PATH.
lint=$(command -v shellcheck || { [ -x "$HOME/.local/bin/shellcheck" ] && echo "$HOME/.local/bin/shellcheck"; })
if [ -n "$lint" ] && ! git diff --quiet "$BASE" HEAD -- 'tools/*.sh' 'tools/release/*.sh' 2>/dev/null; then
  if ! "$lint" -S warning tools/*.sh tools/release/*.sh >/dev/null 2>&1; then
    "$lint" -S warning tools/*.sh tools/release/*.sh 2>&1 | head -20; echo "merge_unit: shellcheck, as ci_gate.sh runs it"; exit 5
  fi
fi
# The release gate's Python suite, here: a unit's words went red only at a
# train's ci gate twice in a day (test_made_with after pubbind, then
# test_trademarks after photoreal27's docs line held rel-m346, 2026-11-26).
if python3 -c 'import pytest' 2>/dev/null; then
  runner=pytest; suite=(python3 -m pytest tests/ -q)
else
  runner=minitest; suite=(python3 tools/minitest.py tests/test_*.py)
fi
pyout=$(~/.claude/claude-core/bin/heavy timeout 1800 "${suite[@]}" 2>&1 </dev/null); pystatus=$?
# Ran to its end, or said it never did: heavy's "no slot" (exit 2, its own
# words) is not a failing test, and an exit 0 with no verdict is no pass. The
# runner it ran is named, so its own line is read (forev2 G1), over every file.
if ! ran=$("$HERE/suite_ran.sh" /dev/stdin "$(ls tests/test_*.py | wc -l)" "$runner" <<< "$pyout"); then
  echo "merge_unit: $ran"; exit 8
fi
if [ "$pystatus" != 0 ]; then
  said=$(awk -f tools/failures.awk <<< "$pyout")
  if [ -n "$said" ]; then echo "$said" | head -30; else tail -15 <<< "$pyout"; fi
  echo "merge_unit: the Python suite, as ci_gate.sh runs it"; exit 7
fi
# MERGE_GATES=ship: the parse gate and the tool list are left to ship.sh,
# which runs them once for every unit merged, under the release's priority.
if [ "${MERGE_GATES:-}" = ship ]; then
  ~/.claude/claude-core/bin/featuremap check 2>&1 | tail -1
  exit 0
fi
"$HERE/parse_gate.sh" "$W" "$BASE"; code=$?
[ "$code" = 2 ] && exit 8  # it never ran to its end, and said so: not a script that does not parse
[ "$code" = 0 ] || exit 3
if ! git diff --quiet "$BASE" HEAD -- src/net src/ai tools/mcp_tools.json 2>/dev/null; then
  "$HERE/tool_list.sh" || exit 8
  if ! git diff --quiet -- tools/mcp_tools.json; then
    git add tools/mcp_tools.json
    git "${ID[@]}" commit -q -m "The tool list as the merged app serves it" && git log --oneline -1
  fi
fi
~/.claude/claude-core/bin/featuremap check 2>&1 | tail -3
