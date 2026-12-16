## deskfiles: a model opened from a file of the person's on the desktop is
## bound to that file (desktopwalk 1, 4 and 7, 2026-12-15).
##
##   godot --headless --path . --script src/dev/desk_files_probe.gd
##   DESKFILES_CASES=given,dropped,again,studio,where,kept
##
## given    Red car.ldr given at the start (Main._open_given, a double-click):
##          called "Red car" in the bar, the tab and the window, not its first
##          line's "Car"; a part deleted and Save pressed, Red car.ldr holds
##          one part fewer and the status line names it.
## dropped  The same by a drop on the window (ModelBar.open_dropped), in a tab
##          of its own.
## same     Red car.ldr and an .mpd saved with no edit: byte for byte.
## again    Red car.ldr opened again once a save of it is in the app's own
##          models: Save writes the file with no question about the name.
## studio   A Studio .io opened, then Save: the .io is left byte for byte, the
##          Save dialog opens beside it on an .ldr, and that is written.
## where    A new model's first Save asks where in the Save dialog, opened in
##          Documents/Brickworks (made), and the file chosen is written and
##          bound: the next Save writes it with no dialog, and the folder is
##          where the next model's dialog opens.
## cancelled  An .io (Harbour bay.io) changed, Save, then Cancel in Save as
##          LDraw: the tab exactly as it was, kept so in tabs.json, and brought
##          back from its journal called Harbour bay, never its journal's id; a file
##          opened and never changed comes back from the file (deskreopen L2).
## kept     The window's tabs (tabs.json) keep each tab's file, so a restart's
##          Save writes it too.
extends SceneTree

const WATCHDOG := 900.0
const CASES := ["given", "dropped", "same", "again", "studio", "where", "cancelled", "kept"]
const FOLDER := "user://desk files probe"

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _bar: ModelBar
var _folder: String = ""
var _saved: Variant = null


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	_checks += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _until(test: Callable, frames: int = 900) -> bool:
	for _n: int in frames:
		if test.call():
			return true
		await process_frame
	return test.call()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("desk_files probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	# Godot's own dialog, which a probe answers: the portal's would open on
	# the desktop its bus belongs to.
	SaveTo.native = false
	_folder = ProjectSettings.globalize_path(FOLDER)
	DirAccess.make_dir_recursive_absolute(_folder)
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_main.set("_start_decided", true)
	_bar = _main.get("_bar")
	var cases: Array = Array(OS.get_environment("DESKFILES_CASES").split(",", false))
	if cases.is_empty():
		cases = CASES.duplicate()
	for name: String in cases:
		print("\n== %s" % name)
		var before: int = _failures
		if name in CASES:
			await call("_case_" + name)
		else:
			_check("no such case %s" % name, false)
		print("CASE %s: %s" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before)])
	print("\ndesk_files probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	ModelBar.where_asked = -1
	_store().keeps = false
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- the window as it is now -----------------------------------------------------------


func _store() -> ModelStore:
	return (_main.get("_docs") as DocumentManager).active().doc.store


func _builder() -> Builder:
	return (_main.get("_docs") as DocumentManager).active().doc.builder


func _world() -> BrickWorld:
	return (_main.get("_docs") as DocumentManager).active().doc.world


## A fixture copied into the probe's folder as [param named].
func _copy(fixture: String, named: String) -> String:
	var to: String = _folder.path_join(named)
	DirAccess.remove_absolute(to)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(fixture), to)
	return to


func _parts_in(path: String) -> int:
	return ModelStore.count_in(FileAccess.get_file_as_string(path))


## The window's title, the shown tab's words and the bar's name all [param name].
func _named_everywhere(name: String) -> bool:
	var tabs: Dictionary = _main.call("tabs_state")
	var titles: Array = tabs.get("titles", [])
	var shown: int = int(tabs.get("shown", -1))
	var tab: String = str(titles[shown]) if shown >= 0 and shown < titles.size() else ""
	print("    window %s; tab %s; bar %s" % [_main.get_window().title, tab, _bar.model_name()])
	return _main.get_window().title.begins_with(name + " — Brickworks") and tab == name \
		and _bar.model_name() == name


## A part of the model on the baseplate deleted, as the person's Delete is.
func _delete_one() -> bool:
	var bricks: Array = _world().bricks()
	return not bricks.is_empty() and _builder().remove_brick_id((bricks[0] as BrickWorld.Brick).id)


## Save pressed; true once it answered, false when a question stayed up.
func _save() -> bool:
	_saved = null
	_press_save()
	return await _until(func() -> bool: return _saved != null, 1200)


func _press_save() -> void:
	_saved = await _bar._on_save()


