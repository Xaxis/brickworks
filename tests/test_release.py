"""The version a release says it is, and the file names it goes out under.

One version is read from three places: VERSION, project.godot (which the
macOS Info.plist and the Windows file version are filled from at export)
and CHANGELOG.md (which becomes the release notes). A release where two of
them disagree tells the download page one thing and the app another, so
tools/release.py sets all three at once and refuses to build when they
differ. These pin both halves on a throwaway copy of the three files.

The packages themselves are proven by building them: `tools/release.py
build` reads every one back, and `smoke` runs it.
"""

from __future__ import annotations

import contextlib
import io
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import release  # noqa: E402

LOG = """# Changelog

## [Unreleased]

### Fixed
- A thing that was broken.

## [0.1.0] - 2026-10-10

The first one.

### Added
- Everything.
"""


def _copy_of_the_three(version: str = "0.1.0", log: str = LOG) -> Path:
    where = Path(tempfile.mkdtemp(prefix="brickworks-release-test-"))
    (where / "VERSION").write_text(version + "\n")
    (where / "project.godot").write_text(
        '[application]\n\nconfig/name="Brickworks"\nconfig/version="%s"\n' % version)
    (where / "CHANGELOG.md").write_text(log)
    return where


def _in(where: Path, action):
    kept = release.ROOT
    release.ROOT = where
    try:
        return action()
    finally:
        release.ROOT = kept
        shutil.rmtree(where, ignore_errors=True)


def test_each_changelog_section_is_read_with_its_date():
    sections = release.changelog_sections(LOG)
    assert [(name, date) for name, date, _ in sections] == [
        ("Unreleased", ""), ("0.1.0", "2026-10-10")]
    assert sections[1][2].startswith("The first one.")
    assert "A thing that was broken." in sections[0][2]


def test_the_version_agrees_with_itself():
    assert _in(_copy_of_the_three(), release.check_version) == []


def test_a_disagreement_names_the_file():
    where = _copy_of_the_three()
    (where / "VERSION").write_text("0.2.0\n")
    problems = _in(where, release.check_version)
    assert any("project.godot" in p for p in problems)
    assert any("no ## [0.2.0] section" in p for p in problems)


def test_notes_that_write_the_mark_wrong_are_refused_before_a_build():
    """0.13.0's notes said "the names LEGO gives them". The CI gate caught it
    only after the release was built, and its tag still carries it."""
    log = LOG.replace("The first one.", "Parts have the names LEGO gives them there.")
    problems = _in(_copy_of_the_three(log=log), release.check_version)
    assert any("[0.1.0]" in p and "LEGO Group" in p for p in problems), problems
    fixed = LOG.replace("The first one.", "Parts have the names the LEGO Group gives them there.")
    assert _in(_copy_of_the_three(log=fixed), release.check_version) == []


def test_setting_a_version_moves_unreleased_into_a_dated_section():
    where = _copy_of_the_three()

    def bump():
        release.set_version("0.2.0", "2026-10-17")
        return (release.version_file(), release.project_version(),
                release.changelog_sections(), release.check_version())

    version, godot, sections, problems = _in(where, bump)
    assert version == "0.2.0"
    assert godot == "0.2.0"
    assert [(name, date) for name, date, _ in sections] == [
        ("Unreleased", ""), ("0.2.0", "2026-10-17"), ("0.1.0", "2026-10-10")]
    # What was under Unreleased is the release's now, and Unreleased is empty.
    assert sections[0][2] == ""
    assert "A thing that was broken." in sections[1][2]
    assert problems == []


def test_a_release_opens_on_a_paragraph_a_person_reads_first():
    # 0.20.0's section first opened on "### Added": its notes, its feed and
    # the download page's summary would have said that. desktop.sh --notes
    # writes the paragraph into the version commit, not into [Unreleased],
    # which the web's changelog shows before the release is out.
    def bare():
        release.set_version("0.2.0", "2026-10-17")
        # Its refusal caught, not printed: a suite's "FAIL" line reads as a
        # failure to the merge runner (rel-m479's merge was held on this one).
        said = io.StringIO()
        with contextlib.redirect_stdout(said):
            refused = release.main(["version", "--opening", "0.2.0"])
        return release.opening("0.2.0"), release.opening("0.1.0"), refused, said.getvalue()

    words, first, refused, said = _in(_copy_of_the_three(), bare)
    assert (words, first, refused) == ("", "The first one.", 1)
    assert "0.2.0's section opens on a heading" in said and "### Fixed" in said and "--notes=FILE" in said

    def with_notes():
        # As desktop.sh hands it over: release.py version --set 0.2.0 --notes=FILE.
        notes = release.ROOT / "notes.txt"
        notes.write_text("Five weeks of the studio,\n  on the desktop again.\n")
        assert release.main(["version", "--set", "0.2.0", "--notes=%s" % notes]) == 0
        _, body = release.section("0.2.0")
        return release.opening("0.2.0"), body, release.check_version(), release.changelog_sections()[0][2]

    words, body, problems, unreleased = _in(_copy_of_the_three(), with_notes)
    assert words == "Five weeks of the studio, on the desktop again."
    assert body.startswith("Five weeks") and "### Fixed\n- A thing that was broken." in body
    assert problems == [] and unreleased == ""

    def a_heading():
        try:
            release.set_version("0.2.0", "2026-10-17", "### Added")
        except release.Failed as failure:
            return str(failure)
        return ""

    assert "not a heading" in _in(_copy_of_the_three(), a_heading)


