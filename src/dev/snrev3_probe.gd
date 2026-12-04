## snrev3: a fresh review's attacks on splitname2 (a copy written as a
## definition of its own is written as the sub-model it copies is).
##
##   godot --headless --path . --script src/dev/snrev3_probe.gd
##
## splitname2 writes a copy that went its own way ("Wing 2") as a section
## beside a section, and after IN lines only where every copy of the
## sub-model it copies is after IN lines (LdrModel.built_sections). Here,
## beside pre261 run alike (the same probe, pre261's ldr_model.gd):
## - wholekeep's house, its two wings each a copy of one sub-model, in five
##   forms: a BUILT section each wing built in one step (built_one) and in
##   two (built_two, an engine inside); after IN lines in one step (in_one)
##   and in two (in_two); after IN lines in a file of sections (mixed_two);
##   and a BUILT wing holding a lamp the catalogue lacks (held_one), so the
##   second lamp goes by a name of its own beside the held first
##   (ModelStore._hold_unit);
## - the second wing made to differ each way a copy comes to: none, painted,
##   a part moved, a part added into it, one of its parts a step later;
## - each saved: its FILE sections and the parts each holds, as a plain
##   LDraw reader reads them, and every part that reader composes, counted
##   by part, colour and place (a hash to compare with pre261's); no IN line
##   where the file had none; every section of the file still a section; a
##   second wing that differs from a BUILT Wing written as a definition of its
##   own, a BUILT section titled "Wing 2" ([method _own_after], splitname3);
##   and each saved text opened, saved byte for byte, opened again (snrev's
##   _cycle: names, "Wing 2" among them, every part by place and colour,
##   bytes, third open);
## - files older builds saved and plain MPDs (SNREV3_OLD=DIR), opened and
##   saved unedited.
## SNREV3_OUT=DIR keeps every save. SNREV3_ONLY=a form's name runs those.
extends "res://src/dev/snrev_probe.gd"

## The house with its wings after IN lines, each built in one step: what
## built_one is, flattened as the app writes a sub-model with no section.
const IN_ONE := """0 FILE wk_in1.ldr
0 In-line house
0 Name: wk_in1.ldr
0 Author: Brickworks
0 !BRICKWORKS AUTHORED_STEPS
1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
0 !BRICKWORKS IN Wing#1
1 2 -100 -24 0 1 0 0 0 1 0 0 0 1 3020.dat
1 71 -100 -48 0 1 0 0 0 1 0 0 0 1 3005.dat
0 !BRICKWORKS IN
1 15 0 -24 0 1 0 0 0 1 0 0 0 1 3068b.dat
0 STEP
0 !BRICKWORKS IN Wing#2
1 2 180 -24 0 1 0 0 0 1 0 0 0 1 3020.dat
1 71 180 -48 0 1 0 0 0 1 0 0 0 1 3005.dat
0 !BRICKWORKS IN
1 14 30 -24 0 1 0 0 0 1 0 0 0 1 3062b.dat
0 STEP
1 7 -40 0 -60 1 0 0 0 1 0 0 0 1 3005.dat
0 NOFILE
"""

## The wings after IN lines, a course of each in turn.
const IN_TWO := """0 FILE wk_in2.ldr
0 In-line house in courses
0 Name: wk_in2.ldr
0 Author: Brickworks
0 !BRICKWORKS AUTHORED_STEPS
1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
0 !BRICKWORKS IN Wing#1
1 2 -100 -24 0 1 0 0 0 1 0 0 0 1 3020.dat
0 STEP
0 !BRICKWORKS IN Wing#2
1 2 180 -24 0 1 0 0 0 1 0 0 0 1 3020.dat
0 STEP
0 !BRICKWORKS IN Wing#1
1 71 -100 -48 0 1 0 0 0 1 0 0 0 1 3005.dat
0 STEP
0 !BRICKWORKS IN Wing#2
1 71 180 -48 0 1 0 0 0 1 0 0 0 1 3005.dat
0 STEP
1 7 -40 0 -60 1 0 0 0 1 0 0 0 1 3005.dat
1 14 30 -24 0 1 0 0 0 1 0 0 0 1 3062b.dat
0 NOFILE
"""

