## deskname: a file of the person's opened on the desktop and never edited is
## that file in the work its tab keeps, so the next start brings it back with
## no unsaved dot, and no write of it says a name but the file's (0.20.6's
## reopen_check 5 and 6, 2026-12-18: every write of Red car.ldr said
## "0 !BRICKWORKS TITLE Red car", so its autosave was no longer the file).
##
## Red car.ldr (models/car.ldr, whose first line is "0 Car") given as a
## double-click gives it (Main._open_given):
##   home    into the window's first tab: its autosave is the file byte for
##           byte, as the next start's restore holds it to the file
##           (Main.restore_tabs, ModelStore.opened_again_from): no dot.
##   beside  into a tab of its own beside a model of somebody's: its journal is
##           the file byte for byte; brought back from it as a start does
##           (Main._load_journal): no dot, called Red car; written again once
##           brought back (a closed tab reopened), still the file.
##   saves   Save with no edit, then with a part taken off: the file says no
##           name of the app's, and the app's own copy (File › Open's) says
##           "Red car" on its title line, so it opens so (keepA).
##   page    A file a page of the site hands the studio (the web's
##           Main._open_given: called by its file's name, bound to no file, as
##           keep_reopen_probe opens one): no dot at its open, and its autosave
##           and its download say "Red car page" on a title line, so either
##           opens again so called (keepA's rule, kept).
## --bytes=DIR writes each Save's bytes there, for a diff between builds.
##
##   tools/probe.sh desk_reopen_probe
##   godot --headless --path . --script src/dev/desk_reopen_probe.gd
extends SceneTree

const WATCHDOG := 600.0
const CASES := ["home", "beside", "saves", "page"]
const FOLDER := "user://desk reopen probe"
## How long a change waits before its autosave or journal is written, with room.
const WRITTEN_S := 4.0

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _bar: ModelBar
var _folder: String = ""
var _bytes_to: String = ""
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
		print("desk_reopen probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	SaveTo.native = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--bytes="):
			_bytes_to = argument.trim_prefix("--bytes=")
			DirAccess.make_dir_recursive_absolute(_bytes_to)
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
	# Its work kept as a person's is, set before the open, whose own autosave
	# is the one that matters (a probe's store keeps nothing; a new tab's store
	# keeps as the first one does).
	_store().keeps = true
	for name: String in CASES:
		print("\n== %s" % name)
		var before: int = _failures
		await call("_case_" + name)
		print("CASE %s: %s" % [name, "green" if _failures == before
			else "red, %d failed" % (_failures - before)])
	print("\ndesk_reopen probe: %d checks, %s" % [_checks, "all passed" if _failures == 0
		else "%d FAILED" % _failures])
	_store().keeps = false
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _docs() -> DocumentManager:
	return _main.get("_docs")


func _store() -> ModelStore:
	return _docs().active().doc.store


func _copy(fixture: String, named: String) -> String:
	var to: String = _folder.path_join(named)
	DirAccess.remove_absolute(to)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(fixture), to)
	return to


## The lines of [param bytes] that are the app's own TITLE lines.
static func _titles_in(bytes: PackedByteArray) -> PackedStringArray:
	var out := PackedStringArray()
	for line: String in bytes.get_string_from_utf8().split("\n"):
		if line.strip_edges().begins_with(ModelStore.TITLE_META.strip_edges()):
			out.append(line.strip_edges())
	return out


## How [param kept] differs from the file at [param path]: "" when byte for byte.
static func _differs(kept: PackedByteArray, path: String) -> String:
	var file: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if kept == file:
		return ""
	return "%d bytes against the file's %d, its TITLE lines %s" % [kept.size(), file.size(),
		_titles_in(kept)]


## [param path] given as a double-click gives it, landed and bound.
func _given(path: String) -> int:
	var placed: int = await _main.call("_open_given", path)
	await _until(func() -> bool:
		return (not _bar.is_opening() and _bar.disk != null and _bar.disk.path == path))
	return placed


## The work the tab of [param store] keeps (its autosave, or its journal),
## once nothing is left to write.
func _work_of(store: ModelStore) -> PackedByteArray:
	await create_timer(WRITTEN_S).timeout
	await _until(func() -> bool: return not bool(store.get("_autosaving")))
	return ModelStore.read_kept(store.own_autosave()).model


func _case_home() -> void:
	var path: String = _copy("res://models/car.ldr", "Red car.ldr")
	var placed: int = await _given(path)
	var store: ModelStore = _store()
	_check("Red car.ldr given opens in the window's first tab, called Red car (%d parts, %s)"
		% [placed, store.title], placed > 0 and store.title == "Red car" and store.journal.is_empty())
	var kept: PackedByteArray = await _work_of(store)
	var differs: String = _differs(kept, path)
	_check("its autosave, never edited, is the file byte for byte%s"
		% ("" if differs.is_empty() else ": " + differs), not kept.is_empty() and differs.is_empty())
	_check("...so the next start's restore holds it to the file: no dot (opened_again_from)",
		store.opened_again_from(path, kept))


