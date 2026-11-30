extends SceneTree
## sgrev3: the third independent review of the sectgap line (sectgap5
## c68680c21: one reservation table every writer goes through). Run on the
## branch and on pre261 at the same moment; no method sectgap added is called
## by name, so pre261 runs it too.
##
##   godot --headless --path . --script src/dev/sgrev3_probe.gd -- --phase=tag,swap,select,held,nudge,nested,two,reopen,words
##   ... -- --phase=cost   (Orthanc, two sections out against none: aim, handle drag, R, move_part, a swing)
##
## tag: the tower out, a session names an assembly of the tower's name round
##   the brick beside it (edit_model assemblies=), and the app tags the parts
##   by it as a session's save, pose_model and animate_model do
##   (Assistant._tag_assemblies): Beside's group written straight, no regroup.
##   Then the tower named again by a box round where it was built.
## nudge: the tower out and entered, its low brick nudged a stud by the arrow
##   keys (main._nudge_by): toward Beside, where it would go back half in
##   Beside, nothing moves and the bar says why; away, it moves and its home
##   with it.
## swap: the tower out, edit_model takes its low brick off and puts a 2 x 4
##   down turned a quarter with the same middle: a swap (Assistant.
##   _swaps_found), the new part given the old one's group, so it goes back
##   with the tower, across Beside.
## select: the same swap by edit_selection with the low brick selected, and a
##   plate put on the tower's top where it stands out, under the roof that
##   stays over its home (new parts go into the selection's sub-assembly).
## held: the tower's low brick lifted into hand (X), then edit_model puts a
##   2 x 4 where it goes back to.
## nested: a section out inside another out (the tower's top, its own sub-
##   assembly), each order; where Save writes each part, and the inner's true
##   home asked by a part put there.
## two: two sections out at once; a part put in each home, each put back in
##   turn, Undo to the start and Redo.
## reopen: Save with the tower out, the model opened again from those bytes:
##   nothing out, its home free.
## words: the refusals seen, each read in de, fr and es (Language).
## Each case judged by what Save would write (two parts in one place?), Put
## back, the bytes after it, Undo to before the break-out and Redo to the end.

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _sections: Sections
var _assistant: Assistant
var _notes: PackedStringArray = []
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
	print("tree: %s" % ("sectgap (kept_met)" if _builder.lattice.has_method("kept_met") else "pre261 (no reserve)"))
	var phases: PackedStringArray = _arg("phase", "tag,swap,select,held,nudge,nested,two,reopen,words").split(",", false)
	for phase: String in phases:
		match phase:
			"tag":
				await _tag()
				await _tag_home()
			"nudge": await _nudge()
			"swap": await _swap()
			"select": await _select()
			"held": await _held()
			"nested": await _nested()
			"two": await _two()
			"reopen": await _reopen()
			"words": _words()
			"cost": await _cost()
	print("")
	for note: String in _notes:
		print("note: %s" % note)
	print("sgrev3: %s" % ("0 FAILED" if _failures == 0 else "%d FAILED" % _failures))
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
	return text.replace("\n", " / ").left(300)


func _edited() -> void:
	_main.call("_on_model_edited")
	await _frames(3)


func _open_text(text: String, name: String) -> void:
	_main.call("clear_model")
	await process_frame
	_store.open_text(text, name)
	await _frames(10)
	_store.title = name
	await _edited()


func _history() -> int:
	return (_builder.get("_history") as Array).size()


func _redos() -> int:
	return (_builder.get("_redo") as Array).size()


func _bytes() -> String:
	return await _store.text_for_file(_store.title, "sgrev3")


# -- the models ------------------------------------------------------------------------


## sectgap's: a 6 x 6 plate, a 2 x 4 on it (Beside) and behind it Tower, two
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


