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
##           says "Red car page" on a title line, so it opens again so called
##           (keepA's rule, kept); its download, Red car page.ldr, says no name
##           of the app's, its file's name saying it (filename).
##   floor   Lighthouse.ldr ("0 Author: Brickworks", no FLOOR line: its open
##           lays the floor) given beside, never edited: its journal is the
##           file byte for byte, and brought back it has no dot (deskcloud,
##           deskwalk026's Lighthouse tab); written again once brought back,
##           still the file, and a part taken off then is the file with that
##           part's line gone and every other byte as it was (deskfloor).
##   update  0.20.6's first start over a Lighthouse tab 0.20.5 kept (written
##           whole: its floor said, its parts in another order): no dot, and
##           read from the file; each real edit to that work keeps the dot.
##   lhsaves Save of Lighthouse.ldr given, with no edit, then with a part
##           taken off: the file left byte for byte, then the file with that
##           part's line gone and every other byte as it was.
##   bundled every model the app ships headed "Author: Brickworks" but
##           Orthanc, given: its work unedited is the file byte for byte, and
##           with a part taken off holds every other part, in place and colour.
##   floorpref   floorrev F1: a floor changed, then made new models' floor:
##           brought back, the dot stays and the floor chosen stands.
##   authorsplit floorrev F2: an author line read apart ("Author:Brickworks",
##           a sub-model's own), its floor changed: the dot stays.
##   gapdirty floorrev's gap: 0.20.5's work of a floor change that new models
##           also start on, left dotted: back dotted on that floor.
## --bytes=DIR writes each Save's bytes there, for a diff between builds, and
## the floor case's kept work.
##
##   tools/probe.sh desk_reopen_probe
##   godot --headless --path . --script src/dev/desk_reopen_probe.gd
extends SceneTree

const WATCHDOG := 1200.0
const CASES := ["home", "beside", "floor", "update", "saves", "lhsaves", "page", "bundled", "floorpref",
	"authorsplit", "gapdirty"]
const FOLDER := "user://desk reopen probe"
## Lighthouse.ldr's journal as 1cfc4e189 kept it, never edited (0.20.5's
## whole write: the floor case's --bytes on that tree).
const WHOLE_KEPT := "res://src/dev/fixtures/lighthouse_kept_whole.ldr"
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


## Lighthouse.ldr (models/lighthouse.ldr: "0 Author: Brickworks", no FLOOR
## line, so its open lays the 32 x 32 its model stands on) given in a tab of
## its own and never edited: its journal is still the file, and brought back
## it has no dot (deskwalk026's Lighthouse tab, dotted after the update and
## after a forced stop: its kept work had the FLOOR line and the parts in
## another order).
func _case_floor() -> void:
	var path: String = _copy("res://models/lighthouse.ldr", "Lighthouse.ldr")
	var placed: int = await _given(path)
	var view: DocView = _docs().active()
	var store: ModelStore = _store()
	_check("Lighthouse.ldr given opens in a tab of its own, its floor laid (%d parts, “%s”)"
		% [placed, store.title], placed > 0 and not store.journal.is_empty() and store.title == "Lighthouse")
	var kept: PackedByteArray = await _work_of(store)
	_keep_bytes(kept, "floor_kept.ldr")
	var differs: String = _differs(kept, path)
	_check("its journal, never edited, is the file byte for byte%s"
		% ("" if differs.is_empty() else ": " + differs), not kept.is_empty() and differs.is_empty())
	var entry: Dictionary = {}
	for said: Variant in (_main.call("_tabs_now") as Dictionary).get("tabs", []):
		var disk: FileBinding = FileBinding.of_said((said as Dictionary).get("disk"))
		if disk != null and disk.path == path:
			entry = said
	_check("...kept in the window's tabs with no dot (%s)" % {"title": entry.get("title"), "dirty": entry.get("dirty")},
		not entry.is_empty() and not bool(entry.get("dirty", true)) and not view.dirty)
	var back: DocView = _main.call("open_document")
	back.disk = FileBinding.of_said(entry.get("disk"))
	back.pending = entry.duplicate()
	var count: int = await _main.call("_load_journal", back, entry)
	_check("brought back as a start brings it: “%s”, %d parts, no dot (unsaved %s)"
		% [back.doc.store.title, count, back.doc.store.has_unsaved_work()],
		count == placed and not back.dirty and not back.doc.store.has_unsaved_work())
	# Written again once brought back (a closed tab reopened writes it so): the
	# file still, as the restore kept the file it read, whoever wrote it.
	var again: ModelStore = back.doc.store
	again.touch()
	var rewritten: PackedByteArray = await _work_of(again)
	differs = _differs(rewritten, path)
	_check("...its work written again from there is still the file byte for byte%s"
		% ("" if differs.is_empty() else ": " + differs), not rewritten.is_empty() and differs.is_empty())
	# And edited from there: the file with the line of the part taken off gone,
	# every other line as the file has it, never the model written whole.
	var bricks: Array = (back.doc as ModelDocument).world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return not again.scenery.has(brick.id))
	_check("a part taken off the tab brought back", not bricks.is_empty()
		and (back.doc as ModelDocument).builder.remove_brick_id((bricks[0] as BrickWorld.Brick).id))
	var edited: PackedByteArray = await _work_of(again)
	_keep_bytes(edited, "floor_edited_kept.ldr")
	_check("...its work is the file with that part's line gone, every other line as the file has it (%d bytes, the file %d)"
		% [edited.size(), FileAccess.get_file_as_bytes(path).size()], _one_part_gone(edited, path))


