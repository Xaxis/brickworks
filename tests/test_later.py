"""The first screen compiles only what it needs.

Loading a script compiles every class it names, and theirs, before a line of
it runs (GDScriptCache::finish_compiling). main.gd named 147 classes and
nearly all of the app's scripts named each other in one cycle, so a first
visit to the web app compiled all 308 of them, 19.8 MB of tokens, before it
drew anything (webstart, 2026-10-30).

The features the first screen does not need are reached by name through
src/later.gd (Later.PATHS) and loaded the first time something asks for one.
That holds only while nothing the first screen compiles names one of them:
a type, a static, a constant or a .new() of a Later class anywhere in the
first screen's code brings it back, and with it everything it names. This
fails then, and says which script named it and how the start reaches that
script.

It reads the scripts as Godot's compiler does for this purpose
(tools/web/start_closure.py): every class name outside comments and
strings, preloads, and extends by path.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"


# How the scripts are read, and the first screen walked: shared with
# tools/web/pck_split.py, which sends what the first screen does not
# compile with the data pack.
sys.path.insert(0, str(ROOT / "tools" / "web"))
from start_closure import first_screen as _first_screen  # noqa: E402
from start_closure import graph as _graph  # noqa: E402
from start_closure import later as _later  # noqa: E402
from start_closure import scripts as _scripts  # noqa: E402
from start_closure import START_LATER as _START_LATER  # noqa: E402
from start_closure import strip_comments as _strip_comments  # noqa: E402


def test_later_names_each_class_by_its_own_script():
    """A name in Later.PATHS is the class_name of the script it points at."""
    later = _later()
    assert len(later) > 20
    for name, path in later.items():
        file = ROOT / path.removeprefix("res://")
        assert file.exists(), f"Later.PATHS[{name}] is {path}, which is not there"
        assert re.search(rf"^class_name\s+{name}\s*$", file.read_text(), re.M), \
            f"{path} is not class_name {name}"


def test_the_first_screen_names_no_class_it_loads_later():
    """Nothing the start compiles names a class Later loads on first use."""
    classes, deps = _graph()
    later = set(_later().values())
    seeds = _first_screen()
    assert "res://src/main.gd" in seeds
    # Walked from the main scene, stopping at Later's classes: a step into
    # one is a script of the first screen naming it.
    came_from: dict[str, str | None] = {seed: None for seed in seeds}
    queue = list(seeds)
    named_later: list[tuple[str, str]] = []
    while queue:
        at = queue.pop(0)
        for nxt in sorted(deps.get(at, ())):
            if nxt in later:
                named_later.append((at, nxt))
                continue
            if nxt not in came_from:
                came_from[nxt] = at
                queue.append(nxt)
    by_path = {path: name for name, path in classes.items()}
    lines = []
    for at, nxt in named_later:
        chain = [at]
        while came_from[chain[-1]] is not None:
            chain.append(came_from[chain[-1]])
        how = " <- ".join(by_path.get(p, p) for p in chain)
        lines.append(f"{by_path.get(at, at)} names {by_path.get(nxt, nxt)} "
                     f"(start: {how}); reach it with Later.script or Later.make")
    assert not lines, "\n".join(lines)
    # And what the start does compile is the smaller part of the app.
    size = {p: len(t) for p, t in _scripts().items()}
    share = sum(size[p] for p in came_from) / sum(size.values())
    assert share < 0.6, f"the first screen compiles {share:.0%} of the app's scripts"


# How main.gd is read for what the web start asks of Later at once.
_LATER_ASKED = re.compile(r'\bLater\.(?:make|script)\(\s*&?"(\w+)"')
_LAMBDA = re.compile(r"\bfunc\b(?:\s+\w+)?\s*\(")
_AWAIT = re.compile(r"\bawait\b")
# The start's own steps (Main._start_step, and _build_ui, which runs them):
# each gives the loading page a frame and goes on, the late code still not
# waited for (loadcount), so what follows is still the start's call.
_START_STEP = re.compile(r"\bawait\s+(?:self\.)?(?:_start_step|_build_ui)\s*\(")
_OWN_CALL = re.compile(r"(?<![\w.])(?:self\.)?(\w+)\s*\(")
_STRING = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')
_WEB = 'OS.has_feature("web")'


def _functions(text: str) -> dict[str, list[str]]:
    """A script's functions by name, each its body's lines with the comments
    taken out and a line ended by a backslash joined to the next."""
    functions: dict[str, list[str]] = {}
    body: list[str] | None = None
    held = ""
    for line in _strip_comments(text).split("\n"):
        if held:
            line, held = held + " " + line.strip(), ""
        if line.rstrip().endswith("\\"):
            held = line.rstrip()[:-1].rstrip()
            continue
        found = re.match(r"(?:static\s+)?func\s+(\w+)\s*\(", line)
        if found:
            body = functions[found[1]] = []
        elif line.strip() and not line[0].isspace():
            body = None
        elif body is not None and line.strip():
            body.append(line.rstrip())
    return functions


def _from_the_address(text: str) -> set[str]:
    """A script's members a person's plain start leaves empty: declared empty
    ("", 0 or false) and given anything else only from the address
    (_argument, _has_argument). Main._start_needs_code waits for the late code
    whenever the address carries an argument, so what a branch on one of
    these makes comes after that wait (a shared model's viewer, ShareView;
    Build together's invitation, TogetherDialog)."""
    plain = _strip_comments(text)
    found = set()
    for name in re.findall(r'^var (\w+)\s*(?::\s*\w+\s*)?:?=\s*(?:""|0|false)\s*$', plain, re.M):
        given = [said.strip() for said in re.findall(rf"^\s+{name}\s*=\s*(.+)$", plain, re.M)]
        given = [said for said in given if said not in ('""', "0", "false")]
        if given and all("_argument(" in said and not re.search(r"\b(?:if|else|or)\b", _STRING.sub('""', said))
                         for said in given):
            found.add(name)
    return found


def _runs_in_the_call(body: list[str], address: set[str] = frozenset()) -> list[str]:
    """The lines of a function's body that run in the call itself on the web,
    before it returns, at a person's plain start. Not a lambda's body (it runs
    when it is called: Stress's make_fixer makes Strengthen at a person's
    first fix), not a branch the web never takes (`if not
    OS.has_feature("web")`, and the else of `if OS.has_feature("web")`: the
    desktop's Updater, UpdateNotice and UpdateDialog), not one only an
    address takes (`if not M.is_empty()` of an [param address] member, and
    the rest of a function after `if M.is_empty(): return`), and not what
    follows an await in its block (a frame or more on), but for the start's
    own steps (_START_STEP), which wait for nothing but a frame. A call deferred
    (call_deferred("use_controls"), a timer's or a signal's connect) names
    its method and does not call it, so the walk does not follow it."""
    out: list[str] = []
    skip_below = -1
    after_await = -1
    web_if: dict[int, bool] = {}
    asked_by_address = {f"not {name}.is_empty()" for name in address} | set(address)
    left_by_plain = {f"{name}.is_empty()" for name in address} | {f"not {name}" for name in address}
    for n, line in enumerate(body):
        depth = len(line) - len(line.lstrip("\t"))
        if skip_below >= 0:
            if depth > skip_below:
                continue
            skip_below = -1
        if after_await >= 0:
            if depth >= after_await:
                continue
            after_await = -1
        code = line.strip()
        bare = _STRING.sub(lambda m: '"' + " " * (len(m[0]) - 2) + '"', code)
        made_later = _LAMBDA.search(bare)
        if made_later:
            code, bare = code[:made_later.start()], bare[:made_later.start()]
            skip_below = depth
        branch = re.match(r"(if|elif|else)\b\s*(.*?):$", code)
        if branch:
            kind, said = branch[1], branch[2].strip()
            terms = [term.strip() for term in re.split(r"\band\b", said)]
            if kind == "if":
                web_if[depth] = said == _WEB
            if (kind != "if" and web_if.get(depth)) or "not " + _WEB in terms or asked_by_address & set(terms):
                skip_below = depth
            ahead = body[n + 1].strip() if n + 1 < len(body) else ""
            if kind == "if" and ahead.startswith("return") \
                    and left_by_plain & {term.strip() for term in re.split(r"\bor\b", said)}:
                out.append(code)
                break
        if _AWAIT.search(bare) and not _START_STEP.search(bare):
            after_await = depth
        out.append(code)
    return out


def _asked_at_once(text: str, start: str = "_ready") -> tuple[list[tuple[str, list[str]]], dict[str, list[str]]]:
    """Each Later class a script's [param start] asks for by name in the call
    (Later.make or Later.script), with the calls of the script's own that
    reach it; and every function so reached, by the calls that reach it."""
    functions = _functions(text)
    address = _from_the_address(text)
    reached = {start: [start]}
    queue = [start]
    asked: list[tuple[str, list[str]]] = []
    while queue:
        at = queue.pop(0)
        for code in _runs_in_the_call(functions.get(at, []), address):
            for name in _LATER_ASKED.findall(code):
                asked.append((name, reached[at]))
            bare = _STRING.sub('""', code)
            for called in _OWN_CALL.findall(bare):
                if called in functions and called not in reached:
                    reached[called] = [*reached[at], called]
                    queue.append(called)
    return asked, reached


def test_the_start_walk_leaves_out_what_runs_later():
    """What _asked_at_once counts as run in the call, on a script made for it."""
    script = "\n".join([
        "var _viewing: String = \"\"",
        "var _kept: String = \"\"",
        "",
        "func _ready() -> void:",
        "\tif not window.is_node_ready():",
        "\t\tawait window.ready",
        "\t\tLater.make(&\"AfterAwait\")",
        "\t_viewing = _argument(\"--view\")",
        "\t_kept = _argument(\"--keep\") if ok else saved",
        "\tif not _viewing.is_empty():",
        "\t\tLater.make(&\"ViewerOnly\")",
        "\tif not _kept.is_empty():",
        "\t\tLater.make(&\"KeptToo\")",
        "\t_early()",
        "\t_build()",
        "\tawait get_tree().process_frame",
        "\t_later_on()",
        "",
        "func _build() -> void:",
        "\tvar a := Later.make(&\"Now\")",
        "\tpanel.fixer = func() -> RefCounted:",
        "\t\treturn Later.make(&\"InALambda\")",
        "\tthing.done.connect(func() -> void: Later.make(&\"InALine\"))",
        "\tif not OS.has_feature(\"web\"):",
        "\t\tLater.make(&\"DesktopOnly\")",
        "\tif not OS.has_feature(\"web\") and DisplayServer.get_name() != \"headless\" \\",
        "\t\t\tand ok:",
        "\t\tLater.make(&\"DesktopToo\")",
        "\tif OS.has_feature(\"web\"):",
        "\t\tLater.script(&\"WebOnly\")",
        "\telse:",
        "\t\tLater.make(&\"NotWeb\")",
        "\tif _phone():",
        "\t\t_make_phone()",
        "\telse:",
        "\t\tLater.make(&\"EitherWay\")",
        "\tcall_deferred(\"_deferred\")",
        "\tget_tree().create_timer(1.0).timeout.connect(_timed)",
        "\t# Later.make(&\"Commented\")",
        "\tother._deferred()",
        "",
        "func _phone() -> bool:",
        "\treturn true",
        "",
        "func _early() -> void:",
        "\tif _viewing.is_empty() or signed_in:",
        "\t\treturn",
        "\tLater.make(&\"InvitedOnly\")",
        "",
        "func _make_phone() -> void:",
        "\tLater.make(&\"Phone\")",
        "",
        "func _deferred() -> void:",
        "\tLater.make(&\"Deferred\")",
        "",
        "func _timed() -> void:",
        "\tLater.make(&\"Timed\")",
        "",
        "func _later_on() -> void:",
        "\tLater.make(&\"AfterTheFrame\")",
    ])
    asked, reached = _asked_at_once(script)
    assert sorted(name for name, _ in asked) == ["EitherWay", "KeptToo", "Now", "Phone", "WebOnly"], asked
    assert dict(asked)["Phone"] == ["_ready", "_build", "_make_phone"]
    assert set(reached) == {"_ready", "_early", "_build", "_phone", "_make_phone"}, reached
    # What only an address sets: the start waited for the late code first.
    assert _from_the_address(script) == {"_viewing"}


def test_what_the_web_start_makes_at_once_comes_with_the_data_pack():
    """A Later class the web start makes or loads in the call, in Main._ready
    and what it calls before its first frame (_build_ui among them), is in
    start_closure.START_LATER, so its code comes in the data pack the start
    waits for. Left out, it is in the late code (index.code.bin), which a
    person's plain start does not wait for: rel-m500's preview stopped at its
    start on KeepAsk, made in _build_ui ("WebPacks: res://src/ui/keep_ask.gd
    is in the code that comes after the start, and it did not come"), where
    its local runs had won the race for the late code (keepaskstart,
    2026-12-18)."""
    asked, reached = _asked_at_once((SRC / "main.gd").read_text())
    assert "_build_ui" in reached, f"Main._ready's walk never reached _build_ui: {sorted(reached)}"
    # What the start does make, so a walk that stopped short fails here.
    assert {"KeepByName", "PhoneShell", "PartsDock"} <= {name for name, _ in asked}, asked
    missing = sorted({f"{name} (made by {' -> '.join(chain)})" for name, chain in asked
                      if name not in _START_LATER})
    assert not missing, ("the web start makes these before the late code has come; put each in "
                         "tools/web/start_closure.py START_LATER: " + "; ".join(missing))


def test_the_connector_made_with_the_window_names_no_other_later_class():
    """Claude's connector is made as the window is built when the assistant is
    shown (Main._make_connector), so a tab that goes out of view before its
    first frame still switches on and runs its frames out of view. That is
    cheap only while it names none of Later's other classes: CommandSocket,
    the assistant or ViewerTools named there brought all of the assistant's
    code, 4.2 MB, into the start (hidden_boot, 2026-11-01)."""
    classes, deps = _graph()
    later = _later()
    connector = later["ClaudeConnector"]
    seen = {connector}
    queue = [connector]
    while queue:
        for nxt in deps.get(queue.pop(), ()):
            if nxt not in seen:
                seen.add(nxt)
                queue.append(nxt)
    by_path = {path: name for name, path in classes.items()}
    named = sorted(by_path.get(p, p) for p in seen & set(later.values()) if p != connector)
    assert not named, f"ClaudeConnector compiles {', '.join(named)}; reach them with Later.script"


def _body(text: str, signature: str) -> list[str]:
    """The lines of the function at [signature], unindented, to its end."""
    lines = text.split("\n")
    start = next(n for n, line in enumerate(lines) if line.strip().startswith(signature))
    indent = len(lines[start]) - len(lines[start].lstrip("\t"))
    out = [lines[start].strip()]
    for line in lines[start + 1:]:
        if line.strip() and len(line) - len(line.lstrip("\t")) <= indent:
            break
        out.append(line[indent:].rstrip())
    while out and not out[-1]:
        out.pop()
    return out


def _table(text: str, name: str) -> str:
    start = text.index(f"const {name}: Dictionary = {{")
    return text[start:text.index("\n}", start)]


def test_the_cores_nests_are_the_assistants():
    """Nests (src/parts/nests.gd) is the core's copy of the assistant's rule
    for a pane in its frame, so that putting one in by hand does not load
    the assistant: the same table, and the same lines."""
    nests = (SRC / "parts" / "nests.gd").read_text()
    assistant = (SRC / "ai" / "assistant.gd").read_text()
    assert _table(nests, "NESTS") == _table(assistant, "NESTS")
    assert _body(nests, "static func _seated_in(") == _body(assistant, "static func _seated_in(")
    assert _body(nests, "static func turned(") == _body(assistant, "static func turned(")
    assert _body(nests, "static func angles_of(") == _body(assistant, "static func angles_of(")


def test_the_cores_footprint_is_the_assistants():
    """Footprint (src/assembly/footprint.gd) is the core's copy of where the
    assistant says a part's footprint starts, so that opening a model with
    parts off their studs does not load the assistant: the same lines."""
    footprint = (SRC / "assembly" / "footprint.gd").read_text()
    assistant = (SRC / "ai" / "assistant.gd").read_text()
    for signature in ("func _work_out_corner(", "func _figure_part(",
                      "func _footprint_start(", "static func _nearest_line("):
        assert _body(footprint, signature) == _body(assistant, signature), signature
    stud = re.compile(r"^const STUD := .*$", re.M)
    assert stud.search(footprint).group(0) == stud.search(assistant).group(0)


def test_the_bins_count_of_techniques_is_theirs():
    """The parts bin's Techniques tab says how many there are without loading
    them (PartsBin.TECHNIQUES_COUNT): Techniques.all(), what is written less
    what is withdrawn."""
    techniques = (SRC / "ai" / "techniques.gd").read_text()
    written = _body(techniques, "static func written(")
    names = [re.match(r'\t\t\t"name": "([^"]+)"', line)[1] for line in written
             if re.match(r'\t\t\t"name": "', line)]
    withdrawn = re.findall(r'^\t"([^"]+)":', _table(techniques, "WITHDRAWN"), re.M)
    count = len([name for name in names if name not in withdrawn])
    bin_ = (SRC / "ui" / "parts_bin.gd").read_text()
    said = int(re.search(r"^const TECHNIQUES_COUNT := (\d+)$", bin_, re.M)[1])
    assert said == count, (f"there are {count} techniques, and the parts bin says {said}: "
                           f"set PartsBin.TECHNIQUES_COUNT to {count}")


def test_a_features_first_run_names_its_class_and_member():
    """Shell.FIRST_USE says a command's first run first, as a slow one is,
    while its feature is not loaded or made: each class is one Later loads,
    and each member one main.gd makes on first use (its _made)."""
    shell = (SRC / "ui" / "shell.gd").read_text()
    table = shell[shell.index("const FIRST_USE: Dictionary = {"):]
    table = table[:table.index("\n}")]
    rows = re.findall(r'"(\w+)": \[&"(\w+)", "(\w*)"\]', table)
    assert len(rows) >= 15
    later = _later()
    main = (SRC / "main.gd").read_text()
    commands = set(re.findall(r'_add\("(\w+)"', shell))
    for command, name, member in rows:
        assert command in commands, f"FIRST_USE names {command}, which is no command"
        assert name in later, f"FIRST_USE[{command}] is {name}, which Later does not load"
        assert not member or re.search(rf"^var {member}_made\b", main, re.M), \
            f"FIRST_USE[{command}] is {member}, which main.gd does not make on first use"
