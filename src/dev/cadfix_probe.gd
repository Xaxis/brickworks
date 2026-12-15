## What a press and a drag do to a part, as a builder from Studio meets them
## (uxaudit14's fix unit A), on the bundled corner shop: 797 parts, 1 x 1 tiles
## and rounds on single studs, a door in its frame, figures.
##
##   godot --headless --path . --script src/dev/cadfix_probe.gd [-- --cases=doors,tile,move,wash,simulate]
##
##   doors     the door in its frame (60623 in 60596), with J: door and frame
##             selected, J says the frame is in the selection and holds it,
##             nothing moves; the door alone swings, one step; a part put in
##             its way, J names it and lights it; with the Hinge tool on the
##             door is outlined as a part that swings (uxaudit14 #1).
##   tile      a Tile 1 x 1 with Groove (3070b) on one stud, pressed and
##             dragged three studs' worth across the screen: carried there,
##             square (0°), one step; a small circle kept over it still
##             swivels it on its stud (#2).
##   move      Move on, a selected brick pressed off its arrows and dragged:
##             carried, the view unturned, one step (#3).
##   wash      a part on a joint dragged and let go: a second after, nothing is
##             tinted and the balance mark is gone (#7).
##   simulate  Simulate on the shop (no gear train, a door on a hinge): it
##             names the door as what swings, and Play is not offered (#4).
##   finger    (the app made again in a tablet's layout) a 1 x 1 plate on a
##             stud and the door, each tapped and dragged by a finger that
##             pauses 8 px on, as a loaded tablet hands a drag over: the ring
##             arms meanwhile and is put away, and the part still follows the
##             finger and is kept when it lifts, nothing tinted (#8).
##
## Headless: presses go through Input at the root's final transform (bigdrag's
## trap). Exits non-zero when a check fails.
extends SceneTree

var _failures: int = 0
var _passes: int = 0
var _main: Node
var _cases: PackedStringArray = ["doors", "tile", "move", "wash", "simulate", "finger"]
var _last: Vector2 = Vector2.ZERO


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if ok:
		_passes += 1
	else:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _world() -> BrickWorld:
	return _main.get("_world")


func _builder() -> Builder:
	return _main.get("_builder")


func _verbs() -> EditVerbs:
	return _main.get("_verbs")


func _camera() -> CadCamera:
	return _main.get("_camera")


func _grab() -> GrabDrag:
	return _main.get("_grab_drag")


func _said() -> String:
	var shell: Node = _main.get("_shell")
	return str((shell.get("status").call("fields") as Dictionary).get("message", ""))


func _run() -> void:
	await process_frame
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--cases="):
			_cases = arg.trim_prefix("--cases=").split(",", false)
	for case: String in _cases:
		print("\n%s" % case)
		# A tablet's layout for a finger (Phone.on): the app made again for it.
		await _start_main(case == "finger")
		await _open("res://models/corner_shop.ldr")
		match case:
			"doors":
				await _doors()
			"tile":
				await _tile()
			"move":
				await _move_case()
			"wash":
				await _wash()
			"simulate":
				await _simulate()
			"finger":
				await _finger()
	print("\ncadfix_probe: %d ok, %d FAIL" % [_passes, _failures])
	await _let_main_go()
	quit(1 if _failures > 0 else 0)


## Main taken away once the work a selection set going is done: the
## inspector counts what a selection is joined to a slice a frame
## (SelectBy.connected_paced), and freed under it, it read a freed world.
func _let_main_go() -> void:
	_builder().clear_selection()
	await _frames(120)
	_main.queue_free()
	await _frames(6)
	_main = null


## The app, laid out for a finger (a tablet's layout) or the desk's; made
## again only when that changes.
func _start_main(finger: bool) -> void:
	if _main != null and Phone.on() == finger:
		return
	if _main != null:
		await _let_main_go()
	Phone._on = 1 if finger else 0
	Phone._wide = finger
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	_main.set("_start_decided", true)
	await _frames(90)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()


## Opened as a person opens it: read, the floor laid, the view framed, the
## joints read.
func _open(path: String) -> void:
	var placed: int = int(_main.call("_open", path))
	(_main.get("_bar") as ModelBar).opened.emit(placed)
	await _frames(30)
	var grab: GrabDrag = _grab()
	for _n: int in 3000:
		if grab.is_ready():
			break
		await process_frame
	if not grab.is_ready():
		grab.call("_ready_now")
	_camera().set_view("default")
	await _frames(20)
	print("  opened %s: %d parts, joints read %s" % [path.get_file(), _world().brick_count(), grab.is_ready()])