## The first start of 0.20.6 over a Lighthouse tab 0.20.5 kept: its journal the
## model written whole, the floor its open laid said on a line of its own and
## the parts in another order. The same model as the file: brought back with
## no dot, read from the file (written again, it is the file). Each real edit
## to that work (a part painted, moved, taken off or doubled, put in a step of
## its own, another floor, another name) is not the file: the dot stays.
func _case_update() -> void:
	var path: String = _copy("res://models/lighthouse.ldr", "Lighthouse update.ldr")
	var placed: int = await _given(path)
	var entry: Dictionary = {}
	for said: Variant in (_main.call("_tabs_now") as Dictionary).get("tabs", []):
		var disk: FileBinding = FileBinding.of_said((said as Dictionary).get("disk"))
		if disk != null and disk.path == path:
			entry = said
	_check("Lighthouse update.ldr given opens in a tab of its own (%d parts)" % placed,
		placed > 0 and not entry.is_empty())
	var file: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	# As 0.20.5 kept it: the journal 1cfc4e189 wrote in the floor case (0.20.5's
	# open of it), its floor said after its head, its parts bottom to top.
	var old: PackedStringArray = FileAccess.get_file_as_string(WHOLE_KEPT).split("\n")
	var first: int = 0
	while not old[first].begins_with("1 "):
		first += 1
	var painted: PackedStringArray = old.duplicate()
	painted[first] = "1 4 " + painted[first].substr(painted[first].find(" ", 2) + 1)
	var moved: PackedStringArray = old.duplicate()
	var words: PackedStringArray = moved[first].split(" ")
	words[2] = str(int(words[2]) + 20)
	moved[first] = " ".join(words)
	var gone: PackedStringArray = old.duplicate()
	gone.remove_at(first)
	var doubled: PackedStringArray = old.duplicate()
	doubled.insert(first, old[first])
	var stepped: PackedStringArray = old.duplicate()
	stepped.insert(first + 1, "0 STEP")
	var floored: PackedStringArray = old.duplicate()
	floored[floored.find(ModelFloor.unsaid(false).to_meta())] = ModelFloor.make(ModelFloor.GRID).to_meta()
	var named: PackedStringArray = old.duplicate()
	named[0] = "0 Beacon"
	for variant: Array in [["as 0.20.5 kept it", old, false], ["a part painted", painted, true],
			["a part moved 20 LDU", moved, true], ["a part taken off", gone, true],
			["a part doubled", doubled, true], ["a part in a step of its own", stepped, true],
			["on another floor", floored, true], ["called Beacon", named, true]]:
		var kept: String = _folder.path_join("update %s.ldr" % str(variant[0]))
		var out: FileAccess = FileAccess.open(kept, FileAccess.WRITE)
		out.store_string("\n".join(variant[1] as PackedStringArray))
		out.close()
		var said: Dictionary = entry.duplicate()
		said["journal"] = kept
		var back: DocView = _main.call("open_document")
		back.disk = FileBinding.of_said(said.get("disk"))
		back.pending = said.duplicate()
		var count: int = await _main.call("_load_journal", back, said)
		var dot: bool = back.dirty or back.doc.store.has_unsaved_work()
		if not bool(variant[2]):
			_check("%s: brought back, %d parts, with no dot" % [variant[0], count], count == placed and not dot)
			back.doc.store.touch()
			var rewritten: PackedByteArray = await _work_of(back.doc.store)
			var differs: String = _differs(rewritten, path)
			_check("...read from the file: written again it is the file byte for byte%s"
				% ("" if differs.is_empty() else ": " + differs), differs.is_empty())
		else:
			_check("%s: brought back with the dot (%d parts)" % [variant[0], count], count > 0 and dot)
	_check("the rule alone: the same model, and none of the edits is (ModelStore.same_model)",
		ModelStore.same_model("\n".join(old), "\n".join(file))
		and not [painted, moved, gone, doubled, stepped, floored, named].any(func(lines: PackedStringArray) -> bool:
			return ModelStore.same_model("\n".join(lines), "\n".join(file))))


