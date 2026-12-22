#!/usr/bin/env python3
"""The last few builds that were live, carried in this deployment beside its own.

    python3 tools/web/keep_builds.py STATIC SHA

STATIC is the deployment as tools/deploy.sh put it together, its build at
STATIC/b/SHA/ and its engine (or engines) at STATIC/e/<hash>/, placed
(tools/web/place_build.py). Prints, on one line, the deploy's overrides for
the files it carried (each .br keeps its own file's type), and says what it
kept on stderr.

Why: every release deployed only its own /b/<sha>/, so a studio open
across a release (six shipped on 2026-12-22) asked its build for a file it
fetches after its start (the late code, the rest of the parts, LDraw's
primitives, Studio's light, the booklet's type, another language, the
knowledge files, a new thread's engine script) and got a 404: what the
person pressed broke under them (the owner's "brickworks is failing to
load", 2026-12-22). Now the live builds before this one stay where their
tabs ask, for KEEP_BUILDS releases (4), and a tab older than that is told
its build is gone and offered a reload that keeps its models (src/boot/
shell.html, UpdateOffer).

Chosen over the alternatives by cost and by what a person meets:
  - Vercel's Skew Protection (the previous deployment answering) needs a
    newer CLI than the vercel@48 the release pins, a project setting, the
    page sending its deployment's id with every fetch, and keeps 12 hours on
    Pro by default: a tab open overnight meets the same 404.
  - A rewrite to the previous deployment's own URL meets its protection and
    pays the transfer twice (in from it, out to the person).
  - Carried, a build is only what a running tab can fetch, as brotli (about
    21 MB of the ~105 MB the deploy sends for its own), uploaded with the
    deploy and never billed unless a tab asks for it: Vercel bills the bytes
    it sends, and only an old tab asks for an old build.

Which builds: the live site's /version.json names the build live now and
those it carries ("kept"); this deployment carries the live one and those
before it, newest first, KEEP_BUILDS in all. Each comes from a cache on this
box (KEEP_CACHE, ~/.cache/brickworks/builds), where every deploy that may go
live leaves its own build; one not there (the first deploy with this, or a
cache cleared) is fetched from the live site once (KEEP_FROM,
https://brickworks.diy), its brotli as sent. Keeping is never worth a
failed release: a build that cannot be had is left out, saying so, and the
deploy goes on.
"""

from __future__ import annotations

import json
import os
import re
import shutil
import sys
import urllib.request
from pathlib import Path

# The files the deploy sends as brotli under /b/ and /e/ (tools/deploy.sh's
# routes): carried as their .br alone, which every browser that can run the
# studio takes. Everything else is carried as it is.
BUILD_BR = re.compile(r"index[.](pck|data[.]pck|(parts|primitives|hdri|fonts|code|[a-z][a-z])[.]bin)")
ENGINE_BR = re.compile(r"index[.](wasm|js)")
SHA = re.compile(r"[0-9a-f]{7,40}(-dirty)?")
HASH = re.compile(r"[0-9a-f]{16}")
COMPLETE = ".complete"
CACHED = 12


def say(text: str) -> None:
    print(f"deploy: {text}", file=sys.stderr, flush=True)


def carried(name: str, brotli: re.Pattern[str]) -> bool:
    """Whether the file [name] of a build or engine folder is carried."""
    if name.endswith(".br"):
        return bool(brotli.fullmatch(name[:-3]))
    # deploy.sh leaves the export's .gz siblings out already; the knowledge's
    # own .gz files are what the app fetches.
    return not brotli.fullmatch(name) and not name.startswith(".")


def engines_of(page: str) -> list[str]:
    """The engines' hashes a build's page names (GODOT_CONFIG engine, nothreads)."""
    return list(dict.fromkeys(re.findall(r'"engine":"/e/([0-9a-f]{16})/', page)))


def copy_carried(source: Path, target: Path, brotli: re.Pattern[str]) -> int:
    """The carried files of folder [source] into [target]; their bytes."""
    total = 0
    for path in sorted(source.rglob("*")):
        if not path.is_file() or not carried(path.name, brotli):
            continue
        to = target / path.relative_to(source)
        to.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, to)
        total += path.stat().st_size
    return total


def replace_dir(made: Path, at: Path) -> None:
    """[made] put at [at] whole, never half."""
    if at.exists():
        old = at.with_name(f".{at.name}.old-{os.getpid()}")
        at.rename(old)
        made.rename(at)
        shutil.rmtree(old, ignore_errors=True)
    else:
        made.rename(at)


