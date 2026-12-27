"""No ticket is taken late: Builder.carry() at the root is reached only before a wait.

Builder.carry() with no intent acting begins one on the model open NOW. Where
work begins (a press, a call's start) that is the model it was asked in;
reached after a wait it is whatever model is open then, a late ticket, and
the work lands in a model a session opened meanwhile. editrev3 F1 (a
session's tool, 2026-12-06) and editrev4 F1 and F2 (a person's question
answered, a person's open read on a worker, 2026-12-07) were each that one
hole by another door: the carry sat one call deeper than the wait, where
test_after_await (a writer on the line after the wait) never looked.

This sweep follows calls. Calls are resolved by receiver (builder, world,
store, bar, shell, ...) to a file, or bare to the caller's own file, as
editrev4's sweep3 did. A function reaches a root carry when the stretch it
runs before its own first wait, outside any entry to an intent (Builder.by,
on, by_wait, on_wait), calls Builder.carry() or Builder.begin(), carries an
intent parameter it was not handed (Builder.carry(by) with by left out), or
calls a function that does. A line after a function's first wait that calls
one, outside an entry, is a late ticket: it fails here until it carries its
intent from its start and hands it in, or is reviewed and listed with why.

A question's answer is not a wait: BwDialog carries the model it is asked
over and dismisses an answer given once that model is no longer open (its
close), so what runs on an answer runs on the model it was asked over.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

FUNC = re.compile(r"^(\s*)(static )?func (\w+)\((.*)")
ENTRIES = re.compile(r"\bBuilder\.(by|on|by_wait|on_wait)\(")
CALL = re.compile(r"(?:(\b\w+)\.|(?<![\w.]))([a-z_]\w*)\(")
AWAIT = re.compile(r"\bawait\b")
ARM = re.compile(r"\s*(elif\b|else\s*:|(?!(if|for|while|match|var|const|return|await|func|static)\b)"
                 r"[^=(]*[^\s=]\s*:\s*$|\"[^\"]*\"\s*,.*:\s*$)")
RETURNS = re.compile(r"\s*(return\b|.*:\s*return\b)")
LAMBDA = re.compile(r"\bfunc\s*\([^)]*\)\s*(->\s*[\w.\[\]]+\s*)?:")
SKIP = {"call", "emit", "connect", "get", "set", "has", "size", "append", "duplicate", "str", "int",
        "float", "is_empty", "keys", "values", "erase", "push_back", "print", "push_error",
        "push_warning", "load", "preload", "range", "is_instance_valid", "func", "max", "min",
        "abs", "bool", "len", "new", "call_deferred", "queue_free", "add_child", "remove_child",
        "bind", "is_valid", "has_method", "get_node", "find", "begins_with", "ends_with", "format"}
# Receivers named by what they hold: the file a call on them goes to.
RECEIVERS = {
    "builder": "src/assembly/builder.gd", "Builder": "src/assembly/builder.gd",
    "world": "src/render/brick_world.gd", "BrickWorld": "src/render/brick_world.gd",
    "store": "src/parts/model_store.gd", "models": "src/parts/model_store.gd",
    "ModelStore": "src/parts/model_store.gd",
    "main": "src/main.gd", "app": "src/main.gd",
    "assistant": "src/ai/assistant.gd", "Assistant": "src/ai/assistant.gd",
    "tools": "src/net/app_tools.gd", "socket": "src/net/command_socket.gd",
    "shell": "src/ui/shell.gd", "verbs": "src/ui/edit_verbs.gd", "edit_verbs": "src/ui/edit_verbs.gd",
    "bar": "src/ui/model_bar.gd", "model_bar": "src/ui/model_bar.gd",
    "together": "src/net/together.gd", "Together": "src/net/together.gd",
    "FigureTool": "src/minifig/figure_tool.gd", "floor": "src/render/floor_layer.gd",
    "FloorLayer": "src/render/floor_layer.gd", "ClaudeStep": "src/ai/claude_step.gd",
    "steps_bar": "src/ui/steps_bar.gd",
}
# What a question is held in: its answer awaited is no wait (see the module's words).
QUESTION_TYPES = r"(BwDialog|BwSheet|NameQuestion)"
QUESTION_ASKS = re.compile(r"\bawait\s+(?:(\w+)\.)?(ask|ask_in_dialog|answered|confirm)\b")

# file:function -> why its late call is safe. Each read by hand; a new one needs the same.
REVIEWED: dict[str, str] = {
    "src/main.gd:_ready": "the app's start: its opens (the link, the file given, the restore, the "
    "library, Together's rejoin, the first model) run before the command socket listens "
    "(_open_commands, after them), so nothing else can have opened a model; --ask's run begins "
    "where it is asked, as a press of Send does",
    "src/main.gd:_build_ui": "the app's start, part of _ready: its waits are the start's own steps "
    "(Main._start_step, a frame for the loading page, loadcount), before any model is opened and before "
    "the command socket listens; _on_account_changed at its end carries only on the way from signed in "
    "to signed out (_was_signed_in, false at the start)",
    "src/main.gd:_open_saved": "Welcome back's Continue (StudioStart.open_saved) and the village's way back "
    "(village_back, villagedoor): the file asked for is opened over the model shown only once that model's own "
    "open has landed and the person has said yes to replacing it (ModelBar.ask_to_replace), as File › Open "
    "opens; it is the lambda _studio_start_now handed StudioStart before villagedoor, named so both use it, "
    "which the sweep did not read inside the lambda",
}


def _indent(line: str) -> int:
    return len(line) - len(line.lstrip("\t "))


def _code(line: str) -> str:
    """The line without its comment: the first # outside a string."""
    quote = ""
    k = 0
    while k < len(line):
        ch = line[k]
        if quote:
            if ch == "\\":
                k += 1
            elif ch == quote:
                quote = ""
        elif ch in "\"'":
            quote = ch
        elif ch == "#":
            return line[:k]
        k += 1
    return line