## Every model the app ships headed "Author: Brickworks" (not Orthanc, for
## time; not car.ldr, James Jessiman's), each given as the person's file: its
## tab's work, never edited, is the file byte for byte; a part taken off, the
## work holds every other part of the file, in place and in colour, and that
## one fewer (sub-models and steps of the app's own written into, not whole).
func _case_bundled() -> void:
	for file: String in DirAccess.get_files_at("res://models"):
		if not file.ends_with(".ldr") or file == "orthanc.ldr" \
				or not FileAccess.get_file_as_string("res://models/" + file).contains("0 Author: Brickworks"):
			continue
		var path: String = _copy("res://models/" + file, "Bundled " + file)
		var placed: int = await _given(path)
		var store: ModelStore = _store()
		var kept: PackedByteArray = await _work_of(store)
		var differs: String = _differs(kept, path)
		_check("%s given (%d parts), never edited: its tab's work is the file byte for byte%s"
			% [file, placed, "" if differs.is_empty() else ": " + differs], placed > 0 and differs.is_empty())
		var world: BrickWorld = (_docs().active().doc as ModelDocument).world
		var off: BrickWorld.Brick = null
		for brick: BrickWorld.Brick in world.bricks():
			if store.scenery.has(brick.id):
				continue
			if off == null or (off.unit != "" and brick.unit == ""):
				off = brick
		if off == null:
			_check("%s: a part to take off" % file, false)
			continue
		var before: Dictionary = _placed_in(FileAccess.get_file_as_string(path), store.library)
		var key: String = "%s|%d" % [off.part_id, off.color_code]
		_check("%s: %s taken off" % [file, key], (_docs().active().doc as ModelDocument).builder.remove_brick_id(off.id))
		var edited: PackedByteArray = await _work_of(store)
		var after: Dictionary = _placed_in(edited.get_string_from_utf8(), store.library)
		var lost: Array = []
		var gained: Array = []
		for placed_at: String in before:
			var fewer: int = int(before[placed_at]) - int(after.get(placed_at, 0))
			if fewer > 0:
				lost.append("%s x%d" % [placed_at, fewer])
		for placed_at: String in after:
			if int(after[placed_at]) > int(before.get(placed_at, 0)):
				gained.append(placed_at)
		_check("...its work holds every other part of the file in place and in colour, that one fewer (lost %s, gained %s)"
			% [lost, gained], lost.size() == 1 and str(lost[0]).begins_with(key + "|") and str(lost[0]).ends_with(" x1")
			and gained.is_empty())


