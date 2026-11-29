extends SceneTree
## sectgap6: the assistant's writers through the sections table (sgrev3 F1, F2,
## F3), what sgrev3_probe leaves out: where they must still work. Calls
## nothing sectgap6 added by name, so pre261 runs it too.
##
##   godot --headless --path . --script src/dev/sectgap6_probe.gd -- --phase=undo,defer,room,nudge,replace,words
##
## undo: nothing out, a session names an assembly round Beside and pose_model
##   tags it: one Undo takes the tag back, the file as before, Redo again.
## defer: the tower out, the same names the tower's assembly round Beside:
##   pose_model leaves Beside out of it and says so; Put back lands, the next
##   pose_model tags it, and one Undo takes that back.
## room: the tower out, edit_model swaps its low brick for a 2 x 4 in the same
##   place, and edit_selection puts a 2 x 4 on its top where it stands out:
##   each goes back with the tower where it has room, so each is made, in the
##   tower, and Put back lands it there.
## nudge: the tower out and entered, its low brick nudged toward Beside: the
##   bar names Beside and the tower, and Beside is lit.
## replace: the tower out, Find and Replace (Builder.replace_bricks, a
##   session's replace_parts) makes the 1 x 4 against it a 1 x 6 reaching a
##   stud into the tower's home: no room, as with the tower standing. pre261
##   refuses it too (has_room_swapped), so this guards the table's question
##   there rather than showing a live loss.
## words: the nudge's words read in de, fr and es.

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _sections: Sections
var _assistant: Assistant
var _socket: CommandSocket
var _rpc: int = 0
var _said: PackedStringArray = []

