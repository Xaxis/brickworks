## wholewrite: what a whole write (a model written afresh, not patched) does to
## a person's file, and the edits that must never make a sub-model hold itself.
## Every whole write it makes is held to two things besides its case's: each
## reference in it resolves (a section of the text, a library part or a
## primitive), and its line ends are its file's (CRLF for the OMR's files).
##
##   flex       8063-1, 10179-1 and 10283-1 (vendor/omr/files) written whole:
##              every LDCad path the file has (a chain, a hose, a flexible axle,
##              10283-1's spring and the mesh inside it) comes back as LDCad
##              wrote it, its section byte for byte and each line placing it as
##              the file has it, no "-flex.dat" section of the app's; opened
##              again, the same parts in the same colours and places (#456).
##   flexedit   a link of 8063-1's chain painted: that chain written from its
##              parts, placed by its line, its other links in 16.
##   flexunique 8063-1's trailer made unique: every path as LDCad wrote it, the
##              chains placed by the file's lines in the trailer's new section.
##   flexmoved  8063-1's trailer moved a stud, then the whole model, then one
##              chain within the trailer: a move of a copy whole is no edit of
##              the paths in it, each section as LDCad wrote it, the moved
##              chain's line the file's at its new place (writereview #3).
##   flexstep   a link of 8063-1's chain put in a step of its own: an edit of the
##              chain, which comes back with the link in that step (#5).
##   flexrename 8063-1's chain's own sub-model renamed: its section LDCad's under
##              the new name, placed by the file's line naming it so (#7).
##   flexinparent a stepless file's LDCad band built in its parent's steps (no
##              section, after IN lines, as a paced save's in-place plan writes
##              it): the band's skin still has its part file (#4).
##   cycle      c16r2's fuzz round 106: d0#1, which holds a d3, moved into
##              d1#1/d3#1 is refused (d3 would hold d0 would hold d3; #1), and
##              a refusal's words go with the next move (#6).
##   twin       a copy moved inside its own twin in another copy of the sub-model
##              round it: refused. Moved, the copies following it took parts
##              nobody moved out of the model, and the file reopened 16 LDU
##              lower (#463).
##   cyclepaste a copy of d3 duplicated while editing inside another copy of d3:
##              refused, nothing put down (#2).
##   renameclash 8063-1 with a sub-model of its own in part_a.ldr, the chain
##              renamed "Part A": the chain's section goes under the name the
##              write gave it, part_a.ldr is that sub-model's still (round 3 A).
##   uniquecopy one of 8063-1's two technicFlexAxle-1 copies made unique: the
##              other is still LDCad's section and line (round 3 B).
##   heldpaste  a d0 whose d3 holds only a part the app cannot show, duplicated
##              inside a copy of d3: refused, its held part's path asked too
##              (round 3 C).
##
## WHOLEWRITE_CASES=flex,cycle for some; WHOLEWRITE_FILES=a.mpd,b.mpd for other
## files in flex; WHOLEWRITE_OUT=DIR keeps each text written, for tripdiff.py.
##
##   tools/probe.sh wholewrite_probe
##   godot --headless --path . --script src/dev/wholewrite_probe.gd
extends SceneTree

const CASES: Array = ["flex", "flexedit", "flexunique", "flexmoved", "flexstep", "flexrename",
	"renameclash", "uniquecopy", "flexinparent", "cycle", "twin", "cyclepaste", "heldpaste"]
const OMR := "res://vendor/omr/files/"
const FLEX_FILES: Array = ["8063-1.mpd", "10179-1.mpd", "10283-1.mpd"]
const CHAINS: Array = ["8063 - minifigchain-1.ldr", "8063 - minifigchain-2.ldr"]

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

## A bridge placed twice; each holds a d0, which holds a 3003 and a d4 of a
## 3001: d1#2's d0 is d1#1's d0's twin.
var TWIN: String = (HEAD % ["main.ldr", "main", "main.ldr"]) + """1 16 0 0 0 1 0 0 0 1 0 0 0 1 d1.ldr
1 1 400 0 0 1 0 0 0 1 0 0 0 1 d1.ldr
0 STEP
0

""" + (HEAD % ["d1.ldr", "d1", "d1.ldr"]) + """1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
1 16 0 -24 0 1 0 0 0 1 0 0 0 1 d0.ldr
0 STEP
0

""" + (HEAD % ["d0.ldr", "d0", "d0.ldr"]) + """1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat
1 16 0 -24 0 1 0 0 0 1 0 0 0 1 d4.ldr
0 STEP
0

""" + (HEAD % ["d4.ldr", "d4", "d4.ldr"]) + """1 2 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
0
"""

