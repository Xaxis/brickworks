## A part its file gives colour 16 is written in 16 when the model is written
## whole, as long as nobody painted it (colour16, uxplan15).
##
##   godot --headless --path . --script src/dev/colour16_probe.gd
##   tools/probe.sh colour16_probe
##
## In LDraw a part in colour 16 takes the colour of whatever places it, and
## experts' files use it all through their sub-models. Brickworks read such a
## part in the colour it showed, and a whole write wrote that colour: in
## expert_order.mpd (round fifteen's walk) the cab's Z Chassis made a copy of
## its own (Build › Make this copy unique) wrote a wheels' "1 16 ... 4600.dat"
## as "1 0 ...", and the cab's "1 4 ... z chassis.ldr" as "1 16 ...".
##
## Each case writes a file whole and holds what it writes to the file line
## for line, by sub-model, part name and place: every placing line's colour
## as the file said it, and opened again, every part in the colour, place and
## number it had.
## - unique: expert_order.mpd, the cab's Z Chassis made unique: the 4600
##   keeps 16, the reference to the new sub-model keeps the file's 4;
## - whole: expert_order.mpd, expert_meta.mpd (16 at the top, 24, a
##   !COLOUR of the file's own, a direct colour) and colour16_nest.mpd (16
##   three deep, a sub-model placed in two colours, one placed in a colour
##   of the file's own and mirrored) written whole as no patch can say;
## - nest_unique: colour16_nest.mpd's second seat made unique: the new
##   section's 16 is 16, and its reference the file's 14;
## - paint: the 4600 painted red, then the cab's Z Chassis made unique: that
##   line alone changes, to 4; and the nest's cab painted blue: its line alone;
## - duplicate: the nest's first seat duplicated into the cab: the new line
##   places it in 14, and the seat's 16 stays 16;
## - drag, dupinto (colour16review F1): colour16_drag.mpd's red wing, at the
##   top, dragged in the model tree into the blue car of two (one red, one
##   blue), and duplicated into it while editing inside it. Its copy in the
##   red car follows; the car's section places the wing once, so the line
##   the blue car's wing reads its 16 through is its twin's. Save's text and
##   the file written whole, opened again: every part in its colour (the
##   red wing's 16 came back blue);
## - drag16 (colour16review LOW 1): the same with the top wing placed in 16
##   (black): the copy that follows into the red car is placed in the colour
##   the wing's parts of 16 show, black or 16, not the blue car's (written
##   "1 1"), and both writes reopen as they were;
## - kept: the autosave on, as in a person's app (a probe's store keeps
##   nothing, Main._build_ui). expert_order.mpd, colour16_edge.mpd (16 and 24
##   in a sub-model placed twice, and in one nested in it) and expert_meta.mpd
##   each opened from disk as File › Open opens one, edited so it is written
##   whole (a copy made unique; meta's 3005 painted blue, every write of it
##   whole by write_over_files), and every write held
##   to the file: the autosave a few seconds on, every other model file the
##   data folder was given, Export, the autosave reopened as a start reopens
##   it (ModelStore.restore) and exported, and Save. None writes 16 or 24 as
##   another colour; meta's 3005 line alone changes.
## COLOUR16_CASES=unique,paint for some; COLOUR16_FILES=a.mpd,b.ldr writes
## those whole too; COLOUR16_OUT=DIR keeps each text written there.
extends SceneTree