var _path: String = ""
var _home: Dictionary = {}


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _arg(name: String, fallback: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name):
			return arg.get_slice("=", 1)
	return fallback


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 600:
		await process_frame
		if _main.get("_shell") != null and _main.get("_world") != null:
			break
	await _frames(60)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_shell = _main.get("_shell")
	_sections = _shell.sections.sections
	_assistant = _main.get("_assistant")
	_socket = CommandSocket.new()
	_socket.assistant = _assistant
	_socket.app = _main
	_main.add_child(_socket)
	for phase: String in _arg("phase", "undo,defer,room,nudge,replace,words").split(",", false):
		match phase:
			"undo": await _undo()
			"defer": await _defer()
			"room": await _room()
			"nudge": await _nudge()
			"replace": await _replace()
			"words": _words()
	print("sectgap6: %s" % ("0 FAILED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _say(tool: String, arguments: Dictionary) -> String:
	_rpc += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _rpc,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text: String = ""
	if answer is Dictionary:
		for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
			if block is Dictionary:
				text += str((block as Dictionary).get("text", ""))
		if text.is_empty() and (answer as Dictionary).has("error"):
			text = str((answer as Dictionary)["error"])
	# Whole: what a tag left out is said after the call's own words.
	return text.replace("\n", " / ")


func _edited() -> void:
	_main.call("_on_model_edited")
	await _frames(3)


func _history() -> int:
	return (_builder.get("_history") as Array).size()


func _redos() -> int:
	return (_builder.get("_redo") as Array).size()


func _bytes() -> String:
	return await _store.text_for_file(_store.title, "sectgap6")


## sgrev3's: a 6 x 6 plate, a 2 x 4 on it (Beside) and behind it Tower, two
## 2 x 4s standing on the plate.
const GAP := """0 FILE gap.ldr
0 Gap
0 Name: gap.ldr
0 Author: Brickworks
1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
0 STEP
1 4 0 -24 -20 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 16 0 -24 20 1 0 0 0 1 0 0 0 1 tower.ldr
0 STEP
0 NOFILE
0 FILE tower.ldr
0 Tower
0 Name: tower.ldr
0 Author: Brickworks
1 1 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
0 NOFILE
"""


## Open GAP, the tower's path and its parts' homes kept. False when it has none.
func _open_gap() -> bool:
	_main.call("clear_model")
	await process_frame
	_store.open_text(GAP, "gap")
	await _frames(10)
	_store.title = "gap"
	await _edited()
	_path = ""
	for path: String in _shell.assemblies.paths():
		if path.to_lower().contains("tower") and not path.contains("/"):
			_path = path
	_home = {}
	# The assemblies a session named for the model before are kept by the
	# assistant across an open (a box named round Beside in one phase took
	# Beside in the next): each phase names its own.
	var none: Array[Dictionary] = []
	_assistant.set("_declared", none)
	_assistant.set("_outside_assemblies", none)
	_assistant.set("_tagged_from", none.duplicate())
	if _path.is_empty():
		_check("gap: the model has the tower (paths %s)" % [_shell.assemblies.paths()], false)
		return false
	for brick_id: int in _shell.assemblies.ids_under(_path):
		_home[brick_id] = _world.get_brick(brick_id).transform
	return true


func _break_out() -> bool:
	var said: Dictionary = _sections.break_out(_path)
	await _edited()
	if not bool(said.get("ok", false)):
		_check("%s broke out (%s)" % [_path, said.get("words", "")], false)
	return bool(said.get("ok", false))


func _put_back() -> String:
	_shell.assemblies.enter("")
	await _frames(2)
	var back: Dictionary = _sections.put_back(_path)
	await _edited()
	return "%s: %s" % ["ok" if bool(back.get("ok", false)) else "refused", back.get("words", "")]


## The tower's part standing lowest, or highest.
func _by_height(lowest: bool) -> int:
	var best: int = 0
	for brick_id: int in _home:
		var y: float = (_home[brick_id] as Transform3D).origin.y
		if best == 0 or (y < (_home[best] as Transform3D).origin.y if lowest
				else y > (_home[best] as Transform3D).origin.y):
			best = brick_id
	return best


func _beside() -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == "3001" and not _home.has(brick.id):
			return brick.id
	return 0


## The box round [param brick] a session names an assembly by, studs and
## plates (edit_model assemblies=).
func _box_round(name: String, brick: BrickWorld.Brick) -> Dictionary:
	var studs: Vector3 = _assistant.call("_to_studs", brick, null)
	return {"name": name, "x_from": studs.x - 0.5, "x_to": studs.x + 4.5,
		"z_from": studs.z - 0.5, "z_to": studs.z + 2.5}


## Pairs of parts whose bodies share room where Save writes them
## (BrickWorld.home_of), less the stud layer: "#a+#b".
func _two_in_one() -> PackedStringArray:
	var boxes: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		var mesh: Lbm.PartMesh = _world.library.mesh_for(brick.part_id)
		if mesh == null or _store.scenery.has(brick.id):
			continue
		var box: AABB = (_world.home_of(brick) * mesh.bounds).grow(-0.5)
		box.size.y = maxf(box.size.y - 4.0, 0.5)
		boxes[brick.id] = box
	var out := PackedStringArray()
	var ids: Array = boxes.keys()
	ids.sort()
	for i: int in ids.size():
		for j: int in range(i + 1, ids.size()):
			var a: AABB = boxes[ids[i]]
			var b: AABB = boxes[ids[j]]
			if a.intersection(b).get_volume() > 0.05 * minf(a.get_volume(), b.get_volume()):
				out.append("#%d+#%d" % [ids[i], ids[j]])
	return out


# -- undo: a tag with nothing out is a step -------------------------------------------------


func _undo() -> void:
	print("\n== undo: nothing out, a session names an assembly round Beside, pose_model tags it ==")
	if not await _open_gap():
		return
	var beside: int = _beside()
	var said: String = await _say("edit_model", {"assemblies": [_box_round("Pair",
		_world.get_brick(beside))], "picture": false})
	await _edited()
	var before: String = await _bytes()
	var steps: int = _history()
	var posed: String = await _say("pose_model", {})
	await _edited()
	var tagged: String = Assemblies.path_of(_world.get_brick(beside))
	var after: String = await _bytes()
	print("    edit_model: %s / pose_model: %s; Beside #%d now in \"%s\"; steps %d -> %d"
		% [said.left(100), posed.left(100), beside, tagged, steps, _history()])
	_check("undo: pose_model tagged Beside into the assembly named round it (\"%s\")" % tagged,
		tagged.to_lower().contains("pair"))
	_check("undo: the tag is one step of the history (%d -> %d)" % [steps, _history()],
		_history() == steps + 1)
	_builder.undo()
	await _edited()
	var undone: String = await _bytes()
	_check("undo: one Undo takes the tag back (Beside in \"%s\")"
		% Assemblies.path_of(_world.get_brick(beside)),
		Assemblies.path_of(_world.get_brick(beside)).is_empty())
	_check("undo: ...and the file is as before the pose (%d bytes, %d)" % [undone.length(),
		before.length()], undone == before)
	_builder.redo()
	await _edited()
	_check("undo: Redo tags it again, the same file", await _bytes() == after
		and Assemblies.path_of(_world.get_brick(beside)) == tagged)


# -- defer: a tag into the tower out waits for Put back -------------------------------------


func _defer() -> void:
	print("\n== defer: the tower out, the tower's assembly named round Beside ==")
	if not await _open_gap():
		return
	var beside: int = _beside()
	var group: String = _world.get_brick(_home.keys()[0]).group
	var built: String = await _bytes()
	if not await _break_out():
		return
	var said: String = await _say("edit_model", {"assemblies": [_box_round(group,
		_world.get_brick(beside))], "picture": false})
	var posed: String = await _say("pose_model", {})
	await _edited()
	print("    edit_model: %s / pose_model: %s" % [said.left(100), posed.left(240)])
	_check("defer: Beside is left out of the tower while it is out (in \"%s\")"
		% Assemblies.path_of(_world.get_brick(beside)),
		Assemblies.path_of(_world.get_brick(beside)).is_empty())
	var why: int = posed.find("Left out of the assemblies")
	_check("defer: the session is told why (\"%s\")" % (posed.substr(why, 260) if why >= 0
		else posed.left(200)), why >= 0 and posed.contains("#%d" % beside))
	var pairs: PackedStringArray = _two_in_one()
	_check("defer: Save while out writes no two parts in one place (%s)" % ", ".join(pairs),
		pairs.is_empty())
	var back: String = await _put_back()
	_check("defer: Put back lands (%s)" % back, _world.broken_out.is_empty())
	var put: String = await _bytes()
	_check("defer: ...the file as built (%d bytes, %d)" % [put.length(), built.length()], put == built)
	var steps: int = _history()
	posed = await _say("pose_model", {})
	await _edited()
	var tagged: String = Assemblies.path_of(_world.get_brick(beside))
	print("    after Put back, pose_model: %s; Beside in \"%s\"" % [posed.left(120), tagged])
	_check("defer: the next pose_model tags Beside into the tower (\"%s\")" % tagged,
		tagged == _path)
	_check("defer: ...as one step (%d -> %d)" % [steps, _history()], _history() == steps + 1)
	_builder.undo()
	await _edited()
	_check("defer: one Undo takes it back, the file as built",
		await _bytes() == built and Assemblies.path_of(_world.get_brick(beside)).is_empty())


# -- room: a swap and an add that go back with the tower where they have room ---------------


func _room() -> void:
	for selected: bool in [false, true]:
		var tag: String = "edit_selection add on the top" if selected else "edit_model swap in place"
		print("\n== room: the tower out, %s ==" % tag)
		if not await _open_gap():
			continue
		var built: String = await _bytes()
		var low: int = _by_height(true)
		var top: int = _by_height(false)
		var h0: int = _history()
		if not await _break_out():
			continue
		var ids_before: Dictionary = {}
		for brick: BrickWorld.Brick in _world.bricks():
			ids_before[brick.id] = true
		var before: int = _history()
		var said: String
		if selected:
			_builder.clear_selection()
			_builder.select_brick(top, false)
			var on: Vector3 = _assistant.call("_to_studs", _world.get_brick(top), null)
			on.y += 3.0
			said = await _say("edit_selection", {"add": [{"part": "3001", "color": 4,
				"x": on.x, "y": on.y, "z": on.z, "rot": 0}], "picture": false})
			_builder.clear_selection()
		else:
			var at: Vector3 = _assistant.call("_to_studs", _world.get_brick(low), null)
			said = await _say("edit_model", {"remove": [low], "add": [{"part": "3001", "color": 2,
				"x": at.x, "y": at.y, "z": at.z, "rot": 0}], "picture": false})
		await _edited()
		var made: int = 0
		for brick: BrickWorld.Brick in _world.bricks():
			if not ids_before.has(brick.id):
				made = brick.id
		var into: String = Assemblies.path_of(_world.get_brick(made)) if made != 0 else ""
		print("    %s: %s; new #%d in \"%s\"" % [tag, said.left(200), made, into])
		_check("%s: made, where it goes back has room (#%d, steps %d -> %d)" % [tag, made, before,
			_history()], made != 0 and _history() > before)
		if made == 0:
			continue
		_check("%s: ...in the tower (\"%s\")" % [tag, into], into == _path)
		var pairs: PackedStringArray = _two_in_one()
		_check("%s: Save while out writes no two parts in one place (%s)" % [tag, ", ".join(pairs)],
			pairs.is_empty())
		var written: Vector3 = _world.home_of(_world.get_brick(made)).origin
		# On the top, a brick above it as the top is above the low one.
		var want: Vector3 = (_home[low] as Transform3D).origin if not selected \
			else (_home[top] as Transform3D).origin * 2.0 - (_home[low] as Transform3D).origin
		_check("%s: ...and writes it where it goes in the tower (%s, want %s)" % [tag, written, want],
			written.is_equal_approx(want))
		var back: String = await _put_back()
		_check("%s: Put back lands (%s)" % [tag, back], _world.broken_out.is_empty())
		_check("%s: ...and it stands where it was written (%s)" % [tag,
			_world.get_brick(made).transform.origin],
			_world.get_brick(made).transform.origin.is_equal_approx(want))
		var end: String = await _bytes()
		var at_end: int = _history()
		var undone: int = 0
		while _history() > h0 and undone < 20:
			_builder.undo()
			undone += 1
			await _frames(1)
		await _edited()
		_check("%s: Undo x%d to the start: the file as built" % [tag, undone], await _bytes() == built)
		var redone: int = 0
		while _redos() > 0 and redone < 20:
			_builder.redo()
			redone += 1
			await _frames(1)
		await _edited()
		_check("%s: Redo x%d to the end: the same file, the same steps" % [tag, redone],
			await _bytes() == end and _history() == at_end)


# -- nudge: what is in the way, said and lit ------------------------------------------------


func _nudge() -> void:
	print("\n== nudge: the tower out and entered, its low brick nudged toward Beside ==")
	if not await _open_gap():
		return
	var low: int = _by_height(true)
	var beside: int = _beside()
	var way: float = signf(_world.get_brick(beside).transform.origin.z - (_home[low] as Transform3D).origin.z)
	if not await _break_out():
		return
	_shell.assemblies.enter(_path)
	await _frames(2)
	_builder.clear_selection()
	_builder.select_brick(low, false)
	var before: int = _history()
	_main.call("_nudge_by", Vector3i(0, 0, int(way) * roundi(20.0 / BrickLattice.CELL)))
	await _frames(2)
	var words: String = ((_main.get("_bar") as Node).get("_status") as Label).text
	var verbs: Node = _main.get("_verbs")
	var lit: PackedInt64Array = verbs.get("flashed") if verbs != null else PackedInt64Array()
	print("    the bar says \"%s\"; lit %s" % [words, lit])
	_check("nudge: nothing moves", _history() == before)
	_check("nudge: the words name Beside, #%d, and the tower (\"%s\")" % [beside, words],
		words.contains("(#%d)" % beside) and words.contains(Assemblies.label(_path)))
	_check("nudge: ...and how to make room (\"%s\")" % words, words.contains("put %s back first"
		% Assemblies.label(_path)))
	_check("nudge: Beside is lit (%s)" % lit, lit.has(beside))
	if _history() == before:
		_said.append(words)
	_builder.clear_selection()
	await _put_back()


# -- replace: Find and Replace's swap beside a section out's home ---------------------------


## A 2 x 2 tower (its own sub-model) on a 6 x 6 plate and a 1 x 4 against it
## (Beside), its studs on the plate's: a 1 x 6 in the 1 x 4's place makes
## every joint the 1 x 4 did, and reaches a stud into the tower.
const LONG := """0 FILE long.ldr
0 Long
0 Name: long.ldr
0 Author: Brickworks
1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
0 STEP
1 4 20 -24 10 1 0 0 0 1 0 0 0 1 3010.dat
0 STEP
1 16 -40 -24 0 1 0 0 0 1 0 0 0 1 tower.ldr
0 STEP
0 NOFILE
0 FILE tower.ldr
0 Tower
0 Name: tower.ldr
0 Author: Brickworks
1 1 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat
0 STEP
1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
0 STEP
0 NOFILE
"""


func _replace() -> void:
	print("\n== replace: the tower out, Find and Replace makes Beside's 1 x 4 a 1 x 6 into the tower's home ==")
	_main.call("clear_model")
	await process_frame
	_store.open_text(LONG, "long")
	await _frames(10)
	_store.title = "long"
	await _edited()
	_path = ""
	for path: String in _shell.assemblies.paths():
		if path.to_lower().contains("tower"):
			_path = path
	var beside: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == "3010":
			beside = brick.id
	if _path.is_empty() or beside == 0:
		_check("long: the model has the tower and Beside (%s, #%d)" % [_path, beside], false)
		return
	var built: String = await _bytes()
	var at: Transform3D = _world.get_brick(beside).transform
	var standing: Vector2i = _builder.replace_bricks([{"brick": beside, "part": "3009", "color": 4,
		"at": at}], "replaced")
	await _edited()
	_check("replace: with the tower standing, no room for the 1 x 6 (changed %d, no room %d)"
		% [standing.x, standing.y], standing.x == 0)
	if not await _break_out():
		return
	var steps: int = _history()
	var out: Vector2i = _builder.replace_bricks([{"brick": beside, "part": "3009", "color": 4,
		"at": at}], "replaced")
	await _edited()
	var pairs: PackedStringArray = _two_in_one()
	print("    the tower out: changed %d, no room %d; Save would write two in one place: %s"
		% [out.x, out.y, ", ".join(pairs)])
	_check("replace: the tower out, its home kept: no room for the 1 x 6 either (changed %d)" % out.x,
		out.x == 0 and _history() == steps)
	_check("replace: Save while out writes no two parts in one place (%s)" % ", ".join(pairs),
		pairs.is_empty())
	var back: String = await _put_back()
	_check("replace: Put back lands (%s)" % back, _world.broken_out.is_empty())
	_check("replace: ...the file as built", await _bytes() == built)


func _words() -> void:
	print("\n== words: the nudge's words read in de, fr, es ==")
	if _said.is_empty():
		_check("words: a nudge's words were seen", false)
		return
	for code: String in ["de", "fr", "es"]:
		Language.apply(code)
		for text: String in _said:
			var left: Array = Language.left_in_english(text).filter(func(bit: Variant) -> bool:
				return str(bit).strip_edges() != "Tower")
			print("    %s: %s" % [code, Language.says(text)])
			_check("words %s: said in full (left in English: %s)" % [code, left], left.is_empty())
	Language.apply("en")