## A file of no steps with an LDCad band, its skin of primitives, in a holder.
const BAND := """0 FILE main.ldr
0 Bands
0 Name: main.ldr
0 Author: Somebody Else [someone]

1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
1 16 0 -24 0 1 0 0 0 1 0 0 0 1 holder.ldr
0 NOFILE
0 FILE holder.ldr
0 Holder
0 Name: holder.ldr
1 1 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
1 71 0 -96 200 1 0 0 0 1 0 0 0 1 band.ldr
0 NOFILE
0 FILE band.ldr
0 Band
0 Name: band.ldr
0 !LDCAD PATH_SKIN [donCol=16] [donPart=4-4cyli.dat]
0 !LDCAD GENERATED [generator=LDCad 1.6b]
1 16 0 0 0 1 0 0 0 1 0 0 0 1 4-4cyli.dat
1 16 0 -1 0 1 0 0 0 1 0 0 0 1 4-4cyli.dat
1 16 0 -2 0 1 0 0 0 1 0 0 0 1 4-4cyli.dat
0 NOFILE
"""

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _bar: ModelBar
var _out: String = ""
## What the builder last said it refused (Builder.copies_refused).
var _refused_said: String = ""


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
	_builder.copies_refused.connect(func(words: String) -> void: _refused_said = words)
	var asked: String = OS.get_environment("WHOLEWRITE_CASES")
	for name: String in CASES:
		if not asked.is_empty() and not name in asked.split(","):
			continue
		match name:
			"flex": await _case_flex()
			"flexedit": await _case_flexedit()
			"flexunique": await _case_flexunique()
			"flexmoved": await _case_flexmoved()
			"flexstep": await _case_flexstep()
			"flexrename": await _case_flexrename()
			"flexinparent": await _case_flexinparent()
			"cycle": await _case_cycle()
			"twin": await _case_twin()
			"cyclepaste": await _case_cyclepaste()
			"renameclash": await _case_renameclash()
			"uniquecopy": await _case_uniquecopy()
			"heldpaste": await _case_heldpaste()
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
		var written: String = _whole("whole_" + path.get_file(), text)
		_paths_held(text, written, {})
		if path.get_file() == "10283-1.mpd":
			# A path inside a path: the shock's spring and the mesh it places.
			var had: Dictionary = _sections(text, true)
			var now: Dictionary = _sections(written, true)
			var both: bool = true
			for key: String in ["10283 - shuttle-shock.ldr", "10283 - shuttle-shock_springmesh.ldr",
					"10283 - shuttle-shock-2.ldr", "10283 - shuttle-shock-2_springmesh.ldr"]:
				both = both and had.has(key) and now.get(key) == had[key]
			_check("...10283-1's springs and the meshes inside them as the file has them, byte for byte", both)
		await _reopened(written, before)


## One link of 8063-1's first chain painted: that chain written from its
## parts, the other paths as LDCad wrote them.
func _case_flexedit() -> void:
	print("\nflexedit: 8063-1 with a chain link painted, written whole")
	var text: String = FileAccess.get_file_as_string(OMR + "8063-1.mpd")
	await _open(text, "8063-1")
	var link: BrickWorld.Brick = _link("minifigchain-1#1")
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
	var written: String = _whole("whole_8063-1_painted.mpd", text)
	_paths_held(text, written, {"8063 - minifigchain-1.ldr": true})
	var chain: PackedStringArray = _sections(written).get("8063 - minifigchain-1.ldr", PackedStringArray())
	var red: int = Array(chain).filter(func(line: String) -> bool:
		return line.begins_with("1 4 ") and line.ends_with("30104k02.dat")).size()
	var main: int = Array(chain).filter(func(line: String) -> bool:
		return line.begins_with("1 16 ") and line.ends_with("30104k02.dat")).size()
	_check("...the painted chain written from its parts: one link in 4, the other 20 in 16 as the file has them (%d, %d)"
		% [red, main], red == 1 and main == 20)
	await _reopened(written, before)


## 8063-1's trailer made a copy of its own (Make this copy unique), the edit
## that writes a file whole most often: the paths in it are no one's edit.
func _case_flexunique() -> void:
	print("\nflexunique: 8063-1's trailer made unique, written whole")
	var text: String = FileAccess.get_file_as_string(OMR + "8063-1.mpd")
	await _open(text, "8063-1")
	var trailer: String = _path_named("trailer#1")
	if not _check("the trailer found (%s)" % trailer, not trailer.is_empty()):
		return
	var made: String = _shell.verbs.make_unique(trailer)
	await _frames(20)
	var before: Array = _every_part()
	_note("made %s unique: %s" % [trailer, made])
	var written: String = _whole("whole_8063-1_trailer_unique.mpd", text)
	var found: String = _new_section_placing(text, written, CHAINS)
	_check("...the trailer written as a new section (%s)" % found, not found.is_empty())
	_paths_held(text, written, {}, {"8063 - trailer.ldr": found})
	await _reopened(written, before)


