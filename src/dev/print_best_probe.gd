## Does Best draw a print's picture, as the window does?
##
##   ~/.claude/claude-core/bin/gpu godot --path . --resolution 1280x800 \
##       --script src/dev/print_best_probe.gd [-- --pictures=DIR] [--pt-capture=DIR]
##
## stickerbest (2026-12-31): the tracer read a part's points, normals and
## corners, never where a print's picture lies on them (PartPrints'
## TEXMAP, as texture coordinates), so a person's sticker and every print
## made in the app came out in Best and in the desktop share card as blank
## plastic. It now lays the picture over the plastic as the window does
## (PathTracer._atlas_for, path_tracer.glsl's print_at), and the browser's
## Best with it (page_tracer.js, tools/web/tracer_port.py).
##
## A person's stickers (Stickers.make, then Stickers.stick) on a red torso
## and a red 2 x 4 brick, a red torso printed front (PartPrints.make) and a
## white 2 x 2 tile printed on top, each picture a blue bar over a yellow
## block on white. Drawn by the window (Quick) and by Best, traced, in the
## product look, from the front and from above: every pixel well inside the
## window's blue and its yellow must be blue and yellow in Best too; and the
## share card (CardPhoto) shows the blue on half a percent of it or more.
## Pictures: best_<view>.png, quick_<view>.png and both side by side, in
## --pictures=DIR (default shots/print_best/).
##
## Needs a card that traces rays (PathTracer.available()).
## Made parts go to user://print_best_probe_parts/, never the person's.
extends SceneTree

const PROBE_DIR := "user://print_best_probe_parts/"
const RED := 4
const WHITE := 15
const SIZE := Vector2i(1280, 720)
## How far in from a colour's edge in the window's picture a pixel is asked
## about: Best's product look seats each part up to about half an LDU.
const ERODE := 3
## The pictures' two inks, picked far from the red and white plastic.
const BLUE := Color(0.05, 0.25, 0.75)
const YELLOW := Color(0.95, 0.8, 0.1)

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _library: PartLibrary
var _builder: Builder
var _render: StudioRender
var _out: String = "res://shots/print_best/"


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	CustomParts.dir = PROBE_DIR
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var asked: String = _argument("--pictures")
	if not asked.is_empty():
		_out = asked.trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	_world = _main.get("_world")
	_library = _main.get("_library")
	_builder = _main.get("_builder")
	if _world == null or _library == null or _builder == null or _library.parts.is_empty():
		print("  FAIL  no world or no catalogue")
		quit(1)
		return
	_builder.hide_preview()
	if not PathTracer.available():
		print("  FAIL  this card traces no rays: %s" % PathTracer.why_not())
		quit(1)
		return
	_render = StudioRender.new()
	_render.library = _library
	_render.scenery = (_main.get("_store") as ModelStore).scenery
	_render.eye = _main.get("_camera")
	_render.look = (_main.get_node("WorldEnvironment") as WorldEnvironment).environment
	for light_name: String in ["Sun", "Fill", "Rim"]:
		_render.rig_lights.append(_main.get_node(light_name) as DirectionalLight3D)
	root.add_child(_render)

	_say("four prints made and placed: two stickers, a printed torso, a printed tile", _scene() == 4)
	for _n: int in 4:
		await process_frame
	for view: String in ["front", "top"]:
		var quick: Image = await _draw(view, RenderSettings.Quality.QUICK, 1)
		# --pt-capture=DIR: what the tracer was given, for the browser's tracer
		# to draw the same (tools/web/tracer_bench.mjs page DIR/<view>).
		var capture: String = _argument("--pt-capture")
		PathTracer.capture_to = capture.path_join(view) if not capture.is_empty() else ""
		PathTracer.capture_notes = {}
		var best: Image = await _draw(view, RenderSettings.Quality.BEST, 64)
		PathTracer.capture_to = ""
		if quick == null or best == null:
			_say("%s: drew both pictures" % view, false)
			continue
		quick.save_png(_out + "quick_%s.png" % view)
		best.save_png(_out + "best_%s.png" % view)
		var both := Image.create(SIZE.x * 2 + 8, SIZE.y, false, quick.get_format())
		both.fill(Color.WHITE)
		if best.get_format() != quick.get_format():
			best.convert(quick.get_format())
		both.blit_rect(quick, Rect2i(Vector2i.ZERO, SIZE), Vector2i.ZERO)
		both.blit_rect(best, Rect2i(Vector2i.ZERO, SIZE), Vector2i(SIZE.x + 8, 0))
		both.save_png(_out + "quick_best_%s.png" % view)
		for ink: Color in [BLUE, YELLOW]:
			_compare(quick, best, ink, view)
	# The share card, as the Share panel takes it (CardPhoto: Best traced, in
	# its own look): the prints' blue on it too.
	var card := CardPhoto.new()
	card.world = _world
	card.library = _library
	card.scenery = (_main.get("_store") as ModelStore).scenery
	card.eye = _main.get("_camera")
	card.look = _render.look
	card.rig_lights = _render.rig_lights
	root.add_child(card)
	var photo: Image = await card.take(Vector2i(1200, 630))
	if photo == null:
		_say("the share card drew a picture", false)
	else:
		photo.save_png(_out + "card.png")
		var blue: int = 0
		for y: int in photo.get_height():
			for x: int in photo.get_width():
				if _is(photo.get_pixel(x, y), BLUE):
					blue += 1
		var least: int = photo.get_width() * photo.get_height() / 200
		_say("the share card shows the prints' blue (%d pixels, at least %d)" % [blue, least],
			blue >= least)
	card.queue_free()
	_forget(PROBE_DIR)
	if _failures == 0:
		print("\nBest draws every print's picture as the window does")
	else:
		print("\n%d check%s failed" % [_failures, "" if _failures == 1 else "s"])
	quit(1 if _failures > 0 else 0)


