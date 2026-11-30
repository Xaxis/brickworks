extends SceneTree
## sgrev: an independent review of sectgap3 (a section out keeps its gap).
## Run on the branch and on its base at the same moment; no method sectgap
## added is called by name, so the base runs it too.
##
##   godot --headless --path . --script src/dev/sgrev_probe.gd -- --phase=entered,adds,pointer,grab,cost
##
## The pointer phase in a window as well, the system's pointer warped:
##
##   ~/.claude/claude-core/bin/gpu env MESA_VK_WSI_DEBUG=sw \
##     xvfb-run -a --server-args="-screen 0 1400x900x24" godot --path . --resolution 1280x800 \
##     --script src/dev/sgrev_probe.gd -- --phase=pointer
##
## entered: with WallTop out AND entered, an outside part moved into
##   WallTop's own home: Select all with one of WallTop's left out and the
##   arrows (a person), by number (a session, the seat offer), edit_model's
##   move (the AI, MCP). Each judged by Put back, then the bytes saved, then
##   Undo to before the break-out and Redo to the end.
## adds: the gap model's tower out and entered, a part put in its home that
##   does not go into the tower: put_part (a sticker, a print, Fit), the AI's
##   edit_model add; and a click (which does go into it), as a control.
## pointer: a 1 x 1 in hand, real pointer events over the gap (a motion,
##   then a left click, then Return), what the ghost shows and what goes down.
## grab: move_part turns and a coast with nothing out and with WallTop out,
##   where its home is not in the way: where each stops, and its ms.
## cost: Orthanc, an aim and a handle drag, none out against one out.

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _sections: Sections
var _camera: Camera3D
var _assistant: Assistant
var _notes: PackedStringArray = []