## Each part [param text] places, flattened, by "part|colour|where" -> how many.
static func _placed_in(text: String, library: PartLibrary) -> Dictionary:
	var out: Dictionary = {}
	var model: LdrModel = LdrModel.parse(text, "model")
	if model == null:
		return out
	for placement: LdrModel.Placement in model.flatten(library.parts):
		var at: Transform3D = placement.transform
		var where: String = "%.1f %.1f %.1f %.2f %.2f %.2f %.2f %.2f %.2f" % [at.origin.x, at.origin.y, at.origin.z,
			at.basis.x.x, at.basis.x.y, at.basis.x.z, at.basis.y.x, at.basis.y.y, at.basis.y.z]
		var named: String = "%s|%d|%s" % [placement.part_id, placement.color_code, where]
		out[named] = int(out.get(named, 0)) + 1
	return out


## floorrev F1: Lighthouse.ldr given, its floor changed to a 48 x 48 green
## baseplate, then "Start new models on this floor" (ModelFloor.prefer): the
## work says that floor, the file none. Brought back, the dot stays and it
## stands on the 48 x 48: a floor said in a patch is the person's choice, even
## the one new models start on now. On 81e38d7be: no dot, and the choice lost.
## And the rule alone: a floor said in a patch is not the same model, one an
## older build's whole write said (parts in another order) is.
func _case_floorpref() -> void:
	var path: String = _copy("res://models/lighthouse.ldr", "Lighthouse pref.ldr")
	var placed: int = await _given(path)
	var view: DocView = _docs().active()
	var store: ModelStore = _store()
	var was: ModelFloor = ModelFloor.preferred()
	var chosen: ModelFloor = ModelFloor.make(ModelFloor.BASEPLATE, 48, 48, 2)
	_main.call("choose_floor", chosen)
	await _frames(4)
	_check("Lighthouse pref.ldr given (%d parts), its floor changed to %s: the dot"
		% [placed, store.model_floor.to_meta()], placed > 0 and _dot(view) and store.model_floor.same_as(chosen))
	ModelFloor.prefer(store.model_floor)
	await _work_of(store)
	var entry: Dictionary = _entry_for(path)
	_check("...\"Start new models on this floor\" pressed: the tab keeps the dot (tabs.json dirty %s)"
		% entry.get("dirty"), _dot(view) and bool(entry.get("dirty", false)))
	var back: DocView = await _back(entry)
	_check("brought back as a start brings it: the dot stays (%s) and it stands on the 48 x 48 (%s)"
		% [_dot(back), back.doc.store.model_floor.to_meta()],
		_dot(back) and back.doc.store.model_floor.same_as(chosen))
	ModelFloor.prefer(was)
	var head: String = "0 Plain\n0 Name: plain.ldr\n0 Author: Someone\n\n"
	var a: String = "1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat"
	var b: String = "1 1 40 -24 0 1 0 0 0 1 0 0 0 1 3001.dat"
	var c: String = "1 14 0 -48 0 1 0 0 0 1 0 0 0 1 3003.dat"
	var file: String = head + "\n".join([a, b, c]) + "\n"
	var grid: String = head.replace("\n\n", "\n" + ModelFloor.make(ModelFloor.GRID).to_meta() + "\n\n")
	for pair: Array in [["stepless, two parts swapped", head + "\n".join([b, a, c]) + "\n", true],
			["the grid floor said in a patch, the file's order", grid + "\n".join([a, b, c]) + "\n", false],
			["the grid floor said in a whole write, parts reordered", grid + "\n".join([b, a, c]) + "\n", true]]:
		var said: bool = ModelStore.same_model(str(pair[1]), file)
		_check("same_model(%s) is %s" % [pair[0], said], said == bool(pair[2]))


