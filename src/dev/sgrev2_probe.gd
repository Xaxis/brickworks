extends SceneTree
## sgrev2: the second independent review of the sectgap line (sectgap4
## ec622ad32: a section out keeps its gap, by membership). Run on the branch
## and on pre261 at the same moment; no method sectgap added is called by
## name, so pre261 runs it too.
##
##   godot --headless --path . --script src/dev/sgrev2_probe.gd -- --phase=turn,member,touch,regroup
##   ... -- --phase=cost   (Orthanc, one section out against none: aim, handle, a turn on a stud)
##
## turn: the gap model's tower out and NOT entered, the whole of it turned a
##   quarter (R): it goes back turned, across the brick beside its home. The
##   branch asks that only with the tower entered (b9e35b13d).
## member: one of the tower's own parts, the tower out, moved so that where
##   it goes back is the brick beside its home: by number (a session, the
##   seat offer) and by edit_model's move (the AI, MCP), entered and not.
## touch: rev4's WallTop out, its lower brick moved down a brick where it
##   stands out: where it goes back is the wall's top brick, which WallTop
##   met as built (a stud in its tube), entered and not.
## regroup: a sub-assembly put into the tower while the tower is out (the
##   model tree's drag, Assemblies.move_into): a part nobody moved.
## Each judged by what Save would write (two parts in one place?), Put back,
## the bytes after it, Undo to before the break-out and Redo to the end.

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
	var phases: PackedStringArray = _arg("phase", "turn,member,touch,regroup").split(",", false)
	if phases.has("turn"):
		await _turn()
	if phases.has("member"):
		await _member()
	if phases.has("touch"):
		await _touch()
	if phases.has("regroup"):
		await _regroup()
	if phases.has("cost"):
		await _cost()
	print("")
	for note: String in _notes:
		print("note: %s" % note)
	print("sgrev2: %s" % ("0 FAILED" if _failures == 0 else "%d FAILED" % _failures))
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
	return text.replace("\n", " / ").left(260)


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
	return await _store.text_for_file(_store.title, "sgrev2")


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


## sectrev4's wall with WallTop (two 2 x 4s) on its top brick, a tower beside.
static func _rev4() -> String:
	var lines := PackedStringArray(["0 FILE rev4.ldr", "0 Rev4", "0 Name: rev4.ldr",
		"0 !BRICKWORKS FLOOR NONE"])
	for k: int in range(1, 13):
		lines.append("1 4 0 %d -10 1 0 0 0 1 0 0 0 1 3001.dat" % (-24 * k))
	for k: int in range(1, 12):
		lines.append("1 1 80 %d 20 1 0 0 0 1 0 0 0 1 3001.dat" % (-24 * k))
	lines.append("1 2 400 -24 0 1 0 0 0 1 0 0 0 1 3005.dat")
	lines.append("1 16 0 0 0 1 0 0 0 1 0 0 0 1 walltop.ldr")
	lines.append_array(["0 NOFILE",
		"0 FILE walltop.ldr", "0 WallTop", "0 Name: walltop.ldr",
		"1 14 80 -288 20 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 14 80 -312 20 1 0 0 0 1 0 0 0 1 3001.dat", "0 NOFILE"])
	return "\n".join(lines) + "\n"


## Open [param text], find the section whose path holds [param name], keep
## its parts' homes. False when there is none.
func _open_with(text: String, title: String, name: String) -> bool:
	await _open_text(text, title)
	_path = ""
	for path: String in _shell.assemblies.paths():
		if path.to_lower().contains(name) and not path.contains("/"):
			_path = path
	_home = {}
	if _path.is_empty():
		_check("%s: the model has %s" % [title, name], false)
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