## A file of sections (its tower one, in steps of its own) whose wings are
## after IN lines, a course of each in turn.
const MIXED_TWO := """0 FILE wk_mixed.ldr
0 Mixed house
0 Name: wk_mixed.ldr
0 Author: Brickworks
0 !BRICKWORKS AUTHORED_STEPS
1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
1 16 40 -24 -60 1 0 0 0 1 0 0 0 1 tower.ldr
0 !BRICKWORKS IN Wing#1
1 2 -100 -24 0 1 0 0 0 1 0 0 0 1 3020.dat
0 STEP
0 !BRICKWORKS IN Wing#2
1 2 180 -24 0 1 0 0 0 1 0 0 0 1 3020.dat
0 STEP
0 !BRICKWORKS IN Wing#1
1 71 -100 -48 0 1 0 0 0 1 0 0 0 1 3005.dat
0 STEP
0 !BRICKWORKS IN Wing#2
1 71 180 -48 0 1 0 0 0 1 0 0 0 1 3005.dat
0 STEP
1 14 30 -24 0 1 0 0 0 1 0 0 0 1 3062b.dat
0 NOFILE
0 FILE tower.ldr
0 Tower
0 Name: tower.ldr
0 Author: Brickworks
1 1 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat
0 STEP
1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
0 NOFILE
"""

## built_one with a lamp in each wing the catalogue lacks: nothing of it on
## the baseplate, so each lamp is held (ModelStore._hold_unit), the second
## beside the first under a name of its own.
const HELD_ONE := """0 FILE wk_held.ldr
0 Held house
0 Name: wk_held.ldr
0 Author: Brickworks
0 !BRICKWORKS AUTHORED_STEPS
1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
0 !BRICKWORKS BUILT 0=0
1 16 -100 -24 0 1 0 0 0 1 0 0 0 1 wing.ldr
1 15 0 -24 0 1 0 0 0 1 0 0 0 1 3068b.dat
0 STEP
0 !BRICKWORKS BUILT 0=1
0 !BRICKWORKS COPY 2
1 16 180 -24 0 1 0 0 0 1 0 0 0 1 wing.ldr
1 14 30 -24 0 1 0 0 0 1 0 0 0 1 3062b.dat
0 STEP
1 7 -40 0 -60 1 0 0 0 1 0 0 0 1 3005.dat
0 NOFILE
0 FILE wing.ldr
0 Wing
0 Name: wing.ldr
0 Author: Brickworks
1 2 0 0 0 1 0 0 0 1 0 0 0 1 3020.dat
1 71 0 -24 0 1 0 0 0 1 0 0 0 1 3005.dat
1 16 20 -8 0 1 0 0 0 1 0 0 0 1 lamp.ldr
0 NOFILE
0 FILE lamp.ldr
0 Lamp
0 Name: lamp.ldr
0 Author: Brickworks
1 14 0 0 0 1 0 0 0 1 0 0 0 1 zz_nosuch_lamp.dat
0 NOFILE
"""

const EDITS: Array[String] = ["none", "paint", "move", "add", "step"]

var _out3: String = ""
## case -> its plain-reader line, for the summary.
var _plain: Array = []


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
	_out3 = OS.get_environment("SNREV3_OUT")
	_out = _out3
	if not _out3.is_empty():
		DirAccess.make_dir_recursive_absolute(_out3)
	var only: String = OS.get_environment("SNREV3_ONLY")
	var forms: Dictionary = {"built_one": BUILT_ONE, "built_two": BUILT_TWO, "in_one": IN_ONE,
		"in_two": IN_TWO, "mixed_two": MIXED_TWO, "held_one": HELD_ONE}
	for form: String in forms:
		if not only.is_empty() and not only.split(",").has(form):
			continue
		for edit: String in EDITS:
			await _attack(form, str(forms[form]), edit)
	var old: String = OS.get_environment("SNREV3_OLD")
	if not old.is_empty() and (only.is_empty() or only.split(",").has("old")):
		var names: PackedStringArray = DirAccess.get_files_at(old)
		names.sort()
		for name: String in names:
			if name.get_extension() in ["ldr", "mpd"]:
				await _old_unedited(old.path_join(name))
	print("\nsnrev3 summary:")
	for line: String in _summary:
		print("  " + line)
	print("\nsnrev3 plain:")
	for line: String in _plain:
		print("  " + line)
	if _failures == 0:
		print("snrev3 probe: all checks passed")
	else:
		print("snrev3 probe: %d checks failed" % _failures)
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## [param text] opened as [param form], its second wing made to differ by
## [param edit], saved, read as a plain LDraw reader reads it, and cycled.
func _attack(form: String, text: String, edit: String) -> void:
	var label: String = "%s.%s" % [form, edit]
	print("\n%s" % label)
	await _open(text, form)
	var second: String = ""
	for path: String in _by_path():
		if path.begins_with("Wing#2") and not path.contains("/"):
			second = path
	if not _check("%s: its second wing is Wing#2 (%s)" % [label, ", ".join(_by_path().keys())],
			not second.is_empty()):
		return
	var done: String = await _differ(edit, second)
	print("  ....%s: %s" % [edit, done])
	if done.begins_with("refused"):
		_check("%s: the edit was made (%s)" % [label, done], false)
		return
	var saved: String = _store.to_text(form, true)
	_plain_read(label, text, saved)
	var own: Dictionary = {second: "Wing 2"} if _own_after(form, edit) else {}
	await _cycle(label, form, saved, _kinds_as_own(_by_path(), own), _parts_now(), own)


