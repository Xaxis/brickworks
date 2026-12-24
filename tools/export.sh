#!/usr/bin/env bash
# Export a build with the presets in export_presets.cfg, then print its sizes.
#   tools/export.sh web             build/web/            threads (needs COOP/COEP: tools/web.sh serves them),
#                                   and build/web-nothreads/'s engine beside it (below)
#   tools/export.sh web-nothreads   build/web-nothreads/  for hosts that cannot send those headers
#   tools/export.sh mac             build/mac/Brickworks.app universal, ad-hoc signed
#   tools/export.sh linux           build/linux/brickworks.x86_64
#   tools/export.sh windows         build/windows/Brickworks.exe
#   tools/export.sh desktop         all three of those
#   tools/export.sh all             the web builds and all three desktops
# Add --debug for a debug template. Web builds get a .br sibling of each big
# file, sent as it is (tools/deploy.sh; tools/web/serve.py --compressed). No
# .gz: nothing sends one (Vercel compresses on its own, deploy.sh never
# uploaded them), and making them took CPU from every export (fastship).
# DEPLOY_TIMES=1 says each step's seconds as it ends (tools/deploy.sh).
#
# --config=NAME makes the build from a master configuration (configs/NAME.json,
# docs/DEV.md). Every build is stamped, with a configuration or without one: the
# stamp (src/dev/stamp_build.gd) is written to stamp/build.json for the export to
# pack, taken away again after, and kept beside the build as build.json with the
# sizes, so the shelf, a note and the running build all say what it is.
set -uo pipefail
# Guarded: a cd that fails leaves the script running against
# whatever directory it was started from, which for a deploy means
# shipping something else entirely.
cd "$(dirname "$0")/.." || exit 1
target="${1:-web}"; shift || true
mode=release
for a in "$@"; do
  case "$a" in
    --debug) mode=debug ;;
  esac
done

