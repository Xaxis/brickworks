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
##            "Red racer.ldr" (that export, its TITLE its own name) and
##            racer2.ldr (a copy, its TITLE another name) each exported
##            unedited byte for byte: no line the file had is taken out.
##   clash    10179-1.mpd opened a second time: the tab alone tells the two
##            apart, its model's name the file's, never kept under a number.
##   reopen   10179-1's kept copy opened again as File › Open opens a saved
##            model: called by the file's name, exported byte for byte.
##   zipped   that kept copy as All my models zips it, opened as a file of the
##            person's, as 10179-1.ldr and as falcon.ldr: called by each name,
##            exported byte for byte, its lines of the app's kept as written.
##   untitled a file called Untitled.ldr: called so, never kept as "My build",
##            exported as Untitled.ldr byte for byte.
##   subexport Export's other ways (each sub-model's cut, a Studio .io) say no
##            TITLE of the app's for a model named by its file.
##   renamedback 8063-1's kept copy renamed "Tractor", Saved, opened again,
##            named back "8063-1": exported byte for byte.
##   wagonkept car's kept copy saved as wagon.ldr (its own FROM_FILE line naming
##            car), kept, opened again from that kept copy: exported byte for
##            byte with wagon.ldr, that line and all, and again after a second
##            keep (#457).
##   desk    a copy of "Red racer.ldr" opened on the desktop, bound to its
##            path: its export byte for byte, before and after a restart.
##   reload   the same tabs brought back by a second run on the same session
##            (Main.restore_tabs): each called as before, and each file's export
##            still byte for byte (the work then comes from its autosave or
##            journal; the first tab's from its saved model, Saved last).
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
## The tabs whose file is a model of LDraw's repository, by who modelled it
## (the store's library index): credited again when they come back.
const MODELLERS := {"10179-1": "Roland Dahl", "falcon": "Roland Dahl", "10283-1": "Orion Pobursky",
	"8063-1": "Tomas Kralicek"}

var _files: String = ""
var _out: String = ""
## Exported name -> the file it is the export of, for the second run.
var _exported: Dictionary = {}


func _initialize() -> void:
	_cases = PackedStringArray(["shuttle", "seven", "rename", "clash", "reopen", "zipped", "untitled",
		"subexport", "renamedback", "wagonkept", "desk", "reload"])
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
	var again: Array = await _export_into(_out.path_join("renamed_again"))
	_check("...and exported unedited, byte for byte, its TITLE line kept", _same(again[1], made[1], NEW_NAME))
	_exported[str(made[0])] = ProjectSettings.globalize_path(made[1])
	# A copy under another name than its TITLE says.
	var racer: String = _out.path_join("src").path_join("racer2.ldr")
	_copy(made[1], racer)
	await _round(racer)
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


## [param from]'s bytes copied to [param to].
static func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	var file := FileAccess.open(to, FileAccess.WRITE)
	file.store_buffer(FileAccess.get_file_as_bytes(from))
	file.close()


## A kept copy opened again, as File › Open opens a saved model (ModelBar
## ._on_pick): in a tab of its own, called by its file's name.
func _case_reopen() -> void:
	var original: String = _file_named("10179-1.mpd")
	var kept: String = ModelStore.saved_path("10179-1")
	_check("10179-1.mpd's kept copy is there (%s)" % kept, FileAccess.file_exists(kept))
	if not FileAccess.file_exists(kept):
		return
	var by: Builder.Intent = Builder.carry()
	await _bar.ask_to_replace("“10179-1”", by)
	var landed: Variant = await Builder.on_wait(by, _bar.open_with_progress.bind(kept))
	_store().named_as_saved(kept, "10179-1", landed if landed is int else 0)
	await _settled()
	var made: Array = await _export_into(_out.path_join("reopened"))
	_check("its kept copy opened again: called \"%s\", exported as \"%s\" byte for byte" % [_store().title,
		made[0]], _store().title == "10179-1" and str(made[0]) == "10179-1.mpd"
		and _same(made[1], original, "10179-1 from its kept copy"))
	var reopened: DocView = _docs.active()
	_bar.tabs.pick(0)
	await _settled()
	_docs.remove(reopened)
	await _settled()