def test_a_nightly_says_what_it_holds_since_the_last_release():
    # 12-20's nightly stopped at `version`, 8 minutes in: pre261's [Unreleased]
    # was empty, as it is whenever a release has just taken it, so the
    # nightly's section said nothing. desktop.sh nightly hands version --set
    # this paragraph, from the merges since the last published tag.
    def nightly():
        run = lambda *args: subprocess.run(["git", *args], cwd=release.ROOT, check=True,  # noqa: E731
                                           capture_output=True, text=True)
        run("init", "-q")
        (release.ROOT / "web").mkdir()
        (release.ROOT / "web" / "releases.json").write_text(json.dumps(
            {"releases": [{"version": "0.1.0", "tag": "v0.1.0", "date": "2026-10-10", "files": []}]}))
        for subject in ("Before it", "Release 0.1.0", "bench/results/a-2026-10-11/|Merge: the car "
                        "drew grey (its colour table was not read); it is red again",
                        "Merge main into pre261: release-only fixes",
                        "Merge: parts had the names LEGO gives them", "Merge: a model saved twice"):
            run("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "--allow-empty", "-m", subject)
            if subject == "Release 0.1.0":
                run("tag", "v0.1.0")
        words = release.nightly_notes("HEAD")
        notes = release.ROOT / "notes.txt"
        notes.write_text(words)
        release.set_version("0.0.1011", "2026-10-11", notes.read_text())
        return words, release.check_version()

    log = LOG.replace("### Fixed\n- A thing that was broken.\n", "")
    where = _copy_of_the_three(log=log)
    assert release.changelog_sections(log)[0][2] == ""
    words, problems = _in(where, nightly)
    assert words.startswith("A nightly build of pre261 at ") and "never published" in words
    # Three merges since v0.1.0 (the merge of main is none of its own), the
    # newest first, an aside in brackets left out, a fix never cut from its
    # fault, and a title that writes the mark wrong left out of the words.
    assert "3 changes landed since 0.1.0 (2026-10-10)" in words, words
    assert words.endswith("The newest: A model saved twice. The car drew grey; it is red again."), words
    assert "LEGO" not in words and "Before it" not in words
    assert problems == []


def test_a_released_version_cannot_be_set_again():
    def again():
        try:
            release.set_version("0.1.0", "2026-10-17")
        except release.Failed as failure:
            return str(failure)
        return ""

    assert "already has a section" in _in(_copy_of_the_three(), again)


def test_a_version_must_be_semver():
    def short():
        try:
            release.set_version("0.2", "2026-10-17")
        except release.Failed as failure:
            return str(failure)
        return ""

    assert "not X.Y.Z" in _in(_copy_of_the_three(), short)


def test_every_package_name_says_its_system():
    named = {name: release.describe_file(name)
             for names in release.artifacts("1.2.3").values() for name in names}
    assert named == {
        "Brickworks-1.2.3-linux-x86_64.AppImage": {"os": "linux", "arch": "x86_64", "kind": "AppImage"},
        "Brickworks-1.2.3-linux-amd64.deb": {"os": "linux", "arch": "x86_64", "kind": "deb"},
        "Brickworks-1.2.3-linux-x86_64.tar.xz": {"os": "linux", "arch": "x86_64", "kind": "tar.xz"},
        "Brickworks-1.2.3-macos-universal.dmg": {"os": "macos", "arch": "universal", "kind": "dmg"},
        "Brickworks-1.2.3-macos-universal.zip": {"os": "macos", "arch": "universal", "kind": "zip"},
        "Brickworks-1.2.3-windows-x86_64-setup.exe": {"os": "windows", "arch": "x86_64",
                                                      "kind": "installer"},
        "Brickworks-1.2.3-windows-x86_64.zip": {"os": "windows", "arch": "x86_64", "kind": "zip"},
    }
    # The one the download page offers first, first (web/download.js PREFER).
    assert [names[0].rsplit("-", 2)[-1] for names in release.artifacts("1.2.3").values()] == [
        "x86_64.AppImage", "universal.dmg", "setup.exe"]


def test_help_after_a_command_is_help_and_does_nothing():
    called = []
    kept = release.publish
    release.publish = lambda *a, **k: called.append(a) or 0
    try:
        assert release.main(["publish", "--help"]) == 0
    finally:
        release.publish = kept
    assert called == [], "publish --help ran publish"


def test_a_flag_a_command_does_not_take_is_refused():
    called = []
    kept = release.publish
    release.publish = lambda *a, **k: called.append(a) or 0
    try:
        try:
            release.main(["publish", "--drfat"])
            refused = False
        except release.Failed:
            refused = True
    finally:
        release.publish = kept
    assert refused and called == []


def test_nothing_is_made_public_without_a_draft_first():
    kept_view, kept_check, kept_built = release.release_view, release.check_version, release.built
    release.release_view = lambda tag: None
    release.check_version = lambda: []
    release.built = lambda version: (Path("/nonexistent"), {"commit": "x", "files": []})
    try:
        try:
            release.publish(False, "v9.9.9", "deadbeef", False)
            refused = False
        except release.Failed as failure:
            refused = "publish --draft first" in str(failure)
    finally:
        release.release_view, release.check_version, release.built = kept_view, kept_check, kept_built
    assert refused


# The update manifests publish signed, as it handed them over to be signed.
SIGNED: list[dict] = []


def _publish_with_github_stubbed(draft: bool, existing: bool,
                                 latest_on_draft: bool = True) -> list[list[str]]:
    """Every command publish runs, with GitHub and git answered here: a
    one-file build, a draft already up or none, and GitHub's SHA-256 the
    file's own. Signing, and the kinds latest.json must list, are
    tests/test_updates.py's; here they are stubbed."""
    where = Path(tempfile.mkdtemp(prefix="brickworks-release-test-"))
    package = where / "Brickworks-9.9.9-linux-x86_64.tar.xz"
    package.write_bytes(b"a package")
    (where / "SHA256SUMS").write_text("%s  %s\n" % (release.sha256_of(package), package.name))
    if existing and latest_on_draft:
        # The draft's, written when it was made.
        (where / "latest.json").write_text("{}")
    # GitHub holds what is in the folder when it is asked: a new draft's
    # latest.json is written by publish itself.
    files = lambda: sorted(where.iterdir())  # noqa: E731
    held = lambda drafted: {  # noqa: E731
        "url": "https://github.com/%s/releases/tag/v9.9.9" % release.REPO, "isDraft": drafted,
        "databaseId": 1, "assets": [{"name": p.name, "size": p.stat().st_size} for p in files()]}
    asked: list[str] = []
    ran: list[list[str]] = []

    def view(tag):
        # First whether it is there; then, after the upload, what it holds.
        asked.append(tag)
        if len(asked) == 1:
            return held(True) if existing else None
        return held(draft)

    def run(command, **kwargs):
        ran.append(list(command))
        out = ""
        if command[:2] == ["gh", "api"]:
            out = json.dumps({"assets": [{"name": p.name, "digest": "sha256:" + release.sha256_of(p),
                                          "browser_download_url": "https://example/" + p.name}
                                         for p in files()]})
        elif command[:2] == ["git", "rev-parse"]:
            out = "f" * 40
        return subprocess.CompletedProcess(command, 0, stdout=out, stderr="")

    kept = (release.release_view, release.check_version, release.built, release.subprocess.run,
            release.sign_update_manifest, release.check_update_manifest, release.missing_update_kinds)
    release.release_view = view
    release.check_version = lambda: []
    release.built = lambda version: (where, {"commit": "x", "files": [
        {"name": package.name, "os": "linux", "kind": "tar.xz", "size": package.stat().st_size,
         "sha256": release.sha256_of(package), "facts": {}}]})
    release.subprocess.run = run
    SIGNED.clear()
    release.sign_update_manifest = lambda manifest: (SIGNED.append(manifest)
                                                     or {"signed": json.dumps(manifest), "signatures": []})
    release.check_update_manifest = lambda envelope: []
    release.missing_update_kinds = lambda manifest, systems=None: []
    try:
        release.publish(draft, "v9.9.9", "abc", False)
    finally:
        (release.release_view, release.check_version, release.built, release.subprocess.run,
         release.sign_update_manifest, release.check_update_manifest, release.missing_update_kinds) = kept
        shutil.rmtree(where, ignore_errors=True)
    return ran


def test_a_draft_goes_to_the_public_releases_repository():
    # The source repository is to be private, and a private repository's
    # files answer 404 to everyone else (2026-10-27). Its commits are not in
    # the releases repository, so the tag there goes on that one's main.
    ran = _publish_with_github_stubbed(draft=True, existing=False)
    create = next(c for c in ran if c[:3] == ["gh", "release", "create"])
    assert create[create.index("--repo") + 1] == "Xaxis/brickworks-releases"
    assert create[create.index("--target") + 1] == "main"
    assert "--draft" in create
    assert not any(c[:2] == ["git", "push"] for c in ran), "a draft tagged the source"
    # With the packages goes the updater's manifest, each file at the address
    # it has once published.
    assert any(arg.endswith("/latest.json") for arg in create)
    assert [f["url"] for f in SIGNED[0]["files"]] == [
        "https://github.com/Xaxis/brickworks-releases/releases/download/v9.9.9/"
        "Brickworks-9.9.9-linux-x86_64.tar.xz"]


def test_a_draft_with_no_update_manifest_is_never_published():
    # Every installed copy reads the newest release's latest.json.
    try:
        _publish_with_github_stubbed(draft=False, existing=True, latest_on_draft=False)
    except release.Failed as failure:
        assert "has no latest.json" in str(failure)
    else:
        raise AssertionError("a draft with no latest.json was published")


def test_a_linux_release_is_trimmed_from_the_checked_draft_and_fed_to_linux_alone(tmp_path, monkeypatch):
    # The owner, 12-13: Linux now, macOS and Windows once signed. The draft
    # real_systems.sh made holds every system's packages; every installed
    # copy reads the latest release's latest.json, one feed for all systems.
    names = {"linux": ["Brickworks-9.9.9-linux-x86_64.AppImage", "Brickworks-9.9.9-linux-amd64.deb",
                       "Brickworks-9.9.9-linux-x86_64.tar.xz"],
             "macos": ["Brickworks-9.9.9-macos-universal.dmg"],
             "windows": ["Brickworks-9.9.9-windows-x86_64-setup.exe"]}
    kinds = {"AppImage": "AppImage", "deb": "deb", "tar.xz": "tar.xz", "dmg": "dmg", "setup.exe": "installer"}
    files = []
    for system, listed in names.items():
        for name in listed:
            (tmp_path / name).write_bytes(name.encode())
            kind = next(v for k, v in kinds.items() if name.endswith(k))
            files.append({"name": name, "os": system, "kind": kind, "size": len(name),
                          "sha256": release.sha256_of(tmp_path / name),
                          "facts": {"exes": {}} if system == "windows" else {}})
    (tmp_path / "SHA256SUMS").write_text("".join("%s  %s\n" % (f["sha256"], f["name"]) for f in files))
    (tmp_path / "latest.json").write_text("{}")
    # GitHub, as real_systems.sh left it: a draft of everything.
    assets = {p.name: p for p in tmp_path.iterdir() if p.is_file()}
    state = {"draft": True}
    ran: list[list[str]] = []

    def view(tag):
        return {"url": "https://github.com/x/releases/tag/v9.9.9", "isDraft": state["draft"], "databaseId": 1,
                "assets": [{"name": n, "size": p.stat().st_size} for n, p in assets.items()]}

    def run(command, **kwargs):
        ran.append(list(command))
        out = ""
        if command[:3] == ["gh", "release", "delete-asset"]:
            assets.pop(command[4])
        elif command[:3] == ["gh", "release", "upload"]:
            for path in command[4:]:
                if not path.startswith("--") and Path(path).exists():
                    assets[Path(path).name] = Path(path)
        elif command[:3] == ["gh", "release", "edit"] and "--draft=false" in command:
            state["draft"] = False
        elif command[:2] == ["gh", "api"]:
            out = json.dumps({"assets": [{"name": n, "digest": "sha256:" + release.sha256_of(p),
                                          "browser_download_url": "https://example/" + n}
                                         for n, p in assets.items()]})
        elif command[:2] == ["git", "rev-parse"]:
            out = "f" * 40
        return subprocess.CompletedProcess(command, 0, stdout=out, stderr="")

    monkeypatch.setattr(release, "release_view", view)
    monkeypatch.setattr(release, "check_version", lambda: [])
    monkeypatch.setattr(release, "built", lambda version: (tmp_path, {"commit": "x", "files": files}))
    monkeypatch.setattr(release, "section", lambda version: ("2026-12-13", "What 9.9.9 means.\n\n### Added"))
    monkeypatch.setattr(release, "version_file", lambda: "9.9.9")
    monkeypatch.setattr(release.subprocess, "run", run)
    monkeypatch.setattr(release, "sign_update_manifest",
                        lambda manifest: (SIGNED.append(manifest) or {"signed": json.dumps(manifest), "signatures": []}))
    monkeypatch.setattr(release, "check_update_manifest", lambda envelope: [])
    # The feed until now: 0.19.0, every system's.
    old = [{"os": os_, "kind": kind, "name": "Brickworks-0.19.0-%s.%s" % (os_, kind), "url": "https://x/%s" % kind,
            "size": 1, "sha256": "a" * 64} for os_, kinds in release.UPDATE_KINDS.items() for kind in kinds]
    monkeypatch.setattr(release, "feed_now", lambda: {"product": release.UPDATE_PRODUCT, "version": "0.19.0",
                                                      "notes": "Old notes.", "files": old})
    SIGNED.clear()
    release.main(["publish", "--systems=linux", "--target=abc", "--no-manifest"])
    # The other systems' files went, nothing of Linux's did.
    assert sorted(c[4] for c in ran if c[:3] == ["gh", "release", "delete-asset"]) == sorted(
        names["macos"] + names["windows"])
    assert sorted(assets) == sorted(names["linux"] + ["SHA256SUMS", "latest.json"])
    # Its SHA256SUMS and the feed name Linux's packages alone.
    sums = assets["SHA256SUMS"].read_text()
    assert all(n in sums for n in names["linux"]) and ".dmg" not in sums and ".exe" not in sums
    # The feed: every system still reads 0.19.0 at its top (a 0.19.0 Mac
    # is never offered a release with no Mac build), and Linux's copies of
    # 0.20.0 and later read its own entry, this release and Linux's files.
    fed = json.loads(json.loads(assets["latest.json"].read_text())["signed"])
    assert fed["version"] == "0.19.0" and fed["files"] == old and fed["notes"] == "Old notes."
    assert list(fed["systems"]) == ["linux"] and fed["systems"]["linux"]["version"] == "9.9.9"
    assert sorted(f["os"] for f in fed["systems"]["linux"]["files"]) == ["linux"] * 3
    assert fed["systems"]["linux"]["notes"] == "What 9.9.9 means."
    # Published as GitHub's latest, so releases/latest/download/latest.json is it.
    promote = next(c for c in ran if c[:3] == ["gh", "release", "edit"] and "--draft=false" in c)
    assert "--latest" in promote and "--latest=false" not in promote
    assert not state["draft"]
    # The notes say it is for Linux, and nothing about a Mac's first launch.
    notes_edit = next(c for c in ran if c[:3] == ["gh", "release", "edit"] and "--notes-file" in c)
    assert notes_edit is not None
    notes = release.release_notes("9.9.9", [f for f in files if f["os"] == "linux"], "v9.9.9")
    assert notes.startswith("This release is for Linux only. macOS and Windows will follow once they are signed")
    assert "Open Anyway" not in notes and "SmartScreen" not in notes and "sudo apt install" in notes
    try:
        release.main(["publish", "--systems=beos", "--target=abc"])
    except release.Failed as refused:
        assert "--systems takes linux, macos, windows" in str(refused)
    else:
        raise AssertionError("an unknown system was taken")


def test_the_download_page_is_told_which_systems_it_offers(tmp_path):
    # web/download.js offers a file only to a system releases.json names in
    # "offered": the latest release's own, never an older one's.
    path = tmp_path / "releases.json"
    path.write_text(json.dumps({"latest": "0.19.0", "releases": [{"version": "0.19.0", "files": [
        {"os": "linux"}, {"os": "macos"}, {"os": "windows"}]}]}))
    release.write_manifest({"version": "0.20.0", "files": [{"os": "linux", "kind": "AppImage"},
                                                           {"os": "linux", "kind": "deb"}]}, path)
    written = json.loads(path.read_text())
    assert written["latest"] == "0.20.0" and written["offered"] == ["linux"]
    assert [r["version"] for r in written["releases"]] == ["0.20.0", "0.19.0"]


def test_the_page_is_told_whether_installed_copies_hear_of_a_release(monkeypatch):
    # Not GitHub's latest (publish --systems), no installed copy is told of
    # it: the download page says to download over an earlier copy instead.
    monkeypatch.setattr(release, "section", lambda version: ("2026-12-13", "What it means.\n\n### Added"))
    files = [{"os": "linux", "arch": "x86_64", "kind": "AppImage", "name": "Brickworks-9.9.9-linux-x86_64.AppImage",
              "size": 1, "sha256": "a" * 64, "facts": {}}]
    urls = {files[0]["name"]: "https://example/" + files[0]["name"]}
    assert release.manifest_entry("9.9.9", "v9.9.9", files, "2026-12-13", urls)["in_feed"] is True
    assert release.manifest_entry("9.9.9", "v9.9.9", files, "2026-12-13", urls, in_feed=False)["in_feed"] is False
    script = (ROOT / "web" / "download.js").read_text()
    assert 'release.in_feed !== false' in script


def test_the_linux_readme_says_how_to_add_it_to_the_menu():
    # desktopwalk (12-15): the .tar.xz's brickworks.desktop named a program on
    # no PATH and the README never said what to do with it. The program adds
    # itself (src/boot/desktop_entry.gd), from the share/ beside it.
    text = release.readme("linux", "9.9.9", "2026-12-15", {})
    assert "./brickworks.x86_64 --headless --install-desktop" in text
    assert "--remove-desktop" in text and "brickworks.desktop" not in text


def test_the_readme_says_models_are_saved_where_you_choose():
    # desktopwalk2 L5: since 0.20.0 Save asks where, in Documents/Brickworks at
    # first, and the README still said the models were in the hidden godot folder.
    for platform, folder in (("linux", "Documents/Brickworks"), ("mac", "Documents/Brickworks"),
                             ("windows", "Documents\\Brickworks")):
        text = " ".join(release.readme(platform, "9.9.9", "2026-12-15", {}).split())
        assert "Your models are saved where you choose" in text, platform
        assert "in %s at first" % folder in text, platform
        assert "Your models and settings are kept" not in text, platform
        assert "app_userdata" in text.split("The app's own settings are kept in", 1)[1], platform


def test_a_release_of_every_system_is_still_the_latest():
    ran = _publish_with_github_stubbed(draft=False, existing=True)
    edit = next(c for c in ran if c[:3] == ["gh", "release", "edit"] and "--draft=false" in c)
    assert "--latest" in edit and "--latest=false" not in edit


def test_publishing_tags_the_built_commit_on_origin():
    ran = _publish_with_github_stubbed(draft=False, existing=True)
    edit = next(c for c in ran if c[:3] == ["gh", "release", "edit"])
    assert edit[edit.index("--repo") + 1] == "Xaxis/brickworks-releases"
    assert "--draft=false" in edit
    assert ["git", "push", "-q", "origin", "f" * 40 + ":refs/tags/v9.9.9"] in ran


# The words a THIRD-PARTY-NOTICES.txt carries, as Credits.notices writes it
# and Godot 4.7 says its own licence: what each licence asks a copy to carry.
WHOLE_NOTICES = (ROOT / "src/ui/credits.gd").read_text() + """
Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

== Components ==
"""
# Before 2026-10-29: BrickNet's notice line, and not its permission.
NOTICE_LINE_ONLY = WHOLE_NOTICES.replace(
    "Copyright (c) 2026 Peter Kulits\n\nPermission is hereby granted", "Copyright (c) 2026 Peter Kulits.")


def _package(tmp_path: Path, platform: str, notices: str | None) -> Path:
    """A package as release.py makes one, with a stand-in for the app: the
    files beside it put there by extras(), from a staged ATTRIBUTION.md and
    the notices given (None: none written)."""
    kept = release.STAGE, release.WORK
    release.STAGE, release.WORK = tmp_path / "stage", tmp_path / "work"
    (release.STAGE / "docs").mkdir(parents=True)
    shutil.copy2(ROOT / "docs" / "ATTRIBUTION.md", release.STAGE / "docs" / "ATTRIBUTION.md")
    release.WORK.mkdir()
    if notices is not None:
        (release.WORK / "THIRD-PARTY-NOTICES.txt").write_text(notices)
    folder = tmp_path / platform / ("Brickworks-9.9.9-%s" % platform)
    folder.mkdir(parents=True)
    try:
        if notices is not None:
            release.extras(folder, platform, "9.9.9", "2026-10-29", {})
        else:
            (folder / "ATTRIBUTION.md").write_text("terms")
        if platform == "linux":
            binary = folder / "brickworks.x86_64"
            binary.write_bytes(b"\x7fELF GLIBC_2.31\0")
            binary.chmod(0o755)
            package = tmp_path / (folder.name + ".tar.xz")
            release.write_tar_xz(folder, package, 1761696000)
        else:
            package = tmp_path / (folder.name + ".zip")
            release.write_zip(folder, package, 1761696000)
    finally:
        release.STAGE, release.WORK = kept
    return package


def test_the_credits_carry_every_licences_words_but_the_engines():
    source = (ROOT / "src/ui/credits.gd").read_text()
    engine = {"Godot's licence", "its components' notices"}
    assert [what for what, words in release.NOTICES_SAY.items()
            if what not in engine and words not in source] == []
    assert release.notices_lacking(WHOLE_NOTICES) == []


def test_inspect_reads_the_licences_out_of_each_package(tmp_path):
    tar = release.inspect_tar(_package(tmp_path / "a", "linux", WHOLE_NOTICES))
    assert {"README.txt", "ATTRIBUTION.md", "THIRD-PARTY-NOTICES.txt"} <= set(tar["contents"])
    assert tar["licences"]["files"] == ["ATTRIBUTION.md", "THIRD-PARTY-NOTICES.txt"]
    assert tar["licences"]["lacking"] == []
    assert tar["licences"]["notices"] == len(WHOLE_NOTICES.encode())
    release.say_licences("linux", tar["licences"])
    zipped = release.inspect_windows(_package(tmp_path / "b", "windows", WHOLE_NOTICES))
    assert zipped["licences"]["lacking"] == []


def test_a_package_without_a_licences_words_is_refused(tmp_path):
    old = release.inspect_tar(_package(tmp_path / "a", "linux", NOTICE_LINE_ONLY))
    assert old["licences"]["lacking"] == ["BrickNet's MIT text"]
    try:
        release.say_licences("Brickworks-9.9.9-linux-x86_64.tar.xz", old["licences"])
        refused = ""
    except release.Failed as failure:
        refused = str(failure)
    assert refused == "Brickworks-9.9.9-linux-x86_64.tar.xz lacks BrickNet's MIT text"
    bare = release.inspect_windows(_package(tmp_path / "b", "windows", None))
    assert bare["licences"]["lacking"] == ["THIRD-PARTY-NOTICES.txt"]


# -- the smoke test's path-traced Best ---------------------------------------

TRACED = "Best is path traced on this graphics card."


def _png(rows: list[bytes]) -> bytes:
    """An 8-bit RGB PNG of these rows, each three bytes a pixel."""
    def chunk(kind: bytes, data: bytes) -> bytes:
        return (struct.pack(">I", len(data)) + kind + data
                + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF))
    header = struct.pack(">IIBBBBB", len(rows[0]) // 3, len(rows), 8, 2, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
            + chunk(b"IDAT", zlib.compress(b"".join(b"\x00" + row for row in rows)))
            + chunk(b"IEND", b""))


