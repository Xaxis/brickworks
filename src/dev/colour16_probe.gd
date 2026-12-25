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
##   places it in 14, and the seat's 16 stays 16.
## COLOUR16_CASES=unique,paint for some; COLOUR16_FILES=a.mpd,b.ldr writes
## those whole too; COLOUR16_OUT=DIR keeps each text written there.
extends SceneTree

const ORDER := "res://src/dev/fixtures/expert_order.mpd"
const META := "res://src/dev/fixtures/colour16_meta.mpd"
const NEST := "res://src/dev/fixtures/colour16_nest.mpd"
const CASES: Array = ["unique", "whole", "nest_unique", "paint", "duplicate"]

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


func _open(text: String, name: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	var opened: Dictionary = await _bar.open_text_with_progress(text, name)
	_bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(20)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