## The joints read for the model as it stands (a press before says it is
## reading them, as a person's does after an edit on a big model).
func _joints_read() -> void:
	var grab: GrabDrag = _grab()
	for _n: int in 3000:
		if grab.is_ready():
			return
		await process_frame


func _ids_of(part: String) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world().bricks():
		if brick.part_id == part:
			out.append(brick.id)
	return out


# -- the pointer, headless ------------------------------------------------------


func _as_event(at: Vector2) -> Vector2:
	return root.get_final_transform() * at


func _button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = _as_event(at)
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	_last = at
	await _frames(2)


func _move_to(at: Vector2, mask: int = MOUSE_BUTTON_MASK_LEFT) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	move.relative = _as_event(at) - _as_event(_last)
	move.button_mask = mask
	Input.parse_input_event(move)
	Input.flush_buffered_events()
	_last = at
	await _frames(2)


## Pressed at [param from], moved through [param path] (screen points), let go
## at the last.
func _drag(from: Vector2, path: Array) -> void:
	await _move_to(from, 0)
	await _button(from, true)
	for at: Vector2 in path:
		await _move_to(at)
	await _button(path[-1], false)
	await _frames(6)


func _line(from: Vector2, to: Vector2, steps: int = 12) -> Array:
	var out: Array = []
	for k: int in range(1, steps + 1):
		out.append(from.lerp(to, float(k) / steps))
	return out


## Where a part's top middle is on the screen, when nothing stands over it
## there; INF when hidden.
func _on_screen(brick_id: int) -> Vector2:
	var brick: BrickWorld.Brick = _world().get_brick(brick_id)
	var library: PartLibrary = _main.get("_library")
	var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
	var box: AABB = (brick.transform * part.bounds).abs()
	var middle: Vector3 = box.get_center()
	var half: Vector3 = box.size * 0.4
	var camera: CadCamera = _camera()
	# Its top's middle first, then each face's: the first a press there takes.
	for spot: Vector3 in [Vector3(0, half.y, 0), Vector3(0, 0, 0), Vector3(0, 0, half.z), Vector3(0, 0, -half.z),
			Vector3(half.x, 0, 0), Vector3(-half.x, 0, 0)]:
		var at: Vector2 = camera.unproject_position(middle + spot)
		if _verbs().brick_at(at) == brick_id:
			return at
	return Vector2.INF


## Brings [param brick_id] into a framed view of itself and what is round it,
## and where it is on the screen.
func _framed(brick_id: int, reach: float = 160.0) -> Vector2:
	var brick: BrickWorld.Brick = _world().get_brick(brick_id)
	var at: Vector3 = brick.transform.origin
	_camera().frame(AABB(at - Vector3(reach, reach * 0.5, reach), Vector3(reach, reach * 0.5, reach) * 2.0))
	await _frames(40)
	return _on_screen(brick_id)


## One stud across, on the screen, at [param brick_id].
func _stud_on_screen(brick_id: int) -> float:
	var at: Vector3 = _world().get_brick(brick_id).transform.origin
	var camera: CadCamera = _camera()
	return camera.unproject_position(at).distance_to(
		camera.unproject_position(at + camera.global_transform.basis.x * BrickLattice.STUD))


# -- the cases ---------------------------------------------------------------------


