## wholewrite: what a whole write (a model written afresh, not patched) does to
## a person's file.
##
##   flex      8063-1, 10179-1 and 10283-1 (vendor/omr/files) written whole: every
##             LDCad path the file has (a chain, a hose, a flexible axle, a
##             spring and its mesh) comes back as LDCad wrote it, its section
##             byte for byte and each line placing it as the file has it, and
##             no "-flex.dat" section of the app's beside it; opened again, the
##             same parts in the same colours and places. Before: 8063-1's chain
##             links 16 -> 72 and their references 72 -> 16, the hoses' and
##             axles' references 16 at the model's origin, each section one
##             "-flex.dat" line and LDCad's lines gone (#456).
##   flexedit  8063-1 with one chain link painted, written whole: that chain is
##             written from its parts, placed by its line, its other links in 16;
##             every other path as LDCad wrote it, and opened again the same
##             parts in the same colours and places.
##   flexunique 8063-1's trailer made unique (the edit that most often writes a
##             file whole): every path still as LDCad wrote it, the chains
##             placed by the file's lines in the trailer's new section.
##   cycle     c16r2's fuzz round 106: a copy moved into a copy of the sub-model
##             it is in, then another copy of it moved inside that one. The
##             second is refused ("inside another copy of itself"): moved, the
##             copies following it took two parts nobody moved out of the model,
##             the one it stood on among them, and the file written whole
##             reopened standing 16 LDU lower (#463). Written whole and opened
##             again, every part where it was.
##
## WHOLEWRITE_CASES=flex,cycle for some (flex, flexedit, flexunique, cycle); WHOLEWRITE_FILES=a.mpd,b.mpd for other
## files in flex; WHOLEWRITE_OUT=DIR keeps each text written, for tripdiff.py.
##
##   tools/probe.sh wholewrite_probe
##   godot --headless --path . --script src/dev/wholewrite_probe.gd
extends SceneTree

const CASES: Array = ["flex", "flexedit", "flexunique", "cycle"]
const OMR := "res://vendor/omr/files/"
const FLEX_FILES: Array = ["8063-1.mpd", "10179-1.mpd", "10283-1.mpd"]

const HEAD := "0 FILE %s\n0 %s\n0 Name: %s\n0 Author: Expert Builder [expert]\n\n"

## c16r2's fuzz file of round 106 (seed 1): d3 is in d1 once and in d2 twice;
## d0 holds a d3 of its own.
var CYCLE: String = (HEAD % ["main.ldr", "main", "main.ldr"]) + """1 16 0 0 400 1 0 0 0 1 0 0 0 1 d1.ldr
1 1 400 0 0 1 0 0 0 1 0 0 0 1 d0.ldr
0 STEP
0

""" + (HEAD % ["d0.ldr", "d0", "d0.ldr"]) + """1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat
1 14 0 -24 120 1 0 0 0 1 0 0 0 1 d3.ldr
0 STEP
0

""" + (HEAD % ["d1.ldr", "d1", "d1.ldr"]) + """1 4 0 0 0 1 0 0 0 1 0 0 0 1 3070b.dat
1 16 0 -24 120 1 0 0 0 1 0 0 0 1 d3.ldr
1 16 120 -24 240 1 0 0 0 1 0 0 0 1 d2.ldr
0 STEP
0

""" + (HEAD % ["d2.ldr", "d2", "d2.ldr"]) + """1 4 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat
1 16 40 0 0 1 0 0 0 1 0 0 0 1 3003.dat
1 16 0 -24 120 1 0 0 0 1 0 0 0 1 d3.ldr
1 16 120 -24 240 1 0 0 0 1 0 0 0 1 d3.ldr
0 STEP
0

""" + (HEAD % ["d3.ldr", "d3", "d3.ldr"]) + """1 16 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
0
"""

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


func _note(what: String) -> void:
	print("  ..  %s" % what)


func _run() -> void:
	await process_frame
	_out = OS.get_environment("WHOLEWRITE_OUT")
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
	var asked: String = OS.get_environment("WHOLEWRITE_CASES")
	for name: String in CASES:
		if not asked.is_empty() and not name in asked.split(","):
			continue
		match name:
			"flex": await _case_flex()
			"flexedit": await _case_flexedit()
			"flexunique": await _case_flexunique()
			"cycle": await _case_cycle()
	print("")
	print("wholewrite probe: %s" % ("all checks passed" if _failures == 0
		else "%d checks failed" % _failures))
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- flex ----------------------------------------------------------------------


