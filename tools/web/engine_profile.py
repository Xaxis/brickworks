#!/usr/bin/env python3
"""The web engine's build profile: what of the engine the web app never uses, left out of its template.

The stock web template carries every engine module and class, 6.89 MB brotli of wasm that every first
visit waits for. tools/web/engine_template.sh builds our own from the pinned engine source with this
profile (Godot's own feature build profile, scons build_profile=): the modules and build options in
MODULES_OFF and OPTIONS_OFF, and every class no file of the web export names.

  python3 tools/web/engine_profile.py --engine=DIR --write
        work the classes out from the engine source at DIR (its class reference and its GDCLASS lines)
        and the files a web export ships, and write tools/web/engine/profile.json
  python3 tools/web/engine_profile.py --check
        every class a shipped script, scene or import names is still in the profile's engine; no
        engine source needed (tests/test_engine_profile.py). Exit 1 naming each one left out.

A class is kept when a shipped file names it (a script's code and strings, not its comments; a scene's
or resource's type; an import's type), when the engine hands one to a script through a method, property
or signal of a kept class whose name a script uses, when it is one of KEEP's families (what the engine
makes itself: input events, windows, fonts, styles, textures, materials, meshes, and what glTF and FBX
make of a person's file), or when it is a kept one's base class. Only scene and resource classes
(Node and Resource below) are left out, as the editor's own "Detect from project" does, and never a
class of a module the web keeps. A class left out is absent from ClassDB on the web: a script naming
it fails to compile there, and only a browser shows it (the start stops). So the check below runs in
the Python suite, and a new use is put back by removing the class from the profile and building the
template again (tools/web/engine_template.sh).
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROFILE = ROOT / "tools/web/engine/profile.json"
PRESETS = ROOT / "export_presets.cfg"

# Modules the web app never reaches, each with why (scons module_<name>_enabled=no).
MODULES_OFF = {
    "camera": "no camera feed is read (CameraServer)",
    "csg": "no CSG shapes",
    "dds": "no .dds picture is read",
    "enet": "no ENet networking (and none on the web)",
    "gridmap": "no GridMap",
    "interactive_music": "no interactive music streams",
    "jsonrpc": "the MCP server is the desktop's, over its own JSON",
    "ktx": "no .ktx picture is read",
    "basis_universal": "no Basis Universal texture (every import is lossless, ktx is off)",
    "mobile_vr": "no XR",
    "mp3": "no MP3 is played (the web's audio is the page's own)",
    "multiplayer": "no high-level multiplayer (Build together is the API's)",
    "noise": "no noise textures",
    "ogg": "no Ogg stream",
    "theora": "no video is played",
    "upnp": "no UPnP",
    "visual_shader": "no visual shaders",
    "vorbis": "no Ogg Vorbis is played",
    "webrtc": "no WebRTC",
    "websocket": "no WebSocketPeer (Build together is the API's)",
    "webxr": "no XR",
}
# Build options off (SConstruct's disable_* and the text server's graphite).
OPTIONS_OFF = {
    "disable_navigation_2d": "no navigation",
    "disable_navigation_3d": "no navigation",
    "disable_physics_2d": "no physics body, shape, ray or area is named",
    "disable_physics_3d": "no physics body, shape, ray or area is named",
    "disable_xr": "no XR",
    "graphite": "no SIL Graphite font (the app's faces are Inter, Liberation Sans and Noto Emoji)",
}
# Kept on purpose, each tried off and seen to break something only a browser shows:
#   brotli: the engine's own default font (ThemeDB.fallback_font, Open Sans) is built in as WOFF2,
#     which only brotli opens; without it the view cube's labels were drawn as empty boxes (speed2).
#   text_server_adv: the app breaks names by grapheme (submodel_file.gd) and matches without
#     accents (strip_diacritics, the finder) through ICU, and Inter's kerning is OpenType (GPOS),
#     which the fallback server does not apply.

# Families the engine makes and hands out itself, whatever the scripts name: the editor's own five
# (EditorBuildProfileManager::_detect_from_project), what a theme, a picture and a mesh are made of, and
# what GLTFDocument and FBXDocument build from a person's file (Brickify reads both on the web).
KEEP = [
    "Font", "InputEvent", "ShaderInclude", "StyleBox", "Window",
    "Texture", "BaseMaterial3D", "ShaderMaterial", "CanvasItemMaterial", "PlaceholderMaterial", "Mesh",
    "Theme", "Environment", "Sky", "CameraAttributes", "World2D", "World3D", "Image", "Animation",
    "AnimationLibrary", "AnimationPlayer", "Skin", "Skeleton3D", "BoneAttachment3D", "ImporterMesh",
    "ImporterMeshInstance3D", "Light3D", "Camera3D", "MeshInstance3D", "Shader", "PackedScene", "Script",
    "AudioStream", "AudioBusLayout", "Translation", "LabelSettings", "Curve", "Gradient", "SpriteFrames",
    "MultiMesh", "Compositor",
    # What the loaders and the engine's own start make by name or hand round.
    "MissingNode", "MissingResource", "InstancePlaceholder", "GDExtension", "X509Certificate",
]
# Kept alone, its own derived classes left out: a Skeleton3D (from a glTF or FBX) runs its modifiers,
# but the app makes none (no inverse kinematics, spring bones or look-at).
KEEP_ONE = ["SkeletonModifier3D"]

IDENT = re.compile(r"\b[A-Za-z_][A-Za-z0-9_]*\b")
TYPE_ATTR = re.compile(r'\btype="([A-Za-z0-9_]+)"')
GDCLASS = re.compile(r"\bGDCLASS\(\s*([A-Za-z0-9_]+)\s*,")


def code_of(source: str, strings: bool = True) -> str:
    """A GDScript's source with its comments taken out, and its strings kept unless not [strings]."""
    out: list[str] = []
    at, end = 0, len(source)
    while at < end:
        c = source[at]
        if c == "#":
            line_end = source.find("\n", at)
            at = end if line_end < 0 else line_end
        elif c in "\"'":
            quote = source[at:at + 3] if source[at:at + 3] in ('"""', "'''") else c
            j = at + len(quote)
            while j < end and source[j:j + len(quote)] != quote:
                j += 2 if source[j] == "\\" else 1
            out.append(source[at:j + len(quote)] if strings else " ")
            at = j + len(quote)
        else:
            out.append(c)
            at += 1
    return "".join(out)