func _doors() -> void:
	var doors: Array = _ids_of("60623")
	var frames: Array = _ids_of("60596")
	_check("the shop has its door (%s) and frame (%s)" % [doors, frames], not doors.is_empty()
		and not frames.is_empty())
	if doors.is_empty() or frames.is_empty():
		return
	var door: int = doors[0]
	var frame: int = frames[0]
	var builder: Builder = _builder()
	var verbs: EditVerbs = _verbs()
	var bodies: Bodies = _grab().read_bodies()
	var link: Bodies.Link = bodies.parent_link.get(bodies.body_of.get(door, -1)) if bodies != null else null
	print("    the door's joint as Grab reads it: %s" % (("%s, its body %d parts" % [link.kind,
		(bodies.members[bodies.body_of[door]] as PackedInt64Array).size()]) if link != null else "none"))
	# Door and frame, as Find in the model "door" selects them.
	var depth: int = builder.history_depth()
	builder.clear_selection()
	builder.select_brick(door, false)
	builder.select_brick(frame, true)
	verbs.swing(15.0)
	await _frames(4)
	var said: String = _said()
	print("    J on door and frame: \"%s\"" % said)
	_check("J on door and frame moves nothing (%d steps, was %d)" % [builder.history_depth(), depth],
		builder.history_depth() == depth)
	_check("...and says the frame is selected with the door and holds it (\"%s\")" % said,
		said.contains("Frame") and said.contains("alone"))
	# The door alone.
	builder.clear_selection()
	builder.select_brick(door, false)
	var was: Transform3D = _world().get_brick(door).transform
	verbs.swing(15.0)
	await _frames(4)
	said = _said()
	print("    J on the door alone: \"%s\"" % said)
	var swung: bool = not _world().get_brick(door).transform.is_equal_approx(was)
	_check("J on the door alone swings it 15° on its hinge, one step (%s, %d steps)" % [said,
		builder.history_depth() - depth], swung and builder.history_depth() == depth + 1)
	if swung:
		builder.undo()
		await _frames(4)
	# A part in its way: a 1 x 1 brick stood just off the door's free end, on
	# the side it swings to (tried at each end, before and behind).
	var library: PartLibrary = _main.get("_library")
	var box: AABB = (was * library.mesh_for("60623").bounds).abs()
	var world: BrickWorld = _world()
	var put: int = 0
	# What the door meets, either way it swings: named, and lit. Where it meets
	# nothing within 15°, a 1 x 1 brick stood against its face, near the free
	# end, each side in turn.
	var refused: String = ""
	var met: int = 0
	for attempt: int in 5:
		if attempt > 0:
			var end: float = -1.0 if attempt <= 2 else 1.0
			var face: float = -1.0 if attempt % 2 == 1 else 1.0
			put = world.add_brick("3005", 4, Transform3D(Basis.IDENTITY, Vector3(
				box.get_center().x + end * (box.size.x * 0.5 - 10.0), box.position.y + 40.0,
				box.get_center().z + face * (box.size.z * 0.5 + 11.0))))
			builder.register(put, "3005", world.get_brick(put).transform)
		for degrees: float in [15.0, -15.0]:
			await _joints_read()
			builder.clear_selection()
			builder.select_brick(door, false)
			depth = builder.history_depth()
			verbs.flashed = PackedInt64Array()
			verbs.swing(degrees)
			await _frames(2)
			if not verbs.flashed.is_empty():
				met = verbs.flashed[0]
				refused = _said()
			if builder.history_depth() > depth:
				builder.undo()
			if met != 0:
				break
		if met != 0:
			break
		if put != 0:
			builder.lattice.release(put)
			world.remove_brick(put)
			put = 0
	var met_brick: BrickWorld.Brick = world.get_brick(met)
	var met_info: PartLibrary.PartInfo = library.parts.get(met_brick.part_id) if met_brick != null else null
	var met_name: String = PartWords.english(met_info.name) if met_info != null else "?"
	print("    J into what is in the door's way: met #%d %s (put #%d); J said \"%s\"" % [met, met_name, put, refused])
	_check("J where the door meets a part names it (%s: \"%s\")" % [met_name, refused],
		met != 0 and refused.contains(met_name))
	_check("...and lights it (%s)" % verbs.flashed, met != 0 and verbs.flashed.has(met))
	if put != 0:
		builder.lattice.release(put)
		world.remove_brick(put)
	# The Hinge tool: what swings, outlined, once the joints are read.
	builder.clear_selection()
	verbs.set_mode("hinge")
	var lit: Dictionary = {}
	for _n: int in 3000:
		await process_frame
		lit = _main.call("swing_outlined")
		if not lit.is_empty():
			break
	print("    Hinge on: %d outlined, the line \"%s\"" % [lit.size(), verbs.hint() if verbs.has_method("hint") else ""])
	_check("with Hinge on the door is outlined as a part that swings (%d outlined)" % lit.size(),
		lit.has(door) and not lit.has(frame))
	verbs.set_mode("select")
	await _frames(4)
	lit = _main.call("swing_outlined") if _main.has_method("swing_outlined") else {}
	_check("...and with Select nothing is (%d)" % lit.size(), lit.is_empty())