# Fail up front, in one line, on anything this script runs that is missing: a
# missing brotli used to fail silently in a background job and leave wrong sizes.
need() {
  local missing=() t
  for t in "$@"; do command -v "$t" >/dev/null 2>&1 || missing+=("$t"); done
  if [ ${#missing[@]} -gt 0 ]; then
    echo "export FAILED: not on PATH: ${missing[*]}"; exit 1
  fi
}

# Node, which has brotli built in, or the brotli command.
#
# The command is not on every machine and on Ubuntu it cannot be put
# there without a password. Node is already needed to prove a deploy, so
# it costs nothing and the build still ships its .br files — which are
# not optional: the wasm is 40 MB raw and 9 MB compressed, and a visitor
# downloads whichever one is there.
#
# Quality 11 with the largest window a browser takes (24): these are the
# bytes a visitor waits for, since deploy.sh serves them as they are rather
# than letting Vercel compress on the fly, which sent the wasm as 9.6 MB
# and the pack as 21 MB where 11 makes 6.9 and 15 (load250, 2026-10-24).
# About two minutes for the wasm, the files in parallel. So each output is
# kept by its input's bytes (tools/web/brotli.mjs --cache) in BROTLI_CACHE,
# shared by every worktree: the engine and most packs are the same bytes
# export after export, and only what changed is compressed again.
# BROTLI_CACHE= (empty) keeps nothing.
BROTLI_CACHE="${BROTLI_CACHE-${XDG_CACHE_HOME:-$HOME/.cache}/brickworks/brotli}"
if command -v node >/dev/null 2>&1; then
  squash() { node tools/web/brotli.mjs ${BROTLI_CACHE:+"--cache=$BROTLI_CACHE"} "$1" "$1.br"; }
elif command -v brotli >/dev/null 2>&1; then
  squash() { brotli -f -q 11 -w 24 -o "$1.br" "$1"; }
else
  squash() { echo "export FAILED: neither brotli nor node is on PATH"; return 1; }
fi

# Each step's seconds as it ends, with DEPLOY_TIMES=1: since SINCE (an
# $EPOCHREALTIME) or the step before.
step_at=$EPOCHREALTIME
took() {
  [ "${DEPLOY_TIMES:-}" = 1 ] || return 0
  local now=$EPOCHREALTIME
  awk -v a="$now" -v b="${2:-$step_at}" -v n="$1" 'BEGIN { printf "export time: %s %.1f s\n", n, a - b }'
  step_at=$now
}

human() { awk -v b="$1" 'BEGIN { if (b >= 1048576) printf "%.1f MB", b / 1048576; else printf "%.0f KB", b / 1024 }'; }
bytes() { stat -c %s "$1" 2>/dev/null || stat -f %z "$1" 2>/dev/null || echo 0; }

# Two exports in one copy of the project would trip over each other, so
# they take turns: the lock is a directory (made atomically), and one older
# than an hour was left by a run that died without its trap.
LOCK=build/.export-lock
mkdir -p build
waited=0
until mkdir "$LOCK" 2>/dev/null; do
  if [ -n "$(find "$LOCK" -maxdepth 0 -mmin +60 2>/dev/null)" ]; then rm -rf "$LOCK"; continue; fi
  [ $waited -eq 0 ] && echo "export waiting: another export is running in this copy ($LOCK)"
  waited=$((waited + 1))
  [ $waited -gt 1200 ] && { echo "export FAILED: $LOCK held for 20 minutes"; exit 1; }
  sleep 1
done
trap 'rm -rf "$LOCK"' EXIT


export_one() {
  local preset="$1" out="$2"
  local dir; dir="$(dirname "$out")"
  rm -rf "$dir"; mkdir -p "$dir"
  local log; log="$(mktemp "${TMPDIR:-/tmp}/brickworks-export.XXXXXX")"
  local t0; t0=$(python3 -c 'import time; print(time.time())')
  godot --headless --path . "--export-$mode" "$preset" "$out" >"$log" 2>&1
  local code=$?
  local t1; t1=$(python3 -c 'import time; print(time.time())')
  if [ $code -ne 0 ] || [ ! -e "$out" ] || grep -qE 'SCRIPT ERROR|Parse Error|Compile Error' "$log"; then
    grep -vE '^\s*at: ' "$log" | grep -iE 'error|cannot|failed' | head -30
    echo "export FAILED: $preset -> $out"; rm -f "$log"; return 1
  fi
  rm -f "$log"
  printf "export %s -> %s in %.1f s\n" "$preset" "$dir" "$(echo "$t1 - $t0" | bc)"
}

# Precompressed siblings: the wasm is ~40 MB raw and ~9 MB as brotli.
compress_web() {
  local dir="$1" pids=() f p since=$EPOCHREALTIME
  for f in "$dir"/*.wasm "$dir"/*.pck "$dir"/*.bin "$dir"/*.js "$dir"/*.html; do
    [ -f "$f" ] || continue
    squash "$f" & pids+=($!)
  done
  for p in "${pids[@]}"; do
    wait "$p" || { echo "export FAILED: compressing $dir"; return 1; }
  done
  for f in "$dir/index.wasm" "$dir/index.pck" "$dir/index.data.pck" "$dir/index.code.bin" "$dir/index.parts.bin" \
      "$dir/index.primitives.bin" "$dir/index.hdri.bin" "$dir/index.fonts.bin" "$dir/index.js" $(words_of "$dir"); do
    [ -f "$f.br" ] || { echo "export FAILED: no .br beside $f"; return 1; }
  done
  took "brotli of $dir" "$since"
}

# Each language's words beside the build DIR (index.de.bin...: pck_split.py),
# by path.
words_of() {
  local f
  for f in "$1"/index.[a-z][a-z].bin; do [ -f "$f" ] && echo "$f"; done
}

report_web() {
  local dir="$1"
  local wasm="$dir/index.wasm" pck="$dir/index.pck"
  printf "  wasm %-9s br %s\n" "$(human "$(bytes "$wasm")")" "$(human "$(bytes "$wasm.br")")"
  printf "  pck  %-9s br %s\n" "$(human "$(bytes "$pck")")" "$(human "$(bytes "$pck.br")")"
  local f
  for f in "data.pck:what the start reads, fetched while the scripts compile" \
      "code.bin:the code no first visit runs before its Welcome, after the data pack" \
      "parts.bin:parts fetched after the start" \
      "primitives.bin:LDraw's primitives, when a part needs them" \
      "hdri.bin:Studio's photographed light, when a picture is lit by it" \
      "fonts.bin:the booklet's type, when its PDF or pages are made"; do
    printf "  %-15s %-9s br %-9s (%s)\n" "${f%%:*}" "$(human "$(bytes "$dir/index.${f%%:*}")")" \
      "$(human "$(bytes "$dir/index.${f%%:*}.br")")" "${f#*:}"
  done
  for f in $(words_of "$dir"); do
    printf "  %-15s %-9s br %-9s (%s)\n" "${f##*/index.}" "$(human "$(bytes "$f")")" "$(human "$(bytes "$f.br")")" \
      "a language's words, before the engine starts for a visitor in it"
  done
  local total=0
  for f in "$dir"/*; do
    # tracer.js is fetched only when Best is path traced (photoreal28).
    case "$f" in *.br|*/index.*.bin|*/index.data.pck|*/tracer.js) continue ;; esac
    if [ -f "$f.br" ]; then total=$(( total + $(bytes "$f.br") )); else total=$(( total + $(bytes "$f") )); fi
  done
  printf "  over the wire before the engine starts (brotli where it helps): %s\n" "$(human $total)"
}

