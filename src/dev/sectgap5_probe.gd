extends SceneTree
## sectgap5: one gate for every writer of a part's place while a section is
## out (BrickLattice.kept_met, read by membership). sgrev2's probe asks what
## must be refused; this asks what the redesign lets through, and its words:
##
## lets: one of the tower's own parts moved alone, the tower out and not
##   entered, where it has room going back (up a brick; a stud away from
##   Beside). Its own home moves with it, as with the tower entered: the
##   move is made, Save writes it moved by the same, Put back lands it there.
## into: Beside (a sub-assembly) put into the tower out (the model tree's
##   drag, Assemblies.move_into). Where it would stand out with the tower is
##   taken by a part put there first: refused, with the words, and nothing
##   of it kept (paths, file, history).
## together: Build together's own place (Together.check_edit "place") onto
##   the tower's home is refused, as a click from the bin is.
## flex: a session's lay_flex (FlexTool) across where a section out goes
##   back to is refused with its words, and laid once it is back (a flexible
##   part lies over the model, so only the kept place stops it).
## Each judged by Save while out, Put back, and Undo/Redo bytes.
##
##   godot --headless --path . --script src/dev/sectgap5_probe.gd -- --phase=lets,into,together,flex

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _sections: Sections
var _socket: CommandSocket
var _rpc: int = 0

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
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	var phases: PackedStringArray = _arg("phase", "lets,into,together,flex").split(",", false)
	if phases.has("lets"):
		await _lets()
	if phases.has("into"):
		await _into()
	if phases.has("together"):
		await _together()
	if phases.has("flex"):
		await _flex()
	print("")
	print("sectgap5: %s" % ("0 FAILED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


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
	return await _store.text_for_file(_store.title, "sectgap5")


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


func _open_gap() -> bool:
	await _open_text(GAP, "gap")
	_path = ""
	for path: String in _shell.assemblies.paths():
		if path.to_lower().contains("tower") and not path.contains("/"):
			_path = path
	_home = {}
	if _path.is_empty():
		_check("gap: the model has the tower", false)
		return false
	for brick_id: int in _shell.assemblies.ids_under(_path):
		_home[brick_id] = _world.get_brick(brick_id).transform
	_built_pairs = PackedStringArray()
	_built_pairs = _two_in_one(false)
	return true


## Pairs as built (the plate and the floor under it), never counted.
var _built_pairs := PackedStringArray()


## The first lines where [param a] and [param b] differ, for a FAIL's words.
static func _differ(a: String, b: String) -> String:
	var x: PackedStringArray = a.split("\n")
	var y: PackedStringArray = b.split("\n")
	var out := PackedStringArray()
	for n: int in maxi(x.size(), y.size()):
		var p: String = x[n] if n < x.size() else "<none>"
		var q: String = y[n] if n < y.size() else "<none>"
		if p != q:
			out.append("line %d: %s | %s" % [n + 1, p, q])
		if out.size() >= 3:
			break
	return "; ".join(out)


func _break_out() -> bool:
	var said: Dictionary = _sections.break_out(_path)
	await _edited()
	if not bool(said.get("ok", false)):
		_check("%s broke out (%s)" % [_path, said.get("words", "")], false)
	return bool(said.get("ok", false))


## The tower's part standing highest (the world's y is up).
func _top() -> int:
	var best: int = 0
	for brick_id: int in _home:
		if best == 0 or (_home[brick_id] as Transform3D).origin.y > (_home[best] as Transform3D).origin.y:
			best = brick_id
	return best


func _beside() -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == "3001" and not _home.has(brick.id):
			return brick.id
	return 0


## Pairs of parts whose solid boxes share most of the smaller one, where the
## file has them ([param written]: BrickWorld.home_of) or where they stand.
func _two_in_one(written: bool) -> PackedStringArray:
	var boxes: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		var mesh: Lbm.PartMesh = _world.library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		boxes[brick.id] = (_world.home_of(brick) if written else brick.transform) * mesh.bounds
	var out := PackedStringArray()
	var ids: Array = boxes.keys()
	ids.sort()
	for i: int in ids.size():
		for j: int in range(i + 1, ids.size()):
			var a: AABB = boxes[ids[i]]
			var b: AABB = boxes[ids[j]]
			var pair: String = "#%d+#%d" % [ids[i], ids[j]]
			if a.intersection(b).get_volume() > 0.25 * minf(a.get_volume(), b.get_volume()) \
					and not _built_pairs.has(pair):
				out.append(pair)
	return out


## Save while out, Put back, then Undo to [param h0] (before the break-out:
## the file as [param built]) and Redo to the end (the same file, the same
## steps). [param landed]: after Put back, id -> where it must stand.
func _judge(tag: String, built: String, h0: int, landed: Dictionary) -> void:
	var written: PackedStringArray = _two_in_one(true)
	_check("%s: Save while out writes no two parts in one place (%s)" % [tag, ", ".join(written)],
		written.is_empty())
	_shell.assemblies.enter("")
	await _frames(2)
	var back: Dictionary = _sections.put_back(_path)
	await _edited()
	_check("%s: ...Put back lands (%s)" % [tag, back.get("words", "")], bool(back.get("ok", false)))
	var after: PackedStringArray = _two_in_one(false)
	_check("%s: ...and put back, no two parts stand in one place (%s)" % [tag, ", ".join(after)],
		after.is_empty())
	for brick_id: int in landed:
		var at: Vector3 = _world.get_brick(brick_id).transform.origin
		_check("%s: ...#%d put back where it was moved to in the model (%s, %s)" % [tag, brick_id,
			at, (landed[brick_id] as Transform3D).origin],
			_world.get_brick(brick_id).transform.is_equal_approx(landed[brick_id]))
	var end: String = await _bytes()
	var at_end: int = _history()
	var undone: int = 0
	while _history() > h0 and undone < 20:
		_builder.undo()
		undone += 1
		await _frames(1)
	await _edited()
	var undone_bytes: String = await _bytes()
	_check("%s: ...Undo x%d to before the break-out: the file as built, none out (%d) %s"
		% [tag, undone, _world.broken_out.size(), _differ(built, undone_bytes)],
		undone_bytes == built and _world.broken_out.is_empty())
	var redone: int = 0
	while _redos() > 0 and redone < 20:
		_builder.redo()
		redone += 1
		await _frames(1)
	await _edited()
	var redone_bytes: String = await _bytes()
	_check("%s: ...Redo x%d to the end: the same file as at the end, the same steps (%d of %d)"
		% [tag, redone, _history(), at_end], redone_bytes == end and _history() == at_end)


# -- lets: a member moved alone, not entered, where it has room going back --------------


func _lets() -> void:
	print("\n== lets: the tower's top brick moved alone, the tower out and not entered, where it has room going back ==")
	for how: String in ["up a brick", "a stud from Beside"]:
		var tag: String = "top %s" % how
		if not await _open_gap():
			continue
		var built: String = await _bytes()
		var top: int = _top()
		var beside: int = _beside()
		var away: Vector3 = _home[top].origin - _world.get_brick(beside).transform.origin
		var by: Vector3 = Vector3(0.0, 24.0, 0.0) if how == "up a brick" \
			else Vector3(0.0, 0.0, 20.0 * signf(away.z))
		var h0: int = _history()
		if not await _break_out():
			continue
		var before: int = _history()
		var moved: int = _builder.move_bricks({top: _world.get_brick(top).transform.translated(by)})
		await _edited()
		var written: Transform3D = _world.home_of(_world.get_brick(top))
		print("    %s: by %s; stands at %s, written at %s" % [tag, by,
			_world.get_brick(top).transform.origin, written.origin])
		_check("%s: moved, as with the tower entered (moved %d, steps %d -> %d)" % [tag, moved,
			before, _history()], moved == 1 and _history() == before + 1)
		_check("%s: its own home moved with it: written where it was built, moved by the same (%s)"
			% [tag, written.origin], written.is_equal_approx((_home[top] as Transform3D).translated(by)))
		var text: String = await _bytes()
		_check("%s: the file has it moved (the bytes differ from as built)" % tag, text != built)
		await _judge(tag, built, h0, {top: (_home[top] as Transform3D).translated(by)})


# -- into: Beside put into the tower out where it has no room out with it ---------------


func _into() -> void:
	print("\n== into: Beside put into the tower out, where it would stand out is taken ==")
	if not await _open_gap():
		return
	var beside: int = _beside()
	_builder.clear_selection()
	_builder.select_brick(beside, false)
	var thing: String = _shell.assemblies.make("Thing")
	_builder.clear_selection()
	await _edited()
	_check("into: Beside is a sub-assembly of its own (%s)" % thing, not thing.is_empty())
	if thing.is_empty():
		return
	var built: String = await _bytes()
	var h0: int = _history()
	if not await _break_out():
		return
	var offset: Vector3 = _world.out_offsets().get(_top(), Vector3.ZERO)
	var stood: Transform3D = _world.get_brick(beside).transform
	var blocker: int = _builder.put_part("3001", 2, stood.translated(offset))
	await _edited()
	_check("into: a part put where Beside would stand out with the tower (#%d, the tower out by %s)"
		% [blocker, offset], blocker != 0 and not offset.is_zero_approx())
	if blocker == 0:
		return
	var text: String = await _bytes()
	var before: int = _history()
	var into: String = _shell.assemblies.move_into(thing, _path)
	await _edited()
	var refused: String = _builder.regroup_refused
	print("    into: %s; said: %s" % [into, refused])
	_check("into: refused: Beside is still its own sub-assembly (%s)" % into, into == thing
		and Assemblies.path_of(_world.get_brick(beside)) == thing)
	_check("into: ...the words say why and what is in the way (%s)" % refused,
		refused.begins_with("Not moved:") and refused.contains("#%d" % blocker))
	var now: String = await _bytes()
	_check("into: ...no step kept (%d -> %d), nothing moved (%s), the file as before %s" % [before,
		_history(), _world.get_brick(beside).transform.origin, _differ(text, now)],
		_history() == before and _world.get_brick(beside).transform.is_equal_approx(stood)
		and now == text)
	_builder.remove_brick_id(blocker)
	await _edited()
	into = _shell.assemblies.move_into(thing, _path)
	await _edited()
	_check("into: with room, Beside goes in and out with the tower (%s), the words cleared (%s)"
		% [into, _builder.regroup_refused], into != thing and _builder.regroup_refused.is_empty())
	_check("into: ...written where it was built (%s)" % _world.home_of(_world.get_brick(beside)).origin,
		_world.home_of(_world.get_brick(beside)).is_equal_approx(stood))
	await _judge("into", built, h0, {beside: stood})


# -- together: a session's place onto the tower's home ----------------------------------


func _together() -> void:
	print("\n== together: Build together's place onto the tower's home, the tower out ==")
	if not await _open_gap():
		return
	var built: String = await _bytes()
	var h0: int = _history()
	if not await _break_out():
		return
	var together: Variant = _main.get("_together")
	if not together is Together:
		_check("together: Build together is made", false)
		return
	var at: Vector3 = (_home[_top()] as Transform3D).origin
	var before: int = _history()
	var count: int = _world.bricks().size()
	var got: Dictionary = await (together as Together).check_edit({"op": "place", "part": "3001",
		"colour": 2, "x": at.x, "y": at.y, "z": at.z})
	await _edited()
	_check("together: refused onto where the tower goes back (%s)" % got,
		not bool(got.get("ok", false)) and _world.bricks().size() == count and _history() == before)
	var clear: Dictionary = await (together as Together).check_edit({"op": "place", "part": "3001",
		"colour": 2, "x": at.x + 400.0, "y": at.y, "z": at.z})
	await _edited()
	_check("together: placed where nothing goes back (%s)" % clear, bool(clear.get("ok", false)))
	await _judge("together", built, h0, {})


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
	return text.replace("\n", " / ").left(260)


# -- flex: a hose laid across where a section out goes back to ---------------------------


func _flex() -> void:
	print("\n== flex: a session's lay_flex across where a section out goes back to ==")
	_main.call("clear_model")
	await _frames(2)
	var one: int = _builder.put_part("3700", 4, Transform3D(Basis.IDENTITY, Vector3(0, 24, 0)))
	var two: int = _builder.put_part("3700", 4, Transform3D(Basis.IDENTITY, Vector3(80, 24, 0)))
	await _edited()
	var tube: Dictionary = {"kind": "pneumatic_tube", "from": {"brick": one}, "to": {"brick": two},
		"color": 1}
	var said: String = await _say("lay_flex", tube)
	await _edited()
	var items: Dictionary = Flex.items_in(_world)
	_check("flex: a tube between two Technic bricks, nothing out (%s)" % said.left(80),
		said.begins_with("Laid") and items.size() == 1)
	if items.is_empty():
		return
	# Where the tube runs: the middle piece's place, kept, then the tube undone.
	var pieces: Array = _shell.assemblies.ids_under(str(items.keys()[0]))
	var mid: Vector3 = _world.get_brick(int(pieces[pieces.size() / 2])).transform.origin
	await _say("undo", {"steps": 1})
	await _edited()
	# A column of two 1 x 1 bricks standing on the ground where it ran (a
	# brick's place is its top: the world's y is up), made a section.
	var block: int = _builder.put_part("3005", 14, Transform3D(Basis.IDENTITY,
		Vector3(mid.x, 24.0, mid.z)))
	var top: int = _builder.put_part("3005", 14, Transform3D(Basis.IDENTITY,
		Vector3(mid.x, 48.0, mid.z)))
	await _edited()
	_builder.clear_selection()
	_builder.select_brick(block, false)
	_builder.select_brick(top, true)
	_path = _shell.assemblies.make("Block")
	_builder.clear_selection()
	await _edited()
	_home = {}
	for brick_id: int in [block, top]:
		if brick_id != 0:
			_home[brick_id] = _world.get_brick(brick_id).transform
	_built_pairs = _two_in_one(false)
	print("    flex: the tube's middle piece at %s; the column #%d, #%d" % [mid, block, top])
	_check("flex: a column where the tube ran, made a section (#%d, #%d, %s)" % [block, top, _path],
		block != 0 and top != 0 and not _path.is_empty())
	if block == 0 or top == 0 or _path.is_empty():
		return
	var built: String = await _bytes()
	var h0: int = _history()
	if not await _break_out():
		return
	var before: int = _history()
	var count: int = _world.bricks().size()
	said = await _say("lay_flex", tube)
	await _edited()
	_check("flex: laid again with Block out, it would cross Block's place: refused, saying so (%s)"
		% said.left(160), said.contains("Not laid") and Flex.items_in(_world).is_empty()
		and _world.bricks().size() == count and _history() == before)
	await _judge("flex", built, h0, _home)
	# Back where it was (put back, then Redo off): a flexible part lies over it.
	while _redos() > 0:
		_builder.redo()
		await _frames(1)
	await _edited()
	if not _world.broken_out.is_empty():
		_sections.put_back(_path)
		await _edited()
	said = await _say("lay_flex", tube)
	await _edited()
	_check("flex: with Block back, laid as before (%s)" % said.left(80),
		said.begins_with("Laid") and Flex.items_in(_world).size() == 1)