## Whether the save writes [param form]'s second wing, after [param edit], as
## a definition of its own, "Wing 2", a BUILT section beside its Wing
## (splitname3, LdrModel.built_sections): where the file BUILT the wing and the
## copy is not its first copy part for part (painted, a part moved or added) or
## step for step (a part of a wing built in one step a step later). The wing
## built in two steps (built_two) with its plate a step later is still its
## Wing step for step, its BUILT line its own: one section. held_one's second
## wing holds its lamp by a name of its own (ModelStore._hold_unit, "Lamp 2"),
## so it differs even unedited. A wing the file had after IN lines (in_one,
## in_two, mixed_two) is all or none: after IN lines, its name kept.
static func _own_after(form: String, edit: String) -> bool:
	if form == "held_one":
		return true
	if not form.begins_with("built_") or edit == "none":
		return false
	return not (form == "built_two" and edit == "step")


## The edit [param edit] on the copy at [param path]: what it did.
func _differ(edit: String, path: String) -> String:
	var mine: Array = _world.bricks().filter(func(brick: BrickWorld.Brick) -> bool:
		return Assemblies.path_of(brick) == path and not _store.scenery.has(brick.id))
	if edit == "none":
		return "nothing"
	if mine.is_empty():
		return "refused: no part directly in %s" % path
	# The world names a part by its number alone ("3005"), as the catalogue
	# does: asked for "3005.dat", the paint and the move took the plate and
	# the add put nothing on every form (builttwo, 12-04).
	var first: BrickWorld.Brick = mine[0]
	for brick: BrickWorld.Brick in mine:
		if brick.part_id == "3005":
			first = brick
	match edit:
		"paint":
			var painted: bool = _builder.paint_brick(first.id, 4 if first.color_code != 4 else 1)
			await _frames(4)
			return "painted %s %d" % [first.part_id, int(painted)]
		"move":
			var t: Transform3D = first.transform
			var moved: int = _builder.move_bricks({first.id: Transform3D(t.basis,
				t.origin + Vector3(20, 0, 0))})
			await _frames(4)
			return "moved %s one stud along x: %d" % [first.part_id, moved] if moved > 0 \
				else "refused: no room to move %s" % first.part_id
		"add":
			var plate: BrickWorld.Brick = first
			for brick: BrickWorld.Brick in mine:
				if brick.part_id == "3020":
					plate = brick
			var at := Transform3D(plate.transform.basis, plate.transform.origin
				+ Vector3(-20, -8, 0))
			var added: int = _builder.put_part("3024", 1, at, path)
			await _frames(2)
			if added == 0:
				return "refused: 3024 not put"
			var into: int = _builder.regroup({added: path}, "put into %s" % path)
			await _frames(4)
			var brick: BrickWorld.Brick = _world.get_brick(added)
			return "added 3024 into %s: %d, now in %s" % [path, into,
				Assemblies.path_of(brick) if brick != null else "(gone)"]
		"step":
			var before: int = first.step
			var said: String = await _say("edit_steps", {"op": "next", "bricks": [first.id]})
			await _frames(4)
			var brick: BrickWorld.Brick = _world.get_brick(first.id)
			return "%s a step later: %d -> %d (%s)" % [first.part_id, before,
				brick.step if brick != null else -1, said.get_slice("\n", 0).left(60)]
	return "refused: no such edit"


