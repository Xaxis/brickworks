## sectmove3_probe: a copy sections out take whole keeps its number, and a
## name the save gives a copy's own definition is the next free number of
## that definition, never a "+" (sectmove3).
##
## N1 (snrev4): a copy all of whose placed parts a section takes, and that
## holds a part the catalogue lacks, was numbered apart, Wing#2 -> Wing#3,
## and saved as "Wing 3". Cases: snrev3's held_one (two wings, each with a
## lamp of a part no library has), Wing#2 taken whole, plain and painted;
## kt_unshown.mpd (snrev4's repro, the cabin with its author's own sign)
## with a second roof, the second taken whole, painted.
## Names: a person's own sub-model "Wing 2" beside built_one's two wings,
## the second painted: the save names it "Wing 3", the person's "Wing 2" is
## written as it was, line for line (the blank and lone "0" lines a whole
## write gives every block aside); held_one's second held lamp is "Lamp 2",
## not "Lamp+". A painted copy taken whole is "<def> 2" where it is written
## as a definition of its own, and may need none: kt_unshown's painted roof
## plate goes on its placing line, the definition's plate 16.
## Each saved, opened and saved again byte for byte, its names and parts the
## same, opened a third time and saved byte for byte again.
##   godot --headless --path . --script src/dev/sectmove3_probe.gd
extends "res://src/dev/snrev3_probe.gd"

const UNSHOWN := "res://src/dev/fixtures/kt_unshown.mpd"
const ROOF_LINE := "1 16 0 -48 60 1 0 0 0 1 0 0 0 1 cabin - roof.ldr\n"
const SECOND_ROOF := "1 16 0 -48 -60 1 0 0 0 1 0 0 0 1 cabin - roof.ldr\n"
## A person's own sub-model named as the save would name the painted wing.
const OWN_WING2 := """0 FILE wing 2.ldr
0 Wing 2
0 Name: wing 2.ldr
0 Author: A Person
1 1 0 0 0 1 0 0 0 1 0 0 0 1 3004.dat
0 NOFILE
"""
const OWN_LINE := "1 16 -40 -24 80 1 0 0 0 1 0 0 0 1 wing 2.ldr\n"


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_library = _main.get("_library")
	_shell = _main.get("_shell")
	_verbs = _main.get("_verbs")
	_assemblies = _shell.assemblies
	_socket = (_main.get("_connector") as ClaudeConnector).rpc
	_out = OS.get_environment("SECTMOVE3_OUT")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	await _whole_copy("n1.held_one", HELD_ONE, "held_one", "Wing", false)
	await _whole_copy("n1.held_one.painted", HELD_ONE, "held_one", "Wing", true)
	var cabin: String = FileAccess.get_file_as_string(UNSHOWN)
	cabin = cabin.replace(ROOF_LINE, ROOF_LINE + SECOND_ROOF)
	_check("kt_unshown: a second roof put in", cabin.contains(SECOND_ROOF))
	await _whole_copy("n1.kt_unshown.painted", cabin, "cabin", "", true)
	await _held_lamp()
	await _own_wing2()
	print("\nsectmove3 summary:")
	for line: String in _summary:
		print("  " + line)
	if _failures == 0:
		print("sectmove3 probe: all checks passed")
	else:
		print("sectmove3 probe: %d checks failed" % _failures)
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## [param text] opened as [param title]; the second copy of [param def] (""
## the first sub-model with a second copy), painted where [param paint], and
## all its placed parts made one section, the rest another. It keeps its
## number; written as a definition of its own, it is "<def> 2".
func _whole_copy(label: String, text: String, title: String, def: String, paint: bool) -> void:
	print("\n%s" % label)
	await _open(text, title)
	var second: String = ""
	for path: String in _by_path():
		var top: String = path.get_slice("/", 0)
		if Assemblies.copy_of(top) == 2 and (def.is_empty() or Assemblies.definition(top) == def):
			second = top
	if not _check("%s: a second copy (%s)" % [label, ", ".join(_by_path().keys())],
			not second.is_empty()):
		return
	def = Assemblies.definition(second)
	if paint:
		_check("%s: %s painted" % [label, second], await _paint_in(_first_placed(second)))
	var held_before: Array = _held_at(second)
	var low := PackedInt64Array()
	var high := PackedInt64Array()
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var path: String = Assemblies.path_of(brick)
		if path == second or path.begins_with(second + "/"):
			low.append(brick.id)
		else:
			high.append(brick.id)
	var sections: Sections = _shell.sections.sections
	sections.suggested.clear()
	for n: int in 2:
		var made := Sections.Suggestion.new()
		made.number = n + 1
		made.name = ["Low", "High"][n]
		made.ids = [low, high][n]
		made.level = ""
		sections.suggested.append(made)
	var said: String = _shell.sections.accept()
	await _frames(4)
	var paths: Array = _by_path().keys()
	paths.sort()
	print("  ....%s: %s" % [said, ", ".join(paths)])
	_check("%s: two sections made (%s)" % [label, said], said.begins_with("made 2"))
	var copies: Dictionary = {}
	for path: String in paths:
		for segment: String in Assemblies.segments(path):
			if Assemblies.definition(segment) == def:
				copies[Assemblies.copy_of(segment)] = true
	_check("%s: %s keeps its number, no %s#3 (%s)" % [label, second, def, str(copies.keys())],
		copies.has(2) and not copies.has(3))
	var held_after: Array = _held_at(second)
	_check("%s: what %s held went with it (%s -> %s)" % [label, second, str(held_before),
		str(held_after)], held_after == held_before)
	var saved: String = _store.to_text(title, true)
	var titles: Array = _section_titles(saved)
	print("  ....sections: %s" % ", ".join(titles))
	_check("%s: no section \"%s 3\"" % [label, def], not titles.has("%s 3" % def))
	if paint:
		# Its own definition where it needs one, "<def> 2"; none where the
		# paint goes on its placing line (kt_unshown's plate, written 16 in the
		# definition and 0 and 4 on the two lines). _stable checks the colour.
		var family: Array = titles.filter(func(one: String) -> bool:
			return one == def or one.begins_with(def + " "))
		_check("%s: the painted copy saved as \"%s 2\" or on its line in \"%s\" (%s)" % [label,
			def, def, ", ".join(family)], family.all(func(one: String) -> bool:
				return one == def or one == def + " 2"))
	await _stable(label, title, saved)


