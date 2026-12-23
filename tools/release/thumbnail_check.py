#!/usr/bin/env python3
"""Does the .deb give a file manager a picture of each model?

  thumbnail_check.py PACKAGE.deb --out=DIR [--trace] [MODEL...]
  thumbnail_check.py --root=DIR --out=DIR [MODEL...]     files dpkg-deb -x laid out
  thumbnail_check.py --installed --out=DIR [MODEL...]    the package installed in /
  thumbnail_check.py IMAGE.AppImage --out=DIR [MODEL...]
  ... --against=PUBLISHED.deb     a .deb or --root's time judged beside it on a busy machine

An AppImage adds itself to a clean home's apps menu (--install-desktop, as
Settings' Add to apps menu does), which writes a thumbnailer entry in
~/.local/share/thumbnailers running the AppImage's own --thumbnail. GNOME's
factory runs every thumbnailer in a sandbox that holds /usr and nothing of a
home, so there it draws nothing: said, not judged. Every other check is made
with no sandbox, as Xfce's tumbler and MATE's Caja run a thumbnailer.

The package is installed by dpkg itself, into a root of its own (no root
needed), and the MIME database brought up to date as dpkg's trigger does.
Then GNOME's own thumbnail factory, which Files uses, is asked for each
model's picture at the size Files asks for (tools/release/gnome_thumbnail.py):
it finds the package's thumbnailer entry by the file's MIME type, runs it
through bubblewrap, and reads back the PNG. Where this machine cannot make
bubblewrap's namespaces (Ubuntu's unprivileged user namespace restriction),
bwrap is tools/release/bwrap_standin.py, which keeps GNOME's seccomp filter,
environment and binds but not the namespaces; --trace then follows the run
with strace and names every file the thumbnailer opened that the sandbox
would not have had. --installed uses the system's bwrap and must have a
working one.

Each model must come back drawn, at most 256 px a side, in 3 s or less from
asking (on a machine with more work than cores: no slower than PUBLISHED's
asked at the same moments, by SLOWER), the model filling part of it on a
clear ground; a .lxf is not
offered to the thumbnailer (the type's icon stays); a car with three parts no
library has is still drawn; a file of nothing but such parts is not (the
icon stays); and nothing is left in the person's home (the runner gives the
app a data folder of its own). Prints each check, writes DIR/thumbnails.json
and the pictures, and exits 0 only if every check held.
"""

from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
APP_ID = "dev.brickworks.app"
MODELS = [ROOT / "models" / "car.ldr", ROOT / "tests" / "fixtures" / "steps" / "gatehouse.mpd",
          ROOT / "tests" / "fixtures" / "studio" / "gatehouse_2025.io",
          ROOT / "src" / "dev" / "fixtures" / "49311_test.lxf"]
DRAWN = ("ldr", "mpd", "io")
MOST_MS = 3000
# A wall-clock time on a shared machine measures the machine too: a model
# drawn over MOST_MS is asked again, at most AGAIN more times, and judged by
# its fastest ask, the one least slowed by other work. A package that is slow
# is over the bar every time. The first desktop nightly (12-06) drew the same
# app code's models in 3.1 to 3.6 s at load 40 that desktopship's build had
# drawn in 1.96 to 2.05 s two hours before.
AGAIN = 2
LARGE = 256
# Parts no library has: a sticker, a number nobody made, a sub-file.
UNKNOWN = ("1 4 40 -24 0 1 0 0 0 1 0 0 0 1 bl_nosuchsticker.dat\n"
           "1 15 -40 -24 0 1 0 0 0 1 0 0 0 1 99999zz9.dat\n"
           "1 0 0 -48 0 1 0 0 0 1 0 0 0 1 wheel_not_here.ldr\n")
# What GNOME's sandbox has (libgnome-desktop 44's bwrap line): /usr, a few
# files of /etc, /proc, /dev, fontconfig's cache, and /tmp, the factory's
# folder with the model in it.
SANDBOX = ("/usr/", "/etc/ld.so.cache", "/etc/alternatives/", "/proc/", "/dev/",
           "/var/cache/fontconfig/", "/bin/", "/lib/", "/lib64/", "/sbin/")