## A drop of [param path] on the window, landed.
func _drop(path: String) -> bool:
	if not _bar.open_dropped(PackedStringArray([path])):
		return false
	# Over a model of somebody's, asked as an open asks: a tab of its own; over
	# a plate nobody touched, that tab. Bound once it has landed.
	await _frames(2)
	return await _until(func() -> bool:
		return (not _bar.is_opening() and _store().title == ModelBar.file_title(path)
			and _bar.disk != null and _bar.disk.path == path))


# -- the cases --------------------------------------------------------------------------


func _case_given() -> void:
	var path: String = _copy("res://models/car.ldr", "Red car.ldr")
	var parts: int = _parts_in(path)
	print("    Red car.ldr: %d parts; its first line calls it %s" % [parts,
		ModelStore.title_in(FileAccess.get_file_as_string(path), "car.ldr")])
	var placed: int = await _main.call("_open_given", path)
	_check("Red car.ldr given at the start opens (%d parts)" % placed, placed > 0)
	_check("...called \"Red car\" in the window, its tab and the bar, not its first line's name",
		_named_everywhere("Red car"))
	_check("...and bound to the file: %s" % (_bar.disk.path if _bar.disk != null else "none"),
		_bar.disk != null and _bar.disk.path == path)
	_check("a part deleted", _delete_one())
	_check("Save answers with no question", await _save() and _saved == true)
	_check("Red car.ldr holds one part fewer: %d of %d" % [_parts_in(path), parts],
		_parts_in(path) == parts - 1)
	_check("the status line names the file: %s" % _bar.status_text(),
		_bar.status_text().contains(SaveTo.said(path)))
	_check("...and the model has nothing unsaved", not _store().has_unsaved_work())
	_check("its first line is the file's own still (no title line of the app's)",
		ModelStore.title_in(FileAccess.get_file_as_string(path), "car.ldr") != "Red car"
		and not FileAccess.get_file_as_string(path).contains(ModelStore.TITLE_META))


func _case_dropped() -> void:
	var path: String = _copy("res://src/dev/fixtures/telescope.mpd", "My scope.mpd")
	var parts: int = _parts_in(path)
	_check("My scope.mpd dropped on the window opens in a tab", await _drop(path))
	_check("...called \"My scope\" everywhere", _named_everywhere("My scope"))
	_check("...bound to the file", _bar.disk != null and _bar.disk.path == path)
	_check("a part deleted", _delete_one())
	_check("Save answers with no question", await _save() and _saved == true)
	_check("My scope.mpd holds one part fewer: %d of %d" % [_parts_in(path), parts],
		_parts_in(path) == parts - 1)
	var said: String = ModelStore.title_in(FileAccess.get_file_as_string(
		"res://src/dev/fixtures/telescope.mpd"), "telescope.mpd")
	_check("...headed by its own description still, not its file's name: %s"
		% ModelStore.title_in(FileAccess.get_file_as_string(path), "x.mpd").left(40),
		ModelStore.title_in(FileAccess.get_file_as_string(path), "x.mpd") == said)


## A file of another program's opened and saved with no edit is the same
## file, byte for byte (self_attack: a model opened and saved with no edit).
func _case_same() -> void:
	for fixture: String in ["res://models/car.ldr", "res://src/dev/fixtures/telescope.mpd"]:
		var path: String = _copy(fixture, "Same " + fixture.get_file())
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		_check("%s dropped opens in a tab" % path.get_file(), await _drop(path))
		_check("Save answers with no question", await _save() and _saved == true)
		var now: PackedByteArray = FileAccess.get_file_as_bytes(path)
		_check("%s saved with no edit is byte for byte as it was (%d bytes, %d now)"
			% [path.get_file(), bytes.size(), now.size()], now == bytes)


func _case_again() -> void:
	var path: String = _copy("res://models/car.ldr", "Red car.ldr")
	var parts: int = _parts_in(path)
	# A save of Red car in the app's own models, not this model's: an earlier
	# run's (given, or a file of its own).
	var theirs: String = ModelStore.saved_path("Red car")
	if not FileAccess.file_exists(theirs):
		DirAccess.make_dir_recursive_absolute(theirs.get_base_dir())
		DirAccess.copy_absolute(path, theirs)
	var app_copy: PackedByteArray = FileAccess.get_file_as_bytes(theirs)
	_check("Red car.ldr dropped again opens in a tab", await _drop(path))
	_check("a part deleted", _delete_one())
	var answered: bool = await _save()
	_check("Save answers with no question about the name: %s" % _bar.status_text(),
		answered and _saved == true and _bar.get("_ask_name") == null)
	_check("Red car.ldr holds one part fewer: %d of %d" % [_parts_in(path), parts],
		_parts_in(path) == parts - 1)
	_check("...the app's own Red car left as it was",
		FileAccess.get_file_as_bytes(theirs) == app_copy)
	_check("...and the model has nothing unsaved", not _store().has_unsaved_work())