## held_one opened and saved unedited: its second held lamp, a definition
## of its own, "Lamp 2", no name ending in "+".
func _held_lamp() -> void:
	var label: String = "names.held_lamp"
	print("\n%s" % label)
	await _open(HELD_ONE, "held_one")
	var saved: String = _store.to_text("held_one", true)
	var titles: Array = _section_titles(saved)
	print("  ....sections: %s" % ", ".join(titles))
	_check("%s: no section named with a \"+\"" % label,
		titles.filter(func(one: String) -> bool: return one.ends_with("+")).is_empty())
	_check("%s: the second held lamp is \"Lamp 2\"" % label, titles.has("Lamp 2"))
	await _stable(label, "held_one", saved)


## built_one with a person's own "Wing 2", its second wing painted: saved
## as "Wing 3", the person's "Wing 2" written as the file had it.
func _own_wing2() -> void:
	var label: String = "names.own_wing2"
	print("\n%s" % label)
	var text: String = BUILT_ONE.replace("0 NOFILE\n0 FILE wing.ldr",
		OWN_LINE + "0 NOFILE\n" + OWN_WING2 + "0 FILE wing.ldr")
	await _open(text, "own_wing2")
	var kinds: Array = _by_kind(_by_path()).keys()
	if not _check("%s: the person's Wing 2 is read as its own (%s)" % [label, ", ".join(kinds)],
			kinds.has("Wing 2")):
		return
	var second: String = ""
	for path: String in _by_path():
		if path.begins_with("Wing#2") and not path.contains("/"):
			second = path
	if not _check("%s: built_one's second wing is Wing#2" % label, not second.is_empty()):
		return
	_check("%s: Wing#2 painted" % label, await _paint_in(second))
	var saved: String = _store.to_text("own_wing2", true)
	var titles: Array = _section_titles(saved)
	print("  ....sections: %s" % ", ".join(titles))
	_check("%s: the painted wing saved as \"Wing 3\", no name with a \"+\"" % label,
		titles.has("Wing 3") and titles.filter(func(one: String) -> bool:
			return one.ends_with("+")).is_empty())
	# A whole write puts a blank line under every block's header and a lone
	# "0" before its NOFILE (built_one's own wing.ldr gets them too); every
	# line of the person's block is kept, in order.
	var theirs: PackedStringArray = _block(OWN_WING2, "wing 2.ldr")
	var written: PackedStringArray = _block(saved, "wing 2.ldr")
	_check("%s: the person's \"Wing 2\" written as the file had it (%s)" % [label,
		" | ".join(written)], written == theirs and not theirs.is_empty())
	await _stable(label, "own_wing2", saved)