func _case_flex() -> void:
	var files: Array = Array(OS.get_environment("WHOLEWRITE_FILES").split(",", false))
	if files.is_empty():
		files = FLEX_FILES.map(func(name: String) -> String: return OMR + name)
	for path: String in files:
		print("\nflex: %s written whole" % path.get_file())
		var text: String = FileAccess.get_file_as_string(path)
		await _open(text, path.get_file().get_basename())
		var before: Array = _every_part()
		var written: String = _whole("whole_" + path.get_file())
		_paths_held(text, written, {})
		await _reopened(written, before)


## One link of 8063-1's first chain painted: that chain written from its
## parts, the other paths as LDCad wrote them.
func _case_flexedit() -> void:
	print("\nflexedit: 8063-1 with a chain link painted, written whole")
	var text: String = FileAccess.get_file_as_string(OMR + "8063-1.mpd")
	await _open(text, "8063-1")
	var link: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if Assemblies.path_of(brick).to_lower().ends_with("minifigchain-1#1") and brick.part_id == "30104k02":
			link = brick
			break
	if not _check("a link of minifigChain-1 found", link != null):
		return
	_builder.clear_selection()
	_builder.selection = {link.id: true}
	_builder.selection_changed.emit(1)
	_builder.paint_selection(4)
	_main.call("_on_model_edited")
	_builder.clear_selection()
	await _frames(20)
	var before: Array = _every_part()
	_check("...painted red", before.any(func(row: String) -> bool: return row.begins_with("30104k02 c4 ")))
	var written: String = _whole("whole_8063-1_painted.mpd")
	_paths_held(text, written, {"8063 - minifigchain-1.ldr": true})
	var sections: Dictionary = _sections(written)
	var chain: PackedStringArray = sections.get("8063 - minifigchain-1.ldr", PackedStringArray())
	var red: int = Array(chain).filter(func(line: String) -> bool:
		return line.begins_with("1 4 ") and line.ends_with("30104k02.dat")).size()
	var main: int = Array(chain).filter(func(line: String) -> bool:
		return line.begins_with("1 16 ") and line.ends_with("30104k02.dat")).size()
	_check("...the painted chain written from its parts: one link in 4, the other 20 in 16 as the file has them (%d, %d)"
		% [red, main], red == 1 and main == 20)
	await _reopened(written, before)


## 8063-1's trailer made a copy of its own (Make this copy unique), the edit
## that writes a file whole most often: the paths in it are no one's edit,
## and are written as LDCad wrote them, placed by the file's lines in the
## trailer's new section.
func _case_flexunique() -> void:
	print("\nflexunique: 8063-1's trailer made unique, written whole")
	var text: String = FileAccess.get_file_as_string(OMR + "8063-1.mpd")
	await _open(text, "8063-1")
	var trailer: String = ""
	for path: String in _shell.assemblies.paths():
		if path.to_lower() == "trailer#1":
			trailer = path
	if not _check("the trailer found (%s)" % trailer, not trailer.is_empty()):
		return
	var made: String = _shell.verbs.make_unique(trailer)
	await _frames(20)
	var before: Array = _every_part()
	_note("made %s unique: %s" % [trailer, made])
	var written: String = _whole("whole_8063-1_trailer_unique.mpd")
	# The trailer's new section: the one the file had not that places a chain.
	var had: Dictionary = _sections(text)
	var now: Dictionary = _sections(written)
	var chains: Array = ["8063 - minifigchain-1.ldr", "8063 - minifigchain-2.ldr"]
	var found: String = ""
	for key: String in now:
		if not had.has(key) and not _placing(now[key], chains, {}).is_empty():
			found = key
	_check("...the trailer written as a new section (%s)" % found, not found.is_empty())
	_paths_held(text, written, {}, {"8063 - trailer.ldr": found})
	await _reopened(written, before)