const ORDER := "res://src/dev/fixtures/expert_order.mpd"
const META := "res://src/dev/fixtures/colour16_meta.mpd"
const NEST := "res://src/dev/fixtures/colour16_nest.mpd"
const EDGE := "res://src/dev/fixtures/colour16_edge.mpd"
const DRAG := "res://src/dev/fixtures/colour16_drag.mpd"
const CASES: Array = ["unique", "whole", "nest_unique", "paint", "duplicate", "drag", "dupinto", "drag16",
	"kept"]

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _bar: ModelBar
var _out: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	# Its prefs kept in the run's own data folder, as a person's app keeps them
	# (tools/probe.sh gives it one), for the kept case's autosave.
	var data: String = OS.get_environment("XDG_DATA_HOME")
	ShellPrefs.kept_by_a_check = not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()
	await process_frame
	_out = OS.get_environment("COLOUR16_OUT")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	var asked: String = OS.get_environment("COLOUR16_CASES")
	for name: String in CASES:
		if not asked.is_empty() and not name in asked.split(","):
			continue
		match name:
			"unique": await _case_unique()
			"whole": await _case_whole()
			"nest_unique": await _case_nest_unique()
			"paint": await _case_paint()
			"duplicate": await _case_duplicate()
			"drag": await _case_drag()
			"dupinto": await _case_dupinto()
			"drag16": await _case_drag16()
			"kept": await _case_kept()
	print("")
	print("colour16 probe: %s" % ("all checks passed" if _failures == 0
		else "%d checks failed" % _failures))
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


func _case_unique() -> void:
	print("\nunique: expert_order.mpd, the cab's Z Chassis made unique")
	var text: String = FileAccess.get_file_as_string(ORDER)
	var written: String = await _unique_written(text, "z chassis", 1, "afresh_order.mpd")
	if written.is_empty():
		return
	var line: String = _line_in(written, "a wheels.ldr", "4600.dat")
	_check("the 4600 in a wheels is written in 16: %s" % line, _colour_of(line) == "16")
	_check("...every line the file had in the colour it said%s" % _changes_said(text, written),
		_changes(text, written).is_empty())
	var cab: String = _line_in(written, "m cab.ldr", "z_chassis_2.ldr")
	_check("the cab's reference to its own Z Chassis keeps the file's 4: %s" % cab,
		_colour_of(cab) == "4")
	await _reopened(written)


func _case_whole() -> void:
	ModelStore.write_over_files = false
	var paths: Array = [ORDER, META, NEST]
	# And any other files to write so, by their paths (round fifteen's seven).
	for more: String in OS.get_environment("COLOUR16_FILES").split(",", false):
		paths.append(more)
	for path: String in paths:
		var name: String = path.get_file()
		print("\nwhole: %s written whole" % name)
		var text: String = FileAccess.get_file_as_string(path)
		await _open(text, name.get_basename())
		var before: Array = _every_part()
		var written: String = _store.saved_text()
		_keep("whole_" + name, written)
		_check("written whole (%s)" % str(_store.get("last_whole")), not str(_store.get("last_whole")).is_empty())
		if path in [ORDER, META, NEST]:
			_check("...every line the file had in the colour it said%s" % _changes_said(text, written),
				_changes(text, written).is_empty())
		else:
			# A line written elsewhere (a flexible part laid anew) is said, not
			# counted: the bar is the colour of every line paired.
			var changes: Array = _changes(text, written)
			var apart: Array = changes.filter(func(said: String) -> bool:
				return said.ends_with("not written at its place"))
			var recoloured: Array = changes.filter(func(said: String) -> bool:
				return not said.ends_with("not written at its place"))
			_check("...every line the file had in the colour it said, %d of its %d placing lines not paired by place%s"
				% [apart.size(), _placing_count(text), "" if recoloured.is_empty()
				else " (%s)" % "; ".join(recoloured.slice(0, 12))], recoloured.is_empty())
		await _reopened(written, before)
	ModelStore.write_over_files = true


func _case_nest_unique() -> void:
	print("\nnest_unique: colour16_nest.mpd, the second seat made unique")
	var text: String = FileAccess.get_file_as_string(NEST)
	var written: String = await _unique_written(text, "seat", 1, "afresh_nest.mpd")
	if written.is_empty():
		return
	_check("...every line the file had in the colour it said%s" % _changes_said(text, written),
		_changes(text, written).is_empty())
	var seat: String = _line_in(written, "seat_2.ldr", "3024.dat")
	_check("the new seat's first 3024 is written in 16: %s" % seat, _colour_of(seat) == "16")
	var placed: String = _line_in(written, "cab.ldr", "seat_2.ldr")
	_check("...and its reference in the file's 14: %s" % placed, _colour_of(placed) == "14")
	await _reopened(written)