## floorrev F2: a file whose author line could be read two ways:
## "0 Author:Brickworks", and an MPD whose only "Author: Brickworks" is in a
## sub-model. Since looseask (0f13a186b) whose a file is comes from its own
## model's head alone, so both open as someone else's, on the grid (the MPD
## opened on the preferred floor before). Each floor changed to the one the
## other reading would take for unsaid, the preferred: brought back, the dot
## stays and it stands on the floor chosen. On 81e38d7be: no dot, and the
## floor reverts.
func _case_authorsplit() -> void:
	var lh: String = FileAccess.get_file_as_string("res://models/lighthouse.ldr")
	var nospace: String = lh.replace("0 Author: Brickworks", "0 Author:Brickworks")
	var sub: String = "0 FILE main.ldr\n0 Harbour light\n0 Name: main.ldr\n\n1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n" \
		+ "1 16 0 -48 0 1 0 0 0 1 0 0 0 1 light.ldr\n0 NOFILE\n0 FILE light.ldr\n0 Light\n0 Name: light.ldr\n" \
		+ "0 Author: Brickworks\n\n1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n0 NOFILE\n"
	for variant: Array in [["Author nospace.ldr", nospace, ModelFloor.preferred()],
			["Author in sub.mpd", sub, ModelFloor.preferred()]]:
		var path: String = _folder.path_join(str(variant[0]))
		var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		out.store_string(str(variant[1]))
		out.close()
		var placed: int = await _given(path)
		var view: DocView = _docs().active()
		var store: ModelStore = _store()
		var chosen: ModelFloor = variant[2]
		_check("%s: opened as someone else's (%s), on the grid (%s)" % [variant[0], store.someone_elses,
			store.model_floor.to_meta()], store.someone_elses
			and store.model_floor.same_as(ModelFloor.make(ModelFloor.GRID)))
		if store.model_floor.same_as(chosen):
			_check("%s: opened on %s, the floor to change to is another" % [variant[0], chosen.to_meta()], false)
			continue
		_main.call("choose_floor", chosen)
		await _frames(4)
		await _work_of(store)
		_check("%s (%d parts): the floor changed, the dot" % [variant[0], placed], placed > 0 and _dot(view))
		var back: DocView = await _back(_entry_for(path))
		_check("%s: brought back, the dot stays (%s) and it stands on %s (%s)"
			% [variant[0], _dot(back), chosen.to_meta(), back.doc.store.model_floor.to_meta()],
			_dot(back) and back.doc.store.model_floor.same_as(chosen))


## floorrev's gap: a Lighthouse tab 0.20.5 kept whole after a floor change to
## a 48 x 48 green baseplate that "New models start on" also says: the same
## bytes as its open's own floor, told apart only by its dot (tabs.json's
## dirty). Left dotted, it comes back dotted on the 48 x 48, never taken for the
## file; left with no dot, the file as opened (the update's rule). On
## bf0ef510f the dotted one came back clean, the floor choice gone at the next
## write.
func _case_gapdirty() -> void:
	var path: String = _copy("res://models/lighthouse.ldr", "Lighthouse gap.ldr")
	var placed: int = await _given(path)
	var entry: Dictionary = _entry_for(path)
	var was: ModelFloor = ModelFloor.preferred()
	var chosen: ModelFloor = ModelFloor.make(ModelFloor.BASEPLATE, 48, 48, 2)
	ModelFloor.prefer(chosen)
	var old: String = FileAccess.get_file_as_string(WHOLE_KEPT).replace(
		ModelFloor.make(ModelFloor.BASEPLATE).to_meta(), chosen.to_meta())
	var kept: String = _folder.path_join("gap kept.ldr")
	var out: FileAccess = FileAccess.open(kept, FileAccess.WRITE)
	out.store_string(old)
	out.close()
	_check("Lighthouse gap.ldr given (%d parts); its 0.20.5 work says %s, as new models start"
		% [placed, chosen.to_meta()], placed > 0 and not entry.is_empty() and old.contains(chosen.to_meta()))
	for dirty: bool in [true, false]:
		var said: Dictionary = entry.duplicate()
		said["journal"] = kept
		said["dirty"] = dirty
		var back: DocView = await _back(said)
		if dirty:
			_check("left with its dot: brought back with the dot (tab %s, unsaved work %s), on the 48 x 48 (%s)"
				% [back.dirty, back.doc.store.has_unsaved_work(), back.doc.store.model_floor.to_meta()],
				back.dirty and back.doc.store.has_unsaved_work() and back.doc.store.model_floor.same_as(chosen))
			var work: PackedByteArray = await _work_of(back.doc.store)
			_check("...and its work still says that floor",
				work.get_string_from_utf8().contains(chosen.to_meta()))
		else:
			_check("left with no dot: brought back as the file, no dot (%s)" % _dot(back), not _dot(back))
	ModelFloor.prefer(was)


