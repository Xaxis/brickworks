## Placing a part feels physical (buildfeel, docs/NEXTGEN.md points 3 and 7),
## in the real scene, by the pointer, as a person places:
## - the ghost eases onto the place it snaps to and is drawn there within the
##   "snap" token, while where a click puts it is that place at once;
## - the studs it goes on are lit, eight for a 2x4 on a 2x4;
## - where it cannot go, the part in its way is outlined;
## - put down, the part's picture presses onto its studs and comes back, and
##   the part itself never moves; Undo takes it off at once, unmoved;
## - the click plays only when Settings asks for it;
## - View, Weak joints tints a loaded cantilever's parts as it is built, off
##   again by its command, and is off in Simple;
## - and ten parts placed, pictured at the window's size beside what nextgen
##   shows (--pictures=DIR: frames and a strip), thirty placed and the
##   model's file written (--feel-bytes=FILE, its sha256 compared between
##   the trees), and the 2,000-part Pet Shop aimed over and tinted
##   (--feel-big: each aim's cost and each frame's, on any tree).
## On a tree without BuildFeel (nextgen) only the pictures, the bytes and the
## times are made, for the comparison.
##
##   MESA_VK_WSI_DEBUG=sw xvfb-run -a godot --path . --resolution 1280x800 \
##     --script src/dev/buildfeel_probe.gd -- --pictures=DIR
extends SceneTree

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _camera: CadCamera
var _library: PartLibrary
var _store: ModelStore
var _shell: Shell
var _feel: Node = null
var _pictures: String = ""
var _bytes: String = ""
var _big: bool = false
var _frames_shot: Array = []


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.substr(11)
		elif arg.begins_with("--feel-bytes="):
			_bytes = arg.substr(13)
		elif arg == "--feel-big":
			_big = true
	# Motion as a person has it: a check holds the system's reduced motion
	# off (BwTheme.reduce_override), where the tree has it.
	if ResourceLoader.exists("res://ui/theme/bw_theme.gd"):
		load("res://ui/theme/bw_theme.gd").set("reduce_override", 0)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_camera = _main.get("_camera")
	_library = _main.get("_library")
	_store = _main.get("_store")
	_shell = _main.get("_shell")
	_feel = _builder.get("feel")
	print("buildfeel: %s, window %s" % ["BuildFeel here" if _feel != null else "no BuildFeel (a tree before it)",
		DisplayServer.window_get_size()])
	_main.call("clear_model")
	await _frames(10)
	if not _bytes.is_empty():
		await _thirty()
	elif _big:
		await _pet_shop()
	else:
		await _ten()
		if _feel != null:
			await _feels()
			await _weak()
	print("")
	print("buildfeel: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


# -- ten placed, pictured ----------------------------------------------------------


## Ten parts put down by the pointer, a wall going up: each pictured as the
## ghost comes onto its place (two frames after the pointer got there) and
## as the part goes on (two frames after the click), then the part in the
## way of a ghost, outlined.
func _ten() -> void:
	print("ten parts placed")
	var colours: Array = [4, 1, 14, 2, 15, 4, 1, 14, 2, 0]
	var spots: Array = [Vector3(-40, 0, 0), Vector3(40, 0, 0), Vector3(0, 24, 0),
		Vector3(-80, 0, 40), Vector3(80, 24, 0), Vector3(-40, 48, 0), Vector3(40, 48, 0),
		Vector3(0, 72, 0), Vector3(-120, 0, 40), Vector3(0, 96, 0)]
	var placed: int = 0
	for n: int in spots.size():
		# One view throughout, close on the wall (the app frames a first part
		# on its own).
		_frame_on(Vector3(-20, 50, 20), 260.0)
		await _frames(40)
		_builder.held_color = int(colours[n])
		await _hold("3001")
		var at: Vector3 = spots[n]
		# From a stud and a half away, then onto it: the ghost comes over.
		await _move(_screen(at + Vector3(30, 0, 30)))
		await _frames(4)
		await _move_quick(_screen(at + Vector3(0, 0, 10)))
		await _shoot("%02d_aim" % n, at)
		await _frames(8)
		var before: int = _world.brick_count()
		await _click_whole(_screen(at + Vector3(0, 0, 10)), 0)
		await _shoot("%02d_put" % n, at)
		await _frames(10)
		if _world.brick_count() > before:
			placed += 1
	_check("ten parts put down by the pointer (%d)" % placed, placed == 10)
	# Something in the way: a brick in hand beside one on the baseplate, and a
	# number typed that moves it two studs into it (TypedEntry's way: the
	# pointer's aim rises over what is in its way instead).
	var over := _put("3001", Vector3(200, 0, 0), 1)
	await _hold("3001")
	_frame_on(Vector3(170, 10, 0), 220.0)
	await _frames(40)
	await _move(_screen(Vector3(120, 0, 10)))
	await _frames(4)
	var beside: bool = _builder.can_place()
	_builder.pin_hand()
	_builder.typed_hand(Vector3(40, 0, 0), 0.0, 0.0, Vector3.UP)
	var in_the_way: bool = beside and _builder.ghost_place() != null and not _builder.can_place()
	await _frames(3)
	await _shoot("11_in_the_way", Vector3(180, 0, 0))
	_builder.unpin_hand()
	if _feel != null:
		_check("a brick in hand typed two studs into another: refused, that one outlined "
			+ "(outlined %d, it %d)" % [int(_feel.call("outlined")), over],
			in_the_way and int(_feel.call("outlined")) == over)
	_strip()


# -- what the feel does, checked ---------------------------------------------------


func _feels() -> void:
	print("the feel")
	_main.call("clear_model")
	await _frames(10)
	_frame_on(Vector3(0, 20, 0), 420.0)
	await _frames(90)
	var base := _put("3001", Vector3(0, 0, 0), 4)
	await _frames(5)
	await _hold("3001")
	# Onto the brick, square: eight studs lit.
	await _move(_screen(Vector3(0, 24, 10)))
	await _frames(12)
	var lit: int = int(_feel.call("lit_count"))
	_check("a 2x4 over a 2x4, square: its eight studs lit (%d)" % lit,
		lit == 8 and _builder.can_place())
	# A stud along: where it goes is there at once, the ghost eases there.
	var ghost: MeshInstance3D = _builder.get("_ghost")
	var was: Vector3 = ghost.transform.origin
	var began: int = Time.get_ticks_msec()
	await _move_quick(_screen(Vector3(20, 24, 10)))
	await process_frame
	var aimed: Transform3D = _builder.ghost_transform()
	var between: int = 0
	var first_ms: int = Time.get_ticks_msec() - began
	var frame_most: int = first_ms
	var last: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 1000:
		var o: Vector3 = ghost.transform.origin
		if o.distance_to(was) > 0.05 and o.distance_to(aimed.origin) > 0.05:
			between += 1
		if not bool(_feel.call("easing")):
			break
		await process_frame
		frame_most = maxi(frame_most, Time.get_ticks_msec() - last)
		last = Time.get_ticks_msec()
	var waited: int = Time.get_ticks_msec() - began
	# Seen only as frames come: the aim a frame after the move, the ease's
	# 75 ms, and the frame that finds it done. A frame over 75 ms (the box at
	# load) draws it there at once.
	_check("a stud along: where a click puts it moved at once (%s to %s), its ghost drawn on "
		% [was, aimed.origin] + "the way in %d frames and there %d ms after the move (frames up to %d ms)"
		% [between, waited, frame_most],
		not aimed.origin.is_equal_approx(was) and (between > 0 or first_ms > 75)
		and ghost.transform.is_equal_approx(aimed) and waited <= 75 + 2 * maxi(frame_most, 17))
	# Put down: its picture presses onto its studs and comes back; the part
	# never moves.
	var seen_down: float = 0.0
	var count: int = _world.brick_count()
	var at_click: Transform3D = _builder.ghost_transform()
	var settles: int = int(_feel.get("settles"))
	var clicks: int = int(_feel.get("clicks"))
	await _click_whole(_screen(Vector3(20, 24, 10)), -1)
	var put: int = int(_main.get("_last_put"))
	var moved: bool = false
	began = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 300:
		var drawn: Variant = _world.drawn_ids().get(put)
		var brick: BrickWorld.Brick = _world.get_brick(put)
		if brick == null or not brick.transform.is_equal_approx(at_click):
			moved = true
		if drawn != null:
			seen_down = maxf(seen_down, at_click.origin.y - (drawn as Transform3D).origin.y)
		await process_frame
	_check("put down: its picture pressed %.2f LDU onto its studs and came back, the part where "
		% seen_down + "its ghost was throughout", _world.brick_count() == count + 1 and not moved
		and seen_down >= 0.3 and seen_down <= 4.0 and _world.drawn_ids().is_empty()
		and int(_feel.get("settles")) == settles + 1)
	_check("no click out of the box (%d played)" % (int(_feel.get("clicks")) - clicks),
		int(_feel.get("clicks")) == clicks)
	# Undo while it settles: off at once, nothing drawn moved.
	await _move(_screen(Vector3(-20, 48, 10)))
	await _frames(6)
	count = _world.brick_count()
	await _click_whole(_screen(Vector3(-20, 48, 10)), -1)
	put = int(_main.get("_last_put"))
	var settling: bool = int(_feel.call("settling")) == put
	_builder.undo()
	_check("Undo while it settles: the part off at once, nothing left drawn moved (settling %s)"
		% settling, settling and _world.get_brick(put) == null and _world.drawn_ids().is_empty()
		and int(_feel.call("settling")) == 0)
	# The click when Settings asks for it.
	ShellPrefs.put("place_sound", true)
	clicks = int(_feel.get("clicks"))
	await _move(_screen(Vector3(-20, 48, 10)))
	await _frames(6)
	await _click_whole(_screen(Vector3(-20, 48, 10)), -1)
	_check("Settings, Click as parts go on: a click as it goes on (%d)"
		% (int(_feel.get("clicks")) - clicks), int(_feel.get("clicks")) == clicks + 1)
	ShellPrefs.put("place_sound", false)
	await _frames(20)
	_check("the base brick is where it was put (%d)" % base, _world.get_brick(base) != null)
	await _finger()


## A finger's ghost leads it (SimpleLayer.lift_points, 56 points over the
## finger): eased, it must still never be drawn under the finger. A finger
## swept up, down and across the baseplate at 1,500 points a second, the
## ghost aimed over it each frame as Simple aims it; the drawn ghost's middle
## on the screen read each frame against the finger.
func _finger() -> void:
	_main.call("clear_model")
	await _frames(10)
	_frame_on(Vector3(0, 0, 0), 320.0)
	await _frames(60)
	await _hold("3001")
	var ghost: MeshInstance3D = _builder.get("_ghost")
	var part: Lbm.PartMesh = _library.mesh_for("3001")
	var lead: float = 56.0
	var size: Vector2 = root.get_visible_rect().size
	var finger: Vector2 = size * Vector2(0.62, 0.6)
	# Up, down, across and back, one stroke after another as a finger goes,
	# each a fifth of a second: on the baseplate in either window.
	var reach: float = minf(size.x * 0.25, 220.0)
	var least: float = INF
	var least_aimed: float = INF
	var frames: int = 0
	for way: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]:
		var began: int = Time.get_ticks_msec()
		var from: Vector2 = finger
		var speed: float = 1500.0
		while Time.get_ticks_msec() - began < int(reach / speed * 1000.0):
			finger = from + way * speed * float(Time.get_ticks_msec() - began) / 1000.0
			var aim: Vector2 = finger + Vector2(0, -lead)
			_builder.update_preview(_camera.ray_origin(aim), _camera.ray_normal(aim))
			await process_frame
			if not ghost.visible:
				continue
			var middle: Vector3 = part.bounds.get_center()
			least = minf(least, finger.y - _screen(ghost.transform * middle).y)
			least_aimed = minf(least_aimed, finger.y - _screen(_builder.ghost_transform() * middle).y)
			frames += 1
	_check("a finger swept at 1,500 points a second: its ghost, eased, drawn over it in every one "
		+ "of %d frames (at least %.0f points over it; where it snaps, %.0f; aimed %d over)"
		% [frames, least, least_aimed, int(lead)], frames > 10 and least > 12.0)