## Painted, then written whole: the painted line alone changes colour.
func _case_paint() -> void:
	print("\npaint: the 4600 painted red, then the cab's Z Chassis made unique")
	var text: String = FileAccess.get_file_as_string(ORDER)
	await _open(text, "Tow Truck")
	var wheel: BrickWorld.Brick = _brick_in("a wheels", "4600")
	if not _check("a wheels' 4600 found", wheel != null):
		return
	_paint(wheel, 4)
	await _frames(10)
	var written: String = await _unique_written("", "z chassis", 1, "painted_order.mpd")
	var changes: Array = _changes(text, written)
	_check("only the 4600 changes, 16 to 4%s" % _changes_said(text, written),
		changes == ["a wheels.ldr 4600.dat: 16 -> 4"])
	await _reopened(written)

	print("\npaint: the nest's cab painted blue, then the second seat made unique")
	text = FileAccess.get_file_as_string(NEST)
	await _open(text, "truck")
	var top: BrickWorld.Brick = _brick_in("cab", "3003")
	if not _check("the cab's 3003 found", top != null):
		return
	_paint(top, 1)
	await _frames(10)
	written = await _unique_written("", "seat", 1, "painted_nest.mpd")
	changes = _changes(text, written)
	_check("only the cab's 3003 changes, 16 to 1%s" % _changes_said(text, written),
		changes == ["cab.ldr 3003.dat: 16 -> 1"])
	await _reopened(written)


## A copy put down the file has no line for: the nest's first seat duplicated
## into the cab beside the two, the file written whole. Its line says the 14
## its twins show their parts of 16 in, and the seat's 16 stays 16.
func _case_duplicate() -> void:
	print("\nduplicate: the nest's first seat duplicated into the cab")
	var text: String = FileAccess.get_file_as_string(NEST)
	await _open(text, "truck")
	_shell.assemblies.leave_to("cab#1")
	_builder.clear_selection()
	for brick_id: int in _shell.assemblies.ids_under("cab#1/seat#1"):
		_builder.selection[brick_id] = true
	_builder.selection_changed.emit(_builder.selection.size())
	(_main.get("_verbs") as EditVerbs).duplicate_selection(false)
	var put: int = await _put_down()
	_shell.assemblies.leave_to("")
	_main.call("_on_model_edited")
	await _frames(10)
	var seats: Array = _copies_of("seat")
	if not _check("a seat duplicated and put down (#%d): %s" % [put, str(seats)], put != 0 and seats.size() == 3):
		return
	ModelStore.write_over_files = false
	var written: String = _store.saved_text()
	ModelStore.write_over_files = true
	_keep("duplicated_nest.mpd", written)
	_check("...every line the file had in the colour it said%s" % _changes_said(text, written),
		_changes(text, written).is_empty())
	var placing: Array = []
	for row: Array in _placing(written).get("cab.ldr", []):
		if row[0] == "seat.ldr":
			placing.append(row[3])
	_check("the cab places three seats, each in 14: %s" % str(placing), placing.size() == 3
		and placing.all(func(line: String) -> bool: return _colour_of(line) == "14"))
	await _reopened(written)