## A file an older build saved, or a plain MPD, opened and saved unedited.
func _old_unedited(file: String) -> void:
	var name: String = file.get_file().get_basename()
	var label: String = "old.%s" % file.get_file()
	print("\n%s" % label)
	var text: String = FileAccess.get_file_as_string(file)
	await _open(text, name)
	var saved: String = _store.to_text(name, true)
	_plain_read(label, text, saved)
	await _cycle(label, name, saved, _by_kind(_by_path()), _parts_now())


## [param saved] as a plain LDraw reader reads it, beside the file
## [param text] it was opened from: each FILE section and what it holds,
## every composed part counted by part, colour and place; no IN line where
## the file had none; every section the file had still a section.
func _plain_read(label: String, text: String, saved: String) -> void:
	var was: Dictionary = _sections_of(text)
	var now: Dictionary = _sections_of(saved)
	var listing := PackedStringArray()
	for key: String in now:
		listing.append("%s[%s]" % [key, ",".join(_held_by(now[key]))])
	print("  ....sections as LDraw reads them: %s" % " ".join(listing))
	var composed: Array = _composed_parts(now)
	var from_file: Array = _composed_parts(was)
	var hash: String = "%08x" % (",".join(composed).hash() & 0xffffffff)
	var lost: Array = []
	for key: String in was:
		if not now.has(key):
			lost.append(key)
	var ins_were: int = text.count(LdrModel.IN_META)
	var ins_now: int = saved.count(LdrModel.IN_META)
	_check("%s: every section the file had still a section%s" % [label,
		"" if lost.is_empty() else " (gone: %s)" % ", ".join(lost)], lost.is_empty())
	_check("%s: no IN line where the file had none (%d, the file %d)" % [label, ins_now, ins_were],
		ins_were > 0 or ins_now == 0)
	_plain.append("%-24s %d sections %s, %d IN, plain parts %d #%s (file's %d #%08x)" % [label,
		now.size(), ",".join(now.keys()), ins_now, composed.size(), hash, from_file.size(),
		",".join(from_file).hash() & 0xffffffff])


## Each FILE section of [param text] by its key (lower case), its lines.
static func _sections_of(text: String) -> Dictionary:
	var out: Dictionary = {}
	var key: String = ""
	for raw: String in text.split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("0 FILE "):
			key = line.substr(7).strip_edges().to_lower()
			out[key] = []
		elif line.begins_with("0 NOFILE"):
			key = ""
		elif line.begins_with("1 ") and not key.is_empty():
			(out[key] as Array).append(line)
	return out


## What a section's lines hold: each file a line places, with how many.
static func _held_by(lines: Array) -> PackedStringArray:
	var count: Dictionary = {}
	for line: String in lines:
		var words: PackedStringArray = line.split(" ", false)
		if words.size() < 15:
			continue
		var file: String = " ".join(words.slice(14)).to_lower()
		count[file] = int(count.get(file, 0)) + 1
	var out := PackedStringArray()
	for file: String in count:
		out.append(file if int(count[file]) == 1 else "%s x%d" % [file, int(count[file])])
	return out


## Every part a plain LDraw reader composes from the first section of
## [param sections]: "part colour x y z", sorted, places rounded to 0.01.
static func _composed_parts(sections: Dictionary) -> Array:
	var out: Array = []
	if sections.is_empty():
		return out
	_compose(sections, str(sections.keys()[0]), Transform3D.IDENTITY, 16, out, 0)
	out.sort()
	return out


static func _compose(sections: Dictionary, key: String, at: Transform3D, colour: int,
		out: Array, depth: int) -> void:
	if depth > 16:
		return
	for line: String in sections.get(key, []):
		var words: PackedStringArray = line.split(" ", false)
		if words.size() < 15:
			continue
		var n: Array = []
		for k: int in range(2, 14):
			n.append(words[k].to_float())
		var basis := Basis(Vector3(n[3], n[6], n[9]), Vector3(n[4], n[7], n[10]),
			Vector3(n[5], n[8], n[11]))
		var here: Transform3D = at * Transform3D(basis, Vector3(n[0], n[1], n[2]))
		var said: int = words[1].to_int()
		var own: int = colour if said == 16 else said
		var file: String = " ".join(words.slice(14)).to_lower()
		if sections.has(file):
			_compose(sections, file, here, own, out, depth + 1)
		else:
			var o: Vector3 = here.origin
			out.append("%s %d %.2f %.2f %.2f" % [file, own, o.x, o.y, o.z])
