## The web app's loading wall, drawn by the app's own Best (bootbricks,
## 2026-11-29): our mark built in real parts (web/hero/mark.ldr, the build the
## home's hero and the header's turn show), its parts coming down into place
## step by step, then turning once round, path traced in the Product look on
## nothing, so the page's dark or light shows behind it.
## tools/site/boot_mark.py runs this, then cuts and encodes what it writes
## into web/img/boot/ (src/boot/shell.html plays it as the app loads).
##
##   ~/.claude/claude-core/bin/gpu xvfb-run -a godot --path . --resolution 1280x800 \
##       --script src/dev/boot_mark_probe.gd -- --pictures=DIR [--size=720] [--quality=best]
##
## One render, as File, Render… draws a build video (StudioRender.animate, as
## BuildRender does): DIR/NNNN.png for every frame, and DIR/frames.json saying
## which frame ends each step, how many parts are down at each, and where the
## turn begins. The camera stands where the wall's old mark was seen from,
## above the cut corner and a little to its side, and frames the circle the
## mark sweeps as it turns, so its building and its turn are seen from one
## place and the turn's last frame is its first.
##
## (--pictures, not --out: the app reads --out as "write the model there and quit".)
extends SceneTree

const MODEL := "res://web/hero/mark.ldr"
## Frames a second, and each step's: its parts begin coming down one after
## another over the first SPREAD frames, and each takes LANDING to be down.
const FPS := 24
const SPREAD := 5
const LANDING := 6
## How far above its place a part begins coming down, in LDU: two bricks.
const DROP := 48.0
## One turn round, eased in and out, in frames.
const TURN := 96
## A part not yet arrived: drawn at no size, so it draws nothing and casts
## no shadow (BuildRender.AWAY).
const AWAY := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