## The red wing dragged in the model tree into the blue car (as Outliner's
## drop moves it: Assemblies.move_into, then the edit heard).
func _case_drag() -> void:
	print("\ndrag: colour16_drag.mpd's red wing dragged into the blue car")
	var text: String = FileAccess.get_file_as_string(DRAG)
	await _open(text, "drag")
	var cars: Array = _copies_of("car")
	var wings: Array = _copies_of("wing")
	if not _check("two cars and a wing: %s %s" % [str(cars), str(wings)], cars.size() == 2 and wings.size() == 1):
		return
	var moved: String = _shell.assemblies.move_into(wings[0], cars[1])
	_shell.verbs.edited.call()
	await _frames(30)
	_check("the wing moved into %s (%s): wings %s" % [cars[1], moved, str(_copies_of("wing"))],
		not moved.is_empty() and _copies_of("wing").size() == 2)
	await _both_reopened("drag", text)


## The wing placed in 16 at the top (black there) dragged into the blue car:
## its copy that follows into the red car is placed by a line in the colour
## its parts of 16 show, never the blue the dragged copy's own line would give
## it in the blue car.
func _case_drag16() -> void:
	print("\ndrag16: colour16_drag.mpd's wing placed in 16 (black) dragged into the blue car")
	var text: String = FileAccess.get_file_as_string(DRAG).replace(
		"1 4 0 0 160 1 0 0 0 1 0 0 0 1 wing.ldr", "1 16 0 0 160 1 0 0 0 1 0 0 0 1 wing.ldr")
	if not _check("the wing placed in 16", text.contains("1 16 0 0 160 1 0 0 0 1 0 0 0 1 wing.ldr")):
		return
	await _open(text, "drag16")
	var cars: Array = _copies_of("car")
	var wings: Array = _copies_of("wing")
	if not _check("two cars and a wing: %s %s" % [str(cars), str(wings)], cars.size() == 2 and wings.size() == 1):
		return
	var moved: String = _shell.assemblies.move_into(wings[0], cars[1])
	_shell.verbs.edited.call()
	await _frames(30)
	_check("the wing moved into %s (%s): wings %s" % [cars[1], moved, str(_copies_of("wing"))],
		not moved.is_empty() and _copies_of("wing").size() == 2)
	var saved: String = _store.saved_text()
	var line: String = _line_in(saved, "car.ldr", "wing.ldr")
	_check("the red car's wing placed in the colour its parts of 16 show (0, or 16): %s" % line,
		_colour_of(line) in ["0", "16"])
	await _both_reopened("drag16", text)


## The red wing duplicated into the blue car while editing inside it.
func _case_dupinto() -> void:
	print("\ndupinto: colour16_drag.mpd's red wing duplicated into the blue car")
	var text: String = FileAccess.get_file_as_string(DRAG)
	await _open(text, "dupinto")
	var cars: Array = _copies_of("car")
	var wings: Array = _copies_of("wing")
	if not _check("two cars and a wing: %s %s" % [str(cars), str(wings)], cars.size() == 2 and wings.size() == 1):
		return
	_shell.assemblies.leave_to(cars[1])
	_builder.clear_selection()
	for brick_id: int in _shell.assemblies.ids_under(wings[0]):
		_builder.selection[brick_id] = true
	_builder.selection_changed.emit(_builder.selection.size())
	(_main.get("_verbs") as EditVerbs).duplicate_selection(false)
	var put: int = await _put_down()
	_shell.assemblies.leave_to("")
	_main.call("_on_model_edited")
	await _frames(30)
	_check("the wing duplicated into %s (#%d): wings %s" % [cars[1], put, str(_copies_of("wing"))],
		put != 0 and _copies_of("wing").size() == 3)
	await _both_reopened("dupinto", text)


## What Save writes and the model written whole, each opened again: every
## part in the colour and place it had. The colour words against the file
## [param text] said, not judged: a part whose copies read their 16 in two
## colours is written in its own.
func _both_reopened(name: String, text: String) -> void:
	var before: Array = _every_part()
	var saved: String = _store.saved_text()
	var how: String = str(_store.get("last_whole"))
	ModelStore.write_over_files = false
	var whole: String = _store.saved_text()
	ModelStore.write_over_files = true
	_keep(name + "_saved.mpd", saved)
	_keep(name + "_whole.mpd", whole)
	print("    Save writes it %s; colour words against the file: Save%s, whole%s" % [
		"as a patch" if how.is_empty() else "whole (%s)" % how,
		_changes_said(text, saved), _changes_said(text, whole)])
	await _reopened(saved, before)
	await _reopened(whole, before)