## Each LDCad path of [param text] (a section with LDCad's PATH_SKIN or
## GENERATED lines) in [param written] as the file has it: its section's
## lines, but those of [param edited], and every line placing one, those
## too (painted, where it stands), in the section of the same name; no
## "-flex.dat" section of the app's.
func _paths_held(text: String, written: String, edited: Dictionary, renamed: Dictionary = {}) -> void:
	var had: Dictionary = _sections(text)
	var now: Dictionary = _sections(written)
	var paths: Array = had.keys().filter(func(key: String) -> bool:
		return Array(had[key]).any(func(line: String) -> bool:
			return line.begins_with("0 !LDCAD PATH_SKIN") or line.begins_with("0 !LDCAD GENERATED")))
	paths.sort()
	var kept: int = 0
	var differ := PackedStringArray()
	for key: String in paths:
		if edited.has(key):
			continue
		if now.get(key, PackedStringArray()) == had[key]:
			kept += 1
		else:
			differ.append("%s: %d lines, written %d" % [key, (had[key] as PackedStringArray).size(),
				(now.get(key, PackedStringArray()) as PackedStringArray).size()])
	_check("its %d LDCad paths' sections as the file has them (%d of %d)%s" % [paths.size() - edited.size(),
		kept, paths.size() - edited.size(), "" if differ.is_empty() else ": " + "; ".join(differ.slice(0, 4))],
		differ.is_empty())
	var lines: int = 0
	var moved := PackedStringArray()
	for key: String in had:
		var placing: Dictionary = _placing(had[key], paths, {})
		if placing.is_empty():
			continue
		var there: Dictionary = _placing(now.get(str(renamed.get(key, key)), PackedStringArray()), paths, {})
		for line: String in placing:
			lines += int(placing[line])
			if int(there.get(line, 0)) < int(placing[line]):
				moved.append("%s: %s" % [key, line])
	_check("...each of the %d lines placing them as the file has it%s" % [lines,
		"" if moved.is_empty() else " (%d not: %s)" % [moved.size(), "; ".join(moved.slice(0, 3))]],
		moved.is_empty() and lines > 0)
	var skins: Array = now.keys().filter(func(key: String) -> bool:
		return key.ends_with("-flex.dat") and not had.has(key))
	_check("...and no -flex.dat section of the app's%s" % ("" if skins.is_empty()
		else " (%s)" % ", ".join(skins.slice(0, 4))), skins.is_empty())


## Each FILE section of [param text] by its name as LDraw compares it: its
## lines, line ends and the blank lines at its end aside.
static func _sections(text: String) -> Dictionary:
	# Each section's lines an Array while read: a PackedStringArray in a
	# Dictionary is a copy wherever it is taken out to append to.
	var read: Dictionary = {}
	var key: String = ""
	for raw: String in text.replace("\r\n", "\n").split("\n"):
		var word: String = LdrModel.section_word(raw)
		if word in ["FILE", "NOFILE", "!DATA"]:
			key = ""
			if word == "FILE":
				key = LdrModel._key(LdrModel.file_name_of(raw))
				if read.has(key):
					key += "\n2"
				read[key] = []
			continue
		if not key.is_empty():
			(read[key] as Array).append(raw)
	var out: Dictionary = {}
	for name: String in read:
		var lines := PackedStringArray(read[name])
		while not lines.is_empty() and lines[lines.size() - 1].strip_edges().is_empty():
			lines.remove_at(lines.size() - 1)
		out[name] = lines
	return out