## The kept copy as File › Export › All my models zips it, opened as a file of
## the person's under its own name and under another: its own lines, FROM_FILE
## and TITLE, are the file's, and it goes by the name it has.
func _case_zipped() -> void:
	var kept: String = ModelStore.saved_path("10179-1")
	for name: String in ["10179-1.ldr", "falcon.ldr"]:
		var path: String = _out.path_join("src").path_join("zip").path_join(name)
		_copy(kept, path)
		await _open_as_web(path)
		var made: Array = await _export_into(_out.path_join("zipped"))
		_check("%s, 10179-1's kept copy as All my models zips it, opened as a file: called \"%s\", exported as \"%s\" byte for byte"
			% [name, _store().title, made[0]], _store().title == name.get_basename()
			and str(made[0]).get_basename() == name.get_basename() and _same(made[1], path, name))
		if name == "falcon.ldr":
			_exported[str(made[0])] = ProjectSettings.globalize_path(path)
		else:
			# Its tab gone: the second run's "10179-1" is the first tab's.
			var view: DocView = _docs.active()
			_bar.tabs.pick(0)
			await _settled()
			_docs.remove(view)
			await _settled()


func _case_untitled() -> void:
	var path: String = _out.path_join("src").path_join("Untitled.ldr")
	_copy(_file_named("car.ldr"), path)
	await _open_as_web(path)
	await _keep_now()
	var made: Array = await _export_into(_out.path_join("untitled"))
	_check("Untitled.ldr: called \"%s\", kept by no name (%s), exported as \"%s\" byte for byte" % [
		_store().title, _store().own_file(), made[0]], _store().title == ModelStore.UNTITLED
		and not _store().has_own_file() and str(made[0]) == "Untitled.ldr"
		and _same(made[1], path, "Untitled.ldr"))
	_exported["Untitled.ldr"] = ProjectSettings.globalize_path(path)


func _case_subexport() -> void:
	var view: DocView = _view_titled("8063-1")
	_check("8063-1's tab is open", view != null)
	if view == null:
		return
	_bar.tabs.pick(_docs.views.find(view))
	await _settled()
	var exports: Node = _main.get("_exports")
	var whole: SubmodelFile.Whole = await exports.call("_whole_model", "Exporting each sub-model…")
	var cut: String = "\n".join(whole.lines) if whole != null else ""
	_check("Export's sub-model cut of 8063-1 says no TITLE of the app's (%s)" % ModelStore.title_meta_in(cut),
		not cut.is_empty() and ModelStore.title_meta_in(cut).is_empty())
	var folder: String = _out.path_join("io")
	DirAccess.make_dir_recursive_absolute(folder)
	exports.set("folder", folder)
	await exports.call("studio_io", false)
	var io: String = folder.path_join("8063-1.io")
	var text: String = str(StudioIo.model_ldr(FileAccess.get_file_as_bytes(io)).get("text", "")) \
		if FileAccess.file_exists(io) else ""
	_check("...and its Studio file, 8063-1.io, says none (%s)" % ModelStore.title_meta_in(text),
		not text.is_empty() and ModelStore.title_meta_in(text).is_empty())


## A kept model renamed, Saved, opened again from its copy and named back to
## its file's name (ModelStore.rename_saved both ways): that file's still.
func _case_renamedback() -> void:
	var view: DocView = _view_titled("8063-1")
	if view == null:
		_check("8063-1's tab is open", false)
		return
	_bar.tabs.pick(_docs.views.find(view))
	await _settled()
	var why: String = _store().rename_saved("8063-1", "Tractor")
	await _settled()
	await _bar.call("_on_save", _store().model_now())
	await _settled()
	var kept: String = _store().own_file()
	await _bar.open_with_progress(kept)
	await _settled()
	var back: String = _store().rename_saved("Tractor", "8063-1")
	await _settled()
	var made: Array = await _export_into(_out.path_join("named_back"))
	_check("8063-1 kept, renamed \"Tractor\" (%s), Saved, opened again from %s, named back (%s): called \"%s\", exported as \"%s\" byte for byte"
		% [why if not why.is_empty() else "renamed", kept.get_file(), back if not back.is_empty() else "renamed",
		_store().title, made[0]], why.is_empty() and back.is_empty() and _store().title == "8063-1"
		and _same(made[1], _file_named("8063-1.mpd"), "8063-1 named back"))