# build_web PRESET DIR [STEP...]: the export, and then its compressing in
# the background while the knowledge, the part names and STEP (the engine
# without threads: build_engine's arguments) go on, none of which reads a
# .br. Compressing after each in turn was half of a release's export
# (fastship, 2026-11-23).
build_web() {
  local preset="$1" dir="$2" squashing ok=1; shift 2
  export_one "$preset" "$dir/index.html" || return 1
  # The engine's Emscripten 4.0.20 signals a worker that its call to the main
  # thread is done after letting go of the call's lock, which can freeze the
  # tab for good; signalled first, as Emscripten 5.0.5 does, before anything is
  # compressed (tools/web/wasm_proxy_fix.py, househang).
  python3 tools/web/wasm_proxy_fix.py "$dir/index.wasm" || { echo "export FAILED: $dir/index.wasm not mended"; return 1; }
  # Godot writes each file the page hands it with a copy of its bytes, kept
  # beside the page's own through an iPhone's start; the file system keeps
  # them instead (tools/web/engine_js_fix.py, iphonemem); and its heap grows
  # to what is asked and 8 MB, not a fifth more, as an iPhone gives a page
  # about 300 MB of Wasm memory and never takes any back (phonefit). Only in the engine
  # without threads, the one iPhones and iPads start: with the threaded one
  # mended, Chromium's start read 1.06-1.16x in same-moment pairs both ways
  # round (A/A 1.02), so it stays as Godot made it.
  # A save of the person's files to IndexedDB that fails (a file renamed under
  # it: the autosave's part) is saved again, and said if it keeps failing, in
  # both engines (startdrops): it runs after a write, never in the start.
  # And in both, the wasm is compiled from its response as fetched, not one
  # the loader made to count its bytes, which has no URL: Chromium keeps the
  # compiled engine only against the response's URL, so a return compiled it
  # again (speed7: Welcome back 0.90-0.92x warm in same-moment pairs).
  # And the threaded engine's shared memory is made at 768 MB (512, then 32, where refused), not grown
  # from 32 through the visit: on Android, V8 has no trap handler and a growth on one thread reaches the
  # others late, and two phones lost the studio inside malloc (androidmem, docs/PHONE.md "Android phones
  # and the shared memory's growth").
  if [ "$preset" = "Web (no threads)" ]; then
    python3 tools/web/engine_js_fix.py "$dir/index.js" || { echo "export FAILED: $dir/index.js not mended"; return 1; }
  else
    python3 tools/web/engine_js_fix.py --threaded "$dir/index.js" || { echo "export FAILED: $dir/index.js not mended"; return 1; }
  fi
  # The working set's geometry the first screen does not draw, in a file
  # of its own (tools/web_pack.py): the page fetches it once the engine has
  # its own files and writes it into them (src/boot/shell.html), so nobody
  # waits for it to start.
  cp assets/web/later.bin "$dir/index.parts.bin" || { echo "export FAILED: no assets/web/later.bin (tools/web_pack.py)"; return 1; }
  # The pack cut so the engine waits for the code alone: the catalogue and
  # the rest the start reads beside it, LDraw's primitives and Studio's
  # light fetched when wanted (tools/web/pck_split.py, webload).
  python3 tools/web/pck_split.py "$dir" || { echo "export FAILED: splitting $dir/index.pck"; return 1; }
  # The page every visit fetches first, a return's too, without its comments:
  # src/boot/shell.html keeps them (tools/web/strip_comments.py, speed6).
  python3 tools/web/strip_comments.py --page "$dir/index.html" || { echo "export FAILED: $dir/index.html not stripped"; return 1; }
  took "$preset: mend, split"
  compress_web "$dir" & squashing=$!
  build_rest "$dir" "$@" || ok=0
  # Waited for whatever the rest did, so a failure there never leaves the
  # compressing writing into a build the next export removes.
  wait "$squashing" || ok=0
  [ "$ok" = 1 ] || return 1
  report_web "$dir"
}