# -- weak joints as it is built -------------------------------------------------------


func _weak() -> void:
	print("View, Weak joints")
	_main.call("clear_model")
	await _frames(10)
	var column: Array = []
	var top: float = 0.0
	for _n: int in 5:
		var id := _put("3005", Vector3(0, top, 0), 71)
		column.append(id)
		top += 24.0
	var plate := _put("3832", Vector3(90, top, 10), 1)
	top += 8.0
	for _n: int in 6:
		_put("3003", Vector3(170, top, 10), 14)
		top += 24.0
	_frame_on(Vector3(80, 80, 10), 520.0)
	var began: int = Time.get_ticks_msec()
	while not _world.weak_ids().has(plate) and Time.get_ticks_msec() - began < 8000:
		await process_frame
	var took: int = Time.get_ticks_msec() - began
	_check("a loaded cantilever on 1x1s: its plate tinted weak as it stands, %d ms after "
		% took + "(%d parts tinted, Stress off)" % _world.weak_ids().size(),
		_world.weak_ids().has(plate) and not _shell.stress.on)
	await _frames(10)
	await _shoot("12_weak_joints")
	_check("the command is in View and on", _shell.run("weak_joints") and _world.weak_ids().is_empty()
		and not bool(_main.call("weak_joints_on")))
	_shell.run("weak_joints")
	began = Time.get_ticks_msec()
	while not _world.weak_ids().has(plate) and Time.get_ticks_msec() - began < 8000:
		await process_frame
	_check("on again: tinted again", _world.weak_ids().has(plate))
	_main.call("use_controls", &"simple")
	await _frames(30)
	_check("in Simple: off out of the box (%d tinted)" % _world.weak_ids().size(),
		_world.weak_ids().is_empty() and not bool(_main.call("weak_joints_on")))
	_main.call("use_controls", &"full")
	await _frames(30)
	_check("back in Full: tinted again", _world.weak_ids().has(plate))