def remember(static: Path, sha: str, cache: Path) -> None:
    """This deployment's build and engines left in the cache, for the deploys after it."""
    page = (static / "b" / sha / "index.html").read_text(encoding="utf-8")
    (cache / "b").mkdir(parents=True, exist_ok=True)
    made = cache / "b" / f".{sha}.new-{os.getpid()}"
    shutil.rmtree(made, ignore_errors=True)
    copy_carried(static / "b" / sha, made, BUILD_BR)
    for engine in engines_of(page):
        if not (cache / "e" / engine / COMPLETE).is_file() and (static / "e" / engine).is_dir():
            emade = cache / "e" / f".{engine}.new-{os.getpid()}"
            shutil.rmtree(emade, ignore_errors=True)
            copy_carried(static / "e" / engine, emade, ENGINE_BR)
            (emade / COMPLETE).write_text("")
            replace_dir(emade, cache / "e" / engine)
    (made / COMPLETE).write_text("")
    replace_dir(made, cache / "b" / sha)


def fetch(url: str, brotli: bool) -> bytes:
    """[url]'s bytes as sent: its brotli, unopened, when [brotli]."""
    ask = urllib.request.Request(url, headers={"Accept-Encoding": "br" if brotli else "identity",
                                               "Cache-Control": "no-cache", "User-Agent": "brickworks-deploy"})
    with urllib.request.urlopen(ask, timeout=60) as answer:  # noqa: S310 - our own site
        sent = answer.headers.get("Content-Encoding", "")
        if brotli and sent != "br":
            raise ValueError(f"{url} was not sent as brotli ({sent or 'plain'})")
        if not brotli and sent not in ("", "identity"):
            raise ValueError(f"{url} was sent {sent}")
        return answer.read()


def fetch_build(origin: str, sha: str, cache: Path, knowledge: list[str], here: set[str]) -> None:
    """Build [sha] fetched from the live site into the cache, or raises."""
    base = f"{origin}/b/{sha}/"
    page = fetch(base + "index.html", False).decode("utf-8")
    config = re.search(r'"languages":\[([^\]]*)\]', page)
    languages = re.findall(r'"([a-z]{2})"', config.group(1)) if config else []
    names = ["index.pck", "index.data.pck", "index.code.bin", "index.parts.bin", "index.primitives.bin",
             "index.hdri.bin", "index.fonts.bin"] + [f"index.{code}.bin" for code in languages]
    made = cache / "b" / f".{sha}.new-{os.getpid()}"
    shutil.rmtree(made, ignore_errors=True)
    made.mkdir(parents=True)
    try:
        (made / "index.html").write_text(page, encoding="utf-8")
        for name in names:
            (made / f"{name}.br").write_bytes(fetch(base + name, True))
        for name in ["version.json", "tracer.js"] + [f"knowledge/{one}" for one in knowledge]:
            (made / name).parent.mkdir(parents=True, exist_ok=True)
            (made / name).write_bytes(fetch(base + name, False))
        for engine in engines_of(page):
            if engine in here or (cache / "e" / engine / COMPLETE).is_file():
                continue
            emade = cache / "e" / f".{engine}.new-{os.getpid()}"
            shutil.rmtree(emade, ignore_errors=True)
            emade.mkdir(parents=True)
            at = f"{origin}/e/{engine}/"
            for name in ("index.js", "index.wasm"):
                (emade / f"{name}.br").write_bytes(fetch(at + name, True))
            for name in ("index.audio.worklet.js", "index.audio.position.worklet.js"):
                try:
                    (emade / name).write_bytes(fetch(at + name, False))
                except OSError:
                    pass  # an engine without threads has no worklets
            (emade / COMPLETE).write_text("")
            replace_dir(emade, cache / "e" / engine)
        (made / COMPLETE).write_text("")
        replace_dir(made, cache / "b" / sha)
    finally:
        shutil.rmtree(made, ignore_errors=True)


def live_builds(origin: str) -> list[str]:
    """The build live at [origin] and those it carries, newest first."""
    said = json.loads(fetch(f"{origin}/version.json", False))
    order = [str(said.get("commit", ""))] + [str(one) for one in said.get("kept", [])]
    return [sha for sha in dict.fromkeys(order) if SHA.fullmatch(sha)]


