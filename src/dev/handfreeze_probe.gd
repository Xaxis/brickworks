## A section dragged with the model drawn once and only the hand each frame
## (HandFreeze, bigdrag): drawn as the window draws it, and drawn whole again
## when it must be.
##
##   godot --path . --resolution 1280x800 --script src/dev/handfreeze_probe.gd -- --pictures=DIR
##   PROBE_COMPAT=1 tools/probe.sh handfreeze_probe -- --pictures=@out    the web's renderer
##
## On a slow device (FrameBudget cut something) a drag of parts lifted off
## the model draws the model once, into a picture, and each frame only the
## hand over it. Here it is turned on by HandFreeze.always, as FrameBudget is
## off in a probe. On the corner shop, the 50 parts nearest its top selected
## and dragged through Main's input as a person drags them:
##   1. the window's picture at one place in the drag, drawn as it always is,
##      and then frozen: the same but where the hand is drawn over a part in
##      front of it (under 3% of the view's pixels differ by more than 24 of
##      255 in any channel), and the hand itself there;
##   2. frozen, six moves draw the model's picture once (the hand alone each
##      frame), the window's own 3D off meanwhile;
##   3. the view turned a little while the hand is held: drawn whole that
##      frame, and the model's picture drawn again once it stands still;
##   4. the hand taken behind the building: frozen it is drawn over the walls;
##      the pointer resting (HandFreeze.REST_MS) draws the model whole, the
##      hand behind them, and moving on freezes it again;
##   5. let go: drawn whole again, the window's 3D back on, and the drag one
##      step that undoes to the model as it was;
##   6. not frozen when HandFreeze.always is off and no cut is made (a
##      graphics card's frames are not changed).
## Writes DIR/normal_WxH_THEME.png, frozen_, difference_ and behind_ (frozen,
## rested, difference) beside it; --light
## takes them in the light theme (dark by default). PROBE_SIZE=390x844 for a
## phone's.
extends SceneTree

const SECTION := 50
const PATH := "res://models/corner_shop.ldr"

var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _verbs: EditVerbs
var _freeze: HandFreeze
var _failures: int = 0
var _pictures: String = ""
var _theme: String = "dark"


func _initialize() -> void:
	_run()


