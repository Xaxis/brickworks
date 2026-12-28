"""The app holds a file from disk to its Library model as the site holds a
published one (filecredit, APP_UX15 F7): src/net/library_credit.gd counts a
file's parts as api/share.js checkModel counts them, names it as
api/_omr_credit.js nameInside names it, and holds one file to another as
heldTo does. Run on real files: the app's reading dumped by
src/dev/library_needs_dump.gd, the site's by its own functions in node, and
the two compared file by file and pair by pair. Before filecredit there was
no LibraryCredit, and the dump fails to load.

Also what the server refuses: a publish said to be somebody else's Library
model, or under CC BY 2.0, that the site cannot hold there
(api/share.js libraryClaimUnheld)."""
from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
VENDOR = ROOT / "vendor" / "omr" / "files"
FIXTURE = ROOT / "tests" / "fixtures" / "omr_credit"
GODOT = shutil.which("godot")
NODE = shutil.which("node")

# The app's LibraryCredit is a class_name, which a headless --script finds only in an imported project's class
# list: a web-lane release tree ships on the last export and is never imported (rel-m542's gate, 12-28).
IMPORTED = (ROOT / ".godot" / "global_script_class_cache.cfg").is_file()
needs_tools = pytest.mark.skipif(not GODOT or not NODE or not VENDOR.is_dir() or not IMPORTED,
                                 reason="godot, node, vendor/omr/files or an imported project (.godot) missing")

SITE = """
import { readFileSync } from "node:fs";
const root = process.argv[1];
const { checkModel } = await import(`${root}/api/share.js`);
const { nameInside, heldTo } = await import(`${root}/api/_omr_credit.js`);
const paths = process.argv.slice(2);
const out = { held: {} };
const texts = {};
for (const path of paths) {
  const text = readFileSync(path, "utf8");
  texts[path] = text;
  try {
    const needs = {};
    for (const [part, colour, n] of checkModel(text).needs) needs[`${part}/${colour}`] = (needs[`${part}/${colour}`] || 0) + n;
    out[path] = { needs, inside: nameInside(text) };
  } catch (error) {
    out[path] = { refused: String(error.message || error) };
  }
}
const needsOf = (text) => checkModel(text).needs;
for (const a of paths) for (const b of paths) {
  if (a === b || out[a].refused || out[b].refused) continue;
  out.held[`${a}|${b}`] = heldTo(texts[a], needsOf(texts[a]), texts[b], needsOf) !== null;
}
process.stdout.write(JSON.stringify(out));
"""


def _sample(tmp: Path) -> list[Path]:
    """Every 55th file of the library, its biggest flexible ones, and
    21002-1 thinned by a third (held) and by six tenths (not held)."""
    files = sorted(VENDOR.glob("*.mpd"))
    picked = [p for p in files[::55] if p.stat().st_size < 4_000_000]
    for name in ("10283-1.mpd", "10179-1.mpd", "8063-1.mpd", "21002-1.mpd"):
        if (VENDOR / name).is_file() and VENDOR / name not in picked:
            picked.append(VENDOR / name)
    picked.append(FIXTURE / "346-2.from_disk.ldr")
    lines = (VENDOR / "21002-1.mpd").read_text().split("\n")
    parts = [n for n, line in enumerate(lines)
             if line.strip().startswith("1 ") and line.strip().lower().endswith(".dat")]
    for share, name in ((0.3, "thinned_3"), (0.6, "thinned_6")):
        cut = set(parts[:int(len(parts) * share)])
        path = tmp / f"21002-1_{name}.mpd"
        path.write_text("\n".join(line for n, line in enumerate(lines) if n not in cut))
        picked.append(path)
    return picked


@needs_tools
def test_the_app_reads_each_file_and_holds_each_pair_as_the_site_does(tmp_path: Path) -> None:
    files = _sample(tmp_path)
    assert len(files) >= 30
    dumped = tmp_path / "app.json"
    done = subprocess.run([GODOT, "--headless", "--path", str(ROOT), "--script", "src/dev/library_needs_dump.gd",
                           "--", f"--out={dumped}", *map(str, files)], capture_output=True, text=True, timeout=600)
    assert dumped.is_file(), done.stdout[-2000:] + done.stderr[-2000:]
    app = json.loads(dumped.read_text())
    site = json.loads(subprocess.run([NODE, "--input-type=module", "-e", SITE, str(ROOT), *map(str, files)],
                                     capture_output=True, text=True, timeout=600, check=True).stdout)
    compared = 0
    for path in map(str, files):
        if "refused" in site[path]:
            continue
        assert app[path]["needs"] == site[path]["needs"], path
        assert app[path]["inside"] == site[path]["inside"], path
        compared += 1
    assert compared >= 28
    pairs = site["held"]
    assert pairs and all(app["held"][pair] == held for pair, held in pairs.items()
                         if app["held"].get(pair) is not None)
    # The thinned copies: a third out still holds to the file, six tenths do not.
    whole = str(VENDOR / "21002-1.mpd")
    assert pairs[f"{tmp_path}/21002-1_thinned_3.mpd|{whole}"] is True
    assert pairs[f"{tmp_path}/21002-1_thinned_6.mpd|{whole}"] is False
    assert app["held"][f"{tmp_path}/21002-1_thinned_6.mpd|{whole}"] is False


