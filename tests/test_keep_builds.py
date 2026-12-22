"""tools/web/keep_builds.py: a release carries the builds live before it, so a
studio open across the release still finds the files it fetches after its
start under its own /b/<sha>/ (oldtabs, 2026-12-22: every earlier build
answered 404, and an open tab broke at its next late pack).

A deployment is laid out here as deploy.sh and place_build.py leave it, the
live site is a server of this test's own (version.json naming its build and
those it carries, each brotli sent as the deployment sends it), and the
cache is a folder of the test's.
"""

from __future__ import annotations

import http.server
import importlib.util
import json
import re
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location("keep_builds", ROOT / "tools/web/keep_builds.py")
keep_builds = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(keep_builds)

NEW, OLD1, OLD2 = "aaaaaaa11", "bbbbbbb22", "ccccccc33"
ENGINE, ENGINE_OLD = "1111111111111111", "2222222222222222"
PACKS = ["index.pck", "index.data.pck", "index.code.bin", "index.parts.bin", "index.primitives.bin",
         "index.hdri.bin", "index.fonts.bin", "index.de.bin"]


def page(engine: str, sha: str) -> str:
    return ('<script>const GODOT_CONFIG = {"executable":"/b/%s/index","languages":["de"],'
            '"engine":"/e/%s/index"};</script>' % (sha, engine))


def build(at: Path, sha: str, engine: str) -> None:
    """A placed build: its packs and their brotli, the knowledge, its engine."""
    folder = at / "b" / sha
    (folder / "knowledge").mkdir(parents=True)
    (folder / "index.html").write_text(page(engine, sha))
    for name in PACKS:
        (folder / name).write_bytes(f"{sha} {name}".encode())
        (folder / f"{name}.br").write_bytes(f"br {sha} {name}".encode())
    (folder / "knowledge/snippets.json.gz").write_bytes(f"{sha} snippets".encode())
    (folder / "tracer.js").write_text(f"// {sha}")
    (folder / "version.json").write_text(json.dumps({"commit": sha}))
    eng = at / "e" / engine
    eng.mkdir(parents=True, exist_ok=True)
    for name in ("index.js", "index.wasm"):
        (eng / name).write_bytes(f"{engine} {name}".encode())
        (eng / f"{name}.br").write_bytes(f"br {engine} {name}".encode())
    (eng / "index.audio.worklet.js").write_text("// worklet")


class Live(http.server.SimpleHTTPRequestHandler):
    """The live site: a .br sent as its file to a browser taking brotli."""

    def log_message(self, *args) -> None:
        pass

    def send_head(self):
        path = self.translate_path(self.path)
        if "br" in self.headers.get("Accept-Encoding", "") and Path(path + ".br").is_file():
            body = open(path + ".br", "rb")  # noqa: SIM115
            self.send_response(200)
            self.send_header("Content-Encoding", "br")
            self.send_header("Content-Length", str(Path(path + ".br").stat().st_size))
            self.end_headers()
            return body
        return super().send_head()