## Moves of a copy whole, the paths' or one round them: no edit of a path
## (writereview #3). Up to round 2 each wrote every path in it from its parts.
func _case_flexmoved() -> void:
	var text: String = FileAccess.get_file_as_string(OMR + "8063-1.mpd")
	print("\nflexmoved: 8063-1's trailer moved a stud, written whole")
	await _open(text, "8063-1")
	var trailer: String = _path_named("trailer#1")
	await _move_under(trailer, Vector3(20, 0, 0))
	var before: Array = _every_part()
	var written: String = _whole("whole_8063-1_trailer_moved.mpd", text)
	_paths_held(text, written, {})
	await _reopened(written, before)
	print("\nflexmoved: the whole of 8063-1 moved a stud, written whole")
	await _open(text, "8063-1")
	await _move_under("", Vector3(0, 0, 20))
	before = _every_part()
	written = _whole("whole_8063-1_model_moved.mpd", text)
	_paths_held(text, written, {})
	await _reopened(written, before)
	print("\nflexmoved: one chain moved a stud within the trailer, written whole")
	await _open(text, "8063-1")
	var chain: String = _path_named("trailer#1/minifigchain-1#1")
	await _move_under(chain, Vector3(20, 0, 0))
	before = _every_part()
	written = _whole("whole_8063-1_chain_moved.mpd", text)
	_paths_held(text, written, {}, {}, {"8063 - minifigchain-1.ldr": true})
	var had: String = Array(_sections(text).get("8063 - trailer.ldr", PackedStringArray())).filter(
		func(line: String) -> bool: return line.ends_with("minifigChain-1.ldr"))[0]
	var now: Array = Array(_sections(written).get("8063 - trailer.ldr", PackedStringArray())).filter(
		func(line: String) -> bool: return line.ends_with("minifigChain-1.ldr"))
	var words: PackedStringArray = LdrModel._fields(had)
	var at: PackedStringArray = LdrModel._fields(str(now[0])) if not now.is_empty() else PackedStringArray()
	_check("...the moved chain placed by the file's line at its new place, in 72, its turn the file's (%s; was %s)"
		% [str(now), had], now.size() == 1 and at.size() >= 15 and at[1] == "72"
		and at.slice(5, 14) == words.slice(5, 14) and at.slice(2, 5) != words.slice(2, 5))
	await _reopened(written, before)


## A link put in a step of its own: an edit of its chain, which is written
## from its parts so the link comes back in its step (writereview #5).
func _case_flexstep() -> void:
	print("\nflexstep: a link of 8063-1's chain put in a step of its own, written whole")
	var text: String = FileAccess.get_file_as_string(OMR + "8063-1.mpd")
	await _open(text, "8063-1")
	var link: BrickWorld.Brick = _link("minifigchain-1#1")
	if not _check("a link of minifigChain-1 found", link != null):
		return
	var was: int = link.step
	var at: Vector3 = link.transform.origin
	var undo: Array = AuthorSteps.new_step(_world, [link.id], "", "", -1, _store.scenery)
	_note("the link was in step %d, now %d (%d moves)" % [was, link.step, undo.size()])
	if not _check("...in another step now", link.step != was):
		return
	var step: int = link.step
	var written: String = _whole("whole_8063-1_link_stepped.mpd", text)
	_paths_held(text, written, {"8063 - minifigchain-1.ldr": true})
	await _open(written, "reopened")
	var back: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == "30104k02" and brick.transform.origin.distance_to(at) < 0.05:
			back = brick
	_check("...opened again, the link in its own step: %s (was %d, put in %d)" % [
		str(back.step) if back != null else "not found", was, step], back != null and back.step == step)


## The chain's own sub-model renamed (writereview #7): its section LDCad's
## under the new name, placed by the file's line naming it so.
func _case_flexrename() -> void:
	print("\nflexrename: 8063-1's minifigChain-1 renamed \"Chain A\", written whole")
	var text: String = FileAccess.get_file_as_string(OMR + "8063-1.mpd")
	await _open(text, "8063-1")
	var chain: String = _path_named("trailer#1/minifigchain-1#1")
	var named: String = _shell.assemblies.rename(chain, "Chain A")
	await _frames(20)
	var before: Array = _every_part()
	_note("renamed %s: %s" % [chain, named])
	var written: String = _whole("whole_8063-1_chain_renamed.mpd", text)
	var had: Dictionary = _sections(text, true)
	var now: Dictionary = _sections(written, true)
	var file: String = LdrModel._key(LdrModel.new_file_name(named))
	var body: Array = Array(had.get("8063 - minifigchain-1.ldr", PackedStringArray())).filter(
		func(line: String) -> bool: return not line.to_lower().begins_with("0 name:")).slice(1)
	var got: Array = Array(now.get(file, PackedStringArray())).filter(
		func(line: String) -> bool: return not line.to_lower().begins_with("0 name:")).slice(1)
	_check("...its section %s LDCad's, but its title and Name lines (%d of %d lines alike)" % [file,
		got.size(), body.size()], not body.is_empty() and got == body)
	# The old name's section only as the file has it, for the block placed by
	# nothing that names it (8063-1's Chain.ldr: SourceFile.unplaced_into).
	var old: String = "8063 - minifigchain-1.ldr"
	_check("...and no -flex.dat; the old name's section, if any, the file's, for Chain.ldr (%s)"
		% ("kept" if now.has(old) else "none"), (not now.has(old) or now[old] == had[old])
		and now.keys().filter(func(key: String) -> bool: return key.ends_with("-flex.dat")).is_empty())
	var line: Array = Array(_sections(written).get("8063 - trailer.ldr", PackedStringArray())).filter(
		func(one: String) -> bool: return LdrModel._key(LdrModel.reference_of(one)) == file)
	_check("...placed by the file's line naming it so: %s" % str(line), line.size() == 1
		and str(line[0]).begins_with("1 72 132 -63 -420 1 0 0 0 -1 0 0 0 -1 "))
	await _reopened(written, before)


