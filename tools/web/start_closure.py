"""The scripts the app's first screen compiles, read from its sources.

Loading a script compiles every class it names, and theirs, before a line
of it runs (GDScriptCache::finish_compiling). The first screen is every
script project.godot has the engine load before anything of the app's
runs (the main loop, each autoload, the main scene and the scenes it
holds), and all they name, stopping at the classes Later
loads on first use (src/later.gd, Later.PATHS): what a first visit to the
web app compiles before it draws anything, about 0.37 s a megabyte of
source on the box (webstart2, 2026-11-05).

tests/test_later.py holds the first screen to naming none of Later's
classes; tools/web/pck_split.py keeps only these scripts in the pack the
engine waits for, and sends the rest with the data pack.

It reads the scripts as Godot's compiler does for this purpose: every class
name outside comments and strings, preloads, and extends by path.
"""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent


def strip(text: str) -> str:
    """The script with its comments and strings taken out."""
    text = re.sub(r'"""[\s\S]*?"""', '""', text)
    out = []
    for line in text.split("\n"):
        line = re.sub(r'"(?:\\.|[^"\\])*"', '""', line)
        line = re.sub(r"'(?:\\.|[^'\\])*'", "''", line)
        at = line.find("#")
        if at >= 0:
            line = line[:at]
        out.append(line)
    return "\n".join(out)


# A token as GDScript's tokenizer cuts one, near enough: a string, a number,
# a word, an operator of two characters or a character.
TOKEN = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|\d+\.?\d*(?:e[-+]?\d+)?|\w+'
                   r'|==|!=|<=|>=|->|:=|\*\*|<<|>>|&&|\|\||[-+*/%]=|\S')


def tokens(text: str) -> int:
    """How many tokens a script is, comments not counted: what its compile
    costs goes with these, not with its bytes, and this code's comments are
    a third of them (webstart12, 2026-11-19)."""
    return len(TOKEN.findall(strip(text)))


def scripts(root: Path = ROOT) -> dict[str, str]:
    """Every script of the app by res:// path: src/ and the design system's
    ui/ (its classes are named from src/ like any other); the probes in
    src/dev are not the app's."""
    out = {}
    for top in ("src", "ui"):
        for path in (root / top).rglob("*.gd"):
            rel = path.relative_to(root).as_posix()
            if rel.startswith("src/dev/"):
                continue
            out["res://" + rel] = path.read_text()
    return out


PRELOAD = re.compile(r'preload\(\s*"(res://[^"]+)"\s*\)')


def resource_files(path: str, root: Path = ROOT, seen: set[str] | None = None) -> set[str]:
    """A scene or resource and every file it names (ext_resource), as far as
    they go: what loading it reads (a theme its type, a scene its scripts)."""
    seen = set() if seen is None else seen
    if path in seen:
        return set()
    seen.add(path)
    file = root / path.removeprefix("res://")
    out = {path}
    if path.endswith((".tscn", ".tres")) and file.is_file():
        for named in re.findall(r'^\[ext_resource\b[^\n]*?\bpath="(res://[^"]+)"', file.read_text(), re.M):
            out |= resource_files(named, root, seen)
    return out


def first_reads(root: Path = ROOT) -> set[str]:
    """The files besides scripts that the first screen's scripts preload, and
    all those files name: compiling the script reads them, so each must be in
    the pack the engine waits for. StudioLook's preload of the dark theme
    found no file on the web while the theme was in the data pack
    (simpleshell, 2026-12-06)."""
    texts = scripts(root)
    out: set[str] = set()
    for path in closure(root):
        for loaded in PRELOAD.findall(strip_comments(texts.get(path, ""))):
            if not loaded.endswith(".gd"):
                out |= resource_files(loaded, root)
    return {p for p in out if not p.endswith(".gd")}