class Function:
    def __init__(self, rel: str, name: str, start: int, end: int, params: list[str]):
        self.rel, self.name, self.start, self.end, self.params = rel, name, start, end, params

    @property
    def key(self) -> tuple[str, str]:
        return self.rel, self.name


def _params(signature: str) -> list[str]:
    inside = signature.split(")")[0]
    names = []
    for part in inside.split(","):
        found = re.match(r"\s*(\w+)", part)
        if found:
            names.append(found.group(1))
    return names


def _functions(rel: str, lines: list[str]) -> list[Function]:
    starts = []
    for n, line in enumerate(lines):
        found = FUNC.match(line)
        if found:
            starts.append((n, _indent(line), found.group(3), found.group(4)))
    out = []
    for n, depth, name, rest in starts:
        end = len(lines)
        for m in range(n + 1, len(lines)):
            text = lines[m]
            if text.strip() and not text.lstrip().startswith("#") and _indent(text) <= depth:
                end = m
                break
        signature = rest
        k = n
        while ")" not in signature and k + 1 < end:
            k += 1
            signature += lines[k]
        out.append(Function(rel, name, n, end, _params(signature)))
    return out


def _questions(lines: list[str]) -> set[str]:
    """The names a file keeps a question in."""
    held = set()
    for line in lines:
        code = _code(line)
        for found in re.finditer(r"\b(\w+)\s*:\s*%s\b" % QUESTION_TYPES, code):
            held.add(found.group(1))
        for found in re.finditer(r"\b(\w+)\s*:?=\s*(BwDialog\.(create|panel)|NameQuestion\.(new|for_saved_models))\(",
                                 code):
            held.add(found.group(1))
    return held


def _is_question_wait(code: str, held: set[str], content: bool) -> bool:
    found = QUESTION_ASKS.search(code)
    if not found:
        return False
    receiver, verb = found.group(1), found.group(2)
    if receiver is None:
        return verb == "ask_in_dialog" and content
    if receiver == "BwDialog":
        return verb == "confirm"
    return receiver in held or verb == "ask_in_dialog"


def _args(text: str, opened: int) -> list[str]:
    """The arguments of the call whose ( is at [opened], split at the top level."""
    depth, out, part, quote = 0, [], "", ""
    for ch in text[opened + 1:]:
        if quote:
            part += ch
            if ch == quote:
                quote = ""
            continue
        if ch in "\"'":
            quote = ch
            part += ch
            continue
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            if depth == 0:
                break
            depth -= 1
        if ch == "," and depth == 0:
            out.append(part)
            part = ""
            continue
        part += ch
    if part.strip():
        out.append(part)
    return [a.strip() for a in out]