## A stepless file's band built in its parent's steps, as a paced save of an
## in-place plan writes one (AuthorSteps.in_place_plan): no section of its
## own, so its skin's part file must go with its reference (writereview #4).
func _case_flexinparent() -> void:
	print("\nflexinparent: a stepless file's band built in its parent's steps, written whole")
	await _open(BAND, "bands")
	var band: String = ""
	var bricks: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		bricks[brick.id] = 0
		if brick.part_id.ends_with("-flex"):
			band = Assemblies.path_of(brick)
	if not _check("the band drawn as its skin (%s)" % band, not band.is_empty()):
		return
	var before: Array = _every_part()
	# The holder in a step of the model's, the band built in the holder's steps:
	# after IN lines in the holder's section, no section of its own
	# (LdrModel.built_sections refuses a copy whose home is not the model).
	ModelStore.write_over_files = false
	var written: String = _store.to_text(_store.title, true, {"bricks": bricks,
		"units": {Assemblies.parent_of(band): 0, band: AuthorSteps.IN_PARENT}})
	ModelStore.write_over_files = true
	_keep("whole_band_in_parent.mpd", written)
	_note("written whole in the parent's steps: %d lines" % written.split("\n").size())
	_refs_resolve(written, "the band in its parent's steps")
	await _reopened(written, before)


# -- cycles --------------------------------------------------------------------


func _case_cycle() -> void:
	print("\ncycle: c16r2's fuzz round 106, d0#1 (which holds a d3) moved into d1#1/d3#1")
	await _open(CYCLE, "cycle")
	var opened: Array = _every_part()
	# Asked by name, so the probe reads on code without it (its run before).
	var asks: bool = _shell.assemblies.has_method("into_itself")
	_check("Assemblies.into_itself: d0#1 into d1#1/d3#1 makes d3 hold itself, through the d3 d0 holds",
		asks and bool(_shell.assemblies.call("into_itself", "d0#1", "d1#1/d3#1")))
	_check("...and d1#1/d2#1 to the model's top does not",
		asks and not bool(_shell.assemblies.call("into_itself", "d1#1/d2#1", "")))
	var first: String = _shell.assemblies.move_into("d0#1", "d1#1/d3#1")
	var refused: String = _builder.regroup_refused
	_shell.verbs.edited.call()
	await _frames(20)
	_note("moved: %s; refused \"%s\"" % [first, refused])
	_check("...refused, said: \"%s\"" % refused, first == "d0#1" and refused.contains("inside a copy of itself"))
	_check("...nothing moved, no copy in any d3 (%d parts, %d before)" % [_every_part().size(), opened.size()],
		_diff(opened, _every_part()).is_empty())
	_check("...no copy's path holds its own sub-model", _cycles().is_empty())
	# The next move's answer is its own: no stale refusal (writereview #6).
	var legit: String = _shell.assemblies.move_into("d1#1/d2#1", "")
	_shell.verbs.edited.call()
	await _frames(20)
	_check("a move after it (d1#1/d2#1 to the top: %s) is not told the last one's refusal (\"%s\")"
		% [legit, _builder.regroup_refused], legit != "d1#1/d2#1" and _builder.regroup_refused.is_empty())
	var lift: Vector3 = _store.lift()
	var before: Array = _every_part()
	var written: String = _whole("cycle_whole.mpd", CYCLE)
	await _open(written, "cycle whole")
	_check("written whole and opened again: every part where it was (%s)" % _diff(before, _every_part()),
		_diff(before, _every_part()).is_empty())
	_check("...standing where it stood: lifted %s, then %s" % [str(lift), str(_store.lift())],
		_store.lift().is_equal_approx(lift))