## [param saved] opened as [param title], saved again byte for byte, its
## parts and names the same; opened a third time, the same again.
func _stable(label: String, title: String, saved: String) -> void:
	var parts: Array = _parts_now()
	await _open(saved, title)
	var kinds: Dictionary = _by_kind(_by_path())
	var back: Array = _parts_now()
	_check("%s: opened again, every part in its colour and place (%d; %d not back, %d new)" % [
		label, parts.size(), _missing(parts, back), _missing(back, parts)],
		_missing(parts, back) == 0 and _missing(back, parts) == 0)
	var twice: String = _store.to_text(title, true)
	var ok_bytes: bool = _check("%s: saved again, byte for byte (%d bytes%s)" % [label,
		saved.length(), "" if twice == saved else ", " + _first_unlike(saved, twice)],
		twice == saved)
	_check("%s: the same section names (%s)" % [label, ", ".join(_section_titles(twice))],
		_section_titles(twice) == _section_titles(saved))
	await _open(twice, title)
	var third: String = _store.to_text(title, true)
	var ok_third: bool = _check("%s: opened a third time, the same names, saved byte for byte%s" % [
		label, _unlike_kinds(kinds, _by_kind(_by_path()))],
		third == saved and _by_kind(_by_path()) == kinds)
	_summary.append("%-28s %s bytes %s third %s" % [label, _counted(saved),
		"ok" if ok_bytes else "FAIL", "ok" if ok_third else "FAIL"])
	if not _out.is_empty():
		_keep(_out.path_join(label + ".1.ldr"), saved)
		_keep(_out.path_join(label + ".2.ldr"), twice)


## The first copy path at or under [param copy] with a placed part.
func _first_placed(copy: String) -> String:
	for path: String in _by_path():
		if path == copy or path.begins_with(copy + "/"):
			return path
	return copy


## What [param copy] holds that is not on the baseplate, wherever the copy is
## in the tree: each held path through it, as what follows it ("" the copy
## itself held). Read the same before sections and after, under one.
func _held_at(copy: String) -> Array:
	var out: Array = []
	for held: Variant in _world.held_paths.values():
		var segments: PackedStringArray = Assemblies.segments(str(held))
		var at: int = segments.find(copy)
		if at < 0:
			continue
		var rest: String = "/".join(segments.slice(at + 1))
		out.append("" if rest.is_empty() else "/" + rest)
	out.sort()
	return out


## The lines of [param text]'s block "0 FILE [param file]" to its NOFILE,
## without blank lines and lone "0" lines.
static func _block(text: String, file: String) -> PackedStringArray:
	var out := PackedStringArray()
	var inside: bool = false
	for line: String in text.split("\n"):
		var bare: String = line.strip_edges()
		if bare == "0 FILE " + file:
			inside = true
		if not inside or bare.is_empty() or bare == "0":
			continue
		out.append(bare)
		if bare == "0 NOFILE":
			break
	return out