def _excluded() -> list[str]:
    """The Web preset's exclude_filter, as globs from the project's root."""
    text = PRESETS.read_text(encoding="utf-8")
    match = re.search(r'^name="Web"$.*?^exclude_filter="([^"]*)"', text, re.S | re.M)
    return [g.strip() for g in match.group(1).split(",") if g.strip()] if match else []


def shipped_files(root: Path = ROOT) -> list[Path]:
    """The scripts, scenes, resources and imports a web export can carry."""
    globs = _excluded()
    ignored: list[Path] = []
    out: list[Path] = []
    for path in sorted(root.rglob("*")):
        rel = path.relative_to(root).as_posix()
        if any(part.startswith(".") for part in path.relative_to(root).parts):
            continue
        if path.is_dir():
            if (path / ".gdignore").exists():
                ignored.append(path)
            continue
        if path.suffix not in (".gd", ".tscn", ".tres", ".import"):
            continue
        if any(fnmatch.fnmatch(rel, g) for g in globs) or rel.startswith("node_modules/"):
            continue
        if any(path.is_relative_to(d) for d in ignored):
            continue
        out.append(path)
    return out


def _holds(condition: str, defined: set[str]) -> bool:
    """A preprocessor condition of defined()s, !, && and || with [defined] macros; anything else
    (a version test, a platform) counts as true, so its classes count as kept."""
    expr = condition.split("//")[0]
    expr = re.sub(r"defined\s*\(\s*([A-Za-z0-9_]+)\s*\)", lambda m: str(m.group(1) in defined), expr)
    expr = expr.replace("&&", " and ").replace("||", " or ").replace("!", " not ")
    if re.search(r"[A-Za-z_]", re.sub(r"\b(True|False|and|or|not)\b", "", expr)):
        return True
    try:
        return bool(eval(expr, {"__builtins__": {}}, {}))  # noqa: S307 - only True/False/and/or/not left
    except SyntaxError:
        return True


def names_in(path: Path, strings: bool = True) -> set[str]:
    """Every name a file uses: a script's identifiers (comments not; strings too, unless not
    [strings]: a class named only in a string, as ClassDB.instantiate("X") or is_class("X"), is
    wanted where it exists but stops nothing compiling where it does not); a scene's, resource's
    or import's types (a scene naming an absent type does not load)."""
    text = path.read_text(encoding="utf-8", errors="replace")
    if path.suffix == ".gd":
        return set(IDENT.findall(code_of(text, strings)))
    return set(TYPE_ATTR.findall(text))


