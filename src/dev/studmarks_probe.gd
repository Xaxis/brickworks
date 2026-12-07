## The placing hints on studs, quiet (studmarks, 2026-12-07; the owner: the
## blue dots on every open stud while a part is in hand "swamp the model"):
## View › Connection points marks where the part in hand can go with a small
## thin ring in the theme's focus blue, no dark rim, fading out a few studs
## from the ghost; the studs the ghost lands on are lit a little stronger
## (BuildFeel); nothing with nothing in hand.
##
##   ~/.claude/claude-core/bin/gpu godot --path . --resolution 1440x900 \
##       --script src/dev/studmarks_probe.gd -- --pictures=DIR [--light] [--phone]
##
## Pictures, each with the marks on and off: a 2 x 4 brick in hand over the
## car's roof (car_in_hand), the same close (close), nothing in hand over the
## car (car_hover), and the 2 x 4 over the Boutique Hotel (10297-1, big_in_hand)
## and close on its roof (big_close).
## --tag=NAME names them (the window's size and theme else). --time instead
## times a frame on the hotel with the 2 x 4 moved over it, the marks on and
## off in turns in one run, and says the marks' share.
##
## Checked: a part in hand marks something near it and lights where it lands;
## the marks on the car cover few of the picture's pixels (MOST_SHARE of the
## model's); nothing in hand, none drawn.
extends SceneTree

const CAR := "res://models/car.ldr"
const HOTEL := "res://vendor/omr/files/10297-1.mpd"
const PART := "3001"
## The marks' pixels, of those the model covers in the picture, at most.
const MOST_SHARE := 0.03
## Off, on, off, on…: frames each, the first SETTLE of each not counted.
const TURNS := 6
const BLOCK := 150
const SETTLE := 20

var _failures: int = 0
var _main: Node
var _shell: Node
var _world: BrickWorld
var _builder: Builder
var _camera: CadCamera
var _verbs: Node
var _library: PartLibrary
var _store: ModelStore
var _out: String = "user://studmarks_probe"
var _tag: String = ""
var _phone: bool = false
var _light: bool = false
var _time: bool = false
var _pointer: Vector2 = Vector2.ZERO
var _virtual: bool = OS.get_environment("XAUTHORITY").contains("xvfb-run")


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--tag="):
			_tag = arg.trim_prefix("--tag=")
	_phone = OS.get_cmdline_user_args().has("--phone")
	_light = OS.get_cmdline_user_args().has("--light")
	_time = OS.get_cmdline_user_args().has("--time")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	if not Picture.possible():
		print("studmarks probe: SKIPPED: no window to draw in")
		quit(3)
		return
	if _phone:
		Phone._on = 1
		Phone._wide = false
	Account.where = "user://probe_session.json"
	Account._clear()
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	BookletMaker.open_when_written = false
	await process_frame
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_move_to(Vector2(4, 4))
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if not _phone and _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	if _light:
		BwTheme.set_dark(self, false)
	_shell = _main.get("_shell")
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_camera = _main.get("_camera")
	_verbs = _main.get("_verbs")
	_library = _main.get("_library")
	_store = _main.get("_store")
	var size: Vector2i = DisplayServer.window_get_size()
	if _tag.is_empty():
		_tag = "%dx%d_%s" % [size.x, size.y, "light" if _light else "dark"]
	print("studmarks: a %d x %d window%s, %s, %s, pictures in %s" % [size.x, size.y,
		", laid out for a finger" if _phone else "", "light" if _light else "dark",
		RenderingServer.get_current_rendering_method(), ProjectSettings.globalize_path(_out)])
	if _time:
		await _timed()
	else:
		await _car()
		await _big()
	_finish()


# -- the car ------------------------------------------------------------------------


func _car() -> void:
	print("\ncar: a 2 x 4 brick in hand over its roof")
	await _open(CAR)
	var roof: Vector3 = _top_middle()
	await _look(_built(), Vector3(0.55, 0.75, 0.9), 1.3)
	await _hold(PART)
	_move_to(_camera.screen_of(roof))
	await _frames(14)
	var drawn: Vector2i = _drawn()
	var lit: int = _lit()
	var shares: Array = await _pair("car_in_hand")
	_check("a part in hand over the car: marks near it (%d) and where it lands lit (%d)" % [drawn.x, lit],
		drawn.x > 0 and lit > 0)
	_check("the marks cover %.2f%% of the model's pixels (%d px), at most %.0f%%" % [
		float(shares[0]) * 100.0, int(shares[1]), MOST_SHARE * 100.0], float(shares[0]) <= MOST_SHARE)
	# Close, the ghost a third of the view.
	var ghost: AABB = _ghost_box()
	await _look(ghost.grow(30.0), Vector3(0.55, 0.75, 0.9), 1.2)
	_move_to(_camera.screen_of(roof))
	await _frames(14)
	await _pair("close")
	# Nothing in hand, over the car.
	await _empty_hand()
	await _look(_built(), Vector3(0.55, 0.75, 0.9), 1.3)
	_move_to(_camera.screen_of(roof))
	await _frames(14)
	await _pair("car_hover")
	_check("nothing in hand, the pointer on the car: no marks (%s)" % _drawn(), _drawn() == Vector2i.ZERO)


