## filename (APP_UX15 F1): a model opened from a file goes by that file's name,
## without its extension, and a file given back says no name of the app's.
## Before: two OMR files whose title lines both say "0 main" opened as "main"
## and "main 2", were exported as main.mpd and main 2.mpd, and the second, never
## edited, came back with "0 !BRICKWORKS TITLE main 2" as its third line (the
## studio kept it by a name, KeepByName, and numbered that name).
##
## Each file is opened as the web's File › Open › From a file opens one
## (ModelBar._open_file_text, bound to no file), and kept by a name as a pause
## keeps it (KeepByName.look).
##   shuttle  10179-1.mpd then 10283-1.mpd, each in a tab: the strip reads
##            "10179-1" and "10283-1"; each one's name (the field, Share's and
##            Save as's) is the file's; Export › LDraw model offers 10179-1.mpd
##            and 10283-1.mpd and writes each byte for byte as it was.
##   seven    every other model file the round reads: opened, exported
##            unedited, byte for byte, under the file's name.
##   rename   car.ldr renamed by the person: its export is named and titled so,
##            and opened again from that export it is called so.
##   clash    10179-1.mpd opened a second time: the tab alone tells the two
##            apart, its model's name the file's, never kept under a number.
##   reload   the same tabs brought back by a second run on the same session
##            (Main.restore_tabs): each called as before, and each file's export
##            still byte for byte (the work then comes from its autosave).
## --filename-files=DIR: where the files are (vendor/omr/files and models/car.ldr
## when not given); --filename-out=DIR: where the exports go, for tripdiff.py.
##
##   tools/probe.sh filename_probe
##   godot --headless --path . --script src/dev/filename_probe.gd -- [--filename-files=DIR] [--filename-out=DIR]
extends "res://src/dev/doctabs_probe.gd"

const FILES := "res://vendor/omr/files/"
const CAR := "res://models/car.ldr"
const WANT := "user://filename_want.json"
const NEW_NAME := "Red racer"

var _files: String = ""
var _out: String = ""
## Exported name -> the file it is the export of, for the second run.
var _exported: Dictionary = {}