var _main: Node
var _ids: Array[int] = []
var _homes: Array[Transform3D] = []
var _starts := PackedInt32Array()
var _step_ends := PackedInt32Array()
var _building: int = 0
var _offset: float = 0.0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var dir: String = _argument("--pictures")
	if dir.is_empty():
		print("  FAIL  --pictures=DIR is needed")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var began: int = Time.get_ticks_msec()
	# None of the parts kept in user://: a script run's user:// is the box's
	# one for every script run (godot-probe-data, ~/.local/bin/godot), whose
	# 7,429 kept parts the app took 773 s to build at start (2026-11-29).
	CustomParts.dir = "user://boot_mark_no_parts/"
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	print("  the app made in %.0f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	for _n: int in 150:
		await process_frame
	print("  the app up in %.0f s" % ((Time.get_ticks_msec() - began) / 1000.0))
	var world: BrickWorld = _main.get("_world")
	var library: PartLibrary = _main.get("_library")
	if world == null or library == null or library.parts.is_empty():
		print("  FAIL  no world or no catalogue")
		quit(1)
		return
	if not _lay(world, library):
		quit(1)
		return

	var render := StudioRender.new()
	render.library = library
	render.scenery = (_main.get("_store") as ModelStore).scenery
	render.eye = _main.get("_camera")
	render.look = (_main.get_node("WorldEnvironment") as WorldEnvironment).environment
	for light_name: String in ["Sun", "Fill", "Rim"]:
		render.rig_lights.append(_main.get_node(light_name) as DirectionalLight3D)
	root.add_child(render)

	var settings := RenderSettings.new()
	settings.quality = {"quick": 0, "good": 1, "best": 2}.get(_argument("--quality"), 2)
	settings.look = "product"
	settings.lighting = "studio"
	settings.transparent = true
	settings.view = "hero"
	settings.fps = FPS
	var side: int = int(_argument("--size")) if not _argument("--size").is_empty() else 720
	settings.size = Vector2i(side, side)

	_offset = _facing(world, library)
	var frames: int = _building + TURN
	# What the parts sweep: the model and the room above it they come down through.
	var reach := AABB()
	for k: int in _ids.size():
		var info: PartLibrary.PartInfo = library.parts.get(world.get_brick(_ids[k]).part_id)
		var box: AABB = _homes[k] * info.bounds
		box = box.merge(AABB(box.position + Vector3(0.0, DROP, 0.0), box.size))
		reach = box if k == 0 else reach.merge(box)
	# --frames=N: only N frames spread over the whole, to look at before the
	# whole is drawn.
	var stride: int = 1
	if not _argument("--frames").is_empty():
		stride = maxi(frames / maxi(int(_argument("--frames")), 1), 1)
		frames = frames / stride
	var started: int = Time.get_ticks_msec()
	var down := PackedInt32Array()
	var done: int = await render.animate(world, settings, frames,
		func(n: int) -> Dictionary: return _poses_at(n * stride),
		func(n: int) -> float: return _turn_at(n * stride), reach,
		func(n: int, image: Image) -> void:
			image.save_png(dir.path_join("%04d.png" % (n * stride)))
			down.append(_down_at(n * stride))
			if n % 12 == 0:
				print("    frame %d of %d, %.0f s" % [n + 1, frames, (Time.get_ticks_msec() - started) / 1000.0]))
	var said := {"fps": FPS, "frames": done, "size": [side, side], "parts": _ids.size(),
		"steps": _step_ends, "turn_from": _building, "turn": TURN, "down": down,
		"quality": settings.quality, "look": settings.look, "seconds": (Time.get_ticks_msec() - started) / 1000.0}
	var file := FileAccess.open(dir.path_join("frames.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(said, "  "))
	file.close()
	print("  %s  %d of %d frames of %dx%d in %.0f s to %s" % ["ok  " if done == frames else "FAIL",
		done, frames, side, side, (Time.get_ticks_msec() - started) / 1000.0, dir])
	quit(0 if done == frames else 1)


## The mark's parts into the world, as it stands built, and each one's frame to
## begin coming down: its steps in order, and in a step the parts furthest from
## the camera first, so each lands in front of those down before it.
func _lay(world: BrickWorld, library: PartLibrary) -> bool:
	_main.call("clear_model")
	var ldr: LdrModel = LdrModel.load_file(MODEL)
	if ldr == null:
		print("  FAIL  %s cannot be read" % MODEL)
		return false
	var pieces: Array = []
	var lowest: float = INF
	for piece: LdrModel.Placement in ldr.flatten(library.parts):
		var id: String = library.resolve(piece.part_id.to_lower().trim_suffix(".dat"))
		var info: PartLibrary.PartInfo = library.parts.get(id)
		if info == null:
			print("  FAIL  %s is not in the catalogue" % piece.part_id)
			return false
		pieces.append([id, piece.color_code, piece.transform, piece.step])
		lowest = minf(lowest, (piece.transform * info.bounds).position.y)
	print("  %d parts read from %s" % [pieces.size(), MODEL])
	var lift := Vector3(0.0, ModelStore._lift_from(lowest, true), 0.0)
	var placed: Array = []
	for piece: Array in pieces:
		var at := Transform3D((piece[2] as Transform3D).basis, (piece[2] as Transform3D).origin + lift)
		var brick_id: int = world.add_brick(str(piece[0]), int(piece[1]), at)
		if brick_id == 0:
			print("  FAIL  %s would not go in" % piece[0])
			return false
		placed.append([int(piece[3]), brick_id, at])
	print("  %d parts in the world" % placed.size())
	# The cut faces the camera (_facing): along it is towards the camera.
	var toward: Vector3 = _cut_way(world, library)
	placed.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) < int(b[0])
		return (a[2] as Transform3D).origin.dot(toward) < (b[2] as Transform3D).origin.dot(toward))
	var step: int = -1
	var in_step: Array = []
	var at_frame: int = 0
	for k: int in placed.size():
		if int(placed[k][0]) != step:
			if not in_step.is_empty():
				at_frame = _schedule(in_step, at_frame)
			step = int(placed[k][0])
			in_step = []
		in_step.append(placed[k])
	at_frame = _schedule(in_step, at_frame)
	_building = at_frame
	print("  %d parts in %d steps, %d frames of building, %d of the turn" % [_ids.size(),
		_step_ends.size(), _building, TURN])
	return true


## One step's parts: each begins coming down a little after the one before,
## all of them down by the step's end. Returns the frame the next step begins.
func _schedule(parts: Array, from: int) -> int:
	for k: int in parts.size():
		_ids.append(int(parts[k][1]))
		_homes.append(parts[k][2])
		_starts.append(from + roundi(float(SPREAD) * float(k) / float(maxi(parts.size() - 1, 1))))
	# The frame the last part is home in is the step's last: the frame held
	# between steps has nothing in the air.
	var end: int = from + SPREAD + LANDING + 1
	_step_ends.append(end)
	return end


## Which way (across the ground) the mark's cut corner opens from its middle:
## the top quarter its parts leave empty.
func _cut_way(world: BrickWorld, library: PartLibrary) -> Vector3:
	var box := AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in world.bricks():
		var each: AABB = brick.transform * (library.parts.get(brick.part_id) as PartLibrary.PartInfo).bounds
		box = each if first else box.merge(each)
		first = false
	var middle: Vector3 = box.get_center()
	var high: float = box.position.y + box.size.y * 0.75
	var counts: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		var at: Vector3 = brick.transform.origin
		if at.y < high:
			continue
		var quarter := Vector2i(1 if at.x > middle.x else -1, 1 if at.z > middle.z else -1)
		counts[quarter] = int(counts.get(quarter, 0)) + 1
	var emptiest := Vector2i(1, 1)
	for quarter: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		if int(counts.get(quarter, 0)) < int(counts.get(emptiest, 0)):
			emptiest = quarter
	return Vector3(float(emptiest.x), 0.0, float(emptiest.y)).normalized()


## How far round (in turns) the mark stands so its cut corner faces the camera
## (the "hero" view's way, across the ground).
func _facing(world: BrickWorld, library: PartLibrary) -> float:
	var cut: Vector3 = _cut_way(world, library)
	var eye: Vector3 = Vector3(StudioRender.VIEWS["hero"][1])
	return (atan2(eye.x, eye.z) - atan2(cut.x, cut.z)) / TAU


func _poses_at(n: int) -> Dictionary:
	var out: Dictionary = {}
	for k: int in _ids.size():
		var t: float = clampf(float(n - _starts[k]) / float(LANDING), 0.0, 1.0)
		if n < _starts[k]:
			out[_ids[k]] = Transform3D(AWAY, _homes[k].origin)
		else:
			var left: float = pow(1.0 - t, 3.0)
			out[_ids[k]] = Transform3D(_homes[k].basis, _homes[k].origin + Vector3(0.0, DROP * left, 0.0))
	return out


func _turn_at(n: int) -> float:
	if n < _building:
		return _offset
	var t: float = float(n - _building) / float(TURN)
	return _offset + t * t * (3.0 - 2.0 * t)


func _down_at(n: int) -> int:
	var down: int = 0
	for k: int in _ids.size():
		if n >= _starts[k] + LANDING:
			down += 1
	return down


static func _argument(prefix: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix + "="):
			return argument.substr(prefix.length() + 1)
	return ""