func _tile() -> void:
	var builder: Builder = _builder()
	var world: BrickWorld = _world()
	var tile: int = 0
	var at: Vector2 = Vector2.INF
	var bodies: Bodies = _grab().read_bodies()
	for id: int in _ids_of("3070b"):
		var link: Bodies.Link = bodies.parent_link.get(bodies.body_of.get(id, -1))
		if link == null or link.kind != "stud" or bodies.beyond(bodies.body_of[id]).size() != 1:
			continue
		at = await _framed(id)
		if at != Vector2.INF:
			tile = id
			break
	_check("a 3070b alone on one stud, in sight (#%d at %s)" % [tile, at], tile != 0)
	if tile == 0:
		return
	var was: Transform3D = world.get_brick(tile).transform
	var depth: int = builder.history_depth()
	var stud: float = _stud_on_screen(tile)
	# A small circle kept over it: swivels on its stud.
	builder.clear_selection()
	var round_path: Array = []
	for k: int in range(1, 13):
		var angle: float = TAU * k / 16.0
		round_path.append(at + Vector2(cos(angle), sin(angle)) * stud * 0.3)
	await _drag(at + Vector2(stud * 0.3, 0.0), round_path)
	var now: Transform3D = world.get_brick(tile).transform
	print("    a circle over it: %s, \"%s\"" % [now.basis.get_euler() * 180.0 / PI, _said()])
	_check("a drag kept over the tile swivels it on its stud, one step (%d)" % (builder.history_depth()
		- depth), not now.basis.is_equal_approx(was.basis) and now.origin.distance_to(was.origin) < 4.0
		and builder.history_depth() == depth + 1)
	if builder.history_depth() > depth:
		builder.undo()
		await _frames(4)
	# Dragged off itself, three studs to the screen's right.
	builder.clear_selection()
	await _joints_read()
	depth = builder.history_depth()
	await _drag(at, _line(at, at + Vector2(stud * 3.0, 0.0)))
	var live: int = builder.call("_live", tile)
	var moved: BrickWorld.Brick = world.get_brick(live)
	if moved == null:
		moved = world.get_brick(tile)
	var off: Vector3 = moved.transform.origin - was.origin if moved != null else Vector3.ZERO
	var square: bool = moved != null and moved.transform.basis.is_equal_approx(was.basis)
	print("    dragged 3 studs: moved %s LDU, square %s, carrying %s, \"%s\"" % [off, square,
		builder.is_carrying(), _said()])
	_check("dragged three studs it was carried off its stud and put down (%s LDU)" % off,
		Vector2(off.x, off.z).length() >= BrickLattice.STUD * 1.5 and not builder.is_carrying())
	_check("...square, its turn 0° (%s)" % (moved.transform.basis.get_euler() * 180.0 / PI
		if moved != null else "gone"), square)
	_check("...one step to undo (%d)" % (builder.history_depth() - depth), builder.history_depth() == depth + 1)


func _move_case() -> void:
	var builder: Builder = _builder()
	var verbs: EditVerbs = _verbs()
	var world: BrickWorld = _world()
	var brick: int = 0
	var at: Vector2 = Vector2.INF
	for part: String in ["3001", "3010", "3004", "3009", "3003"]:
		for id: int in _ids_of(part):
			at = await _framed(id, 200.0)
			if at != Vector2.INF:
				brick = id
				break
		if brick != 0:
			break
	_check("a brick in sight (#%d at %s)" % [brick, at], brick != 0)
	if brick == 0:
		return
	builder.clear_selection()
	builder.select_brick(brick, false)
	verbs.set_mode("move")
	await _frames(6)
	var handles: Node = verbs.handles
	var on_handle: Dictionary = handles.call("handle_at", at) if handles != null else {}
	if not on_handle.is_empty():
		# Off the arrows: a point of the part's top away from the gizmo's middle.
		for nudge: Vector2 in [Vector2(10, 6), Vector2(-10, 6), Vector2(14, -4), Vector2(-14, -4)]:
			var try: Vector2 = at + nudge
			if (handles.call("handle_at", try) as Dictionary).is_empty() \
					and int(verbs.brick_at(try)) == brick:
				at = try
				on_handle = {}
				break
	_check("a point of it off the arrows (%s)" % at, on_handle.is_empty())
	var was: Transform3D = world.get_brick(brick).transform
	var view: Transform3D = _camera().global_transform
	var depth: int = builder.history_depth()
	var stud: float = _stud_on_screen(brick)
	await _drag(at, _line(at, at + Vector2(stud * 3.0, 0.0)))
	var live: int = builder.call("_live", brick)
	var moved: BrickWorld.Brick = world.get_brick(live)
	var off: Vector3 = moved.transform.origin - was.origin if moved != null else Vector3.ZERO
	print("    Move, dragged: moved %s LDU, view turned %s, \"%s\"" % [off,
		not _camera().global_transform.is_equal_approx(view), _said()])
	_check("with Move on a drag from the selected part carries it (%s LDU), one step (%d)" % [off,
		builder.history_depth() - depth], off.length() >= BrickLattice.STUD
		and builder.history_depth() == depth + 1 and not builder.is_carrying())
	_check("...and the view did not turn", _camera().global_transform.is_equal_approx(view))
	_check("...and Move is still the tool (%s)" % verbs.mode, verbs.mode == "move")
	verbs.set_mode("select")