# -- a big model ---------------------------------------------------------------------


func _big() -> void:
	print("\nbig: a 2 x 4 brick in hand over the Boutique Hotel (10297-1)")
	await _open(HOTEL)
	await _look(_built(), Vector3(0.55, 0.75, 0.9), 1.15)
	await _hold(PART)
	var spot: Vector2 = await _aim_on_model()
	_check("aimed onto the hotel at %s (%d marks, %d lit)" % [spot, _drawn().x, _lit()], _drawn().x > 0)
	var shares: Array = await _pair("big_in_hand")
	print("    the marks cover %.2f%% of the model's pixels (%d px)" % [float(shares[0]) * 100.0,
		int(shares[1])])
	# Close on the hotel's roof, the ghost a few studs across.
	var ghost: AABB = _ghost_box()
	await _look(ghost.grow(60.0), Vector3(0.55, 0.75, 0.9), 1.2)
	_move_to(_camera.screen_of(_builder.ghost_transform() * Vector3.ZERO))
	await _frames(14)
	await _pair("big_close")
	await _empty_hand()


## The pointer onto a spot of the model where a part in hand shows marks:
## the middles of parts on show, the nearest the view's middle first.
func _aim_on_model() -> Vector2:
	var view: Rect2 = root.get_visible_rect()
	var middle: Vector2 = view.get_center()
	var spots: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		var p: Vector2 = _camera.screen_of(brick.transform * Vector3(mesh.bounds.get_center().x,
			mesh.bounds.position.y, mesh.bounds.get_center().z))
		if view.grow(-60.0).has_point(p):
			spots.append(p)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_to(middle) < b.distance_to(middle))
	for n: int in mini(spots.size(), 40):
		_move_to(spots[n])
		await _frames(8)
		if _drawn().x > 0 and _lit() > 0:
			return spots[n]
	return spots[0] if not spots.is_empty() else middle


# -- timed ----------------------------------------------------------------------------


func _timed() -> void:
	print("\ntime: a 2 x 4 brick in hand moved over the Boutique Hotel, the marks on and off in turns")
	await _open(HOTEL)
	await _look(_built(), Vector3(0.55, 0.75, 0.9), 1.15)
	await _hold(PART)
	var view: Rect2 = root.get_visible_rect().grow(-60.0)
	var spots: Array[Vector2] = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		var p: Vector2 = _camera.screen_of(brick.transform * mesh.bounds.get_center())
		if view.has_point(p):
			spots.append(p)
		if spots.size() >= 40:
			break
	_check("the hotel open, %d parts to move over" % spots.size(), spots.size() >= 8)
	if spots.size() < 8:
		return
	var rid: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var times: Array = [[], []]
	var gpu: Array = [[], []]
	var counts: Array[int] = []
	var step: int = 0
	for turn: int in TURNS * 2:
		var on: bool = turn % 2 == 1
		await _set_marks(on)
		var last: int = Time.get_ticks_usec()
		for n: int in BLOCK:
			var a: Vector2 = spots[(step / 6) % spots.size()]
			var b: Vector2 = spots[(step / 6 + 1) % spots.size()]
			_move_to(a.lerp(b, float(step % 6) / 6.0))
			step += 1
			await process_frame
			var now: int = Time.get_ticks_usec()
			if n >= SETTLE:
				(times[int(on)] as Array).append(float(now - last) / 1000.0)
				(gpu[int(on)] as Array).append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			last = now
			if on and n == BLOCK / 2:
				counts.append(_drawn().x)
	RenderingServer.viewport_set_measure_render_time(rid, false)
	await _set_marks(true)
	counts.sort()
	var off_ms: float = _middle(times[0])
	var on_ms: float = _middle(times[1])
	var off_gpu: float = _middle(gpu[0])
	var on_gpu: float = _middle(gpu[1])
	print("TIMED %s: frame %.3f ms with the marks (%d drawn) against %.3f without, x%.3f; the card %.3f against %.3f ms, x%.3f; %d frames each" % [
		_tag, on_ms, counts[counts.size() / 2] if not counts.is_empty() else 0, off_ms,
		on_ms / maxf(off_ms, 0.001), on_gpu, off_gpu, on_gpu / maxf(off_gpu, 0.001),
		(times[0] as Array).size()])
	_check("timed: frames with the marks on and off (%d, %d)" % [(times[1] as Array).size(),
		(times[0] as Array).size()], (times[1] as Array).size() > 0 and (times[0] as Array).size() > 0)


static func _middle(values: Array) -> float:
	if values.is_empty():
		return -1.0
	var sorted: Array = values.duplicate()
	sorted.sort()
	return float(sorted[sorted.size() / 2])


