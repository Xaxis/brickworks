"""tools/brick.py: a picture kept with a relative --png is said by its whole
path, so the one reading the answer can find it.

A builder's wrapper changed folder before calling it, and "[picture: x.png]"
named a file in a folder they were not in (designfric, 2026-11-30).
"""

from __future__ import annotations

import base64
import importlib.util
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "tools/brick.py"
_spec = importlib.util.spec_from_file_location("brick_cli", SCRIPT)
brick_cli = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(brick_cli)

PNG = b"\x89PNG\r\n\x1a\n" + b"picture bytes"


class _App:
    def __init__(self, port: int) -> None:
        self.port = port

    def ask(self, tool: str, arguments: dict) -> dict:
        data = base64.b64encode(PNG).decode()
        return {"ok": True, "content": [
            {"type": "text", "text": "the model from the front"},
            {"type": "image", "data": data},
            {"type": "image", "data": data}]}


def test_relative_png_is_said_whole(tmp_path, capsys, monkeypatch):
    monkeypatch.setattr(brick_cli, "App", _App)
    was = os.getcwd()
    os.chdir(tmp_path)
    try:
        code = brick_cli.main(["brick.py", "view_model", "{}", "--png=front.png"])
    finally:
        os.chdir(was)
    out = capsys.readouterr().out
    assert code == 0
    said = [line[len("[picture: "):-1] for line in out.splitlines()
            if line.startswith("[picture: ")]
    assert said == [str(tmp_path / "front.png"), str(tmp_path / "front-2.png")], out
    for path in said:
        assert Path(path).is_absolute(), out
        assert Path(path).read_bytes() == PNG
