## Does Best draw a sticker laid flush on a face, wherever its part stands?
##
##   ~/.claude/claude-core/bin/gpu godot --path . --resolution 1280x800 \
##       --script src/dev/sticker_best_probe.gd [-- --pictures=DIR]
##
## stickerbest (2026-12-31): the product look seats every part a hair off
## exact, its own way by its place (PathTracer.seat), and a sticker is a
## part of its own, a film 0.25 LDU thick laid flush on its part's face
## (Stickers), so at some places in a picture its part's face came through
## it and the sticker vanished (vikingfigs' apron at x 280 of a lineup).
##
## A row of red torsos and a row of red 2 x 4 bricks at as many places, each
## with a sticker stuck on its front as a person sticks one (Stickers.face_at,
## then Stickers.stick: the film exactly on the face), and pairs of 1 x 4
## tiles with one sticker across both; every film green. Drawn at Best in the
## product look from the front and the three-quarter view, seated as new
## (1), as played with (2.5) and not at all (0). Every pixel well inside a
## film drawn unseated must be the film's green seated too: the tracer's own
## rays at thousands of pixels, two angles and 24 places. From behind, no
## more of a film may show seated than unseated: never through its part.
## And the same of Best frames averaged (where nothing traces rays), whose
## stage seats each part as the tracer does, played with.
##
## Then the person's case to look at: a picture printed on a sticker, on a
## torso and on a 2 x 4 brick (person.png, and person_quick.png as the
## window draws it). Pictures go to --pictures=DIR (default
## shots/sticker_best/).
##
## Needs a card that traces rays (PathTracer.available()).
## Made stickers go to user://sticker_best_probe_parts/, never the person's.
extends SceneTree

const PROBE_DIR := "user://sticker_best_probe_parts/"
const RED := 4
const GREEN := 2
const SIZE := Vector2i(960, 540)
## How far in from a film's drawn edge a pixel is asked about: the seating
## moves a part up to about half an LDU, a pixel or so here.
const ERODE := 3

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _library: PartLibrary
var _builder: Builder
var _render: StudioRender
var _out: String = "res://shots/sticker_best/"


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

	var films: int = _rows()
	_say("%d stickers stuck on, each on its part's face exactly" % films, films == 24)
	for _n: int in 4:
		await process_frame
	for view: String in ["front", "hero"]:
		var plain: Image = await _draw(view, 0.0)
		if plain == null:
			_say("%s: drew a picture" % view, false)
			continue
		for seating: float in [1.0, 2.5]:
			var seated: Image = await _draw(view, seating)
			if seated == null:
				_say("%s seated %.1f: drew a picture" % [view, seating], false)
				continue
			_compare(plain, seated, "%s_%s" % [view, String.num(seating, 1)])
	var behind_plain: Image = await _draw("back", 0.0)
	var behind_seated: Image = await _draw("back", 2.5)
	if behind_plain != null and behind_seated != null:
		var plain_green: int = _greens(behind_plain).size()
		var seated_green: int = _greens(behind_seated).size()
		_say("from behind, no more film shows seated than not (%d pixels, %d unseated)"
			% [seated_green, plain_green], seated_green <= plain_green + plain_green / 20 + 40)
	# Best frames averaged, where nothing traces rays (a browser, a card
	# without): its stage seats each part as the tracer does (photoreal27).
	var raster_plain: Image = await _draw("front", 0.0, SIZE, 16, false)
	var raster_seated: Image = await _draw("front", 2.5, SIZE, 16, false)
	if raster_plain != null and raster_seated != null:
		_compare(raster_plain, raster_seated, "raster_front_2.5")
	else:
		_say("frames averaged: drew a picture", false)

	await _person()
	_forget(PROBE_DIR)
	if _failures == 0:
		print("\nevery sticker is drawn where it is stuck, seated or not")
	else:
		print("\n%d check%s failed" % [_failures, "" if _failures == 1 else "s"])
	quit(1 if _failures > 0 else 0)


## The rows: torsos, 2 x 4 bricks and pairs of tiles, each at its own place
## (so each is seated its own way), a green film stuck on each. How many
## films went on.
func _rows() -> int:
	_world.clear()
	var torsos: Array = []
	var bricks: Array = []
	var tiles: Array = []
	for i: int in 10:
		var x: float = -270.0 + 60.0 * float(i)
		# A little turned, and off the grid, as figures stand in a scene.
		var turn := Basis(Vector3.UP, deg_to_rad(float((i * 7) % 5 - 2) * 6.0))
		torsos.append(_world.add_brick("973", RED, Transform3D(turn, Vector3(x + 0.3 * i, 40.0, 0.0))))
		bricks.append(_world.add_brick("3001", RED, Transform3D(Basis.IDENTITY,
			Vector3(x - 10.0, 0.0, 20.0 * float(i % 2)))))
	for i: int in 4:
		var x: float = -240.0 + 140.0 * float(i)
		tiles.append(_world.add_brick("2431", RED, Transform3D(Basis.IDENTITY, Vector3(x, -50.0, 40.0))))
		tiles.append(_world.add_brick("2431", RED, Transform3D(Basis.IDENTITY, Vector3(x, -50.0, 60.0))))
	var stuck: int = 0
	var made: Dictionary = {}
	for id: int in torsos + bricks:
		var brick: BrickWorld.Brick = _world.get_brick(id)
		var middle: Vector3 = brick.transform * (_library.mesh_for(brick.part_id).bounds.get_center())
		var front: Vector3 = brick.transform.basis.z.normalized()
		stuck += 1 if _stick(middle + front * 200.0, -front, made) else 0
	for i: int in 4:
		var brick: BrickWorld.Brick = _world.get_brick(tiles[i * 2])
		var top: Vector3 = brick.transform.origin + Vector3(0, 0, 10)
		stuck += 1 if _stick(top + Vector3.UP * 200.0, Vector3.DOWN, made, true) else 0
	return stuck


