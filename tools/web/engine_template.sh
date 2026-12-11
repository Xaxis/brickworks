#!/usr/bin/env bash
# The web export templates the presets use (threads and no threads): Godot built from the pinned
# engine source with what the web app never uses left out (tools/web/engine/profile.json, written by
# tools/web/engine_profile.py), at Emscripten's size settings. The stock template carried every
# module and class: 6.89 MB brotli of wasm before a first visit could start (speed1, speed2).
#
#   tools/web/engine_template.sh build    fetch the source, Emscripten and SCons once (into CACHE),
#                                         then build both templates under heavy (about an hour on this
#                                         box, mostly the link) into CACHE/templates/KEY/
#   tools/web/engine_template.sh ensure   put the templates of this recipe at build/engine/, where
#                                         export_presets.cfg's custom_template points; tools/export.sh
#                                         runs it. Fails, naming `build`, when CACHE has none yet.
#   tools/web/engine_template.sh key      this recipe's KEY: the pins, the options and the profile
#
# The pins: the engine is 4.7.2-stable, the commit the stock template is (its banner says
# 4.7.2.stable.official.ed1daf0bf); Emscripten 4.0.20 is what that template was built with, so
# tools/web/wasm_proxy_fix.py and engine_js_fix.py mend this one the same way.
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
REPO=$PWD

GODOT_TAG=4.7.2-stable
GODOT_COMMIT=ed1daf0bf001b61586d9930840f2f1394092c079
EMSDK_VERSION=4.0.20
SCONS_VERSION=4.11.1
PROFILE=tools/web/engine/profile.json
# production=yes as the official builds; full LTO and -Os ("size", the web's default) for the
# smallest wasm that is not slower (-Oz, "size_extra", is). The profile is build_profile=, the copy
# taken when the build began (so an edit while it waits in the queue cannot change what is built).
SCONS_ARGS=(platform=web target=template_release production=yes lto=full optimize=size)

CACHE="${BRICKWORKS_ENGINE_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/brickworks/engine}"
SRC="$CACHE/godot-$GODOT_TAG"
HEAVY="${HEAVY:-$HOME/.claude/claude-core/bin/heavy}"

key() {
  { echo "$GODOT_COMMIT $EMSDK_VERSION $SCONS_VERSION ${SCONS_ARGS[*]}"; cat "${1:-$PROFILE}"; } \
    | sha256sum | cut -c1-16
}

fetch() {
  mkdir -p "$CACHE" || return 1
  if [ ! -d "$SRC/.git" ]; then
    git clone -q --depth 1 --branch "$GODOT_TAG" https://github.com/godotengine/godot.git "$SRC" || return 1
  fi
  [ "$(git -C "$SRC" rev-parse HEAD)" = "$GODOT_COMMIT" ] \
    || { echo "engine_template: $SRC is not $GODOT_COMMIT"; return 1; }
  if [ ! -x "$CACHE/emsdk/upstream/emscripten/emcc" ] \
      || ! grep -q "\"$EMSDK_VERSION\"" "$CACHE/emsdk/upstream/emscripten/emscripten-version.txt" 2>/dev/null; then
    [ -d "$CACHE/emsdk/.git" ] || git clone -q https://github.com/emscripten-core/emsdk.git "$CACHE/emsdk" || return 1
    (cd "$CACHE/emsdk" && ./emsdk install "$EMSDK_VERSION" >/dev/null && ./emsdk activate --embedded "$EMSDK_VERSION" >/dev/null) \
      || { echo "engine_template: Emscripten $EMSDK_VERSION did not install"; return 1; }
  fi
  if [ ! -x "$CACHE/venv/bin/scons" ] || [ "$("$CACHE/venv/bin/scons" --version | grep -oE 'v[0-9]+\.[0-9]+\.[0-9]+' | head -1)" != "v$SCONS_VERSION" ]; then
    python3 -m venv "$CACHE/venv" && "$CACHE/venv/bin/pip" -q install "scons==$SCONS_VERSION" \
      || { echo "engine_template: SCons $SCONS_VERSION did not install"; return 1; }
  fi
}

