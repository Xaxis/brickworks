## What a page of the site hands the studio, and which of its tools takes it
## (TabSession.handed_tool and handed_file; searchpages, 2026-12-17).
##
##   godot --headless --path . --script src/dev/handed_tools_probe.gd
##
## A page's drop zone keeps the file and opens /app?handed=<id>&for=<tool>;
## the loader writes it at /handed/<id>/<its name> (src/boot/shell.html), and
## the studio opens it in its tool (Main._open_handed). Here the same folder
## is made under user://, each kind put in it, and the arguments asked:
##   1. a picture for the mosaic, a 3D model of each kind for Brickify, a
##      model for its booklet and for its parts list, each the tool and the file;
##   2. a model with no tool is still the file handed_file opens, and a picture
##      or a 3D model is never one;
##   3. a file not of its tool's kinds, a tool there is none of, an id not of
##      its shape and an id with no folder are none.
extends SceneTree

var _failures: int = 0
var _root: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	_root = ProjectSettings.globalize_path("user://handed_tools_probe/")
	print("1. each tool takes its own kinds")
	_handed("mosaic", "holiday.png", true)
	_handed("mosaic", "portrait.JPG", true)
	_handed("mosaic", "cat.webp", true)
	for kind: String in ["obj", "stl", "gltf", "glb", "ply", "3mf", "vox", "fbx"]:
		_handed("brickify", "bunny." + kind, true)
	for kind: String in ["io", "ldr", "mpd", "lxf"]:
		_handed("steps", "house." + kind, true)
		_handed("parts", "house." + kind, true)

	print("\n2. a model opens as a model; a picture or a 3D model never does")
	var id: String = _put("house.io")
	_check("house.io with no tool: handed_file's, no tool's",
		TabSession.handed_of(TabSession.MODEL_FILES, ["--handed=" + id], _root) == _root + id + "/house.io"
		and TabSession.handed_tool_of(["--handed=" + id], _root).is_empty())
	for name: String in ["holiday.png", "bunny.stl"]:
		id = _put(name)
		_check("%s is no model to open" % name,
			TabSession.handed_of(TabSession.MODEL_FILES, ["--handed=" + id, "--for=mosaic"], _root).is_empty())

	print("\n3. what is none")
	_handed("mosaic", "bunny.stl", false)
	_handed("mosaic", "house.io", false)
	_handed("brickify", "holiday.png", false)
	_handed("steps", "bunny.obj", false)
	_handed("parts", "holiday.png", false)
	_handed("print", "house.io", false)
	_handed("", "house.io", false)
	id = _put("holiday.png")
	_check("an id not of its shape is none",
		TabSession.handed_tool_of(["--handed=../" + id, "--for=mosaic"], _root).is_empty()
		and TabSession.handed_tool_of(["--handed=ab", "--for=mosaic"], _root).is_empty())
	_check("an id with no folder is none",
		TabSession.handed_tool_of(["--handed=Zz0000000000", "--for=mosaic"], _root).is_empty())

	for folder: String in DirAccess.get_directories_at(_root):
		for file: String in DirAccess.get_files_at(_root + folder):
			DirAccess.remove_absolute(_root + folder + "/" + file)
		DirAccess.remove_absolute(_root + folder)
	DirAccess.remove_absolute(_root)
	print("\n%s" % ("handed_tools: every kind went to its tool" if _failures == 0
		else "handed_tools: %d FAIL" % _failures))
	quit(0 if _failures == 0 else 1)


## [param name] handed for [param tool]: taken by it when [param taken], with
## its file's path, else none.
func _handed(tool: String, name: String, taken: bool) -> void:
	var id: String = _put(name)
	var got: Dictionary = TabSession.handed_tool_of(["--handed=" + id, "--for=" + tool], _root)
	if taken:
		_check("%s for %s: %s" % [name, tool, got], got == {"for": tool, "path": _root + id + "/" + name})
	else:
		_check("%s for %s: none" % [name, tool if not tool.is_empty() else "nothing"], got.is_empty())


## A folder of its own under the probe's root with [param name] in it, as the
## loader writes one; its id.
func _put(name: String) -> String:
	var id: String = "probe%07d" % (randi() % 10000000)
	DirAccess.make_dir_recursive_absolute(_root + id)
	var file: FileAccess = FileAccess.open(_root + id + "/" + name, FileAccess.WRITE)
	file.store_string("x")
	file.close()
	return id