## A copy moved inside its own twin: d1#2/d0#2 into d1#1/d0#1/d4#1.
func _case_twin() -> void:
	print("\ntwin: d1#2/d0#2 moved into d1#1/d0#1/d4#1, inside its own twin")
	await _open(TWIN, "twin")
	var lift: Vector3 = _store.lift()
	var opened: Array = _every_part()
	_note("paths %s" % str(Array(_shell.assemblies.paths())))
	var moved: String = _shell.assemblies.move_into("d1#2/d0#2", "d1#1/d0#1/d4#1")
	var refused: String = _builder.regroup_refused
	_shell.verbs.edited.call()
	await _frames(20)
	_check("...refused, said: \"%s\"" % refused, moved == "d1#2/d0#2" and not refused.is_empty())
	var gone: Array = _missing(opened, _every_part())
	_check("...no part nobody moved gone or moved (%d: %s)" % [gone.size(), str(gone.slice(0, 4))],
		gone.is_empty() and _every_part().size() == opened.size())
	# A move that comes back at once (into the copy it is in already) is not
	# told the refusal before it (writereview #6: the early returns left it).
	var again: String = _shell.assemblies.move_into("d1#1/d0#1", "d1#1")
	_check("...then d1#1/d0#1 into d1#1, where it is: nothing to say (\"%s\")" % _builder.regroup_refused,
		again == "d1#1/d0#1" and _builder.regroup_refused.is_empty())
	var written: String = _whole("twin_whole.mpd", TWIN)
	await _open(written, "twin whole")
	_check("written whole and opened again: every part where it was, lifted %s then %s (%s)" % [str(lift),
		str(_store.lift()), _diff(opened, _every_part())], _diff(opened, _every_part()).is_empty()
		and _store.lift().is_equal_approx(lift))


## A copy of d3 duplicated while editing inside another copy of d3 (and the
## fuzz's round 108, "duplicated d2#2 into 'd2#3'"): nothing put down.
func _case_cyclepaste() -> void:
	print("\ncyclepaste: d1#1/d3#1 duplicated while editing inside d1#1/d2#1/d3#2")
	await _open(CYCLE, "cyclepaste")
	var opened: Array = _every_part()
	_refused_said = ""
	var put: int = await _duplicate("d1#1/d3#1", "d1#1/d2#1/d3#2")
	_note("put #%d; said \"%s\"" % [put, _refused_said])
	_check("...refused, said: \"%s\"" % _refused_said, put == 0 and _refused_said.contains("inside a copy of itself"))
	_check("...nothing put down (%d parts, %d before)" % [_every_part().size(), opened.size()],
		_diff(opened, _every_part()).is_empty())
	_check("...no copy's path holds its own sub-model (%s)" % str(_cycles()), _cycles().is_empty())
	# And one that holds nothing of itself still goes down.
	put = await _duplicate("d1#1/d3#1", "")
	_check("a copy of d3 duplicated at the model's top goes down (#%d)" % put, put > 0 and _cycles().is_empty())


# -- round 3 -------------------------------------------------------------------


## 8063-1 given a sub-model of its own whose file is part_a.ldr ("Other"),
## placed in its model; the chain's sub-model then renamed "Part A", a name
## the rename allows ("part a" is not "part_a"), whose file name the write
## gives part_a.ldr's owner first. Up to round 3 the chain's lines went in
## place of part_a.ldr's, under its heading: that sub-model's parts gone, its
## copies drawing a chain, and the chain's own section placing a skin with no
## file (writereview round 3 A).
func _case_renameclash() -> void:
	print("\nrenameclash: 8063-1 with part_a.ldr of its own, the chain renamed \"Part A\"")
	var file: String = FileAccess.get_file_as_string(OMR + "8063-1.mpd")
	# Placed in the model's own section: before its second FILE line.
	var cut: int = file.find("\n0 FILE ", 1) + 1
	var text: String = file.substr(0, cut) + "1 1 0 -200 0 1 0 0 0 1 0 0 0 1 part_a.ldr\r\n" + file.substr(cut) \
		+ "\r\n0 FILE part_a.ldr\r\n0 Other\r\n0 Name: part_a.ldr\r\n0 Author: Somebody Else [someone]\r\n" \
		+ "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\r\n0 NOFILE\r\n"
	await _open(text, "8063-1")
	var other: PackedStringArray = _sections(_whole("whole_8063-1_part_a.mpd", text), true).get("part_a.ldr",
		PackedStringArray())
	_check("...part_a.ldr written whole before the rename: %d lines, its 3001 and 3003" % other.size(),
		Array(other).any(func(line: String) -> bool: return line.contains("3001.dat"))
		and Array(other).any(func(line: String) -> bool: return line.contains("3003.dat")))
	var chain: String = _path_named("trailer#1/minifigchain-1#1")
	var named: String = _shell.assemblies.rename(chain, "Part A")
	await _frames(20)
	var before: Array = _every_part()
	_note("renamed %s: %s" % [chain, named])
	var written: String = _whole("whole_8063-1_part_a_renamed.mpd", text)
	var now: Dictionary = _sections(written, true)
	_check("...part_a.ldr the other sub-model's still, byte for byte as before the rename",
		now.get("part_a.ldr", PackedStringArray()) == other)
	# The chain's section: the one its trailer's line names now.
	var line: Array = Array(_sections(written).get("8063 - trailer.ldr", PackedStringArray())).filter(
		func(one: String) -> bool: return one.begins_with("1 72 132 -63 -420 "))
	var name: String = LdrModel._key(LdrModel.reference_of(str(line[0]))) if not line.is_empty() else ""
	var body: Array = Array(_sections(text, true).get("8063 - minifigchain-1.ldr", PackedStringArray())).filter(
		func(one: String) -> bool: return not one.to_lower().begins_with("0 name:")).slice(1)
	var got: Array = Array(now.get(name, PackedStringArray())).filter(
		func(one: String) -> bool: return not one.to_lower().begins_with("0 name:")).slice(1)
	_check("...the chain placed by its line as %s, its section LDCad's under that name (%d of %d lines)"
		% [name, got.size(), body.size()], name != "part_a.ldr" and not name.is_empty() and got == body)
	await _reopened(written, before)