# One variant (threads=yes or threads=no) built in SRC: SCons keeps each variant's objects apart
# (.nothreads in their names), so the second build only compiles its own.
scons_one() {
  local threads="$1" profile="$2"
  # shellcheck disable=SC1091
  EMSDK_QUIET=1 . "$CACHE/emsdk/emsdk_env.sh" >/dev/null || return 1
  (cd "$SRC" && "$CACHE/venv/bin/scons" -j"${ENGINE_JOBS:-12}" "${SCONS_ARGS[@]}" "build_profile=$profile" \
    "threads=$threads")
}

build() {
  fetch || exit 1
  local k out lock
  k=$(key)
  out="$CACHE/templates/$k"
  if [ -f "$out/web_release.zip" ] && [ -f "$out/web_nothreads_release.zip" ]; then
    echo "engine_template: $k is built already ($out)"; return 0
  fi
  mkdir -p "$out.part" && cp "$PROFILE" "$out.part/profile.json" || exit 1
  # One build at a time in the shared source tree.
  lock="$CACHE/.build-lock"
  until mkdir "$lock" 2>/dev/null; do
    [ -n "$(find "$lock" -maxdepth 0 -mmin +240 2>/dev/null)" ] && { rm -rf "$lock"; continue; }
    sleep 10
  done
  # shellcheck disable=SC2064 # the path now: lock is build()'s own, gone when the trap runs
  trap "rm -rf '$lock'" EXIT
  rm -f "$SRC"/bin/godot.web.template_release.wasm32*.zip
  local t0=$SECONDS
  # The full-LTO link holds the whole engine at once; heavy's queue can be long behind a release.
  export BOX_HEAVY_MEM_MAX="${BOX_HEAVY_MEM_MAX:-24G}" BOX_HEAVY_WAIT="${BOX_HEAVY_WAIT:-21600}"
  "$HEAVY" bash "$REPO/tools/web/engine_template.sh" _scons yes "$out.part/profile.json" \
    || { echo "engine_template: the threads build failed"; exit 1; }
  "$HEAVY" bash "$REPO/tools/web/engine_template.sh" _scons no "$out.part/profile.json" \
    || { echo "engine_template: the no-threads build failed"; exit 1; }
  cp "$SRC/bin/godot.web.template_release.wasm32.zip" "$out.part/web_release.zip" \
    && cp "$SRC/bin/godot.web.template_release.wasm32.nothreads.zip" "$out.part/web_nothreads_release.zip" \
    && printf '{"key": "%s", "engine": "%s", "emsdk": "%s", "scons": "%s", "args": "%s", "seconds": %d}\n' \
      "$k" "$GODOT_COMMIT" "$EMSDK_VERSION" "$SCONS_VERSION" "${SCONS_ARGS[*]}" $((SECONDS - t0)) > "$out.part/build.json" \
    || { echo "engine_template: no templates in $SRC/bin"; exit 1; }
  rm -rf "$out" && mv "$out.part" "$out"
  echo "engine_template: built $k in $((SECONDS - t0)) s -> $out"
  ls -l "$out"
}

ensure() {
  local k dir="$REPO/build/engine"
  k=$(key)
  if [ -f "$dir/KEY" ] && [ "$(cat "$dir/KEY")" = "$k" ] \
      && [ -f "$dir/web_release.zip" ] && [ -f "$dir/web_nothreads_release.zip" ]; then
    return 0
  fi
  local from="$CACHE/templates/$k"
  if [ ! -f "$from/web_release.zip" ] || [ ! -f "$from/web_nothreads_release.zip" ]; then
    echo "engine_template: no web template for this recipe ($k) in $CACHE/templates: run tools/web/engine_template.sh build"
    return 1
  fi
  mkdir -p "$dir" && cp "$from/web_release.zip" "$from/web_nothreads_release.zip" "$dir/" \
    && echo "$k" > "$dir/KEY"
}

case "${1:-}" in
  build) build ;;
  ensure) ensure ;;
  key) key ;;
  _scons) scons_one "$2" "$3" ;;
  *) echo "usage: tools/web/engine_template.sh build|ensure|key"; exit 2 ;;
esac