# What build_web does beside the compressing: the knowledge and the part
# names beside DIR, then STEP.
build_rest() {
  local dir="$1"; shift
  # The real-set index beside the build, not in the pack every visitor
  # waits for: the app fetches it the first time a design asks for a
  # technique (src/ai/real_snippets.gd), our own scored designs when a
  # design starts (src/ai/design_memory.gd), and real sets' figures and
  # sizes when a design asks for a figure or a scale (src/ai/set_knowledge.gd),
  # and the colours real sets show when a model is reviewed (src/ai/colours_seen.gd).
  mkdir -p "$dir/knowledge"
  cp assets/knowledge/snippets.json.gz assets/knowledge/part_looks.json \
    assets/knowledge/designs.json.gz assets/knowledge/minifig_sets.json \
    assets/knowledge/set_sizes.json assets/knowledge/set_colours.json.gz "$dir/knowledge/" \
    || { echo "export FAILED: no assets/knowledge to put beside $dir"; return 1; }
  # Each part's, colour's and category's name in German, French and Spanish
  # as this build's app says them, for the site's parts lists: deploy.sh
  # puts them beside /api/share (src/dev/write_part_names.gd).
  rm -rf "$dir/part_names" && mkdir -p "$dir/part_names"
  # Watched (tools/probe_watch.py): a script error then quiet would idle forever.
  python3 -I tools/probe_watch.py --label "export: write_part_names.gd" -- \
    godot --headless --path . --script src/dev/write_part_names.gd -- --out="$dir/part_names" > "$dir/part_names/log.txt" 2>&1 \
    || { echo "export FAILED: no part names (src/dev/write_part_names.gd: $dir/part_names/log.txt)"; tail -1 "$dir/part_names/log.txt"; return 1; }
  grep -E '^part_names' "$dir/part_names/log.txt"
  # Best path traced in the browser (photoreal28): the desktop's tracer as
  # WebGL2 shaders in the page's tracer, beside the build, fetched only when
  # Best is pressed (src/render/page_tracer.gd). Fails the export when the
  # desktop's shader moved a line the port replaces.
  python3 tools/web/tracer_port.py --js "$dir/tracer.js" \
    || { echo "export FAILED: no tracer.js (tools/web/tracer_port.py)"; return 1; }
  took "knowledge, part names, tracer"
  [ $# -eq 0 ] || build_engine "$@"
}

# The engine without threads beside the threaded build, for iPhones and
# iPads when the owner's switch is on (nothreads, 2026-11-19; docs/PHONE.md,
# "The no-threads export on WebKit"). Only its engine is deployed
# (tools/web/place_build.py): its index.wasm and index.js, at their own
# /e/<hash>/. So it is exported and split as the threaded build is, and only
# the engine compressed, and every pack it made is held to the threaded
# build's byte for byte: the page reads the threaded build's packs whichever
# engine it starts, so the export stops if one differs.
build_engine() {
  local preset="$1" dir="$2" from="$3" f
  export_one "$preset" "$dir/index.html" || return 1
  took "$preset: export"
  python3 tools/web/wasm_proxy_fix.py "$dir/index.wasm" || { echo "export FAILED: $dir/index.wasm not mended"; return 1; }
  python3 tools/web/engine_js_fix.py "$dir/index.js" || { echo "export FAILED: $dir/index.js not mended"; return 1; }
  cp assets/web/later.bin "$dir/index.parts.bin" || { echo "export FAILED: no assets/web/later.bin (tools/web_pack.py)"; return 1; }
  python3 tools/web/pck_split.py "$dir" || { echo "export FAILED: splitting $dir/index.pck"; return 1; }
  # Its page stripped as the threaded build's is (build_web): place_build.py
  # holds the two pages equal beyond their engine's settings, and refused
  # rel-m477's deploy when only one had lost its comments.
  python3 tools/web/strip_comments.py --page "$dir/index.html" || { echo "export FAILED: $dir/index.html not stripped"; return 1; }
  local pids=() p
  for f in "$dir/index.wasm" "$dir/index.js"; do
    squash "$f" & pids+=($!)
  done
  for p in "${pids[@]}"; do
    wait "$p" || { echo "export FAILED: compressing $dir's engine"; return 1; }
  done
  local same=0
  for f in index.pck index.data.pck index.code.bin index.parts.bin index.primitives.bin index.hdri.bin index.fonts.bin \
      index.audio.worklet.js index.audio.position.worklet.js $(cd "$from" && words_of .); do
    [ -f "$from/$f" ] || continue
    cmp -s "$from/$f" "$dir/$f" || { echo "export FAILED: $dir/$f is not $from/$f byte for byte: the two exports' packs differ"; return 1; }
    same=$((same + 1))
  done
  [ "$same" -ge 6 ] || { echo "export FAILED: only $same of the packs to hold equal in $from"; return 1; }
  printf "  engine without threads: wasm %s br %s; its %d packs the same as %s's, byte for byte\n" \
    "$(human "$(bytes "$dir/index.wasm")")" "$(human "$(bytes "$dir/index.wasm.br")")" "$same" "$from"
  took "$preset: mend, split, brotli, held to $from"
}

build_mac() {
  export_one "macOS" "build/mac/Brickworks.app" || return 1
  local app=build/mac/Brickworks.app
  printf "  app %s (pck %s)\n" "$(du -sh "$app" | cut -f1)" "$(human "$(bytes "$app/Contents/Resources/Brickworks.pck")")"
}

# The other two desktops. A download page that offers one of three is a
# download page most people bounce off.
build_linux() {
  export_one "Linux" "build/linux/brickworks.x86_64" || return 1
  chmod +x build/linux/brickworks.x86_64
  printf "  binary %s (pck %s)\n" \
    "$(human "$(bytes build/linux/brickworks.x86_64)")" \
    "$(human "$(bytes build/linux/brickworks.pck)")"
}

build_windows() {
  export_one "Windows" "build/windows/Brickworks.exe" || return 1
  printf "  exe %s (pck %s)\n" \
    "$(human "$(bytes build/windows/Brickworks.exe)")" \
    "$(human "$(bytes build/windows/Brickworks.pck)")"
}

need godot python3 bc
case "$target" in
  web|web-nothreads|mac|linux|windows|win|desktop|all) ;;
  *) echo "export: unknown target '$target' — try web, mac, linux, windows, desktop or all"; exit 2 ;;