@needs_tools
def test_only_names_the_repository_gives_ask_the_index(tmp_path: Path) -> None:
    names = ["10283-1.mpd", "8024-1_120270---Racer.mpd", "001.ldr", "2024-12-27 house.ldr", "car.ldr", "21002-1 mine.ldr"]
    insides = ["10283 - main.ldr", "6080-1 - castle.ldr", "001 house.ldr", "2024-12-27 house.ldr", "main.ldr"]
    paths = []
    for n, name in enumerate(names):
        path = tmp_path / name
        path.write_text(f"0 FILE {insides[n % len(insides)]}\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n")
        paths.append(path)
    dumped = tmp_path / "app.json"
    subprocess.run([GODOT, "--headless", "--path", str(ROOT), "--script", "src/dev/library_needs_dump.gd",
                    "--", f"--out={dumped}", *map(str, paths)], capture_output=True, text=True, timeout=300)
    app = json.loads(dumped.read_text())
    named = {Path(p).name: app[p]["file_named"] for p in map(str, paths)}
    assert named == {"10283-1.mpd": True, "8024-1_120270---Racer.mpd": True, "001.ldr": False,
                     "2024-12-27 house.ldr": False, "car.ldr": False, "21002-1 mine.ldr": True}
    said = {app[p]["inside"]: app[p]["set_said"] for p in map(str, paths)}
    assert said["10283 - main.ldr"] == "10283" and said["6080-1 - castle.ldr"] == "6080-1"
    assert said["001 house.ldr"] == "" and said["2024-12-27 house.ldr"] == "" and said["main.ldr"] == ""


REFUSAL = """
const { libraryClaimUnheld } = await import(`${process.argv[1]}/api/share.js`);
const held = { name: "Orion Pobursky", page: "https://library.ldraw.org/omr/sets/11", licence: "cc-by-2.0" };
const cases = {
  claimedHeld: libraryClaimUnheld({ licence: "cc-by-2.0", library_page: held.page }, held),
  claimedUnheld: libraryClaimUnheld({ licence: "cc-by-2.0", library_page: held.page }, null),
  claimedOtherPage: libraryClaimUnheld({ licence: "cc-by-2.0", library_page: "https://library.ldraw.org/omr/sets/12" }, held),
  ccBy2Unheld: libraryClaimUnheld({ licence: "cc-by-2.0" }, null),
  ccBy4ClaimUnheld: libraryClaimUnheld({ licence: "cc-by-4.0", library_page: held.page }, null),
  ownCcBy4: libraryClaimUnheld({ licence: "cc-by-4.0" }, null),
  ownUnsaid: libraryClaimUnheld({}, null),
  heldWithoutClaim: libraryClaimUnheld({ licence: "cc-by-4.0" }, held),
};
process.stdout.write(JSON.stringify(Object.fromEntries(Object.entries(cases).map(([k, v]) => [k, Boolean(v)]))));
"""


@pytest.mark.skipif(not NODE, reason="no node")
def test_the_server_refuses_a_library_claim_it_cannot_hold() -> None:
    refused = json.loads(subprocess.run([NODE, "--input-type=module", "-e", REFUSAL, str(ROOT)],
                                        capture_output=True, text=True, timeout=120, check=True).stdout)
    # Refused: said to be a Library model the site cannot hold to that page, or
    # under CC BY 2.0 with no hold at all (a model changed past holding, a store
    # that did not answer). Let through: a hold, and the person's own.
    assert refused == {"claimedHeld": False, "claimedUnheld": True, "claimedOtherPage": True, "ccBy2Unheld": True,
                       "ccBy4ClaimUnheld": True, "ownCcBy4": False, "ownUnsaid": False, "heldWithoutClaim": False}