class Sweep:
    def __init__(self, root: Path = ROOT):
        self.lines: dict[str, list[str]] = {}
        self.funcs: dict[tuple[str, str], Function] = {}
        self.held: dict[str, set[str]] = {}
        self.content: dict[str, bool] = {}
        for top in ("src", "ui"):
            for path in sorted((root / top).rglob("*.gd")):
                rel = path.relative_to(root).as_posix()
                if rel.startswith("src/dev/"):
                    continue
                lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
                self.lines[rel] = lines
                self.held[rel] = _questions(lines)
                self.content[rel] = any(re.match(r"extends DialogContent\b", line) for line in lines)
                for fn in _functions(rel, lines):
                    # A name met twice in a file (inner classes): the first.
                    self.funcs.setdefault(fn.key, fn)
        # Whether each reaches a root carry before its first wait: always (True), or only
        # when called without the intent parameter at this index (an int).
        self.reaches: dict[tuple[str, str], object] = {
            ("src/assembly/builder.gd", "begin"): True,
            ("src/assembly/builder.gd", "carry"): 0,
        }
        # What each calls before its first wait, read once.
        self._before: dict[tuple[str, str], list] = {}
        self._spread()

    def _joined(self, rel: str, n: int, end: int) -> str:
        """Line n with the lines its open brackets run on to."""
        text = _code(self.lines[rel][n])
        k = n
        while text.count("(") > text.count(")") and k + 1 < end:
            k += 1
            text += " " + _code(self.lines[rel][k]).strip()
        return text

    def _calls(self, rel: str, text: str):
        """(callee key, its arguments) of each call on [text] that resolves."""
        for found in CALL.finditer(text):
            receiver, name = found.group(1), found.group(2)
            if name in SKIP:
                continue
            if receiver is None or receiver == "self":
                key = (rel, name)
            elif receiver.lstrip("_") in RECEIVERS:
                key = (RECEIVERS[receiver.lstrip("_")], name)
            else:
                continue
            if key in self.funcs or key in self.reaches:
                yield key, _args(text, found.end() - 1)

    def late(self, callee: tuple[str, str], args: list[str]) -> bool:
        """Whether a call of [callee] with [args] reaches a root carry."""
        how = self.reaches.get(callee)
        if how is True:
            return True
        if isinstance(how, int) and not isinstance(how, bool):
            return len(args) <= how or args[how] in ("null", "")
        return False

    def _stretches(self, fn: Function):
        """(line, code, after_wait) of each line of [fn] outside an entry to an intent."""
        lines = self.lines[fn.rel]
        held, content = self.held[fn.rel], self.content[fn.rel]
        # The indent of the block a wait was met in: the lines after it there, and once the
        # block is left, the lines after the statement it is in, run after it. A sibling arm
        # (elif, else, a match's next pattern) does not.
        wait_at = None
        arm_at = None
        entered = -1
        lambda_at = -1
        n = fn.start + 1
        while n < fn.end:
            text = lines[n]
            code = _code(text)
            if not code.strip():
                n += 1
                continue
            depth = _indent(text)
            # What an entry runs is its intent's; a lambda's body runs when it is called, not
            # here: neither its waits nor its calls are this function's.
            if entered >= 0 and depth > entered:
                n += 1
                continue
            entered = -1
            if lambda_at >= 0 and depth > lambda_at:
                n += 1
                continue
            lambda_at = -1
            if wait_at is not None:
                if arm_at is not None:
                    if depth <= arm_at and not ARM.match(code):
                        arm_at = None
                        wait_at = depth
                    elif depth <= arm_at:
                        arm_at = depth
                elif depth < wait_at:
                    if ARM.match(code):
                        arm_at = depth
                    else:
                        wait_at = depth
            waited = wait_at is not None and arm_at is None
            joined = self._joined(fn.rel, n, fn.end)
            inline = LAMBDA.search(joined)
            if inline:
                joined = joined[:inline.start()]
                if LAMBDA.search(code) and code[LAMBDA.search(code).end():].strip() == "":
                    lambda_at = depth
            if ENTRIES.search(code):
                entered = depth
            else:
                yield n, joined, waited
            if waited and depth == wait_at and re.match(r"\s*return\b", code):
                # The path that waited returns here: what follows the block is not after it.
                wait_at = None
            elif waited and re.match(r"\s*if not \w+\.admitted\(\)\s*:", code):
                # Its intent asked again once it has waited (Builder.Intent.admitted), refused
                # if its model has gone: what runs on, to the next wait, is on that model.
                wait_at = None
            # A wait that returns ends its path: a match's next branch is not after it.
            elif AWAIT.search(joined) and not _is_question_wait(joined, held, content) \
                    and not RETURNS.match(joined) and not waited:
                wait_at = depth
                arm_at = None
            n += 1

    def _how(self, fn: Function) -> object:
        """Whether [fn] reaches a root carry before its first wait: True always, the index of
        the intent parameter it carries when it may be handed none, or None."""
        handed = None
        if fn.key not in self._before:
            self._before[fn.key] = [found for _n, text, waited in self._stretches(fn) if not waited
                                    for found in self._calls(fn.rel, text)]
        for callee, args in self._before[fn.key]:
            how = self.reaches.get(callee)
            first = re.match(r"(\w+)", args[how]) if isinstance(how, int) and not isinstance(how, bool) \
                and len(args) > how else None
            if first and first.group(1) in fn.params:
                # Hands on the intent it was handed: late only when it was handed none.
                if handed is None:
                    handed = fn.params.index(first.group(1))
                continue
            if self.late(callee, args):
                return True
        return handed

    def _spread(self) -> None:
        changed = True
        while changed:
            changed = False
            for key, fn in self.funcs.items():
                if key[0] == "src/assembly/builder.gd" and key[1] in ("carry", "begin"):
                    continue
                how = self._how(fn)
                if how is not None and self.reaches.get(key) != how:
                    self.reaches[key] = how
                    changed = True

    def hits(self) -> dict[str, list[tuple[int, str]]]:
        out: dict[str, list[tuple[int, str]]] = {}
        for key, fn in self.funcs.items():
            for n, text, waited in self._stretches(fn):
                if not waited:
                    continue
                for callee, args in self._calls(fn.rel, text):
                    if self.late(callee, args):
                        out.setdefault("%s:%s" % key, []).append((n + 1, "%s:%s" % callee))
        return out