def strip_comments(text: str) -> str:
    """The script with its comments taken out, its strings kept (a preload's
    path is a string)."""
    out = []
    for line in text.split("\n"):
        at = -1
        quote = ""
        for i, ch in enumerate(line):
            if quote:
                if ch == quote and line[i - 1] != "\\":
                    quote = ""
            elif ch in "\"'":
                quote = ch
            elif ch == "#":
                at = i
                break
        out.append(line if at < 0 else line[:at])
    return "\n".join(out)


def class_list(texts: dict[str, str]) -> dict[str, str]:
    """The global class list as Godot builds it from these scripts: each
    class_name and the script that declares it."""
    classes = {}
    for path, text in texts.items():
        found = re.search(r"^class_name\s+(\w+)", text, re.M)
        if found:
            classes[found.group(1)] = path
    return classes


def graph(root: Path = ROOT) -> tuple[dict[str, str], dict[str, set[str]]]:
    """Each class's script, and the scripts each script names."""
    texts = scripts(root)
    classes = class_list(texts)
    deps: dict[str, set[str]] = {}
    for path, text in texts.items():
        named = set()
        for word in set(re.findall(r"\b([A-Z]\w*)\b", strip(text))):
            if word in classes and classes[word] != path:
                named.add(classes[word])
        for loaded in re.findall(r'preload\(\s*"(res://[^"]+\.gd)"\s*\)', text):
            if loaded in texts:
                named.add(loaded)
        # A preloaded scene or resource compiles the scripts it holds.
        for loaded in re.findall(r'preload\(\s*"(res://[^"]+\.(?:tscn|tres))"\s*\)', strip_comments(text)):
            named |= {p for p in resource_files(loaded, root) if p in texts}
        base = re.search(r'^extends\s+"(res://[^"]+)"', text, re.M)
        if base and base.group(1) in texts:
            named.add(base.group(1))
        deps[path] = named
    return classes, deps


def later(root: Path = ROOT) -> dict[str, str]:
    """Later.PATHS: class name -> script."""
    text = (root / "src" / "later.gd").read_text()
    table = text[text.index("const PATHS"):]
    table = table[:table.index("\n}")]
    return dict(re.findall(r'&"(\w+)":\s*"(res://[^"]+)"', table))


def project_settings(root: Path = ROOT) -> dict[str, dict[str, str]]:
    """project.godot as section -> key -> value, a string's quotes taken
    off: what the engine reads before it loads a script."""
    out: dict[str, dict[str, str]] = {"": {}}
    section = out[""]
    for line in (root / "project.godot").read_text().splitlines():
        head = re.match(r"^\[([^\]]+)\]\s*$", line)
        if head:
            section = out.setdefault(head.group(1), {})
            continue
        found = re.match(r'^([\w/.]+)=(?:"((?:\\.|[^"\\])*)"|(.*))$', line)
        if found:
            quoted = found.group(2)
            section[found.group(1)] = quoted if quoted is not None else found.group(3)
    return out


def by_uid(ref: str, root: Path = ROOT) -> str:
    """The res:// path a uid:// names: a script's .uid beside it, or the uid
    in a scene's or a resource's header."""
    src = root / "src"
    for file in src.rglob("*.uid"):
        if file.read_text().strip() == ref:
            return "res://" + file.relative_to(root).as_posix().removesuffix(".uid")
    for file in [*src.rglob("*.tscn"), *src.rglob("*.tres")]:
        with file.open() as f:
            if f'uid="{ref}"' in f.readline():
                return "res://" + file.relative_to(root).as_posix()
    raise ValueError(f"project.godot names {ref}, and nothing in src/ has that uid")


def scripts_of(ref: str, root: Path = ROOT, seen: set[str] | None = None) -> set[str]:
    """The scripts loading a script, scene or resource loads: a script is
    itself; a scene or a resource, each script it names and those of the
    scenes and resources it names, as far as they go."""
    path = by_uid(ref, root) if ref.startswith("uid://") else ref
    file = root / path.removeprefix("res://")
    if not path.startswith("res://") or not file.is_file():
        raise ValueError(f"project.godot names {ref}, which is not there")
    if path.endswith(".gd"):
        return {path}
    seen = set() if seen is None else seen
    seen.add(path)
    out: set[str] = set()
    for named in re.findall(r'^\[ext_resource\b[^\n]*?\bpath="(res://[^"]+)"', file.read_text(), re.M):
        if named.endswith(".gd"):
            out.add(named)
        elif named.endswith((".tscn", ".tres")) and named not in seen:
            out |= scripts_of(named, root, seen)
    return out