def say(ok: bool | None, what: str) -> None:
    print("  %s  %s" % ("ok  " if ok else "--  " if ok is None else "FAIL", what), flush=True)


def install(package: Path, into: Path) -> tuple[bool, str]:
    """dpkg's own install into a root of its own: unpacked, configured and
    in its database. The C library it depends on is this machine's, which
    that database does not know, hence --force-depends."""
    admin = into / "var" / "lib" / "dpkg"
    for folder in ("info", "updates", "triggers"):
        (admin / folder).mkdir(parents=True, exist_ok=True)
    (admin / "status").touch()
    done = subprocess.run(["dpkg", "--root=%s" % into, "--admindir=%s" % admin,
                           "--force-not-root", "--force-script-chrootless", "--force-depends",
                           "--log=%s" % (into / "dpkg.log"), "-i", str(package)],
                          capture_output=True, text=True)
    listed = subprocess.run(["dpkg", "--root=%s" % into, "--admindir=%s" % admin, "-s",
                             "brickworks"], capture_output=True, text=True).stdout
    return done.returncode == 0 and "Status: install ok installed" in listed, \
        done.stdout + done.stderr + listed


def add_to_menu(image: Path, home: Path) -> tuple[bool, str]:
    """The AppImage's Add to apps menu, from a terminal (--install-desktop),
    in a home of its own: its menu entry, MIME types and thumbnailer entry
    written there (src/boot/desktop_entry.gd install)."""
    env = {"HOME": str(home), "XDG_DATA_HOME": str(home / ".local" / "share"),
           "XDG_CONFIG_HOME": str(home / ".config"), "XDG_CACHE_HOME": str(home / ".cache"),
           "LANG": os.environ.get("LANG", "C.UTF-8"), "PATH": "/usr/bin:/bin"}
    done = subprocess.run([str(image), "--headless", "--install-desktop"], env=env,
                          capture_output=True, text=True, timeout=600)
    return done.returncode == 0, done.stdout[-2000:] + done.stderr[-2000:]


def sandbox_works() -> bool:
    if not shutil.which("bwrap"):
        return False
    return subprocess.run(["bwrap", "--ro-bind", "/", "/", "--unshare-all", "true"],
                          capture_output=True).returncode == 0


def factory_env(home: Path, root: Path | None, standin: Path | None) -> dict[str, str]:
    """A desktop's environment, in a home of its own: the package's share/
    in XDG_DATA_DIRS and its bin/ on the PATH, as /usr's are."""
    env = {"HOME": str(home), "XDG_DATA_HOME": str(home / ".local" / "share"),
           "XDG_CONFIG_HOME": str(home / ".config"), "XDG_CACHE_HOME": str(home / ".cache"),
           "LANG": os.environ.get("LANG", "C.UTF-8"), "PATH": "/usr/bin:/bin"}
    if root is not None:
        env["XDG_DATA_DIRS"] = "%s:/usr/share" % (root / "usr" / "share")
        env["PATH"] = "%s:%s" % (root / "usr" / "bin", env["PATH"])
    if standin is not None:
        env["PATH"] = "%s:%s" % (standin, env["PATH"])
    return env


def ask(env: dict[str, str], out: Path, models: list[Path], trace: Path | None = None,
        refuse: list[str] | None = None) -> list[dict]:
    """The factory's answer for each model. [trace]: followed by strace into
    that file. [refuse]: those paths not there for any process (ENOENT),
    strace's doing, and only they traced."""
    command = [sys.executable, str(HERE / "gnome_thumbnail.py"), str(out)] + [str(m) for m in models]
    if refuse:
        named = [part for path in refuse for part in ("-P", path)]
        command = ["strace", "-f", "-qq", "-e", "trace=%file", "-e", "inject=%file:error=ENOENT",
                   "-o", str(trace or os.devnull)] + named + command
    elif trace is not None:
        command = ["strace", "-f", "-qq", "-e", "trace=%file,%process", "-o", str(trace)] + command
    done = subprocess.run(command, env=env, capture_output=True, text=True, timeout=600)
    said = [json.loads(line) for line in done.stdout.splitlines() if line.startswith("{")]
    if len(said) != len(models):
        raise SystemExit("the factory said %d of %d: %s" % (len(said), len(models),
                                                           done.stderr[-2000:]))
    return said