## Two copies of 8063-1's technicFlexAxle-1, the second made unique: the
## first is still the file's path, its section and line LDCad's; the one
## made its own is written from its parts. Up to round 3 the two
## definitions read from one section spoilt it for both (round 3 B).
func _case_uniquecopy() -> void:
	print("\nuniquecopy: one of 8063-1's two technicFlexAxle-1 copies made unique, written whole")
	var text: String = FileAccess.get_file_as_string(OMR + "8063-1.mpd")
	await _open(text, "8063-1")
	var second: String = _path_named("tractor#1/technicflexaxle-1#2")
	if not _check("the second copy found (%s)" % second, not second.is_empty()):
		return
	var made: String = _shell.verbs.make_unique(second)
	await _frames(20)
	var before: Array = _every_part()
	_note("made %s unique: %s" % [second, made])
	var written: String = _whole("whole_8063-1_axle_unique.mpd", text)
	var had: Dictionary = _sections(text, true)
	var now: Dictionary = _sections(written, true)
	_check("...technicFlexAxle-1's section as the file has it, byte for byte",
		now.get("8063 - technicflexaxle-1.ldr") == had["8063 - technicflexaxle-1.ldr"])
	var lines: Array = Array(_sections(written).get("8063 - tractor.ldr", PackedStringArray())).filter(
		func(one: String) -> bool: return one == "1 4 100 -70 -460 0 0 1 0 1 0 -1 0 0 8063 - technicFlexAxle-1.ldr")
	_check("...the first copy placed by the file's line (%d)" % lines.size(), lines.size() == 1)
	await _reopened(written, before)


## Paths given to what a paste carries and the model does not show
## (Carry.held, Builder._put_carried_now's held_put): asked too. A d0 whose
## d3 holds only a part the app cannot show, duplicated while editing in a
## copy of d3 (round 3 C).
func _case_heldpaste() -> void:
	print("\nheldpaste: a d0 whose d3 is only a part not shown, duplicated inside a copy of d3")
	var text: String = (HEAD % ["main.ldr", "main", "main.ldr"]) + """1 16 0 0 0 1 0 0 0 1 0 0 0 1 d1.ldr
1 1 400 0 0 1 0 0 0 1 0 0 0 1 d0.ldr
0 STEP
0

""" + (HEAD % ["d1.ldr", "d1", "d1.ldr"]) + """1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
1 16 0 -24 0 1 0 0 0 1 0 0 0 1 d3.ldr
0 STEP
0

""" + (HEAD % ["d0.ldr", "d0", "d0.ldr"]) + """1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat
1 16 0 -24 0 1 0 0 0 1 0 0 0 1 d3.ldr
0 STEP
0

""" + (HEAD % ["d3.ldr", "d3", "d3.ldr"]) + """1 2 0 0 0 1 0 0 0 1 0 0 0 1 nopart9x.dat
0 STEP
0
"""
	await _open(text, "heldpaste")
	_note("held %s" % str(_world.held_paths.values()))
	var opened: Array = _every_part()
	_refused_said = ""
	var put: int = await _duplicate("d0#1", "d1#1/d3#1")
	_note("put #%d; said \"%s\"; held now %s" % [put, _refused_said, str(_world.held_paths.values())])
	_check("...refused, said: \"%s\"" % _refused_said, put == 0 and _refused_said.contains("inside a copy of itself"))
	_check("...nothing put down (%d parts, %d before)" % [_every_part().size(), opened.size()],
		_diff(opened, _every_part()).is_empty())
	_check("...no path, a held part's included, holds its own sub-model (%s)" % str(_cycles()), _cycles().is_empty())