var _path: String = ""
var _home: Dictionary = {}
var _beam: int = 0
var _loose: int = 0
var _small: int = 0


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
	_camera = _main.get("_camera")
	# The app's own assistant, its tools asked as MCP and the command socket
	# ask them (sectrev4's way): edit_model and move_part both.
	_assistant = _main.get("_assistant")
	_socket = CommandSocket.new()
	_socket.assistant = _assistant
	_socket.app = _main
	_main.add_child(_socket)
	var phases: PackedStringArray = _arg("phase", "entered,adds,pointer,grab,cost").split(",", false)
	if phases.has("entered"):
		await _entered()
	if phases.has("adds"):
		await _adds()
	if phases.has("pointer"):
		await _pointer()
	if phases.has("grab"):
		await _grabs()
	if phases.has("grabin"):
		await _grab_in()
	if phases.has("cost"):
		await _cost()
	print("")
	for note: String in _notes:
		print("note: %s" % note)
	print("sgrev: %s" % ("0 FAILED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


var _socket: CommandSocket
var _rpc: int = 0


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


## Why Put back would be refused, part by part: under the floor, or what
## stands where it goes back to (Sections._move's tests, asked here).
func _why_not_back() -> String:
	var record: Dictionary = _world.broken_out.get(_path, {})
	var allowed: Dictionary = record.get("touching", {})
	var ids: Dictionary = {}
	for brick_id: int in _shell.assemblies.ids_under(_path):
		ids[brick_id] = true
	for brick_id: int in (record.get("home", {}) as Dictionary):
		if _world.get_brick(brick_id) != null:
			ids[brick_id] = true
	var out := PackedStringArray()
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		var to: Transform3D = BrickWorld.home_for(brick.transform, record, brick_id)
		var packed: PackedInt32Array = _builder.boxes_for(_world.library.mesh_for(brick.part_id), to)
		var low: int = 1 << 30
		for n: int in range(1, packed.size(), 6):
			low = mini(low, packed[n])
		var hit: PackedInt64Array = _builder.lattice.blockers_boxes(packed, brick_id, allowed)
		var mine: PackedInt64Array = PackedInt64Array()
		for other: int in hit:
			if not ids.has(other):
				mine.append(other)
		if low < Builder.GROUND_CELL or not mine.is_empty():
			out.append("#%d %s back to %s: %s%s" % [brick_id, brick.part_id, to.origin.snappedf(0.1),
				"under the floor (cell %d < %d) " % [low, Builder.GROUND_CELL] if low < Builder.GROUND_CELL else "",
				"meets %s" % str(mine) if not mine.is_empty() else ""])
	return "; ".join(out)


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
	return await _store.text_for_file(_store.title, "sgrev")


func _id_of(part: String) -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == part:
			return brick.id
	return 0


func _places() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		out[brick.id] = brick.transform
	return out


# -- the models ------------------------------------------------------------------------


## sectrev4's: a tower with a Technic brick and a beam on a pin, a wall
## beside it with WallTop (two 2 x 4s) on it, a 1 x 2 on a 2 x 2 plate in the
## air beside the model, and a loose 1 x 1 on the floor.
static func _rev4(short: bool = false) -> String:
	var lines := PackedStringArray(["0 FILE rev4.ldr", "0 Rev4", "0 Name: rev4.ldr",
		"0 !BRICKWORKS FLOOR NONE"])
	for k: int in range(1, 13):
		lines.append("1 4 0 %d -10 1 0 0 0 1 0 0 0 1 3001.dat" % (-24 * k))
	lines.append("1 7 0 -312 0 1 0 0 0 1 0 0 0 1 3701.dat")
	for k: int in range(1, 12):
		lines.append("1 1 80 %d 20 1 0 0 0 1 0 0 0 1 3001.dat" % (-24 * k))
	lines.append("1 2 400 -24 0 1 0 0 0 1 0 0 0 1 3005.dat")
	lines.append("1 71 240 -288 20 1 0 0 0 1 0 0 0 1 3022.dat")
	lines.append("1 25 240 -312 10 1 0 0 0 1 0 0 0 1 3004.dat")
	lines.append("1 16 0 0 0 1 0 0 0 1 0 0 0 1 beam.ldr")
	lines.append("1 16 0 0 0 1 0 0 0 1 0 0 0 1 walltop.ldr")
	lines.append_array(["0 NOFILE",
		"0 FILE beam.ldr", "0 Beam", "0 Name: beam.ldr",
		"1 0 0 -302 10 0 0 -1 0 1 0 1 0 0 2780.dat",
		("1 14 0 -282 20 -1 0 0 0 0 1 0 1 0 32523.dat" if short
			else "1 14 0 -242 20 -1 0 0 0 0 1 0 1 0 32524.dat"), "0 NOFILE",
		"0 FILE walltop.ldr", "0 WallTop", "0 Name: walltop.ldr",
		"1 14 80 -288 20 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 14 80 -312 20 1 0 0 0 1 0 0 0 1 3001.dat", "0 NOFILE"])
	return "\n".join(lines) + "\n"


## sectgap's: a 6 x 6 plate, a 2 x 4 on it and behind it Tower, two 2 x 4s
## standing on the plate. Out upward, its home moved back by its offset is
## the plate (what it met as built) and under the floor: nothing.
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


## Open [param text], find the section whose path holds [param name], keep
## its parts' homes, and break it out. "" when it did not come out.
func _out(text: String, title: String, name: String) -> bool:
	await _open_text(text, title)
	_path = ""
	for path: String in _shell.assemblies.paths():
		if path.to_lower().contains(name):
			_path = path
	_home = {}
	if _path.is_empty():
		_check("%s: the model has %s" % [title, name], false)
		return false
	for brick_id: int in _shell.assemblies.ids_under(_path):
		_home[brick_id] = _world.get_brick(brick_id).transform
	_beam = _id_of("32524") if _id_of("32524") != 0 else _id_of("32523")
	_loose = _id_of("3005")
	_small = _id_of("3004")
	return true


func _break_out() -> Dictionary:
	var said: Dictionary = _sections.break_out(_path)
	await _edited()
	return said


## The parts not of the section out that stand in its home now, by their
## covers (Builder.boxes_for): each "#id part".
func _in_gap() -> PackedStringArray:
	var out := PackedStringArray()
	var homes: Array[PackedInt32Array] = []
	for brick_id: int in _home:
		var part: BrickWorld.Brick = _world.get_brick(brick_id)
		if part != null:
			homes.append(_builder.boxes_for(_world.library.mesh_for(part.part_id), _home[brick_id]))
	var own: PackedInt64Array = _shell.assemblies.ids_under(_path)
	for brick: BrickWorld.Brick in _world.bricks():
		if _home.has(brick.id) or own.has(brick.id):
			continue
		var cover: PackedInt32Array = _builder.boxes_for(_world.library.mesh_for(brick.part_id),
			brick.transform)
		for home: PackedInt32Array in homes:
			if BrickLattice.shared_cells(cover, home) > 0:
				out.append("#%d %s in \"%s\"" % [brick.id, brick.part_id, Assemblies.path_of(brick)])
				break
	return out


## Where [param brick_id] of the section goes back to.
func _home_of(brick_id: int) -> Transform3D:
	return _home.get(brick_id, Transform3D.IDENTITY)


## The upper of the section's homes.
func _upper() -> int:
	var best: int = 0
	for brick_id: int in _home:
		if best == 0 or (_home[brick_id] as Transform3D).origin.y > (_home[best] as Transform3D).origin.y:
			best = brick_id
	return best


## After an attack made with the section out (and left): whether anything
## landed in its home, Put back, and then the file: refused, the bytes are
## as built; and Undo to before the break-out gives the bytes as built, and
## Redo to the end gives them as they were at the end.
func _judge(tag: String, built: String, history0: int, history_before: int, said: String) -> void:
	var landed: PackedStringArray = _in_gap()
	var steps_now: int = _history()
	print("    %s: %s; in the home: %s; steps %d -> %d" % [tag, said,
		", ".join(landed) if not landed.is_empty() else "nothing", history_before, steps_now])
	_check("%s: nothing not the section's lands where it goes back to (%s)" % [tag, ", ".join(landed)],
		landed.is_empty())
	_shell.assemblies.enter("")
	await _frames(2)
	var why: String = _why_not_back()
	if not why.is_empty():
		print("    %s: Put back would meet: %s" % [tag, why])
	var back: Dictionary = _sections.put_back(_path)
	await _edited()
	_check("%s: ...Put back lands (%s)" % [tag, back.get("words", "")], bool(back.get("ok", false)))
	var end: String = await _bytes()
	if steps_now == history_before:
		_check("%s: ...refused, it left no step, and the file is as built (%d bytes, %d)"
			% [tag, end.length(), built.length()], end == built)
	var at_end: int = _history()
	var undone: int = 0
	while _history() > history0 and undone < 20:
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


# -- (a) an outside part moved while the section is entered ---------------------------


func _entered() -> void:
	print("\n== entered: WallTop out and entered, an outside part moved into its home ==")
	# 1. A person: Select all (Ctrl+A) inside WallTop, Ctrl+click its upper
	# brick off, the arrows: everything else moves, the 1 x 2 into the upper's home.
	for entered: bool in [true, false]:
		var tag: String = "select all%s, upper left out, arrows" % (" entered" if entered else "")
		if not await _out(_rev4(), "rev4", "walltop"):
			continue
		var built: String = await _bytes()
		var h0: int = _history()
		var said_out: Dictionary = await _break_out()
		if not bool(said_out.get("ok", false)):
			_check("%s: WallTop broke out (%s)" % [tag, said_out.get("words", "")], false)
			continue
		if entered:
			_shell.assemblies.enter(_path)
			await _frames(2)
		var upper: int = _upper()
		var took: int = (_main.get("_verbs") as EditVerbs).select_by("all")
		var had: bool = _builder.selection.has(_small)
		_builder.select_brick(upper, true)
		var shift: Vector3 = _home_of(upper).origin - _world.get_brick(_small).transform.origin
		shift.z = 0.0
		var cells := Vector3i(roundi(shift.x / 2.0), roundi(shift.y / 2.0), roundi(shift.z / 2.0))
		var before: int = _history()
		var moved: int = _builder.move_selection(cells)
		_builder.clear_selection()
		await _edited()
		await _judge(tag, built, h0, before, "Select all took %d (the 1 x 2 among them: %s), %d moved by %s"
			% [took, had, moved, cells])
	# 2. A session or the seat offer: by number (Builder.move_bricks).
	for entered: bool in [true, false]:
		var tag: String = "by number%s" % (" entered" if entered else "")
		if not await _out(_rev4(), "rev4", "walltop"):
			continue
		var built: String = await _bytes()
		var h0: int = _history()
		await _break_out()
		if entered:
			_shell.assemblies.enter(_path)
			await _frames(2)
		var to := Transform3D(Basis.IDENTITY, _home_of(_upper()).origin)
		var before: int = _history()
		var moved: int = _builder.move_bricks({_loose: to})
		await _edited()
		await _judge(tag, built, h0, before, "moved %d" % moved)
	# 3. The AI and MCP: edit_model's move, in the tool's studs.
	for entered: bool in [true, false]:
		var tag: String = "edit_model move%s" % (" entered" if entered else "")
		if not await _out(_rev4(), "rev4", "walltop"):
			continue
		var built: String = await _bytes()
		var h0: int = _history()
		# The loose 1 x 1's corner and the lower's, as the tool names them
		# (its low corner): the 1 x 1 moved by the difference stands in the
		# corner of the lower's home, on the wall's top studs (held).
		var lower: int = 0
		for brick_id: int in _home:
			if brick_id != _upper():
				lower = brick_id
		var from: Vector3 = _assistant.call("_to_studs", _world.get_brick(_loose), null)
		var to: Vector3 = _assistant.call("_to_studs", _world.get_brick(lower), null)
		await _break_out()
		if entered:
			_shell.assemblies.enter(_path)
			await _frames(2)
		var before: int = _history()
		var by: Vector3 = to - from
		var said: String = await _say("edit_model", {"move": [{"bricks": [_loose], "dx": by.x, "dy": by.y,
			"dz": by.z}], "picture": false})
		await _edited()
		await _judge(tag, built, h0, before, "by %s: %s" % [by, said])


# -- adds that do not go into the section entered -------------------------------------


func _adds() -> void:
	print("\n== adds: Tower out and entered, a part put in its home that is not the tower's ==")
	for entered: bool in [true, false]:
		# put_part: a sticker's, a print's, Fit's put.
		var tag: String = "put_part%s" % (" entered" if entered else "")
		if await _out(GAP, "gap", "tower"):
			var built: String = await _bytes()
			var h0: int = _history()
			var low: int = 0
			for brick_id: int in _home:
				if low == 0 or (_home[brick_id] as Transform3D).origin.y < (_home[low] as Transform3D).origin.y:
					low = brick_id
			await _break_out()
			if entered:
				_shell.assemblies.enter(_path)
				await _frames(2)
			var before: int = _history()
			var made: int = _builder.put_part("3001", 4, _home_of(low))
			await _edited()
			await _judge(tag, built, h0, before, "made #%d in \"%s\"" % [made,
				Assemblies.path_of(_world.get_brick(made)) if made != 0 else ""])
	for entered: bool in [true, false]:
		# The AI's edit_model add (MCP, the command socket, a design).
		var tag: String = "edit_model add%s" % (" entered" if entered else "")
		if await _out(GAP, "gap", "tower"):
			var built: String = await _bytes()
			var h0: int = _history()
			var low: int = 0
			for brick_id: int in _home:
				if low == 0 or (_home[brick_id] as Transform3D).origin.y < (_home[low] as Transform3D).origin.y:
					low = brick_id
			var studs: Vector3 = _assistant.call("_to_studs", _world.get_brick(low), null)
			await _break_out()
			if entered:
				_shell.assemblies.enter(_path)
				await _frames(2)
			var count: int = _world.brick_count()
			var before: int = _history()
			var said: String = await _say("edit_model", {"add": [{"part": "3001", "color": 4,
				"x": studs.x, "y": studs.y, "z": studs.z, "rot": 0}], "picture": false})
			await _edited()
			await _judge(tag, built, h0, before, "%d -> %d parts: %s" % [count, _world.brick_count(), said])
	# The control: a click with the tower entered goes into the tower, and
	# back with it (onto the plate's studs it met as built, or refused).
	if await _out(GAP, "gap", "tower"):
		var built: String = await _bytes()
		var h0: int = _history()
		await _break_out()
		_shell.assemblies.enter(_path)
		await _frames(2)
		# Under the tower lifted out, from the side away from the brick
		# beside, onto the plate's studs in its home (sectgap's _aim_down).
		var mesh: Lbm.PartMesh = _world.library.mesh_for("3001")
		var home_box := AABB()
		var first: bool = true
		for brick_id: int in _home:
			var box: AABB = (_home[brick_id] as Transform3D) * mesh.bounds
			home_box = box if first else home_box.merge(box)
			first = false
		var floor_mid := Vector3(home_box.get_center().x, home_box.position.y, home_box.get_center().z)
		var back := Vector3(0.0, 400.0, -860.0)
		_main.call("_on_part_chosen", "3001")
		_builder.update_preview(floor_mid + back, -back.normalized())
		var can: bool = _builder.can_place()
		var before: int = _history()
		var made: int = _builder.place()
		_builder.hide_preview()
		(_main.get("_verbs") as EditVerbs).set_mode("select")
		await _edited()
		var group: String = Assemblies.path_of(_world.get_brick(made)) if made != 0 else ""
		print("    click entered: ghost %s, made #%d in \"%s\"" % ["green" if can else "red", made, group])
		_check("click entered: a part put by the tower entered is the tower's (\"%s\")" % group,
			made == 0 or group == _path)
		await _judge("click entered", built, h0, before, "made #%d" % made)


# -- (b) Full's ghost over the gap, by real pointer events -----------------------------


func _pointer() -> void:
	print("\n== pointer: a 1 x 1 in hand, real pointer events over the gap (window %s) ==" % [
		DisplayServer.window_get_size()])
	# Headless the window is 0 x 0 and a pointer event's place is scaled off
	# the view (Main heard 20,000 px): only a window tells.
	if DisplayServer.window_get_size().x == 0:
		print("    pointer: headless, not asked (a window run asks it)")
		return
	if not await _out(GAP, "gap", "tower"):
		return
	var built: String = await _bytes()
	var h0: int = _history()
	var mesh: Lbm.PartMesh = _world.library.mesh_for("3001")
	var home_box := AABB()
	var first: bool = true
	for brick_id: int in _home:
		var box: AABB = (_home[brick_id] as Transform3D) * mesh.bounds
		home_box = box if first else home_box.merge(box)
		first = false
	var all: AABB = home_box
	for brick: BrickWorld.Brick in _world.bricks():
		var m: Lbm.PartMesh = _world.library.mesh_for(brick.part_id)
		if m != null:
			all = all.merge(brick.transform * m.bounds)
	await _break_out()
	_camera.call("look_from", Vector3(0.45, 0.55, -1.0))
	_camera.call("frame", all, 1.6)
	await _frames(30)
	_main.call("_on_part_chosen", "3005")
	_builder.held_color = 4
	await _frames(10)
	var count: int = _world.brick_count()
	var before: int = _history()
	var tried: int = 0
	var landed_any: PackedStringArray = []
	# Points over the floor of the gap, its middle and towards each corner.
	var mid: Vector3 = home_box.get_center()
	var spots: Array[Vector3] = [Vector3(mid.x, home_box.position.y + 1.0, mid.z)]
	for dx: float in [-0.3, 0.3]:
		for dz: float in [-0.3, 0.3]:
			spots.append(Vector3(mid.x + dx * home_box.size.x, home_box.position.y + 1.0,
				mid.z + dz * home_box.size.z))
	var last := Vector2(-1, -1)
	for spot: Vector3 in spots:
		# The spot in the view, and where that is in the window: an event's
		# place is the window's, taken into the view by its final transform
		# (the first window run sent the view's and Main heard it 8% off).
		var at: Vector2 = _camera.unproject_position(spot)
		var screen: Vector2 = root.get_final_transform() * at
		# The system's pointer there too (a window's: Xvfb moves it).
		Input.warp_mouse(screen)
		var move := InputEventMouseMotion.new()
		move.position = screen
		move.global_position = screen
		move.relative = screen - last if last.x >= 0.0 else Vector2(1, 1)
		last = screen
		Input.parse_input_event(move)
		Input.flush_buffered_events()
		await _frames(12)
		var heard: Vector2 = _main.get("_pointer_at")
		var ghost: AABB = _builder.ghost_transform() * _world.library.mesh_for("3005").bounds
		var share: float = 0.0
		if ghost.get_volume() > 0.0:
			share = ghost.intersection(home_box).get_volume() / ghost.get_volume()
		var red: bool = _builder.has_preview() and not _builder.can_place()
		print("    pointer at %s (Main heard %s): ghost at %s, %.0f%% in the gap, %s" % [at.round(),
			heard.round(), _builder.ghost_transform().origin.snappedf(0.1), share * 100.0,
			"red" if red else "may go"])
		if share > 0.25:
			_check("pointer at %s: a ghost in the gap is red" % [at.round()], red)
		# A left click there, pressed and let go, as a mouse does.
		var steps_before: int = _history()
		for pressed: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.position = screen
			click.global_position = screen
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
			Input.parse_input_event(click)
			Input.flush_buffered_events()
			await _frames(4)
		await _frames(8)
		var by_click: int = _history() - steps_before
		# And Return, which puts the part in hand down where its ghost is.
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.physical_keycode = KEY_ENTER
		key.pressed = true
		Input.parse_input_event(key)
		var up: InputEventKey = key.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
		Input.flush_buffered_events()
		await _frames(8)
		tried += 1
		print("      the click put down %d, Return %d" % [by_click, _history() - steps_before - by_click])
		var gap_now: PackedStringArray = _in_gap()
		for one: String in gap_now:
			if not landed_any.has(one):
				landed_any.append(one)
	print("    pointer: %d spots, %d -> %d parts, %d steps" % [tried, count, _world.brick_count(),
		_history() - before])
	_check("pointer: no click or Return over the gap put a part in it (%s)" % ", ".join(landed_any),
		landed_any.is_empty())
	_builder.hide_preview()
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	await _frames(3)
	_check("pointer: ...Put back lands", bool(_sections.put_back(_path).get("ok", false)))
	await _edited()


# -- the grab where nothing is in the way -----------------------------------------------


## The beam's turn about its pin from where it was built, degrees.
func _beam_angle(was: Transform3D) -> float:
	var now: Transform3D = _world.get_brick(_beam).transform
	var rel: Basis = now.basis * was.basis.inverse()
	return rad_to_deg(rel.get_euler().z) if absf(rel.get_euler().z) > 0.001 \
		else rad_to_deg(rel.get_euler().x) + rad_to_deg(rel.get_euler().y)


func _grab_case(tag: String, short: bool, out: bool, args: Dictionary) -> void:
	if not await _out(_rev4(short), "rev4", "walltop"):
		return
	if out:
		await _break_out()
	var was: Transform3D = _world.get_brick(_beam).transform
	var input: Dictionary = {"part": "#%d" % _beam}
	input.merge(args)
	var started: int = Time.get_ticks_usec()
	var said: String = await _say("move_part", input)
	var ms: float = (Time.get_ticks_usec() - started) / 1000.0
	await _frames(5)
	var angle: float = _beam_angle(was)
	var at: Vector3 = _world.get_brick(_beam).transform.origin
	print("    grab %s: stops at %.1f deg, at %s, %.0f ms; %s" % [tag, angle, at.snappedf(0.01), ms,
		said.left(150)])
	_notes.append("grab %s: %.1f deg at %s, %.0f ms" % [tag, angle, at.snappedf(0.01), ms])
	if out:
		_check("grab %s: ...Put back lands" % tag, bool(_sections.put_back(_path).get("ok", false)))


## The beam is not WallTop's: turned +90 on its hinge it swings into
## WallTop's home. With WallTop out and entered, as a person's drag on the
## beam (move_part, MCP's and the drag's one way), is it still held off?
func _grab_in() -> void:
	print("\n== grabin: WallTop out and entered, the beam (not WallTop's) turned +90 into its home ==")
	for entered: bool in [true, false]:
		var tag: String = "beam +90%s" % (" entered" if entered else "")
		if not await _out(_rev4(true), "rev4", "walltop"):
			continue
		var built: String = await _bytes()
		var h0: int = _history()
		var was: Transform3D = _world.get_brick(_beam).transform
		await _break_out()
		if entered:
			_shell.assemblies.enter(_path)
			await _frames(2)
		var before: int = _history()
		var said: String = await _say("move_part", {"part": "#%d" % _beam, "degrees": 90.0})
		await _frames(5)
		await _edited()
		await _judge(tag, built, h0, before, "stops at %.1f deg: %s" % [_beam_angle(was), said.left(120)])


func _grabs() -> void:
	print("\n== grab: where nothing is out, and where WallTop's home is not in the way ==")
	for short: bool in [true, false]:
		var beam: String = "1x3" if short else "1x7"
		for out: bool in [false, true]:
			var where: String = "out" if out else "none out"
			for degrees: float in [-90.0, -45.0, 45.0]:
				await _grab_case("%s %s %+d" % [beam, where, roundi(degrees)], short, out, {"degrees": degrees})
			await _grab_case("%s %s coast -720/s" % [beam, where], short, out, {"spin": -720.0})
			await _grab_case("%s %s +90" % [beam, where], short, out, {"degrees": 90.0})


# -- cost --------------------------------------------------------------------------------


func _cost() -> void:
	print("\n== cost: Orthanc, an aim and a handle drag, none out against one out ==")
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
	_aims()
	var out_aim: Array = _aims()
	_drags()
	var out_drag: Array = _drags()
	for row: Array in [["aim", none_aim, out_aim], ["handle drag_fits", none_drag, out_drag]]:
		print("    %s ms: none out %s; one out (%s) %s" % [row[0], _stats(row[1]), out, _stats(row[2])])
		_notes.append("orthanc %s: none %s | out %s" % [row[0], _stats(row[1]), _stats(row[2])])
		print("      one out, sorted: %s" % ", ".join((row[2] as Array).map(func(v: float) -> String:
			return "%.1f" % v)))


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