# The main loops the engine has of its own (run/main_loop_type); any other
# is a script's class_name.
ENGINE_LOOPS = frozenset({"SceneTree", "MainLoop"})

# The line that ends a batch in --order's output (BrickworksLoop.BATCH_END).
BATCH_END = "--"


def first_screen(root: Path = ROOT) -> list[str]:
    """Where the start's compile begins: every script the engine loads
    before anything of the app's runs, read from project.godot's entry
    points: the main loop (run/main_loop_type, a class by name, made first),
    each autoload, and the main scene (run/main_scene) with the scenes it
    holds. An entry point left in the data pack is not there when the engine
    loads it, and the web app never starts: so it went when the main loop
    became a class of our own (BrickworksLoop, 2026-11-07). One it cannot
    place is an error, never a script quietly left out."""
    settings = project_settings(root)
    app = settings.get("application", {})
    if "run/main_scene" not in app:
        raise ValueError("project.godot names no run/main_scene")
    seeds = scripts_of(app["run/main_scene"], root)
    loop = app.get("run/main_loop_type", "SceneTree")
    if loop not in ENGINE_LOOPS:
        classes = class_list(scripts(root))
        if loop not in classes:
            raise ValueError(f"project.godot's main loop is {loop}, and no script of the app is class_name {loop}")
        seeds.add(classes[loop])
    for ref in settings.get("autoload", {}).values():
        seeds |= scripts_of(ref.removeprefix("*"), root)
    return sorted(seeds)


def closure(root: Path = ROOT) -> set[str]:
    """What the first screen compiles: its seeds (first_screen) and every script
    they name, and theirs, but none of Later's (nor what only they name)."""
    _, deps = graph(root)
    stops = set(later(root).values())
    seen = set(first_screen(root))
    queue = list(seen)
    while queue:
        for nxt in deps.get(queue.pop(), ()):
            if nxt not in stops and nxt not in seen:
                seen.add(nxt)
                queue.append(nxt)
    return seen


def outside(root: Path = ROOT) -> set[str]:
    """The app's scripts the first screen does not compile, by res:// path."""
    return set(scripts(root)) - closure(root)


# Later's classes the start loads, or that a first visit can reach in its
# first seconds, and those a worker may ask for: their code, and all it
# names, comes with the data pack, which the start waits for. Every other
# Later class (the assistant, the booklet's makers, Render, prints, Brickify,
# figures, Simulate's tests, the dialogs a menu opens...) and what only they
# name comes after it in index.code.bin, which the start does not wait for
# (speed1, 2026-12-11): 2.7 MB of the data pack's 5.9 (brotli) that a
# stranger's first visit waited for and never ran before the Welcome. Main
# still waits for it when the address opens something (Main._needs_code), and
# Later asks the page for it at once when a class of it is wanted sooner
# (WebPacks.code_now). Measured on the box (load_check --stranger): PartsDock
# or PhoneShell, KeepByName, StudioStart, FirstWelcome, JointMarks and
# SelectBy load before the Welcome; the rest here are its doors (Open a file,
# the first build, a part in hand) and what the first screen or a worker asks
# for at a rarer moment. A class the start makes as it builds the studio
# (Main._build_ui) is here whatever it weighs: KeepAsk (7 KB, naming only the
# first screen's) left out stopped rel-m500's preview at its start, the late
# code not come; ClaudeConnector (with ConnectorGuide, 66 KB) is made there
# for anyone whose assistant is shown, a plain /app that waits for no late
# code (test_later holds every such make to this list, keepaskstart).
START_LATER = (
    "PartsDock", "PhoneShell", "SimpleLayer", "HistoryTimeline", "StudioStart", "FirstWelcome", "FirstPart",
    "KeepByName", "KeepAsk", "ClaudeConnector", "JointMarks", "SelectBy", "RadialRings", "OpenDialog", "HeldSteps",
    "Handles", "DoneNote",
    "FixOffer", "PinPlace", "ChallengeLine", "ChallengeRules", "MinifigData", "ExactCheck", "Booklet", "Linkage",
    "HingeAlign", "Tested", "BuildMode", "Measure", "ConnectTool", "Mirror", "Pattern", "Sections", "SectionsUi",
    "CommandPalette", "UpdateNotice", "Updates",
)