func _wash() -> void:
	var world: BrickWorld = _world()
	var builder: Builder = _builder()
	var doors: Array = _ids_of("60623")
	if doors.is_empty():
		_check("the shop has its door", false)
		return
	var door: int = doors[0]
	var at: Vector2 = await _framed(door, 120.0)
	_check("the door in sight (%s)" % at, at != Vector2.INF)
	if at == Vector2.INF:
		return
	var depth: int = builder.history_depth()
	var stud: float = _stud_on_screen(door)
	await _joints_read()
	await _move_to(at, 0)
	await _button(at, true)
	var mark_seen: bool = false
	for at_step: Vector2 in _line(at, at + Vector2(stud * 1.5, stud * 0.3), 10):
		await _move_to(at_step)
		var mark: Node3D = _grab().get("_mark")
		mark_seen = mark_seen or (mark != null and mark.visible)
	await _button(_last, false)
	for _n: int in 600:
		if not _grab().is_settling() and not _grab().is_swinging():
			break
		await process_frame
	var mark: Node3D = _grab().get("_mark")
	print("    dragged the door: %d steps, \"%s\"; marked while dragged %s" % [builder.history_depth() - depth,
		_said(), mark_seen])
	_check("the door was taken hold of and kept (%d step)" % (builder.history_depth() - depth),
		builder.history_depth() == depth + 1)
	var waited: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - waited < 1000:
		await process_frame
	_check("a second after let go nothing is tinted (%d)" % world.tinted_ids().size(),
		world.tinted_ids().is_empty())
	_check("...and the balance mark is gone (%s)" % (mark != null and mark.visible),
		mark == null or not mark.visible)
	_check("...and the words stay (\"%s\")" % _said(), _said().contains("tands") or _said().contains("door"))


func _simulate() -> void:
	await _main.call("open_simulate")
	var panel: Node = _main.get("_simulate_made")
	for _n: int in 3000:
		if panel != null and not bool(panel.get("_reading")):
			break
		await process_frame
		panel = _main.get("_simulate_made")
	await _frames(6)
	if panel == null:
		_check("Simulate opened", false)
		return
	var driver: String = str((panel.get("_driver") as Label).text)
	var hint: String = str((panel.get("_hint") as Label).text)
	var play: Button = panel.get("_play")
	print("    Simulate says: \"%s\" / \"%s\"; Play shown %s, disabled %s" % [driver, hint,
		play.is_visible_in_tree(), play.disabled])
	_check("Simulate names the door as what swings (\"%s\")" % hint, hint.contains("Door"))
	_check("...and says how to swing it: J or the Hinge tool", hint.contains("J") and hint.contains("Hinge"))
	_check("...and Play is not offered (shown %s, disabled %s)" % [play.is_visible_in_tree(), play.disabled],
		not play.is_visible_in_tree() or play.disabled)
	panel.call("close")
	await _frames(4)


# -- a finger (a tablet's layout) -----------------------------------------------------


