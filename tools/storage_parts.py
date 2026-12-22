#!/usr/bin/env python3
"""Put the part geometry somewhere the web build can reach all of it.

The web build ships a working set and fetches the rest on demand. Until
now "the rest" meant files copied into the deployment, and that ran into
a wall: Vercel takes at most 15,000 files in a deployment and the
geometry alone was 13,100 of them. So the on-demand set had to stop at
120 MB, and 15,350 of 28,319 parts were placeable in the browser against
all of them on the desktop — the missing ones being, by construction,
the big interesting pieces, because the budget takes the smallest meshes
first.

Object storage has no such limit. The meshes are named by content hash,
so they are immutable and cacheable forever, and they no longer have to
be re-uploaded on every deploy — which takes the deployment from ~14,000
files to a few dozen.

    tools/storage_parts.py              upload whatever is missing
    tools/storage_parts.py --check      say what would be uploaded
    tools/storage_parts.py --all        re-upload everything

Every deploy runs the first, and listing the bucket's 90,000 names (51 MB
in 90 pages) took a minute of each, to find nothing to upload almost every
time. So a listing that finds every mesh up is written down (STAMP), keyed
by exactly what it was asked about: the bucket and each mesh's name and
size. A run asked about the very same meshes within a day takes that for
its answer and lists nothing; any change to them (a rebuild names its
meshes anew) lists again. The bucket only ever grows (nothing here deletes
from it), so what was up then is up now. --check and --all always list.
Pages asked for eight at a time came back no faster: the server answers
them about one at a time (fastship, 2026-11-23).

Reads SUPABASE_URL and SUPABASE_SECRET_KEY from .env beside the project.
The bucket is public: this is geometry derived from a CC BY licensed
library, and putting a signature on every request would cost a round
trip per part to protect nothing.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import datetime
import hashlib
import json
import os
import sys
import threading
import time
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUCKET = "parts"
# A year. The names are content hashes, so a given name's bytes can
# never change and the only reason to come back is a new part.
CACHE_CONTROL = "public, max-age=31536000, immutable"
WORKERS = 24
# Where the last listing that found every mesh up is written down, shared
# by every worktree (their assets/generated is the main checkout's), and how
# long it is taken for the bucket's answer.
STAMP = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "brickworks" / "storage_parts.json"
STAMP_HOURS = 24


def env() -> tuple[str, str]:
    values: dict[str, str] = {}
    source = ROOT / ".env"
    if source.exists():
        for line in source.read_text().splitlines():
            if "=" in line and not line.startswith("#"):
                key, _, value = line.partition("=")
                values[key.strip()] = value.strip().strip("\"'")
    url = os.environ.get("SUPABASE_URL") or values.get("SUPABASE_URL", "")
    key = os.environ.get("SUPABASE_SECRET_KEY") or values.get("SUPABASE_SECRET_KEY", "")
    if not url or not key:
        sys.exit("storage: no SUPABASE_URL / SUPABASE_SECRET_KEY (.env or environment)")
    return url.rstrip("/"), key


def listing(url: str, key: str) -> set[str]:
    """What is already up there.

    Paged, because the bucket holds tens of thousands of objects and the
    endpoint caps a page well below that — a single unpaged call comes
    back looking like an almost-empty bucket, and every run would then
    re-upload the lot.

    Paged by the name after the last (list-v2's cursor), never by offset:
    storage.search walks every name before an offset one at a time, so the
    131st page of the bucket's 130,552 meshes took up to 5.7 s of the live
    database, and one listing 131 such pages (dbload, 2026-12-22). By
    cursor a page deep in takes what the first does (0.2 s).
    """
    have: set[str] = set()
    cursor = None
    while True:
        asked = {"prefix": "", "limit": 1000, "with_delimiter": True}
        if cursor:
            asked["cursor"] = cursor
        request = urllib.request.Request(
            f"{url}/storage/v1/object/list-v2/{BUCKET}",
            data=json.dumps(asked).encode(),
            method="POST",
            headers={
                "apikey": key,
                "authorization": f"Bearer {key}",
                "content-type": "application/json",
            },
        )
        with urllib.request.urlopen(request, timeout=60) as reply:
            page = json.load(reply)
        have.update(row["name"] for row in page.get("objects") or [] if row.get("id"))
        cursor = page.get("nextCursor")
        if not page.get("hasNext") or not cursor:
            return have


def stamp_key(url: str, sizes: dict[str, int]) -> str:
    """What a listing was asked about: the bucket, and each mesh's name and size."""
    digest = hashlib.sha256(f"{url}/{BUCKET}\n".encode())
    for name in sorted(sizes):
        digest.update(f"{name}\t{sizes[name]}\n".encode())
    return digest.hexdigest()


def stamped(key: str, stamp: Path | None = None, now: float | None = None) -> str | None:
    """When a listing asked about exactly KEY found every mesh up, if it
    was within STAMP_HOURS; else None."""
    stamp = stamp or STAMP
    try:
        said = json.loads(stamp.read_text())
        at = float(said["at"])
    except (OSError, ValueError, KeyError, TypeError):
        return None
    now = time.time() if now is None else now
    if said.get("key") != key or not 0 <= now - at < STAMP_HOURS * 3600:
        return None
    return datetime.datetime.fromtimestamp(at, datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC")


def write_stamp(key: str, count: int, stamp: Path | None = None) -> None:
    """A listing asked about KEY found all COUNT meshes up. Whole, then
    named, so a deploy reading it at once finds all of it or nothing."""
    stamp = stamp or STAMP
    try:
        stamp.parent.mkdir(parents=True, exist_ok=True)
        part = stamp.with_name(f"{stamp.name}.{os.getpid()}.part")
        part.write_text(json.dumps({"key": key, "at": time.time(), "meshes": count}))
        os.replace(part, stamp)
    except OSError as trouble:
        print(f"  (could not write {stamp}: {trouble})")


def upload(url: str, key: str, path: Path) -> str | None:
    """Send one mesh. Returns an error to report, or None."""
    data = path.read_bytes()
    request = urllib.request.Request(
        f"{url}/storage/v1/object/{BUCKET}/{path.name}",
        data=data,
        method="POST",
        headers={
            "apikey": key,
            "authorization": f"Bearer {key}",
            "content-type": "application/octet-stream",
            "cache-control": CACHE_CONTROL,
            # Overwrite rather than fail when a previous run died partway
            # through a file.
            "x-upsert": "true",
        },
    )
    for attempt in range(4):
        try:
            with urllib.request.urlopen(request, timeout=120):
                return None
        except urllib.error.HTTPError as problem:
            if problem.code in (429, 500, 502, 503, 504) and attempt < 3:
                time.sleep(2 ** attempt)
                continue
            return f"{path.name}: HTTP {problem.code}"
        except Exception as problem:  # noqa: BLE001 - network, anything goes
            if attempt < 3:
                time.sleep(2 ** attempt)
                continue
            return f"{path.name}: {problem}"
    return f"{path.name}: gave up"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true",
                        help="say what would be uploaded and stop")
    parser.add_argument("--all", action="store_true",
                        help="re-upload even what is already there")
    parser.add_argument("--reverse", action="store_true",
                        help="work from the end of the list, so a second "
                             "copy of this can run alongside the first and "
                             "the two meet in the middle instead of racing "
                             "each other up the same order")
    args = parser.parse_args()

    url, key = env()
    source = ROOT / "assets" / "generated" / "parts"
    meshes = sorted(source.glob("*.lbm"))
    if not meshes:
        sys.exit(f"storage: no geometry in {source} (tools/build_meshes.py)")
    # And each shape's exact colliders and connectors (tools/build_exact.py),
    # which the web build fetches from beside its geometry as <hash>.bwx for
    # the build check. Without them the browser checks by the lattice alone.
    exact = sorted((ROOT / "assets" / "generated" / "exact").glob("*.bwx"))
    if exact:
        print(f"storage: {len(exact):,} exact shapes as well")
    meshes += exact

    sizes = {mesh.name: mesh.stat().st_size for mesh in meshes}
    total_bytes = sum(sizes.values())
    print(f"storage: {len(meshes):,} meshes, {total_bytes / 1e6:.0f} MB on disk")

    asked = stamp_key(url, sizes)
    when = None if args.check or args.all else stamped(asked)
    if when:
        print(f"  already up: {len(meshes):,} (these very meshes were all up at {when}; not listed again)")
        print("  to upload : 0  (0 MB)")
        return 0

    have: set[str] = set() if args.all else listing(url, key)
    if have:
        print(f"  already up: {len(have):,}")
    todo = [mesh for mesh in meshes if mesh.name not in have]
    if not todo and not args.all:
        write_stamp(asked, len(meshes))
    if args.reverse:
        todo.reverse()
    todo_bytes = sum(mesh.stat().st_size for mesh in todo)
    print(f"  to upload : {len(todo):,}  ({todo_bytes / 1e6:.0f} MB)")
    # Which ones, not just how many. A count on its own cannot tell you
    # whether the bucket is missing six obscure stickers or six parts a
    # model on the front page is built from.
    for mesh in sorted(todo, key=lambda m: -m.stat().st_size)[:10]:
        print(f"    {mesh.name}  {mesh.stat().st_size / 1e6:.1f} MB")
    if len(todo) > 10:
        print(f"    ... {len(todo) - 10:,} more")
    if args.check or not todo:
        return 0

    done = 0
    failures: list[str] = []
    lock = threading.Lock()
    started = time.time()

    def send(mesh: Path) -> None:
        nonlocal done
        problem = upload(url, key, mesh)
        with lock:
            done += 1
            if problem:
                failures.append(problem)
            if done % 500 == 0 or done == len(todo):
                rate = done / max(time.time() - started, 0.001)
                left = (len(todo) - done) / max(rate, 0.001)
                print(f"  {done:>6,}/{len(todo):,}  {rate:>5.0f}/s  "
                      f"{left / 60:>4.1f} min left", flush=True)

    with concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        list(pool.map(send, todo))

    print(f"\n  uploaded {done - len(failures):,} in "
          f"{(time.time() - started) / 60:.1f} min")
    if failures:
        print(f"  failed {len(failures):,}:")
        for line in failures[:10]:
            print(f"    {line}")
        return 1
    print(f"  public at {url}/storage/v1/object/public/{BUCKET}/<hash>.lbm")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