class Engine:
    """The engine's classes from its source: bases, modules, and what each hands out."""

    def __init__(self, source: Path):
        self.inherits: dict[str, str | None] = {}
        self.module: dict[str, str] = {}
        # class -> [(method or signal name, class it gives)], and the classes its properties hold
        self.hands: dict[str, list[tuple[str, str]]] = {}
        self.holds: dict[str, set[str]] = {}
        docs = [(p, "") for p in (source / "doc/classes").glob("*.xml")]
        docs += [(p, p.parts[-3]) for p in source.glob("modules/*/doc_classes/*.xml")]
        docs += [(p, "platform") for p in source.glob("platform/*/doc_classes/*.xml")]
        for path, module in docs:
            root = ET.parse(path).getroot()
            name = root.get("name")
            self.inherits[name] = root.get("inherits")
            self.module[name] = module
            given: list[tuple[str, str]] = []
            for method in root.iter("method"):
                back = method.find("return")
                if back is not None:
                    given.append((method.get("name"), back.get("type", "")))
            for signal in root.iter("signal"):
                for param in signal.iter("param"):
                    given.append((signal.get("name"), param.get("type", "")))
            self.hands[name] = [(m, t.removesuffix("[]")) for m, t in given]
            # A property is the class's own data, set from a scene as well as a script: always kept.
            self.holds[name] = {m.get("type", "").removesuffix("[]") for m in root.iter("member")}
        # Classes the export templates build: a GDCLASS outside the editor's own folders; and the
        # names each one's own source (its header and the .cpp beside it) uses.
        self.in_templates: set[str] = set()
        self.source_names: dict[str, set[str]] = {}
        for path in source.rglob("*.h"):
            rel = path.relative_to(source).as_posix()
            if rel.startswith(("editor/", "tests/", "thirdparty/")) or "/editor/" in rel:
                continue
            text = path.read_text(encoding="utf-8", errors="replace")
            found = GDCLASS.findall(text)
            if not found:
                continue
            self.in_templates.update(found)
            body = path.with_suffix(".cpp")
            if body.exists():
                text += body.read_text(encoding="utf-8", errors="replace")
            words = set(IDENT.findall(text))
            for name in found:
                self.source_names.setdefault(name, set()).update(words)

    def registered_under(self, source: Path, defined: set[str]) -> set[str]:
        """The classes whose registration a build with [defined] macros skips: a GDREGISTER inside an
        #ifndef/#if that those macros make false, in the core, scene, server and module registers."""
        files = [source / "scene/register_scene_types.cpp", source / "servers/register_server_types.cpp",
                 source / "core/register_core_types.cpp", *sorted(source.glob("modules/*/register_types.cpp"))]
        gone: set[str] = set()
        for path in files:
            stack: list[bool] = []
            for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
                text = line.strip()
                if text.startswith("#ifndef "):
                    stack.append(text.split()[1] not in defined)
                elif text.startswith("#ifdef "):
                    stack.append(text.split()[1] in defined)
                elif text.startswith("#if "):
                    stack.append(_holds(text[4:], defined))
                elif text.startswith("#else"):
                    if stack:
                        stack[-1] = not stack[-1]
                elif text.startswith("#endif"):
                    if stack:
                        stack.pop()
                elif not all(stack):
                    gone.update(re.findall(r"GDREGISTER_[A-Z_]*CLASS\(\s*([A-Za-z0-9_]+)\s*\)", text))
        return gone

    def derived(self, names: set[str]) -> set[str]:
        """[names] and every class that derives from one."""
        return {c for c in self.inherits if any(b in names for b in self.bases(c))} | names

    def bases(self, name: str) -> list[str]:
        out = []
        while name and name in self.inherits:
            out.append(name)
            name = self.inherits[name]
        return out

    def is_a(self, name: str, base: str) -> bool:
        return base in self.bases(name)