_SWEPT: list[Sweep] = []


def swept() -> Sweep:
    """The sweep of this tree, made once for the tests here."""
    if not _SWEPT:
        _SWEPT.append(Sweep())
    return _SWEPT[0]


def test_no_ticket_is_taken_after_a_wait() -> None:
    hits = swept().hits()
    new = {key: at for key, at in hits.items() if key not in REVIEWED}
    assert not new, ("%d functions reach Builder.carry() at the root after a wait, a ticket on whatever "
                     "model is open then (carry from the start, hand the intent in): %s" % (len(new), "; ".join(
                         "%s %s" % (key, at[:3]) for key, at in sorted(new.items())[:12])))


def test_every_reviewed_late_call_is_still_one() -> None:
    hits = swept().hits()
    gone = sorted(key for key in REVIEWED if key not in hits)
    assert not gone, "listed as reviewed but no longer reaching a root carry late (take them off): %s" % gone


def test_the_sweep_follows_calls() -> None:
    """The holes editrev4 found, as the sweep must see them: a carry one call deeper than the wait."""
    sweep = swept()
    assert sweep.late(("src/assembly/builder.gd", "carry"), [])
    assert not sweep.late(("src/assembly/builder.gd", "carry"), ["by"])
    assert sweep.reaches.get(("src/ui/model_bar.gd", "open_text_with_progress")) is True, \
        "open_text_with_progress carries at its start: a caller after a wait must enter its intent"
    assert ("src/parts/model_store.gd", "open_text_fetched") not in sweep.reaches or \
        sweep.reaches[("src/parts/model_store.gd", "open_text_fetched")] is not True, \
        "open_text_fetched takes its opener's intent, never one of its own"


def test_a_carry_one_call_past_a_wait_is_found(tmp_path: Path) -> None:
    """editrev4 F2's shape in a tree of its own: the opener waits, then calls what carries."""
    (tmp_path / "src/assembly").mkdir(parents=True)
    (tmp_path / "ui").mkdir()
    (tmp_path / "src/assembly/builder.gd").write_text(
        "static func carry(given = null):\n\treturn given\n\n\nstatic func begin(actor):\n\treturn carry()\n")
    (tmp_path / "src/opener.gd").write_text(
        "func opens(text):\n\tvar by = Builder.carry()\n\treturn by\n\n\n"
        "func handed(text, by = null):\n\tby = Builder.carry(by)\n\treturn by\n\n\n"
        "func late(text):\n\tawait read(text)\n\topens(text)\n\n\n"
        "func late_unhanded(text):\n\tawait read(text)\n\thanded(text)\n\n\n"
        "func carried(text):\n\tvar by = Builder.carry()\n\tawait read(text)\n\thanded(text, by)\n"
        "\tawait Builder.on_wait(by, opens.bind(text))\n\n\n"
        "func asked(dialog: BwDialog):\n\tif await dialog.ask() == 1:\n\t\topens(\"\")\n\n\n"
        "func checked(text):\n\tvar by = Builder.carry()\n\tawait read(text)\n"
        "\tif not by.admitted():\n\t\treturn\n\topens(text)\n\n\n"
        "func read(text):\n\tawait text\n")
    hits = Sweep(tmp_path).hits()
    assert sorted(hits) == ["src/opener.gd:late", "src/opener.gd:late_unhanded"], hits


if __name__ == "__main__":
    sweep = Sweep()
    print("reach a root carry: %d" % len(sweep.reaches))
    for key, at in sorted(sweep.hits().items()):
        print(key, ("REVIEWED " if key in REVIEWED else "") + str(at))
