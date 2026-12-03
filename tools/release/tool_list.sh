#!/bin/bash
# tool_list.sh : write tools/mcp_tools.json again from the app in this
# checkout (src/dev/mcp_sync_probe.gd --write), in a heavy slot. Prints the
# check's ok and FAIL lines; exits 0 only when the check ran to its end (its
# "in step" line or its "N FAILURE(S)" count), else 2 and says it NEVER RAN.
#
# merge_unit.sh and merge_finish.sh piped it through grep, so its exit was
# grep's: a check that got no slot (heavy says so on stderr, exit 2), or was
# killed, wrote no list and said nothing, and the merge went on with the old
# one (failopen, 11-30). Its FAIL lines are left to the release's own check
# (ship.sh), as before: this one writes the list.
mkdir -p .scratch-data
# Watched inside heavy (tools/probe_watch.py): a script error then quiet ends in 120 s, not 1200.
out=$(~/.claude/claude-core/bin/heavy env XDG_DATA_HOME="$PWD/.scratch-data" timeout 1200 \
  python3 -I tools/probe_watch.py --label "tool list: mcp_sync_probe" -- \
  godot --headless --path . --script src/dev/mcp_sync_probe.gd -- --write 2>&1 </dev/null); code=$?
grep -E "^  (ok|FAIL)|in step" <<< "$out"
if ! grep -qE '^the MCP is in step with the app|^[0-9]+ FAILURE' <<< "$out"; then
  echo "tool list: NEVER RAN to its end (exit $code), tools/mcp_tools.json not written: $(grep -m1 -E '^(heavy|gpu): (no slot|no lease)' <<< "$out" || grep -vE '^[[:space:]]*$' <<< "$out" | tail -1 | cut -c1-120)"
  exit 2
fi
exit 0