def work_out(engine: Engine, files: list[Path]) -> tuple[list[str], dict[str, list[str]]]:
    """The classes to leave out, and for each kept class the files naming it (for the report)."""
    named: dict[str, list[str]] = {}
    words: set[str] = set()
    for path in files:
        for name in names_in(path):
            if name in engine.inherits:
                named.setdefault(name, []).append(path.relative_to(ROOT).as_posix())
            words.add(name)
    keep: set[str] = set(named)
    for family in KEEP:
        keep.update(c for c in engine.inherits if engine.is_a(c, family))
    keep.update(KEEP_ONE)
    # A kept module's classes stay whole, and what their code makes stays with them (GLTFDocument
    # and FBXDocument build a person's file into nodes).
    keep.update(c for c, m in engine.module.items() if m and m != "platform" and m not in MODULES_OFF)
    while True:
        grown = set(keep)
        for name in keep:
            for base in engine.bases(name):
                grown.add(base)
                for member, given in engine.hands.get(base, []):
                    if member in words and given in engine.inherits:
                        grown.add(given)
                grown.update(c for c in engine.holds.get(base, ()) if c in engine.inherits)
                # What a kept class's own C++ makes or hands round (a TextureButton's BitMap, a
                # ColorPicker's ColorPalette, a Viewport's Camera2D): its code stays in the wasm
                # whatever the profile says, so leaving it out of ClassDB saves nothing and only
                # breaks a script or a save that meets one.
                grown.update(c for c in engine.source_names.get(base, ()) if c in engine.inherits)
        grown.update(b for c in list(grown) for b in engine.bases(c))
        if grown == keep:
            break
        keep = grown
    off_modules = set(MODULES_OFF)
    left_out: list[str] = []
    for name in sorted(engine.inherits):
        module = engine.module[name]
        if name in keep or name in ("Node", "Resource") or module == "platform":
            continue
        if module and module not in off_modules:
            continue  # a kept module's classes stay whole
        if module in off_modules:
            continue  # gone with its module
        if name not in engine.in_templates:
            continue
        if not (engine.is_a(name, "Node") or engine.is_a(name, "Resource")):
            continue
        parent = engine.inherits.get(name)
        if parent and parent not in keep:
            continue  # its base is left out, and so it is with it
        left_out.append(name)
    return left_out, named


def write(engine_dir: Path) -> int:
    engine = Engine(engine_dir)
    files = shipped_files()
    left_out, named = work_out(engine, files)
    options: dict[str, bool] = {f"module_{m}_enabled": False for m in sorted(MODULES_OFF)}
    options.update({o: o.startswith("disable_") for o in sorted(OPTIONS_OFF)})
    # Everything the template is without, for --check: the classes left out and what derives from
    # them, each module's own, and what a disable_* option's #ifndef skips registering.
    macros = {o.removeprefix("disable_").upper() + "_DISABLED" for o in OPTIONS_OFF if o.startswith("disable_")}
    gone = engine.derived(set(left_out))
    gone |= engine.derived({c for c, m in engine.module.items() if m in MODULES_OFF})
    gone |= engine.derived(engine.registered_under(engine_dir, macros))
    profile = {
        "type": "build_profile",
        "comment": "Written by tools/web/engine_profile.py --write; the template is tools/web/engine_template.sh's.",
        "disabled_classes": left_out,
        "disabled_build_options": options,
        "absent": sorted(gone),
    }
    clash = [f"{f.relative_to(ROOT).as_posix()} names {n}" for f in files
             for n in sorted(names_in(f, strings=False) & gone)]
    if clash:
        print("engine_profile: a shipped file names a class this profile's options take away (a module off, "
              "or a disable_* option): keep the module or option, or name the class by string "
              "(ClassDB.class_exists / is_class) as src/parts/mesh_file.gd does FBX:")
        for line in clash:
            print("  " + line)
        return 1
    PROFILE.parent.mkdir(parents=True, exist_ok=True)
    PROFILE.write_text(json.dumps(profile, indent=1) + "\n", encoding="utf-8")
    print(f"engine_profile: {len(files)} shipped files name {len(named)} engine classes; "
          f"{len(left_out)} classes left out by the profile, {len(MODULES_OFF)} modules and "
          f"{len(OPTIONS_OFF)} options off, {len(gone)} classes absent in all -> {PROFILE.relative_to(ROOT)}")
    return 0


def clashes(root: Path = ROOT) -> list[str]:
    """Each shipped file's use of a class the web engine is without."""
    gone = set(json.loads(PROFILE.read_text(encoding="utf-8"))["absent"])
    return [f"{path.relative_to(root).as_posix()} names {name}"
            for path in shipped_files(root) for name in sorted(names_in(path, strings=False) & gone)]


def check() -> int:
    bad = clashes()
    if bad:
        print("engine_profile: a shipped file names a class the web engine is without, so its script "
              "would not compile on the web and the start would stop on it. Name it by string "
              "(ClassDB.class_exists / is_class), or take it out of tools/web/engine/profile.json "
              "(--write again) and build the template again (tools/web/engine_template.sh build):")
        for line in bad:
            print("  " + line)
        return 1
    absent = len(json.loads(PROFILE.read_text(encoding="utf-8"))["absent"])
    print(f"engine_profile: no shipped file names any of the {absent} classes the web engine is without")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--engine", type=Path, help="the engine's source (for --write)")
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if args.write:
        if not args.engine:
            parser.error("--write needs --engine=DIR")
        return write(args.engine)
    return check()


if __name__ == "__main__":
    sys.exit(main())