func _run() -> void:
	var light: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--pictures="):
			_pictures = argument.trim_prefix("--pictures=")
		elif argument == "--light":
			light = true
	if not _pictures.is_empty():
		DirAccess.make_dir_recursive_absolute(_pictures)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	if light:
		BwTheme.set_dark(self, false)
		await _frames(10)
	_theme = "light" if light else "dark"
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_verbs = _main.get("_verbs")
	_freeze = _main.get("_hand_freeze")
	_check(_freeze != null, "Main has a HandFreeze")
	if _freeze == null:
		_end()
		return
	_main.call("clear_model")
	await _frames(10)
	var result: Dictionary = _store.open_text(FileAccess.get_file_as_string(PATH), "corner_shop")
	(_main.get("_bar") as ModelBar).opened.emit(int(result["placed"]))
	await _quiet()
	var grab: GrabDrag = _main.get("_grab_drag")
	if grab != null and not grab.is_ready():
		grab.read_soon()
		for _n: int in 3000:
			await process_frame
			if grab.is_ready():
				break
	_verbs.set_mode("select")
	_builder.clear_selection()
	await _quiet()
	var view: Rect2 = (_main.call("model_cover") as Dictionary)["view"]
	var under: Dictionary = {}
	for i: int in 48:
		for j: int in 32:
			var p: Vector2 = view.position + Vector2((i + 0.5) / 48.0 * view.size.x,
				(j + 0.5) / 32.0 * view.size.y)
			var id: int = _verbs.brick_at(p)
			if id != 0 and not _store.scenery.has(id) and not under.has(id):
				under[id] = p
	var section: Array = _section(under)
	_check(section.size() == SECTION, "a section of %d parts at the top (%d)" % [SECTION, section.size()])
	if section.is_empty():
		_end()
		return
	var at: Vector2 = under[section[0]]
	for brick_id: int in section:
		_builder.selection[brick_id] = true
	_builder.selection_changed.emit(_builder.selection.size())
	await _quiet()
	var before: String = _store.to_text(_store.title).sha256_text()
	var depth: int = _builder.history_depth()

	# 6 first: no cut and not always, so not frozen whatever is held.
	HandFreeze.always = false
	_input(_button(at, true))
	await _frames(2)
	var stop: Vector2 = at.lerp(view.get_center(), 0.5)
	var last: Vector2 = at
	for k: int in 8:
		var p: Vector2 = at.lerp(stop, (k + 1) / 8.0)
		_input(_motion(p, p - last))
		last = p
		await _frames(2)
	_check(_builder.is_carrying(), "the section is carried (%d parts)"
		% (_builder.carrying.count() if _builder.is_carrying() else 0))
	await _frames(6)
	_check(not _freeze.frozen and not root.disable_3d,
		"not frozen on a device nothing was cut for (frozen %s)" % _freeze.frozen)

	# 1. The same place drawn as always and frozen: held frozen with the
	# pointer still for the pictures (a rest draws it whole: 4).
	var normal: Image = await _shot()
	_freeze.rest_ms = 1 << 30
	HandFreeze.always = true
	await _frames(4)
	_check(_freeze.frozen and root.disable_3d, "frozen with a section in hand (frozen %s, the window's 3D off %s)"
		% [_freeze.frozen, root.disable_3d])
	var frozen: Image = await _shot()
	var differ: Array = _differ(normal, frozen, view)
	print("handfreeze: %.2f%% of the view's pixels differ, %.1f%% of those within the hand's box"
		% [differ[0] * 100.0, differ[1] * 100.0])
	_check(differ[0] < 0.03, "frozen, the picture is the window's own but where the hand is (%.2f%% differ)"
		% (differ[0] * 100.0))
	if not _pictures.is_empty():
		var size: String = "%dx%d" % [root.get_visible_rect().size.x, root.get_visible_rect().size.y]
		normal.save_png(_pictures.path_join("normal_%s_%s.png" % [size, _theme]))
		frozen.save_png(_pictures.path_join("frozen_%s_%s.png" % [size, _theme]))
		(differ[2] as Image).save_png(_pictures.path_join("difference_%s_%s.png" % [size, _theme]))

	# 2. Six moves: the model's picture drawn once.
	var stills: int = _freeze.stills
	for k: int in 6:
		var p: Vector2 = stop + Vector2(18.0 * (k + 1), 6.0 * sin(k))
		_input(_motion(p, p - last))
		last = p
		await _frames(2)
	_check(_freeze.frozen and _freeze.stills == stills,
		"six moves drew the model's picture %d times more (0), frozen %s" % [_freeze.stills - stills, _freeze.frozen])

	# 3. The view turned a little: whole, then a new picture once still.
	var camera: CadCamera = _main.get("_camera")
	camera.turn_by_drag(Vector2(40.0, 0.0))
	var thawed: bool = false
	for _n: int in 60:
		await process_frame
		thawed = thawed or not _freeze.frozen
		if thawed and _freeze.frozen and not camera.is_moving():
			break
	await _frames(4)
	_check(thawed and _freeze.frozen and _freeze.stills > stills,
		"the view turned: drawn whole (%s), then a new picture of the model (%d)" % [thawed, _freeze.stills - stills])

	# 4. The hand behind the building: stood on the ground beside it, then
	# the view turned to look from the building's far side with the pointer
	# still (a builder turning the view with a section in hand), so the
	# walls stand between the eye and the hand. Frozen the hand is drawn over
	# them; the pointer resting draws the model whole, the hand behind them;
	# moving on freezes it again without drawing the model's picture again.
	var beside := Vector2(view.position.x + view.size.x * 0.1, view.position.y + view.size.y * 0.7)
	for k: int in 8:
		var p: Vector2 = last.lerp(beside, (k + 1) / 8.0)
		_input(_motion(p, p - last))
		last = p
		await _frames(2)
	await _frames(4)
	var held: Transform3D = _builder.carrying.moved()
	var hand_at: Vector3 = _builder.carrying.bounds_moved(held).get_center()
	var focus: Vector3 = camera.focus_now()
	var away := Vector3(focus.x - hand_at.x, 0.0, focus.z - hand_at.z).normalized()
	camera.look_from(away + Vector3(0.0, 0.3, 0.0))
	for _n: int in 120:
		await process_frame
		if not camera.is_moving():
			break
	await _frames(6)
	var stayed: bool = _builder.carrying.moved().origin.is_equal_approx(held.origin)
	var stills_before: int = _freeze.stills
	var rests: int = _freeze.rests
	var in_front: Image = await _shot()
	var was_frozen: bool = _freeze.frozen
	_freeze.rest_ms = HandFreeze.REST_MS
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 2000 and _freeze.frozen:
		await process_frame
	var waited: int = Time.get_ticks_msec() - began
	await _frames(2)
	var rested: Image = await _shot()
	_check(was_frozen and not _freeze.frozen and not root.disable_3d and _freeze.rests == rests + 1,
		"the pointer resting %d ms more draws the model whole under the hand (frozen before %s, %d rest, the window's 3D on %s)"
		% [waited, was_frozen, _freeze.rests - rests, not root.disable_3d])
	_freeze.rest_ms = 1 << 30
	var hidden: Array = _differ(in_front, rested, view)
	var behind_share: float = hidden[0] * hidden[1]
	print("handfreeze: behind the building, %.2f%% of the view's pixels differ frozen and rested, %.1f%% of those within the hand's box"
		% [hidden[0] * 100.0, hidden[1] * 100.0])
	_check(stayed and behind_share > 0.002,
		"rested, the hand (where it stood, %s) is behind the walls it was drawn over frozen (%.2f%% of the view, within the hand's box, differs; over 0.2%%)"
		% [stayed, behind_share * 100.0])
	if not _pictures.is_empty():
		var named: String = "%dx%d_%s" % [root.get_visible_rect().size.x, root.get_visible_rect().size.y, _theme]
		in_front.save_png(_pictures.path_join("behind_frozen_%s.png" % named))
		rested.save_png(_pictures.path_join("behind_rested_%s.png" % named))
		(hidden[2] as Image).save_png(_pictures.path_join("behind_difference_%s.png" % named))
	var on: Vector2 = last + Vector2(20.0, 0.0)
	_input(_motion(on, on - last))
	last = on
	await _frames(3)
	_check(_freeze.frozen and _freeze.stills == stills_before,
		"moving on freezes it again, the model's picture drawn %d times more (0), frozen %s"
		% [_freeze.stills - stills_before, _freeze.frozen])

	# 5. Let go.
	_input(_motion(last, Vector2.ZERO))
	await _frames(2)
	_input(_button(last, false))
	await _frames(6)
	_check(not _freeze.frozen and not root.disable_3d, "let go: drawn whole again, the window's 3D on")
	await _quiet()
	var landed: bool = _builder.history_depth() != depth
	if landed:
		_builder.undo()
		await _quiet()
	_check(_store.to_text(_store.title).sha256_text() == before,
		"the drag %s and undone to the model as it was" % ("put down" if landed else "put back"))
	HandFreeze.always = false
	_end()


