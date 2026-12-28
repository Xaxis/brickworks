## What the app's LibraryCredit reads of LDraw files, for
## tests/test_library_credit.py to hold to the site's own reading
## (api/share.js checkModel, api/_omr_credit.js):
##
##   godot --headless --path . --script src/dev/library_needs_dump.gd -- --out=FILE MODEL.mpd ...
##
## FILE gets one JSON object: each model's path -> {needs ("<part>/<colour>"
## -> count), inside (its name inside), set_said, file_named}, and under
## "held" each pair of the models given, in order, whether the first holds to
## the second (LibraryCredit.held). A tool for the test, not a check.
extends SceneTree


func _initialize() -> void:
	var out_path: String = ""
	var paths: PackedStringArray = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
		else:
			paths.append(arg)
	var out: Dictionary = {"held": {}}
	var counted: Array = []
	for path: String in paths:
		var text: String = FileAccess.get_file_as_string(path)
		var needs: Dictionary = LibraryCredit.needs(text)
		counted.append(needs)
		var inside: String = LibraryCredit.name_inside(text)
		out[path] = {"needs": needs, "inside": inside, "set_said": LibraryCredit.set_said(inside),
			"file_named": LibraryCredit.file_named(path.get_file())}
	for a: int in paths.size():
		for b: int in paths.size():
			if a != b:
				(out["held"] as Dictionary)["%s|%s" % [paths[a], paths[b]]] = LibraryCredit.held(counted[a], counted[b])
	var file: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	file.close()
	quit(0)