RES_SCRIPT = re.compile(r'"(res://[^"]+\.gd)"')
# Scripts whose script paths are a table, not a load(): Later's own (each
# loaded by Later, which asks for the late code first), DocRebind's fields by
# script, WebPacks' file each pack is told by (asked whether it exists), and
# LookWarm's NOT_WARMED (what it leaves alone; its LOOKS it does load, read
# apart below).
PATH_TABLES = {"res://src/later.gd", "res://src/parts/doc_rebind.gd", "res://src/net/web_packs.gd",
               "res://src/render/look_warm.gd"}


def _named_by_path(path: str, text: str) -> list[str]:
    """The scripts [path] names by path in a string: what a load() of one
    reads, which no class name says."""
    if path == "res://src/render/look_warm.gd":
        table = text[text.find("const LOOKS"):]
        return RES_SCRIPT.findall(table[:table.find("\n}")])
    if path in PATH_TABLES:
        return []
    return RES_SCRIPT.findall(strip_comments(text))


def start_code(root: Path = ROOT) -> set[str]:
    """The scripts outside the first screen that come with the data pack: the
    START_LATER classes and all they name, any script a kept or first-screen
    script loads by its path in a string, and any script a scene or resource
    of the app holds."""
    texts = scripts(root)
    _, deps = graph(root)
    paths = later(root)
    unknown = [name for name in START_LATER if name not in paths]
    if unknown:
        raise ValueError(f"START_LATER names {unknown}, which are not Later classes")
    first = closure(root)
    kept: set[str] = set()
    queue = [paths[name] for name in START_LATER]
    for file in [*root.joinpath("src").rglob("*.tscn"), *root.joinpath("src").rglob("*.tres"),
                 *root.joinpath("ui").rglob("*.tscn"), *root.joinpath("ui").rglob("*.tres")]:
        queue += re.findall(r'path="(res://[^"]+\.gd)"', file.read_text(errors="replace"))
    for path in first:
        queue += _named_by_path(path, texts.get(path, ""))
    while queue:
        path = queue.pop()
        if path in first or path in kept or path not in texts:
            continue
        kept.add(path)
        queue += deps.get(path, ())
        queue += _named_by_path(path, texts[path])
    return kept


def late_code(root: Path = ROOT) -> set[str]:
    """The app's scripts that come after the start (index.code.bin): neither
    the first screen's nor start_code's, and none of the design system's
    (ui/ goes with the data pack whole)."""
    kept = start_code(root)
    return {p for p in outside(root) - kept if not p.startswith("res://ui/")}