# -- helpers --------------------------------------------------------------------------


func _marks() -> Node3D:
	return _shell.get("joint_marks")


func _drawn() -> Vector2i:
	var marks: Node3D = _marks()
	return marks.call("drawn") if marks != null else Vector2i.ZERO


func _lit() -> int:
	var feel: Node = _builder.get("feel")
	return int(feel.call("lit_count")) if feel != null else 0


func _ghost_box() -> AABB:
	var part: Lbm.PartMesh = _library.mesh_for(_builder.held_part)
	if part == null:
		return AABB(_builder.ghost_transform().origin, Vector3.ZERO)
	return _builder.ghost_transform() * part.bounds


func _set_marks(on: bool) -> void:
	if bool(ShellPrefs.value("joint_marks")) != on:
		_shell.call("run", "joint_marks")
	await _frames(4)


## The picture with the marks on, and off: [the marks' pixels over the
## model's, the marks' pixels].
func _pair(name: String) -> Array:
	var on: Image = await _shot("%s_%s" % [_tag, name])
	await _set_marks(false)
	var off: Image = await _shot("%s_%s_off" % [_tag, name])
	await _set_marks(true)
	await _frames(6)
	# Within the model's box on the screen alone: the status line's words
	# change as the menu item is pressed.
	var area: Rect2i = _model_rect(on)
	var marked: int = 0
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var p: Color = on.get_pixel(x, y)
			var q: Color = off.get_pixel(x, y)
			if maxf(maxf(absf(p.r - q.r), absf(p.g - q.g)), absf(p.b - q.b)) > 0.06:
				marked += 1
	return [float(marked) / maxf(float(area.get_area()), 1.0), marked]


## The model's box as the picture shows it, inside the 3D view.
func _model_rect(image: Image) -> Rect2i:
	var box: AABB = _built()
	var scale: Vector2 = Vector2(image.get_size()) / root.get_visible_rect().size
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for corner: int in 8:
		var p: Vector2 = _camera.screen_of(box.get_endpoint(corner)) * scale
		lo = lo.min(p)
		hi = hi.max(p)
	var view: Rect2 = Rect2(Vector2.ZERO, Vector2(image.get_size()))
	var area_node: Control = _shell.get("model_area") if _shell != null else null
	if area_node != null:
		view = Rect2(area_node.get_global_rect().position * scale, area_node.get_global_rect().size * scale)
	var rect: Rect2 = Rect2(lo, hi - lo).intersection(view)
	return Rect2i(rect)


func _open(path: String) -> void:
	await _empty_hand()
	var placed: int = _store.open(path)
	(_main.get("_bar") as ModelBar).opened.emit(placed)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	var parts: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			parts.append(brick.part_id)
	await _arrived(parts)
	_world.rebuilds_in_slices = false
	_world.call("_flush")
	await _frames(10)


func _built() -> AABB:
	return _main.call("_built_bounds")


## The model's highest stud pointing up: the roof, where the owner's picture
## had the part in hand.
func _top_middle() -> Vector3:
	var best: Vector3 = _built().get_center()
	var top: float = -INF
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		for connector: Lbm.Connector in mesh.connectors:
			if connector.kind != "stud" or connector.gender != "male":
				continue
			var at: Vector3 = brick.transform * connector.position
			var way: Vector3 = brick.transform.basis * connector.axis
			if way.normalized().y > 0.9 and at.y > top:
				top = at.y
				best = at
	return best


func _hold(part: String) -> void:
	_main.call("_on_part_chosen", part)
	await _arrived([part])


func _empty_hand() -> void:
	if _builder != null:
		_builder.held_part = ""
		_builder.hide_preview()
		_verbs.call("set_mode", "select")
	_move_to(Vector2(4, 4))
	await _frames(4)


func _arrived(parts: Array) -> void:
	for part: String in parts:
		if not _library.is_resident(part):
			_library.request_mesh(part, true)
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 120000:
		var waiting: bool = false
		for part: String in parts:
			waiting = waiting or _library.mesh_for(part) == null
		if not waiting:
			break
		await process_frame
	await _frames(6)


func _look(box: AABB, way: Vector3, margin: float) -> void:
	_camera.look_from(way.normalized())
	_camera.frame(box, margin)
	await _frames(6)
	var began: int = Time.get_ticks_msec()
	while (_camera.is_sliding() or _camera.is_turning()) and Time.get_ticks_msec() - began < 5000:
		await process_frame
	await _frames(10)


func _shot(name: String) -> Image:
	await _frames(4)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image.save_png(path) == OK:
		print("    picture: %s" % path)
	return image


func _move_to(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	event.relative = event.position - _pointer
	_pointer = event.position
	if _virtual:
		Input.warp_mouse(event.position)
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	if rect.x <= 0.0 or rect.y <= 0.0:
		return at
	return at * (Vector2(DisplayServer.window_get_size()) / rect)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _finish() -> void:
	print("")
	print("studmarks: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)