func _case_studio() -> void:
	var path: String = _copy("res://tests/fixtures/studio/bay_2025.io", "Bay from Studio.io")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	_check("Bay from Studio.io dropped opens in a tab", await _drop(path))
	_check("...called \"Bay from Studio\", not recased", _named_everywhere("Bay from Studio"))
	_check("a part deleted", _delete_one())
	_saved = null
	_press_save()
	_check("Save asks where, in the Save dialog",
		await _until(func() -> bool: return SaveTo.showing != null or _saved != null))
	var dialog: FileDialog = SaveTo.showing
	if dialog == null:
		return
	print("    the dialog: %s in %s; status %s" % [dialog.current_file, dialog.current_dir, _bar.status_text()])
	# An .mpd where its parts are in groups (ModelBar.ldraw_extension), as Studio's are.
	_check("...beside the .io, as LDraw", dialog.current_file in ["Bay from Studio.ldr",
		"Bay from Studio.mpd"] and FileBinding.same_path(dialog.current_dir, _folder))
	_check("...and the status line says the .io is left as it is",
		_bar.status_text().contains("Bay from Studio.io"))
	var to: String = _folder.path_join("Bay from Studio.ldr")
	DirAccess.remove_absolute(to)
	dialog.file_selected.emit(to)
	_check("Save answers once a file is chosen", await _until(func() -> bool: return _saved != null))
	_check("the .ldr written: %d parts" % _parts_in(to), _saved == true and _parts_in(to) > 0)
	_check("the .io left byte for byte", FileAccess.get_file_as_bytes(path) == bytes)
	_check("...and the model bound to the .ldr now",
		_bar.disk != null and _bar.disk.path == to and _bar.model_name() == "Bay from Studio")


func _case_where() -> void:
	ModelBar.where_asked = 1
	# The run's own Documents (tools/probe.sh stands in for xdg-user-dir).
	var documents: String = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	print("    Documents: %s" % documents)
	if not _check("a Documents of the run's own, not the person's",
			documents.begins_with(OS.get_environment("XDG_DATA_HOME")) and not documents.is_empty()):
		return
	DirAccess.make_dir_recursive_absolute(documents)
	DirAccess.remove_absolute(documents.path_join("Brickworks").path_join("Tower.ldr"))
	DirAccess.remove_absolute(documents.path_join("Brickworks"))
	var was_config: String = OS.get_environment("XDG_CONFIG_HOME")
	# The run's data folder as its home, so its Documents is in the home as a
	# person's is and the status line says ~ (desktopwalk2 L5).
	var was_home: String = OS.get_environment("HOME")
	OS.set_environment("HOME", OS.get_environment("XDG_DATA_HOME"))
	ShellPrefs.put("model_folder", "")
	_bar.new_tab()
	await _until(func() -> bool: return _store().title == ModelStore.UNTITLED and _world().brick_count() == 0)
	var placed: int = _builder().edit("place", func() -> int:
		return 1 if _world().add_brick("3001", 4, Transform3D()) != 0 else 0)
	_check("a new model with a part (%d)" % placed, placed == 1)
	_saved = null
	_press_save()
	_check("its first Save asks where, in the Save dialog",
		await _until(func() -> bool: return SaveTo.showing != null or _saved != null))
	var dialog: FileDialog = SaveTo.showing
	if dialog == null:
		OS.set_environment("XDG_CONFIG_HOME", was_config)
		OS.set_environment("HOME", was_home)
		return
	var ours: String = documents.path_join("Brickworks")
	print("    the dialog: %s in %s" % [dialog.current_file, dialog.current_dir])
	_check("...opened in Documents/Brickworks, made for it",
		DirAccess.dir_exists_absolute(ours) and FileBinding.same_path(dialog.current_dir, ours))
	var to: String = ours.path_join("Tower.ldr")
	dialog.file_selected.emit(to)
	_check("Save answers once a file is chosen", await _until(func() -> bool: return _saved != null))
	_check("Tower.ldr written with its part, the model called Tower and bound to it",
		_saved == true and _parts_in(to) == 1 and _bar.model_name() == "Tower"
		and _bar.disk != null and _bar.disk.path == to)
	var short: String = "~" + to.substr(OS.get_environment("HOME").trim_suffix("/").length())
	_check("the status line names it from the home folder, ~: %s" % _bar.status_text(),
		SaveTo.said(to) == short and short.begins_with("~/") and _bar.status_text().contains(short)
		and not _bar.status_text().contains(to))
	_check("...and Show in folder is still offered for it", SaveTo.names(_bar.status_text()))
	OS.set_environment("HOME", was_home)
	_check("a part added", _builder().edit("place", func() -> int:
		return 1 if _world().add_brick("3001", 1, Transform3D(Basis(), Vector3(0, 24, 0))) != 0 else 0) == 1)
	_check("the next Save writes it with no dialog", await _save() and _saved == true
		and SaveTo.showing == null and _parts_in(to) == 2)
	_check("...and the next model's dialog opens in that folder: %s" % SaveTo.models_folder(),
		FileBinding.same_path(SaveTo.models_folder(), ours))
	OS.set_environment("XDG_CONFIG_HOME", was_config)
	ModelBar.where_asked = -1


