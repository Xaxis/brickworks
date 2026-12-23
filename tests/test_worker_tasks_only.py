"""Every task the app sets going on the engine's workers goes through WorkerTasks.

A task added to WorkerThreadPool straight and not waited for before the app
quits keeps its GDScript lambda in the pool, which the engine frees after the
scripts: the app aborts as it quits (SIGABRT, exit 134). WorkerTasks waits
for every task still out as the scene tree goes (src/render/worker_tasks.gd,
2026-10-16 and 11-06). Three were added straight since: the booklet's views
on the workers (set going for a booklet that never opened, File > New then
Booklet > Page setup: questions_look aborted at quit on every run), the
studio's start picture and a long challenge's rules, each waited for over
frames, so a quit in between aborted the same way (sheetsibs, 2026-12-22).

A group task waited for on the next lines, with no await between, ends
before anything can quit, and is let be.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOME = "src/render/worker_tasks.gd"


def _app_scripts():
    for path in sorted((ROOT / "src").rglob("*.gd")):
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith("src/dev/") or rel == HOME:
            continue
        yield rel, path.read_text(encoding="utf-8").splitlines()
    for path in sorted((ROOT / "ui").rglob("*.gd")):
        yield path.relative_to(ROOT).as_posix(), path.read_text(encoding="utf-8").splitlines()


def test_no_task_added_straight():
    straight = []
    for rel, lines in _app_scripts():
        for n, line in enumerate(lines, 1):
            if line.lstrip().startswith("#"):
                continue
            if "WorkerThreadPool.add_task(" in line:
                straight.append(f"{rel}:{n}")
    assert not straight, ("WorkerThreadPool.add_task straight (use WorkerTasks.add and "
                          "WorkerTasks.collect): " + ", ".join(straight))


def test_group_tasks_waited_at_once():
    unwaited = []
    for rel, lines in _app_scripts():
        for n, line in enumerate(lines, 1):
            if "WorkerThreadPool.add_group_task(" not in line or line.lstrip().startswith("#"):
                continue
            after = lines[n:n + 4]
            waited = any("wait_for_group_task_completion" in a for a in after)
            awaited = any(re.search(r"\bawait\b", a) for a in after)
            if not waited or awaited:
                unwaited.append(f"{rel}:{n}")
    assert not unwaited, ("a group task not waited for at once (use WorkerTasks.add_group and "
                          "WorkerTasks.collect_group): " + ", ".join(unwaited))


def test_the_check_reads_something():
    # Every app script read, the pool's own home among what is skipped alone.
    names = [rel for rel, _ in _app_scripts()]
    assert len(names) > 200 and HOME not in names