func _case_beside() -> void:
	# A model of somebody's in the tab shown (a New tab's, bound to no file):
	# the file goes in a tab of its own.
	await _bar.call("ask_for_new", true)
	await _frames(4)
	_store().begin("Somebody's")
	var hand: Builder = (_docs().active().doc as ModelDocument).builder
	Builder.by(Builder.carry(), func() -> int:
		return hand.put_part("3001", 1, Transform3D(Basis.IDENTITY, Vector3(0, -24, 0))))
	_store().touch()
	await _frames(4)
	var first: DocView = _docs().active()
	var path: String = _copy("res://models/car.ldr", "Red car beside.ldr")
	var placed: int = await _given(path)
	var view: DocView = _docs().active()
	var store: ModelStore = _store()
	_check("Red car beside.ldr given opens in a tab of its own (%d parts, %d tabs)"
		% [placed, _docs().views.size()], placed > 0 and view != first and not store.journal.is_empty())
	var kept: PackedByteArray = await _work_of(store)
	var differs: String = _differs(kept, path)
	_check("its journal, never edited, is the file byte for byte%s"
		% ("" if differs.is_empty() else ": " + differs), not kept.is_empty() and differs.is_empty())
	# Brought back as the next start brings a tab back.
	var entry: Dictionary = {}
	for said: Variant in (_main.call("_tabs_now") as Dictionary).get("tabs", []):
		var disk: FileBinding = FileBinding.of_said((said as Dictionary).get("disk"))
		if disk != null and disk.path == path:
			entry = said
	print("    its tabs.json entry: %s" % {"title": entry.get("title"), "dirty": entry.get("dirty")})
	_check("...kept in the window's tabs called Red car beside, bound, with no dot",
		str(entry.get("title", "")) == "Red car beside" and not bool(entry.get("dirty", true)))
	var back: DocView = _main.call("open_document")
	back.disk = FileBinding.of_said(entry.get("disk"))
	back.pending = entry.duplicate()
	back.dirty = bool(entry.get("dirty", false))
	var count: int = await _main.call("_load_journal", back, entry)
	_check("brought back from its journal: called %s, %d parts, no dot" % [back.doc.store.title, count],
		back.doc.store.title == "Red car beside" and count == placed and not back.dirty)
	# Its work written again once brought back (as a closed tab reopened into
	# another tab writes it): still the file, so the start after brings it
	# back with no dot too.
	var again: ModelStore = back.doc.store
	again.touch()
	var rewritten: PackedByteArray = await _work_of(again)
	differs = _differs(rewritten, path)
	_check("...and its work written again from there is still the file byte for byte%s"
		% ("" if differs.is_empty() else ": " + differs), not rewritten.is_empty() and differs.is_empty())


## Save of [param path]'s model, [param edited] or not: what it wrote to the
## file and to the app's own copy, kept under [param tag] for a diff.
func _save_of(path: String, tag: String) -> void:
	_saved = null
	_saved = await _bar._on_save()
	var copy: String = ModelStore.saved_path(ModelBar.file_title(path))
	var file: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var app: PackedByteArray = FileAccess.get_file_as_bytes(copy)
	print("    %s: Save %s; the file's TITLE lines %s; the app's copy %s, its TITLE lines %s"
		% [tag, _saved, _titles_in(file), copy.get_file(), _titles_in(app)])
	if not _bytes_to.is_empty():
		for pair: Array in [[file, tag + "_file.ldr"], [app, tag + "_app_copy.ldr"]]:
			var out: FileAccess = FileAccess.open(_bytes_to.path_join(str(pair[1])), FileAccess.WRITE)
			if out != null:
				out.store_buffer(pair[0])
				out.close()
	_check("%s: Save answers" % tag, _saved == true)
	_check("%s: the file says no name of the app's (no TITLE line)" % tag, _titles_in(file).is_empty())
	_check("%s: the app's own copy is called Red car saves on its title line, so File › Open opens it so: %s"
		% [tag, ModelStore.title_in(app.get_string_from_utf8(), copy.get_file())],
		ModelStore.title_in(app.get_string_from_utf8(), copy.get_file()) == "Red car saves")


func _case_saves() -> void:
	var path: String = _copy("res://models/car.ldr", "Red car saves.ldr")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var placed: int = await _given(path)
	_check("Red car saves.ldr given opens (%d parts)" % placed, placed > 0)
	await _save_of(path, "unedited")
	_check("unedited: the file left byte for byte", FileAccess.get_file_as_bytes(path) == bytes)
	var bricks: Array = (_docs().active().doc as ModelDocument).world.bricks()
	var hand: Builder = (_docs().active().doc as ModelDocument).builder
	_check("a part taken off", not bricks.is_empty() and hand.remove_brick_id((bricks[0] as BrickWorld.Brick).id))
	await _frames(4)
	await _save_of(path, "edited")
	_check("edited: the file holds one part fewer",
		ModelStore.count_in(FileAccess.get_file_as_string(path)) == placed - 1)


func _case_page() -> void:
	var text: String = FileAccess.get_file_as_string("res://models/car.ldr")
	var by: Builder.Intent = Builder.carry()
	await _bar.until_landed()
	var beside: Variant = _main.call("_document_for_open")
	if beside is ModelDocument:
		by.ticket = (beside as ModelDocument).ticket()
	var into: ModelStore = _store()
	var result: Dictionary = await into.open_text_fetched(by, text, "Red car page", null, null, "Red car page")
	_bar.opened.emit(int(result["placed"]))
	await _frames(4)
	var store: ModelStore = _store()
	_check("a page's Red car page.ldr opens called Red car page, bound to no file (%d parts, %s)"
		% [int(result["placed"]), store.title], store.title == "Red car page" and _bar.disk == null)
	_check("...with no dot", not _bar.tabs.is_unsaved_shown())
	var named: Array = [ModelStore.TITLE_META + "Red car page"]
	var kept: PackedByteArray = await _work_of(store)
	_check("its autosave says its name on a title line: %s" % _titles_in(kept),
		Array(_titles_in(kept)) == named)
	var download: String = await store.text_for_file(store.title, "Writing the download…")
	_check("...and its download: %s" % _titles_in(download.to_utf8_buffer()),
		Array(_titles_in(download.to_utf8_buffer())) == named)