func _finger_event(at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = down
	touch.position = _as_event(at)
	Input.parse_input_event(touch)
	Input.flush_buffered_events()
	_last = at
	await _frames(2)


func _finger_move(at: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = _as_event(at)
	drag.relative = _as_event(at) - _as_event(_last)
	Input.parse_input_event(drag)
	Input.flush_buffered_events()
	_last = at
	await _frames(2)


## Whether every part drawn away from where it stands is drawn somewhere: a
## transform with no NaN or infinity.
func _drawn_somewhere() -> bool:
	var world: BrickWorld = _world()
	for key: Variant in world.drawn_ids():
		var at: Transform3D = world.drawn_ids()[key]
		if not (at.origin.is_finite() and at.basis.x.is_finite() and at.basis.y.is_finite()
				and at.basis.z.is_finite()):
			return false
	return true


## A part tapped and then dragged by a finger, on a tablet's layout: drawn
## while the finger moves, and put down (or kept on its joint) when it lifts,
## one step (uxaudit14 #8: a finger's drag on a 1 x 1 round made it vanish,
## drawn nowhere, the model washed green, nothing kept).
func _finger() -> void:
	var builder: Builder = _builder()
	var world: BrickWorld = _world()
	print("    Phone.on %s" % Phone.on())
	var bodies: Bodies = _grab().read_bodies()
	for part: String in ["3024", "6141", "3070b", "60623"]:
		var id: int = 0
		var at: Vector2 = Vector2.INF
		for one: int in _ids_of(part):
			var link: Bodies.Link = bodies.parent_link.get(bodies.body_of.get(one, -1)) if bodies != null else null
			if part != "60623" and (link == null or link.kind != "stud"):
				continue
			at = await _framed(one)
			if at != Vector2.INF:
				id = one
				break
		if id == 0:
			print("    no %s on one stud in sight" % part)
			continue
		await _joints_read()
		var was: Transform3D = world.get_brick(id).transform
		var depth: int = builder.history_depth()
		var stud: float = _stud_on_screen(id)
		# Tapped first, as a person selects it.
		await _finger_event(at, true)
		await _finger_event(at, false)
		await _frames(30)
		await _joints_read()
		await _finger_event(at, true)
		var grabbed: bool = false
		var carried: bool = false
		var somewhere: bool = true
		# As a loaded tablet's page hands it over: the finger 8 px on (past the
		# app's 5 px, short of the ring's 14), then a pause past the ring's arm
		# time (BwRadialMenu.ARM_MS 260) before the rest of the move. The ring
		# armed over a part the finger had taken, was put away, and ate the
		# finger's moves and its lift (uxaudit14 #8).
		await _finger_move(at + Vector2(4.0, 0.0))
		await _finger_move(at + Vector2(8.0, 0.0))
		var paused: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - paused < 450:
			await process_frame
		var ring: Node = _main.call("radial_menu")
		print("    the ring after the pause: %s, eating the finger's events %s" % [
			(ring.call("state") as Dictionary).get("phase") if ring != null else "not made",
			ring.get("_eat_emulated") if ring != null else false])
		for step: Vector2 in _line(at + Vector2(8.0, 0.0), at + Vector2(stud * 3.0, stud * 0.4), 12):
			await _finger_move(step)
			grabbed = grabbed or bool(_main.get("_grabbing"))
			carried = carried or builder.is_carrying()
			somewhere = somewhere and _drawn_somewhere()
		await _finger_event(_last, false)
		for _n: int in 600:
			if not _grab().is_settling() and not _grab().is_swinging():
				break
			await process_frame
		await _frames(6)
		var live: int = int(builder.call("_live", id))
		var now: BrickWorld.Brick = world.get_brick(live)
		print("    %s #%d by a finger: grabbed %s, carried %s, drawn somewhere %s; after: grabbing %s, carrying %s, swinging %s, drawn %d, %d steps, moved %s, \"%s\"" % [
			part, id, grabbed, carried, somewhere, _main.get("_grabbing"), builder.is_carrying(),
			_grab().is_swinging(), world.drawn_ids().size(), builder.history_depth() - depth,
			(now.transform.origin - was.origin) if now != null else "gone", _said()])
		_check("%s dragged by a finger is drawn where it goes while the finger moves" % part, somewhere
			and (grabbed or carried))
		_check("...and when it lifts nothing is held, carried or drawn away from where it stands (grabbing %s, carrying %s, %d drawn)"
			% [_main.get("_grabbing"), builder.is_carrying(), world.drawn_ids().size()],
			not bool(_main.get("_grabbing")) and not builder.is_carrying() and not _grab().is_swinging()
			and world.drawn_ids().is_empty())
		_check("...and it was kept, one step (%d)" % (builder.history_depth() - depth),
			builder.history_depth() == depth + 1)
		_check("...nothing tinted (%d)" % world.tinted_ids().size(), world.tinted_ids().is_empty())
		if builder.history_depth() > depth:
			builder.undo()
			await _frames(4)