def fastest(first: int, again) -> list[int]:
    """Each ask's milliseconds: [first], then [again]() while every ask so
    far is over MOST_MS, at most AGAIN more; again() is None for no picture."""
    tries = [first]
    while min(tries) > MOST_MS and len(tries) <= AGAIN:
        took = again()
        if took is None:
            break
        tries.append(took)
    return tries


# With no published package to pair it with, a picture this late on a busy
# machine is a thumbnailer that hangs.
HANG_MS = 5000
# Same-moment pairs, as every timing check here is judged under load
# (load_check's start_abba, kinefast's pairs): the package and the last
# published release's .deb asked for the same model at the same moment,
# PAIRS times, and the package judged by the median of its time over the
# published one's. The box's load stretches both alike; a thumbnailer made
# slower does not stretch the published one.
PAIRS = 3
SLOWER = 1.25


def paired(ask_ours, ask_theirs, pairs: int = PAIRS) -> list[tuple[int, int]]:
    """[pairs] asks of each at once, two threads started together: each
    (ours ms, theirs ms); a pair where either drew no picture is left out.
    ask_*(n) -> ms, or None for no picture."""
    import concurrent.futures
    said = []
    with concurrent.futures.ThreadPoolExecutor(2) as pool:
        for n in range(pairs):
            ours, theirs = pool.submit(ask_ours, n), pool.submit(ask_theirs, n)
            if ours.result() is not None and theirs.result() is not None:
                said.append((ours.result(), theirs.result()))
    return said