func _entry_for(path: String) -> Dictionary:
	for said: Variant in (_main.call("_tabs_now") as Dictionary).get("tabs", []):
		var disk: FileBinding = FileBinding.of_said((said as Dictionary).get("disk"))
		if disk != null and disk.path == path:
			return said
	return {}


## The tab of [param entry] brought back as a start brings one (Main._load_journal).
func _back(entry: Dictionary) -> DocView:
	var back: DocView = _main.call("open_document")
	back.disk = FileBinding.of_said(entry.get("disk"))
	back.pending = entry.duplicate()
	back.dirty = bool(entry.get("dirty", false))
	await _main.call("_load_journal", back, entry)
	return back


static func _dot(view: DocView) -> bool:
	return view.dirty or view.doc.store.has_unsaved_work()


## [param bytes] kept in --bytes=DIR as [param named], for a diff between builds.
func _keep_bytes(bytes: PackedByteArray, named: String) -> void:
	if _bytes_to.is_empty():
		return
	var out: FileAccess = FileAccess.open(_bytes_to.path_join(named), FileAccess.WRITE)
	if out != null:
		out.store_buffer(bytes)
		out.close()


## Whether [param bytes] are the file at [param path] with one part's line
## taken out and nothing else changed: each other line as it was, in its place.
static func _one_part_gone(bytes: PackedByteArray, path: String) -> bool:
	var file: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	var now: PackedStringArray = bytes.get_string_from_utf8().split("\n")
	if now.size() != file.size() - 1:
		return false
	var at: int = 0
	while at < now.size() and now[at] == file[at]:
		at += 1
	if not file[at].strip_edges().begins_with("1 "):
		return false
	file.remove_at(at)
	return now == file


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
	var called: String = ModelBar.file_title(path)
	_check("%s: the app's own copy is called %s on its title line, so File › Open opens it so: %s"
		% [tag, called, ModelStore.title_in(app.get_string_from_utf8(), copy.get_file())],
		ModelStore.title_in(app.get_string_from_utf8(), copy.get_file()) == called)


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


## Lighthouse.ldr (the app wrote it: "0 Author: Brickworks") given, saved with
## no edit, then with a part taken off: the file left as it was, then the file
## with that part's line gone and every other byte as it was (deskfloor; up to
## it the edited Save wrote the model whole, its floor said on a line of its
## own).
func _case_lhsaves() -> void:
	var path: String = _copy("res://models/lighthouse.ldr", "Lighthouse saves.ldr")
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var placed: int = await _given(path)
	_check("Lighthouse saves.ldr given opens (%d parts)" % placed, placed > 0)
	await _save_of(path, "lh_unedited")
	_check("lh_unedited: the file left byte for byte", FileAccess.get_file_as_bytes(path) == bytes)
	var store: ModelStore = _store()
	var bricks: Array = (_docs().active().doc as ModelDocument).world.bricks().filter(
		func(brick: BrickWorld.Brick) -> bool: return not store.scenery.has(brick.id))
	var hand: Builder = (_docs().active().doc as ModelDocument).builder
	_check("a part taken off", not bricks.is_empty() and hand.remove_brick_id((bricks[0] as BrickWorld.Brick).id))
	await _frames(4)
	var original: String = _folder.path_join("Lighthouse saves before.ldr")
	var out: FileAccess = FileAccess.open(original, FileAccess.WRITE)
	out.store_buffer(bytes)
	out.close()
	await _save_of(path, "lh_edited")
	_check("lh_edited: the file holds one part fewer (%d bytes, it was %d), every other line as it was"
		% [FileAccess.get_file_as_bytes(path).size(), bytes.size()],
		_one_part_gone(FileAccess.get_file_as_bytes(path), original))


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
	# As File › Export writes it (ModelBar.export_now): opened again from that
	# file, it is called by the file's name.
	var download: String = await store.text_for_file(store.title_given(store.title), "Writing the download…")
	_check("...and its download, %s, says no name of the app's: %s" % [SubmodelFile.named(_bar.model_name(),
		_bar.ldraw_extension()), _titles_in(download.to_utf8_buffer())],
		_titles_in(download.to_utf8_buffer()).is_empty()
		and SubmodelFile.named(_bar.model_name(), _bar.ldraw_extension()) == "Red car page.ldr")