def _smoke_given(tmp_path, monkeypatch, capsys, picture, said,
                 own_part: bool = True) -> tuple[int, str]:
    """smoke --window on a package that does everything else right, the app
    stood in for here, and its Best render answering picture and said.
    Without [own_part] it is 0.15.0, which drew bay_2025.io's own part
    nowhere: it had 3001.dat only as a mesh."""
    reference = release.BEST_REFERENCE.read_bytes()

    def run_app(command, env, seconds=420):
        data = Path(env["HOME"]) / ".local/share/godot/app_userdata/Brickworks"
        data.mkdir(parents=True, exist_ok=True)
        given = dict(arg.split("=", 1) for arg in command if arg.startswith("--") and "=" in arg)
        # A model handed over as a double-click hands it over: a bare path.
        model = next((arg for arg in command[1:] if not arg.startswith("-")), "")
        if "--out" in given:
            Path(given["--out"]).write_text("1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n" * 60)
            parts, why = 60, ""
            # bay_2025.io's own part is drawn from 3001.dat: fetched and kept
            # online, from what was kept offline, and else not drawn.
            kept = data / "ldraw" / "parts" / "s" / "3001s01.dat"
            if model.endswith("bay_2025.io") and "BRICKWORKS_API" not in env and own_part:
                kept.parent.mkdir(parents=True, exist_ok=True)
                kept.write_text("0 ~Brick  2 x  4 without Front Face\n")
            elif model.endswith("bay_2025.io") and not kept.exists():
                parts, why = 59, (" — 1 not shown, kept in the file (m1a2b3c4_2025408_163200)"
                                  " — m1a2b3c4_2025408_163200 could not be drawn: it uses parts"
                                  " this build does not have: s/3001s01.dat (fetching"
                                  " s/3001s01.dat: the parts store could not be reached)")
            return 0, ("opened %s: %d parts%s\n" % (model, parts, why) if model else "") \
                + "wrote %s (%d parts)" % (given["--out"], parts)
        if "--shot" in given:
            Path(given["--shot"]).write_bytes(reference)
            return 0, ""
        return 0, "Brickworks 9.9.9, released 2026-11-01"

    monkeypatch.setattr(release, "ROOT", tmp_path)
    monkeypatch.setattr(release, "unpack", lambda package, into: into / "brickworks.x86_64")
    monkeypatch.setattr(release, "run_app", run_app)
    monkeypatch.setattr(release, "takes_bricks", lambda base, env, root: [
        ("a session places bricks in it over MCP", True, "")])
    # The menu entry it adds is a real package's to prove (menu_linux runs
    # xdg-mime and gio launch on what the program wrote).
    monkeypatch.setattr(release, "menu_linux", lambda base, env, root, model: [
        ("--install-desktop adds it to the menu", True, "")])
    # Real starts of a real package, again and again (tools/release/reopen_check.py).
    monkeypatch.setattr(release, "reopens", lambda program, root: [
        ("reopen: L1: the three unsaved bricks of the first start are in a tab", True, "")])
    monkeypatch.setattr(release, "ask_for_best", lambda base, env, log: (
        picture, said, "7 s, the app up in 9 s"))
    package = tmp_path / "Brickworks-9.9.9-linux-x86_64.tar.xz"
    package.write_bytes(b"")
    code = release.smoke(package, True, "9.9.9")
    return code, capsys.readouterr().out


def test_a_reopen_run_stopped_part_way_fails_the_smoke(tmp_path, monkeypatch):
    # reopen_check raises when a start never listens on its port (its own,
    # not another app's), exit 1, after the checks it had made: those said
    # ok must not pass the package.
    stopped = ("== 1. a plain start: three bricks, never saved\n"
               "  ok    the three bricks are in the session's autosave: 3\n"
               "Traceback (most recent call last):\n"
               "RuntimeError: port 41234 is taken before start 2: another program listens there\n")
    ended = stopped.split("Traceback")[0] + "  FAIL  the file itself is not written: 72 parts\n\n" \
        "reopen_check: 1 FAILED\n"
    calls = []

    def run(arguments, **_):
        calls.append(arguments)
        out = stopped if len(calls) == 1 else ended if len(calls) == 2 else \
            ended.replace("1 FAILED", "all passed").replace("FAIL", "ok  ")
        return subprocess.CompletedProcess(arguments, 0 if "all passed" in out else 1, out, "")

    monkeypatch.setattr(release.subprocess, "run", run)
    program = tmp_path / "brickworks.x86_64"
    assert [(w, ok) for w, ok, _ in release.reopens(program, tmp_path)] == [
        ("reopen: the three bricks are in the session's autosave: 3", True),
        ("reopen_check.py ended without its verdict (exit 1)", False)]
    assert [ok for _, ok, _ in release.reopens(program, tmp_path)] == [True, False]
    assert [ok for _, ok, _ in release.reopens(program, tmp_path)] == [True, True]


def test_the_smoke_fails_a_package_that_leaves_a_studio_file_s_own_part_off(
        tmp_path, monkeypatch, capsys):
    code, said = _smoke_given(tmp_path, monkeypatch, capsys,
                              release.BEST_REFERENCE.read_bytes(), "Opened Car.\n" + TRACED,
                              own_part=False)
    assert code == 1, said
    assert "FAIL  opens bay_2025.io given as the system gives it: 59 parts, 60 written back" in said
    assert "FAIL  ...and kept the LDraw files its own part is drawn from: none" in said


def test_the_smoke_holds_a_package_to_the_editors_best(tmp_path, monkeypatch, capsys):
    code, said = _smoke_given(tmp_path, monkeypatch, capsys,
                              release.BEST_REFERENCE.read_bytes(), "Opened Car.\n" + TRACED)
    assert code == 0, said
    assert "ok    path-traced Best of the car over MCP: 7 s, the app up in 9 s" in said
    assert "ok    ...and the editor's own picture of it: SSIM 1.000" in said
    assert "and traces it at Best" in said
    assert (tmp_path / "shots" / "release-linux-best.png").read_bytes() \
        == release.BEST_REFERENCE.read_bytes()


def test_a_best_with_no_picture_fails_the_smoke(tmp_path, monkeypatch, capsys):
    # 0.12.0: every shape refused at blas_create, and the render cancelled.
    code, said = _smoke_given(tmp_path, monkeypatch, capsys, None,
                              "Job 1 (render_model) is done, after 3 s:\nCancelled.\n"
                              "path tracer: a shape of 672 triangles was refused")
    assert code == 1
    assert "FAIL  path-traced Best of the car over MCP: no picture" in said
    assert "a shape of 672 triangles was refused" in said
    assert "is not fit to ship" in said


def test_a_blank_best_fails_the_smoke(tmp_path, monkeypatch, capsys):
    blank = _png([b"\xf0\xf0\xf0" * 800] * 450)
    code, said = _smoke_given(tmp_path, monkeypatch, capsys, blank, TRACED)
    assert code == 1
    assert "FAIL  ...not blank: its grey levels spread 0" in said


def test_a_best_unlike_the_editors_fails_the_smoke(tmp_path, monkeypatch, capsys):
    # The same picture the other way round: as busy, and not the car's.
    channels, rows = release.png_rows(release.BEST_REFERENCE.read_bytes())
    mirrored = [b"".join(bytes(row[at:at + 3]) for at in range(len(row) - channels, -1, -channels))
                for row in rows]
    code, said = _smoke_given(tmp_path, monkeypatch, capsys, _png(mirrored), TRACED)
    assert code == 1
    assert "ok    ...not blank" in said
    assert "FAIL  ...and the editor's own picture of it: SSIM" in said
    assert "tools/release.py best-reference" in said


def test_a_best_that_was_not_path_traced_fails_the_smoke(tmp_path, monkeypatch, capsys):
    code, said = _smoke_given(tmp_path, monkeypatch, capsys, release.BEST_REFERENCE.read_bytes(),
                              "Best is frames averaged here. This graphics card traces no rays.")
    assert code == 1
    assert "FAIL  path-traced Best of the car over MCP: it was not path traced" in said


def test_a_best_with_shapes_refused_fails_the_smoke(tmp_path, monkeypatch, capsys):
    # A part or two missing from the picture is too little for SSIM to see.
    code, said = _smoke_given(tmp_path, monkeypatch, capsys, release.BEST_REFERENCE.read_bytes(),
                              TRACED + "\npath tracer: a shape of 76 triangles was refused")
    assert code == 1
    assert "FAIL  path-traced Best of the car over MCP: the path tracer refused shapes" in said
    assert "ok    ...and the editor's own picture of it" in said


def test_a_check_this_machine_cannot_make_is_said_and_neither_passes_nor_fails(
        tmp_path, monkeypatch, capsys):
    monkeypatch.setattr(release, "opens_models", lambda package, base, env, root: [
        ("a double-click on a model, not run here: no GPU", None, "")])
    code, said = _smoke_given(tmp_path, monkeypatch, capsys,
                              release.BEST_REFERENCE.read_bytes(), "Opened Car.\n" + TRACED)
    assert code == 0, said
    assert "  --    a double-click on a model, not run here: no GPU" in said


def _mac_with(monkeypatch, arm64: str, gpus: str) -> str:
    def run(command, **_):
        out = arm64 if command[0] == "sysctl" else gpus
        return subprocess.CompletedProcess(command, 0, out, "")
    monkeypatch.setattr(release.subprocess, "run", run)
    return release.mac_mode()


def test_an_intel_mac_vm_is_expected_in_the_simpler_mode(monkeypatch):
    # GitHub's macos-15-intel: MoltenVK aborts on this GPU in vkCreateInstance,
    # so the launcher starts it on OpenGL.
    vm = "    Apple Paravirtualized Graphics Device:\n      Chipset Model: Apple Paravirtualized Graphics Device\n"
    assert _mac_with(monkeypatch, "", vm) == "simpler"
    assert _mac_with(monkeypatch, "0\n", vm) == "simpler"


def test_apple_silicon_and_a_real_intel_gpu_are_expected_in_the_full_mode(monkeypatch):
    # macos-15 has the same paravirtual GPU and draws on it through Metal.
    vm = "      Chipset Model: Apple Paravirtualized Graphics Device\n"
    assert _mac_with(monkeypatch, "1\n", vm) == "full"
    assert _mac_with(monkeypatch, "", "      Chipset Model: AMD Radeon Pro 5500M\n"
                                      "      Chipset Model: Intel UHD Graphics 630\n") == "full"