## The four prints, each a blue bar over a yellow block on white. The number
## placed.
func _scene() -> int:
	_world.clear()
	var placed: int = 0
	# A person's stickers, stuck on a torso's front and a 2 x 4's side.
	var torso: int = _world.add_brick("973", RED, Transform3D(Basis.IDENTITY, Vector3(-90, 40, 0)))
	var brick: int = _world.add_brick("3001", RED, Transform3D(Basis.IDENTITY, Vector3(-20, 16, 0)))
	var made: Dictionary = {}
	for id: int in [torso, brick]:
		var at: BrickWorld.Brick = _world.get_brick(id)
		var middle: Vector3 = at.transform * (_library.mesh_for(at.part_id).bounds.get_center())
		var face: Stickers.Face = Stickers.face_at(_world, _library, middle + Vector3.BACK * 200.0,
			Vector3.FORWARD, false)
		if face == null:
			_say("the sticker found its face on %s" % at.part_id, false)
			continue
		var key: String = "%s" % face.sticker_size()
		if not made.has(key):
			made[key] = str(Stickers.make(_library, _art(Vector2i(200, 160)), face.sticker_size(),
				"probe art %s" % key, false).get("id", ""))
		Stickers.stick(_builder, str(made[key]), face)
		placed += 1
	# Prints made in the app: a torso's front and a tile's top.
	var areas: Array[PartPrints.Area] = PartPrints.areas_for(_library, "973")
	if not areas.is_empty() and areas[0].key == "front":
		var shirt: Dictionary = PartPrints.make(_library, "973", areas.slice(0, 1),
			{"front": _art(areas[0].size)}, "Probe Best Shirt", false)
		if (shirt["ids"] as Array).size() == 1:
			_world.add_brick(str(shirt["ids"][0]), RED, Transform3D(Basis.IDENTITY, Vector3(40, 40, 0)))
			placed += 1
	var tile: Array[PartPrints.Area] = PartPrints.areas_for(_library, "3068b")
	if not tile.is_empty() and tile[0].key == "top":
		var sign: Dictionary = PartPrints.make(_library, "3068b", tile.slice(0, 1),
			{"top": _art(tile[0].size)}, "Probe Best Sign", false)
		if (sign["ids"] as Array).size() == 1:
			# Stood up on its edge, its top to the eye: seen from the front and
			# from above alike.
			var up := Basis(Vector3.RIGHT, deg_to_rad(60.0))
			_world.add_brick(str(sign["ids"][0]), WHITE, Transform3D(up, Vector3(110, 30, 0)))
			placed += 1
	return placed


## The picture: white, a blue bar along its top third, a yellow block under.
static func _art(size: Vector2i) -> Image:
	var art := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	art.fill(Color.WHITE)
	art.fill_rect(Rect2i(size.x / 10, size.y / 10, size.x * 8 / 10, size.y * 3 / 10), BLUE)
	art.fill_rect(Rect2i(size.x * 3 / 10, size.y * 55 / 100, size.x * 4 / 10, size.y * 35 / 100), YELLOW)
	return art


func _draw(view: String, quality: RenderSettings.Quality, samples: int) -> Image:
	var settings := RenderSettings.new()
	settings.quality = quality
	settings.look = "product"
	settings.view = view
	settings.size = SIZE
	settings.samples = samples
	settings.backdrop = Color.WHITE
	settings.seating = 0.0
	return await _render.render(_world, settings)


## Every pixel well inside the window's [param ink] must be that ink in Best.
func _compare(quick: Image, best: Image, ink: Color, view: String) -> void:
	var inside: Array[Vector2i] = _inside(quick, ink)
	var kept: int = 0
	for at: Vector2i in inside:
		if _is(best.get_pixelv(at), ink):
			kept += 1
	var name: String = "blue" if ink == BLUE else "yellow"
	_say("%s: Best draws the prints' %s where the window does (%d of %d pixels)"
		% [view, name, kept, inside.size()], inside.size() > 400 and kept >= inside.size() * 9 / 10)


## The pixels of [param picture] that are [param ink], ERODE pixels and more
## from any that are not.
static func _inside(picture: Image, ink: Color) -> Array[Vector2i]:
	var w: int = picture.get_width()
	var h: int = picture.get_height()
	var is_ink := PackedByteArray()
	is_ink.resize(w * h)
	for y: int in h:
		for x: int in w:
			is_ink[y * w + x] = 1 if _is(picture.get_pixel(x, y), ink) else 0
	var out: Array[Vector2i] = []
	for y: int in range(ERODE, h - ERODE):
		for x: int in range(ERODE, w - ERODE):
			var all: bool = true
			for dy: int in range(-ERODE, ERODE + 1):
				for dx: int in range(-ERODE, ERODE + 1):
					if is_ink[(y + dy) * w + x + dx] == 0:
						all = false
						break
				if not all:
					break
			if all:
				out.append(Vector2i(x, y))
	return out


## Whether [param c] reads as [param ink]: blue well over red and green, or
## red and green well over blue, the plastic's red and white neither.
static func _is(c: Color, ink: Color) -> bool:
	if ink == BLUE:
		return c.b > c.r + 0.2 and c.b > c.g + 0.1
	return c.r > c.b + 0.25 and c.g > c.b + 0.2 and c.g > 0.35


func _say(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


static func _forget(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	for name: String in dir.get_files():
		dir.remove(name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func _argument(prefix: String) -> String:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with(prefix + "="):
			return word.substr(prefix.length() + 1)
	return ""