esac
mkdir -p build && touch build/.gdignore
case "$target" in
  web|web-nothreads|all)
    # The engine the presets name (custom_template/release, build/engine/): our own template, built
    # without the modules and classes the app never uses (tools/web/engine_template.sh, speed2), a
    # smaller wasm for every first visit than the stock one.
    bash tools/web/engine_template.sh ensure || { echo "export FAILED: no web engine template"; exit 1; }
    python3 tools/web_pack.py || { echo "export FAILED: web pack"; exit 1; }
    took "engine template, web pack" ;;
esac
# Every LDraw primitive goes in every build (PartForge.SHIPPED: 10 MB of text,
# about 1 MB over the wire): what LDCad draws a flexible part's skin with,
# and what most parts a model file carries are drawn from. A build has no
# vendor/, so without them neither was drawn on the web or in a desktop
# download. On the web they are not in the pack the start waits for but
# fetched the first time a part needs them (tools/web/pck_split.py).
[ -d vendor/ldraw/p ] || { echo "export FAILED: no vendor/ldraw/p (tools/fetch_data.sh)"; exit 1; }
rm -rf assets/ldraw/p && cp -R vendor/ldraw/p assets/ldraw/p \
  || { echo "export FAILED: could not copy the LDraw primitives"; exit 1; }