## A file of the person's with a FROM_FILE line of its own (car's kept copy as
## All my models zips it, saved as wagon.ldr), kept by its own name, then
## opened again from that kept copy: exported byte for byte with wagon.ldr, its
## own FROM_FILE line and all, and so again after a second keep. The kept copy
## carried the app's line in place of the file's, and the export from it took
## the app's out and left none: 3370 bytes, was 3467 (filenamereview R1, #457).
func _case_wagonkept() -> void:
	var car: String = ModelStore.saved_path("car")
	var opened: Array = []
	if not FileAccess.file_exists(car):
		await _open_as_web(_file_named("car.ldr"))
		await _keep_now()
		opened.append(_docs.active())
		car = _store().own_file()
	var wagon: String = _out.path_join("src").path_join("wagon.ldr")
	_copy(car, wagon)
	print("        wagon.ldr (car's kept copy) says %s" % _from_file_said(wagon))
	await _open_as_web(wagon)
	await _keep_now()
	opened.append(_docs.active())
	var kept: String = _store().own_file()
	var says: String = _from_file_said(kept)
	_check("wagon.ldr kept as %s: the copy's FROM_FILE carries the file's own line (%s)" % [kept.get_file(),
		says], says.contains("\"had\""))
	_bar.call("new_tab")
	await _settled()
	await _bar.open_with_progress(kept)
	await _settled()
	opened.append(_docs.active())
	var made: Array = await _export_into(_out.path_join("wagonkept"))
	_check("...opened again from its kept copy: exported as %s byte for byte with wagon.ldr" % made[0],
		_same(made[1], wagon, "wagon from its kept copy"))
	await _keep_now()
	_check("...kept again from there: the copy still carries it (%s)" % _from_file_said(_store().own_file()),
		_from_file_said(_store().own_file()) == says)
	var again: Array = await _export_into(_out.path_join("wagonkept2"))
	_check("...and exported again byte for byte", _same(again[1], wagon, "wagon kept twice"))
	# Its tabs gone: the second run brings back the first run's own.
	opened.reverse()
	for view: Variant in opened:
		if view is DocView and _docs.views.has(view):
			_bar.tabs.pick(0)
			await _settled()
			_docs.remove(view)
			await _settled()


## The FROM_FILE line of the file at [param path], "" for none.
static func _from_file_said(path: String) -> String:
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.strip_edges().begins_with(ModelStore.FROM_FILE_META.strip_edges()):
			return line.strip_edges()
	return ""


## A file of the person's on the desktop, bound to its path, whose TITLE says
## another name than its file's.
func _case_desk() -> void:
	var path: String = ProjectSettings.globalize_path(_out.path_join("src").path_join("desk_racer.ldr"))
	_copy(_out.path_join("renamed").path_join(NEW_NAME + ".ldr"), path)
	var made: Dictionary = ModelFilePicker.read(FileAccess.get_file_as_bytes(path), path.get_file(),
		_store().library)
	await _bar.call("_open_file_text", str(made["text"]), path.get_file(), str(made["note"]), path)
	await _settled()
	var out: Array = await _export_into(_out.path_join("desk"))
	_check("desk_racer.ldr bound to its file (%s): called \"%s\", exported byte for byte" % [
		_bar.disk.path.get_file() if _bar.disk != null else "no file", _store().title],
		_bar.disk != null and _store().title == "desk_racer" and _same(out[1], path, "desk_racer.ldr"))
	_exported["desk_racer.ldr"] = path


func _case_reload() -> void:
	# The first tab Saved last, so the start brings it back from its saved
	# model (ModelStore._saved_since), its autosave no newer than the Save.
	_bar.tabs.pick(0)
	await _settled()
	_store().write_now()
	await _frames(10)
	await _bar.call("_on_save", _store().model_now())
	await _settled()
	_check("the first tab, %s, comes back from its saved model at the start (%s)" % [_store().title,
		_store()._saved_since().get("path", "no save newer than its autosave")],
		not _store()._saved_since().is_empty())
	var want: Array = []
	for view: DocView in _docs.views:
		want.append({"title": str(_main.call("_title_of", view)), "name": view.doc.store.title})
	for doc: ModelDocument in _docs.docs:
		if doc.store != _store():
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
		# A file of LDraw's repository brought back is credited to its modeller
		# again, its work carrying no line of it (filecredit).
		var by: String = str(MODELLERS.get(name, ""))
		if not by.is_empty():
			var until: int = Time.get_ticks_msec() + 90000
			while int(_main.get("crediting")) > 0 and Time.get_ticks_msec() < until:
				await process_frame
			_check("...credited to %s again (%s)" % [by, _store().credit.get("by", "nobody")],
				str(_store().credit.get("by", "")) == by)