func _case_cancelled() -> void:
	# A name no other case's tab has: two tabs of one name are numbered.
	var path: String = _copy("res://tests/fixtures/studio/bay_2025.io", "Harbour bay.io")
	_check("Harbour bay.io dropped opens in a tab", await _drop(path))
	# Its work kept as a person's is (a probe's store keeps nothing).
	_store().keeps = true
	_check("a part deleted", _delete_one())
	var parts: int = _world().brick_count()
	_saved = null
	_press_save()
	_check("Save asks where, in the Save dialog",
		await _until(func() -> bool: return SaveTo.showing != null or _saved != null))
	var dialog: FileDialog = SaveTo.showing
	if dialog == null:
		return
	dialog.canceled.emit()
	dialog.hide()
	_check("Cancel answers: nothing saved", await _until(func() -> bool: return _saved != null)
		and _saved == false)
	print("    bound %s; unsaved %s, its dot %s" % [_bar.disk.path if _bar.disk != null else "none",
		_store().has_unsaved_work(), _bar.tabs.is_unsaved_shown()])
	_check("...the tab exactly as it was: bound to the .io, called Harbour bay, unsaved, %d parts"
		% _world().brick_count(), _bar.disk != null and _bar.disk.path == path
		and _named_everywhere("Harbour bay") and _store().has_unsaved_work()
		and _world().brick_count() == parts)
	# Its journal written (ModelStore.AUTOSAVE_DELAY_MS) and tabs.json's look.
	await create_timer(4.0).timeout
	var entry: Dictionary = {}
	for said: Variant in (_main.call("_tabs_now") as Dictionary).get("tabs", []):
		var disk: FileBinding = FileBinding.of_said((said as Dictionary).get("disk"))
		if disk != null and disk.path == path:
			entry = said
	print("    its tabs.json entry: %s" % {"title": entry.get("title"), "journal": entry.get("journal"),
		"dirty": entry.get("dirty")})
	_check("...and the window's tabs keep it so: Harbour bay, bound to the .io, unsaved",
		str(entry.get("title", "")) == "Harbour bay" and bool(entry.get("dirty", false)))
	# Brought back as the next start brings a tab back (Main.restore_tabs,
	# _load_journal): in a tab of its own, read from its journal.
	var view: DocView = _main.call("open_document")
	view.disk = FileBinding.of_said(entry.get("disk"))
	view.pending = entry.duplicate()
	var back: int = await _main.call("_load_journal", view, entry)
	var title: String = view.doc.store.title
	_check("brought back from its journal: called %s, %d parts, bound to the .io" % [title, back],
		title == "Harbour bay" and back == parts and view.disk != null and view.disk.path == path)
	# A file opened and never changed keeps no work: its tab comes back from the
	# file itself, called as the file is.
	var red: String = _copy("res://models/car.ldr", "Red car.ldr")
	var plain: DocView = _main.call("open_document")
	plain.disk = FileBinding.read(red)
	var said: Dictionary = {"title": "Red car", "journal": ModelStore.journals() + "nothing here.ldr"}
	plain.pending = said.duplicate()
	var read: int = await _main.call("_load_journal", plain, said)
	_check("a tab of a file never changed comes back from the file: %s, %d parts"
		% [plain.doc.store.title, read], plain.doc.store.title == "Red car" and read == _parts_in(red))


func _case_kept() -> void:
	var tabs: Dictionary = _main.call("_tabs_now")
	var bound := PackedStringArray()
	for entry: Variant in tabs.get("tabs", []):
		var said: Dictionary = entry if entry is Dictionary else {}
		var disk: FileBinding = FileBinding.of_said(said.get("disk"))
		if disk != null:
			bound.append(disk.path.get_file())
	print("    tabs.json's files: %s" % ", ".join(bound))
	_check("the window's tabs keep each file a tab is bound to (Red car, My scope)",
		bound.has("Red car.ldr") and bound.has("My scope.mpd"))
	# Shown again, a tab left gives the bar its file.
	var docs: DocumentManager = _main.get("_docs")
	for view: DocView in docs.views:
		if view.doc.store.title == "My scope":
			_main.call("show_tab", view)
			break
	await _frames(4)
	_check("My scope's tab shown again: Save writes My scope.mpd",
		_bar.disk != null and _bar.disk.path.get_file() == "My scope.mpd")