godot --headless --import >/dev/null 2>&1 || true
took "primitives, import"
# The parts bin's All in order for the web pack's catalogue, worked out here
# once rather than on every first visit (src/dev/write_all_order.gd, webload);
# and the catalogue as columns, which the web build reads in the JSON's
# place (PartLibrary.COLUMNS): the JSON's text and tree grew the page's Wasm
# memory by about 90 MB for good (webstart11). The presets leave the JSON out.
case "$target" in
  web|web-nothreads|all)
    rm -f assets/web/all_order.txt assets/web/catalogue.bin
    python3 -I tools/probe_watch.py --label "export: write_all_order.gd" -- \
      godot --headless --path . --script src/dev/write_all_order.gd 2>&1 \
      | grep -E '^(all_order|catalogue_columns)|the watchdog \(tools/probe_watch.py\)'
    [ -s assets/web/all_order.txt ] || { echo "export FAILED: no assets/web/all_order.txt (src/dev/write_all_order.gd)"; exit 1; }
    [ -s assets/web/catalogue.bin ] || { echo "export FAILED: no assets/web/catalogue.bin (src/dev/write_all_order.gd)"; exit 1; }
    # The first screen's compile a cycle at a time, in the order the main
    # loop loads it on an iPhone or iPad (BrickworksLoop.FIRST_ORDER): one
    # load of all of it held every parse at once, the page's whole 432 MB of
    # Wasm at the start (webstart12).
    python3 tools/web/start_closure.py --order > assets/web/first_order.txt \
      && [ -s assets/web/first_order.txt ] || { echo "export FAILED: no assets/web/first_order.txt (tools/web/start_closure.py --order)"; exit 1; }
    took "all order, catalogue, first order" ;;
esac
case "$target" in
  web) build_web "Web" build/web "Web (no threads)" build/web-nothreads build/web ;;
  web-nothreads) build_web "Web (no threads)" build/web-nothreads ;;
  mac) build_mac ;;
  linux) build_linux ;;
  windows|win) build_windows ;;
  desktop) build_mac && build_linux && build_windows ;;
  all) build_web "Web" build/web && build_web "Web (no threads)" build/web-nothreads \
    && build_mac && build_linux && build_windows ;;
  *) echo "usage: tools/export.sh web|web-nothreads|mac|all [--debug]"; exit 2 ;;
esac
