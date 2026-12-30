"""tools/web/engine_profile.py: the web engine is built without what the app never uses (speed2), and
a class it is without, named outright by a shipped script, would stop that script compiling on the web
and the start with it, which only a browser shows (uxfixC's PartsDock, 12-08). So every shipped
script, scene and import is held to the profile here, and the scan is held to what it must find.
"""

from __future__ import annotations

import importlib.util
import json
import os
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "tools/web/engine_profile.py"
_spec = importlib.util.spec_from_file_location("engine_profile", SCRIPT)
profile = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(profile)


def test_no_shipped_file_names_a_class_the_web_engine_is_without():
    assert profile.clashes() == []


def test_a_script_is_read_by_its_code_not_its_comments(tmp_path):
    script = tmp_path / "a.gd"
    script.write_text(
        "## Like a [Path3D], once.\n"
        "var layer := TileMapLayer.new()  # not a Line2D\n"
        "var fbx = ClassDB.instantiate(\"FBXDocument\")\n"
        "var said := \"\"\"a # in a string, then Polygon2D\"\"\"\n",
        encoding="utf-8")
    assert {"TileMapLayer", "FBXDocument", "Polygon2D"} <= profile.names_in(script)
    assert not {"Path3D", "Line2D"} & profile.names_in(script)
    # By string is no compile-time use: a script naming a class only so still compiles without it.
    assert "TileMapLayer" in profile.names_in(script, strings=False)
    assert not {"FBXDocument", "Polygon2D"} & profile.names_in(script, strings=False)


def test_a_scene_and_an_import_are_read_by_their_types(tmp_path):
    scene = tmp_path / "s.tscn"
    scene.write_text('[gd_scene format=3]\n[sub_resource type="CurveTexture" id="1"]\n'
                     '[node name="A" type="GPUParticles3D"]\n', encoding="utf-8")
    assert profile.names_in(scene) == {"CurveTexture", "GPUParticles3D"}


def test_the_check_finds_a_script_naming_an_absent_class(tmp_path, monkeypatch):
    absent = json.loads(profile.PROFILE.read_text(encoding="utf-8"))["absent"]
    assert "TileMap" in absent and "TouchScreenButton" in absent and "NavigationAgent3D" in absent
    (tmp_path / "export_presets.cfg").write_text(
        '[preset.0]\n\nname="Web"\nexclude_filter="tools/*"\n', encoding="utf-8")
    (tmp_path / "src").mkdir()
    (tmp_path / "src/ok.gd").write_text("var b := Button.new()\n", encoding="utf-8")
    (tmp_path / "src/bad.gd").write_text("func f(n: Node) -> bool:\n\treturn n is TouchScreenButton\n",
                                         encoding="utf-8")
    (tmp_path / "tools").mkdir()
    (tmp_path / "tools/dev.gd").write_text("var t := TileMap.new()\n", encoding="utf-8")
    monkeypatch.setattr(profile, "PRESETS", tmp_path / "export_presets.cfg")
    assert profile.clashes(tmp_path) == ["src/bad.gd names TouchScreenButton"]


def test_what_the_app_reaches_on_the_web_is_kept():
    data = json.loads(profile.PROFILE.read_text(encoding="utf-8"))
    absent = set(data["absent"])
    options = data["disabled_build_options"]
    # Brickify reads glTF and FBX and every picture format a mesh file names; Booklet and .io files
    # are ZIPs; the finder and the assistant use RegEx; a person's own light is an .hdr; icons are SVG.
    for module in ("gltf", "fbx", "zip", "regex", "jpg", "webp", "tga", "bmp", "hdr", "svg", "text_server_adv",
                   "freetype", "msdfgen", "gdscript", "mbedtls"):
        assert options.get(f"module_{module}_enabled", True), module
    # The engine's own default font, which the view cube's labels are drawn in, is WOFF2: brotli
    # opens it (off, the labels were boxes).
    assert options.get("brotli", True)
    for name in ("GLTFDocument", "FBXDocument", "ZIPPacker", "RegEx", "DPITexture", "TextServerAdvanced",
                 "MeshInstance3D", "Skeleton3D", "AnimationPlayer", "StandardMaterial3D", "HTTPRequest",
                 "JavaScriptBridge", "AudioStreamPlayer", "AudioStreamWAV", "SubViewport", "GraphEdit"):
        assert name not in absent, name


def test_the_presets_use_the_built_engine():
    presets = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    web = re.search(r'name="Web"\n.*?custom_template/release="([^"]*)"', presets, re.S).group(1)
    nothreads = re.search(r'name="Web \(no threads\)"\n.*?custom_template/release="([^"]*)"', presets, re.S).group(1)
    assert (web, nothreads) == ("res://build/engine/web_release.zip", "res://build/engine/web_nothreads_release.zip")
    builder = (ROOT / "tools/web/engine_template.sh").read_text(encoding="utf-8")
    assert '"$dir/web_release.zip"' in builder and '"$dir/web_nothreads_release.zip"' in builder
    assert "engine_template.sh ensure" in (ROOT / "tools/export.sh").read_text(encoding="utf-8")


def _key(patches: Path) -> str:
    said = subprocess.run(["bash", str(ROOT / "tools/web/engine_template.sh"), "key"], cwd=ROOT, capture_output=True,
                          text=True, timeout=60, env={**os.environ, "BRICKWORKS_ENGINE_PATCHES": str(patches)})
    assert said.returncode == 0, said.stderr
    return said.stdout.strip()


def test_each_engine_patch_is_in_the_recipe_key(tmp_path):
    # A tree with a patch must use only a template built with it (startfast): the key is the patches' too,
    # and a recipe with none keys as it did before there were patches.
    none = tmp_path / "none"
    none.mkdir()
    ours = ROOT / "tools/web/engine/patches"
    assert sorted(p.name for p in ours.glob("*.patch")), "no engine patches"
    assert _key(none) != _key(ours)
    changed = tmp_path / "changed"
    changed.mkdir()
    for p in ours.glob("*.patch"):
        (changed / p.name).write_text(p.read_text(encoding="utf-8") + "\n", encoding="utf-8")
    assert _key(changed) not in (_key(none), _key(ours))


def test_each_engine_patch_applies_to_the_pinned_engine():
    # Against the index of the cached source (the commit as tagged): a build may have its patches in the
    # working tree at this moment. Skipped where the source was never fetched (tools/web/engine_template.sh).
    cache = Path(os.environ.get("BRICKWORKS_ENGINE_CACHE", Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache"))
                                / "brickworks/engine"))
    src = cache / "godot-4.7.2-stable"
    if not (src / ".git").exists():
        return
    for p in sorted((ROOT / "tools/web/engine/patches").glob("*.patch")):
        said = subprocess.run(["git", "-C", str(src), "apply", "--check", "--cached", str(p)], capture_output=True,
                              text=True, timeout=60)
        assert said.returncode == 0, f"{p.name}: {said.stderr}"