# -- thirty placed, the file's bytes ----------------------------------------------------


## Thirty parts put down by the pointer, as typed_moves, placing and
## wingplace put them (stacked 2x4s and 1x2s, turned by R, a clip plate, a
## Technic brick and a pin), and the model written: its bytes compared
## between the trees by the caller.
func _thirty() -> void:
	print("thirty placed, the file written")
	_frame_on(Vector3(0, 40, 0), 640.0)
	await _frames(90)
	var parts: Array = ["3001", "3004", "3022", "3023", "4085", "3700", "3001", "3010", "2780", "3069b"]
	var placed: int = 0
	for n: int in 30:
		var part: String = parts[n % parts.size()]
		_builder.held_color = [4, 1, 14, 2, 15, 0][n % 6]
		await _hold(part)
		if n % 4 == 3:
			await _key(KEY_R)
		var row: int = n / 6
		var at := Vector3(-120 + (n % 6) * 40, row * 24, -40 + (n % 3) * 40)
		await _move(_screen(at + Vector3(0, 0, 10)))
		await _frames(6)
		var before: int = _world.brick_count()
		await _click_whole(_screen(at + Vector3(0, 0, 10)), 4)
		if _world.brick_count() > before:
			placed += 1
	await _frames(30)
	var ok: bool = _store.save_file(_bytes, "Feel")
	var text: PackedByteArray = FileAccess.get_file_as_bytes(_bytes)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(text)
	print("bytes: %d placed, %d bytes, sha256 %s" % [placed, text.size(), hash.finish().hex_encode()])
	_check("thirty aimed and clicked, %d put down, the model written to %s" % [placed, _bytes],
		ok and placed >= 25 and text.size() > 0)