## Pairs of parts whose solid boxes share most of the smaller one, where the
## file has them ([param written]: BrickWorld.home_of, what Save writes) or
## where they stand: "#a+#b". A stud in a tube shares a sliver, never this.
func _two_in_one(written: bool) -> PackedStringArray:
	var boxes: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		var mesh: Lbm.PartMesh = _world.library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		var at: Transform3D = _world.home_of(brick) if written else brick.transform
		boxes[brick.id] = at * mesh.bounds
	var out := PackedStringArray()
	var ids: Array = boxes.keys()
	ids.sort()
	for i: int in ids.size():
		for j: int in range(i + 1, ids.size()):
			var a: AABB = boxes[ids[i]]
			var b: AABB = boxes[ids[j]]
			var shared: float = a.intersection(b).get_volume()
			if shared > 0.25 * minf(a.get_volume(), b.get_volume()):
				out.append("#%d+#%d" % [ids[i], ids[j]])
	return out


## The parts whose written place (BrickWorld.home_of) is not where they were
## built or put ([param was]: id -> Transform3D), "#id" each.
func _written_moved(was: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for brick_id: int in was:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		if brick != null and not _world.home_of(brick).is_equal_approx(was[brick_id]):
			out.append("#%d %s -> %s" % [brick_id, (was[brick_id] as Transform3D).origin,
				_world.home_of(brick).origin])
	return out


## After an act with the section out: what Save would write now, Put back,
## the bytes after it, then Undo to before the break-out and Redo to the end.
## [param expect_refused]: the act should have been refused (nothing moved).
func _judge(tag: String, built: String, built_pairs: PackedStringArray, h0: int,
		before: int, said: String) -> void:
	var steps_now: int = _history()
	var written: PackedStringArray = _two_in_one(true)
	var fresh := PackedStringArray()
	for pair: String in written:
		if not built_pairs.has(pair):
			fresh.append(pair)
	print("    %s: %s; steps %d -> %d; Save would write two in one place: %s" % [tag, said,
		before, steps_now, ", ".join(fresh) if not fresh.is_empty() else "none"])
	_check("%s: Save while out writes no two parts in one place (%s)" % [tag, ", ".join(fresh)],
		fresh.is_empty())
	_shell.assemblies.enter("")
	await _frames(2)
	var back: Dictionary = _sections.put_back(_path)
	await _edited()
	var after: PackedStringArray = _two_in_one(false)
	var fresh_after := PackedStringArray()
	for pair: String in after:
		if not built_pairs.has(pair):
			fresh_after.append(pair)
	_check("%s: ...Put back lands (%s)" % [tag, back.get("words", "")], bool(back.get("ok", false)))
	if bool(back.get("ok", false)):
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
	var redone: int = 0
	while _redos() > 0 and redone < 20:
		_builder.redo()
		redone += 1
		await _frames(1)
	await _edited()
	var redone_bytes: String = await _bytes()
	_check("%s: ...Redo x%d to the end: the same file as at the end, the same steps (%d of %d)"
		% [tag, redone, _history(), at_end], redone_bytes == end and _history() == at_end)


# -- turn: the whole section out turned, not entered -------------------------------------


func _turn() -> void:
	print("\n== turn: the tower out, its whole turned a quarter (R), entered and not ==")
	for entered: bool in [false, true]:
		var tag: String = "turn whole%s" % (" entered" if entered else " not entered")
		if not await _open_with(GAP, "gap", "tower"):
			continue
		var built: String = await _bytes()
		var pairs: PackedStringArray = _two_in_one(false)
		var h0: int = _history()
		if not await _break_out():
			continue
		if entered:
			_shell.assemblies.enter(_path)
			await _frames(2)
		_builder.clear_selection()
		# A person: a click on the tower takes it whole (not entered: a click
		# takes the sub-assembly, and a second click on its other part would
		# take it off again); entered, each part clicked. Both its parts.
		if entered:
			for brick_id: int in _home:
				_builder.select_brick(brick_id, true)
		else:
			_builder.select_brick(_home.keys()[0], false)
		var took: int = _builder.selection.size()
		_check("%s: the selection is the whole tower (%d of %d)" % [tag, took, _home.size()],
			took == _home.size())
		var before: int = _history()
		var turned: int = _builder.turn_selection(1)
		var refused: String = str(_builder.refused_by)
		_builder.clear_selection()
		await _edited()
		_check("%s: the tower turned whole would go back across the brick beside its home: refused (%d of %d turned, refused by %s)"
			% [tag, turned, took, refused], turned == 0)
		await _judge(tag, built, pairs, h0, before, "%d of %d turned" % [turned, took])


# -- member: one of the section's own parts moved alone ----------------------------------


func _member() -> void:
	print("\n== member: the tower's low part moved a stud alone, under its top, so it goes back half onto Beside ==")
	for how: String in ["move_bricks", "edit_model"]:
		for entered: bool in [false, true]:
			var tag: String = "%s, the tower's low brick%s" % [how, " entered" if entered else " not entered"]
			if not await _open_with(GAP, "gap", "tower"):
				continue
			var built: String = await _bytes()
			var pairs: PackedStringArray = _two_in_one(false)
			var top: int = _by_height(true)
			var beside: int = _other("3001")
			# Half the way to Beside (a stud): still under the tower's top where
			# it stands out (held by its tubes), and where it goes back half in
			# Beside. Worked out before it goes out (edit_model's move is
			# relative, in its studs, whose axes are read off the same two).
			var by_ldu: Vector3 = (_world.get_brick(beside).transform.origin - _home[top].origin) * 0.5
			var by_studs: Vector3 = (_assistant.call("_to_studs", _world.get_brick(beside), null)
				- _assistant.call("_to_studs", _world.get_brick(top), null)) * 0.5
			var h0: int = _history()
			if not await _break_out():
				continue
			if entered:
				_shell.assemblies.enter(_path)
				await _frames(2)
			var before: int = _history()
			var said: String
			if how == "move_bricks":
				var to: Transform3D = _world.get_brick(top).transform.translated(by_ldu)
				said = "moved %d" % _builder.move_bricks({top: to})
			else:
				said = await _say("edit_model", {"move": [{"bricks": [top], "dx": by_studs.x,
					"dy": by_studs.y, "dz": by_studs.z}], "picture": false})
			await _edited()
			var moved: bool = _history() > before
			print("    %s: by %s LDU (%s studs); it stands at %s, written at %s" % [tag, by_ldu, by_studs,
				_world.get_brick(top).transform.origin, _world.home_of(_world.get_brick(top)).origin])
			_check("%s: where it goes back is half in Beside (#%d), so the move is refused (%s)"
				% [tag, beside, said.left(120)], not moved)
			await _judge(tag, built, pairs, h0, before, said.left(140))


# -- touch: a part going back into what the section met as built -------------------------


func _touch() -> void:
	print("\n== touch: WallTop out, its lower brick moved down a brick where it stands out ==")
	for entered: bool in [false, true]:
		var tag: String = "WallTop's lower down a brick%s" % (" entered" if entered else " not entered")
		if not await _open_with(_rev4(), "rev4", "walltop"):
			continue
		var built: String = await _bytes()
		var pairs: PackedStringArray = _two_in_one(false)
		var lower: int = _by_height(true)
		var h0: int = _history()
		if not await _break_out():
			continue
		if entered:
			_shell.assemblies.enter(_path)
			await _frames(2)
		var before: int = _history()
		var to: Transform3D = _world.get_brick(lower).transform.translated(Vector3(0.0, -24.0, 0.0))
		var moved: int = _builder.move_bricks({lower: to})
		await _edited()
		print("    %s: #%d stands at %s, written at %s" % [tag, lower,
			_world.get_brick(lower).transform.origin, _world.home_of(_world.get_brick(lower)).origin])
		_check("%s: where it goes back is the wall's top brick, which WallTop only met by its studs: refused (moved %d)"
			% [tag, moved], moved == 0)
		await _judge(tag, built, pairs, h0, before, "moved %d" % moved)


# -- regroup: a sub-assembly put into the section out ------------------------------------


func _regroup() -> void:
	print("\n== regroup: Beside made a sub-assembly, the tower out, Beside put into the tower ==")
	if not await _open_with(GAP, "gap", "tower"):
		return
	var beside: int = _other("3001")
	_builder.clear_selection()
	_builder.select_brick(beside, false)
	var thing: String = _shell.assemblies.make("Thing")
	_builder.clear_selection()
	await _edited()
	_check("regroup: Beside is a sub-assembly of its own (%s)" % thing, not thing.is_empty())
	if thing.is_empty():
		return
	var built: String = await _bytes()
	var pairs: PackedStringArray = _two_in_one(false)
	var was: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		was[brick.id] = brick.transform
	var h0: int = _history()
	if not await _break_out():
		return
	var before: int = _history()
	var into: String = _shell.assemblies.move_into(thing, _path)
	await _edited()
	var moved_in_file: PackedStringArray = _written_moved(was)
	for brick_id: int in _home:
		moved_in_file = PackedStringArray(Array(moved_in_file).filter(func(s: String) -> bool:
			return not s.begins_with("#%d " % brick_id)))
	print("    regroup: put into the tower as %s; Beside stands at %s" % [into,
		_world.get_brick(beside).transform.origin])
	_check("regroup: no part nobody moved is written elsewhere (%s)" % ", ".join(moved_in_file),
		moved_in_file.is_empty())
	await _judge("regroup", built, pairs, h0, before, "into %s" % into)


# -- cost ---------------------------------------------------------------------------------


func _cost() -> void:
	print("\n== cost: Orthanc, none out against one out: an aim, a handle drag, a turn on a stud ==")
	await _open_text(FileAccess.get_file_as_string("res://models/orthanc.ldr"), "orthanc")
	_aims()
	var none_aim: Array = _aims()
	_drags()
	var none_drag: Array = _drags()
	var paths: Array = []
	for one: Dictionary in _sections.sections():
		paths.append(str(one["path"]))
	for path: String in _shell.assemblies.paths():
		if not path.contains("/") and not paths.has(path):
			paths.append(path)
	var out: String = ""
	for path: String in paths:
		if bool(_sections.break_out(path).get("ok", false)):
			out = path
			break
	_check("cost: a section of Orthanc broke out (%s)" % out, not out.is_empty())
	await _edited()
	# The turns near the section's home: parts on one stud, not its own.
	var turners: Array = _turners(out)
	_aims()
	var out_aim: Array = _aims()
	_drags()
	var out_drag: Array = _drags()
	var out_turn: Array = await _turns(turners)
	var out_frames: Array = _frame_gaps.duplicate()
	# And none out, the same parts turned.
	_sections.put_back(out)
	await _edited()
	var none_turn: Array = await _turns(turners)
	var none_frames: Array = _frame_gaps.duplicate()
	for row: Array in [["aim", none_aim, out_aim], ["handle drag_fits", none_drag, out_drag],
			["turn on a stud (move_part)", none_turn, out_turn],
			["frames during the turns", none_frames, out_frames]]:
		print("    %s ms: none out %s; one out (%s) %s" % [row[0], _stats(row[1]), out, _stats(row[2])])
		_notes.append("orthanc %s: none %s | out %s" % [row[0], _stats(row[1]), _stats(row[2])])
		print("      one out, sorted: %s" % ", ".join((row[2] as Array).map(func(v: float) -> String:
			return "%.1f" % v)))


## Up to 8 parts on one stud (1 x 1 rounds and bricks) not of [param out],
## nearest its home: each turns about its stud (move_part's degrees).
func _turners(out: String) -> Array:
	var own: Dictionary = {}
	var centre := Vector3.ZERO
	var n: int = 0
	for brick_id: int in _shell.assemblies.ids_under(out):
		own[brick_id] = true
		centre += _world.home_of(_world.get_brick(brick_id)).origin
		n += 1
	if n > 0:
		centre /= n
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
	_frame_gaps = []
	var runs: Array = []
	for brick_id: int in ids:
		var before: int = _history()
		_watching = true
		_watch_frames()
		var started: int = Time.get_ticks_usec()
		var said: String = await _say("move_part", {"part": "#%d" % brick_id, "degrees": 45.0})
		runs.append((Time.get_ticks_usec() - started) / 1000.0)
		_watching = false
		await _frames(2)
		if _history() > before:
			_builder.undo()
			await _frames(2)
		if runs.size() == 1:
			print("      first turn #%d: %s" % [brick_id, said.left(120)])
	runs.sort()
	_frame_gaps.sort()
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
