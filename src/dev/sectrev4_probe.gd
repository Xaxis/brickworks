extends SceneTree
## sectrev4: an independent review of sectgap (a section broken out keeps its
## place). Every way a part reaches the place a section out goes back to is
## tried, beside pre261, and Put back asked after each: a part that lands
## there makes it refused, and the file written meanwhile holds two parts in
## one place.
##
##   godot --headless --path . --script src/dev/sectrev4_probe.gd -- --phase=gap,release,entered,cost
##
## The model: a tower of twelve 2 x 4 bricks and a Technic brick, a beam on a
## friction pin in its hole hanging down beside it (sub-model Beam, a joint
## pose_model, move_part and J turn), a wall of eleven bricks beside the tower
## and, on the wall, WallTop: two bricks, the section broken out (upward). The
## beam swung level reaches over the wall's top, where WallTop goes back to;
## nothing else of the model is near that place, as nothing is near a section's
## upper home in any model.
##
## Runs on pre261 too: no method sectgap added is called by name. There each
## attack lands in the gap (Put back refused), which shows the attack reaches
## it; on the branch each should be refused.

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _sections: Sections
var _socket: CommandSocket
var _rpc: int = 0
var _notes: PackedStringArray = []

var _path: String = ""
## WallTop's bricks as built: id -> Transform3D, and their boxes there.
var _home: Dictionary = {}
var _home_boxes: Array[AABB] = []
var _beam: int = 0
var _pin: int = 0
var _loose: int = 0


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
	var phases: PackedStringArray = _arg("phase", "gap,release,entered,cost").split(",", false)
	if phases.has("gap"):
		await _gap()
	if phases.has("release"):
		await _release()
	if phases.has("entered"):
		await _entered()
	if phases.has("cost"):
		await _cost()
	print("")
	for note: String in _notes:
		print("note: %s" % note)
	print("sectrev4: %s" % ("0 FAILED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


# -- the model -------------------------------------------------------------------------


## [param short]: the beam a 1 x 3 (32523), which swings level over the wall's
## top without running into the wall on the way, as a drag on its joint
## sweeps; the 1 x 7 reaches the wall before it is level. Beside the model, a
## 2 x 2 plate in the air with a 1 x 2 brick on its studs, 8 studs from the
## wall's middle: mirrored across x = 8 studs it lands where WallTop's upper
## brick goes.
static func _model_ldr(with_top: bool, short: bool = false) -> String:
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
	if with_top:
		lines.append("1 16 0 0 0 1 0 0 0 1 0 0 0 1 walltop.ldr")
	lines.append_array(["0 NOFILE",
		"0 FILE beam.ldr", "0 Beam", "0 Name: beam.ldr",
		"1 0 0 -302 10 0 0 -1 0 1 0 1 0 0 2780.dat",
		("1 14 0 -282 20 -1 0 0 0 0 1 0 1 0 32523.dat" if short
			else "1 14 0 -242 20 -1 0 0 0 0 1 0 1 0 32524.dat"), "0 NOFILE"])
	if with_top:
		lines.append_array(["0 FILE walltop.ldr", "0 WallTop", "0 Name: walltop.ldr",
			"1 14 80 -288 20 1 0 0 0 1 0 0 0 1 3001.dat",
			"1 14 80 -312 20 1 0 0 0 1 0 0 0 1 3001.dat", "0 NOFILE"])
	return "\n".join(lines) + "\n"


func _open_text(text: String, name: String) -> void:
	_main.call("clear_model")
	await process_frame
	_store.open_text(text, name)
	await _frames(10)
	_store.title = name
	_main.call("_on_model_edited")
	await _frames(3)


## Open the model, find WallTop, the beam and the loose 1 x 1, and break
## WallTop out. False when any is missing.
func _ready_out(tag: String, out: bool = true, short: bool = false) -> bool:
	await _open_text(_model_ldr(true, short), "rev4")
	_path = ""
	for path: String in _shell.assemblies.paths():
		if path.to_lower().contains("walltop"):
			_path = path
	_home = {}
	_home_boxes = []
	if not _path.is_empty():
		for brick_id: int in _shell.assemblies.ids_under(_path):
			var brick: BrickWorld.Brick = _world.get_brick(brick_id)
			_home[brick_id] = brick.transform
			_home_boxes.append(_box_at(brick.part_id, brick.transform))
	_beam = _id_of("32523" if short else "32524")
	_pin = _id_of("2780")
	_loose = _id_of("3005")
	if _path.is_empty() or _home.size() != 2 or _beam == 0 or _pin == 0 or _loose == 0:
		_check("%s: the model has WallTop (%s, %d), the beam #%d, the pin #%d and the loose 1 x 1 #%d"
			% [tag, _path, _home.size(), _beam, _pin, _loose], false)
		return false
	if not out:
		return true
	var said: Dictionary = _sections.break_out(_path)
	await _frames(3)
	var offset: Vector3 = said.get("offset", Vector3.ZERO)
	if not bool(said.get("ok", false)):
		_check("%s: WallTop broke out (%s)" % [tag, said.get("words", "")], false)
		return false
	print("    %s: WallTop out by %s (%s)" % [tag, offset, said.get("words", "")])
	return true


func _box_at(part_id: String, at: Transform3D) -> AABB:
	var mesh: Lbm.PartMesh = _world.library.mesh_for(part_id)
	if mesh == null:
		return AABB(at.origin, Vector3.ZERO)
	return (at * mesh.bounds).abs()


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


## The parts not of WallTop that stand in its home now and did not in
## [param before] (id -> Transform3D): each "#id part". By their covers, the
## cells each takes (Builder.boxes_for): by their boxes, the 1 x 7 stopped at
## 15° on its way up was counted in the gap, its box over the wall's top
## where the beam is not (sectrev4 N2; Put back landed).
func _in_gap(before: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var homes: Array[PackedInt32Array] = []
	for brick_id: int in _home:
		var part: BrickWorld.Brick = _world.get_brick(brick_id)
		if part != null:
			homes.append(_builder.boxes_for(_world.library.mesh_for(part.part_id), _home[brick_id]))
	for brick: BrickWorld.Brick in _world.bricks():
		if _home.has(brick.id) or _shell.assemblies.ids_under(_path).has(brick.id):
			continue
		if before.has(brick.id) and (before[brick.id] as Transform3D).is_equal_approx(brick.transform):
			continue
		var cover: PackedInt32Array = _builder.boxes_for(_world.library.mesh_for(brick.part_id),
			brick.transform)
		for home: PackedInt32Array in homes:
			if BrickLattice.shared_cells(cover, home) > 0:
				out.append("#%d %s at %s" % [brick.id, brick.part_id, brick.transform.origin.snappedf(0.1)])
				break
	return out


## After an attack: whether anything landed in the gap, nothing was lost, and
## Put back lands. [param moved] says whether the attack itself said it did.
func _judge(tag: String, before: Dictionary, count: int, moved: String) -> void:
	var landed: PackedStringArray = _in_gap(before)
	print("    %s: %s; in WallTop's home: %s" % [tag, moved, ", ".join(landed) if not landed.is_empty() else "nothing"])
	_check("%s: nothing lands where WallTop goes back to (%s)" % [tag, ", ".join(landed)], landed.is_empty())
	_check("%s: ...nothing of the model lost (%d parts, were %d)" % [tag, _world.brick_count(), count],
		_world.brick_count() >= count)
	var back: Dictionary = _sections.put_back(_path)
	await _frames(3)
	_check("%s: ...and Put back lands (%s)" % [tag, back.get("words", "")], bool(back.get("ok", false)))


func _select(ids: Array) -> void:
	_builder.clear_selection()
	for brick_id: int in ids:
		_builder.select_brick(brick_id, true)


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
	return text.replace("\n", " / ")


# -- every way in ----------------------------------------------------------------------


func _gap() -> void:
	print("\n== gap: each way a part can reach where WallTop goes back to ==")
	# The loose 1 x 1 brick where WallTop's upper brick goes, in the middle of it.
	var upper: Transform3D = Transform3D.IDENTITY

	# 1. The Move handle's drag (Builder.drag_begin, drag_fits, drag_end).
	if await _ready_out("handle drag"):
		upper = _upper_home()
		var before: Dictionary = _places()
		var count: int = _world.brick_count()
		_select([_loose])
		var by := Transform3D(Basis.IDENTITY, upper.origin - _world.get_brick(_loose).transform.origin)
		_builder.drag_begin()
		var fits: bool = _builder.drag_fits(by)
		var moved: int = _builder.drag_end(by)
		_builder.clear_selection()
		await _judge("handle drag", before, count, "drag_fits %s, moved %d" % [fits, moved])

	# 2. The arrows / a typed move by whole cells (Builder.move_selection).
	if await _ready_out("arrows"):
		upper = _upper_home()
		var before: Dictionary = _places()
		var count: int = _world.brick_count()
		_select([_loose])
		var shift: Vector3 = upper.origin - _world.get_brick(_loose).transform.origin
		var cells := Vector3i(roundi(shift.x / 2.0), roundi(shift.y / 2.0), roundi(shift.z / 2.0))
		var moved: int = _builder.move_selection(cells)
		_builder.clear_selection()
		await _judge("arrows", before, count, "moved %d" % moved)

	# 3. put_part (a sticker's put), as the place a click lands is.
	if await _ready_out("put_part"):
		upper = _upper_home()
		var before: Dictionary = _places()
		var count: int = _world.brick_count()
		var made: int = _builder.put_part("3005", 4, upper)
		await _judge("put_part", before, count, "made #%d" % made)

	# 4. A click: a 1 x 1 in hand aimed straight down over WallTop's home
	# (the section out above is struck first), and aimed in under the
	# section out from the front, onto the wall's top studs.
	for side: bool in [false, true]:
		var tag: String = "click from the front" if side else "click from above"
		if await _ready_out(tag):
			await _click(tag, "3005", side)

	# 4b. The same click with WallTop entered: the section entered builds in
	# its own home, so this one lands; it is WallTop's, and goes back by the
	# offset, into the wall under it.
	if await _ready_out("entered, click from the front"):
		_shell.assemblies.enter(_path)
		await _frames(3)
		await _click("entered, click from the front", "3001", true)

	# 4c. Mirror (mirror_parts, as Shift+M with a plane): the 1 x 2 on its
	# plate mirrored across x = 8 studs, in place and as a copy.
	for copy: bool in [false, true]:
		var tag: String = "mirror copy" if copy else "mirror in place"
		if await _ready_out(tag):
			var before: Dictionary = _places()
			var count: int = _world.brick_count()
			var mirrored: int = _id_of("3004")
			var said: String = await _say("mirror_parts", {"bricks": [mirrored], "axis": "x", "across": 8,
				"copy": copy})
			await _frames(3)
			await _judge(tag, before, count, said.left(160))

	# 4d. Mirror by Builder alone, the plane given (the same call the tool makes).
	if await _ready_out("mirror_bricks"):
		var before: Dictionary = _places()
		var count: int = _world.brick_count()
		var made: PackedInt64Array = _builder.mirror_bricks(PackedInt64Array([_id_of("3004")]), 0, 160.0, false)
		await _frames(3)
		await _judge("mirror_bricks", before, count, "made %s" % str(made))

	# 5. J: the beam swung on its joint (Builder.swing_selection), each way.
	for degrees: float in [90.0, -90.0]:
		if await _ready_out("J %+d" % roundi(degrees)):
			var before: Dictionary = _places()
			var count: int = _world.brick_count()
			_select([_beam])
			var turned: int = _builder.swing_selection(degrees)
			if turned == 0:
				_select([_beam, _pin])
				turned = _builder.swing_selection(degrees)
			_builder.clear_selection()
			await _judge("J %+d" % roundi(degrees), before, count, "turned %d" % turned)

	# 6. pose_model (Build, Pose's slider: Poser.settle), each way.
	for degrees: float in [90.0, -90.0]:
		if await _ready_out("pose_model %+d" % roundi(degrees)):
			var before: Dictionary = _places()
			var count: int = _world.brick_count()
			var said: String = await _say("pose_model", {"joint": "Beam", "degrees": degrees})
			await _frames(5)
			await _judge("pose_model %+d" % roundi(degrees), before, count, said.left(160))

	# 7. move_part (a drag on the joint: Grab), each way, the 1 x 7 (which
	# meets the wall on the way) and the 1 x 3 (which does not).
	for short: bool in [false, true]:
		for degrees: float in [90.0, -90.0]:
			var tag: String = "move_part %s %+d" % ["1x3" if short else "1x7", roundi(degrees)]
			if await _ready_out(tag, true, short):
				var before: Dictionary = _places()
				var count: int = _world.brick_count()
				var said: String = await _say("move_part", {"part": "#%d" % _beam, "degrees": degrees})
				await _frames(5)
				await _judge(tag, before, count, said.left(200))
	# 7b. J and pose_model on the 1 x 3 too.
	for degrees: float in [90.0, -90.0]:
		var tag: String = "J 1x3 %+d" % roundi(degrees)
		if await _ready_out(tag, true, true):
			var before: Dictionary = _places()
			var count: int = _world.brick_count()
			_select([_beam])
			var turned: int = _builder.swing_selection(degrees)
			_builder.clear_selection()
			await _judge(tag, before, count, "turned %d" % turned)

	# 8. The Pose panel itself: Poser.settle on the beam's joint.
	for degrees: float in [90.0, -90.0]:
		if await _ready_out("Pose panel %+d" % roundi(degrees)):
			var before: Dictionary = _places()
			var count: int = _world.brick_count()
			var panel: PosePanel = _main.get("_pose")
			var reached: Variant = "no panel"
			if panel != null:
				var joints: Array = panel.joints_now()
				for one: Variant in joints:
					if str(one.get("path")).to_lower().contains("beam"):
						reached = panel.poser.settle(str(one.get("path")), degrees, float(one.get("angle")))
			await _frames(5)
			await _judge("Pose panel %+d" % roundi(degrees), before, count, "reached %s" % str(reached))


## A click with [param part] in hand: aimed straight down over WallTop's
## upper home, or ([param side]) from the front and above, in under the
## section out, onto the wall's top studs where WallTop's lower brick goes.
func _click(tag: String, part: String, side: bool) -> void:
	var upper: Transform3D = _upper_home()
	var before: Dictionary = _places()
	var count: int = _world.brick_count()
	_main.call("_on_part_chosen", part)
	var target: Vector3 = upper.origin + Vector3(0, -46, 0)
	var origin: Vector3 = target + (Vector3(0, 134, -280) if side else Vector3(0, 400, 0))
	_builder.update_preview(origin, (target - origin).normalized())
	var can: bool = _builder.can_place()
	var ghost: Transform3D = _builder.ghost_transform()
	var made: int = _builder.place()
	_builder.hide_preview()
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	var group: String = _world.get_brick(made).group if made != 0 else ""
	_shell.assemblies.enter("")
	await _frames(3)
	var home_now: Variant = _world.home_of(_world.get_brick(made)).origin.snappedf(0.1) if made != 0 else null
	await _judge(tag, before, count, "ghost %s at %s, placed #%d in \"%s\", its home %s" % [
		"green" if can else "red", ghost.origin.snappedf(0.1), made, group, str(home_now)])


## Where WallTop's upper brick goes: the higher of its two homes.
func _upper_home() -> Transform3D:
	var best: Transform3D = Transform3D.IDENTITY
	var first: bool = true
	for brick_id: int in _home:
		var at: Transform3D = _home[brick_id]
		if first or at.origin.y > best.origin.y:
			best = at
			first = false
	return best


# -- the release -----------------------------------------------------------------------


## Whether a 1 x 1 can be put where WallTop's upper brick goes, WallTop's
## own parts taken off first so that nothing standing is in the way.
func _free_now(tag: String, expect_free: bool) -> void:
	var ids: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.color_code == 14 and brick.part_id == "3001":
			ids.append(brick.id)
	# Its parts picked as a person picks them: inside it, entered.
	var path: String = ""
	for one: String in _shell.assemblies.paths():
		if one.to_lower().contains("walltop"):
			path = one
	if not path.is_empty():
		_shell.assemblies.enter(path)
		await _frames(2)
	_select(ids)
	var removed: int = _builder.remove_selection()
	_shell.assemblies.enter("")
	await _frames(2)
	var upper: Transform3D = _upper_home()
	_select([_loose])
	var shift: Vector3 = upper.origin - _world.get_brick(_loose).transform.origin
	var moved: int = _builder.move_selection(Vector3i(roundi(shift.x / 2.0), roundi(shift.y / 2.0),
		roundi(shift.z / 2.0)))
	_builder.clear_selection()
	_check("%s: with WallTop's parts taken off (%d), a part moves where it went: %s (moved %d)"
		% [tag, removed, "free" if moved > 0 else "still kept", moved], (moved > 0) == expect_free)


func _release() -> void:
	print("\n== release: the place is free again exactly when it should be ==")
	if await _ready_out("put back"):
		var said: Dictionary = _sections.put_back(_path)
		await _frames(3)
		_check("put back: Put back lands (%s)" % said.get("words", ""), bool(said.get("ok", false)))
		await _free_now("put back", true)
	if await _ready_out("undo"):
		_builder.undo()
		await _frames(3)
		_check("undo: the break-out undone, none out (%d)" % _world.broken_out.size(), _world.broken_out.is_empty())
		await _free_now("undo", true)
		# And redo: out again, kept again.
	if await _ready_out("redo"):
		_builder.undo()
		await _frames(3)
		_builder.redo()
		await _frames(3)
		_check("redo: out again (%d)" % _world.broken_out.size(), _world.broken_out.size() == 1)
		var upper: Transform3D = _upper_home()
		var made: int = _builder.put_part("3005", 4, upper)
		_check("redo: ...and its place kept again (put %d)" % made, made == 0)
		if made != 0:
			_builder.undo()
		var back: Dictionary = _sections.put_back(_path)
		_check("redo: ...Put back lands (%s)" % back.get("words", ""), bool(back.get("ok", false)))
	if await _ready_out("another model"):
		await _open_text(_model_ldr(false), "rev4 without the top")
		_check("another model: none out (%d)" % _world.broken_out.size(), _world.broken_out.is_empty())
		_loose = _id_of("3005")
		await _free_now("another model", true)
	# Saved while out, closed and opened again: no reserve written, none read.
	if await _ready_out("save and reopen"):
		var file: String = OS.get_user_data_dir().path_join("sectrev4_out.ldr")
		var wrote: bool = bool(_main.call("save_model", file))
		await _frames(5)
		var out_text: String = FileAccess.get_file_as_string(file)
		var back: Dictionary = _sections.put_back(_path)
		await _frames(3)
		var file2: String = OS.get_user_data_dir().path_join("sectrev4_back.ldr")
		_main.call("save_model", file2)
		await _frames(5)
		var back_text: String = FileAccess.get_file_as_string(file2)
		_check("save while out: written (%s), the same bytes as saved put back (%d, %d bytes)"
			% [wrote, out_text.length(), back_text.length()], wrote and out_text == back_text
			and bool(back.get("ok", false)))
		_check("save while out: ...no word of a reserve or a section out in it",
			not out_text.to_lower().contains("kept") and not out_text.to_lower().contains("broken")
			and not out_text.to_lower().contains("reserve"))
		_main.call("clear_model")
		await process_frame
		_main.call("_open", file)
		await _frames(30)
		_check("reopened: none out (%d)" % _world.broken_out.size(), _world.broken_out.is_empty())
		_path = ""
		for path: String in _shell.assemblies.paths():
			if path.to_lower().contains("walltop"):
				_path = path
		_loose = _id_of("3005")
		await _free_now("reopened", true)
	# Out, then a part of it deleted and the deletion undone: still kept.
	if await _ready_out("delete and undo inside"):
		var upper: Transform3D = _upper_home()
		var ids: Array = []
		for brick: BrickWorld.Brick in _world.bricks():
			if brick.color_code == 14 and brick.part_id == "3001":
				ids.append(brick.id)
		_select([ids[0]])
		_builder.remove_selection()
		_builder.undo()
		await _frames(3)
		var made: int = _builder.put_part("3005", 4, upper)
		_check("delete and undo inside: the place still kept (put %d)" % made, made == 0)
		var back: Dictionary = _sections.put_back(_path)
		_check("delete and undo inside: ...Put back lands (%s)" % back.get("words", ""), bool(back.get("ok", false)))


# -- inside the section entered ------------------------------------------------------


func _entered() -> void:
	print("\n== entered: WallTop entered while out ==")
	# Its own parts move in its own home: the upper brick a stud along.
	if await _ready_out("own part moved"):
		_shell.assemblies.enter(_path)
		await _frames(3)
		var top: int = 0
		var high: float = -INF
		for brick_id: int in _shell.assemblies.ids_under(_path):
			var at: Transform3D = _world.get_brick(brick_id).transform
			if at.origin.y > high:
				high = at.origin.y
				top = brick_id
		_select([top])
		var moved: int = _builder.move_selection(Vector3i(10, 0, 0))
		_builder.clear_selection()
		_check("own part moved: WallTop's upper brick moves a stud along in its own home (%d)" % moved, moved == 1)
		_shell.assemblies.enter("")
		await _frames(3)
		# Its home moved with it: the stud it left is free, where it is now kept.
		var old_upper: Transform3D = _upper_home()
		var left := Transform3D(Basis.IDENTITY, old_upper.origin + Vector3(-30, 4, 0))
		var made: int = _builder.put_part("3005", 4, left)
		_check("own part moved: the stud it left at home is free (put %d)" % made, made != 0)
		var kept_at := Transform3D(Basis.IDENTITY, old_upper.origin + Vector3(50, 0, 0))
		var made2: int = _builder.put_part("3005", 4, kept_at)
		_check("own part moved: ...and where it goes now is kept (put %d)" % made2, made2 == 0)
		var back: Dictionary = _sections.put_back(_path)
		_check("own part moved: Put back lands (%s)" % back.get("words", ""), bool(back.get("ok", false)))
	# A part put by the section entered into the gap itself: it is the
	# section's, and goes back by the offset, into the wall below.
	if await _ready_out("entered click into the gap"):
		_shell.assemblies.enter(_path)
		await _frames(3)
		var count: int = _world.brick_count()
		var lower: Transform3D = Transform3D.IDENTITY
		var low: float = INF
		for brick_id: int in _home:
			if (_home[brick_id] as Transform3D).origin.y < low:
				low = (_home[brick_id] as Transform3D).origin.y
				lower = _home[brick_id]
		_main.call("_on_part_chosen", "3001")
		var origin: Vector3 = lower.origin + Vector3(0, 400, 0)
		_builder.update_preview(origin, Vector3.DOWN)
		var can: bool = _builder.can_place()
		var ghost: Transform3D = _builder.ghost_transform()
		var made: int = _builder.place()
		_builder.hide_preview()
		(_main.get("_verbs") as EditVerbs).set_mode("select")
		var group: String = _world.get_brick(made).group if made != 0 else ""
		_shell.assemblies.enter("")
		await _frames(3)
		var home_now: Transform3D = _world.home_of(_world.get_brick(made)) if made != 0 else Transform3D.IDENTITY
		var file: String = OS.get_user_data_dir().path_join("sectrev4_entered.ldr")
		_main.call("save_model", file)
		await _frames(5)
		var text: String = FileAccess.get_file_as_string(file)
		var lines: int = 0
		for line: String in text.split("\n"):
			if line.begins_with("1 ") and line.ends_with("3001.dat"):
				lines += 1
		print("    entered click: ghost %s at %s, placed #%d in \"%s\", its home %s; %d 3001 lines written"
			% ["green" if can else "red", ghost.origin.snappedf(0.1), made, group,
			home_now.origin.snappedf(0.1), lines])
		var back: Dictionary = _sections.put_back(_path)
		await _frames(3)
		_check("entered click into the gap: a part put there by the section entered goes back clear of the model, or is refused (placed #%d, Put back: %s)"
			% [made, back.get("words", "")], made == 0 or bool(back.get("ok", false)))
	# A part outside it, moved while the section is entered (a session's
	# move by number), is not the section's and does not go back with it: it moves
	# to a free place even where that place, moved back by WallTop's offset,
	# would be in the wall (sectgap2's first cut refused it).
	if await _ready_out("outside part moved while entered"):
		var offset: Vector3 = ((_world.broken_out[_path] as Dictionary).get("offset", Vector3.ZERO))
		_shell.assemblies.enter(_path)
		await _frames(3)
		var homes: Array[PackedInt32Array] = []
		for brick_id: int in _home:
			var part: BrickWorld.Brick = _world.get_brick(brick_id)
			homes.append(_builder.boxes_for(_world.library.mesh_for(part.part_id), _home[brick_id]))
		var loose: BrickWorld.Brick = _world.get_brick(_loose)
		var mesh: Lbm.PartMesh = _world.library.mesh_for(loose.part_id)
		var to := Transform3D.IDENTITY
		var under: int = 0
		for brick: BrickWorld.Brick in _world.bricks():
			if brick.id == _loose or _shell.assemblies.ids_under(_path).has(brick.id):
				continue
			var at := Transform3D(loose.transform.basis, brick.transform.origin + offset)
			var cover: PackedInt32Array = _builder.boxes_for(mesh, at)
			var clear: bool = _builder.lattice.blockers_boxes(cover, _loose).is_empty()
			for home: PackedInt32Array in homes:
				if BrickLattice.shared_cells(cover, home) > 0:
					clear = false
			if clear and not _builder.lattice.blockers_boxes(_builder.boxes_for(mesh,
					Transform3D(loose.transform.basis, brick.transform.origin)), _loose).is_empty():
				to = at
				under = brick.id
				break
		# Moved as a session or the seat offer moves a part by number
		# (Builder.move_bricks): with a section entered only its own parts can
		# be selected (Assemblies.enter), on every build, so a selection's move
		# of the loose part moved nothing on pre261 too and never asked the
		# reserve (sectgap3).
		var moved: int = _builder.move_bricks({_loose: to}) if under != 0 else 0
		print("    outside part: the loose 1 x 1 to %s, over #%d by WallTop's offset %s: moved %d"
			% [to.origin.snappedf(0.1), under, offset, moved])
		_check("outside part moved while entered: a part not of WallTop moves to a free place over the model's part #%d (moved %d)"
			% [under, moved], under != 0 and moved == 1)
		# And into WallTop's home, where it does not go back from: kept for
		# WallTop there as with none entered (sgrev F1; sectgap3's probe moved
		# it only to a free place, and never asked for the home). By number,
		# as a session or the seat offer moves it, and by the selection's
		# arrows, as a person's selection made before entering would.
		var into := Transform3D.IDENTITY
		var whose: int = 0
		for brick_id: int in _home:
			var at := Transform3D(loose.transform.basis, (_home[brick_id] as Transform3D).origin)
			var cover: PackedInt32Array = _builder.boxes_for(mesh, at)
			if not _builder.lattice.blockers_boxes(cover, _loose).is_empty():
				continue
			for home: PackedInt32Array in homes:
				if BrickLattice.shared_cells(cover, home) > 0:
					into = at
					whose = brick_id
			if whose != 0:
				break
		var was: Transform3D = _world.get_brick(_loose).transform
		var by_number: int = _builder.move_bricks({_loose: into}) if whose != 0 else -1
		var after: Transform3D = _world.get_brick(_loose).transform
		var shift: Vector3 = (into.origin - after.origin) / 2.0
		_builder.clear_selection()
		_builder.selection[_loose] = true
		var by_arrows: int = _builder.move_selection(Vector3i(roundi(shift.x), roundi(shift.y),
			roundi(shift.z))) if whose != 0 else -1
		_builder.clear_selection()
		print("    outside part into the home: the loose 1 x 1 to %s, where WallTop's #%d goes: by number %d, by the arrows %d"
			% [into.origin.snappedf(0.1), whose, by_number, by_arrows])
		_check("outside part moved while entered: a part not of WallTop is refused WallTop's home (#%d), by number (moved %d) and by the selection's arrows (moved %d)"
			% [whose, by_number, by_arrows], whose != 0 and by_number == 0 and by_arrows == 0)
		_check("outside part moved while entered: ...it stays where it was put (%s, was %s)"
			% [_world.get_brick(_loose).transform.origin.snappedf(0.1), after.origin.snappedf(0.1)],
			_world.get_brick(_loose).transform.origin.is_equal_approx(after.origin)
			and not was.origin.is_equal_approx(into.origin))
		_shell.assemblies.enter("")
		await _frames(3)
		var back: Dictionary = _sections.put_back(_path)
		await _frames(3)
		_check("outside part moved while entered: ...Put back lands (%s)" % back.get("words", ""),
			bool(back.get("ok", false)))



# -- cost --------------------------------------------------------------------------------


## Orthanc: a 2 x 4 in hand aimed over the model, and its highest part dragged
## by the Move handle, none out, one out, and none out again (put back): each
## the first round's warm-up dropped.
func _cost() -> void:
	print("\n== cost: Orthanc, an aim and a drag, none out against one out ==")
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
	_main.call("_on_model_edited")
	await _frames(3)
	_aims()
	var out_aim: Array = _aims()
	_drags()
	var out_drag: Array = _drags()
	if not out.is_empty():
		_sections.put_back(out)
	_main.call("_on_model_edited")
	await _frames(3)
	var again_aim: Array = _aims()
	var again_drag: Array = _drags()
	for row: Array in [["aim", none_aim, out_aim, again_aim], ["handle drag_fits", none_drag, out_drag, again_drag]]:
		print("    %s ms: none out %s; one out %s; put back %s" % [row[0], _stats(row[1]), _stats(row[2]),
			_stats(row[3])])
		_notes.append("orthanc %s: none %s | out %s | back %s" % [row[0], _stats(row[1]), _stats(row[2]),
			_stats(row[3])])
		print("      one out, sorted: %s" % ", ".join((row[2] as Array).map(func(v: float) -> String:
			return "%.1f" % v)))


## "median m, p90 p, max x, n over 16 ms" of sorted [param runs].
static func _stats(runs: Array) -> String:
	if runs.is_empty():
		return "none"
	var over: int = 0
	for v: float in runs:
		if v > 16.0:
			over += 1
	return "median %.2f p90 %.2f max %.2f, %d of %d over 16" % [runs[runs.size() / 2],
		runs[int(runs.size() * 0.9)], runs[-1], over, runs.size()]


## A 2 x 4 in hand aimed down at 9 places across the model, 4 rounds: each
## aim's ms, sorted (36).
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


## The highest part of the model dragged by the Move handle a stud at a time
## across the model's top, 27 frames: each drag_fits ms, sorted.
func _drags() -> Array:
	var top: int = 0
	var high: float = -INF
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.transform.origin.y > high and not _store.scenery.has(brick.id):
			high = brick.transform.origin.y
			top = brick.id
	_select([top])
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


func _model_box() -> AABB:
	var box := AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in _world.bricks():
		box = AABB(brick.transform.origin, Vector3.ZERO) if first else box.expand(brick.transform.origin)
		first = false
	return box