def in_time(wall_ms: int, load: float, cores: int, pairs: list[tuple[int, int]] | None = None,
            against: str = "") -> tuple[bool, str]:
    """Whether a picture came in time, and what decided it when MOST_MS did
    not. On a machine with more work than cores a wall clock measures the
    queue for a core, and so does CPU time, each core shared: 12-13's nightly
    drew every model in 3.5 to 3.8 s at load 66 on 24 cores, all three tries,
    and desktopback's 0.20.0 in 3.5 to 3.7 s at load 57, at 3.5 to 4.0 s of
    the thumbnailer's own CPU, where an idle machine drew them in 2. MOST_MS
    is a quiet machine's: a person's, or the release workflow's stock Ubuntu.
    There [pairs], the package beside [against] at the same moments, decide:
    at most SLOWER times its time, whatever the load. With none, only a hang
    (HANG_MS) fails it, so a slow thumbnailer passes a busy machine."""
    if wall_ms <= MOST_MS:
        return True, ""
    if load <= cores:
        return False, ""
    if pairs:
        ratios = sorted(ours / max(theirs, 1) for ours, theirs in pairs)
        ratio = ratios[len(ratios) // 2]
        return ratio <= SLOWER, ("; at load %.0f on %d cores judged beside %s asked at the same "
                                 "moments: %s ms against its %s, %.2f times its time (at most %.2f)" % (
                                     load, cores, against or "the published release",
                                     ", ".join(str(o) for o, _ in pairs),
                                     ", ".join(str(t) for _, t in pairs), ratio, SLOWER))
    return wall_ms <= HANG_MS, ("; at load %.0f on %d cores, with no published release to pair "
                                "it with, only a hang fails it (over %d)" % (load, cores, HANG_MS))


def outside_sandbox(trace: Path, root: Path, model: Path, tools: tuple[str, ...] = ()) -> list[str]:
    """Files the thumbnailer's processes found that GNOME's sandbox would not
    have had: from the runner's exec on, in it and every process it made,
    each path a call named and found (not -1) that is neither in SANDBOX,
    nor the package (under [root], which is /usr in an installed copy), nor
    the model, nor the factory's own folder (the sandbox's /tmp), nor
    [tools], this check's own (the preloaded sandbox_view.so)."""
    ours: set[str] = set()
    began = False
    pending: dict[str, str] = {}
    found: set[str] = set()
    for line in trace.read_text(errors="replace").splitlines():
        pid, _, call = line.partition(" ")
        call = call.strip()
        if call.endswith("<unfinished ...>"):
            pending[pid] = call[:-len("<unfinished ...>")]
            continue
        # A call strace split in two ends on a "<... NAME resumed>" line.
        resumed = re.match(r"<\.\.\. (\w+) resumed>", call)
        if resumed:
            call = pending.pop(pid, resumed.group(1) + "(") + call[resumed.end():]
        name = re.match(r"\w*", call).group(0)
        if not began:
            if name == "execve" and " = 0" in call and "brickworks-thumbnailer" in call.split(",")[0]:
                began = True
                ours.add(pid)
            continue
        if name in ("clone", "clone3", "fork", "vfork"):
            child = re.search(r"= (\d+)$", call)
            if pid in ours and child:
                ours.add(child.group(1))
            continue
        if pid not in ours or " = -1 " in call:
            continue
        named = re.search(r'"(/[^"]*)"', call)
        if not named:
            continue
        path = os.path.normpath(named.group(1))
        if path == str(model) or path in tools or path.startswith(str(root / "usr") + "/") \
                or path.startswith("/tmp/gnome-desktop-thumbnailer-"):
            continue
        if any(path.startswith(place) or path == place.rstrip("/") for place in SANDBOX):
            continue
        if path in ("/", "/etc", "/var", "/var/cache", "/tmp"):
            continue
        found.add(path)
    return sorted(found)


def main(argv: list[str]) -> int:
    options = [a for a in argv if a.startswith("--")]
    given = [Path(a) for a in argv if not a.startswith("--")]
    out = next((Path(a.split("=", 1)[1]) for a in options if a.startswith("--out=")), None)
    root_given = next((Path(a.split("=", 1)[1]) for a in options if a.startswith("--root=")), None)
    installed = "--installed" in options
    against = next((Path(a.split("=", 1)[1]).resolve() for a in options
                    if a.startswith("--against=")), None)
    if out is None:
        raise SystemExit(__doc__)
    out = out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    package = given[0] if given and given[0].suffix == ".deb" else None
    image = given[0].resolve() if given and given[0].suffix == ".AppImage" else None
    models = [m.resolve() for m in (given[1:] if package or image else given)] or list(MODELS)
    failures = 0
    facts: dict = {"checks": []}

    def check(ok: bool | None, what: str) -> None:
        nonlocal failures
        say(ok, what)
        facts["checks"].append({"ok": ok, "what": what})
        if ok is False:
            failures += 1

    try:
        import gi  # noqa: F401
        gi.require_version("GnomeDesktop", "4.0")
    except (ImportError, ValueError) as error:
        # A smoke on a machine without it checks nothing and says so; asked
        # for the installed package, as a runner asks, nothing checked fails.
        check(False if installed else None,
              "no GNOME thumbnail factory here (gir1.2-gnomedesktop-4.0): %s" % error)
        return 1 if installed else 0

    work = Path(tempfile.mkdtemp(prefix="thumbnail-check-"))
    try:
        if package is not None:
            root = work / "root"
            ok, said = install(package, root)
            check(ok, "dpkg installs %s into a root of its own" % package.name)
            if not ok:
                print(said[-3000:])
                return 1
        else:
            root = root_given.resolve() if root_given else None
        if root is not None:
            subprocess.run(["update-mime-database", str(root / "usr" / "share" / "mime")],
                           capture_output=True)
            entry = root / "usr" / "share" / "thumbnailers" / (APP_ID + ".thumbnailer")
            check(entry.exists(), "its thumbnailer entry is in /usr/share/thumbnailers")
        standin = None
        built = False
        if installed:
            check(sandbox_works(), "this machine's bubblewrap makes GNOME's sandbox")
        else:
            standin = work / "sandbox"
            standin.mkdir()
            (standin / "bwrap").symlink_to(HERE / "bwrap_standin.py")
            view = work / "sandbox_view.so"
            built = shutil.which("cc") and subprocess.run(
                ["cc", "-shared", "-fPIC", "-O2", "-o", str(view), str(HERE / "sandbox_view.c"),
                 "-ldl"], capture_output=True).returncode == 0
            check(None, "bwrap is the stand-in (tools/release/bwrap_standin.py): GNOME's "
                  "seccomp filter, environment and binds, %s; %s" % (
                      "and only the files the sandbox has (sandbox_view.c)" if built else
                      "but every file of this machine's (no cc to build sandbox_view.c)",
                      "this machine makes no user namespaces"
                      if not sandbox_works() else "the package is not in this machine's /usr"))
        home = work / "home"
        home.mkdir()
        env = factory_env(home, root, standin)
        if standin is not None and built:
            env["BWRAP_STANDIN_VIEW"] = str(view)
            env["BWRAP_STANDIN_ALSO"] = str(root / "usr") if root is not None else ""
        # The published release's .deb beside it, in a root and a home of
        # its own, for the same-moment pairs a busy machine is judged by.
        theirs: dict[str, str] | None = None
        if against is not None and root is not None and image is None:
            theirs_root = work / "against"
            ok, said = install(against, theirs_root)
            if ok:
                subprocess.run(["update-mime-database", str(theirs_root / "usr" / "share" / "mime")],
                               capture_output=True)
                (work / "against-home").mkdir()
                theirs = factory_env(work / "against-home", theirs_root, standin)
                if standin is not None and built:
                    theirs["BWRAP_STANDIN_VIEW"] = str(view)
                    theirs["BWRAP_STANDIN_ALSO"] = str(theirs_root / "usr")
            check(None, "%s beside it, for a busy machine's same-moment pairs: %s" % (
                against.name, "installed in a root of its own" if ok else
                "could not be installed, so only a hang fails a late picture (%s)" % said[-300:]))
        added: set[Path] = set()
        if image is not None:
            ok, said = add_to_menu(image, home)
            entry = home / ".local" / "share" / "thumbnailers" / (APP_ID + ".thumbnailer")
            text = entry.read_text() if entry.exists() else ""
            check(ok and "--thumbnail %i %o %s" in text and str(image) in text,
                  "its Add to apps menu (--install-desktop) writes ~/.local/share/thumbnailers/%s, "
                  "which runs the AppImage's own --thumbnail" % entry.name)
            if not text:
                print(said)
                return 1
            added = set(home.rglob("*"))
        # In a folder of their own, and copied to OUT for the record: GNOME's
        # factory thumbnails nothing in a folder named thumbnails, where an
        # OUT is often put.
        made = work / "models"
        made.mkdir()
        unknown = made / "car with unknown parts.ldr"
        unknown.write_text((ROOT / "models" / "car.ldr").read_text() + UNKNOWN)
        nothing = made / "only unknown parts.ldr"
        nothing.write_text("0 Nothing a library has\n" + UNKNOWN)
        for model in (unknown, nothing):
            shutil.copy2(model, out / model.name)
        if image is not None:
            # GNOME's factory (Files, Nautilus) runs it in its sandbox, which
            # holds /usr and nothing of a home: an AppImage cannot draw there,
            # whatever its entry says (libgnome-desktop's add_bwrap). Said, not
            # judged. Then with no sandbox, as Xfce's tumbler, MATE's Caja and
            # LXQt's PCManFM run a thumbnailer: GNOME's factory without one
            # (it makes none where SNAP_NAME is set), the same %i %o %s.
            sandboxed = ask(env, work / "sandboxed", [models[0]])[0]
            check(None, "%s in GNOME's sandbox: %s" % (models[0].name, "drawn" if sandboxed.get("picture")
                  else "no picture, the AppImage is not in it (%s)" % sandboxed.get("error", "")))
            facts["in_gnome_sandbox"] = sandboxed
            env["SNAP_NAME"] = "brickworks-thumbnail-check"
            check(None, "the rest with no sandbox, as Xfce's tumbler and MATE's Caja run it")
        asked = models + [unknown, nothing]
        said = ask(env, out, asked)
        facts["thumbnails"] = said
        for at, (model, made) in enumerate(zip(asked, said)):
            if model != nothing and model.suffix[1:].lower() in DRAWN and made.get("picture"):
                def again(model: Path = model, folder: Path = work / ("again-%d" % at)) -> int | None:
                    redo = ask(env, folder, [model])[0]
                    return redo["ms"] if redo.get("picture") else None
                made["tries"] = fastest(made["ms"], again)
                made["ms"] = min(made["tries"])
        for model, made in zip(asked, said):
            ext = model.suffix[1:].lower()
            if model == nothing:
                check(not made.get("picture"), "%s: no picture, so the icon stays (%s)"
                      % (model.name, made.get("error", "drawn")))
                continue
            if ext not in DRAWN:
                check(not made["taken"], "a .%s (%s) is not offered to it: its icon stays"
                      % (ext, made["mime"]))
                continue
            size = made.get("size", [0, 0])
            check(made["taken"] and bool(made.get("picture")),
                  "%s (%s): drawn by the factory%s" % (model.name, made["mime"],
                                                       "" if made.get("picture") else
                                                       ", no: %s" % made.get("error")))
            tries = made.get("tries", [made["ms"]])
            load, cores = os.getloadavg()[0], os.cpu_count() or 1
            pairs = None
            if made["ms"] > MOST_MS and load > cores and theirs is not None and image is None:
                folder = work / ("pairs-%s" % model.stem)
                def ours(n: int, model: Path = model, folder: Path = folder) -> int | None:
                    redo = ask(env, folder / ("ours-%d" % n), [model])[0]
                    return redo["ms"] if redo.get("picture") else None
                def published(n: int, model: Path = model, folder: Path = folder) -> int | None:
                    redo = ask(theirs, folder / ("theirs-%d" % n), [model])[0]
                    return redo["ms"] if redo.get("picture") else None
                pairs = paired(ours, published)
                made["pairs"] = pairs
            ok, why = in_time(made["ms"], load, cores, pairs, against.name if against else "")
            if image is not None:
                # The drawing is the .deb's, timed in its smoke; the AppImage
                # adds its mount and squashfs reads, 0.6 to 0.8 s at once
                # beside the same build's .tar.xz at load 51 (deskpolish):
                # said, not judged, so a loaded box fails no release on it.
                ok, why = None, "; the AppImage's own mount and reads in it, said, not judged"
            check(ok, "%s: %d ms from asking to the picture (at most %d)%s%s"
                  % (model.name, made["ms"], MOST_MS, "" if len(tries) == 1 else
                     ", the fastest of %s ms at load %.0f" % (
                         ", ".join(str(t) for t in tries), load), why))
            check(max(size) == LARGE, "%s: %d x %d px" % (model.name, size[0], size[1]))
            check(made.get("filled", 0) > 0.08 and made.get("alpha"),
                  "%s: the model fills %.0f%% of it, on a clear ground"
                  % (model.name, made.get("filled", 0) * 100))
        left = sorted(str(p.relative_to(home)) for p in home.rglob("*") if p not in added
                      and ("godot" in p.name.lower() or "brickworks" in p.name.lower()))
        check(not left, "nothing of the app's in the home: %s" % (", ".join(left) or "none"))
        if "--trace" in options and root is not None and shutil.which("strace"):
            log = out / "trace.txt"
            first = models[0]
            traced = ask(env, work / "traced", [first], log)[0]
            strays = outside_sandbox(log, root, first, (env.get("BWRAP_STANDIN_VIEW", ""),))
            facts["outside_sandbox"] = strays
            if not strays:
                check(True, "the thumbnailer found nothing GNOME's sandbox lacks")
            else:
                # What the C library looked up for itself, past the view
                # (its own count of processors, say): refused too, and the
                # picture made again.
                check(None, "the thumbnailer found %d files GNOME's sandbox lacks, past the view: %s"
                      % (len(strays), ", ".join(strays[:6])))
                again = ask(env, work / "refused", [first], out / "trace_refused.txt", strays)[0]
                same = bool(traced.get("picture")) and bool(again.get("picture")) and \
                    Path(traced["picture"]).read_bytes() == Path(again["picture"]).read_bytes()
                facts["refused_too"] = again
                check(same, "...with those refused too (strace, ENOENT), the same picture, in %d ms"
                      % again["ms"])
        (out / "thumbnails.json").write_text(json.dumps(facts, indent=1) + "\n")
    finally:
        shutil.rmtree(work, ignore_errors=True)
    print("thumbnails: %s" % ("PASS" if failures == 0 else "%d FAILED" % failures))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