## The copies' paths that pass through a sub-model twice, those of the parts
## the model holds and does not show too (BrickWorld.held_paths).
func _cycles() -> Array:
	return (Array(_shell.assemblies.paths()) + _world.held_paths.values()).filter(func(path: Variant) -> bool:
		var seen: Dictionary = {}
		for segment: String in Assemblies.segments(str(path)):
			if seen.has(Assemblies.definition(segment)):
				return true
			seen[Assemblies.definition(segment)] = true
		return false)


func _duplicate(from: String, to: String) -> int:
	_shell.assemblies.leave_to(to)
	_builder.clear_selection()
	for brick_id: int in _shell.assemblies.ids_under(from):
		_builder.selection[brick_id] = true
	_builder.selection_changed.emit(_builder.selection.size())
	(_main.get("_verbs") as EditVerbs).duplicate_selection(false)
	var put: int = 0
	var carry: Carry = _builder.carrying
	if carry != null:
		var low := Vector3(INF, INF, INF)
		var high := -low
		for brick: BrickWorld.Brick in _world.bricks():
			low = low.min(brick.transform.origin)
			high = high.max(brick.transform.origin)
		carry.stand_where_lifted(_builder.lattice, _builder)
		carry.pin()
		for k: int in 6:
			var by := Vector3(high.x - low.x + 4.0 * BrickLattice.STUD * (k + 1), 0.0, 0.0)
			if carry.show_moved(Transform3D(Basis.IDENTITY, by), _builder.lattice, _builder):
				put = _builder.place()
				await _frames(4)
				break
		_builder.cancel_carry()
	_shell.assemblies.leave_to("")
	_main.call("_on_model_edited")
	await _frames(20)
	return put


# -- the checks ----------------------------------------------------------------