# -- the 2,000-part set -----------------------------------------------------------------


## 10218-1, Pet Shop (2,032 parts): a 2x4 aimed over it in 120 moves, each
## aim's cost read round Builder.update_preview (the ghost's ease, its lit
## studs and the line in its way are worked out inside it), and every frame's
## time; then View, Weak joints' tint set and its batches written.
func _pet_shop() -> void:
	print("the 2,000-part set")
	var parts: int = _store.open(ProjectSettings.globalize_path("res://vendor/omr/files/10218-1.mpd"))
	for _n: int in 3000:
		if not _world.is_being_laid():
			break
		await process_frame
	await _frames(60)
	_camera.frame(_world.model_bounds())
	await _frames(90)
	await _hold("3001")
	var box: AABB = _world.model_bounds()
	var aims := PackedInt64Array()
	var frames := PackedInt64Array()
	var last: int = Time.get_ticks_usec()
	for n: int in 120:
		var t: float = float(n) / 119.0
		var point := Vector3(lerpf(box.position.x, box.end.x, t), box.end.y,
			box.get_center().z + sin(t * TAU * 3.0) * box.size.z * 0.3)
		var screen: Vector2 = _screen(point)
		var began: int = Time.get_ticks_usec()
		_builder.update_preview(_camera.ray_origin(screen), _camera.ray_normal(screen))
		aims.append(Time.get_ticks_usec() - began)
		await process_frame
		var now: int = Time.get_ticks_usec()
		frames.append(now - last)
		last = now
	var tint_us: int = -1
	if _world.has_method("set_weak"):
		var tints: Dictionary = {}
		var k: int = 0
		for brick: BrickWorld.Brick in _world.bricks():
			k += 1
			if k % 10 == 0:
				tints[brick.id] = Color(1.0, 0.76, 0.22)
		var rebuilt: float = _world.rebuilt_ms
		var began: int = Time.get_ticks_usec()
		_world.call("set_weak", tints)
		var set_us: int = Time.get_ticks_usec() - began
		# Written a slice a frame (BrickWorld.rebuilds_in_slices): the most
		# any one frame wrote, and all of it.
		var most_ms: float = 0.0
		var first: float = rebuilt
		for _n: int in 12:
			await process_frame
			most_ms = maxf(most_ms, _world.rebuilt_ms - rebuilt)
			rebuilt = _world.rebuilt_ms
		tint_us = set_us + int(most_ms * 1000.0)
		print("tint: %d parts tinted, set %d us, its batches written %.1f ms in all, %.1f ms the most in a frame"
			% [tints.size(), set_us, _world.rebuilt_ms - first, most_ms])
	print("big: %d parts; aim us median %d p95 %d max %d; frame us median %d p95 %d max %d; tint us %d"
		% [parts, _median(aims), _pct(aims, 0.95), _pct(aims, 1.0), _median(frames), _pct(frames, 0.95),
		_pct(frames, 1.0), tint_us])
	_check("the Pet Shop open (%d parts) and aimed over 120 times" % parts, parts > 1500)