func _initialize() -> void:
	_cases = PackedStringArray(["shuttle", "seven", "rename", "clash", "reload"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--filename-files="):
			_files = arg.trim_prefix("--filename-files=")
		elif arg.begins_with("--filename-out="):
			_out = arg.trim_prefix("--filename-out=")
		elif arg.begins_with("--filename-cases="):
			_cases = arg.trim_prefix("--filename-cases=").split(",", false)
	if _out.is_empty():
		_out = OS.get_user_data_dir().path_join("filename probe out")
	super._initialize()


func _store() -> ModelStore:
	return _main.get("_store")


## The model files the round reads: --filename-files's, else the OMR's and the car.
func _all_files() -> PackedStringArray:
	var out := PackedStringArray()
	var folder: String = _files if not _files.is_empty() else FILES
	for name: String in DirAccess.get_files_at(folder):
		if name.get_extension().to_lower() in ["ldr", "mpd"]:
			out.append(folder.path_join(name))
	if _files.is_empty():
		out = PackedStringArray(Array(out).filter(func(path: String) -> bool:
			return path.get_file() in ["10179-1.mpd", "10283-1.mpd", "5540-1_Plane.mpd", "8063-1.mpd"]))
		out.append(CAR)
	return out


func _file_named(name: String) -> String:
	for path: String in _all_files():
		if path.get_file() == name:
			return path
	return ""


## [param path] opened as the web's From a file opens it: read as the picker
## reads it, in a tab of its own beside somebody's work, bound to no file.
func _open_as_web(path: String) -> void:
	var made: Dictionary = ModelFilePicker.read(FileAccess.get_file_as_bytes(path), path.get_file(),
		_store().library)
	await _bar.call("_open_file_text", str(made["text"]), path.get_file(), str(made["note"]))
	await _settled()


## KeepByName's look as the window is left: the model kept by a name now.
func _keep_now() -> void:
	_main.set("keep_for_probe", true)
	await (_main.get("_keep_by_name") as Node).call("look", true)
	await _settled()


## The model shown exported as File › Export › LDraw model writes it into
## [param folder] (ModelBar.export_now, the desktop's own folder in place of
## the web's download): the name it offered and the file written.
func _export_into(folder: String) -> Array:
	DirAccess.make_dir_recursive_absolute(folder)
	var offered: String = SubmodelFile.named(_bar.model_name(), _bar.ldraw_extension())
	var path: String = folder.path_join(offered)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var said: String = await _bar.export_now(folder)
	print("        export: %s" % said)
	return [offered, path]


## Whether the file at [param path] is the file at [param original] byte for
## byte; what differs said when not.
func _same(path: String, original: String, what: String) -> bool:
	var got: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var was: PackedByteArray = FileAccess.get_file_as_bytes(original)
	if got == was:
		return true
	var lines: PackedStringArray = got.get_string_from_utf8().split("\n")
	var before: PackedStringArray = was.get_string_from_utf8().split("\n")
	var added := PackedStringArray()
	for line: String in lines:
		if not before.has(line):
			added.append(line.strip_edges())
	print("        %s: %d bytes, was %d; %d lines, was %d; lines not in the file: %s" % [what, got.size(),
		was.size(), lines.size(), before.size(), added.slice(0, 5)])
	return false


## The file at [param path] opened, kept, exported: called by its file's name
## everywhere it is named, its export byte for byte.
func _round(path: String) -> void:
	var stem: String = path.get_file().get_basename()
	await _open_as_web(path)
	await _keep_now()
	var store: ModelStore = _store()
	var tab: String = str(_main.call("_title_of", _docs.active()))
	_check("%s: its tab \"%s\", its name (the field's, Share's, Save as's) \"%s\", the model's \"%s\""
		% [path.get_file(), tab, _bar.model_name(), store.title],
		tab == stem and _bar.model_name() == stem and store.title == stem)
	var made: Array = await _export_into(_out)
	var offered: String = made[0]
	_check("...Export › LDraw model offers \"%s\"" % offered, offered.get_basename() == stem)
	_check("...and writes it byte for byte, nothing of the app's in it",
		FileAccess.file_exists(made[1]) and _same(made[1], path, path.get_file()))
	_exported[offered] = ProjectSettings.globalize_path(path)


func _case_shuttle() -> void:
	for name: String in ["10179-1.mpd", "10283-1.mpd"]:
		var path: String = _file_named(name)
		_check("%s is here to open (%s)" % [name, path], not path.is_empty())
		if not path.is_empty():
			await _round(path)
	var titles: PackedStringArray = _titles()
	_check("one strip reads \"10179-1\" and \"10283-1\" (%s)" % ", ".join(titles),
		titles.has("10179-1") and titles.has("10283-1"))
	await _picture("shuttle")


func _case_seven() -> void:
	for path: String in _all_files():
		if path.get_file() in ["10179-1.mpd", "10283-1.mpd"]:
			continue
		await _round(path)


func _case_rename() -> void:
	var path: String = _file_named("car.ldr")
	await _open_as_web(path)
	var store: ModelStore = _store()
	_bar.call("_call_model", store, NEW_NAME)
	await _frames(3)
	var made: Array = await _export_into(_out.path_join("renamed"))
	var text: String = FileAccess.get_file_as_string(made[1])
	_check("car.ldr renamed \"%s\": Export offers \"%s\", which says the name (%s)" % [NEW_NAME, made[0],
		ModelStore.title_in(text, "")], str(made[0]).get_basename() == NEW_NAME
		and ModelStore.title_in(text, "") == NEW_NAME)
	_check("...its title line as the file wrote it (%s)" % text.get_slice("\n", 0).strip_edges(),
		text.get_slice("\n", 0) == FileAccess.get_file_as_string(path).get_slice("\n", 0))
	await _open_as_web(made[1])
	_check("...that export opened again: called \"%s\"" % _store().title, _store().title == NEW_NAME)
	# And renamed so in the tab the second run brings back.
	await _open_as_web(path)
	_bar.call("_call_model", _store(), NEW_NAME + " too")
	await _frames(3)


func _case_clash() -> void:
	var path: String = _file_named("10179-1.mpd")
	await _open_as_web(path)
	await _keep_now()
	var tab: String = str(_main.call("_title_of", _docs.active()))
	_check("10179-1.mpd opened again: its tab \"%s\" told apart from the first, its model \"%s\" with no file of its own"
		% [tab, _store().title], tab != "10179-1" and tab.begins_with("10179-1") and _store().title == "10179-1"
		and not _store().has_own_file())
	var made: Array = await _export_into(_out.path_join("again"))
	_check("...exported as \"%s\", byte for byte" % made[0], str(made[0]) == "10179-1.mpd"
		and _same(made[1], path, "10179-1.mpd again"))
	# Its own tab gone: the second run brings back the first's.
	var again: DocView = _docs.active()
	_bar.tabs.pick(0)
	await _settled()
	_docs.remove(again)
	await _settled()


func _case_reload() -> void:
	var want: Array = []
	for view: DocView in _docs.views:
		want.append({"title": str(_main.call("_title_of", view)), "name": view.doc.store.title})
	for doc: ModelDocument in _docs.docs:
		doc.store.write_now()
	_main.set("_tabs_said", "")
	_main.call("_keep_tabs")
	_write(WANT, JSON.stringify({"want": want, "exported": _exported, "out": _out}))
	var said: Array = []
	var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://src/dev/filename_probe.gd", "--",
		"--doctabs-phase=back"], said, true)
	var shown := PackedStringArray()
	for line: String in str("".join(said)).split("\n"):
		if line.begins_with("  ok") or line.begins_with("  FAIL") or line.begins_with("doctabs back") \
				or line.begins_with("        "):
			shown.append(line)
	print("  --    the second run said:\n" + "\n".join(shown))
	_check("a second run on the same session (exit %d, %d FAIL lines)" % [code,
		Array(shown).filter(func(l: String) -> bool: return l.begins_with("  FAIL")).size()],
		code == 0 and shown.size() > 2 and not "\n".join(shown).contains("FAIL"))