## Each LDCad path of [param text] (a section with LDCad's PATH_SKIN or
## GENERATED lines) in [param written] as the file has it, its line ends
## too: its section's lines, but those of [param edited], and every line
## placing one, but those of [param moved] (placed by the file's line at a
## new place), in the section of the same name ([param renamed]: or of the
## name given); no "-flex.dat" section of the app's.
func _paths_held(text: String, written: String, edited: Dictionary, renamed: Dictionary = {},
		moved: Dictionary = {}) -> void:
	var had: Dictionary = _sections(text, true)
	var now: Dictionary = _sections(written, true)
	var paths: Array = _sections(text).keys().filter(func(key: String) -> bool:
		return Array(_sections(text)[key]).any(func(line: String) -> bool:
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
	_check("its %d LDCad paths' sections as the file has them, byte for byte, line ends and all (%d of %d)%s"
		% [paths.size() - edited.size(), kept, paths.size() - edited.size(),
		"" if differ.is_empty() else ": " + "; ".join(differ.slice(0, 4))], differ.is_empty())
	var lines: int = 0
	var off := PackedStringArray()
	for key: String in had:
		var placing: Dictionary = _placing(had[key], paths, moved)
		if placing.is_empty():
			continue
		var there: Dictionary = _placing(now.get(str(renamed.get(key, key)), PackedStringArray()), paths, moved)
		for line: String in placing:
			lines += int(placing[line])
			if int(there.get(line, 0)) < int(placing[line]):
				off.append("%s: %s" % [key, line.strip_edges()])
	_check("...each of the %d lines placing them as the file has it%s" % [lines,
		"" if off.is_empty() else " (%d not: %s)" % [off.size(), "; ".join(off.slice(0, 3))]],
		off.is_empty() and lines > 0)
	var skins: Array = now.keys().filter(func(key: String) -> bool:
		return key.ends_with("-flex.dat") and not had.has(key))
	_check("...and no -flex.dat section of the app's%s" % ("" if skins.is_empty()
		else " (%s)" % ", ".join(skins.slice(0, 4))), skins.is_empty())


## Every reference of [param written] resolves: to a section of it, a part
## LDraw's library has (not one made here: a skin's part is the app's
## until its file goes with it), or a file of LDraw's (a primitive, a
## part's sub-file).
## A reference to nothing is a part gone in LDCad, LeoCAD and the next open.
func _refs_resolve(written: String, what: String) -> void:
	var have: Dictionary = {}
	for raw: String in written.replace("\r\n", "\n").split("\n"):
		if LdrModel.section_word(raw) == "FILE":
			have[LdrModel._key(LdrModel.file_name_of(raw))] = true
	var missing: Dictionary = {}
	var count: int = 0
	for raw: String in written.replace("\r\n", "\n").split("\n"):
		var words: PackedStringArray = LdrModel._fields(raw.strip_edges())
		if words.size() < 15 or words[0] != "1":
			continue
		count += 1
		var name: String = LdrModel._key(LdrModel.reference_of(raw))
		if have.has(name) or missing.has(name):
			continue
		# A part LDraw's library has, not one made here (a skin, a part the
		# file carries): one made here is only where its file goes with it.
		var stem: String = LdrModel.stem(name)
		var part: String = stem if _store.library.parts.has(stem) else _store.library.resolve(stem)
		if _store.library.parts.has(part) and _store.library.custom_source(part).is_empty():
			continue
		var found: bool = false
		for folder: String in ["res://vendor/ldraw/p/", "res://vendor/ldraw/parts/",
				"res://vendor/ldraw/p/48/", "res://vendor/ldraw/p/8/"]:
			if FileAccess.file_exists(folder + name):
				found = true
				break
		if not found:
			missing[name] = true
	_check("%s: every one of its %d references resolves%s" % [what, count,
		"" if missing.is_empty() else " (not: %s)" % ", ".join(PackedStringArray(missing.keys()).slice(0, 5))],
		missing.is_empty())


## [param written]'s line ends its file's, [param text]'s: CRLF throughout
## where the file is CRLF, "\n" alone where it is not.
func _line_ends(text: String, written: String, what: String) -> void:
	var crlf: bool = text.contains("\r\n")
	var lines: int = written.count("\n")
	var pairs: int = written.count("\r\n")
	_check("%s: its line ends the file's, %s (%d of %d lines end CRLF)" % [what,
		"CRLF" if crlf else "\\n alone", pairs, lines], pairs == (lines if crlf else 0))


## Each FILE section of [param text] by its name as LDraw compares it: its
## lines, the blank lines at its end aside; their line ends too where
## [param raw] (split at "\n" alone, each CRLF line keeping its CR).
static func _sections(text: String, raw: bool = false) -> Dictionary:
	# Each section's lines an Array while read: a PackedStringArray in a
	# Dictionary is a copy wherever it is taken out to append to.
	var read: Dictionary = {}
	var key: String = ""
	for line: String in (text if raw else text.replace("\r\n", "\n")).split("\n"):
		var word: String = LdrModel.section_word(line)
		if word in ["FILE", "NOFILE", "!DATA"]:
			key = ""
			if word == "FILE":
				key = LdrModel._key(LdrModel.file_name_of(line.trim_suffix("\r")))
				if read.has(key):
					key += "\n2"
				read[key] = []
			continue
		if not key.is_empty():
			(read[key] as Array).append(line)
	var out: Dictionary = {}
	for name: String in read:
		var lines := PackedStringArray(read[name])
		while not lines.is_empty() and lines[lines.size() - 1].strip_edges().is_empty():
			lines.remove_at(lines.size() - 1)
		out[name] = lines
	return out


## The lines of [param lines] placing one of [param paths] but those of
## [param skip]: line -> how many.
static func _placing(lines: PackedStringArray, paths: Array, skip: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for line: String in lines:
		var words: PackedStringArray = LdrModel._fields(line.strip_edges())
		if words.size() < 15 or words[0] != "1":
			continue
		var named: String = LdrModel._key(LdrModel.reference_of(line))
		if named in paths and not skip.has(named):
			out[line] = int(out.get(line, 0)) + 1
	return out


## The section [param written] has that [param text] has not that places
## one of [param names].
static func _new_section_placing(text: String, written: String, names: Array) -> String:
	var had: Dictionary = _sections(text)
	var now: Dictionary = _sections(written)
	for key: String in now:
		if not had.has(key) and not _placing(now[key], names, {}).is_empty():
			return key
	return ""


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


## The model written whole, held to its references resolving and its line
## ends being [param text]'s.
func _whole(name: String, text: String) -> String:
	ModelStore.write_over_files = false
	var written: String = _store.saved_text()
	ModelStore.write_over_files = true
	_note("written whole (%s)" % str(_store.get("last_whole")))
	_keep(name, written)
	_refs_resolve(written, name)
	_line_ends(text, written, name)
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


## The copy whose path is [param lower] as compared lower case, "" for none.
func _path_named(lower: String) -> String:
	for path: String in _shell.assemblies.paths():
		if path.to_lower() == lower:
			return path
	return ""


## A link of the chain copy whose path ends [param ending], lower case.
func _link(ending: String) -> BrickWorld.Brick:
	for brick: BrickWorld.Brick in _world.bricks():
		if Assemblies.path_of(brick).to_lower().ends_with(ending) and brick.part_id == "30104k02":
			return brick
	return null


## Every part under the copy at [param path] ("" the whole model) moved by
## [param by], as a copy dragged whole stands: each part by the same move,
## none held back by another in its way (Builder.put_at; move_bricks asks
## room of each, and a chain's links, each in the next's place, half
## stayed).
func _move_under(path: String, by: Vector3) -> void:
	var moves: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if path.is_empty() or Assemblies.within(Assemblies.path_of(brick), path):
			moves[brick.id] = brick.transform.translated(by)
	for brick_id: int in moves:
		_builder.put_at(brick_id, moves[brick_id])
	_main.call("_on_model_edited")
	await _frames(20)
	_note("moved %d parts of %s by %s" % [moves.size(), path if not path.is_empty() else "the model", str(by)])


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