static func _median(values: PackedInt64Array) -> int:
	return _pct(values, 0.5)


static func _pct(values: PackedInt64Array, share: float) -> int:
	if values.is_empty():
		return 0
	var sorted: PackedInt64Array = values.duplicate()
	sorted.sort()
	return sorted[clampi(int(round(share * (sorted.size() - 1))), 0, sorted.size() - 1)]


# -- pictures -----------------------------------------------------------------------------


## The window as drawn, kept whole, and where [param at] is on it for the
## strip's crop.
func _shoot(name: String, at: Vector3 = Vector3.ZERO) -> void:
	if _pictures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(_pictures)
	image.save_png(_pictures.path_join(name + ".png"))
	var scale: Vector2 = Vector2(image.get_size()) / root.get_visible_rect().size
	_frames_shot.append([name, _screen(at) * scale])


## The aims and the puts side by side, ten across, in one picture, each
## cut round where its part goes.
func _strip() -> void:
	if _pictures.is_empty():
		return
	var cell := Vector2i(260, 200)
	var strip := Image.create(cell.x * 10, cell.y * 2, false, Image.FORMAT_RGBA8)
	for shot_at: Array in _frames_shot:
		var name: String = shot_at[0]
		if not (name.ends_with("_aim") or name.ends_with("_put")):
			continue
		var n: int = name.left(2).to_int()
		var row: int = 0 if name.ends_with("_aim") else 1
		var shot: Image = Image.load_from_file(_pictures.path_join(name + ".png"))
		var size: Vector2i = shot.get_size()
		var crop := Vector2i(mini(size.x, 390), mini(size.y, 300))
		var middle: Vector2 = shot_at[1]
		var from := Vector2i(clampi(int(middle.x) - crop.x / 2, 0, size.x - crop.x),
			clampi(int(middle.y) - crop.y / 2, 0, size.y - crop.y))
		var piece: Image = shot.get_region(Rect2i(from, crop))
		piece.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		piece.convert(Image.FORMAT_RGBA8)
		strip.blit_rect(piece, Rect2i(Vector2i.ZERO, cell), Vector2i(n * cell.x, row * cell.y))
	strip.save_png(_pictures.path_join("strip.png"))
	print("strip: %s" % _pictures.path_join("strip.png"))


# -- helpers ------------------------------------------------------------------------------


## The view framing a box [param across] LDU round [param focus], from where
## it looks now (the front and above), as a person building looks.
func _frame_on(focus: Vector3, across: float) -> void:
	_camera.frame(AABB(focus - Vector3.ONE * across * 0.5, Vector3.ONE * across))


func _put(part_id: String, bottom_middle: Vector3, colour: int) -> int:
	var part: Lbm.PartMesh = _library.mesh_for(part_id)
	var box: AABB = part.bounds
	var middle: Vector3 = box.get_center()
	var at := Transform3D(Basis.IDENTITY, Vector3(roundf(bottom_middle.x - middle.x),
		roundf(bottom_middle.y - box.position.y), roundf(bottom_middle.z - middle.z)))
	var id: int = _world.add_brick(part_id, colour, at)
	_builder.register(id, part_id, at)
	return id


func _hold(part: String) -> void:
	_main.call("_on_part_chosen", part)
	for _n: int in 600:
		if _library.mesh_for(part) != null:
			break
		await process_frame


func _screen(point: Vector3) -> Vector2:
	return _camera.unproject_position(point)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _move(at: Vector2) -> void:
	await _move_quick(at)
	await _frames(3)


## A move, and nothing waited for after it.
func _move_quick(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## A press and a release in whole pixels; [param after] frames waited after,
## or none at all for -1.
func _click_whole(at: Vector2, after: int) -> void:
	var whole: Vector2 = _as_event(at).floor()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = whole
		event.global_position = whole
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if down:
			await process_frame
	if after > 0:
		await _frames(after)
	elif after == 0:
		await process_frame
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _frames(2)