def test_two_mach_o_slices_join_as_lipo_joins_them():
    # The launcher is built per architecture and joined (build_launcher).
    def thin(cpu: int, size: int) -> bytes:
        return struct.pack("<Iii", 0xFEEDFACF, cpu, 3) + bytes(range(256)) * (size // 256)
    intel, arm = thin(0x01000007, 5120), thin(0x0100000C, 20480)
    fat = release.fat_binary([intel, arm])
    assert release.macho_slices(fat) == [("x86_64", intel), ("arm64", arm)]
    # Each slice on a 16 KB boundary, as Apple silicon maps them.
    offsets = [struct.unpack(">I", fat[16 + at * 20:20 + at * 20])[0] for at in range(2)]
    assert offsets == [16384, 16384 * 2]


def _double_clicks_stubbed(monkeypatch, tmp_path) -> list[Path]:
    """Opening models answered here: each opened with 3 parts, the second
    handed to the first one's window (DeskHandoff), so one window is up."""
    monkeypatch.setattr(release, "logs_say", lambda folder, model, seconds: 3)
    monkeypatch.setattr(release, "held_windows", lambda data: [1])
    monkeypatch.setattr(release, "end_windows", lambda data: None)
    models = [tmp_path / "car one.ldr", tmp_path / "car two.ldr"]
    for model in models:
        model.write_text("0 car\n")
    return models


def test_a_double_click_on_a_mac_starts_the_app_with_updates_off(monkeypatch, tmp_path):
    # open(1) starts it through Launch Services, in the person's environment,
    # not clean_env's: an older release under check could update itself.
    models = _double_clicks_stubbed(monkeypatch, tmp_path)
    ran: list[list[str]] = []

    def run(command, **kwargs):
        ran.append(list(command))
        return subprocess.CompletedProcess(command, 0, stdout="", stderr="")

    monkeypatch.setattr(release.subprocess, "run", run)
    # The one window says its graphics mode in its log, as the launcher's
    # choice, and that it took the second model from another start.
    monkeypatch.setattr(release, "mac_mode", lambda: "full")
    monkeypatch.setattr(release.Path, "home", lambda: tmp_path)
    logs = tmp_path / "Library" / "Application Support" / "Godot" / "app_userdata" / "Brickworks" / "logs"
    logs.mkdir(parents=True)
    (logs / "brickworks-2026-12-15T13.10.58-10951.log").write_text(
        "graphics: full mode (automatic), metal on Apple Paravirtual device (Apple5)\n"
        "opened from another start: %s\n" % models[1])
    said = release.double_click_mac(models)
    assert [ok for _, ok, _ in said] == [True] * 7, said
    assert [c for c in ran if c[0] == "open"] == [
        ["open", "--env", "BRICKWORKS_UPDATES=off", str(model)] for model in models]


# The Intel Mac's window log in real systems 0.20.0 #3 (run.log 316-329): the
# second start handed car two over, and its engine copied the window's
# godot.log aside and truncated it, so the window's next lines came after a
# run of NULs as long as all it had written. 0.20.0's check counted two
# windows' graphics lines and failed on one.
_MAC_COPY = ("Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org\n"
             "OpenGL API 4.1 APPLE-21.1.1 - Compatibility - Using Device: Apple Inc. - Apple Software Renderer\n\n"
             "crash mark 10951-34a8af53cff1\n"
             "graphics: simpler mode (automatic: Apple Paravirtual device, 1024 MB), opengl3 on Apple Software "
             "Renderer\nThis Mac's graphics run Brickworks in its simpler mode.\n"
             "opened /private/var/folders/kv/T/brickworks-smoke-v8fvj3e8/my models/car one.ldr: 61 parts\n")


def _mac_logs(monkeypatch, tmp_path) -> Path:
    monkeypatch.setattr(release.subprocess, "run",
                        lambda command, **kwargs: subprocess.CompletedProcess(command, 0, "", ""))
    monkeypatch.setattr(release, "mac_mode", lambda: "simpler")
    monkeypatch.setattr(release.Path, "home", lambda: tmp_path)
    logs = tmp_path / "Library" / "Application Support" / "Godot" / "app_userdata" / "Brickworks" / "logs"
    logs.mkdir(parents=True)
    return logs


def test_a_window_log_truncated_by_the_second_start_fails_the_mac_checks(monkeypatch, tmp_path):
    models = _double_clicks_stubbed(monkeypatch, tmp_path)
    logs = _mac_logs(monkeypatch, tmp_path)
    (logs / "godot2026-12-15T13.17.20.log").write_text(_MAC_COPY)
    (logs / "godot.log").write_bytes(
        b'handed to the window already open (yzcwa): {"file":"%s"}\n' % str(models[1]).encode()
        + b"\0" * len(_MAC_COPY) + b"opened from another start: %s\n" % str(models[1]).encode()
        + b"opened %s: 61 parts\n" % str(models[1]).encode())
    said = {what.split(":")[0]: ok for what, ok, _ in release.double_click_mac(models)}
    assert said["...the window took car two.ldr from the second start"] is False, said
    assert said["...and its log is the one file, with no NUL byte in it"] is False, said
    # The one window said its mode once: what is true with one window.
    assert said["...in the simpler graphics mode, said by the one window"] is True, said


def test_the_one_window_log_since_deskreds_passes_the_mac_checks(monkeypatch, tmp_path):
    models = _double_clicks_stubbed(monkeypatch, tmp_path)
    logs = _mac_logs(monkeypatch, tmp_path)
    (logs / "brickworks-2026-12-15T13.10.58-10951.log").write_text(
        _MAC_COPY.split("\n", 1)[1] + "opened from another start: %s\n" % models[1]
        + "opened %s: 61 parts\n" % models[1])
    said = release.double_click_mac(models)
    assert all(ok for _, ok, _ in said), [s[:2] for s in said]
    assert said[4][0] == "...and its log is the one file, with no NUL byte in it: 1 file(s), 0 NUL"


def test_a_double_click_on_windows_starts_the_app_with_updates_off(monkeypatch, tmp_path):
    # os.startfile's app inherits this process's environment: off while the
    # models open, and this process's own setting back after.
    models = _double_clicks_stubbed(monkeypatch, tmp_path)
    heard: list[tuple[str, str | None]] = []
    environ = {"APPDATA": str(tmp_path / "AppData"), "BRICKWORKS_UPDATES": "ask"}
    windows = type(sys)("os")
    windows.environ = environ
    windows.startfile = lambda path: heard.append((path, environ.get("BRICKWORKS_UPDATES")))
    monkeypatch.setattr(release, "os", windows)
    monkeypatch.setattr(release, "WINDOWS_INSTALLED", tmp_path / "Programs" / "Brickworks")
    monkeypatch.setattr(release.subprocess, "run", lambda command, **kwargs: None)
    monkeypatch.setattr(release.time, "sleep", lambda seconds: None)
    # A registry with nothing in it: what the installer wrote is not asked
    # here, and the machine's LocalDumps cannot be set (keep_dumps says why).
    registry = type(sys)("winreg")
    registry.HKEY_CURRENT_USER, registry.HKEY_CLASSES_ROOT, registry.HKEY_LOCAL_MACHINE = 1, 2, 3
    registry.KEY_WRITE = 0x20006

    def no_key(key, path, *rest):
        raise OSError(path)

    registry.OpenKey = no_key
    registry.CreateKeyEx = no_key
    sys.modules["winreg"] = registry
    # The first start's model drawn, it wrote the pool back to every core
    # for the next (GraphicsMode.note_shaders_compiled, as ConfigFile saves).
    data = tmp_path / "AppData" / "Godot" / "app_userdata" / "Brickworks"
    data.mkdir(parents=True)
    (data / "graphics.cfg").write_text("config_version=5\n\n[threading]\n\nworker_pool/max_threads.windows=-1\n")
    # Then the first starts in fresh homes, given the first model, with the
    # app's windows ended first.
    tables: list[Path] = []
    monkeypatch.setattr(release, "first_starts_windows", lambda model, dumps: tables.append(model) or [
        ("first starts in fresh homes, 4 of each, taking turns: crashed, and how each ended", None, ""),
        ("   as shipped (one thread)              0 of 4 crashed: opened in 90 s", None, ""),
        ("...on one thread, every first start opened the model: 4 of 4 did", True, "")])
    try:
        said = release.double_click_windows(tmp_path / "Brickworks-9.9.9-windows-x86_64-setup.exe", models)
    finally:
        del sys.modules["winreg"]
    assert heard == [(str(model), "off") for model in models]
    assert environ["BRICKWORKS_UPDATES"] == "ask"
    assert [what.rsplit(", in ", 1)[0] for what, ok, _ in said if ok and "double-click" in what] == [
        "a double-click on car one.ldr opens it in Brickworks: 3 parts",
        "a double-click on car two.ldr opens it in Brickworks, the app already open: 3 parts"]
    assert ("...and the next start compiles on every core: graphics.cfg says so, 0 s on", True) \
        in [s[:2] for s in said]
    assert tables == [models[0]]
    assert said[-3][0] == "...on one thread, every first start opened the model: 4 of 4 did", said[-5:]
    # None crashed: no dump read (windows_dumps would say "...no crash dump in").
    assert not any("crash dump" in what for what, _, _ in said)


def test_an_override_cfg_lays_each_setting_under_its_section():
    assert release.override_cfg({**release.EVERY_CORE, **release.SPEECH_OFF}) == (
        "[threading]\n\nworker_pool/max_threads.windows=-1\n\n"
        "[audio]\n\ngeneral/text_to_speech=false\n\n")
    assert release.override_cfg({"audio/general/text_to_speech": "false",
                                 "audio/driver/driver": "\"Dummy\""}) == (
        "[audio]\n\ngeneral/text_to_speech=false\ndriver/driver=\"Dummy\"\n\n")


def test_the_smoke_turns_back_the_projects_own_pool_setting():
    # The variants' override names the very setting project.godot sets for
    # Windows (a bare max_threads would not win over a .windows one), and the
    # app writes it back under the same name once a start's shaders are kept.
    project = (release.ROOT / "project.godot").read_text()
    threading = project.split("\n[threading]\n", 1)[1].split("\n[", 1)[0]
    assert re.search(r"^worker_pool/max_threads\.windows=1$", threading, re.M), threading
    assert release.EVERY_CORE == {"threading/worker_pool/max_threads.windows": "-1"}
    graphics = (release.ROOT / "src" / "render" / "graphics_mode.gd").read_text()
    assert 'const POOL_KEY := "worker_pool/max_threads.windows"' in graphics
    assert 'config/project_settings_override="user://graphics.cfg"' in project
    assert "GraphicsMode.note_shaders_compiled()" in (release.ROOT / "src" / "main.gd").read_text()


def test_the_first_starts_take_turns_and_read_each_crashs_dump(monkeypatch, tmp_path, capsys):
    installed = tmp_path / "Programs" / "Brickworks"
    installed.mkdir(parents=True)
    monkeypatch.setattr(release, "WINDOWS_INSTALLED", installed)
    monkeypatch.setattr(release, "ROOT", tmp_path / "checkout")
    monkeypatch.setattr(release, "FIRST_STARTS", 3)
    monkeypatch.setattr(release, "wer_settled", lambda: None)
    model = tmp_path / "car one.ldr"
    dumps = tmp_path / "brickworks-dumps"
    dumps.mkdir()
    seen: list[tuple[list[str], str, str, Path | None]] = []
    # Every core with the dummy sound and speech died twice: the first
    # crash's dump is LocalDumps', the second's WER kept none of.
    crashed = {(1, 2): 5476, (3, 2): 5480}

    def first_start(command, env, given, logs=None):
        override = installed / "override.cfg"
        seen.append((command, override.read_text() if override.exists() else "", env["APPDATA"], logs))
        assert given == model and Path(env["APPDATA"]).is_relative_to(Path(env["USERPROFILE"]))
        turn, row = (len(seen) - 1) // 5 + 1, (len(seen) - 1) % 5
        if (turn, row) in crashed:
            if crashed[turn, row] == 5476:
                (dumps / "Brickworks.exe.5476.dmp").write_bytes(_heap_dump())
            return "0xc0000374 at 1 s", True, crashed[turn, row]
        return "opened in %d s" % (19 if row in (0, 1, 4) else 15), False, 4000 + len(seen)

    monkeypatch.setattr(release, "first_start", first_start)
    monkeypatch.setattr(release.subprocess, "run", lambda command, **kwargs: subprocess.CompletedProcess(
        command, 0, stdout=""))
    said = release.first_starts_windows(model, dumps, 3)
    for what, ok, detail in said:
        print(release.check_line(what, ok))
    printed = capsys.readouterr().out.splitlines()
    assert printed[:6] == [
        "  --    first starts in fresh homes, 3 of each, taking turns: crashed, and how each ended",
        "  --       as shipped (one thread)              0 of 3 crashed: " + ", ".join(["opened in 19 s"] * 3),
        "  --       ...and --audio-driver Dummy          0 of 3 crashed: " + ", ".join(["opened in 19 s"] * 3),
        "  --       every core, Dummy, speech on         2 of 3 crashed: 0xc0000374 at 1 s, opened in 15 s, "
        "0xc0000374 at 1 s",
        "  --       every core, Dummy, speech off        0 of 3 crashed: " + ", ".join(["opened in 15 s"] * 3),
        "  --       one thread, Dummy, speech off        0 of 3 crashed: " + ", ".join(["opened in 19 s"] * 3)], printed
    # Each crash a line: its dump read, setlocale's callers named; or that
    # WER kept none, and what WER's events say.
    assert printed[6].startswith("  --    ...every core, Dummy, speech on, start 1: 0xc0000374 at 1 s: "
                                 "Brickworks.exe.5476.dmp (kept in shots/): 0xc0000374 at ntdll.dll+0x10c7b9"), printed
    assert printed[7] == ("  --    ...every core, Dummy, speech on, start 3: 0xc0000374 at 1 s: no dump of process "
                          "5480; WER recorded nothing of it"), printed
    assert printed[8] == "  ok    ...on one thread, every first start opened the model: 9 of 9 did"
    assert (tmp_path / "checkout" / "shots" / "Brickworks.exe.5476.dmp").exists()
    # The window program as a double-click starts it, heard in its fresh
    # home's window log; the rows taking turns, start by start.
    program = str(installed / "Brickworks.exe")
    assert [command for command, _, _, _ in seen[:5]] == [
        [program, str(model)], [program, "--audio-driver", "Dummy", str(model)],
        [program, "--audio-driver", "Dummy", str(model)], [program, "--audio-driver", "Dummy", str(model)],
        [program, "--audio-driver", "Dummy", str(model)]]
    assert [override for _, override, _, _ in seen[:5]] * 3 == [override for _, override, _, _ in seen]
    assert [override for _, override, _, _ in seen[:5]] == [
        "", "", "[threading]\n\nworker_pool/max_threads.windows=-1\n\n",
        "[threading]\n\nworker_pool/max_threads.windows=-1\n\n[audio]\n\ngeneral/text_to_speech=false\n\n",
        "[audio]\n\ngeneral/text_to_speech=false\n\n"]
    assert all(logs == Path(home) / "Godot" / "app_userdata" / "Brickworks" / "logs" for _, _, home, logs in seen)
    # A fresh home each, and the program's folder left as installed.
    assert len({home for _, _, home, _ in seen}) == 15
    assert sorted(path.name for path in installed.iterdir()) == []


def test_the_first_starts_fail_the_smoke_while_a_one_thread_start_crashes():
    said = release.start_table([("as shipped (one thread)", [("opened in 95 s", False), ("0xc0000374 at 2 s", True)],
                                 True),
                                ("every core, Dummy, speech on", [("0xc0000374 at 1 s", True)], False),
                                ("one thread, Dummy, speech off", [("no word in 420 s", False)], True)])
    assert said[1][0] == "   as shipped (one thread)              1 of 2 crashed: opened in 95 s, 0xc0000374 at 2 s"
    assert said[3][0].endswith("0 of 1 crashed: no word in 420 s")
    assert said[-1] == ("...on one thread, every first start opened the model: 1 of 3 did", False,
                        "as shipped (one thread): 0xc0000374 at 2 s\none thread, Dummy, speech off: no word in 420 s")
    # Every core may crash: that is the cause shown, not the app as shipped.
    assert release.start_table([("as shipped (one thread)", [("opened in 19 s", False)], True),
                                ("every core, Dummy, speech on", [("0xc0000374 at 1 s", True)], False)])[-1][1] is True


def test_a_crash_with_no_dump_of_its_own_is_found_in_wers_reports_or_said(monkeypatch, tmp_path):
    dumps = tmp_path / "brickworks-dumps"
    dumps.mkdir()
    monkeypatch.setattr(release, "WER_REPORTS", tmp_path / "WER")
    began = release.time.time() - 5
    assert release.crash_dump(dumps, 5476, began) is None
    queued = tmp_path / "WER" / "ReportQueue" / "AppCrash_Brickworks.exe_8d1c_5c9_cab_1" / "minidump.mdmp"
    queued.parent.mkdir(parents=True)
    queued.write_bytes(_heap_dump())
    assert release.crash_dump(dumps, 5476, began) == queued
    os.utime(queued, (began - 60, began - 60))  # an older crash's
    assert release.crash_dump(dumps, 5476, began) is None
    (dumps / "Brickworks.exe.5476.dmp").write_bytes(_heap_dump())
    assert release.crash_dump(dumps, 5476, began) == dumps / "Brickworks.exe.5476.dmp"
    events = (
        "Event[0]:\n  Log Name: Application\n  Source: Windows Error Reporting\n  Event ID: 1001\n"
        "  Description: \nFault bucket , type 0\nEvent Name: APPCRASH\nResponse: Not available\n\n"
        "P1: Brickworks.exe\n\nAttached files:\n"
        "\\\\?\\C:\\Users\\RUNNER~1\\AppData\\Local\\Temp\\brickworks-dumps\\Brickworks.exe.5476.dmp\n"
        "\\\\?\\C:\\ProgramData\\Microsoft\\Windows\\WER\\Temp\\WER1.tmp.xml\n\nReport Status: 268435456\n"
        "Event[1]:\n  Log Name: Application\n  Source: Application Error\n  Event ID: 1000\n"
        "  Description: \nFaulting application name: Brickworks.exe, version: 0.20.4.0\n"
        "Faulting module name: ntdll.dll, version: 10.0.20348.6016\nException code: 0xc0000374\n"
        "Fault offset: 0x0000000000103fd9\nFaulting process id: 0x1564\n")
    assert release.wer_events_say(events, 5476) == (
        "Faulting module name: ntdll.dll, version: 10.0.20348.6016; Exception code: 0xc0000374; "
        "Fault offset: 0x0000000000103fd9; Event Name: APPCRASH; "
        "\\\\?\\C:\\Users\\RUNNER~1\\AppData\\Local\\Temp\\brickworks-dumps\\Brickworks.exe.5476.dmp; "
        "Report Status: 268435456")
    assert release.wer_events_say(events.split("Event[1]:")[0], 4242) == (
        "Event Name: APPCRASH; \\\\?\\C:\\Users\\RUNNER~1\\AppData\\Local\\Temp\\brickworks-dumps\\"
        "Brickworks.exe.5476.dmp; Report Status: 268435456")
    assert release.wer_events_say("", 5476) == "WER recorded nothing of it"


def test_the_window_is_given_time_to_note_its_shaders_compiled(monkeypatch, tmp_path):
    # 0.20.3's smoke read graphics.cfg as the second double-click was
    # handed over and found none: the window's start was still drawing its
    # model's first frames on one thread.
    data = tmp_path / "Brickworks"
    (data / "logs").mkdir(parents=True)
    (data / "logs" / "brickworks-1.log").write_text(
        "start: the studio, 900 ms\nopened C:\\m\\car one.ldr: 61 parts\nstart: the model back: warm-ups next, 20000 ms\n")
    clock = [1000.0]
    monkeypatch.setattr(release.time, "time", lambda: clock[0])

    def sleep(seconds):
        clock[0] += seconds
        if clock[0] >= 1030:
            (data / "graphics.cfg").write_text("config_version=5\n\n[threading]\n\nworker_pool/max_threads.windows=-1\n")

    monkeypatch.setattr(release.time, "sleep", sleep)
    what, ok, detail = release.pool_noted(data, 240)
    assert (what, ok) == ("...and the next start compiles on every core: graphics.cfg says so, 30 s on", True)
    (data / "graphics.cfg").unlink()
    monkeypatch.setattr(release.time, "sleep", lambda seconds: clock.__setitem__(0, clock[0] + seconds))
    what, ok, detail = release.pool_noted(data, 240)
    assert (what, ok) == ("...and the next start compiles on every core: graphics.cfg not written in 240 s", False)
    # Where the start had got to, for the run's log.
    assert detail.splitlines() == ["no graphics.cfg", "start: the studio, 900 ms", "opened C:\\m\\car one.ldr: 61 parts",
                                   "start: the model back: warm-ups next, 20000 ms"]


def test_a_first_start_says_whether_it_opened_died_or_said_nothing(monkeypatch, tmp_path):
    model = tmp_path / "car one.ldr"
    monkeypatch.setattr(release, "FIRST_START_AFTER_OPEN", 1)
    python = [sys.executable, "-c"]
    opened = release.first_start(python + ["import time; print('opened %s: 61 parts', flush=True); "
                                           "time.sleep(60)" % model], {}, model, 30)
    assert re.fullmatch(r"opened in \d+ s", opened[0]) and opened[1] is False, opened
    died = release.first_start(python + ["import sys; sys.exit(3)"], {}, model, 30)
    assert re.fullmatch(r"exit 3 at \d+ s", died[0]) and died[1] is True and died[2] > 0, died
    assert release.first_start(python + ["import time; time.sleep(60)"], {}, model, 2)[0] == "no word in 2 s"
    # On a loaded box each second's wait comes back late: still the wait it was given.
    slept = release.time.sleep
    monkeypatch.setattr(release.time, "sleep", lambda seconds: slept(seconds * 1.6))
    assert release.first_start(python + ["import time; time.sleep(60)"], {}, model, 2)[0] == "no word in 2 s"
    monkeypatch.setattr(release.time, "sleep", slept)
    # The window program says nothing on a console: its window's log does,
    # in the fresh home, once the start keeps one.
    logs = tmp_path / "logs"
    window = release.first_start(python + ["import pathlib, time; time.sleep(2); "
                                           "pathlib.Path(%r).mkdir(); " % str(logs)
                                           + "pathlib.Path(%r).write_text('opened %s: 61 parts')" % (
                                               str(logs / "brickworks-1.log"), model)
                                           + "; time.sleep(60)"], {}, model, 30, logs=logs)
    assert re.fullmatch(r"opened in \d+ s", window[0]) and window[1] is False, window

    class Crashed:  # Windows' exit status for heap corruption, as Popen gives it
        pid = 5476

        def __init__(self, *args, **kwargs):
            pass

        def poll(self):
            return 3221226356

    monkeypatch.setattr(release.subprocess, "Popen", Crashed)
    assert release.first_start(["Brickworks.exe"], {}, model, 30) == ("0xc0000374 at 0 s", True, 5476)


def test_a_missed_double_click_on_windows_says_what_windows_shows(monkeypatch, tmp_path):
    # 0.20.0's first double-click with no window up said "-1 parts" and
    # nothing else, twice (real systems #2 and #3).
    data = tmp_path / "Brickworks"
    (data / "logs").mkdir(parents=True)
    (data / "logs" / "brickworks-2026-12-15T13.09.01-4242.log").write_text(
        "Godot Engine v4.7.2\n" + "".join("line %d\n" % n for n in range(40)) + "crash mark 4242-ab\n")

    def run(command, **kwargs):
        out = ""
        if command[0] == "tasklist":
            out = ('"Brickworks.exe","4242","Console","1","310,000 K","Not Responding","runner\\\\me",'
                   '"0:04:51","Brickworks 0.20.0"\r\n')
        elif command[0] == "wevtutil":
            out = ("Event[0]:\n  Description:\nFaulting application name: Brickworks.exe, version: 0.20.0.0\n"
                   "Faulting module name: d3d12core.dll, version: 10.0\nException code: 0xc0000005\n"
                   "Fault offset: 0x1\nFaulting application path: C:\\x\\Brickworks.exe\n")
        return subprocess.CompletedProcess(command, 0, out, "")

    monkeypatch.setattr(release.subprocess, "run", run)
    said = release.windows_state(data).splitlines()
    assert said[-5:] == ["crash mark 4242-ab",
                         "Brickworks.exe 4242: Not Responding, CPU 0:04:51, window 'Brickworks 0.20.0'",
                         "Faulting application name: Brickworks.exe, version: 0.20.0.0",
                         "Faulting module name: d3d12core.dll, version: 10.0",
                         "Exception code: 0xc0000005"], said[-5:]


def test_a_missed_double_click_on_windows_is_followed_up(monkeypatch, tmp_path):
    # Slow or never, and the same first start from a console in a fresh
    # home, whose engine says on stdout where it got to.
    model = tmp_path / "car one.ldr"
    ran: list[list[str]] = []
    monkeypatch.setattr(release, "WINDOWS_INSTALLED", tmp_path / "Programs" / "Brickworks")

    def run_app(command, env, seconds):
        ran.append(command)
        assert env["APPDATA"] != str(tmp_path) and seconds == 180
        return 124, "D3D12 12_0 - Forward+ - Using Device #0: Microsoft - Microsoft Basic Render Driver\n"

    monkeypatch.setattr(release, "run_app", run_app)
    monkeypatch.setattr(release, "logs_say", lambda folder, model, seconds: 61)
    late, console = release.windows_missed(tmp_path, model, release.time.time() - 300)
    assert late[0].startswith("...and then: 61 parts after 30") and late[1] is None, late
    assert console[0].startswith("...the same first start from a console in a fresh home: nothing in ")
    assert console[1] is False and "Basic Render Driver" in console[2]
    assert ran == [[str(tmp_path / "Programs" / "Brickworks" / "Brickworks.console.exe"), "--verbose", str(model)]]
    monkeypatch.setattr(release, "logs_say", lambda folder, model, seconds: -1)
    monkeypatch.setattr(release, "run_app", lambda command, env, seconds: (124, "opened %s: 61 parts\n" % model))
    late, console = release.windows_missed(tmp_path, model, release.time.time())
    assert late[0].startswith("...and then: nothing in ") and console[1] is True, (late, console)


def _minidump(thread: int, code: int, address: int, rsp: int, stack_start: int, stack: list[int],
              modules: list[tuple[int, int, str]], params: tuple[int, ...] = (),
              memory: tuple[tuple[int, bytes], ...] = (), stamps: tuple[int, ...] = ()) -> bytes:
    """A Windows x64 minidump holding what dump_stack reads, laid out as
    minidumpapiset.h lays it: the header and stream directory, the module
    list (MINIDUMP_MODULE, 108 bytes, its time stamp at 16, names as
    MINIDUMP_STRING), the thread list (MINIDUMP_THREAD, 48 bytes) with its
    stack and CONTEXT (Rsp at 0x98, Rip at 0xf8), the exception stream with
    its parameters, and the memory list (MINIDUMP_MEMORY_DESCRIPTOR)."""
    body = bytearray(32 + 12 * 4)
    names = []
    for _, _, name in modules:
        names.append(len(body))
        encoded = name.encode("utf-16-le")
        body += struct.pack("<I", len(encoded)) + encoded
    streams = []
    at = len(body)
    body += struct.pack("<I", len(modules))
    for n, ((base, size, _), name_at) in enumerate(zip(modules, names)):
        body += struct.pack("<QIIII", base, size, 0, stamps[n] if n < len(stamps) else 0, name_at) \
            + bytes(108 - 24)
    streams.append((4, len(body) - at, at))
    held = []
    for start, block in memory:
        held.append((start, len(block), len(body)))
        body += block
    at = len(body)
    body += struct.pack("<I", len(held)) + b"".join(struct.pack("<QII", *one) for one in held)
    streams.append((5, len(body) - at, at))
    stack_at = len(body)
    body += b"".join(struct.pack("<Q", value) for value in stack)
    context_at = len(body)
    context = bytearray(0x4d0)
    struct.pack_into("<Q", context, 0x98, rsp)
    struct.pack_into("<Q", context, 0xf8, address)
    body += context
    at = len(body)
    body += struct.pack("<I", 1) + struct.pack("<IIIIQQIIII", thread, 0, 0, 0, 0, stack_start, 8 * len(stack),
                                               stack_at, len(context), context_at)
    streams.append((3, len(body) - at, at))
    at = len(body)
    body += struct.pack("<IIIIQQII", thread, 0, code, 1, 0, address, len(params), 0) \
        + b"".join(struct.pack("<Q", value) for value in params) + bytes(120 - 8 * len(params)) \
        + struct.pack("<II", len(context), context_at)
    streams.append((6, len(body) - at, at))
    struct.pack_into("<4sIIIIIQ", body, 0, b"MDMP", 0xa793, len(streams), 32, 0, 0, 0)
    for n, stream in enumerate(streams):
        struct.pack_into("<III", body, 32 + 12 * n, *stream)
    return bytes(body)


# 0.20.1's first double-click on a real Windows (real systems, 12-16): heap
# corruption, noticed in ntdll, freed by a module further up the stack.
def _heap_dump() -> bytes:
    return _minidump(
        thread=4242, code=0xC0000374, address=0x7FFA0010C7B9, rsp=0x5008, stack_start=0x5000,
        stack=[0x7FFA00000011, 0x5040, 0x7FFA000A0000, 0x7FFA000A0000, 0x7FF900012345, 0x1234,
               0x140123456, 0x7FF800001000],
        modules=[(0x140000000, 0x6000000, "C:\\Users\\me\\AppData\\Local\\Programs\\Brickworks\\Brickworks.exe"),
                 (0x7FFA00000000, 0x200000, "C:\\Windows\\SYSTEM32\\ntdll.dll"),
                 (0x7FF900000000, 0x100000, "C:\\Windows\\System32\\ucrtbase.dll"),
                 (0x7FF800000000, 0x900000, "C:\\Windows\\System32\\d3d10warp.dll")])


def test_a_windows_minidump_names_the_modules_on_its_faulting_stack():
    # From the stack pointer up (the slot below it is not the crash's), a
    # module's address said once however many times it repeats, and a value
    # in no module (a stack address, a count) never.
    assert release.dump_stack(_heap_dump()) == (
        "0xc0000374 at ntdll.dll+0x10c7b9 on thread 4242; on its stack: ntdll.dll+0xa0000, "
        "ucrtbase.dll+0x12345, Brickworks.exe+0x123456, d3d10warp.dll+0x1000")
    assert release.dump_stack(b"PK\x03\x04") == "not a minidump"
    assert release.dump_stack(_heap_dump(), most=2).endswith(
        "on its stack: ntdll.dll+0xa0000, ucrtbase.dll+0x12345")


def test_a_heap_corruptions_dump_says_the_heaps_own_record_of_it():
    # 0.20.2's (winaudio, 12-16): the exception's first parameter points at
    # ntdll's HEAP_FAILURE_INFORMATION, which the dump holds: version 2, its
    # size, the kind (8, a block not in use freed), the heap, the block, and
    # the stack captured as it was met, innermost first. Brickworks.exe is
    # the official 4.7.2 template by its time stamp, so its code is named.
    record = 0x7FFA00172820
    exe, ntdll, msvcrt = 0x7FF6B2180000, 0x7FFA00000000, 0x7FF900000000
    info = struct.pack("<IIIIQQ", 2, 0x6D0, 8, 0, 0x15B8BFC0000, 0x15B8CD0BED0) + bytes(0x38) + struct.pack(
        "<6Q", ntdll + 0x1B5CD, msvcrt + 0x1C69C, exe + 0x4F08AB7, exe + 0x734043, exe + 0x2690534, exe + 0x1234)
    dump = _minidump(
        thread=7552, code=0xC0000374, address=ntdll + 0x103FD9, rsp=0x5008, stack_start=0x5000,
        stack=[0, ntdll + 0x103FA3], params=(record,), memory=((record, info + bytes(0x100)),),
        modules=[(exe, 0x699B000, "C:\\Programs\\Brickworks\\Brickworks.exe"),
                 (ntdll, 0x204000, "C:\\Windows\\SYSTEM32\\ntdll.dll"),
                 (msvcrt, 0xA3000, "C:\\Windows\\System32\\msvcrt.dll")],
        stamps=(0x6A826696,))
    assert release.dump_stack(dump).split("; the heap's record: ")[1] == (
        "a free of a block not in use (a double free) at 0x15b8cd0bed0, met in: ntdll.dll+0x1b5cd, "
        "msvcrt.dll+0x1c69c, Brickworks.exe+0x4f08ab7 (libstdc++ __convert_to_v: setlocale(LC_ALL, \"C\"), "
        "strtod, setlocale back), Brickworks.exe+0x734043 (glslang TPpContext::lFloatConst), "
        "Brickworks.exe+0x2690534 (ShaderRD::_compile_variant), Brickworks.exe+0x1234")
    # Another heap failure's kind by its number, an unknown template's code
    # unnamed, and no record where the dump holds none of its memory.
    other = _minidump(
        thread=7552, code=0xC0000374, address=ntdll + 0x103FD9, rsp=0x5008, stack_start=0x5000,
        stack=[0], params=(record,), memory=((record, info[:8] + struct.pack("<I", 13) + info[12:]),),
        modules=[(exe, 0x699B000, "Brickworks.exe"), (ntdll, 0x204000, "ntdll.dll"), (msvcrt, 0xA3000, "msvcrt.dll")])
    assert "the heap's record: failure 13 at 0x15b8cd0bed0, met in: ntdll.dll+0x1b5cd, msvcrt.dll+0x1c69c, " \
        "Brickworks.exe+0x4f08ab7, " in release.dump_stack(other)
    assert "the heap's record" not in release.dump_stack(_minidump(
        thread=7552, code=0xC0000374, address=ntdll + 0x103FD9, rsp=0x5008, stack_start=0x5000, stack=[0],
        params=(record,), modules=[(ntdll, 0x204000, "ntdll.dll")]))


def test_a_missed_double_click_on_windows_reads_the_crash_dump_wer_kept(monkeypatch, tmp_path):
    monkeypatch.setattr(release, "ROOT", tmp_path / "checkout")
    dumps = tmp_path / "brickworks-dumps"
    said = release.windows_dumps(dumps, "LocalDumps not set: [WinError 5] Access is denied")
    assert said == [("...no crash dump in %s; LocalDumps not set: [WinError 5] Access is denied" % dumps,
                     None, "")]
    dumps.mkdir()
    (dumps / "Brickworks.exe.5476.dmp").write_bytes(_heap_dump())
    said = release.windows_dumps(dumps, "")
    assert said == [("...its crash dump Brickworks.exe.5476.dmp (kept in shots/): 0xc0000374 at "
                     "ntdll.dll+0x10c7b9 on thread 4242; on its stack: ntdll.dll+0xa0000, ucrtbase.dll+0x12345, "
                     "Brickworks.exe+0x123456, d3d10warp.dll+0x1000", None, "")], said
    # Kept where the release workflow uploads its pictures from.
    assert (tmp_path / "checkout" / "shots" / "Brickworks.exe.5476.dmp").read_bytes() \
        == (dumps / "Brickworks.exe.5476.dmp").read_bytes()


def test_windows_is_asked_to_keep_a_dump_of_the_app_and_let_go_after(tmp_path):
    # The machine's own key (HKLM): set before the double-clicks, its values
    # a minidump into the folder read after.
    keys: dict[str, dict[str, tuple[int, object]]] = {}
    registry = type(sys)("winreg")
    registry.HKEY_LOCAL_MACHINE, registry.KEY_WRITE, registry.REG_EXPAND_SZ, registry.REG_DWORD = 3, 0x20006, 2, 4

    @contextlib.contextmanager
    def create(root, path, reserved, access):
        assert (root, reserved, access) == (3, 0, 0x20006)
        yield keys.setdefault(path, {})

    registry.CreateKeyEx = create
    registry.SetValueEx = lambda key, name, reserved, kind, value: key.__setitem__(name, (kind, value))
    assert release.keep_dumps(registry, tmp_path / "dumps") == ""
    assert keys == {release.WER_DUMPS: {"DumpFolder": (2, str(tmp_path / "dumps")), "DumpType": (4, 1),
                                        "DumpCount": (4, 54)}}
    assert (tmp_path / "dumps").is_dir()
    registry.DeleteKey = lambda root, path: keys.pop(path) if root == 3 else None
    release.let_go_of_dumps(registry)
    assert keys == {}

    def refused(*args):
        raise PermissionError(5, "Access is denied")

    registry.CreateKeyEx = refused
    registry.DeleteKey = refused
    assert release.keep_dumps(registry, tmp_path / "other").startswith("LocalDumps not set: ")
    assert not (tmp_path / "other").exists()
    release.let_go_of_dumps(registry)


def test_the_smokes_session_keeps_its_tool_list_out_of_the_checkout(tmp_path, monkeypatch):
    # The relay keeps the last tools/list it heard in tools/mcp_tools.json.
    # A package from another commit serves another list, and smoking 0.13.0
    # on 2026-11-01 rewrote the checkout's copy, which mcp_sync then failed.
    checkout = tmp_path / "checkout"
    (checkout / "tools").mkdir(parents=True)
    ours = '[{"name": "place"}]\n'
    (checkout / "tools" / "mcp_tools.json").write_text(ours)
    # The check as the relay behaves: it writes the app's list where it is told.
    (checkout / "tools" / "mcp_check.py").write_text(
        "import os, pathlib\n"
        "here = pathlib.Path(__file__).resolve().parent.parent\n"
        "cache = os.environ.get('BRICKWORKS_MCP_CACHE') or here / 'tools' / 'mcp_tools.json'\n"
        "pathlib.Path(cache).write_text('[{\"name\": \"from_another_commit\"}]\\n')\n"
        "print('a design lands in 2 s')\n")
    app = tmp_path / "app.py"
    app.write_text(
        "import socket, sys, time\n"
        "port = int(next(a for a in sys.argv if a.startswith('--mcp=')).split('=')[1])\n"
        "server = socket.create_server(('127.0.0.1', port))\n"
        "time.sleep(120)\n")
    smoke = tmp_path / "smoke"
    smoke.mkdir()
    monkeypatch.setattr(release, "ROOT", checkout)
    said = release.takes_bricks([sys.executable, str(app)], {"PATH": "/usr/bin:/bin"}, smoke)
    assert [ok for _, ok, _ in said] == [True, True], said
    assert (checkout / "tools" / "mcp_tools.json").read_text() == ours
    assert "from_another_commit" in (smoke / "mcp_tools.json").read_text()


# -- what a desktop needs to open a model in the app -------------------------

def test_the_window_title_reads_the_same_in_the_legacy_wm_name():
    # xprop of 0.20.4's window (desktopwalk2 L6): the em dash's UTF-8 bytes in
    # a Latin-1 STRING.
    mojibake = ('== 0x400001\nWM_CLASS(STRING) = "brickworks", "Brickworks"\n'
                'WM_NAME(STRING) = "Red car \\342\\200\\224 Brickworks 0.20.4"\n'
                '_NET_WM_NAME(UTF8_STRING) = "Red car — Brickworks 0.20.4"\n')
    assert not release.window_titles(mojibake)[1]
    ascii_joined = ('== 0x200001\nWM_CLASS:  not found.\n== 0x400001\n'
                    'WM_CLASS(STRING) = "brickworks", "Brickworks"\n'
                    'WM_NAME(STRING) = "Red car - Brickworks 0.20.5"\n'
                    '_NET_WM_NAME(UTF8_STRING) = "Red car - Brickworks 0.20.5"\n')
    assert release.window_titles(ascii_joined)[1]
    assert not release.window_titles('== 0x200001\nWM_CLASS:  not found.\n')[1]


def test_the_menu_entry_opens_each_model_type_and_is_valid(tmp_path):
    entry = release.desktop_entry("brickworks", release.APP_ID, "9.9.9")
    fields = dict(line.split("=", 1) for line in entry.splitlines() if "=" in line)
    # %u: a double-click hands over the file (its path or file:// address),
    # one window each, and a brickworks: link opens in the app (AppLink).
    assert fields["Exec"] == "brickworks %u"
    assert fields["MimeType"].rstrip(";").split(";") == [kind["mime"] for kind in release.MODEL_TYPES] \
        + ["x-scheme-handler/brickworks"]
    assert fields["StartupWMClass"] == release.WINDOW_CLASS
    if shutil.which("desktop-file-validate"):
        path = tmp_path / (release.APP_ID + ".desktop")
        path.write_text(entry)
        checked = subprocess.run(["desktop-file-validate", str(path)], capture_output=True, text=True)
        assert (checked.returncode, checked.stdout) == (0, "")


def test_each_model_extension_is_its_own_mime_type(tmp_path):
    import xml.etree.ElementTree as ElementTree
    space = "{http://www.freedesktop.org/standards/shared-mime-info}"
    root = ElementTree.fromstring(release.mime_types())
    globs = {kind.get("type"): [g.get("pattern") for g in kind.iter(space + "glob")]
             for kind in root.iter(space + "mime-type")}
    assert globs == {kind["mime"]: ["*." + kind["ext"]] for kind in release.MODEL_TYPES}
    if shutil.which("update-mime-database") and shutil.which("gio"):
        share = tmp_path / "share"
        release.desktop_files(share, "brickworks")
        subprocess.run(["update-mime-database", str(share / "mime")], capture_output=True, check=True)
        env = {"PATH": "/usr/bin:/bin", "HOME": str(tmp_path), "XDG_DATA_DIRS": str(share)}
        for kind in release.MODEL_TYPES:
            model = tmp_path / ("model." + kind["ext"])
            model.write_bytes(b"0 a model\n" if kind["text"] else b"PK\x03\x04")
            assert release.content_type(model, env) == kind["mime"], kind["ext"]


def test_a_model_s_parts_count_its_sub_models_where_they_are_placed():
    text = (ROOT / "src" / "dev" / "fixtures" / "telescope.mpd").read_text()
    assert release.ldraw_parts(text) == 48
    assert release.ldraw_parts((ROOT / "models" / "car.ldr").read_text()) == 61
    assert release.ldraw_parts("0 FILE a.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 b.ldr\n"
                               "1 4 0 0 0 1 0 0 0 1 0 0 0 1 b.ldr\n0 FILE b.ldr\n"
                               "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
                               "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3002.dat\n") == 4
    # A part carried in the file, as a Studio .io carries its own, is one
    # part however many lines draw it: the app wrote 5 for bay_2025.io and
    # this counted 6 until it read the headers as the app does.
    assert release.ldraw_parts("0 FILE a.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
                               "1 4 0 0 0 1 0 0 0 1 0 0 0 1 custom.dat\n0 FILE custom.dat\n"
                               "0 !LDRAW_ORG Unofficial_Part\n"
                               "1 16 0 0 0 1 0 0 0 1 0 0 0 1 s/custom01.dat\n"
                               "1 16 0 0 0 1 0 0 0 1 0 0 0 1 stud.dat\n") == 2


def test_the_deb_installs_the_app_its_entry_icons_and_types(tmp_path):
    if not shutil.which("dpkg-deb"):
        return
    folder = tmp_path / "Brickworks-9.9.9-linux-x86_64"
    folder.mkdir()
    (folder / "brickworks.x86_64").write_bytes(b"\x7fELF GLIBC_2.31\0")
    (folder / "brickworks.pck").write_bytes(b"GDPC")
    for name in ("README.txt", "ATTRIBUTION.md"):
        (folder / name).write_text("words")
    (folder / "THIRD-PARTY-NOTICES.txt").write_text(WHOLE_NOTICES)
    shutil.copy2(ROOT / "docs" / "ATTRIBUTION.md", folder / "ATTRIBUTION.md")
    kept = release.WORK
    release.WORK = tmp_path / "work"
    try:
        target = tmp_path / "Brickworks-9.9.9-linux-amd64.deb"
        release.write_deb(folder, target, "9.9.9", 1761696000)
    finally:
        release.WORK = kept
    facts = release.inspect_deb(target)
    assert (facts["package"], facts["version"], facts["architecture"]) == ("brickworks", "9.9.9", "amd64")
    assert facts["depends"] == "libc6 (>= 2.31)" and facts["glibc"] == "2.31"
    assert facts["executable"] and facts["command"] == "../lib/brickworks/brickworks.x86_64"
    # Through the launcher, which hands a second open to the window up (deskfiles).
    assert facts["hands_off"]
    assert facts["opens"] == [kind["ext"] for kind in release.MODEL_TYPES]
    assert sorted(facts["icons"], key=lambda size: int(size.split("x")[0])) == [
        "%dx%d" % (n, n) for n in (16, 22, 24, 32, 48, 64, 128, 256, 512)]
    assert "usr/share/icons/hicolor/scalable/apps/%s.svg" % release.APP_ID in facts["contents"]
    # A folder of models shows each model: the thumbnailer entry names the
    # runner it carries, executable, for the model files the app draws.
    assert facts["thumbnails"] == ["ldr", "mpd", "io"]
    assert release.THUMBNAILER in facts["contents"]
    assert facts["loose"] == []
    assert facts["licences"]["lacking"] == []


def test_the_thumbnailer_runs_the_app_headless_from_a_data_folder_of_its_own(tmp_path):
    entry = release.thumbnailer_entry()
    assert "TryExec=brickworks-thumbnailer\nExec=brickworks-thumbnailer %i %o %s\n" in entry
    assert "MimeType=application/x-ldraw;application/x-multi-part-ldraw;" \
        "application/x-bricklink-studio;\n" in entry
    # Run as a file browser runs it, with the app swapped for a stand-in that
    # says what it was given: the model, the picture and the size, headless,
    # and a data folder that is not the person's and is gone afterwards.
    (tmp_path / "bin").mkdir()
    lib = tmp_path / "lib" / "brickworks"
    lib.mkdir(parents=True)
    runner = tmp_path / "bin" / "brickworks-thumbnailer"
    runner.write_text(release.thumbnail_runner())
    runner.chmod(0o755)
    app = lib / "brickworks.x86_64"
    app.write_text('#!/bin/sh\necho "$XDG_DATA_HOME" > "$4.data"\necho "$@" > "$4"\n'
                   'touch "$XDG_DATA_HOME/godot.log"\n')
    app.chmod(0o755)
    env = {"PATH": "/usr/bin:/bin", "HOME": str(tmp_path / "home"),
           "TMPDIR": str(tmp_path / "not-in-the-sandbox")}
    done = subprocess.run([str(runner), "/tmp/model.ldr", str(tmp_path / "out.png"), "128"],
                          env=env, capture_output=True, text=True)
    assert done.returncode == 0, done.stderr
    said = (tmp_path / "out.png").read_text().split()
    assert said == ["--headless", "--thumbnail", "/tmp/model.ldr", str(tmp_path / "out.png"),
                    "128"]
    data = (tmp_path / "out.png.data").read_text().strip()
    assert data.startswith("/tmp/brickworks-thumbnail.") and not os.path.exists(data)
    # The app's own exit is the runner's.
    app.write_text("#!/bin/sh\nexit 3\n")
    assert subprocess.run([str(runner), "a", "b"], env=env).returncode == 3


def test_the_disk_image_background_is_one_tiff_with_a_page_at_each_resolution(tmp_path):
    pictures = [((release.PACKAGE_ART / name).read_bytes(), dpi)
                for name, dpi in (("dmg-background.png", 72), ("dmg-background@2x.png", 144))]
    target = tmp_path / "background.tiff"
    release.write_tiff(pictures, target)
    data = target.read_bytes()
    assert data[:4] == b"II*\0"
    pages, at = [], struct.unpack("<I", data[4:8])[0]
    while at:
        count = struct.unpack("<H", data[at:at + 2])[0]
        tags = {}
        for n in range(count):
            tag, kind, _, value = struct.unpack("<HHII", data[at + 2 + 12 * n:at + 14 + 12 * n])
            tags[tag] = value & 0xFFFF if kind == 3 else value
        strip = data[tags[273]:tags[273] + tags[279]]
        dpi = struct.unpack("<I", data[tags[282]:tags[282] + 4])[0]
        pages.append((tags[256], tags[257], dpi, len(zlib.decompress(strip))))
        at = struct.unpack("<I", data[at + 2 + 12 * count:at + 6 + 12 * count])[0]
    width, height = release.DMG_WINDOW
    assert pages == [(width, height, 72, width * height * 3),
                     (width * 2, height * 2, 144, width * height * 12)]


def test_the_notes_say_the_zips_stay_for_one_release(tmp_path):
    files = [{"os": describe["os"], "kind": describe["kind"], "name": name, "size": 1,
              "facts": {"exes": {name: {"signed": False}}} if describe["os"] == "windows" else {}}
             for names in release.artifacts("0.1.0").values() for name in names
             for describe in [release.describe_file(name)]]
    notes = _in(_copy_of_the_three(), lambda: release.release_notes("0.1.0", files, "v0.1.0"))
    assert "zips** are still here for this release" in notes
    assert "drag Brickworks onto Applications" in notes and "setup.exe" in notes
    assert "sudo apt install ./Brickworks-0.1.0-linux-amd64.deb" in notes


# -- the one command: tools/release/desktop.sh ---------------------------------

def test_without_sign_no_code_signing_identity_reaches_the_build(tmp_path, monkeypatch):
    # desktop.sh builds ad-hoc and unsigned unless --sign, whatever .env and the
    # shell hold; the feed's keys are still read, as they sign latest.json.
    (tmp_path / ".env").write_text("APPLE_SIGN_P12=/keys/id.p12\nUPDATE_SIGN_KEY=abc\n"
                                   "export APPLE_NOTARY_KEY=k\nOTHER_SECRET=no\n")
    monkeypatch.setattr(release, "ROOT", tmp_path)
    # The shell's own environment, with a Windows identity in it.
    shell = {"WINDOWS_SIGN_COMMAND": "sign {file}", "BRICKWORKS_RELEASE_SIGN": "0"}
    monkeypatch.setattr(release.os, "environ", shell)
    release.load_signing_env()
    assert [n for n in release.CODE_SIGNING if n in shell] == []
    assert shell.get("UPDATE_SIGN_KEY") == "abc" and "OTHER_SECRET" not in shell
    shell.clear()
    shell["BRICKWORKS_RELEASE_SIGN"] = "1"
    release.load_signing_env()
    assert shell.get("APPLE_SIGN_P12") == "/keys/id.p12" and shell.get("APPLE_NOTARY_KEY") == "k"


def _mac(kind: str, **changed) -> dict:
    slices = {"x86_64": "ad-hoc, hardened runtime", "arm64": "ad-hoc, hardened runtime"}
    facts = {"version": "0.1.0", "build": "0.1.0", "architectures": ["x86_64", "arm64"],
             "signature": dict(slices), "sealed": True, "pck": True,
             "launcher": {"architectures": ["x86_64", "arm64"], "signature": dict(slices)}}
    if kind == "dmg":
        facts.update({"applications": "/Applications", "volume_icon": True, "layout": True,
                      "opens": ["ldr", "mpd", "io", "lxf"], "links": ["brickworks"]})
    facts.update(changed)
    return {"os": "macos", "kind": kind, "name": "Brickworks-0.1.0-macos-universal." + kind,
            "facts": facts}


def test_the_macos_read_back_passes_a_good_build_and_names_each_fault():
    def failing(files, developer_id=False):
        return [what for what, ok in release.mac_readback(files, "0.1.0", developer_id) if not ok]

    assert failing([_mac("dmg"), _mac("zip")]) == []
    # Godot 4.7.2's own signature on one slice, which macOS 12 refuses.
    twice = {"x86_64": "ad-hoc, hardened runtime", "arm64": "invalid (the same slot twice)"}
    assert any("every slice signed" in w for w in failing([_mac("dmg", signature=twice), _mac("zip")]))
    assert any("Apple silicon and Intel" in w
               for w in failing([_mac("dmg", architectures=["x86_64"]), _mac("zip")]))
    assert any("opens" in w for w in failing([_mac("dmg", opens=["ldr", "mpd", "io"]), _mac("zip")]))
    # 0.20.5's Info.plist named no brickworks:// links.
    assert [w for w in failing([_mac("dmg", links=[]), _mac("zip")])] == [
        "Brickworks-0.1.0-macos-universal.dmg: opens no links"]
    assert any("Applications" in w for w in failing([_mac("dmg", applications=""), _mac("zip")]))
    assert any("0.1.1" in w for w in failing([_mac("dmg"), _mac("zip", version="0.1.1")]))
    assert any("the disk image and the zip" in w for w in failing([_mac("zip")]))
    # Built with --sign: an ad-hoc slice is a fault.
    assert any("developer-id" in w for w in failing([_mac("dmg"), _mac("zip")], True))


def test_a_parallel_build_stages_once_then_each_platform_in_a_slot_of_its_own(tmp_path, monkeypatch):
    ran: list[list[str]] = []

    def run(command, **kw):
        ran.append(command)
        return subprocess.CompletedProcess(command, 0)

    monkeypatch.setattr(release, "WORK", tmp_path)
    monkeypatch.setattr(release, "heavy_prefix", lambda: ["HEAVY"])
    monkeypatch.setattr(release.subprocess, "run", run)
    release.build_parallel(["linux", "mac", "windows"], tmp_path / "assets")
    parts = [command[command.index("build-part") + 1] for command in ran]
    assert all(command[0] == "HEAVY" for command in ran), ran
    assert parts[0] == "stage" and parts[-1] == "finish"
    assert sorted(parts[1:-1]) == ["linux", "mac", "windows"]


def test_a_platform_that_fails_stops_the_build_before_the_read_back(tmp_path, monkeypatch):
    ran: list[str] = []

    def run(command, **kw):
        part = command[command.index("build-part") + 1]
        ran.append(part)
        return subprocess.CompletedProcess(command, 3 if part == "windows" else 0)

    monkeypatch.setattr(release, "WORK", tmp_path)
    monkeypatch.setattr(release, "ROOT", tmp_path)
    monkeypatch.setattr(release, "heavy_prefix", lambda: [])
    monkeypatch.setattr(release.subprocess, "run", run)
    try:
        release.build_parallel(["linux", "mac", "windows"], tmp_path / "assets")
        refused = ""
    except release.Failed as failure:
        refused = str(failure)
    assert refused.startswith("windows did not build") and "finish" not in ran


def test_each_platform_exports_from_its_own_copy_with_the_library_linked(tmp_path, monkeypatch):
    stage = tmp_path / "stage"
    for name, text in ((".godot/exported/133200997/export-car.scn", "converted"),
                       ("src/main.gd", "extends Node"),
                       ("assets/generated/parts/3001.lbm", "mesh"),
                       ("assets/ldraw/p/stud.dat", "0 stud")):
        (stage / name).parent.mkdir(parents=True, exist_ok=True)
        (stage / name).write_text(text)
    monkeypatch.setattr(release, "STAGE", stage)
    monkeypatch.setattr(release, "WORK", tmp_path)
    copy = release.platform_stage("mac")
    same = lambda name: (copy / name).stat().st_ino == (stage / name).stat().st_ino  # noqa: E731
    assert not same(".godot/exported/133200997/export-car.scn") and not same("src/main.gd")
    assert same("assets/generated/parts/3001.lbm") and same("assets/ldraw/p/stud.dat")


def nsis_installer_facts(version="0.20.0"):
    """What read_installer says of a good build's setup.exe (0.0.1213's, 12-13)."""
    apps = release.NSIS_APPS
    exe = '"$INSTDIR\\Brickworks.exe" "%1"'
    registry = [("Software\\Brickworks", "InstallDir", "$INSTDIR"),
                (apps, "DisplayName", "Brickworks"), (apps, "DisplayVersion", version),
                (apps, "UninstallString", '"$INSTDIR\\Uninstall Brickworks.exe"'),
                (apps, "QuietUninstallString", '"$INSTDIR\\Uninstall Brickworks.exe" /S')]
    for ext in ("ldr", "mpd", "io", "lxf"):
        registry += [("Software\\Classes\\Brickworks.%s\\shell\\open\\command" % ext, "", exe),
                     ("Software\\Classes\\.%s\\OpenWithProgids" % ext, "Brickworks.%s" % ext, "")]
    # brickworks:// links (deskmacwin, 12-19).
    registry += [("Software\\Classes\\brickworks", "", "URL:Brickworks link"),
                 ("Software\\Classes\\brickworks", "URL Protocol", ""),
                 ("Software\\Classes\\brickworks\\shell\\open\\command", "", exe)]
    files = {"Brickworks.exe": "a" * 64, "Brickworks.console.exe": "b" * 64,
             "Brickworks.pck": "c" * 64, "README.txt": "d" * 64}
    facts = {"install_dir": "$LOCALAPPDATA\\Programs\\Brickworks",
             "registry": [{"root": "HKCU", "key": k, "name": n, "value": v} for k, n, v in registry],
             "shortcuts": [["$SMPROGRAMS\\Brickworks.lnk", "$INSTDIR\\Brickworks.exe"]],
             "uninstaller": "$INSTDIR\\Uninstall Brickworks.exe",
             "files": {name: {"size": 10, "sha256": digest} for name, digest in files.items()},
             "exe": {"machine": "x86_64", "subsystem": "window", "version": version + ".0",
                     "signed": False}}
    own = {"machine": "x86", "subsystem": "window", "version": version, "signed": False}
    return facts, own, dict(files)


def test_the_windows_installer_is_judged_from_its_own_script_and_files():
    def failed(facts, own, zipped, version="0.20.0", signed=False):
        return [what for what, ok in release.judge_installer(
            "setup.exe", facts, own, zipped, version, signed, 1.0) if not ok]

    assert failed(*nsis_installer_facts()) == []
    # An installer that registers no brickworks:// links (0.20.5's) fails that line alone.
    facts, own, zipped = nsis_installer_facts()
    facts["registry"] = [r for r in facts["registry"] if not r["key"].startswith("Software\\Classes\\brickworks")]
    assert [w.split(":")[0] for w in failed(facts, own, zipped)] == ["opens brickworks"]
    # Each fault fails its own line and only that one.
    facts, own, zipped = nsis_installer_facts()
    facts["registry"] = [r for r in facts["registry"] if ".lxf" not in r["key"]
                         and "Brickworks.lxf" not in r["key"]]
    assert [w.split(" with ")[0] for w in failed(facts, own, zipped)] == ["opens .ldr, .mpd, .io"]
    facts, own, zipped = nsis_installer_facts()
    facts["registry"][0]["root"] = "0x80000002"
    assert len(failed(facts, own, zipped)) == 1 and "HKCU" in failed(facts, own, zipped)[0]
    facts, own, zipped = nsis_installer_facts()
    zipped["Brickworks.pck"] = "e" * 64
    said = failed(facts, own, zipped)
    assert len(said) == 1 and said[0].startswith("it puts the zip's 4 files in place byte for byte") \
        and said[0].endswith(": Brickworks.pck differ")
    # A build stamped with another version says so in three places.
    assert len(failed(*nsis_installer_facts("0.19.99"), version="0.20.0")) == 3
    # Asked for a signed build, an unsigned one fails.
    assert len(failed(*nsis_installer_facts(), signed=True)) == 2
    facts, own, zipped = nsis_installer_facts()
    facts["shortcuts"] = []
    assert failed(facts, own, zipped) == ["a Start menu entry: none"]


def test_an_nsis_string_names_its_variables_and_folders():
    def utf16(*chars):
        return struct.pack("<%dH" % len(chars), *chars)

    header = utf16(release.NSIS_VAR, 0x8095, ord("\\"), *map(ord, "Brickworks.exe"), 0,
                   release.NSIS_SHELL, 0x1702, ord("\\"), ord("B"), 0,
                   release.NSIS_SKIP, release.NSIS_VAR, 0)
    assert release.nsis_text(header, 0) == "$INSTDIR\\Brickworks.exe"
    second = 2 * (3 + len("Brickworks.exe") + 1)
    assert release.nsis_text(header, second) == "$SMPROGRAMS\\B"
    assert release.nsis_text(header, second + 2 * 5) == chr(release.NSIS_VAR)


def test_the_last_release_is_fetched_under_a_name_the_update_check_reads(tmp_path, monkeypatch):
    import update_check
    body = b"an AppImage"
    digest = __import__("hashlib").sha256(body).hexdigest()
    name = "Brickworks-0.19.0-linux-x86_64.AppImage"
    manifest = tmp_path / "releases.json"
    manifest.write_text(json.dumps({"releases": [{"version": "0.19.0", "files": [
        {"kind": "deb", "name": "Brickworks-0.19.0-linux-amd64.deb", "url": "x", "sha256": "0"},
        {"kind": "AppImage", "name": name, "url": "https://example.invalid/" + name, "sha256": digest}]}]}))
    monkeypatch.setattr(release, "MANIFEST", manifest)
    monkeypatch.setattr(release, "CACHE", tmp_path / "cache")
    # Already fetched: the cache holds it under its digest, as fetch_pinned keeps it.
    (tmp_path / "cache").mkdir()
    (tmp_path / "cache" / ("%s-%s" % (digest[:16], name))).write_bytes(body)
    got = release.previous("AppImage")
    assert got.read_bytes() == body and got.name == name
    assert update_check.version_in(got.resolve().name) == "0.19.0"
    assert release.previous("AppImage") == got


def test_a_setup_exe_is_never_run_on_linux(tmp_path):
    setup = tmp_path / "Brickworks-0.20.0-windows-x86_64-setup.exe"
    setup.write_bytes(b"MZ")
    try:
        release.smoke(setup, False, "0.20.0")
    except release.Failed as refused:
        assert "readback" in str(refused) and "--system=windows" in str(refused)
    else:
        raise AssertionError("a setup.exe was smoked on Linux")
    assert "wine" not in release.TOOLS and not hasattr(release, "smoke_under_wine")


def test_a_resume_runs_again_only_the_steps_that_failed_and_writes_the_verdict_again(tmp_path):
    # desktopback's 0.20.0: two checks failed on their tools, mended and run
    # again; the summary must say so from desktop.sh's own run, not by hand.
    repo = tmp_path / "repo"
    wt = repo / ".claude" / "worktrees" / "desk-9.9.8"
    for folder in (repo, wt):
        folder.mkdir(parents=True)
        subprocess.run(["git", "init", "-q", str(folder)], check=True)
    git = ["git", "-C", str(wt), "-c", "user.name=t", "-c", "user.email=t@t"]
    subprocess.run(git + ["commit", "-q", "--allow-empty", "-m", "the build's commit"], check=True)
    subprocess.run(git + ["commit", "-q", "--allow-empty", "-m", "Desktop 9.9.8 of abc: the version"], check=True)
    # Its tools: a release.py whose every check holds, and who says what it ran.
    (wt / "tools").mkdir()
    (wt / "tools" / "release.py").write_text("import sys\nprint('ran', *sys.argv[1:])\n")
    out = wt / "dist" / "9.9.8"
    out.mkdir(parents=True)
    for name in ("linux-x86_64.AppImage", "linux-amd64.deb", "linux-x86_64.tar.xz", "macos-universal.dmg",
                 "macos-universal.zip", "windows-x86_64-setup.exe", "windows-x86_64.zip"):
        (out / ("Brickworks-9.9.8-" + name)).write_text("x")
    for name in ("SHA256SUMS", "latest.json", "releases.json"):
        (out / name).write_text("x")
    (out / "build.json").write_text('{"files": []}')
    logs = wt / "build" / "desk"
    logs.mkdir(parents=True)
    (logs / "steps").write_text("version 0 0\nbuild 0 2952\nsums 0 3\nupdate-chain 1 142\n"
                                "smoke-AppImage 0 341\nsmoke-deb 1 319\n")
    (out / "summary.txt").write_text("NOT READY desk-9.9.8 after 62 min: update-chain, smoke-deb failed\n")
    env = dict(os.environ, BW_REPO=str(repo))

    def run(*args):
        done = subprocess.run(["bash", str(ROOT / "tools" / "release" / "desktop.sh"), "9.9.8", *args],
                              cwd=repo, env=env, capture_output=True, text=True, timeout=120)
        return done.returncode, done.stdout + done.stderr

    code, said = run("--resume=smoke-deb")
    steps = (logs / "steps").read_text().split("\n")
    assert [s.split()[0] for s in steps if s] == ["version", "build", "sums", "update-chain", "smoke-AppImage",
                                                   "smoke-deb"]
    assert "smoke-deb 0 " in (logs / "steps").read_text() and "ran smoke" in (logs / "smoke-deb.log").read_text()
    summary = (out / "summary.txt").read_text()
    assert code == 1 and summary.splitlines()[-1].startswith("NOT READY desk-9.9.8") \
        and "update-chain failed" in summary.splitlines()[-1], said
    assert "resumed: smoke-deb run again by desktop.sh --resume" in summary
    assert not (logs / "smoke-AppImage.log").exists(), "a step that held was run again"
    # Plain --resume takes what failed: here the update chain, whose own
    # function runs release.py previous and update_check (absent: it fails).
    code, said = run("--resume")
    assert "update-chain" in said and code == 1
    assert run("--resume=build")[0] == 2 and run("--resume=nosuch")[0] == 2
    (logs / "steps").write_text("version 0 0\nbuild 0 2952\nsmoke-deb 1 319\n")
    code, said = run("--resume")
    assert code == 0 and (out / "summary.txt").read_text().splitlines()[-1].startswith("READY desk-9.9.8"), said
    assert run("--resume")[0] == 2, "nothing left to resume, said and refused"
    # A build that did not hold is built again, never resumed.
    (logs / "steps").write_text("version 0 0\nbuild 1 100\n")
    assert run("--resume=sums")[0] == 2


def test_the_nightly_never_runs_a_desktop_sh_that_installs_under_wine(tmp_path):
    # The night reads desktop.sh from the commit it builds; until desktopback
    # reached it, that one installed the Windows installer under Wine.
    stubs = tmp_path / "bin"
    stubs.mkdir()
    (stubs / "systemctl").write_text("#!/bin/sh\nexit 0\n")
    (stubs / "systemctl").chmod(0o755)
    env = dict(os.environ, PATH="%s:%s" % (stubs, os.environ["PATH"]),
               XDG_CONFIG_HOME=str(tmp_path / "config"), XDG_DATA_HOME=str(tmp_path / "data"))
    subprocess.run(["bash", str(ROOT / "tools" / "release" / "desktop.sh"), "install-timer"],
                   cwd=ROOT, env=env, capture_output=True, timeout=60, check=True)
    launcher = (tmp_path / "data" / "brickworks" / "desktop-nightly.sh").read_text()
    guard = __import__("re").search(r"grep -qE '([^']+)' \"\$script\"", launcher)
    assert guard is not None and launcher.index(guard.group(0)) < launcher.index(" nightly --ref=")
    wine_step = '  step smoke-setup.exe python3 tools/release.py smoke "$OUT/$P-windows-x86_64-setup.exe" &\n'
    pattern = __import__("re").compile(guard.group(1), __import__("re").M)
    assert pattern.search(wine_step)
    assert not pattern.search((ROOT / "tools" / "release" / "desktop.sh").read_text())


def test_the_one_command_reaches_nothing_on_github():
    # desktop.sh builds and checks; uploading, publishing, tagging and the
    # download page are RELEASING.md's steps 4-7, by hand, when the owner says.
    script = (ROOT / "tools" / "release" / "desktop.sh").read_text()
    code = "\n".join(line.split("#", 1)[0] for line in script.splitlines())
    for word in (r"\bgh\b", r"git\s+push", r"release\.py\s+publish", r"deploy", r"curl", r"--prod"):
        assert not __import__("re").search(word, code), word


def test_the_one_command_refuses_what_it_cannot_build(tmp_path):
    def run(*args):
        done = subprocess.run(["bash", str(ROOT / "tools" / "release" / "desktop.sh"), *args],
                              cwd=ROOT, capture_output=True, text=True, timeout=60,
                              env=dict(os.environ, BW_DESK_NIGHTLY=str(tmp_path)))
        return done.returncode, done.stdout + done.stderr

    assert run("0.2")[0] != 0
    assert run("nightly", "--sign", "--plan") == (2, run("nightly", "--sign", "--plan")[1])
    assert "never ships" in run("nightly", "--sign", "--plan")[1]
    code, said = run("nightly", "--ref=HEAD", "--plan")
    assert code == 0 and "nothing is uploaded, published, tagged or linked" in said
    assert not (tmp_path / "status").exists(), "a plan wrote the night's status"


def test_a_hand_off_and_the_load_after_it_are_bound_apart():
    # Ubuntu, real systems 0.20.0 #3 (run.log 944): car two took 9.5 s with
    # the app open, against a bound of 8 for both, while the first open with
    # no window took 11.6 s: most of it was the model loading on the runner.
    old = 9.5 <= release.HANDED_IN_S
    assert not old
    handed, loaded = release.handed_bounds(*release.handed_times("9.5 0.4"), "")
    assert handed[1] and loaded[1], (handed, loaded)
    assert handed[0] == "...handed to the window open, in 0.4 s (at most 5)"
    assert loaded[0] == "...and its parts on screen 9.1 s after (at most 90)"
    # Drawn with no GPU here, the window takes the file at once and opens it
    # once the model before it is first drawn: 35 s under load (deblaunch).
    assert [ok for _, ok, _ in release.handed_bounds(*release.handed_times("35.4 0.4"), "")] == [True, True]
    # A start that opened the model itself was no hand-off, however quick.
    never = release.handed_bounds(*release.handed_times("9.5 -1"), "")
    assert [ok for _, ok, _ in never] == [False], never
    # A hand-off the window was slow to take fails on its own.
    slow = release.handed_bounds(*release.handed_times("12.0 6.0"), "")
    assert [ok for _, ok, _ in slow] == [False, True], slow
    assert release.handed_times("") == (-1.0, -1.0)