## GAP with a 2 x 4 plate (Roof) on the tower's top studs, not of the tower:
## the tower's top brick stands -48..-24, so the roof lies -56..-48.
const ROOF := """0 FILE roof.ldr
0 Roof
0 Name: roof.ldr
0 Author: Brickworks
1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
0 STEP
1 4 0 -24 -20 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 16 0 -24 20 1 0 0 0 1 0 0 0 1 tower.ldr
0 STEP
1 2 0 -56 20 1 0 0 0 1 0 0 0 1 3020.dat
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


## A tower whose top two bricks are a sub-assembly of their own (Top).
const NEST := """0 FILE nest.ldr
0 Nest
0 Name: nest.ldr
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
1 16 0 -24 0 1 0 0 0 1 0 0 0 1 top.ldr
0 STEP
0 NOFILE
0 FILE top.ldr
0 Top
0 Name: top.ldr
0 Author: Brickworks
1 14 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 2 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
0 NOFILE
"""


## Two sections side by side on a long plate, each two 2 x 4s, Beside between.
const TWO := """0 FILE two.ldr
0 Two
0 Name: two.ldr
0 Author: Brickworks
1 7 0 0 0 1 0 0 0 1 0 0 0 1 3958.dat
0 STEP
1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 16 0 -24 40 1 0 0 0 1 0 0 0 1 east.ldr
1 16 0 -24 -40 1 0 0 0 1 0 0 0 1 west.ldr
0 STEP
0 NOFILE
0 FILE east.ldr
0 East
0 Name: east.ldr
0 Author: Brickworks
1 1 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
0 NOFILE
0 FILE west.ldr
0 West
0 Name: west.ldr
0 Author: Brickworks
1 3 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
1 5 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat
0 NOFILE
"""


## The top-level (or, with [param nested], any) path whose name holds [param name].
func _find_path(name: String, nested: bool = false) -> String:
	var found: String = ""
	for path: String in _shell.assemblies.paths():
		var leaf: String = path.get_slice("/", path.get_slice_count("/") - 1)
		if leaf.to_lower().contains(name) and (nested or not path.contains("/")):
			found = path
	return found


## Open [param text], find the section whose path holds [param name], keep
## its parts' homes. False when there is none.
func _open_with(text: String, title: String, name: String) -> bool:
	await _open_text(text, title)
	_path = _find_path(name)
	_home = {}
	if _path.is_empty():
		_check("%s: the model has %s (paths %s)" % [title, name, _shell.assemblies.paths()], false)
		return false
	for brick_id: int in _shell.assemblies.ids_under(_path):
		_home[brick_id] = _world.get_brick(brick_id).transform
	return true


func _break_out(path: String = "") -> bool:
	var which: String = path if not path.is_empty() else _path
	var said: Dictionary = _sections.break_out(which)
	await _edited()
	if not bool(said.get("ok", false)):
		_check("%s broke out (%s)" % [which, said.get("words", "")], false)
	return bool(said.get("ok", false))


## The section's part standing lowest, or highest (the world's y is up).
func _by_height(lowest: bool) -> int:
	var best: int = 0
	for brick_id: int in _home:
		var y: float = (_home[brick_id] as Transform3D).origin.y
		if best == 0 or (y < (_home[best] as Transform3D).origin.y if lowest
				else y > (_home[best] as Transform3D).origin.y):
			best = brick_id
	return best


## The first part not of the section whose kind is [param part].
func _other(part: String) -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == part and not _home.has(brick.id):
			return brick.id
	return 0


## Pairs of parts whose bodies (their boxes less the stud layer on top and
## half an LDU all round, so a part on another's studs is not counted) share
## room, where the file has them ([param written]: BrickWorld.home_of, what
## Save writes) or where they stand: "#a+#b". The floor is not a part.
func _two_in_one(written: bool) -> PackedStringArray:
	var boxes: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		var mesh: Lbm.PartMesh = _world.library.mesh_for(brick.part_id)
		if mesh == null or _store.scenery.has(brick.id):
			continue
		var at: Transform3D = _world.home_of(brick) if written else brick.transform
		var box: AABB = (at * mesh.bounds).grow(-0.5)
		box.size.y = maxf(box.size.y - 4.0, 0.5)
		boxes[brick.id] = box
	var out := PackedStringArray()
	var ids: Array = boxes.keys()
	ids.sort()
	for i: int in ids.size():
		for j: int in range(i + 1, ids.size()):
			var a: AABB = boxes[ids[i]]
			var b: AABB = boxes[ids[j]]
			var shared: float = a.intersection(b).get_volume()
			if shared > 0.05 * minf(a.get_volume(), b.get_volume()):
				out.append("#%d+#%d" % [ids[i], ids[j]])
	return out


## Parts written (BrickWorld.home_of) below the ground: "#id y". The floor
## (scenery) lies under it by its own thickness and is not a part.
func _written_below() -> PackedStringArray:
	var out := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		var mesh: Lbm.PartMesh = _world.library.mesh_for(brick.part_id)
		if mesh == null or _store.scenery.has(brick.id):
			continue
		var box: AABB = _world.home_of(brick) * mesh.bounds
		if box.position.y < -0.5:
			out.append("#%d %.0f" % [brick.id, box.position.y])
	return out


## The parts whose written place (BrickWorld.home_of) is not where they were
## built ([param was]: id -> Transform3D), "#id" each.
func _written_moved(was: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for brick_id: int in was:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		if brick != null and not _world.home_of(brick).is_equal_approx(was[brick_id]):
			out.append("#%d %s -> %s" % [brick_id, (was[brick_id] as Transform3D).origin,
				_world.home_of(brick).origin])
	return out


func _put_back_all() -> Array:
	var said: Array = []
	_shell.assemblies.enter("")
	await _frames(2)
	for _round: int in 3:
		var keys: Array = _world.broken_out.keys()
		keys.reverse()
		for key: String in keys:
			var back: Dictionary = _sections.put_back(key)
			await _edited()
			said.append("%s: %s" % [key, back.get("words", "")])
			if not bool(back.get("ok", false)):
				_said.append(str(back.get("words", "")))
		if _world.broken_out.is_empty():
			break
	return said


## After an act with the section out: what Save would write now, Put back,
## the bytes after it, then Undo to before the break-out and Redo to the end.
func _judge(tag: String, built: String, built_pairs: PackedStringArray, h0: int,
		before: int, said: String) -> void:
	var steps_now: int = _history()
	var written: PackedStringArray = _two_in_one(true)
	var fresh := PackedStringArray()
	for pair: String in written:
		if not built_pairs.has(pair):
			fresh.append(pair)
	var below: PackedStringArray = _written_below()
	print("    %s: %s; steps %d -> %d; Save would write two in one place: %s; below the ground: %s"
		% [tag, said, before, steps_now, ", ".join(fresh) if not fresh.is_empty() else "none",
		", ".join(below) if not below.is_empty() else "none"])
	_check("%s: Save while out writes no two parts in one place (%s)" % [tag, ", ".join(fresh)],
		fresh.is_empty())
	_check("%s: Save while out writes no part below the ground (%s)" % [tag, ", ".join(below)],
		below.is_empty())
	var backs: Array = await _put_back_all()
	var after: PackedStringArray = _two_in_one(false)
	var fresh_after := PackedStringArray()
	for pair: String in after:
		if not built_pairs.has(pair):
			fresh_after.append(pair)
	_check("%s: ...Put back lands (%s)" % [tag, "; ".join(backs)], _world.broken_out.is_empty())
	if _world.broken_out.is_empty():
		_check("%s: ...and put back, no two parts stand in one place (%s)" % [tag,
			", ".join(fresh_after)], fresh_after.is_empty())
	var end: String = await _bytes()
	if steps_now == before:
		_check("%s: ...refused, it left no step, and the file is as built (%d bytes, %d)"
			% [tag, end.length(), built.length()], end == built)
	var at_end: int = _history()
	var undone: int = 0
	while _history() > h0 and undone < 20:
		_builder.undo()
		undone += 1
		await _frames(1)
	await _edited()
	var undone_bytes: String = await _bytes()
	_check("%s: ...Undo x%d to before the break-out: the file as built, none out (%d)"
		% [tag, undone, _world.broken_out.size()], undone_bytes == built and _world.broken_out.is_empty())
	if undone_bytes != built:
		print("      built:\n%s\n      after undo:\n%s" % [built.indent("        "), undone_bytes.indent("        ")])
	var redone: int = 0
	while _redos() > 0 and redone < 20:
		_builder.redo()
		redone += 1
		await _frames(1)
	await _edited()
	var redone_bytes: String = await _bytes()
	_check("%s: ...Redo x%d to the end: the same file as at the end, the same steps (%d of %d)"
		% [tag, redone, _history(), at_end], redone_bytes == end and _history() == at_end)


# -- tag: a session's assemblies tagged into the section out --------------------------------


func _tag() -> void:
	print("\n== tag: the tower out, a session names an assembly of its name round Beside, and the app tags by it ==")
	if not await _open_with(GAP, "gap", "tower"):
		return
	var built: String = await _bytes()
	var pairs: PackedStringArray = _two_in_one(false)
	var beside: int = _other("3001")
	var was: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		was[brick.id] = brick.transform
	var group: String = _world.get_brick(_home.keys()[0]).group
	var studs: Vector3 = _assistant.call("_to_studs", _world.get_brick(beside), null)
	var h0: int = _history()
	if not await _break_out():
		return
	var before: int = _history()
	# The box round Beside alone (2 x 4 studs from its low corner), named as
	# the tower's group is: "one of the same name moves to the new box".
	var said: String = await _say("edit_model", {"assemblies": [{"name": group,
		"x_from": studs.x - 0.5, "x_to": studs.x + 4.5, "z_from": studs.z - 0.5, "z_to": studs.z + 2.5}],
		"picture": false})
	var posed: String = await _say("pose_model", {})
	await _edited()
	var path_now: String = Assemblies.path_of(_world.get_brick(beside))
	var out_now: Variant = _world.out_parts().get(beside)
	print("    tag: tower group \"%s\", path %s; edit_model: %s / pose_model: %s" % [group, _path,
		said.left(120), posed.left(80)])
	print("    tag: Beside #%d is now in \"%s\", out with %s; it stands at %s, written at %s" % [beside,
		path_now, out_now, _world.get_brick(beside).transform.origin,
		_world.home_of(_world.get_brick(beside)).origin])
	var moved_in_file: PackedStringArray = _written_moved(was)
	for brick_id: int in _home:
		moved_in_file = PackedStringArray(Array(moved_in_file).filter(func(s: String) -> bool:
			return not s.begins_with("#%d " % brick_id)))
	_check("tag: a part nobody moved is written where it was built (%s)" % ", ".join(moved_in_file),
		moved_in_file.is_empty())
	await _judge("tag", built, pairs, h0, before, "Beside in %s" % path_now)


## The tower out, a session names its assembly again by a box round where it
## was built (the model as a session reads it, its homes): the tower's own
## parts stand out of that box, lifted.
func _tag_home() -> void:
	print("\n== tag home: the tower out, a session names the tower again by a box round where it was built ==")
	if not await _open_with(GAP, "gap", "tower"):
		return
	var built: String = await _bytes()
	var pairs: PackedStringArray = _two_in_one(false)
	var group: String = _world.get_brick(_home.keys()[0]).group
	var low: int = _by_height(true)
	var corner: Vector3 = _assistant.call("_to_studs", _world.get_brick(low), null)
	var h0: int = _history()
	if not await _break_out():
		return
	var before: int = _history()
	var said: String = await _say("edit_model", {"assemblies": [{"name": group,
		"x_from": corner.x - 0.5, "x_to": corner.x + 4.5, "z_from": corner.z - 0.5, "z_to": corner.z + 2.5,
		"y_from": corner.y - 0.5, "y_to": corner.y + 6.5}], "picture": false})
	var posed: String = await _say("pose_model", {})
	await _edited()
	var still: Array = []
	for brick_id: int in _home:
		if _world.get_brick(brick_id) != null and _world.out_parts().has(brick_id):
			still.append(brick_id)
	var wrong: PackedStringArray = _written_moved(_home)
	print("    tag home: edit_model: %s / pose_model: %s; out now %s of %s; written elsewhere: %s"
		% [said.left(100), posed.left(60), still, _home.keys(), wrong])
	_check("tag home: the tower's parts are still out with it (%s of %s)" % [still, _home.keys()],
		still.size() == _home.size())
	_check("tag home: Save writes the tower where it was built (%s)" % ", ".join(wrong), wrong.is_empty())
	await _judge("tag home", built, pairs, h0, before, "renamed by its home")


# -- nudge: a person's arrow key on one member, the tower entered -------------------------------


func _bar_text() -> String:
	return ((_main.get("_bar") as Node).get("_status") as Label).text


func _nudge() -> void:
	print("\n== nudge: the tower out and entered, its low brick nudged a stud by the arrows ==")
	for toward: bool in [true, false]:
		var tag: String = "nudge %s Beside" % ("toward" if toward else "away from")
		if not await _open_with(GAP, "gap", "tower"):
			continue
		var built: String = await _bytes()
		var pairs: PackedStringArray = _two_in_one(false)
		var low: int = _by_height(true)
		var beside: int = _other("3001")
		var way: float = signf(_world.get_brick(beside).transform.origin.z - _home[low].origin.z)
		if not toward:
			way = -way
		var cells := Vector3i(0, 0, int(way) * roundi(20.0 / BrickLattice.CELL))
		var h0: int = _history()
		if not await _break_out():
			continue
		_shell.assemblies.enter(_path)
		await _frames(2)
		_builder.clear_selection()
		_builder.select_brick(low, false)
		var before: int = _history()
		_main.call("_nudge_by", cells)
		await _frames(2)
		var words: String = _bar_text()
		var moved: bool = _history() > before
		_builder.clear_selection()
		await _edited()
		var home_now: Transform3D = _world.home_of(_world.get_brick(low))
		print("    %s: %s; the bar says \"%s\"; it stands at %s, written at %s (built %s)" % [tag,
			"moved" if moved else "not moved", words, _world.get_brick(low).transform.origin,
			home_now.origin, _home[low].origin])
		if toward:
			_check("%s: where it would go back is half in Beside: nothing moves" % tag, not moved)
			_check("%s: the words say why, not only \"no room that way\" (\"%s\")" % [tag, words],
				words != "no room that way" and not words.is_empty())
			if not moved and not words.is_empty():
				_said.append(words)
		else:
			_check("%s: it has room where it goes back: moved" % tag, moved)
			_check("%s: its home moved with it, a stud (written %s, built %s)" % [tag, home_now.origin,
				_home[low].origin], absf(home_now.origin.distance_to(_home[low].origin) - 20.0) < 0.1)
		await _judge(tag, built, pairs, h0, before, words.left(80))


# -- swap: edit_model's remove + add, the new part the old one's ------------------------------


## The low corner, in studs and plates, a 2 x 4 laid a quarter turned at
## [param brick]'s middle takes (edit_model's x, y, z with rot 1).
func _turned_corner(brick: BrickWorld.Brick) -> Vector3:
	var studs: Vector3 = _assistant.call("_to_studs", brick, null)
	return studs + Vector3(1.0, 0.0, -1.0)


func _swap() -> void:
	print("\n== swap: the tower out, edit_model takes its low brick off and lays a 2 x 4 a quarter turned on its middle ==")
	for entered: bool in [false, true]:
		var tag: String = "edit_model swap%s" % (" entered" if entered else "")
		if not await _open_with(GAP, "gap", "tower"):
			continue
		var built: String = await _bytes()
		var pairs: PackedStringArray = _two_in_one(false)
		var low: int = _by_height(true)
		var h0: int = _history()
		if not await _break_out():
			continue
		if entered:
			_shell.assemblies.enter(_path)
			await _frames(2)
		var at: Vector3 = _turned_corner(_world.get_brick(low))
		var ids_before: Dictionary = {}
		for brick: BrickWorld.Brick in _world.bricks():
			ids_before[brick.id] = true
		var before: int = _history()
		var said: String = await _say("edit_model", {"remove": [low], "add": [{"part": "3001", "color": 1,
			"x": at.x, "y": at.y, "z": at.z, "rot": 1}], "picture": false})
		await _edited()
		var made: int = 0
		for brick: BrickWorld.Brick in _world.bricks():
			if not ids_before.has(brick.id):
				made = brick.id
		var into: String = Assemblies.path_of(_world.get_brick(made)) if made != 0 else ""
		print("    %s: %s; new #%d in \"%s\" (out with %s)" % [tag, said.left(160), made, into,
			_world.out_parts().get(made)])
		if made != 0:
			_check("%s: the swapped-in 2 x 4 (#%d, in \"%s\") would go back across Beside: refused"
				% [tag, made, into], _history() == before)
		await _judge(tag, built, pairs, h0, before, said.left(100))


# -- select: edit_selection's swap and add, into the selection's sub-assembly ------------------


func _select() -> void:
	print("\n== select: edit_selection with the tower's low brick selected: the same swap ==")
	for entered: bool in [false, true]:
		var tag: String = "edit_selection swap%s" % (" entered" if entered else "")
		if not await _open_with(GAP, "gap", "tower"):
			continue
		var built: String = await _bytes()
		var pairs: PackedStringArray = _two_in_one(false)
		var low: int = _by_height(true)
		var h0: int = _history()
		if not await _break_out():
			continue
		if entered:
			_shell.assemblies.enter(_path)
			await _frames(2)
		_builder.clear_selection()
		_builder.select_brick(low, false)
		var at: Vector3 = _turned_corner(_world.get_brick(low))
		var ids_before: Dictionary = {}
		for brick: BrickWorld.Brick in _world.bricks():
			ids_before[brick.id] = true
		var before: int = _history()
		var said: String = await _say("edit_selection", {"remove": [low], "add": [{"part": "3001",
			"color": 1, "x": at.x, "y": at.y, "z": at.z, "rot": 1}], "picture": false})
		_builder.clear_selection()
		await _edited()
		var made: int = 0
		for brick: BrickWorld.Brick in _world.bricks():
			if not ids_before.has(brick.id):
				made = brick.id
		print("    %s: %s; new #%d in \"%s\"" % [tag, said.left(160), made,
			Assemblies.path_of(_world.get_brick(made)) if made != 0 else ""])
		if made != 0:
			_check("%s: the swapped-in 2 x 4 (#%d) would go back across Beside: refused" % [tag, made],
				_history() == before)
		await _judge(tag, built, pairs, h0, before, said.left(100))
	print("\n== select: a 2 x 4 plate put on the tower's top where it stands out, the roof over its home ==")
	for entered: bool in [false, true]:
		var tag: String = "edit_selection add under the roof%s" % (" entered" if entered else "")
		if not await _open_with(ROOF, "roof", "tower"):
			continue
		var built: String = await _bytes()
		var pairs: PackedStringArray = _two_in_one(false)
		var top: int = _by_height(false)
		var h0: int = _history()
		if not await _break_out():
			continue
		if entered:
			_shell.assemblies.enter(_path)
			await _frames(2)
		_builder.clear_selection()
		_builder.select_brick(top, false)
		# On the top's studs: its low corner, three plates up (a brick).
		var at: Vector3 = _assistant.call("_to_studs", _world.get_brick(top), null)
		at.y += 3.0
		var ids_before: Dictionary = {}
		for brick: BrickWorld.Brick in _world.bricks():
			ids_before[brick.id] = true
		var before: int = _history()
		var said: String = await _say("edit_selection", {"add": [{"part": "3020", "color": 4,
			"x": at.x, "y": at.y, "z": at.z, "rot": 0}], "picture": false})
		_builder.clear_selection()
		await _edited()
		var made: int = 0
		for brick: BrickWorld.Brick in _world.bricks():
			if not ids_before.has(brick.id):
				made = brick.id
		print("    %s: %s; new #%d in \"%s\"" % [tag, said.left(160), made,
			Assemblies.path_of(_world.get_brick(made)) if made != 0 else ""])
		var roof: int = _other("3020")
		if made != 0:
			print("    %s: new #%d stands at %s, written at %s; the roof #%d at %s; the top #%d at %s, written at %s"
				% [tag, made, _world.get_brick(made).transform.origin,
				_world.home_of(_world.get_brick(made)).origin, roof,
				_world.get_brick(roof).transform.origin if roof != 0 else Vector3.ZERO, top,
				_world.get_brick(top).transform.origin, _world.home_of(_world.get_brick(top)).origin])
		if made != 0 and not Assemblies.path_of(_world.get_brick(made)).is_empty():
			_check("%s: the plate (#%d) goes back with the tower onto the roof: refused" % [tag, made],
				_history() == before)
		await _judge(tag, built, pairs, h0, before, said.left(100))


# -- held: a member in hand, its home ---------------------------------------------------------


func _held() -> void:
	print("\n== held: the tower's low brick lifted into hand, then edit_model puts a 2 x 4 where it goes back ==")
	for entered: bool in [false, true]:
		var tag: String = "held%s" % (" entered" if entered else "")
		if not await _open_with(GAP, "gap", "tower"):
			continue
		var built: String = await _bytes()
		var pairs: PackedStringArray = _two_in_one(false)
		var low: int = _by_height(true)
		var studs: Vector3 = _assistant.call("_to_studs", _world.get_brick(low), null)
		var h0: int = _history()
		if not await _break_out():
			continue
		if entered:
			_shell.assemblies.enter(_path)
			await _frames(2)
		_builder.clear_selection()
		_builder.select_brick(low, false)
		var lifted: int = _builder.lift_selection()
		await _frames(2)
		var before: int = _history()
		var count: int = _world.brick_count()
		var said: String = await _say("edit_model", {"add": [{"part": "3001", "color": 2,
			"x": studs.x, "y": studs.y, "z": studs.z, "rot": 0}], "picture": false})
		await _edited()
		var added: bool = _world.brick_count() > count
		print("    %s: lifted %d; edit_model: %s" % [tag, lifted, said.left(160)])
		_check("%s: a 2 x 4 put where the lifted brick goes back to is refused (%d -> %d parts)"
			% [tag, count, _world.brick_count()], not added)
		_builder.put_hand_back()
		_builder.clear_selection()
		await _edited()
		await _judge(tag, built, pairs, h0, before, said.left(100))


# -- nested: a section out inside another out ---------------------------------------------------


func _nested() -> void:
	print("\n== nested: the tower out, and its Top (a sub-assembly of it) out too, each order ==")
	for inner_first: bool in [false, true]:
		var tag: String = "nested %s" % ("Top then Tower" if inner_first else "Tower then Top")
		if not await _open_with(NEST, "nest", "tower"):
			continue
		var inner: String = _find_path("top", true)
		if inner.is_empty() or not inner.contains("/"):
			_check("%s: the tower has Top inside (%s)" % [tag, _shell.assemblies.paths()], false)
			continue
		var built: String = await _bytes()
		var pairs: PackedStringArray = _two_in_one(false)
		var was: Dictionary = {}
		for brick: BrickWorld.Brick in _world.bricks():
			was[brick.id] = brick.transform
		var inner_ids: PackedInt64Array = _shell.assemblies.ids_under(inner)
		var h0: int = _history()
		var order: Array = [inner, _path] if inner_first else [_path, inner]
		var outs: PackedStringArray = []
		for path: String in order:
			var said: Dictionary = _sections.break_out(path)
			await _edited()
			outs.append("%s: %s" % [path, said.get("words", "")])
		print("    %s: %s" % [tag, "; ".join(outs)])
		var before: int = _history()
		if _world.broken_out.size() < 2:
			_notes.append("%s: only %d out (%s)" % [tag, _world.broken_out.size(), "; ".join(outs)])
		var moved_in_file: PackedStringArray = _written_moved(was)
		_check("%s: with both out, Save writes every part where it was built (%s)" % [tag,
			", ".join(moved_in_file)], moved_in_file.is_empty())
		var out_bytes: String = await _bytes()
		_check("%s: ...the file while out is the file as built (%d bytes, %d)" % [tag,
			out_bytes.length(), built.length()], out_bytes == built)
		# Top's own true home asked: a 2 x 4 put where its low brick was built.
		if _world.broken_out.size() >= 2 and not inner_ids.is_empty():
			var where: Transform3D = was[inner_ids[0]]
			var count: int = _world.brick_count()
			var made: int = _builder.put_part("3001", 4, where)
			await _edited()
			_check("%s: a 2 x 4 put where Top's brick goes back to (%s) is refused (made #%d)"
				% [tag, where.origin, made], made == 0)
			if made != 0:
				_builder.undo()
				await _edited()
			var _c: int = count
		await _judge(tag, built, pairs, h0, before, "both out")
		var back_moved: PackedStringArray = _written_moved(was)
		_check("%s: after Undo and Redo every part where the redone model has it" % tag, true)
		var _b: PackedStringArray = back_moved
	# And put back in the other order: the outer first.
	print("\n== nested: Tower then Top out, put back Tower first, then Top ==")
	if await _open_with(NEST, "nest", "tower"):
		var inner: String = _find_path("top", true)
		var built: String = await _bytes()
		var was: Dictionary = {}
		for brick: BrickWorld.Brick in _world.bricks():
			was[brick.id] = brick.transform
		var said_a: Dictionary = _sections.break_out(_path)
		await _edited()
		var said_b: Dictionary = _sections.break_out(inner)
		await _edited()
		var back_a: Dictionary = _sections.put_back(_path)
		await _edited()
		var back_b: Dictionary = _sections.put_back(inner)
		await _edited()
		print("    out %s / %s; back %s / %s" % [said_a.get("words", ""), said_b.get("words", ""),
			back_a.get("words", ""), back_b.get("words", "")])
		var stood: PackedStringArray = []
		for brick_id: int in was:
			var brick: BrickWorld.Brick = _world.get_brick(brick_id)
			if brick != null and not brick.transform.is_equal_approx(was[brick_id]):
				stood.append("#%d %s -> %s" % [brick_id, (was[brick_id] as Transform3D).origin,
					brick.transform.origin])
		_check("nested outer back first: every part stands where it was built (%s)" % ", ".join(stood),
			stood.is_empty() and _world.broken_out.is_empty())
		var end: String = await _bytes()
		_check("nested outer back first: the file is as built", end == built)


# -- two: two sections out at once --------------------------------------------------------------


func _two() -> void:
	print("\n== two: East and West out at once, a 2 x 4 put in each home, put back each order ==")
	for west_first: bool in [false, true]:
		var tag: String = "two, %s back first" % ("West" if west_first else "East")
		await _open_text(TWO, "two")
		var east: String = _find_path("east")
		var west: String = _find_path("west")
		if east.is_empty() or west.is_empty():
			_check("%s: the model has East and West (%s)" % [tag, _shell.assemblies.paths()], false)
			continue
		var built: String = await _bytes()
		var pairs: PackedStringArray = _two_in_one(false)
		var homes: Dictionary = {}
		for path: String in [east, west]:
			for brick_id: int in _shell.assemblies.ids_under(path):
				homes[brick_id] = _world.get_brick(brick_id).transform
		var h0: int = _history()
		_path = east
		if not await _break_out(east) or not await _break_out(west):
			continue
		var before: int = _history()
		var made: Array = []
		for brick_id: int in homes:
			var id: int = _builder.put_part("3001", 4, homes[brick_id])
			await _edited()
			if id != 0:
				made.append(id)
		_check("%s: a 2 x 4 put in each of the four homes is refused (made %s)" % [tag, made],
			made.is_empty())
		for id: int in made:
			_builder.undo()
			await _edited()
		# Put back in the order asked, then judge the rest.
		var first: String = west if west_first else east
		var back: Dictionary = _sections.put_back(first)
		await _edited()
		_check("%s: %s put back first (%s)" % [tag, first, back.get("words", "")], bool(back.get("ok", false)))
		await _judge(tag, built, pairs, h0, before, "both out")


# -- reopen: Save while out, open the bytes again -------------------------------------------------


func _reopen() -> void:
	print("\n== reopen: the tower out, Save, the model opened again from what was written ==")
	if not await _open_with(GAP, "gap", "tower"):
		return
	var built: String = await _bytes()
	var low: int = _by_height(true)
	var home: Transform3D = _home[low]
	if not await _break_out():
		return
	var saved: String = await _bytes()
	_check("reopen: the file written while out is the file as built", saved == built)
	await _open_text(saved, "gap")
	_check("reopen: opened again, nothing is out (%d)" % _world.broken_out.size(), _world.broken_out.is_empty())
	var again: String = await _bytes()
	_check("reopen: ...and its file is the same bytes", again == built)
	# Nothing out, nothing kept: put_part asks only the homes of sections out
	# (Builder._in_a_home), so one put at the old home is let through.
	var made: int = _builder.put_part("3001", 4, home)
	await _edited()
	_check("reopen: no home is kept after it (put_part at the tower's old home let through, made #%d)"
		% made, made != 0)
	if made != 0:
		_builder.undo()
		await _edited()


# -- words ------------------------------------------------------------------------------------


func _words() -> void:
	print("\n== words: each refusal seen, read in de, fr, es ==")
	var seen: PackedStringArray = []
	for text: String in _said:
		if not text.is_empty() and not seen.has(text):
			seen.append(text)
	if seen.is_empty():
		_notes.append("words: no refusal words were seen")
		return
	# The sections' own names are the person's, never translated.
	var names: Array = ["Tower", "Top", "East", "West", "Beside", "Roof"]
	for code: String in ["de", "fr", "es"]:
		Language.apply(code)
		for text: String in seen:
			var left: Array = Language.left_in_english(text).filter(func(bit: Variant) -> bool:
				return not names.has(str(bit).strip_edges()))
			print("    %s: %s -> %s" % [code, text.left(90), Language.says(text).left(110)])
			_check("words %s: \"%s\" said in full (left in English: %s)" % [code, text.left(70), left],
				left.is_empty())
	Language.apply("en")


# -- cost -----------------------------------------------------------------------------------------


func _cost() -> void:
	print("\n== cost: Orthanc, none out against two out: aim, handle drag, R, move_part, a swing ==")
	await _open_text(FileAccess.get_file_as_string("res://models/orthanc.ldr"), "orthanc")
	var paths: Array = []
	for one: Dictionary in _sections.sections():
		paths.append(str(one["path"]))
	for path: String in _shell.assemblies.paths():
		if not path.contains("/") and not paths.has(path):
			paths.append(path)
	var none: Dictionary = await _measure([])
	var out: Array = []
	for path: String in paths:
		if out.size() >= 2:
			break
		if bool(_sections.break_out(path).get("ok", false)):
			out.append(path)
			await _edited()
	_check("cost: two sections of Orthanc broke out (%s)" % [out], out.size() == 2)
	var two: Dictionary = await _measure(out)
	for key: String in ["aim", "drag_fits", "turn R", "move_part turn", "swing", "frames"]:
		print("    %s ms: none out %s; two out %s" % [key, _stats(none.get(key, [])), _stats(two.get(key, []))])
		_notes.append("orthanc %s: none %s | two out %s" % [key, _stats(none.get(key, [])), _stats(two.get(key, []))])


## Times taken near the homes of [param out] (or near the middle with none).
func _measure(out: Array) -> Dictionary:
	var got: Dictionary = {}
	_aims()
	got["aim"] = _aims()
	got["drag_fits"] = _drags()
	var turners: Array = _turners(out)
	_frame_gaps = []
	_watching = true
	_watch_frames()
	got["turn R"] = await _turn_r(turners)
	got["move_part turn"] = await _turns(turners)
	got["swing"] = await _swings()
	_watching = false
	await _frames(2)
	_frame_gaps.sort()
	got["frames"] = _frame_gaps.duplicate()
	return got


## Up to 8 parts on one stud not of [param out], nearest their homes.
func _turners(out: Array) -> Array:
	var own: Dictionary = {}
	var centre := Vector3.ZERO
	var n: int = 0
	for path: String in out:
		for brick_id: int in _shell.assemblies.ids_under(path):
			own[brick_id] = true
			centre += _world.home_of(_world.get_brick(brick_id)).origin
			n += 1
	if n > 0:
		centre /= n
	else:
		centre = _model_box().get_center()
	var found: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if own.has(brick.id) or not (brick.part_id in ["3062b", "3005", "4070", "87087"]):
			continue
		found.append([brick.transform.origin.distance_to(centre), brick.id])
	found.sort()
	var ids: Array = []
	for one: Array in found.slice(0, 8):
		ids.append(one[1])
	return ids


var _frame_gaps: Array = []
var _watching: bool = false


func _watch_frames() -> void:
	var last: int = Time.get_ticks_usec()
	while _watching:
		await process_frame
		var now: int = Time.get_ticks_usec()
		_frame_gaps.append((now - last) / 1000.0)
		last = now


func _turns(ids: Array) -> Array:
	var runs: Array = []
	for brick_id: int in ids:
		var before: int = _history()
		var started: int = Time.get_ticks_usec()
		await _say("move_part", {"part": "#%d" % brick_id, "degrees": 45.0})
		runs.append((Time.get_ticks_usec() - started) / 1000.0)
		await _frames(2)
		if _history() > before:
			_builder.undo()
			await _frames(2)
	runs.sort()
	return runs


func _turn_r(ids: Array) -> Array:
	var runs: Array = []
	for brick_id: int in ids:
		_builder.clear_selection()
		_builder.select_brick(brick_id, false)
		var before: int = _history()
		var started: int = Time.get_ticks_usec()
		_builder.turn_selection(1)
		runs.append((Time.get_ticks_usec() - started) / 1000.0)
		_builder.clear_selection()
		await _frames(1)
		if _history() > before:
			_builder.undo()
			await _frames(1)
	runs.sort()
	return runs


## A figure's arm swung on its shoulder, 15 degrees and back, each arm of the
## model's figures (Orthanc's wizards and guards).
func _swings() -> Array:
	var runs: Array = []
	var arms: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id.begins_with("3818") or brick.part_id.begins_with("3819"):
			arms.append(brick.id)
	for brick_id: int in arms.slice(0, 8):
		_builder.clear_selection()
		_builder.select_brick(brick_id, false)
		var before: int = _history()
		var started: int = Time.get_ticks_usec()
		_builder.swing_selection(15.0)
		runs.append((Time.get_ticks_usec() - started) / 1000.0)
		_builder.clear_selection()
		await _frames(1)
		if _history() > before:
			_builder.undo()
			await _frames(1)
	runs.sort()
	return runs


static func _stats(runs: Array) -> String:
	if runs.is_empty():
		return "none"
	var over: int = 0
	for v: float in runs:
		if v > 16.0:
			over += 1
	return "median %.2f p90 %.2f max %.2f, %d of %d over 16" % [runs[runs.size() / 2],
		runs[int(runs.size() * 0.9)], runs[-1], over, runs.size()]


func _model_box() -> AABB:
	var box := AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in _world.bricks():
		box = AABB(brick.transform.origin, Vector3.ZERO) if first else box.expand(brick.transform.origin)
		first = false
	return box


func _aims() -> Array:
	var box: AABB = _model_box()
	_main.call("_on_part_chosen", "3001")
	var runs: Array = []
	for pass_n: int in 4:
		for n: int in 9:
			var at: Vector3 = box.get_center() + Vector3((n % 3 - 1) * box.size.x * 0.25, 0.0,
				(n / 3 - 1) * box.size.z * 0.25)
			var origin: Vector3 = at + Vector3(0.0, box.size.y + 400.0, 600.0)
			var started: int = Time.get_ticks_usec()
			_builder.update_preview(origin, (at - origin).normalized())
			runs.append((Time.get_ticks_usec() - started) / 1000.0)
	_builder.hide_preview()
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	runs.sort()
	return runs


func _drags() -> Array:
	var top: int = 0
	var high: float = -INF
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.transform.origin.y > high and not _store.scenery.has(brick.id):
			high = brick.transform.origin.y
			top = brick.id
	_builder.clear_selection()
	_builder.select_brick(top, false)
	_builder.drag_begin()
	var runs: Array = []
	for n: int in 27:
		var by := Transform3D(Basis.IDENTITY, Vector3((n % 9 - 4) * 20.0, -24.0 * (n / 9), (n / 3 % 3 - 1) * 20.0))
		var started: int = Time.get_ticks_usec()
		_builder.drag_fits(by)
		runs.append((Time.get_ticks_usec() - started) / 1000.0)
	_builder.drag_end(Transform3D.IDENTITY)
	_builder.clear_selection()
	runs.sort()
	return runs