## The lines of [param lines] placing one of [param paths] but those of
## [param edited]: line -> how many.
static func _placing(lines: PackedStringArray, paths: Array, edited: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for line: String in lines:
		var words: PackedStringArray = LdrModel._fields(line.strip_edges())
		if words.size() < 15 or words[0] != "1":
			continue
		var named: String = LdrModel._key(LdrModel.reference_of(line))
		if named in paths and not edited.has(named):
			out[line] = int(out.get(line, 0)) + 1
	return out


# -- cycle ---------------------------------------------------------------------


func _case_cycle() -> void:
	print("\ncycle: c16r2's fuzz round 106, a copy moved into another copy of itself")
	await _open(CYCLE, "cycle")
	var lift: Vector3 = _store.lift()
	var opened: Array = _every_part()
	var first: String = _shell.assemblies.move_into("d0#1", "d1#1/d3#1")
	_shell.verbs.edited.call()
	await _frames(20)
	var once: Array = _every_part()
	_note("d0#1 moved into d1#1/d3#1: %s; %d parts, %d before" % [first, once.size(), opened.size()])
	_check("...every part the file had where it was, a copy of d0 in each d3 beside them",
		_missing(opened, once).is_empty() and once.size() == opened.size() + 4)
	# Asked by name, so the probe reads on code without it (its run before).
	var asks: bool = _shell.assemblies.has_method("into_itself")
	_check("Assemblies.into_itself: d0#2 into d1#1/d3#1/d0#1/d3#4 is into d0#1, another d0 (the model tree offers no drop there)",
		asks and bool(_shell.assemblies.call("into_itself", "d1#1/d2#1/d3#2/d0#2", "d1#1/d3#1/d0#1/d3#4")))
	_check("...and d0#1 into d1#1/d3#1 is not",
		asks and not bool(_shell.assemblies.call("into_itself", "d0#1", "d1#1/d3#1")))
	var second: String = _shell.assemblies.move_into("d1#1/d2#1/d3#2/d0#2", "d1#1/d3#1/d0#1/d3#4")
	var refused: String = _builder.regroup_refused
	_shell.verbs.edited.call()
	await _frames(20)
	var twice: Array = _every_part()
	_note("then d1#1/d2#1/d3#2/d0#2 into d1#1/d3#1/d0#1/d3#4: %s; refused \"%s\"" % [second, refused])
	_check("...refused, said: \"%s\"" % refused, second == "d1#1/d2#1/d3#2/d0#2"
		and refused.contains("inside another copy of itself"))
	var gone: Array = _missing(once, twice)
	_check("...no part nobody moved gone or moved (%d: %s)" % [gone.size(), str(gone.slice(0, 4))],
		gone.is_empty() and twice.size() == once.size())
	var written: String = _whole("cycle_whole.mpd")
	await _open(written, "cycle whole")
	var again: Array = _every_part()
	_check("written whole and opened again: every part where it was (%s)" % _diff(twice, again),
		_diff(twice, again).is_empty())
	_check("...standing where it stood: lifted %s, then %s" % [str(lift), str(_store.lift())],
		_store.lift().is_equal_approx(lift))


## The rows of [param had] that [param now] has not got.
static func _missing(had: Array, now: Array) -> Array:
	var left: Dictionary = {}
	for row: String in now:
		left[row] = int(left.get(row, 0)) + 1
	var out: Array = []
	for row: String in had:
		if int(left.get(row, 0)) > 0:
			left[row] = int(left[row]) - 1
		else:
			out.append(row)
	return out


# -- helpers -------------------------------------------------------------------


func _whole(name: String) -> String:
	ModelStore.write_over_files = false
	var written: String = _store.saved_text()
	ModelStore.write_over_files = true
	_note("written whole (%s)" % str(_store.get("last_whole")))
	_keep(name, written)
	return written


func _reopened(written: String, before: Array) -> void:
	await _open(written, "reopened")
	var after: Array = _every_part()
	var diff: String = _diff(before, after)
	_check("opened again: the same %d parts, each its colour and place%s" % [before.size(),
		"" if diff.is_empty() else " (" + diff + ")"], diff.is_empty())


func _diff(had: Array, now: Array) -> String:
	var gone: Array = _missing(had, now)
	var came: Array = _missing(now, had)
	if gone.is_empty() and came.is_empty():
		return ""
	return "had %s, now %s" % [str(gone.slice(0, 4)), str(came.slice(0, 4))]


func _every_part() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		var at: Vector3 = brick.transform.origin
		out.append("%s c%d %.1f %.1f %.1f" % [brick.part_id, brick.color_code, at.x, at.y, at.z])
	out.sort()
	return out


func _keep(name: String, text: String) -> void:
	if _out.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_out)
	var file := FileAccess.open(_out.path_join(name), FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _open(text: String, name: String) -> void:
	_main.call("clear_model")
	await _frames(4)
	var opened: Dictionary = await _bar.open_text_with_progress(text, name)
	_bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(20)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