func _case_kept() -> void:
	if not ShellPrefs.kept_by_a_check:
		_check("kept: run in a data folder of its own (tools/probe.sh), or it writes this machine's autosave",
			false)
		return
	for job: Array in [[ORDER, "z chassis", ""], [EDGE, "boom", ""], [META, "", "3005"]]:
		await _kept_file(job[0], job[1], job[2])


## [param fixture] opened from disk with the autosave on, the second copy of
## [param unique] made unique, or else part [param paint] painted 1, and
## every write of it held to the file.
func _kept_file(fixture: String, unique: String, paint: String) -> void:
	var name: String = fixture.get_file()
	print("\nkept: %s opened from disk, the autosave on" % name)
	var text: String = FileAccess.get_file_as_string(fixture)
	var dir: String = ProjectSettings.globalize_path("user://colour16_kept/")
	DirAccess.make_dir_recursive_absolute(dir)
	var path: String = dir.path_join(name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var store: ModelStore = _main.get("_store")
	store.keeps = true
	# A paint a patch could say: every write of it whole, as no patch can say.
	ModelStore.write_over_files = not unique.is_empty()
	_main.call("clear_model")
	await _frames(4)
	var placed: int = await _bar.open_with_progress(path)
	_bar.opened.emit(placed)
	await _settle()
	if not _check("%s opened from %s, the autosave on (%s): %d parts" % [name, path, str(store.keeps), placed],
			placed > 0 and store.keeps):
		store.keeps = false
		ModelStore.write_over_files = true
		return
	var since: int = await _next_second()
	var want: Array = []
	if not unique.is_empty():
		var copies: Array = _copies_of(unique)
		var made: String = _shell.verbs.make_unique(copies[1]) if copies.size() > 1 else ""
		_check("%s's %s made unique (%s)" % [name, str(copies.slice(1, 2)), made], not made.is_empty())
	else:
		var brick: BrickWorld.Brick = null
		for each: BrickWorld.Brick in _world.bricks():
			if each.part_id == paint:
				brick = each
		if not _check("%s's %s found" % [name, paint], brick != null):
			store.keeps = false
			ModelStore.write_over_files = true
			return
		want = ["%s %s.dat: %d -> 1" % [text.get_slice("\n", 0).trim_prefix("0 FILE ").strip_edges().to_lower(),
			paint, brick.color_code]]
		_paint(brick, 1)
	# The autosave writes a moment after the change settles (AUTOSAVE_DELAY_MS).
	await _frames(30)
	await create_timer(3.5).timeout
	await _frames(10)
	var auto: String = store.write_now()
	_kept_write("the autosave (%s)" % auto.get_file(), text, FileAccess.get_file_as_string(auto), want)
	for other: String in _written_since(since, text):
		if other != auto:
			_kept_write("a model file the data folder was given (%s)" % other.get_file(), text,
				FileAccess.get_file_as_string(other), want)
	var out: String = dir.path_join("export_" + name)
	_check("Export to %s" % out.get_file(), store.export_to(out, store.title))
	_kept_write("Export", text, FileAccess.get_file_as_string(out), want)
	# The autosave reopened, as a start brings the tab's work back.
	var before: Array = _every_part()
	var back: int = store.restore()
	await _settle()
	await _frames(30)
	var now: Array = _every_part()
	_check("the autosave reopened (%d): the same %d parts, each its colour and place" % [back, before.size()],
		now == before)
	var again: String = dir.path_join("export_reopened_" + name)
	_check("...and exported to %s" % again.get_file(), store.export_to(again, store.title))
	_kept_write("Export of the autosave reopened", text, FileAccess.get_file_as_string(again), want)
	# Save, where Save writes it: every model file it gave the data folder.
	var saving: int = await _next_second()
	var saved: bool = await _bar.call("_on_save")
	await _frames(10)
	var wrote: Array = _written_since(saving, text).filter(func(each: String) -> bool:
		return not each.get_file().begins_with("export_"))
	_check("Save (%s) wrote %s" % [str(saved), str(wrote.map(func(each: String) -> String:
		return each.get_file()))], saved and not wrote.is_empty())
	# And every model file written since the edit, those the reopen set aside
	# and Save wrote among them.
	for each: String in _written_since(since, text):
		if not each.get_file().begins_with("export_"):
			_kept_write("written since the edit: %s" % each.trim_prefix(
				ProjectSettings.globalize_path("user://")), text, FileAccess.get_file_as_string(each), want)
	store.keeps = false
	ModelStore.write_over_files = true


## One write of the kept case held to the file it was opened from: every
## line the file had in the colour it said, but [param want]; a 4600 in 16
## and a new copy's 16 and 24 as they were.
func _kept_write(what: String, was: String, now: String, want: Array) -> void:
	_check("%s: every line the file had in the colour it said%s%s" % [what,
		"" if want.is_empty() else ", but %s" % str(want), _changes_said(was, now)],
		not now.is_empty() and _changes(was, now) == want)
	if was.contains("4600.dat"):
		var line: String = _line_in(now, "a wheels.ldr", "4600.dat")
		_check("...the 4600 in 16: %s" % line, _colour_of(line) == "16")
	if was.contains("boom.ldr") and now.contains("boom_2.ldr"):
		var plate: String = _line_in(now, "boom_2.ldr", "3024.dat")
		var brick: String = _line_in(now, "boom_2.ldr", "3001.dat")
		_check("...the new boom 2's 3001 in 16 and 3024 in 24: %s / %s" % [brick, plate],
			_colour_of(brick) == "16" and _colour_of(plate) == "24")


## The first Unix second after every write so far, once the clock is in it.
## A file's time is a whole second: meta's copy, written here and opened in
## under one, read as a file the app wrote after the edit, unchanged, and
## failed two nightlies (nightreds). Save's own second caught the reopen's.
func _next_second() -> int:
	var now: int = int(Time.get_unix_time_from_system())
	while int(Time.get_unix_time_from_system()) == now:
		await process_frame
	return now + 1


## Each model file under the run's data folder written at or after [param
## since] (Unix seconds) whose text has [param text]'s first line: the
## autosave, a copy the store keeps, a model set aside, a save.
func _written_since(since: int, text: String) -> Array:
	var head: String = text.get_slice("\n", 0).strip_edges()
	var out: Array = []
	var todo: Array = [ProjectSettings.globalize_path("user://")]
	while not todo.is_empty():
		var folder: String = todo.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			todo.append(folder.path_join(sub))
		for each: String in DirAccess.get_files_at(folder):
			var at: String = folder.path_join(each)
			if not each.get_extension().to_lower() in ["ldr", "mpd"] or FileAccess.get_modified_time(at) < since:
				continue
			if FileAccess.get_file_as_string(at).contains(head):
				out.append(at)
	out.sort()
	return out


## The held copy put down beside the model, as a click would (as
## copyfaults_probe puts one down). Its first part's id, 0 for none.
func _put_down() -> int:
	var carry: Carry = _builder.carrying
	if carry == null:
		return 0
	var low := Vector3(INF, INF, INF)
	var high := -low
	for brick: BrickWorld.Brick in _world.bricks():
		low = low.min(brick.transform.origin)
		high = high.max(brick.transform.origin)
	var room: float = 4.0 * BrickLattice.STUD
	carry.stand_where_lifted(_builder.lattice, _builder)
	carry.pin()
	for k: int in 6:
		var by := Vector3(high.x - low.x + room * (k + 1), 0.0, 0.0)
		if carry.show_moved(Transform3D(Basis.IDENTITY, by), _builder.lattice, _builder):
			var put: int = _builder.place()
			await _frames(4)
			_builder.cancel_carry()
			return put
	_builder.cancel_carry()
	return 0


## [param text] opened (none: the model as it is), the copy number [param
## which] (0 the first) of the sub-model [param name] made unique as the menu
## makes it, and what Save writes: "" where it could not.
func _unique_written(text: String, name: String, which: int, kept: String) -> String:
	if not text.is_empty():
		await _open(text, "model")
	var copies: Array = _copies_of(name)
	if not _check("%s placed %d times %s" % [name, copies.size(), str(copies)], copies.size() > which):
		return ""
	var made: String = _shell.verbs.make_unique(copies[which])
	await _frames(30)
	await create_timer(1.5).timeout
	await _frames(10)
	var written: String = _store.saved_text()
	_keep(kept, written)
	_check("%s made unique (%s): written whole (%s)" % [copies[which], made, str(_store.get("last_whole"))],
		not made.is_empty() and not str(_store.get("last_whole")).is_empty())
	return written


## [param written] opened again: every part in the colour, place and number
## the model had ([param before], else the model as it is now).
func _reopened(written: String, before: Array = []) -> void:
	var had: Array = before if not before.is_empty() else _every_part()
	await _open(written, "again")
	var now: Array = _every_part()
	var count: Dictionary = {}
	for row: String in had:
		count[row] = int(count.get(row, 0)) + 1
	var came: Array = []
	for row: String in now:
		if int(count.get(row, 0)) > 0:
			count[row] = int(count[row]) - 1
		else:
			came.append(row)
	var gone: Array = count.keys().filter(func(row: String) -> bool: return int(count[row]) > 0)
	_check("opened again: the same %d parts, each its colour and place%s" % [had.size(),
		"" if gone.is_empty() and came.is_empty() else " (had %s, now %s)" % [str(gone.slice(0, 6)),
		str(came.slice(0, 6))]], had.size() == now.size() and gone.is_empty() and came.is_empty())


func _paint(brick: BrickWorld.Brick, colour: int) -> void:
	_builder.clear_selection()
	_builder.selection = {brick.id: true}
	_builder.selection_changed.emit(1)
	_builder.paint_selection(colour)
	_main.call("_on_model_edited")
	_builder.clear_selection()


## Each part as "part cCOLOUR x y z", sorted.
func _every_part() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		var at: Vector3 = brick.transform.origin
		out.append("%s c%d %.1f %.1f %.1f" % [brick.part_id, brick.color_code, at.x, at.y, at.z])
	out.sort()
	return out


## The first part [param part] in a copy of [param name] (lower case).
func _brick_in(name: String, part: String) -> BrickWorld.Brick:
	for path: String in _copies_of(name):
		for brick: BrickWorld.Brick in _shell.assemblies.bricks_under(path):
			if brick.part_id == part and Assemblies.path_of(brick) == path:
				return brick
	return null


## Each copy of the sub-model [param name] (lower case), by its path,
## outermost first.
func _copies_of(name: String) -> Array:
	var out: Array = []
	for path: String in _shell.assemblies.paths():
		var last: String = path.get_slice("/", path.get_slice_count("/") - 1)
		if last.get_slice("#", 0).to_lower() == name:
			out.append(path)
	out.sort_custom(func(a: String, b: String) -> bool:
		return (a.get_slice_count("/") < b.get_slice_count("/")
			or a.get_slice_count("/") == b.get_slice_count("/") and a < b))
	return out


## Each placing line of [param text], by its sub-model (lower case): [the
## name it places, lower case, its numbers rounded, its colour word, the line,
## its number in the text].
static func _placing(text: String) -> Dictionary:
	var out: Dictionary = {}
	var section: String = ""
	var count: int = 0
	for raw: String in text.replace("\r\n", "\n").split("\n"):
		var words: PackedStringArray = raw.replace("\t", " ").strip_edges().split(" ", false)
		if words.size() >= 3 and words[0] == "0" and words[1] == "FILE":
			section = " ".join(words.slice(2)).to_lower()
			continue
		if words.size() < 15 or words[0] != "1":
			continue
		var numbers := PackedStringArray()
		for k: int in range(2, 14):
			var value: float = snappedf(words[k].to_float(), 0.001)
			numbers.append("%.3f" % (0.0 if absf(value) < 0.0005 else value))
		if not out.has(section):
			out[section] = []
		(out[section] as Array).append([" ".join(words.slice(14)).to_lower(), " ".join(numbers),
			words[1].to_upper(), raw.strip_edges(), count])
		count += 1
	return out


## Each line of [param was] whose colour [param now] says otherwise, in the
## same sub-model at the same place: "section name: was -> now". Paired by
## name and place, else by place alone (a reference to a sub-model renamed).
static func _changes(was: String, now: String) -> Array:
	var a: Dictionary = _placing(was)
	var b: Dictionary = _placing(now)
	var out: Array = []
	for section: String in a:
		# Their lines not yet paired, by name and place, and by place alone.
		var named: Dictionary = {}
		var placed: Dictionary = {}
		for row: Array in b.get(section, []):
			_add_to(named, "%s|%s" % [row[0], row[1]], row)
			_add_to(placed, row[1], row)
		var taken: Dictionary = {}
		var left: Array = []
		for row: Array in a[section]:
			var hit: Variant = _first_free(named.get("%s|%s" % [row[0], row[1]], []), taken)
			if hit == null:
				left.append(row)
				continue
			if hit[2] != row[2]:
				out.append("%s %s: %s -> %s" % [section, row[0], row[2], hit[2]])
		for row: Array in left:
			var hit: Variant = _first_free(placed.get(row[1], []), taken)
			if hit == null:
				out.append("%s %s: not written at its place" % [section, row[0]])
				continue
			if hit[2] != row[2]:
				out.append("%s %s (now %s): %s -> %s" % [section, row[0], hit[0], row[2], hit[2]])
	return out


static func _placing_count(text: String) -> int:
	var count: int = 0
	for rows: Variant in _placing(text).values():
		count += (rows as Array).size()
	return count


static func _add_to(table: Dictionary, key: String, row: Array) -> void:
	if not table.has(key):
		table[key] = []
	(table[key] as Array).append(row)


## The first of [param rows] not in [param taken] (by each row's number,
## its last), marked taken; null for none.
static func _first_free(rows: Array, taken: Dictionary) -> Variant:
	for row: Array in rows:
		if not taken.has(row[4]):
			taken[row[4]] = true
			return row
	return null


static func _changes_said(was: String, now: String) -> String:
	var changes: Array = _changes(was, now)
	return "" if changes.is_empty() else " (%s)" % "; ".join(changes)


## The first line of [param text]'s sub-model [param section] placing
## [param name] (lower case), "" for none.
static func _line_in(text: String, section: String, name: String) -> String:
	for row: Array in _placing(text).get(section, []):
		if row[0] == name:
			return row[3]
	return ""


static func _colour_of(line: String) -> String:
	var words: PackedStringArray = line.replace("\t", " ").split(" ", false)
	return words[1] if words.size() > 1 else ""


## [param text] kept as [param name] in COLOUR16_OUT, for tripdiff.py.
func _keep(name: String, text: String) -> void:
	if _out.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_out)
	var file := FileAccess.open(_out.path_join(name), FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("    written to %s" % _out.path_join(name))


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _open(text: String, name: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	var opened: Dictionary = await _bar.open_text_with_progress(text, name)
	_bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(20)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