def prune(cache: Path, keep: set[str]) -> None:
    """The cache down to [keep] and the newest CACHED builds, and the engines they name."""
    builds = [path for path in (cache / "b").iterdir() if path.is_dir()] if (cache / "b").is_dir() else []
    builds.sort(key=lambda path: path.stat().st_mtime, reverse=True)
    kept = keep | {path.name for path in builds if not path.name.startswith(".")}.intersection(
        [path.name for path in builds[:CACHED]])
    engines: set[str] = set()
    for path in builds:
        if path.name not in kept:
            shutil.rmtree(path, ignore_errors=True)
        elif (path / "index.html").is_file():
            engines.update(engines_of((path / "index.html").read_text(encoding="utf-8")))
    if (cache / "e").is_dir():
        for path in (cache / "e").iterdir():
            if path.name not in engines:
                shutil.rmtree(path, ignore_errors=True)


def keep_builds(static: Path, sha: str, cache: Path, origin: str, count: int) -> tuple[list[str], dict[str, dict]]:
    """Carry up to [count] earlier live builds into [static]: the shas, and their overrides."""
    here = {path.name for path in (static / "e").iterdir()} if (static / "e").is_dir() else set()
    try:
        remember(static, sha, cache)
    except OSError as trouble:
        say(f"this build not kept for the deploys after it ({trouble})")
    try:
        order = [one for one in live_builds(origin) if one != sha]
    except (OSError, ValueError) as trouble:
        say(f"no earlier builds kept: {origin}/version.json did not say which ({trouble})")
        return [], {}
    knowledge = sorted(path.name for path in (static / "b" / sha / "knowledge").glob("*") if path.is_file())
    placed: list[str] = []
    overrides: dict[str, dict] = {}
    for one in order[:count]:
        build = cache / "b" / one
        if not (build / COMPLETE).is_file():
            try:
                fetch_build(origin, one, cache, knowledge, here)
            except (OSError, ValueError) as trouble:
                say(f"build {one} not kept: not in {cache} and not fetched from {origin} ({trouble})")
                continue
        page = (build / "index.html").read_text(encoding="utf-8") if (build / "index.html").is_file() else ""
        engines = [engine for engine in engines_of(page) if engine not in here]
        if any(not (cache / "e" / engine / COMPLETE).is_file() for engine in engines):
            say(f"build {one} not kept: its engine is in neither this deploy nor {cache}")
            continue
        copy_carried(build, static / "b" / one, BUILD_BR)
        folders = [static / "b" / one]
        for engine in engines:
            copy_carried(cache / "e" / engine, static / "e" / engine, ENGINE_BR)
            here.add(engine)
            folders.append(static / "e" / engine)
        placed.append(one)
        # Each .br sent as its own file's type: a worker's script only as a
        # script (nosniff), a wasm streamed only as application/wasm.
        for folder in folders:
            for path in sorted(folder.rglob("*.br")):
                kind = {"index.wasm": "application/wasm", "index.js": "application/javascript; charset=utf-8"}
                overrides[path.relative_to(static).as_posix()] = {
                    "contentType": kind.get(path.name[:-3], "application/octet-stream")}
    live = static / "version.json"
    if live.is_file():
        said = json.loads(live.read_text(encoding="utf-8"))
        said["kept"] = placed
        live.write_text(json.dumps(said) + "\n", encoding="utf-8")
    prune(cache, set(placed) | {sha})
    return placed, overrides


def main(argv: list[str]) -> int:
    if len(argv) != 3 or not SHA.fullmatch(argv[2]) or not (Path(argv[1]) / "b" / argv[2] / "index.html").is_file():
        print(__doc__.split("\n\n")[1], file=sys.stderr)
        return 2
    static, sha = Path(argv[1]), argv[2]
    cache = Path(os.environ.get("KEEP_CACHE") or Path.home() / ".cache/brickworks/builds")
    origin = os.environ.get("KEEP_FROM", "https://brickworks.diy").rstrip("/")
    count = int(os.environ.get("KEEP_BUILDS", "4"))
    placed, overrides = keep_builds(static, sha, cache, origin, count)
    size = sum(path.stat().st_size for one in placed for path in (static / "b" / one).rglob("*") if path.is_file())
    say(f"earlier builds kept for the tabs still running them: {' '.join(placed) or 'none'}"
        + (f" ({size / 1e6:.0f} MB)" if placed else ""))
    print(",".join(f"{json.dumps(rel)}: {json.dumps(value)}" for rel, value in overrides.items()))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