def compile_cycles(root: Path = ROOT, engine: bool = False) -> list[list[str]]:
    """The first screen's cycles (scripts that name each other round and
    round compile together whatever is asked first), each after all it
    names, the cycles that name nothing back first. The main scene's script
    and the main loop's are left out, the engine loads those itself, unless
    [param engine]."""
    _, deps = graph(root)
    stops = set(later(root).values())
    seen = closure(root)
    edges = {p: sorted(q for q in deps.get(p, ()) if q in seen and q not in stops) for p in sorted(seen)}
    # Tarjan's, without recursion: each cycle is emitted once every cycle
    # it names has been.
    index: dict[str, int] = {}
    low: dict[str, int] = {}
    on_stack: set[str] = set()
    stack: list[str] = []
    cycles: list[list[str]] = []
    for start in edges:
        if start in index:
            continue
        work = [(start, 0)]
        while work:
            at, i = work.pop()
            if i == 0:
                index[at] = low[at] = len(index)
                stack.append(at)
                on_stack.add(at)
            for j in range(i, len(edges[at])):
                nxt = edges[at][j]
                if nxt not in index:
                    work.append((at, j + 1))
                    work.append((nxt, 0))
                    break
                if nxt in on_stack:
                    low[at] = min(low[at], index[nxt])
            else:
                if low[at] == index[at]:
                    cycle = []
                    while True:
                        top = stack.pop()
                        on_stack.discard(top)
                        cycle.append(top)
                        if top == at:
                            break
                    cycles.append(sorted(cycle))
                if work:
                    parent = work[-1][0]
                    low[parent] = min(low[parent], low[at])
    settings = project_settings(root)
    engine_loads = set(scripts_of(settings.get("application", {}).get("run/main_scene", ""), root))
    loop = settings.get("application", {}).get("run/main_loop_type", "SceneTree")
    if loop not in ENGINE_LOOPS:
        engine_loads.add(class_list(scripts(root))[loop])
    return [cycle for cycle in cycles if engine or not engine_loads & set(cycle)]


def compile_order(root: Path = ROOT) -> list[str]:
    """The first screen in loads of its own, each after all it names: one
    script of each cycle ([compile_cycles]).

    Godot holds the parse of every script one load compiles until that load
    ends, and a script already compiled costs a later load next to nothing.
    Loaded as one, the first screen's 214 scripts peaked at 591 MB on this
    box's desktop build; loaded so, a cycle at a time, at 502 MB, the time the
    same (webstart12, 2026-11-19)."""
    return [cycle[0] for cycle in compile_cycles(root)]


def compile_sizes(root: Path = ROOT) -> list[int]:
    """The tokens each load of [compile_order] compiles: its cycle's, and
    those of the engine's own cycles it is the first to name, which it
    compiles with it (main.gd's is most of the start: its first load is the
    start's largest compile)."""
    texts = scripts(root)
    _, deps = graph(root)
    every = compile_cycles(root, engine=True)
    ordered = compile_cycles(root)
    cycle_of = {path: i for i, cycle in enumerate(every) for path in cycle}
    made: set[int] = set()
    sizes = []
    for cycle in ordered:
        reach = {cycle_of[cycle[0]]}
        queue = list(cycle)
        while queue:
            for nxt in deps.get(queue.pop(), ()):
                at = cycle_of.get(nxt)
                if at is not None and at not in made and at not in reach:
                    reach.add(at)
                    queue.extend(every[at])
        made |= reach
        sizes.append(sum(tokens(texts[path]) for at in reach for path in every[at]))
    return sizes


def compile_batches(root: Path = ROOT) -> list[list[str]]:
    """[compile_order] in batches, each compiled in one load: the loads in
    their order, each batch as many as come to no more tokens than the
    largest load compiles ([compile_sizes]), so that stays the start's
    largest compile.

    A load parses again the classes it names that an earlier load compiled.
    When phonefit cut main.gd's cycle from 134 scripts to 81, the 53 it let
    go each loaded alone after it, and each parsed main's 81 again: the
    first screen's compile took 17.2 s on this box's desktop build where
    pre261's took 13.9 to 17.1 in turn with it, and 1.1 to 3.0 s more on
    WebKit as an iPhone 13 in every pair (phonefit2, 2026-11-29). Batched,
    a batch parses them once."""
    sizes = compile_sizes(root)
    most = max(sizes, default=0)
    batches: list[list[str]] = []
    held = 0
    for path, size in zip(compile_order(root), sizes):
        if not batches or held + size > most:
            batches.append([])
            held = 0
        batches[-1].append(path)
        held += size
    return batches


if __name__ == "__main__":
    import sys
    if sys.argv[1:] == ["--order"]:
        print(f"\n{BATCH_END}\n".join("\n".join(batch) for batch in compile_batches()))
    else:
        sys.exit("usage: start_closure.py --order    the first screen's compile order, a script a line,"
                 f" each batch ended by a line {BATCH_END!r}")