## The second run: every tab back under its name; each file's export, made
## from the work its autosave or journal kept, byte for byte.
func _case_back() -> void:
	var store: ModelStore = _main.get("_store")
	await _bar._start_new()
	await store.restore_fetched()
	store.listen()
	await _frames(10)
	_main.call("restore_tabs")
	await _settled()
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WANT))
	var want: Array = told["want"]
	var exported: Dictionary = told["exported"]
	var titles: PackedStringArray = _titles()
	var wanted := PackedStringArray()
	for entry: Dictionary in want:
		wanted.append(str(entry["title"]))
	_check("the same tabs, each called as before (%s; was %s)" % [", ".join(titles), ", ".join(wanted)],
		titles == wanted)
	for n: int in mini(want.size(), _docs.views.size()):
		_bar.tabs.pick(n)
		await _settled()
		var name: String = str(want[n]["name"])
		_check("tab %d: its model called \"%s\" (was \"%s\")" % [n, _store().title, name], _store().title == name)
		var original: String = str(exported.get(name + ".mpd", exported.get(name + ".ldr", "")))
		if original.is_empty() or _store().title != name:
			continue
		var made: Array = await _export_into(str(told["out"]).path_join("back"))
		_check("...exported again as \"%s\", byte for byte" % made[0], str(made[0]).get_basename() == name
			and _same(made[1], original, name + " back"))