def serve(folder: Path) -> tuple[str, http.server.ThreadingHTTPServer]:
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0),
                                             lambda *a: Live(*a, directory=str(folder)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return f"http://127.0.0.1:{server.server_address[1]}", server


def deployment(tmp_path: Path) -> Path:
    static = tmp_path / "static"
    build(static, NEW, ENGINE)
    (static / "version.json").write_text(json.dumps({"commit": NEW, "deployed": "now"}))
    return static


def test_the_live_build_and_those_it_carries_go_with_the_release(tmp_path):
    static, cache, live = deployment(tmp_path), tmp_path / "cache", tmp_path / "live"
    # Live: OLD1 (its engine another), carrying OLD2, which this box cached.
    build(live, OLD1, ENGINE_OLD)
    (live / "version.json").write_text(json.dumps({"commit": OLD1, "kept": [OLD2]}))
    build(tmp_path / "earlier", OLD2, ENGINE)
    keep_builds.remember(tmp_path / "earlier", OLD2, cache)
    origin, server = serve(live)
    try:
        placed, overrides = keep_builds.keep_builds(static, NEW, cache, origin, 4)
    finally:
        server.shutdown()
    assert placed == [OLD1, OLD2]
    # OLD1 as the live site sent it: each pack's brotli alone, the rest as is.
    old = static / "b" / OLD1
    assert (old / "index.fonts.bin.br").read_bytes() == f"br {OLD1} index.fonts.bin".encode()
    assert (old / "index.de.bin.br").is_file() and (old / "index.code.bin.br").is_file()
    assert not (old / "index.fonts.bin").exists() and not (old / "index.pck").exists()
    assert (old / "knowledge/snippets.json.gz").read_bytes() == f"{OLD1} snippets".encode()
    assert (old / "tracer.js").is_file() and (old / "index.html").is_file()
    # Its engine, which this release does not have, with it: a new thread's script.
    assert (static / "e" / ENGINE_OLD / "index.js.br").read_bytes() == f"br {ENGINE_OLD} index.js".encode()
    assert (static / "e" / ENGINE_OLD / "index.audio.worklet.js").is_file()
    # OLD2 from the cache; this release's own build and engine untouched.
    assert (static / "b" / OLD2 / "index.primitives.bin.br").read_bytes() == f"br {OLD2} index.primitives.bin".encode()
    assert (static / "b" / NEW / "index.pck").read_bytes() == f"{NEW} index.pck".encode()
    assert (static / "e" / ENGINE / "index.wasm").is_file()
    # Each .br carried keeps its own file's type; this release's own are deploy.sh's.
    assert overrides[f"e/{ENGINE_OLD}/index.js.br"] == {"contentType": "application/javascript; charset=utf-8"}
    assert overrides[f"e/{ENGINE_OLD}/index.wasm.br"] == {"contentType": "application/wasm"}
    assert overrides[f"b/{OLD1}/index.hdri.bin.br"] == {"contentType": "application/octet-stream"}
    assert not any(path.startswith(f"b/{NEW}/") or path.startswith(f"e/{ENGINE}/") for path in overrides)
    # The site's version.json names what it carries, for the release after it.
    said = json.loads((static / "version.json").read_text())
    assert said == {"commit": NEW, "deployed": "now", "kept": [OLD1, OLD2]}
    # And this release's build is in the cache, whole, for the release after it.
    assert (cache / "b" / NEW / keep_builds.COMPLETE).is_file()
    assert (cache / "b" / NEW / "index.code.bin.br").is_file() and not (cache / "b" / NEW / "index.code.bin").exists()
    assert (cache / "b" / OLD1 / keep_builds.COMPLETE).is_file()


def test_it_keeps_no_more_than_asked_and_never_its_own(tmp_path):
    static, cache, live = deployment(tmp_path), tmp_path / "cache", tmp_path / "live"
    for sha in (OLD1, OLD2):
        build(tmp_path / sha, sha, ENGINE)
        keep_builds.remember(tmp_path / sha, sha, cache)
    live.mkdir()
    (live / "version.json").write_text(json.dumps({"commit": NEW, "kept": [OLD1, OLD2]}))
    origin, server = serve(live)
    try:
        placed, _ = keep_builds.keep_builds(static, NEW, cache, origin, 1)
    finally:
        server.shutdown()
    assert placed == [OLD1]
    assert not (static / "b" / OLD2).exists()


def test_a_build_it_cannot_have_never_fails_the_release(tmp_path):
    static, cache, live = deployment(tmp_path), tmp_path / "cache", tmp_path / "live"
    live.mkdir()
    # OLD1 live but not served (a 404 for its page), and not in the cache.
    (live / "version.json").write_text(json.dumps({"commit": OLD1, "kept": [OLD2]}))
    build(tmp_path / "earlier", OLD2, ENGINE)
    keep_builds.remember(tmp_path / "earlier", OLD2, cache)
    origin, server = serve(live)
    try:
        placed, _ = keep_builds.keep_builds(static, NEW, cache, origin, 4)
    finally:
        server.shutdown()
    assert placed == [OLD2]
    assert not (static / "b" / OLD1).exists() and not list(cache.glob("b/.*"))
    # No live site to ask: nothing kept, the release's own build as it was.
    placed, overrides = keep_builds.keep_builds(static, NEW, cache, "http://127.0.0.1:9", 4)
    assert placed == [] and overrides == {}
    assert (static / "b" / NEW / "index.html").is_file()


def test_deploy_carries_them_and_routes_their_brotli():
    deploy = (ROOT / "tools/deploy.sh").read_text()
    assert 'python3 tools/web/keep_builds.py .vercel/output/static "$sha"' in deploy
    assert re.search(r'if \[ "\$unit" = 0 \]; then\n  kept_overrides=', deploy)
    assert '"dest": "/b/\\$1/\\$2.br"' in deploy and '"dest": "/e/\\$1/\\$2.br"' in deploy
    # After this build's own routes, which stay first.
    assert deploy.index('"dest": "/b/$sha/\\$1.br"') < deploy.index('"dest": "/b/\\$1/\\$2.br"')