func _end() -> void:
	print("handfreeze: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## The window's picture once a frame is drawn.
func _shot() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


## The share of the view's pixels in which [param a] and [param b] differ by
## more than 24 in a channel, the share of those inside the hand's box on the
## screen, and a picture of where.
func _differ(a: Image, b: Image, view: Rect2) -> Array:
	var shown := Image.create(a.get_width(), a.get_height(), false, Image.FORMAT_RGB8)
	var box: Rect2 = _hand_box()
	var counted: int = 0
	var differ: int = 0
	var inside: int = 0
	var scale: Vector2 = Vector2(a.get_size()) / root.get_visible_rect().size
	var area := Rect2i(Vector2i(view.position * scale), Vector2i(view.size * scale))
	for y: int in range(area.position.y, area.end.y, 2):
		for x: int in range(area.position.x, area.end.x, 2):
			var p: Color = a.get_pixel(x, y)
			var q: Color = b.get_pixel(x, y)
			counted += 1
			if absf(p.r - q.r) > 24.0 / 255.0 or absf(p.g - q.g) > 24.0 / 255.0 \
					or absf(p.b - q.b) > 24.0 / 255.0:
				differ += 1
				shown.set_pixel(x, y, Color.RED)
				if box.has_point(Vector2(x, y) / scale):
					inside += 1
			else:
				shown.set_pixel(x, y, q.darkened(0.6))
	return [float(differ) / maxf(counted, 1.0), float(inside) / maxf(differ, 1.0), shown]


## The hand's box on the screen: the carried parts' corners as the view sees them.
func _hand_box() -> Rect2:
	var camera: Camera3D = _main.get("_camera")
	if not _builder.is_carrying():
		return Rect2()
	var box: AABB = _builder.carrying.bounds_moved(_builder.carrying.moved())
	var out := Rect2()
	for n: int in 8:
		var corner: Vector3 = box.get_endpoint(n)
		if camera.is_position_behind(corner):
			continue
		var p: Vector2 = camera.unproject_position(corner)
		out = Rect2(p, Vector2.ZERO) if out.size == Vector2.ZERO and out.position == Vector2.ZERO \
			else out.expand(p)
	return out.grow(8.0)


func _section(seen: Dictionary) -> Array:
	var middles: Dictionary = {}
	var top: int = 0
	var top_y: float = -INF
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id) or brick.hidden or _builder.is_locked(brick.id):
			continue
		var part: Lbm.PartMesh = _store.library.mesh_for(brick.part_id)
		if part == null:
			continue
		var box: AABB = brick.transform * part.bounds
		middles[brick.id] = box.get_center()
		if seen.has(brick.id) and box.end.y > top_y:
			top_y = box.end.y
			top = brick.id
	if top == 0:
		return []
	var from: Vector3 = middles[top]
	var ids: Array = middles.keys()
	ids.sort_custom(func(a: int, b: int) -> bool:
		return (middles[a] as Vector3).distance_squared_to(from) \
			< (middles[b] as Vector3).distance_squared_to(from))
	return ids.slice(0, SECTION)


func _input(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _button(at: Vector2, down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	return event


func _motion(at: Vector2, by: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	event.relative = root.get_final_transform().basis_xform(by)
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	return event


func _quiet() -> void:
	for _n: int in 600:
		await process_frame
		if not Working.is_busy() and not _world.is_being_laid():
			break
	await _frames(20)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(passed: bool, line: String) -> void:
	print("  %s  %s" % ["ok  " if passed else "FAIL", line])
	if not passed:
		_failures += 1