## A green film stuck where the ray from [param from] meets a face, as the
## app's sticker tool sticks one: the face found by Stickers.face_at, a
## sticker of its size made and stuck through the builder.
func _stick(from: Vector3, way: Vector3, made: Dictionary, span: bool = false) -> bool:
	var face: Stickers.Face = Stickers.face_at(_world, _library, from, way, span)
	if face == null:
		print("  no face met from %s" % from)
		return false
	var size: Vector2 = face.sticker_size()
	var key: String = "%s" % size
	if not made.has(key):
		var clear := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		clear.fill(Color(0, 0, 0, 0))
		var sticker: Dictionary = Stickers.make(_library, clear, size, "probe film %s" % key, false)
		if str(sticker.get("id", "")).is_empty():
			print("  no sticker made: %s" % sticker.get("problem", ""))
			return false
		made[key] = str(sticker["id"])
	return Stickers.stick(_builder, str(made[key]), face, GREEN) != 0


func _draw(view: String, seating: float, size: Vector2i = SIZE, samples: int = 16,
		traced: bool = true) -> Image:
	var settings := RenderSettings.new()
	settings.quality = RenderSettings.Quality.BEST
	settings.look = "product"
	settings.traced = traced
	settings.view = view
	settings.size = size
	settings.samples = samples
	settings.seating = seating
	settings.play = 1.0 if seating > 0.0 else 0.0
	settings.backdrop = Color.WHITE
	var picture: Image = await _render.render(_world, settings)
	if picture != null:
		picture.save_png(_out + "%s%s_%s.png" % ["" if traced else "raster_", view,
			String.num(seating, 1)])
	return picture


static func _green(c: Color) -> bool:
	return c.g > c.r + 0.12 and c.g > c.b + 0.04


## The film's pixels of a picture, as x + y * width.
static func _greens(picture: Image) -> Dictionary:
	var out: Dictionary = {}
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			if _green(picture.get_pixel(x, y)):
				out[x + y * picture.get_width()] = true
	return out


## Every pixel ERODE or more inside a film drawn unseated is the film's
## green seated too; the misses are drawn magenta over the seated picture.
func _compare(plain: Image, seated: Image, name: String) -> void:
	var w: int = plain.get_width()
	var h: int = plain.get_height()
	var greens: Dictionary = _greens(plain)
	var inside: int = 0
	var missed: int = 0
	var marked: Image = seated.duplicate()
	for key: int in greens:
		var x: int = key % w
		var y: int = key / w
		if x < ERODE or y < ERODE or x >= w - ERODE or y >= h - ERODE:
			continue
		var deep: bool = true
		for d: Vector2i in [Vector2i(ERODE, 0), Vector2i(-ERODE, 0), Vector2i(0, ERODE),
				Vector2i(0, -ERODE), Vector2i(ERODE, ERODE), Vector2i(-ERODE, -ERODE),
				Vector2i(ERODE, -ERODE), Vector2i(-ERODE, ERODE)]:
			if not greens.has(x + d.x + (y + d.y) * w):
				deep = false
				break
		if not deep:
			continue
		inside += 1
		if not _green(seated.get_pixel(x, y)):
			missed += 1
			marked.set_pixel(x, y, Color(1, 0, 1))
	marked.save_png(_out + "%s_missed.png" % name)
	_say("%s: the film is drawn at every pixel inside it (%d of %d missed)" % [name, missed, inside],
		inside > 2000 and missed <= inside / 100)


## A person's sticker with a picture on it, on a torso and a 2 x 4 brick,
## drawn seated as new, for a person to look at.
func _person() -> void:
	_world.clear()
	var torso: int = _world.add_brick("973", RED, Transform3D(Basis.IDENTITY, Vector3(-30, 40, 0)))
	var brick: int = _world.add_brick("3001", RED, Transform3D(Basis.IDENTITY, Vector3(40, 16, 0)))
	var art := Image.create(200, 160, false, Image.FORMAT_RGBA8)
	art.fill(Color(1, 1, 1, 1))
	art.fill_rect(Rect2i(10, 10, 180, 60), Color(0.05, 0.25, 0.75, 1))
	art.fill_rect(Rect2i(60, 90, 80, 60), Color(0.95, 0.8, 0.1, 1))
	var made: Dictionary = {}
	for id: int in [torso, brick]:
		var at: BrickWorld.Brick = _world.get_brick(id)
		var middle: Vector3 = at.transform * (_library.mesh_for(at.part_id).bounds.get_center())
		var face: Stickers.Face = Stickers.face_at(_world, _library, middle + Vector3.BACK * 200.0,
			Vector3.FORWARD, false)
		if face == null:
			_say("the person's sticker found its face", false)
			continue
		var key: String = "%s" % face.sticker_size()
		if not made.has(key):
			made[key] = str(Stickers.make(_library, art, face.sticker_size(), "probe art %s" % key,
				false).get("id", ""))
		Stickers.stick(_builder, str(made[key]), face)
	for _n: int in 4:
		await process_frame
	var settings := RenderSettings.new()
	settings.quality = RenderSettings.Quality.BEST
	settings.look = "product"
	settings.view = "front"
	settings.size = Vector2i(1280, 720)
	settings.samples = 64
	settings.backdrop = Color.WHITE
	var picture: Image = await _render.render(_world, settings)
	if picture != null:
		picture.save_png(_out + "person.png")
	settings.quality = RenderSettings.Quality.QUICK
	var quick: Image = await _render.render(_world, settings)
	if quick != null:
		quick.save_png(_out + "person_quick.png")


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
