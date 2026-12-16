## deskreopen: does a tab a start brings back show the unsaved dot only when it
## holds unsaved work?
##
##   godot --headless --path . --script src/dev/restore_dot_probe.gd
##
## A file of the person's opened and never changed came back from tabs.json
## with the dot (desktopwalk2's walk, C2), and closing it asked to save. A
## restore took any work it read for work kept nowhere else
## (ModelStore._restored), and the person's file it is bound to (tabs.json's
## disk) was never compared with it. Each case opens a file in a tab of its
## own as a drop does, its work kept as a person's is, then brings the tab
## back from its journal as the next start does (Main._load_journal):
##   unchanged  Red car.ldr, never changed: back with no dot, as it opened.
##   changed    My house.ldr, a part deleted, never saved: back with its dot,
##              one part fewer than the file.
extends SceneTree

const WATCHDOG := 600.0
const FOLDER := "user://restore dot probe"

var _failures: int = 0
var _main: Node
var _bar: ModelBar
var _docs: DocumentManager


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("restore_dot: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	SaveTo.native = false
	var folder: String = ProjectSettings.globalize_path(FOLDER)
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_main.set("_start_decided", true)
	_bar = _main.get("_bar")
	_docs = _main.get("_docs")
	# Work kept as a person's is (a probe's store keeps nothing), in every tab
	# made from here (Main._make_document takes it from the first).
	_docs.active().doc.store.keeps = true
	# The first tab somebody's work, so each file opens in a tab of its own,
	# its work in a journal of its own (the hand-off's and a drop's tab).
	var home: ModelDocument = _docs.active().doc
	_check("a part put down in the first tab", home.builder.edit("place", func() -> int:
		return 1 if home.world.add_brick("3001", 1, Transform3D(Basis(), Vector3(400, 24, 400))) != 0 else 0) == 1)

	print("\n== unchanged")
	var red: String = _copy("res://models/car.ldr", folder.path_join("Red car.ldr"))
	if await _drop(red):
		_check("Red car.ldr opened has no dot", not _docs.active().doc.store.has_unsaved_work())
		var back: DocView = await _brought_back(red)
		if back != null:
			_check("Red car brought back unchanged has no dot (%d parts)" % back.doc.world.brick_count(),
				back.doc.world.brick_count() == 61 and not back.doc.store.has_unsaved_work())

	print("\n== changed")
	var house: String = _copy("res://models/house.ldr", folder.path_join("My house.ldr"))
	if await _drop(house):
		var world: BrickWorld = _docs.active().doc.world
		var bricks: Array = world.bricks()
		_check("a part deleted", _docs.active().doc.builder.remove_brick_id(
			(bricks[bricks.size() / 2] as BrickWorld.Brick).id))
		var parts: int = world.brick_count()
		_check("...and the dot shows", _docs.active().doc.store.has_unsaved_work())
		var back: DocView = await _brought_back(house)
		if back != null:
			_check("My house brought back with its unsaved change keeps its dot (%d parts, %d wanted)"
				% [back.doc.world.brick_count(), parts],
				back.doc.world.brick_count() == parts and back.doc.store.has_unsaved_work())

	print("\nrestore_dot: %s" % ("an unchanged tab comes back clean, a changed one with its dot"
		if _failures == 0 else "%d FAILED" % _failures))
	for view: DocView in _docs.views:
		view.doc.store.keeps = false
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _copy(fixture: String, to: String) -> String:
	DirAccess.remove_absolute(to)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(fixture), to)
	return to


## [param path] dropped on the window: open in a tab of its own, bound to it.
func _drop(path: String) -> bool:
	if not _check("%s dropped" % path.get_file(), _bar.open_dropped(PackedStringArray([path]))):
		return false
	await _frames(2)
	for _n: int in 900:
		if not _bar.is_opening() and _bar.disk != null and _bar.disk.path == path:
			return true
		await process_frame
	return _check("...opened and bound to it", false)


## The tab of [param path] brought back as the next start brings it back: its
## work kept (the journal, AUTOSAVE_DELAY_MS), its tabs.json entry read into
## a tab of its own (Main.restore_tabs), and that tab shown (_load_journal).
func _brought_back(path: String) -> DocView:
	await create_timer(4.0).timeout
	var entry: Dictionary = {}
	for said: Variant in (_main.call("_tabs_now") as Dictionary).get("tabs", []):
		var disk: FileBinding = FileBinding.of_said((said as Dictionary).get("disk"))
		if disk != null and disk.path == path:
			entry = said
	print("    its tabs.json entry: %s" % {"title": entry.get("title"), "dirty": entry.get("dirty"),
		"journal": entry.get("journal")})
	if not _check("its tab is in tabs.json, bound to the file", not entry.is_empty()):
		return null
	var view: DocView = _main.call("open_document")
	view.disk = FileBinding.of_said(entry.get("disk"))
	view.pending = entry.duplicate()
	await _main.call("_load_journal", view, entry)
	await _frames(4)
	return view
