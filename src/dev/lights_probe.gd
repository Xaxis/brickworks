## Lights in the scene and colours that glow (APP_UX5 #7, lights).
##
##   ~/.claude/claude-core/bin/gpu godot --path . --resolution 1400x900 \
##       --script src/dev/lights_probe.gd
##
## As a person lights the sample car: File, Render…, Lights in the model's
## Spot, its strength dragged, the Dark light chosen; the model keeps the
## light over every way it is written (saved where it was opened from,
## saved anew, Save as, the autosave, after a step edit) and it is back
## when the model is opened again, where it was over the car; Build
## together's words for it carried whole to another side and back, word for
## word, and words that are no lights changing nothing; a tool that only
## looks writes nothing; nothing changes on a model shared to look at.
## light_model over MCP lists, puts in, changes and takes out, in the file's
## coordinates.
##
## The bar: a spot over the car, drawn without it and with it, rasterised
## (Quick) and path traced (Best, where the card traces rays): every pixel
## whose surface is outside the spot's cone wherever along its ray it can be
## (the car's box and the floor, a pixel and more round it), 0 px changed;
## the lit side, the floor beside the car under it, brighter by a set
## amount ([constant BRIGHTER] of its light, and [constant LEVELS] levels);
## the two drawings' rises the same light within [constant SAME_LIGHT]. A 1 x 1 brick in Trans Neon Green on a
## white plate in the Dark light lights the plate round it ([constant
## GLOW_TIMES] as light as with a 1 x 1 in Trans Green, and green), both ways.
##
##   -- --keep=DIR    leaves the files it saved in DIR, with how many parts each has
##   -- --older=DIR   opens the files left there, to be run by an older
##                    Brickworks, which knows nothing of lights: each opens
##                    whole, and its light lines are as they were
##   -- --no-trace    the path-traced half left out (a second window size)
##   -- --review      only what the reviews found, nothing drawn: the file's
##                    lines through opens, edits and saves
##   -- --means=FILE  under Forward+ the Dark light's means under the model's
##                    suns written there; under Compatibility (the web's,
##                    on the card through zink: PROBE_COMPAT=1 tools/probe.sh
##                    lights -- --no-trace --means=FILE) read back and
##                    matched, each within 15%
##
## And what an independent review found (lreview, 2026-11-07): lines it
## cannot read carried word for word and said at the open; a sub-model's
## lights and views its own; a value rounded as a file keeps it before it is
## checked; at most four suns; light_model's words of the wrong kind answered
## in words; Render never changing a light it does not show; the designer's
## gate by the call; a file of 200,000 light lines that are no lights opened
## within [constant JUNK_SLOWER] of one of any other meta command, and saved
## within [constant JUNK_SAVE] of one of 200,000 comments as long as its
## lines. Its second review
## (N1, t11, t12, t18, t19): a cleared model's unread lines never in the next
## model's file; a CRLF file's last light line saved with no lone CR; the
## app's own MPD keeping its sub-model's light; a light put in a model with a
## comment before its 0 FILE inside its section; 0 FILE lines with a tab read
## as LdrModel reads them. And on this renderer, the car under 0 to 4 suns
## each adding light, and 8 bulbs over a grid of neon and of white bricks in
## the dark keeping the neon grid's mean and far floor within 10% of no bulbs
## (on Compatibility too, and there within 10% of Forward+). Its third
## (lreview3's F1-F3, lightpaths): a sub-model's light and view in its own
## section through a rename (the app's own file and someone else's), a Make
## round it and its outer sub-model taken apart, each undone and redone; and
## a model whose sub-model holds its lamp's very line, written whole, keeping
## its lamp.
##
## Leaves shots/lights/: Render with the spot, studio and dark; the spot's
## pictures and their maps (green changed inside, red changed outside, grey
## not certain); the glowing brick's pictures; each name ending in the size.
extends SceneTree

const OUT := "res://shots/lights/"
const META := "0 !BRICKWORKS LIGHT "
## The floor the spot lights beside the car: at least this much more light
## on it, and this many more levels of 255.
const BRIGHTER := 0.15
const LEVELS := 10.0
## The rasterised and the path traced rise, each a share of the floor's light
## without the spot: within this of each other.
const SAME_LIGHT := 0.35
## The plate round the glowing brick against one round a brick that does not.
const GLOW_TIMES := 3.0
const SIZE := Vector2i(960, 540)

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _store: ModelStore
var _shell: Node
var _camera: Camera3D
var _library: PartLibrary
var _size: String = ""
var _lights: GDScript
var _tools: AppTools
var _render: StudioRender
## file name -> parts, for --keep.
var _kept: Dictionary = {}
## The cone's map of each shot the spot was drawn from (_cone_map).
var _maps: Dictionary = {}


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 90:
		await process_frame
	var playback: Node = _main.get("_playback")
	if playback != null:
		playback.call("stop")
	_world = _main.get("_world")
	_store = _main.get("_store")
	_shell = _main.get("_shell")
	_camera = _main.get("_camera")
	_library = _main.get("_library")
	var window := Vector2i(DisplayServer.window_get_size())
	_size = "%dx%d" % [window.x, window.y]
	print("  renderer: %s on %s (%s)" % [RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name(), _size])

	var older: String = _argument("--older")
	if not older.is_empty():
		await _opened_by_an_older_one(older)
		_finish("lights: an older Brickworks opens each file whole, its light lines as they were")
		return
	if not ResourceLoader.exists("res://src/assembly/scene_lights.gd") \
			or not "scene_lights" in _world:
		_check("Render › Lights in the model places a light the model keeps", false)
		print("\nlights: no light can be placed in the model here")
		quit(1)
		return
	_lights = load("res://src/assembly/scene_lights.gd")
	_tools = AppTools.new()
	_tools.app = _main
	_tools.assistant = _main.get("_assistant")
	if OS.get_cmdline_user_args().has("--review"):
		await _review()
		_finish("lights: what the reviews found, and nothing drawn (--review)")
		return
	await _in_render()
	await _kept_everywhere()
	await _sessions()
	await _review()
	_render = StudioRender.new()
	_render.library = _library
	_render.scenery = _store.scenery
	_render.eye = _camera
	_render.look = (_main.get_node("WorldEnvironment") as WorldEnvironment).environment
	for light_name: String in ["Sun", "Fill", "Rim"]:
		_render.rig_lights.append(_main.get_node(light_name) as DirectionalLight3D)
	root.add_child(_render)
	var traced: bool = not OS.get_cmdline_user_args().has("--no-trace") and PathTracer.available()
	if not traced:
		print("  path traced: %s" % ("left out (--no-trace)" if OS.get_cmdline_user_args().has(
			"--no-trace") else "not here: " + PathTracer.why_not()))
	await _spot(traced)
	await _glow(traced)
	await _measures(traced)
	var keep: String = _argument("--keep")
	if not keep.is_empty():
		_leave_in(keep)
	_finish("lights: a spot over the car lights only inside its cone, rasterised%s; a neon "
		% (" and path traced" if traced else "") + "1 x 1 lights the plate round it in the "
		+ "dark; the light kept over every save and back after an open, and over MCP (%s)" % _size)


func _finish(passed: String) -> void:
	print("")
	if _failures == 0:
		print(passed)
	else:
		print("lights: %d FAILED (%s)" % [_failures, _size])
	quit(1 if _failures > 0 else 0)


# -- Render's Lights in the model, as a person uses it ---------------------------


func _in_render() -> void:
	print("  Render, Lights in the model: a spot over the car (%s)" % _size)
	var placed: int = int(_main.call("_open", "res://models/car.ldr"))
	await _settled()
	_check("the sample car opens (%d parts)" % placed, placed > 50 and _parts() == placed)
	_check("it keeps no lights of its own", _scene().is_empty())
	_shell.call("run", "render")
	await _frames(6)
	var dialog: Node = _main.get("_render")
	var controls: Dictionary = dialog.call("controls_by_name")
	var add: Button = controls.get("render_lamp_add_spot")
	_check("Render has Lights in the model, with Add Spot, Bulb, Sun and Light panel",
		add != null and controls.get("render_lamp_add_point") != null
		and controls.get("render_lamp_add_directional") != null
		and controls.get("render_lamp_add_area") != null)
	if add == null:
		return
	await _drafted(dialog)
	await _shoot("render_none")
	add.pressed.emit()
	await _frames(3)
	var lights: Array = _scene()
	var box: AABB = _world.model_bounds()
	var light: Dictionary = lights[0] if lights.size() == 1 else {}
	var at: Vector3 = _at(light) if not light.is_empty() else Vector3.ZERO
	_check("Spot puts one spot over the car, shining down: at %s, the model's middle %s, its "
		% [at, box.get_center()] + "top %.0f" % box.end.y, lights.size() == 1
		and str(light.get("kind", "")) == "spot"
		and Vector2(at.x, at.z).distance_to(Vector2(box.get_center().x, box.get_center().z)) < 1.0
		and at.y > box.end.y + 50.0 and _aim(light).dot(Vector3.DOWN) > 0.999)
	var cone: float = float(light.get("cone", 0.0))
	_check("its cone just takes the car in: %.0f°" % cone, cone >= 15.0 and cone <= 90.0)
	var which: OptionButton = controls.get("render_lamp")
	_check("Which lists it: %s" % (which.get_item_text(0) if which != null and which.item_count > 0
		else "nothing"), which != null and which.item_count == 1
		and which.get_item_text(0) == "1. %s" % tr("Spot"))
	var strength: HSlider = controls.get("render_lamp_strength")
	strength.value = 2.5
	await _frames(2)
	_check("Strength dragged to 2.5: the light's %s" % _scene()[0].get("strength"),
		absf(float(_scene()[0].get("strength", 0.0)) - 2.5) < 0.01)
	_check("the change is work not saved", _store.has_unsaved_work())
	# The Dark light, as Light's list chooses it.
	var listed: OptionButton = controls.get("render_light")
	var dark: int = -1
	for n: int in listed.item_count:
		if str(listed.get_item_metadata(n)) == "dark":
			dark = n
	_check("Light offers Dark: “%s”" % (listed.get_item_text(dark) if dark >= 0 else ""), dark >= 0)
	if dark >= 0:
		listed.select(dark)
		listed.item_selected.emit(dark)
		await _drafted(dialog)
		_check("Render draws in the Dark light", str(dialog.get("settings").get("lighting")) == "dark")
		await _shoot("render_dark")
		listed.select(0)
		listed.item_selected.emit(0)
	await _drafted(dialog)
	await _shoot("render_studio")
	(controls["render_close"] as Button).pressed.emit()
	await _frames(3)


## Until the draft asked for is drawn and shown: Render asks for it a moment
## after a choice (RenderDialog._ask_preview) and draws it when nothing else
## is drawing. (Waiting until the renderer was idle, at 1280 x 720 the shot
## came before the draft was begun, and showed the one before.)
func _drafted(dialog: Node) -> void:
	for _n: int in 1800:
		await process_frame
		if int(dialog.get("_preview_due")) < 0 and str(dialog.get("_working")).is_empty():
			break
	await _frames(10)


# -- kept with the model: every way it is written -------------------------------


func _kept_everywhere() -> void:
	print("  the light kept over every save, and back after an open")
	var middle: Vector3 = _world.model_bounds().get_center()
	var wanted: Array = _in_file()
	var offset: Vector3 = _at(_scene()[0]) - middle
	# Saved where it was opened from: the car's own file written back.
	var path: String = ModelStore.SAVE_DIR + "lights_car.ldr"
	var saved: bool = bool(_main.call("save_model", path))
	_check("saved: %s" % _said_lines(path), saved and _same(_read(path), wanted))
	_check("saved, nothing is left unsaved", not _store.has_unsaved_work())
	# The autosave. A probe's store keeps none unless it asks (main), in
	# its own data folder.
	_scene_set([_lights.call("typed", _with(_scene()[0], {"colour": "#ffd27f"}))])
	_store.keeps = true
	_store.touch()
	wanted = _in_file()
	var auto: String = str(_store.call("write_now"))
	_store.keeps = false
	_check("the autosave: %s" % _said_lines(auto), not auto.is_empty()
		and _same(_read(auto), wanted))
	# A step edit, and saved again.
	var first: int = -1
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			first = brick.id
			break
	var stepped: String = str(await _tools.run("edit_steps", {"op": "next", "bricks": [first]}))
	await _frames(3)
	saved = bool(_main.call("save_model", path))
	_check("a step edit (%s), saved again: %s" % [stepped.left(60), _said_lines(path)],
		saved and _same(_read(path), wanted))
	_kept["lights_car.ldr"] = _parts()
	# Closed, and opened again.
	_main.call("clear_model")
	await _settled()
	_check("closed: nothing on the baseplate, no lights", _parts() == 0 and _scene().is_empty())
	_main.call("_open", path)
	await _settled()
	var back: Array = _scene()
	var moved: Vector3 = (_at(back[0]) - _world.model_bounds().get_center()) if back.size() == 1 \
		else Vector3.INF
	_check("opened again: %d parts, %d light, %.3f LDU from where it was over the car" % [_parts(),
		back.size(), moved.distance_to(offset)], _parts() == int(_kept["lights_car.ldr"])
		and back.size() == 1 and moved.distance_to(offset) < 0.01 and _same(_in_file(), wanted))
	_check("opened, nothing is left unsaved", not _store.has_unsaved_work())

	# A tool that only looks writes nothing.
	var before: PackedByteArray = FileAccess.get_file_as_bytes(path)
	for tool: Array in [["light_model", {}], ["look_at_model", {}], ["in_view", {}]]:
		await _main.get("_assistant").use_tool(str(tool[0]), tool[1] as Dictionary)
	await _frames(200)
	_check("light_model, look_at_model and in_view change nothing: the file as it was, "
		+ "nothing unsaved", FileAccess.get_file_as_bytes(path) == before
		and not _store.has_unsaved_work())

	# A model made here, written whole rather than into a file it came from.
	_main.call("clear_model")
	await _settled()
	for n: int in 3:
		_world.add_brick("3001", 4, Transform3D(Basis.IDENTITY, Vector3(n * 80.0, 24.0, 0.0)))
	_store.touch()
	await _frames(3)
	var put: String = str(await _tools.run("light_model", {"op": "add", "kind": "point"}))
	_check("light_model puts a bulb in a model made here: %s" % put.get_slice("\n", 0),
		_scene().size() == 1 and str(_scene()[0]["kind"]) == "point")
	wanted = _in_file()
	var made: String = ModelStore.SAVE_DIR + "lights_made.ldr"
	saved = bool(_main.call("save_model", made))
	_check("saved: %s" % _said_lines(made), saved and _same(_read(made), wanted))
	var named: String = "lights save as"
	var as_saved: bool = bool(_store.call("save_as", named))
	var as_path: String = str(_store.call("saved_path", named))
	_check("Save as: %s" % _said_lines(as_path), as_saved and _same(_read(as_path), wanted))
	_kept["lights_made.ldr"] = _parts()
	_main.call("clear_model")
	await _settled()
	_main.call("_open", made)
	await _settled()
	_check("opened again: %d parts, its bulb where it was" % _parts(), _parts() == 3
		and _same(_in_file(), wanted))

	# Build together: this side's words for the lights, put on another side.
	var together: Node = _main.get("_together")
	if together == null:
		_check("Build together is there to carry them", false)
		return
	var words: String = str((together.call("_meta_now") as Dictionary).get("~lights", ""))
	_scene_set([])
	together.call("_put_meta", "~lights", words)
	var again: String = str((together.call("_meta_now") as Dictionary).get("~lights", ""))
	_check("Build together carries them whole, word for word back (%d characters)" % words.length(),
		not words.is_empty() and _same(_in_file(), wanted) and again == words)
	together.call("_put_meta", "~lights", "{\"kind\": \"spot\"}")
	together.call("_put_meta", "~lights", "[{\"kind\": \"laser\", \"at\": [0, 0, 0]}]")
	_check("words that are no lights: a list of none leaves none, no list changes nothing",
		_scene().is_empty())
	together.call("_put_meta", "~lights", words)
	together.call("_put_meta", "~lights", "not a list")
	_check("...and words that are no list leave the lights as they were", _same(_in_file(), wanted))


# -- over MCP -----------------------------------------------------------------------


func _sessions() -> void:
	print("  light_model over MCP")
	var listed: String = str(await _tools.run("light_model", {}))
	_check("with no op it lists them: %s" % listed.get_slice("\n", 1).left(110),
		listed.contains("1. bulb (point)"))
	var ids: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and ids.size() < 1:
			ids.append(brick.id)
	var said: String = str(await _tools.run("light_model", {"op": "add", "kind": "spot",
		"over": ids, "colour": "#80c0ff"}))
	var lights: Array = _in_file()
	var box: AABB = _main.call("_box_of", _world.get_brick(int(ids[0])))
	var spot_at: Vector3 = _at(_scene()[1]) if _scene().size() == 2 else Vector3.ZERO
	_check("op add, a spot over part %d: %s" % [int(ids[0]), said.get_slice("\n", 0)],
		lights.size() == 2 and str(lights[1]["kind"]) == "spot" and str(lights[1]["colour"]) == "#80c0ff"
		and Vector2(spot_at.x, spot_at.z).distance_to(Vector2(box.get_center().x,
			box.get_center().z)) < 1.0 and spot_at.y > box.end.y)
	said = str(await _tools.run("light_model", {"op": "change", "number": 2, "strength": 3,
		"at": [0, -400, 0], "aim": [0, 1, 0], "cone": 30}))
	lights = _in_file()
	_check("op change: strength 3 at [0, -400, 0] in the file's coordinates, shining down: %s"
		% str(lights[1] if lights.size() > 1 else {}), lights.size() == 2
		and is_equal_approx(float(lights[1]["strength"]), 3.0)
		and _at(lights[1]).distance_to(Vector3(0, -400, 0)) < 0.01
		and _aim(lights[1]).distance_to(Vector3(0, 1, 0)) < 0.0001
		and _aim(_scene()[1]).dot(Vector3.DOWN) > 0.9999)
	var wrong: String = str(await _tools.run("light_model", {"op": "add", "kind": "laser"}))
	var far: String = str(await _tools.run("light_model", {"op": "remove", "number": 9}))
	var bad: String = str(await _tools.run("light_model", {"op": "change", "number": 1,
		"strength": -2}))
	_check("refused, nothing changed: %s / %s / %s" % [wrong.left(50), far.left(50), bad.left(40)],
		wrong.begins_with("kind is") and far.begins_with("number is") and bad.begins_with("That is no light")
		and _in_file().size() == 2)
	said = str(await _tools.run("light_model", {"op": "remove", "number": 2}))
	_check("op remove takes light 2 out: %s" % said.get_slice("\n", 0), _in_file().size() == 1)
	# A model shared to look at: listed, never changed, here or in Render.
	_shell.set("read_only", true)
	var refused: String = _tools.refusal("light_model", {"op": "add"})
	var looked: String = _tools.refusal("light_model", {})
	_shell.call("run", "render")
	await _frames(6)
	var dialog: Node = _main.get("_render")
	var controls: Dictionary = dialog.call("controls_by_name")
	dialog.call("open")
	await _frames(3)
	_check("on a model shared to look at, op add is refused and the list is not, and Render's "
		+ "lights cannot be changed", not refused.is_empty() and looked.is_empty()
		and (controls["render_lamp_add_spot"] as Button).disabled
		and (controls["render_lamp_remove"] as Button).disabled)
	await _drafted(dialog)
	await _shoot("render_shared")
	_shell.set("read_only", false)
	(controls["render_close"] as Button).pressed.emit()
	await _frames(3)


# -- the bar: a spot over the car -----------------------------------------------------


func _spot(traced: bool) -> void:
	print("  a spot over the car: inside its cone brighter, outside it nothing changed")
	_main.call("clear_model")
	await _settled()
	_main.call("_open", "res://models/car.ldr")
	await _settled()
	(_main.get("_builder") as Builder).hide_preview()
	var box: AABB = _world.model_bounds()
	var spot: Dictionary = _lights.call("made", "spot", box, Vector3(-0.5, -0.6, -0.6))
	print("    the spot: %s" % JSON.stringify(spot))
	var settings := RenderSettings.new()
	settings.quality = RenderSettings.Quality.QUICK
	settings.size = SIZE
	settings.view = "hero"
	# On grey, where a floor lit more can show it: white is drawn near the
	# top of what a picture holds.
	settings.use_backdrop("grey")
	var quick: Array = await _with_and_without(spot, settings, "quick")
	var raster_rise: float = -1.0
	if not quick.is_empty():
		raster_rise = _judged(quick, spot, box, "rasterised (Quick)")
	if not traced:
		return
	var best: RenderSettings = settings.copy()
	best.quality = RenderSettings.Quality.BEST
	best.samples = 64
	best.seed = 1
	best.traced = true
	var both: Array = await _with_and_without(spot, best, "traced")
	if both.is_empty():
		return
	_check("Best is path traced", _render.traced_last())
	var traced_rise: float = _judged(both, spot, box, "path traced (Best, 64 samples)")
	_check("the same light both ways: the floor %.0f%% lighter rasterised, %.0f%% path traced"
		% [raster_rise * 100.0, traced_rise * 100.0], raster_rise > 0.0 and traced_rise > 0.0
		and absf(traced_rise - raster_rise) <= SAME_LIGHT * maxf(raster_rise, traced_rise))


## Drawn without the spot and with it: [without, with, the shot], or [].
func _with_and_without(spot: Dictionary, settings: RenderSettings, named: String) -> Array:
	# Each drawn once first, so neither is the first drawing of its set
	# (what the card builds for a new set of lights is built by then; the
	# tracer's first picture of a set came out a little apart from its
	# second, 573 px in all).
	_scene_set([spot])
	await _render.render(_world, settings)
	_scene_set([])
	var before: Image = await _render.render(_world, settings)
	var without: Image = await _render.render(_world, settings)
	_scene_set([spot])
	var with: Image = await _render.render(_world, settings)
	var shot: StudioRender.Shot = _render.last_shot
	_scene_set([])
	if before == null or without == null or with == null:
		_check("the car is drawn %s" % named, false)
		return []
	without.save_png(OUT + "spot_%s_off_%s.png" % [named, _size])
	with.save_png(OUT + "spot_%s_on_%s.png" % [named, _size])
	# What the renderer changes by itself, drawing the same twice: said, so
	# a pixel changed outside the cone can be told from it. (Rasterised, a
	# shadow's soft edge came out a level apart now and then, 3,250 px of
	# the car's own shadow, 2026-11-06.)
	before.convert(Image.FORMAT_RGB8)
	without.convert(Image.FORMAT_RGB8)
	var own: int = 0
	var a: PackedByteArray = before.get_data()
	var b: PackedByteArray = without.get_data()
	for n: int in a.size() / 3:
		if a[n * 3] != b[n * 3] or a[n * 3 + 1] != b[n * 3 + 1] or a[n * 3 + 2] != b[n * 3 + 2]:
			own += 1
	print("    %s: the same drawn twice without it, %d px apart" % [named, own])
	return [without, with, shot, named]


## The bar's two measures of one drawing; the floor's rise, a share of its light.
func _judged(drawn: Array, spot: Dictionary, box: AABB, words: String) -> float:
	var without: Image = drawn[0]
	var with: Image = drawn[1]
	var shot: StudioRender.Shot = drawn[2]
	without.convert(Image.FORMAT_RGB8)
	with.convert(Image.FORMAT_RGB8)
	var size: Vector2i = with.get_size()
	var key: String = "%s %s %s %s" % [shot.origin, shot.basis, shot.fov, size]
	if not _maps.has(key):
		_maps[key] = _cone_map(shot, size, spot, box.position.y - 1.0, box.end.y + 1.0)
	var where: PackedByteArray = _maps[key]
	var a: PackedByteArray = without.get_data()
	var b: PackedByteArray = with.get_data()
	var outside: int = 0
	var outside_changed: int = 0
	var outside_most: int = 0
	var outside_sum: int = 0
	var changed: int = 0
	var unsure: int = 0
	var map := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	for y: int in size.y:
		for x: int in size.x:
			var at: int = (y * size.x + x) * 3
			var differs: bool = a[at] != b[at] or a[at + 1] != b[at + 1] or a[at + 2] != b[at + 2]
			var place: int = where[y * size.x + x]
			var grey: float = (a[at] + a[at + 1] + a[at + 2]) / 765.0 * 0.5
			var shown := Color(grey, grey, grey)
			if place == 0:
				outside += 1
				if differs:
					outside_changed += 1
					shown = Color(1, 0, 0)
					for c: int in 3:
						outside_most = maxi(outside_most, absi(b[at + c] - a[at + c]))
						outside_sum += b[at + c] - a[at + c]
			else:
				if place == 2:
					unsure += 1
					shown = Color(grey + 0.25, grey + 0.25, grey + 0.25)
				if differs:
					changed += 1
					shown = Color(0.1, 0.9, 0.2)
			map.set_pixel(x, y, shown)
	map.save_png(OUT + "spot_%s_map_%s.png" % [drawn[3], _size])
	# At least a fifth of the picture surely outside the cone, to judge by.
	# Forward+ draws a light that does not reach a pixel as no change at
	# all. Compatibility draws a shadowed light in passes of its own, and
	# that rounds: outside the cone 92,700 px came out one level apart, more
	# of them darker than lighter (the mean -0.135 of a level; 2026-11-07,
	# zink). So there the bar is no more than a level, and no light added
	# on the whole.
	var mean: float = outside_sum / maxf(1.0, outside * 3.0)
	var fine: bool = outside_changed == 0
	if not StudioRender.full_renderer():
		fine = outside_most <= 1 and mean < 0.05
	_check("%s: outside the cone %d of %d px changed (%.0f%% of the picture; %d px not certain, "
		% [words, outside_changed, outside, 100.0 * outside / float(size.x * size.y), unsure]
		+ "left out), by %d level%s at most, %+.3f on the mean"
		% [outside_most, "" if outside_most == 1 else "s", mean],
		outside > size.x * size.y / 5 and fine)
	# The lit side: the floor beside the car, inside the cone and out of
	# the car's shadow, seen from the camera's side of the car. (The car's
	# roof is black, and much of its bonnet is under the windscreen.)
	var points: Array[Vector3] = _lit_floor(shot, size, spot, box)
	var off := Color(0, 0, 0)
	var on := Color(0, 0, 0)
	for point: Vector3 in points:
		var at: Vector2 = _project(shot, point, size)
		off += _patch(without, at) / float(points.size())
		on += _patch(with, at) / float(points.size())
	var light_off: float = _linear(off)
	var light_on: float = _linear(on)
	var rise: float = (light_on - light_off) / maxf(light_off, 0.001)
	var levels: float = (on.get_luminance() - off.get_luminance()) * 255.0
	_check("%s: the floor it lights beside the car (%d places) %.0f%% lighter, %.1f levels "
		% [words, points.size(), rise * 100.0, levels] + "(%.0f to %.0f); %d px lit in all" % [
		off.get_luminance() * 255.0, on.get_luminance() * 255.0, changed], points.size() >= 3
		and rise >= BRIGHTER and levels >= LEVELS and changed > 500)
	return rise


## Places on the floor the spot lights that the camera sees: inside the
## inner part of its cone, beyond the car's box on the camera's side (so
## nothing of the car stands between them and the camera) and so far
## beyond it that the line to the spot clears the car's top too (so they
## are not in its shadow); well inside the picture. At most 9, spread out.
func _lit_floor(shot: StudioRender.Shot, size: Vector2i, spot: Dictionary,
		box: AABB) -> Array[Vector3]:
	var apex: Vector3 = _at(spot)
	var low: float = box.position.y
	var reach: float = (apex.y - low) * tan(deg_to_rad(float(spot["cone"]) * 0.5)) * 0.85
	var toward: Vector3 = shot.origin - box.get_center()
	var clear: float = 8.0
	var found: Array[Vector3] = []
	var step: float = 6.0
	var x: float = apex.x - reach
	while x <= apex.x + reach:
		var z: float = apex.z - reach
		while z <= apex.z + reach:
			var point := Vector3(x, low, z)
			z += step
			if Vector2(point.x - apex.x, point.z - apex.z).length() > reach:
				continue
			# Where the line to the spot crosses the car's top.
			var top: Vector3 = apex + (point - apex) * ((apex.y - box.end.y) / (apex.y - low))
			var beyond: bool = false
			for axis: int in [0, 2]:
				var past_end: bool = toward[axis] > 0.0
				var edge: float = (box.end[axis] + clear) if past_end else (box.position[axis] - clear)
				if (point[axis] > edge and top[axis] > edge) if past_end \
						else (point[axis] < edge and top[axis] < edge):
					beyond = true
			if not beyond:
				continue
			var seen: Vector2 = _project(shot, point, size)
			if seen.x < 12.0 or seen.y < 12.0 or seen.x > size.x - 12.0 or seen.y > size.y - 12.0:
				continue
			found.append(point)
		x += step
	# Spread out: every so many of them.
	var picked: Array[Vector3] = []
	var every: int = maxi(found.size() / 9, 1)
	for n: int in range(0, found.size(), every):
		picked.append(found[n])
	return picked


## Each pixel: 1 when whatever it shows is inside [param spot]'s cone, 0 when
## it is outside it wherever on the pixel's ray between heights [param low]
## and [param high] (the floor and the top of the car) it can be, a pixel
## and more round it too; 2 when it cannot be said. Rays that never come
## down that far end on the sweep far off, outside it.
func _cone_map(shot: StudioRender.Shot, size: Vector2i, spot: Dictionary, low: float,
		high: float) -> PackedByteArray:
	var apex: Vector3 = _at(spot)
	var slope: float = tan(deg_to_rad(float(spot["cone"]) * 0.5))
	var tan_half: float = tan(deg_to_rad(shot.fov) * 0.5)
	var aspect: float = float(size.x) / float(size.y)
	# A grid of every other pixel, each judged by its ray.
	var step: int = 2
	var wide: int = size.x / step + 2
	var tall: int = size.y / step + 2
	var coarse := PackedByteArray()
	coarse.resize(wide * tall)
	for gy: int in tall:
		for gx: int in wide:
			var px: float = gx * step + 0.5
			var py: float = gy * step + 0.5
			var local := Vector3((px / size.x * 2.0 - 1.0) * tan_half * aspect,
				(1.0 - py / size.y * 2.0) * tan_half, -1.0)
			var way: Vector3 = (shot.basis * local).normalized()
			coarse[gy * wide + gx] = _ray_place(shot.origin, way, apex, slope, low, high)
	# A pixel is outside only when the grid round it is: the drawings blend a
	# pixel and a half round each.
	var out := PackedByteArray()
	out.resize(size.x * size.y)
	for y: int in size.y:
		for x: int in size.x:
			var gx: int = x / step
			var gy: int = y / step
			var all_out: bool = true
			var all_in: bool = true
			for dy: int in range(-1, 3):
				for dx: int in range(-1, 3):
					var cx: int = clampi(gx + dx, 0, wide - 1)
					var cy: int = clampi(gy + dy, 0, tall - 1)
					var p: int = coarse[cy * wide + cx]
					all_out = all_out and p == 0
					all_in = all_in and p == 1
			out[y * size.x + x] = 0 if all_out else (1 if all_in else 2)
	return out


## 0 outside the cone all along the ray's stretch between the heights, 1
## inside it all along, 2 either. Below the apex and shining straight down,
## how far a point is outside the cone (its distance from the axis less the
## cone's radius at its depth) is convex along a line: its least is found
## by halving, its most is at an end.
static func _ray_place(from: Vector3, way: Vector3, apex: Vector3, slope: float, low: float,
		high: float) -> int:
	if way.y > -0.0001:
		return 0
	var t_top: float = maxf((from.y - high) / -way.y, 0.0)
	var t_floor: float = (from.y - low) / -way.y
	if t_floor <= t_top:
		return 0
	var top: float = _past(from, way, apex, slope, t_top)
	var bottom: float = _past(from, way, apex, slope, t_floor)
	if maxf(top, bottom) < -1.0:
		return 1
	var a: float = t_top
	var b: float = t_floor
	for _n: int in 24:
		var m1: float = a + (b - a) * 0.382
		var m2: float = a + (b - a) * 0.618
		if _past(from, way, apex, slope, m1) < _past(from, way, apex, slope, m2):
			b = m2
		else:
			a = m1
	var least: float = minf(_past(from, way, apex, slope, (a + b) * 0.5), minf(top, bottom))
	return 0 if least > 1.0 else 2


## How far the point [param t] along the ray is outside the cone, in LDU:
## its distance from the axis less the cone's radius at its depth.
static func _past(from: Vector3, way: Vector3, apex: Vector3, slope: float, t: float) -> float:
	var p: Vector3 = from + way * t
	return Vector2(p.x - apex.x, p.z - apex.z).length() - (apex.y - p.y) * slope


# -- the bar: a glowing brick in the dark ---------------------------------------------


func _glow(traced: bool) -> void:
	print("  a 1 x 1 in Trans Neon Green on a white plate, in the Dark light")
	_main.call("clear_model")
	await _settled()
	_scene_set([])
	var plate: String = "3958" if _library.parts.has("3958") else "3036"
	_world.add_brick(plate, 15, Transform3D(Basis.IDENTITY, Vector3(0, 8, 0)))
	var neon: int = _world.add_brick("3005", 42, Transform3D(Basis.IDENTITY, Vector3(0, 32, 0)))
	for x: float in [-40.0, 40.0]:
		_world.add_brick("3004", 15, Transform3D(Basis.IDENTITY, Vector3(x, 32, -40)))
	await _frames(3)
	var neon_colour: PartLibrary.BrickColor = _library.color(42)
	_check("Trans Neon Green is drawn as a plastic that glows (%s)" % neon_colour.name,
		neon_colour.drawn_as == PartLibrary.BrickColor.Finish.FLUORESCENT)
	var settings := RenderSettings.new()
	settings.quality = RenderSettings.Quality.QUICK
	settings.size = SIZE
	settings.view = "hero"
	settings.lighting = "dark"
	await _glowing(neon, settings, "quick", "rasterised (Quick)")
	if not traced:
		return
	var best: RenderSettings = settings.copy()
	best.quality = RenderSettings.Quality.BEST
	best.samples = 64
	best.seed = 1
	best.traced = true
	await _glowing(neon, best, "traced", "path traced (Best, 64 samples)")


func _glowing(neon: int, settings: RenderSettings, named: String, words: String) -> void:
	_world.recolor_brick(neon, 42)
	await _frames(2)
	var lit: Image = await _render.render(_world, settings)
	var shot: StudioRender.Shot = _render.last_shot
	_world.recolor_brick(neon, 34)
	await _frames(2)
	var plain: Image = await _render.render(_world, settings)
	_world.recolor_brick(neon, 42)
	if lit == null or plain == null:
		_check("the plate is drawn %s" % named, false)
		return
	lit.save_png(OUT + "glow_%s_neon_%s.png" % [named, _size])
	plain.save_png(OUT + "glow_%s_plain_%s.png" % [named, _size])
	# The plate's top round the brick, in front of it and to its sides.
	var glowing := Color(0, 0, 0)
	var dull := Color(0, 0, 0)
	for at: Vector3 in [Vector3(-24, 8, 0), Vector3(24, 8, 0), Vector3(0, 8, 24),
			Vector3(-18, 8, 18), Vector3(18, 8, 18)]:
		var spot: Vector2 = _project(shot, at, lit.get_size())
		glowing += _patch(lit, spot) / 5.0
		dull += _patch(plain, spot) / 5.0
	var times: float = _linear(glowing) / maxf(_linear(dull), 0.0005)
	_check("%s: the plate round the neon brick %.1f times as light as round a Trans Green one "
		% [words, times] + "(%.0f against %.0f levels), green (%s)" % [glowing.get_luminance() * 255.0,
		dull.get_luminance() * 255.0, glowing.to_html(false)], times >= GLOW_TIMES
		and glowing.g > glowing.b + 0.05 and (glowing.get_luminance() - dull.get_luminance()) * 255.0 >= 15.0)
	_check("%s: in the dark, the plate round a brick that does not glow is dark (%.0f levels)"
		% [words, dull.get_luminance() * 255.0], dull.get_luminance() * 255.0 < 40.0)


# -- an older Brickworks --------------------------------------------------------------


func _leave_in(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for file: String in _kept:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(ModelStore.SAVE_DIR + file),
			folder.path_join(file))
	var out: FileAccess = FileAccess.open(folder.path_join("parts.json"), FileAccess.WRITE)
	out.store_string(JSON.stringify(_kept, "\t"))
	out.close()
	print("  left %d files in %s" % [_kept.size(), folder])


func _opened_by_an_older_one(folder: String) -> void:
	print("  opened by this Brickworks")
	var listed: Variant = JSON.parse_string(FileAccess.get_file_as_string(
		folder.path_join("parts.json")))
	_check("the files a newer one saved are there", listed is Dictionary
		and not (listed as Dictionary).is_empty())
	if not listed is Dictionary:
		return
	for file: String in listed:
		var path: String = folder.path_join(file)
		var before: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var lines: int = _lines_of(FileAccess.get_file_as_string(path)).size()
		var placed: int = int(_main.call("_open", path))
		await _settled()
		_check("%s (its %d light line) opens whole: %d parts of %d" % [file, lines, _parts(),
			int(listed[file])], lines == 1 and placed == int(listed[file])
			and _parts() == int(listed[file]))
		_check("...and its light line is left alone: the file as it was",
			FileAccess.get_file_as_bytes(path) == before)


# -- reading the app ------------------------------------------------------------------


func _scene() -> Array:
	return _world.get("scene_lights") as Array


func _scene_set(lights: Array) -> void:
	_world.set("scene_lights", lights)


## The model's lights as its file keeps them.
func _in_file() -> Array:
	return _lights.call("in_file", _scene(), _store.lift())


## The lights a saved file holds, read as the open reads them: off the one
## index of the app's lines (MetaIndex, metalines). SceneLights.read went
## with mlfix, and the probe's every "light line in" check called it.
func _read(path: String) -> Array:
	var metas: Variant = load("res://src/parts/meta_index.gd").call("of_text",
		FileAccess.get_file_as_string(path))
	return (_lights.call("read_from", metas) as Dictionary)["lights"]


func _same(a: Array, b: Array) -> bool:
	return not a.is_empty() and bool(_lights.call("same", a, b))


func _said_lines(path: String) -> String:
	var lines: PackedStringArray = _lines_of(FileAccess.get_file_as_string(path))
	return "%d light line%s in %s" % [lines.size(), "" if lines.size() == 1 else "s",
		path.get_file()]


static func _with(light: Dictionary, changes: Dictionary) -> Dictionary:
	var out: Dictionary = light.duplicate(true)
	out.merge(changes, true)
	return out


static func _at(light: Dictionary) -> Vector3:
	var at: Array = light.get("at", [0, 0, 0])
	return Vector3(float(at[0]), float(at[1]), float(at[2]))


static func _aim(light: Dictionary) -> Vector3:
	var aim: Array = light.get("aim", [0, 0, 0])
	return Vector3(float(aim[0]), float(aim[1]), float(aim[2]))


static func _lines_of(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line: String in text.split("\n"):
		if line.begins_with(META):
			out.append(line.strip_edges())
	return out


func _parts() -> int:
	return _world.brick_count() - _store.scenery.size()


static func _project(shot: StudioRender.Shot, at: Vector3, size: Vector2i) -> Vector2:
	var local: Vector3 = shot.basis.inverse() * (at - shot.origin)
	if local.z >= -0.001:
		return Vector2(-1, -1)
	var tan_half: float = tan(deg_to_rad(shot.fov) * 0.5)
	var aspect: float = float(size.x) / float(size.y)
	var x: float = local.x / (-local.z * tan_half * aspect)
	var y: float = local.y / (-local.z * tan_half)
	return Vector2((x + 1.0) * 0.5 * size.x, (1.0 - y) * 0.5 * size.y)


## The mean colour of a 7 by 7 patch round [param at].
static func _patch(image: Image, at: Vector2) -> Color:
	var sum := Color(0, 0, 0, 0)
	var count: int = 0
	for dy: int in range(-3, 4):
		for dx: int in range(-3, 4):
			var x: int = roundi(at.x) + dx
			var y: int = roundi(at.y) + dy
			if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
				sum += image.get_pixel(x, y)
				count += 1
	return sum / maxf(count, 1.0)


## How much light a colour as drawn stands for: its luminance, linear.
static func _linear(colour: Color) -> float:
	return colour.srgb_to_linear().get_luminance()


func _argument(name: String) -> String:
	for given: String in OS.get_cmdline_user_args():
		if given.begins_with(name + "="):
			return given.trim_prefix(name + "=")
	return ""


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _settled() -> void:
	for _n: int in 600:
		await process_frame


func _shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var file: String = "%s_%s.png" % [name, _size]
	image.save_png(OUT + file)
	print("    the window: %s" % file)


# -- what an independent review found (lreview, 2026-11-07) ----------------------------
# Each by what a person or a session does and what the file then holds, so the
# same checks run on the build reviewed and fail there.

const VIEW_META := "0 !BRICKWORKS VIEW "
## A file of 200,000 light lines that are no lights opens no slower than the
## same file of comments, by this much.
const JUNK_SLOWER := 1.2
## And saved no slower than the same file of comments as long as its lines,
## by this much (the lead, 2026-11-07). Against short comments it measured
## the bytes a save writes: 2.09 times at ready, which the lead accepted, and
## 1.88-2.34 times since on every run, the same file 0.77-1.22 times one of
## comments as long (winsweep, 2026-11-09).
const JUNK_SAVE := 1.5


func _review() -> void:
	print("  what the review found")
	await _r_unread()
	await _r_submodel()
	await _r_rounded()
	await _r_suns()
	await _r_types()
	await _r_dialog()
	await _r_gate()
	await _r_cleared()
	await _r_whole_mpd()
	await _r_crlf_last()
	await _r_crlf_unread()
	await _r_sections()
	await _r_paths()
	await _r_junk()


func _put(name: String, text: String) -> String:
	var path: String = ModelStore.SAVE_DIR + name
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ModelStore.SAVE_DIR))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return path


## Opened as a person opens a file, and what the status bar said of it.
func _opened(path: String) -> String:
	_main.call("clear_model")
	await _frames(10)
	_main.call("_open", path)
	var said: String = (_main.get("_bar") as ModelBar).status_text()
	await _frames(120)
	return said


static func _light(kind: String, at: Array, more: Dictionary = {}) -> String:
	var light: Dictionary = {"kind": kind, "at": at, "aim": [0, 1, 0], "colour": "#ffffff",
		"strength": 1, "size": 4, "shadows": true}
	light.merge(more, true)
	return META + JSON.stringify(light)


## Lines this build cannot read are carried, word for word, by a save of
## someone else's file and of the app's own: nine good lights (one past the
## eight a model keeps), one of a kind there is not, one too strong.
func _r_unread() -> void:
	for own: bool in [false, true]:
		var text: String = "0 Many lights\n0 Name: many.ldr\n" + ("0 Author: Brickworks\n"
			if own else "")
		var lines := PackedStringArray()
		for n: int in 9:
			lines.append(_light("point", [n * 10, -100, 0]))
		lines.append(_light("laser", [0, -100, 0]))
		lines.append(_light("point", [0, -100, 0], {"strength": 60}))
		text += "\n".join(lines) + "\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
		var whose: String = "the app's own" if own else "someone else's"
		var said: String = await _opened(_put("unread_%s.ldr" % ("own" if own else "theirs"),
			text))
		var read: int = _scene().size()
		var saved: String = ModelStore.SAVE_DIR + "unread_saved_%s.ldr" % ("own" if own else "theirs")
		_main.call("save_model", saved)
		var after: String = FileAccess.get_file_as_string(saved)
		var carried: bool = true
		for line: String in lines.slice(8):
			carried = carried and line in _lines_of(after)
		_check("%s file of 11 light lines: %d read, %d kept at a save (11), the 3 it cannot read "
			% [whose, read, _lines_of(after).size()] + "word for word: %s" % carried,
			read == 8 and _lines_of(after).size() == 11 and carried)
		if not own:
			# Someone else's file keeps its author's words for the lights read
			# and not changed (lreview's t2 listed the 8 as lost: rewritten).
			var own_words: int = 0
			for line: String in lines.slice(0, 8):
				own_words += int(line in _lines_of(after))
			_check("...and the 8 it read, not changed, in their author's words: %d" % own_words,
				own_words == 8)
		_check("...the open says so: %s" % said.get_slice(" — ", 1).left(80),
			said.contains("3 light lines not read, kept in the file as they are")
			and said.contains("a model keeps at most 8 lights") and said.contains("kind there is not"))
		await _opened(saved)
		var again: int = _scene().size()
		_main.call("save_model", saved)
		_check("...opened again, %d read, and saved again %d kept" % [again,
			_lines_of(FileAccess.get_file_as_string(saved)).size()], again == 8
			and _lines_of(FileAccess.get_file_as_string(saved)).size() == 11)


## A sub-model's light and view are its own: not read as the model's, and
## left in it at a save.
func _r_submodel() -> void:
	var view: String = VIEW_META + JSON.stringify({"name": "sub view", "yaw": 10, "pitch": -20,
		"distance": 300, "focus": [0, 0, 0]})
	var main_view: String = VIEW_META + JSON.stringify({"name": "main view", "yaw": 30,
		"pitch": -25, "distance": 400, "focus": [0, 0, 0]})
	var sub_light: String = _light("point", [0, -50, 0], {"colour": "#00ff00"})
	var text: String = "\n".join(PackedStringArray(["0 FILE main.ldr", "0 Main model",
		"0 Name: main.ldr", "0 Author: Someone", _light("spot", [0, -200, 0], {"cone": 30}),
		main_view, "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 STEP",
		"1 16 100 0 0 1 0 0 0 1 0 0 0 1 sub.ldr", "0 STEP", "0 NOFILE", "0 FILE sub.ldr",
		"0 Sub", "0 Name: sub.ldr", sub_light, view, "1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat",
		"0 NOFILE", ""]))
	await _opened(_put("submodel.mpd", text))
	var lights: int = _scene().size()
	var views: int = (_world.get("saved_views") as Array).size()
	var saved: String = ModelStore.SAVE_DIR + "submodel_saved.mpd"
	_main.call("save_model", saved)
	var after: String = FileAccess.get_file_as_string(saved)
	var sub: String = after.substr(after.find("0 FILE sub.ldr"))
	var main_part: String = after.left(after.find("0 FILE sub.ldr"))
	_check("an MPD's sub-model light and view are its own: the model reads %d light (1) and %d "
		% [lights, views] + "view (1); saved, the sub-model still has both (%s, %s), the main "
		% [sub.contains(sub_light), sub.contains(view)] + "model one light line (%d) and one view "
		% _lines_of(main_part).size() + "line (%d)" % main_part.count(VIEW_META), lights == 1
		and views == 1 and sub.contains(sub_light) and sub.contains(view)
		and _lines_of(main_part).size() == 1 and main_part.count(VIEW_META) == 1)
	await _opened(saved)
	_check("...opened again: %d light, %d view" % [_scene().size(),
		(_world.get("saved_views") as Array).size()], _scene().size() == 1
		and (_world.get("saved_views") as Array).size() == 1)


## The lines an open could not read are the model's: a Clear, and every other
## way of laying another model, leaves them behind (lreview's second review,
## N1: the cleared model's lines went into the next model's file).
func _r_cleared() -> void:
	for whose: String in ["Brickworks", "Someone"]:
		var text: String = "0 Old\n0 Name: old.ldr\n0 Author: %s\n" % whose \
			+ _light("laser", [0, 0, 0]) + "\n" + _light("point", [0, -60, 0]) + "\n" \
			+ "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
		await _opened(_put("cleared.ldr", text))
		var before: String = _store.lights_unread_words
		await (_main.get("_bar") as ModelBar).call("_on_clear")
		await _frames(30)
		_world.add_brick("3003", 14, Transform3D(Basis.IDENTITY, Vector3(0.0, 24.0, 0.0)))
		_store.touch()
		await _frames(10)
		# A file of each new model's own: the second, saved over the first's
		# file, is refused (a saved model that is not this one, 629e94284),
		# and the check read the first's.
		var saved: String = ModelStore.SAVE_DIR + "cleared_new_%s.ldr" % whose.to_lower()
		var wrote: bool = bool(_main.call("save_model", saved))
		var after: String = FileAccess.get_file_as_string(saved)
		_check("%s's model with a line it could not read (\"%s\"), cleared, a part put down "
			% [whose, before.left(36)] + "and saved (%s): %d light lines in the new model's file (0), "
			% [wrote, _lines_of(after).size()] + "the open's words gone (\"%s\")" % _store.lights_unread_words,
			wrote and not before.is_empty() and _lines_of(after).is_empty()
			and _store.lights_unread_words.is_empty())


## The app's own MPD written whole: its sub-model's light stays in its
## sub-model, and the main model's unread line is written once (lreview's
## t12: the sub-model's line was lost).
func _r_whole_mpd() -> void:
	var sub_light: String = _light("point", [0, -50, 0], {"colour": "#00ff00"})
	var text: String = "\n".join(PackedStringArray(["0 FILE main.ldr", "0 Own", "0 Name: main.ldr",
		"0 Author: Brickworks", _light("point", [0, -60, 0]), _light("laser", [0, 0, 0]),
		"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 16 100 0 0 1 0 0 0 1 0 0 0 1 sub.ldr",
		"0 NOFILE", "0 FILE sub.ldr", "0 Sub", "0 Name: sub.ldr", "0 Author: Brickworks",
		sub_light, "1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat", "0 NOFILE", ""]))
	await _opened(_put("whole.mpd", text))
	var saved: String = ModelStore.SAVE_DIR + "whole_saved.mpd"
	_main.call("save_model", saved)
	await _opened(saved)
	_main.call("save_model", saved)
	var after: String = FileAccess.get_file_as_string(saved)
	# In it, where it was against its part: written in the frame the save
	# writes the sub-model in, not as read (Assemblies.lines_written).
	_check("the app's own MPD, saved, opened and saved again: %d light lines (3), the "
		% _lines_of(after).size() + "sub-model's in it where it was against its part (%s), the "
		% _light_kept(text, after, "#00ff00") + "one it cannot read once (%d)" % after.count("laser"),
		_lines_of(after).size() == 3 and _light_kept(text, after, "#00ff00")
		and after.count("laser") == 1)


## Someone else's file in Windows' line ends, a light its last line with no
## line end: changed and saved, no line ends in a CR alone (lreview's t11).
func _r_crlf_last() -> void:
	var text: String = "0 Crlf last\r\n0 Name: crlf.ldr\r\n0 Author: Someone\r\n" \
		+ "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n" + _light("laser", [0, 0, 0]) + "\r\n" \
		+ _light("point", [0, -60, 0])
	await _opened(_put("crlf_last.ldr", text))
	await _tools.run("light_model", {"op": "change", "number": 1, "colour": "#00ff00"})
	var saved: String = ModelStore.SAVE_DIR + "crlf_last_saved.ldr"
	_main.call("save_model", saved)
	var after: String = FileAccess.get_file_as_string(saved)
	var alone: int = after.count("\r") - after.count("\r\n")
	_check("a CRLF file whose last line is a light, changed and saved: %d CR alone (0), %d light "
		% [alone, _lines_of(after).size()] + "lines (2), the change in it (%s)"
		% after.contains("#00ff00"), alone == 0 and _lines_of(after).size() == 2
		and after.contains("#00ff00"))


## A CRLF file with a light this cannot read between two it can, a light
## added and saved: no line ends LF alone, and the unread one is where it
## was (metalines: lines the writers put in ended LF, and the unread ones
## went after the rest).
func _r_crlf_unread() -> void:
	var laser: String = _light("laser", [0, 0, 0])
	var text: String = "0 Crlf unread\r\n0 Name: crlf_unread.ldr\r\n0 Author: Someone\r\n" \
		+ _light("point", [0, -60, 0]) + "\r\n" + laser + "\r\n" \
		+ _light("point", [0, -90, 0], {"colour": "#00ff00"}) + "\r\n" \
		+ "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\r\n"
	await _opened(_put("crlf_unread.ldr", text))
	await _tools.run("light_model", {"op": "add", "kind": "point"})
	await _tools.run("set_floor", {"kind": "baseplate", "across": 16})
	var saved: String = ModelStore.SAVE_DIR + "crlf_unread_saved.ldr"
	_main.call("save_model", saved)
	var after: String = FileAccess.get_file_as_string(saved)
	var lf: int = after.count("\n") - after.count("\r\n")
	var lines: PackedStringArray = _lines_of(after)
	_check("a CRLF file, a light added and the floor set: %d lines end LF alone (0), " % lf
		+ "the light it cannot read second of 4 as it was (%d)" % lines.find(laser),
		lf == 0 and lines.size() == 4 and lines.find(laser) == 1)


## Which model a light is of, as LdrModel reads it: an MPD whose 0 FILE lines
## have a tab keeps its sub-model's light in its sub-model (lreview's t19),
## and a light added to one with a line before its first 0 FILE goes inside
## its model's section (t18).
func _r_sections() -> void:
	var sub_light: String = _light("point", [0, -50, 0], {"colour": "#00ff00"})
	var text: String = "0\tFILE main.ldr\n0 Tabs\n0 Name: main.ldr\n0 Author: Someone\n" \
		+ "1 16 100 0 0 1 0 0 0 1 0 0 0 1 sub.ldr\n0\tNOFILE\n0\tFILE sub.ldr\n0 Sub\n" \
		+ sub_light + "\n1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat\n0\tNOFILE\n"
	await _opened(_put("tabs.mpd", text))
	var read: int = _scene().size()
	var saved: String = ModelStore.SAVE_DIR + "tabs_saved.mpd"
	_main.call("save_model", saved)
	var after: String = FileAccess.get_file_as_string(saved)
	var sub_at: int = after.find("FILE sub.ldr")
	_check("an MPD whose FILE lines have a tab: its sub-model's light not the model's (%d read), "
		% read + "and saved, still in its sub-model (%s)" % (sub_at > 0
		and after.find(sub_light, sub_at) > 0), read == 0 and sub_at > 0
		and after.find(sub_light, sub_at) > 0)
	var before_file: String = "0 // made by hand\n0 FILE main.ldr\n0 Pre\n0 Name: main.ldr\n" \
		+ "0 Author: Someone\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n0 NOFILE\n"
	await _opened(_put("before_file.mpd", before_file))
	await _tools.run("light_model", {"op": "add", "kind": "point"})
	var saved_too: String = ModelStore.SAVE_DIR + "before_file_saved.mpd"
	_main.call("save_model", saved_too)
	var written: String = FileAccess.get_file_as_string(saved_too)
	_check("a light put in a model with a comment before its 0 FILE goes inside its section "
		+ "(light at %d, FILE at %d)" % [written.find(META), written.find("0 FILE main.ldr")],
		written.find(META) > written.find("0 FILE main.ldr") and written.find("0 FILE main.ldr") >= 0)


## The sub-model's own light and view in the fixtures of [method _r_paths].
const SUB_GREEN := "#00ff00"
const SUB_VIEW := "sub view"


## A sub-model's light and view follow it wherever its path goes, and stay
## its own (lreview3's F1 and F3, lightpaths): it renamed, in the app's own
## file and in someone else's (both written whole then); a Make round it;
## the sub-model it is in taken apart. Each undone and redone, saved after
## each. And F2: a model whose sub-model holds its lamp's very line, written
## whole, keeps its lamp in itself. Up to 2026-11-10 each lost the line: the
## open kept them by the copy's path, which every one of these changes.
func _r_paths() -> void:
	var assemblies: Assemblies = _shell.get("assemblies")
	var sub_light: String = _light("point", [0, -50, 0], {"colour": SUB_GREEN})
	var sub_view: String = VIEW_META + JSON.stringify({"name": SUB_VIEW, "yaw": 10, "pitch": -20,
		"distance": 300, "focus": [0, 0, 0]})
	for whose: String in ["Brickworks", "Someone"]:
		await _opened(_put("paths_rename.mpd", _lit_sub(whose, sub_light, sub_view)))
		assemblies.rename(_path_named(assemblies, "Sub"), "Engine")
		await _frames(5)
		# Each one's own files: someone else's saved over the app's own was
		# refused, and its check read the app's own.
		var said: Array = await _saved_through("paths_rename_" + whose.to_lower(),
			["engine.ldr", "sub.ldr", "engine.ldr"])
		_check("%s MPD, its lit sub-model renamed Engine, undone and redone, saved after each: "
			% ("the app's own" if whose == "Brickworks" else "someone else's") + "its light and "
			+ "view in its section each time (%s), the model's lamp in the model alone (%s)" % said,
			said[0] == [true, true, true] and said[1] == [true, true, true])
	await _opened(_put("paths_make.mpd", _lit_sub("Brickworks", sub_light, sub_view)))
	var selection: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		selection[brick.id] = true
	(_main.get("_builder") as Object).set("selection", selection)
	assemblies.make("Box")
	await _frames(5)
	var made: Array = await _saved_through("paths_make", ["sub.ldr", "sub.ldr", "sub.ldr"])
	_check("everything made a sub-assembly (Make), undone and redone, saved after each: the "
		+ "sub-model's light and view in its section each time (%s), the lamp in the model (%s)"
		% made, made[0] == [true, true, true] and made[1] == [true, true, true])
	var nested: String = "\n".join(PackedStringArray(["0 FILE main.ldr", "0 Nested", "0 Name: main.ldr",
		"0 Author: Brickworks", _light("point", [0, -60, 0]), "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 16 100 0 0 1 0 0 0 1 0 0 0 1 outer.ldr", "0 NOFILE", "0 FILE outer.ldr", "0 Outer",
		"0 Name: outer.ldr", "0 Author: Brickworks", "1 2 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 16 0 -24 0 1 0 0 0 1 0 0 0 1 sub.ldr", "0 NOFILE", "0 FILE sub.ldr", "0 Sub",
		"0 Name: sub.ldr", "0 Author: Brickworks", sub_light, sub_view,
		"1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat", "0 NOFILE", ""]))
	await _opened(_put("paths_apart.mpd", nested))
	assemblies.ungroup(_path_named(assemblies, "Outer"))
	await _frames(5)
	var apart: Array = await _saved_through("paths_apart", ["sub.ldr", "sub.ldr", "sub.ldr"])
	_check("the sub-model it is in taken apart, undone and redone, saved after each: its light "
		+ "and view in its section each time (%s), the lamp in the model (%s)" % apart,
		apart[0] == [true, true, true] and apart[1] == [true, true, true])
	# F2: the lamp's very line in the sub-model too.
	var lamp: String = _light("point", [0, -60, 0])
	var twin: String = _lit_sub("Brickworks", lamp, sub_view)
	await _opened(_put("paths_twin.mpd", twin))
	var saved: String = ModelStore.SAVE_DIR + "paths_twin_saved.mpd"
	_main.call("save_model", saved)
	var after: String = FileAccess.get_file_as_string(saved)
	var own: int = _lines_of(after.substr(0, LdrModel.main_end(after))).size()
	await _opened(saved)
	_check("a model whose sub-model holds its lamp's very line, written whole: %d light line in "
		% own + "the model (1), %d in all (2), the sub-model's in it (%s); opened again, %d light (1)"
		% [_lines_of(after).size(), _light_kept(twin, after, "#ffffff"), _scene().size()],
		own == 1 and _lines_of(after).size() == 2 and _light_kept(twin, after, "#ffffff")
		and _scene().size() == 1)
	await _r_gone()


# -- a sub-model's lines go with its last copy (lpcheck, lightpaths2) ---------------


## A sub-model's lights and views change in the step that leaves it no copy,
## and nowhere else (lpcheck's s6 and s12, lightpaths2). Its last copy
## deleted, by hand or over MCP: they go, and Undo brings them back with it.
## Taken apart, a copy at a time: each copy's light goes with its parts, where
## it was in the model, among the model's own lights; the last copy's view
## goes, and the status bar says so; Undo and Redo through each. So no gone
## sub-model's lines wait under its name: sections made over MCP under the
## names of two taken apart, and all of it undone, leave each its own (s6);
## a copy of another model's sub-model of the name pasted where one was
## deleted takes none of its lines (s12). Each state saved, and opened and
## saved again. Up to 2026-11-11 s6's Undo left Alpha without its light and
## view, s12's paste wrote B's in A's, and a copy taken apart left its light
## behind in a sub-model with no copy.
func _r_gone() -> void:
	await _r_gone_sections()
	await _r_gone_pasted()
	await _r_gone_deleted()
	await _r_gone_apart()
	await _r_gone_clipboard()
	await _r_gone_apart_held()
	await _r_frames()


func _r_gone_sections() -> void:
	var text: String = "\n".join(PackedStringArray(["0 FILE main.ldr", "0 Greek",
		"0 Name: main.ldr", "0 Author: Brickworks", _light("point", [0, -60, 0]),
		"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 16 100 0 0 1 0 0 0 1 0 0 0 1 alpha.ldr", "1 16 -100 0 0 1 0 0 0 1 0 0 0 1 beta.ldr",
		"0 NOFILE", "0 FILE alpha.ldr", "0 Alpha", "0 Name: alpha.ldr", "0 Author: Brickworks",
		_light("point", [0, -50, 0], {"colour": "#ff0001"}), _view_line("alpha view"),
		"1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat", "0 NOFILE", "0 FILE beta.ldr", "0 Beta",
		"0 Name: beta.ldr", "0 Author: Brickworks",
		_light("point", [0, -50, 0], {"colour": "#ff0002"}), _view_line("beta view"),
		"1 2 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat", "0 NOFILE", ""]))
	await _opened(_put("gone_s6.mpd", text))
	var assemblies: Assemblies = _shell.get("assemblies")
	var said := PackedStringArray()
	for definition: String in ["Alpha", "Beta"]:
		said.append(await _taken_apart(_path_named(assemblies, definition)))
	var sections: Sections = (_shell.get("sections") as Node).get("sections") as Sections
	var ids: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			ids.append(brick.id)
	ids.sort()
	var listed: Array[Sections.Suggestion] = []
	for n: int in 2:
		var one := Sections.Suggestion.new()
		one.number = n + 1
		one.name = ["Alpha", "Beta"][n]
		one.ids = PackedInt64Array(ids.slice(0, 2) if n == 0 else ids.slice(2))
		listed.append(one)
	sections.suggested = listed
	var made: String = await _mcp("make_sections", {"sections": [{"name": "Alpha", "from": [1]},
		{"name": "Beta", "from": [2]}]})
	var marks: Array = [await _saved_marks("gone_s6_a")]
	for _n: int in 3:
		_shell.call("run", "undo")
		await _frames(10)
	marks.append(await _saved_marks("gone_s6_b"))
	var want: Array = [
		["L#ffffff@model", "L#ff0001@model", "L#ff0002@model"],
		["L#ffffff@model", "L#ff0001@alpha", "V'alpha view'@alpha", "L#ff0002@beta",
			"V'beta view'@beta"]]
	var again: Array = await _reopened_marks(["gone_s6_a", "gone_s6_b"])
	_check("Alpha and Beta taken apart (%s), sections called Alpha and Beta made over MCP (%s): "
		% [" | ".join(said), made.get_slice("\n", 0).left(60)] + "their lights the model's, "
		+ "their views gone %s; all three undone, each its own light and view again %s; each "
		% [marks[0], marks[1]] + "opened and saved again the same %s" % [again],
		_same_marks(marks, want) and _same_marks(again, want))


func _r_gone_pasted() -> void:
	var a: String = "\n".join(PackedStringArray(["0 FILE main.ldr", "0 Model A",
		"0 Name: main.ldr", "0 Author: Brickworks", "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 16 100 0 0 1 0 0 0 1 0 0 0 1 sub.ldr", "0 NOFILE", "0 FILE sub.ldr", "0 Sub",
		"0 Name: sub.ldr", "0 Author: Brickworks", "1 2 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"0 NOFILE", ""]))
	await _opened(_put("gone_s12_a_in.mpd", a))
	var assemblies: Assemblies = _shell.get("assemblies")
	var builder: Builder = _main.get("_builder")
	_select(assemblies, _path_named(assemblies, "Sub"))
	var copied: int = builder.copy_selection()
	await _opened(_put("gone_s12_b_in.mpd", _lit_sub("Brickworks",
		_light("point", [0, -50, 0], {"colour": "#130001"}), _view_line("s12 view"))))
	_select(assemblies, _path_named(assemblies, "Sub"))
	_shell.call("run", "delete")
	await _frames(10)
	var marks: Array = [await _saved_marks("gone_s12_a")]
	builder.hold_copy(Carry.clipboard)
	var put: int = await _put_down(builder)
	await _frames(10)
	marks.append(await _saved_marks("gone_s12_b"))
	for _n: int in 2:
		_shell.call("run", "undo")
		await _frames(10)
	marks.append(await _saved_marks("gone_s12_c"))
	for _n: int in 2:
		_shell.call("run", "redo")
		await _frames(10)
	marks.append(await _saved_marks("gone_s12_d"))
	var none: Array = ["L#ffffff@model"]
	var lit: Array = ["L#ffffff@model", "L#130001@sub", "V's12 view'@sub"]
	var want: Array = [none, none, lit, none]
	var again: Array = await _reopened_marks(["gone_s12_a", "gone_s12_b", "gone_s12_c",
		"gone_s12_d"])
	_check("B's lit Sub deleted %s, A's Sub (%d parts copied) pasted in (#%d) %s: none of B's " %
		[marks[0], copied, put, marks[1]] + "light or view in it; both undone, Sub's own again %s; "
		% [marks[2]] + "both redone %s; each opened and saved again the same %s" % [marks[3], again],
		put != 0 and _same_marks(marks, want) and _same_marks(again, want))


func _r_gone_deleted() -> void:
	var sub_light: String = _light("point", [0, -50, 0], {"colour": SUB_GREEN})
	var lit: Array = ["L#ffffff@model", "L%s@sub" % SUB_GREEN, "V'%s'@sub" % SUB_VIEW]
	var none: Array = ["L#ffffff@model"]
	for how: String in ["by hand", "over MCP"]:
		await _opened(_put("gone_del.mpd", _lit_sub("Brickworks", sub_light,
			_view_line(SUB_VIEW))))
		var assemblies: Assemblies = _shell.get("assemblies")
		var path: String = _path_named(assemblies, "Sub")
		var said: String = ""
		if how == "by hand":
			_select(assemblies, path)
			_shell.call("run", "delete")
			await _frames(10)
		else:
			var ids: Array = Array(assemblies.ids_under(path))
			said = (await _mcp("edit_model", {"remove": ids})).get_slice("\n", 0).left(50)
		var tag: String = "gone_del_%s" % ("hand" if how == "by hand" else "mcp")
		# What the model keeps for the name, not only what a save writes: a
		# gone definition's lines kept under its name go to the next one
		# that takes it (s12), and a save of the model alone never shows it.
		var kept: Array = [_world.section_lines.has("Sub")]
		var marks: Array = [await _saved_marks(tag + "_a")]
		_shell.call("run", "undo")
		await _frames(10)
		kept.append(_world.section_lines.has("Sub"))
		marks.append(await _saved_marks(tag + "_b"))
		_shell.call("run", "redo")
		await _frames(10)
		kept.append(_world.section_lines.has("Sub"))
		marks.append(await _saved_marks(tag + "_c"))
		var want: Array = [none, lit, none]
		var again: Array = await _reopened_marks([tag + "_a", tag + "_b", tag + "_c"])
		var asked: String = (" (%s)" % said) if not said.is_empty() else ""
		_check("a lit sub-model's one copy deleted %s%s: its light and view gone %s; undone, "
			% [how, asked, marks[0]] + "back in it %s; redone, gone %s; each opened and saved "
			% [marks[1], marks[2]] + "again the same %s; Sub's lines kept by the model "
			% [again] + "deleted, undone, redone %s" % [kept],
			_same_marks(marks, want) and _same_marks(again, want) and kept == [false, true, false])


## A lit Sub's lights and views go on the clipboard with its parts, and come
## back with a paste, in the paste's own step: cut and pasted in one model;
## copied and pasted beside itself (nothing said: its lines are the model's
## own), then copied, deleted and pasted; cut from A and pasted into B; and
## pasted into C, which has a lit Sub of its own and keeps it, and says so.
## Each saved and opened again after each step, Undo and Redo.
func _r_gone_clipboard() -> void:
	var sub_light: String = _light("point", [0, -50, 0], {"colour": SUB_GREEN})
	var lit: Array = ["L#ffffff@model", "L%s@sub" % SUB_GREEN, "V'%s'@sub" % SUB_VIEW]
	var none: Array = ["L#ffffff@model"]
	var builder: Builder = _main.get("_builder")
	# Cut and pasted in one model: the cut takes them, the paste brings them.
	await _opened(_put("gone_cut.mpd", _lit_sub("Brickworks", sub_light, _view_line(SUB_VIEW))))
	var assemblies: Assemblies = _shell.get("assemblies")
	_select(assemblies, _path_named(assemblies, "Sub"))
	_shell.call("run", "cut_parts")
	await _frames(10)
	var marks: Array = [await _saved_marks("gone_cut_a")]
	var put: Array = [await _pasted(builder)]
	marks.append(await _saved_marks("gone_cut_b"))
	marks.append_array(await _undone_redone("gone_cut", 2))
	var want: Array = [none, lit, none, lit, none, lit]
	var names: Array = ["gone_cut_a", "gone_cut_b", "gone_cut_c", "gone_cut_d", "gone_cut_e",
		"gone_cut_f"]
	var again: Array = await _reopened_marks(names)
	_check("a lit Sub cut %s and pasted back (%s) %s in one model; the paste undone %s, the "
		% [marks[0], put[0], marks[1], marks[2]] + "cut undone %s; both redone %s %s; each "
		% [marks[3], marks[4], marks[5]] + "opened and saved again the same %s" % [again],
		put[0]["at"] != 0 and _same_marks(marks, want) and _same_marks(again, want))
	# Copied and pasted beside itself, then copied, deleted and pasted.
	await _opened(_put("gone_copy.mpd", _lit_sub("Brickworks", sub_light, _view_line(SUB_VIEW))))
	assemblies = _shell.get("assemblies")
	_select(assemblies, _path_named(assemblies, "Sub"))
	_shell.call("run", "copy")
	await _frames(10)
	put = [await _pasted(builder)]
	marks = [await _saved_marks("gone_copy_a")]
	_shell.call("run", "undo")
	await _frames(10)
	_select(assemblies, _path_named(assemblies, "Sub"))
	_shell.call("run", "delete")
	await _frames(10)
	marks.append(await _saved_marks("gone_copy_b"))
	put.append(await _pasted(builder))
	marks.append(await _saved_marks("gone_copy_c"))
	marks.append_array(await _undone_redone("gone_copy", 2, "d"))
	want = [lit, none, lit, none, lit, none, lit]
	names = ["gone_copy_a", "gone_copy_b", "gone_copy_c", "gone_copy_d", "gone_copy_e",
		"gone_copy_f", "gone_copy_g"]
	again = await _reopened_marks(names)
	_check("a lit Sub copied and pasted beside itself (%s) %s, nothing said of its lines; "
		% [put[0], marks[0]] + "undone, the copy deleted %s, pasted (%s) %s; the paste undone "
		% [marks[1], put[1], marks[2]] + "%s, the delete undone %s; both redone %s %s; each " %
		[marks[3], marks[4], marks[5], marks[6]] + "opened and saved again the same %s"
		% [again], put[0]["at"] != 0 and put[1]["at"] != 0
		and not str(put[0]["said"]).contains("keeps its own")
		and _same_marks(marks, want) and _same_marks(again, want))
	# Cut from A and pasted into B; pasted again into C, lit Sub and all.
	await _opened(_put("gone_move_a.mpd", _lit_sub("Brickworks", sub_light,
		_view_line(SUB_VIEW))))
	assemblies = _shell.get("assemblies")
	_select(assemblies, _path_named(assemblies, "Sub"))
	_shell.call("run", "cut_parts")
	await _frames(10)
	await _opened(_put("gone_move_b.mpd", "\n".join(PackedStringArray(["0 Model B",
		"0 Name: gone_move_b.ldr", "0 Author: Brickworks", _light("point", [0, -60, 0]),
		"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", ""]))))
	put = [await _pasted(builder)]
	marks = [await _saved_marks("gone_move_b_1")]
	marks.append_array(await _undone_redone("gone_move_b", 1, "2"))
	want = [lit, none, lit]
	again = await _reopened_marks(["gone_move_b_1", "gone_move_b_2", "gone_move_b_3"])
	var own_light: String = _light("point", [0, -50, 0], {"colour": "#140001"})
	var theirs: Array = ["L#ffffff@model", "L#140001@sub", "V'c view'@sub"]
	await _opened(_put("gone_move_c.mpd", _lit_sub("Brickworks", own_light, _view_line("c view"))))
	put.append(await _pasted(builder))
	var into_c: Array = [await _saved_marks("gone_move_c_1")]
	into_c.append_array(await _undone_redone("gone_move_c", 1, "2"))
	var c_again: Array = await _reopened_marks(["gone_move_c_1", "gone_move_c_2",
		"gone_move_c_3"])
	var c_want: Array = [theirs, theirs, theirs]
	_check("a lit Sub cut from A and pasted into B (%s) %s; undone %s; redone %s; each opened "
		% [put[0], marks[0], marks[1], marks[2]] + "and saved again the same %s; pasted into C, "
		% [again] + "whose Sub is lit of its own (%s): C's kept %s, undone, redone %s; opened "
		% [put[1], into_c[0], into_c.slice(1)] + "again %s" % [c_again],
		put[0]["at"] != 0 and put[1]["at"] != 0 and _same_marks(marks, want)
		and _same_marks(again, want) and _same_marks(into_c, c_want)
		and _same_marks(c_again, c_want)
		and str(put[1]["said"]).contains("Sub here keeps its own lights and views"))


## Two copies of a lit Sub, one picked up to move (X) and the other taken
## apart while it is in hand: the one in hand is still a copy, so Sub keeps
## its light and view and nothing says its view went; put down, then all
## three undone and redone, each saved and opened again.
func _r_gone_apart_held() -> void:
	var sub_light: String = _light("point", [0, -50, 0], {"colour": SUB_GREEN})
	await _opened(_put("gone_held.mpd", "\n".join(PackedStringArray(["0 FILE main.ldr",
		"0 Two lit", "0 Name: main.ldr", "0 Author: Brickworks", _light("point", [0, -60, 0]),
		"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 16 100 0 0 1 0 0 0 1 0 0 0 1 sub.ldr",
		"1 16 -100 0 0 1 0 0 0 1 0 0 0 1 sub.ldr", "0 NOFILE", "0 FILE sub.ldr", "0 Sub",
		"0 Name: sub.ldr", "0 Author: Brickworks", sub_light, _view_line(SUB_VIEW),
		"1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat", "0 NOFILE", ""]))))
	var assemblies: Assemblies = _shell.get("assemblies")
	var builder: Builder = _main.get("_builder")
	var paths: PackedStringArray = assemblies.paths()
	_select(assemblies, "Sub#2")
	var lifted: int = builder.lift_selection()
	var said: String = await _taken_apart("Sub#1")
	var put: int = await _put_down(builder)
	var marks: Array = [await _saved_marks("gone_held_a")]
	for verb: String in ["undo", "redo"]:
		for _n: int in 3:
			_shell.call("run", verb)
			await _frames(10)
		marks.append(await _saved_marks("gone_held_" + ("b" if verb == "undo" else "c")))
	var lit: Array = ["L#ffffff@model", "L%s@sub" % SUB_GREEN, "V'%s'@sub" % SUB_VIEW]
	var apart: Array = lit + ["L%s@model" % SUB_GREEN]
	var want: Array = [apart, lit, apart]
	var again: Array = await _reopened_marks(["gone_held_a", "gone_held_b", "gone_held_c"])
	_check("a lit Sub's copies %s: Sub#2 picked up (%d parts), Sub#1 taken apart (%s), "
		% [paths, lifted, said] + "Sub#2 put down (#%d): Sub's light and view kept, Sub#1's "
		% [put] + "light the model's %s; all three undone %s, redone %s; each opened and saved "
		% [marks[0], marks[1], marks[2]] + "again the same %s" % [again],
		lifted > 0 and put != 0 and not said.contains("view went with it")
		and _same_marks(marks, want) and _same_marks(again, want))


# -- a sub-model's lines stay with its parts, wherever they go (pathcarry) --------


## A sub-model's lights and views are where its parts are, wherever they go:
## each light's place and way and each view's focus, as an LDraw reader
## composes the saved file, against the sub-model's part. The app's own file
## whose copy is not where the app puts it (lpcheck s7_a), and turned; its only
## copy moved and saved (lp2check P_moved), then taken apart and undone (M);
## copied into another model away from where it was (P); every part taken out
## of it from inside (R); a copy pasted into a model whose Sub is held by a
## part the catalogue lacks is a copy of its own (HB2). Up to 2026-11-11 the
## lines were written as the open read them, in the frame the file had then:
## each of these left the light where the parts had been.
func _r_frames() -> void:
	var sub_light: String = _light("point", [0, -50, 0], {"colour": SUB_GREEN, "aim": [1, 0, 0]})
	var sub_view: String = _view_line(SUB_VIEW)
	var file: String = _lit_sub("Brickworks", sub_light, sub_view)
	var want: Array = _offsets(file)
	await _opened(_put("frames_s7.mpd", file))
	var saved: Array = _offsets(await _saved_text("frames_s7_a"))
	_check("the app's own file, its Sub placed 100 LDU along (s7_a), saved: the light %s (%s), "
		% [saved[0], want[0]] + "the view %s (%s) against its part" % [saved[1], want[1]],
		_same_offsets(saved, want))
	var turned: String = file.replace("1 16 100 0 0 1 0 0 0 1 0 0 0 1 sub.ldr",
		"1 16 100 0 0 0 0 1 0 1 0 -1 0 0 sub.ldr")
	var want_turned: Array = _offsets(turned)
	await _opened(_put("frames_turned.mpd", turned))
	var turned_saved: Array = _offsets(await _saved_text("frames_turned_a"))
	_check("...placed turned a quarter: the light %s (%s), the view %s (%s)" % [turned_saved[0],
		want_turned[0], turned_saved[1], want_turned[1]], _same_offsets(turned_saved, want_turned))
	# P_moved, then M: its only copy picked up and put down beside, saved; then
	# taken apart, its light the model's where its parts are; undone.
	await _opened(_put("frames_moved.mpd", file))
	var assemblies: Assemblies = _shell.get("assemblies")
	var builder: Builder = _main.get("_builder")
	_select(assemblies, _path_named(assemblies, "Sub"))
	var lifted: int = builder.lift_selection()
	var put: int = await _put_down(builder)
	var moved: String = await _saved_text("frames_moved_a")
	var moved_at: Array = _offsets(moved)
	_check("its only copy moved (%d parts, put #%d, part from %s to %s): the light %s (%s), "
		% [lifted, put, _part_place(file), _part_place(moved), moved_at[0], want[0]]
		+ "the view %s (%s)" % [moved_at[1], want[1]], put != 0
		and _part_place(moved).distance_to(_part_place(file)) > 10.0
		and _same_offsets(moved_at, want))
	var said: String = await _taken_apart(_path_named(assemblies, "Sub"))
	var apart: String = await _saved_text("frames_moved_b")
	var lit: Array = _model_green(apart)
	var light_at: Vector3 = _part_place(moved) + (want[0][0] as Vector3)
	_check("...then taken apart (%s): its light the model's at %s (%s), shining %s" % [said, lit,
		light_at, want[0][1]], lit.size() == 1 and (lit[0][0] as Vector3).distance_to(light_at) < 0.01
		and (lit[0][1] as Vector3).distance_to(want[0][1]) < 0.0001)
	_shell.call("run", "undo")
	await _frames(10)
	var back: Array = _offsets(await _saved_text("frames_moved_c"))
	_check("...undone: its light and view in it, against its part %s, %s" % [back[0], back[1]],
		_same_offsets(back, want))
	# P: copied from one model and pasted into another, away from where it was.
	await _opened(_put("frames_paste_a.mpd", file))
	assemblies = _shell.get("assemblies")
	_select(assemblies, _path_named(assemblies, "Sub"))
	_shell.call("run", "copy")
	await _frames(10)
	await _opened(_put("frames_paste_b.mpd", "\n".join(PackedStringArray(["0 Model B",
		"0 Name: frames_paste_b.ldr", "0 Author: Brickworks", _light("point", [0, -60, 0]),
		"1 4 -200 0 40 1 0 0 0 1 0 0 0 1 3001.dat", ""]))))
	var pasted: Dictionary = await _pasted(builder)
	var into_b: Array = _offsets(await _saved_text("frames_paste_b_a"))
	_check("copied from A and pasted into B (#%d): the light %s (%s), the view %s (%s)" % [
		int(pasted["at"]), into_b[0], want[0], into_b[1], want[1]], int(pasted["at"]) != 0
		and _same_offsets(into_b, want))
	# R: inside it, every part of it selected and taken out (Ungroup).
	await _opened(_put("frames_out.mpd", file))
	assemblies = _shell.get("assemblies")
	var path: String = _path_named(assemblies, "Sub")
	assemblies.enter(path)
	await _frames(5)
	_select(assemblies, path)
	_shell.call("run", "leave_submodel")
	await _frames(10)
	var out_said: String = (_main.get("_bar") as ModelBar).status_text()
	var taken: String = await _saved_text("frames_out_a")
	var out_lit: Array = _model_green(taken)
	var out_at: Vector3 = _part_place(file) + (want[0][0] as Vector3)
	_check("inside it, all its parts taken out of it (%s): its light the model's at %s (%s)"
		% [out_said, out_lit, out_at], out_said.contains("its light went with its parts")
		and out_lit.size() == 1 and (out_lit[0][0] as Vector3).distance_to(out_at) < 0.01)
	_shell.call("run", "undo")
	await _frames(10)
	var out_back: Array = _offsets(await _saved_text("frames_out_b"))
	_check("...undone: its light and view in it again %s, %s" % [out_back[0], out_back[1]],
		_same_offsets(out_back, want) and _model_green(await _saved_text("frames_out_c")).is_empty())
	# Out of it again, as Escape leaves one: what is entered outlasts an open,
	# and a paste goes into it.
	assemblies.leave_to("")
	await _r_held_copy()
	await _r_held_pasted()
	await _r_duplicated()


## pc2check A2: a lit Sub holding a part the catalogue lacks, copied and
## pasted beside itself, then a Make round the first copy: each copy is what
## it holds, the pasted one the part too, so the file has it in both and a
## reopen has it twice; undone, the paste takes its own out with it. Up to
## 2026-11-12 the paste brought none, the writer compared copies by their
## parts on the baseplate alone, and wrote the sub-model from the pasted copy:
## the part was in no file.
func _r_held_pasted() -> void:
	var file: String = _lit_sub("Brickworks", _light("point", [0, -50, 0], {"colour": SUB_GREEN}),
		_view_line(SUB_VIEW)).replace("1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat",
		"1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat\n1 2 0 -24 0 1 0 0 0 1 0 0 0 1 zz_nosuch_part.dat")
	await _opened(_put("held_pasted.mpd", file))
	var assemblies: Assemblies = _shell.get("assemblies")
	var builder: Builder = _main.get("_builder")
	var first: String = _path_named(assemblies, "Sub")
	_select(assemblies, first)
	_shell.call("run", "copy")
	await _frames(10)
	builder.clear_selection()
	var pasted: Dictionary = await _pasted(builder)
	_select(assemblies, first)
	var made: String = assemblies.make("Box")
	_main.call("_on_model_edited")
	await _frames(10)
	var text: String = await _saved_text("held_pasted_a")
	var flat: Dictionary = _composed(text)
	var lacking: Array = (flat["parts"] as Array).filter(func(one: Array) -> bool:
		return str(one[0]) == "zz_nosuch_part.dat")
	var bricks: Array = (flat["parts"] as Array).filter(func(one: Array) -> bool:
		return str(one[0]) == "3003.dat")
	# Each copy's part the catalogue lacks one plate above its 3003, as the file had it.
	var beside: bool = lacking.size() == 2 and bricks.size() == 2 and lacking.all(func(one: Array) -> bool:
		return bricks.any(func(brick: Array) -> bool:
			return ((one[1] as Vector3) - (brick[1] as Vector3)).is_equal_approx(Vector3(0, -24, 0))))
	await _opened(ModelStore.SAVE_DIR + "held_pasted_a.mpd")
	var absent: int = (_store.get("_absent") as Array).size()
	var again: String = await _saved_text("held_pasted_b")
	_check("a lit Sub holding a part the catalogue lacks pasted beside itself (#%d) and a %s made "
		% [int(pasted["at"]), made] + "round the first: the part in each copy's file %d times, each with "
		% lacking.size() + "its copy's 3003 (%s); reopened it holds %d, saved again the same (%s)"
		% [beside, absent, again == text], int(pasted["at"]) != 0 and not made.is_empty() and beside
		and absent == 2 and again == text)
	# Undone, the paste's own goes with it: the file the open read, one of each.
	await _opened(_put("held_pasted.mpd", file))
	assemblies = _shell.get("assemblies")
	_select(assemblies, _path_named(assemblies, "Sub"))
	_shell.call("run", "copy")
	await _frames(10)
	builder.clear_selection()
	await _pasted(builder)
	var with_paste: int = _composed(await _saved_text("held_pasted_c"))["parts"].filter(
		func(one: Array) -> bool: return str(one[0]) == "zz_nosuch_part.dat").size()
	_shell.call("run", "undo")
	await _frames(10)
	var undone: int = _composed(await _saved_text("held_pasted_d"))["parts"].filter(
		func(one: Array) -> bool: return str(one[0]) == "zz_nosuch_part.dat").size()
	_shell.call("run", "redo")
	await _frames(10)
	var redone: int = _composed(await _saved_text("held_pasted_e"))["parts"].filter(
		func(one: Array) -> bool: return str(one[0]) == "zz_nosuch_part.dat").size()
	_check("...pasted alone: written %d times; the paste undone %d; redone %d" % [with_paste, undone,
		redone], with_paste == 2 and undone == 1 and redone == 2)


## pc2check Q (live too): a lit Sub's copy duplicated (Edit, Duplicate) and
## put down beside: the copy's light and view stand with its parts, as a
## paste's do. Up to 2026-11-12 a duplicate brought no lines nor their frame,
## and its light was written where the file had had it.
func _r_duplicated() -> void:
	var file: String = _lit_sub("Brickworks", _light("point", [0, -50, 0], {"colour": SUB_GREEN}),
		_view_line(SUB_VIEW))
	var want: Array = _offsets(file)
	await _opened(_put("duplicated.mpd", file))
	var assemblies: Assemblies = _shell.get("assemblies")
	var builder: Builder = _main.get("_builder")
	_select(assemblies, _path_named(assemblies, "Sub"))
	var held: int = (_main.get("_verbs") as Object).call("duplicate_selection", false)
	await _frames(5)
	var put: int = await _put_down(builder)
	_main.call("_on_model_edited")
	await _frames(10)
	var text: String = await _saved_text("duplicated_a")
	var flat: Dictionary = _composed(text)
	var parts: Array = (flat["parts"] as Array).filter(func(one: Array) -> bool:
		return str(one[0]) == "3003.dat")
	var lights: Array = (flat["lights"] as Array).filter(func(one: Array) -> bool:
		return str(one[0]) == SUB_GREEN)
	var views: Array = (flat["views"] as Array).filter(func(one: Array) -> bool:
		return str(one[0]) == SUB_VIEW)
	var with_parts: bool = parts.size() == 2 and lights.size() == 2 and views.size() == 2
	for n: int in (parts.size() if with_parts else 0):
		var at: Vector3 = parts[n][1]
		with_parts = with_parts and lights.any(func(one: Array) -> bool:
			return ((one[1] as Vector3) - at).distance_to(want[0][0]) < 0.01) \
			and views.any(func(one: Array) -> bool: return ((one[1] as Vector3) - at).distance_to(want[1]) < 0.01)
	_check("a lit Sub duplicated (%d parts held, put #%d): each copy's light and view with its parts "
		% [held, put] + "(%s, %s against %s)" % [lights.map(func(one: Array) -> Vector3: return one[1]),
		views.map(func(one: Array) -> Vector3: return one[1]), parts.map(func(one: Array) -> Vector3:
			return one[1])], put != 0 and with_parts)


## HB2: A's lit Sub pasted into B, whose Sub has lines of its own and one part,
## which the catalogue lacks: the paste is a copy of its own, not more of the
## copy B holds by that part. Up to 2026-11-11 it went into that copy (Sub#1),
## and the save wrote the two as one.
func _r_held_copy() -> void:
	await _opened(_put("frames_held_a.mpd", _lit_sub("Brickworks", _light("point", [0, -50, 0],
		{"colour": SUB_GREEN}), _view_line(SUB_VIEW))))
	var assemblies: Assemblies = _shell.get("assemblies")
	_select(assemblies, _path_named(assemblies, "Sub"))
	_shell.call("run", "copy")
	await _frames(10)
	var b_text: String = "\n".join(PackedStringArray(["0 FILE main.ldr",
		"0 Model HB2", "0 Name: main.ldr", "0 Author: Brickworks", "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 16 0 0 200 1 0 0 0 1 0 0 0 1 sub.ldr", "0 NOFILE", "0 FILE sub.ldr", "0 Sub",
		"0 Name: sub.ldr", "0 Author: Brickworks", _light("point", [0, -60, 0], {"colour": "#00bb01"}),
		_view_line("b view"), "1 14 0 -24 0 1 0 0 0 1 0 0 0 1 zz_nosuch_part.dat", "0 NOFILE", ""]))
	await _opened(_put("frames_held_b.mpd", b_text))
	assemblies = _shell.get("assemblies")
	var pasted: Dictionary = await _pasted(_main.get("_builder"))
	var paths: PackedStringArray = assemblies.paths()
	var text: String = await _saved_text("frames_held_b_a")
	var sections: Array = []
	for line: String in text.split("\n"):
		if LdrModel.section_word(line) == "FILE":
			sections.append([line.strip_edges().substr(7)])
		elif line.begins_with("1 ") and not sections.is_empty():
			(sections.back() as Array).append(line.get_slice(" ", 14))
	var apart: bool = false
	for section: Array in sections:
		apart = apart or (section.has("zz_nosuch_part.dat") and not section.has("3003.dat"))
	_check("A's lit Sub pasted into B, whose Sub is held by a part the catalogue lacks (%s): "
		% pasted["said"] + "a copy of its own %s, not in the held one; written %s" % [paths, sections],
		int(pasted["at"]) != 0 and not paths.has("Sub#1") and apart)
	# B's Sub is still sub.ldr, its light and view in it where they were
	# against its part, once; the pasted copy is one of its own, with none.
	var was: Array = _against(_composed(b_text), "zz_nosuch_part.dat")
	var now: Array = _against(_composed(text), "zz_nosuch_part.dat")
	var held_named: bool = sections.any(func(section: Array) -> bool:
		return str(section[0]) == "sub.ldr" and section.has("zz_nosuch_part.dat"))
	_check("...B's Sub written as sub.ldr still (%s), its light and view there against its part, "
		% held_named + "once: %s (%s), and none in the pasted copy's" % [now, was],
		held_named and now == was and text.count("#00bb01") == 1 and text.count("b view") == 1
		and not text.contains(SUB_GREEN))


## [param flat] (_composed) against its [param part]'s place: each light and
## view, [colour or name, its offset rounded, the section it is in], in order.
static func _against(flat: Dictionary, part: String) -> Array:
	var at: Vector3 = Vector3.INF
	for one: Array in flat["parts"]:
		if str(one[0]) == part:
			at = one[1]
	var out: Array = []
	for one: Array in flat["lights"]:
		out.append([str(one[0]), ((one[1] as Vector3) - at).snappedf(0.01), str(one[3])])
	for one: Array in flat["views"]:
		out.append([str(one[0]), ((one[1] as Vector3) - at).snappedf(0.01)])
	return out


## Saved as [param name]: the file's text.
func _saved_text(name: String) -> String:
	var path: String = ModelStore.SAVE_DIR + name + ".mpd"
	_main.call("save_model", path)
	return FileAccess.get_file_as_string(path)


## [param text] as an LDraw reader composes it: every light of the sub-model's
## colour ([constant SUB_GREEN]) and the view [constant SUB_VIEW], each against
## the place of the sub-model's part (3003) in the world: [[light's offset,
## its aim], [view focus's offset]], each [Vector3.INF] when it has none.
static func _offsets(text: String) -> Array:
	var flat: Dictionary = _composed(text)
	var part: Vector3 = _part_place(text)
	var light: Array = [Vector3.INF, Vector3.INF]
	for one: Array in flat["lights"]:
		if str(one[0]) == SUB_GREEN and not str(one[3]).is_empty():
			light = [(one[1] as Vector3) - part, one[2]]
	var view: Vector3 = Vector3.INF
	for one: Array in flat["views"]:
		if str(one[0]) == SUB_VIEW:
			view = (one[1] as Vector3) - part
	return [light, view]


static func _same_offsets(got: Array, want: Array) -> bool:
	return (got[0][0] as Vector3).distance_to(want[0][0]) < 0.01 \
		and (got[0][1] as Vector3).distance_to(want[0][1]) < 0.0001 \
		and (got[1] as Vector3).distance_to(want[1]) < 0.01


## Whether [param after] keeps one light of [param colour] in a sub-model,
## where [param before] has its one against the sub-model's part (3003): a
## sub-model written whole has its lines in the frame the save writes it in
## (Assemblies.lines_written), so its line's words may change.
static func _light_kept(before: String, after: String, colour: String) -> bool:
	var was: Array = _light_against(before, colour)
	var now: Array = _light_against(after, colour)
	return was.size() == 1 and now.size() == 1 \
		and (was[0][0] as Vector3).distance_to(now[0][0]) < 0.01 \
		and (was[0][1] as Vector3).distance_to(now[0][1]) < 0.0001


## The lights of [param colour] in [param text]'s sub-models: [where against
## the sub-model's part, the way it shines] each.
static func _light_against(text: String, colour: String) -> Array:
	var part: Vector3 = _part_place(text)
	var out: Array = []
	for one: Array in _composed(text)["lights"]:
		if str(one[0]) == colour and not str(one[3]).is_empty():
			out.append([(one[1] as Vector3) - part, one[2]])
	return out


## Where the sub-model's part (3003) is in the world of [param text].
static func _part_place(text: String) -> Vector3:
	for part: Array in _composed(text)["parts"]:
		if str(part[0]) == "3003.dat":
			return part[1]
	return Vector3.INF


## The lights of the sub-model's colour among the model's own: [at, aim] each.
static func _model_green(text: String) -> Array:
	var out: Array = []
	for one: Array in _composed(text)["lights"]:
		if str(one[0]) == SUB_GREEN and str(one[3]).is_empty():
			out.append([one[1], one[2]])
	return out


## Every light, view and part of [param text] where an LDraw reader places it,
## each section's lines through every reference to it: {"lights": [[colour,
## at, aim, section]], "views": [[name, focus]], "parts": [[file, at]]}, the
## section "" for the model's own. In the file's coordinates, as LDraw's.
static func _composed(text: String) -> Dictionary:
	var sections: Dictionary = {}
	var order: Array = []
	var current: String = ""
	for raw: String in text.split("\n"):
		var line: String = raw.strip_edges()
		if LdrModel.section_word(line) == "FILE":
			current = line.substr(7).strip_edges().to_lower()
			if not sections.has(current):
				sections[current] = []
				order.append(current)
			continue
		if current.is_empty():
			current = "(main)"
			sections[current] = []
			order.append(current)
		(sections[current] as Array).append(line)
	var out: Dictionary = {"lights": [], "views": [], "parts": []}
	if not order.is_empty():
		_compose(sections, str(order[0]), Transform3D.IDENTITY, "", out, 0)
	return out


static func _compose(sections: Dictionary, name: String, at: Transform3D, section: String,
		out: Dictionary, depth: int) -> void:
	if depth > 8:
		return
	for line: String in sections[name]:
		if line.begins_with(META):
			var light: Variant = JSON.parse_string(line.substr(META.length()))
			if light is Dictionary:
				(out["lights"] as Array).append([str((light as Dictionary).get("colour", "")),
					at * _at(light), (at.basis * _aim(light)).normalized(), section])
		elif line.begins_with(VIEW_META):
			var view: Variant = JSON.parse_string(line.substr(VIEW_META.length()))
			if view is Dictionary:
				var focus: Array = (view as Dictionary).get("focus", [0, 0, 0])
				(out["views"] as Array).append([str((view as Dictionary).get("name", "")),
					at * Vector3(float(focus[0]), float(focus[1]), float(focus[2]))])
		elif line.begins_with("1 "):
			var words: PackedStringArray = line.split(" ", false)
			if words.size() < 15:
				continue
			var v: Array = []
			for n: int in range(2, 14):
				v.append(float(words[n]))
			var placed: Transform3D = at * Transform3D(Basis(Vector3(v[3], v[6], v[9]),
				Vector3(v[4], v[7], v[10]), Vector3(v[5], v[8], v[11])), Vector3(v[0], v[1], v[2]))
			var named: String = " ".join(words.slice(14)).to_lower()
			if sections.has(named):
				_compose(sections, named, placed, named, out, depth + 1)
			else:
				(out["parts"] as Array).append([named, placed.origin])


## Paste (Edit, Paste) put down beside the model: the part it put and what
## the status bar said.
func _pasted(builder: Builder) -> Dictionary:
	_shell.call("run", "paste")
	await _frames(10)
	var at: int = await _put_down(builder)
	var said: String = (_main.get("_bar") as ModelBar).status_text()
	await _frames(10)
	return {"at": at, "said": said}


## [param steps] undone one by one, then redone, each saved as [param tag]_
## and the next letter (or number) from [param first]: the marks of each.
func _undone_redone(tag: String, steps: int, first: String = "c") -> Array:
	var out: Array = []
	var next: int = first.unicode_at(0)
	for verb: String in ["undo", "redo"]:
		for _n: int in steps:
			_shell.call("run", verb)
			await _frames(10)
			out.append(await _saved_marks("%s_%s" % [tag, String.chr(next)]))
			next += 1
	return out


## Two copies of a lit Sub, as the app writes them: the first where its file
## has its parts, the second turned a quarter about up and moved. Its light
## at (100, -74, 0) shining +x, so the first copy's is at (100, -50, 0) in the
## model shining +x, and the second's at (-200, -50, -60) shining -z.
const APART_ONE := Vector3(100.0, -50.0, 0.0)
const APART_TWO := Vector3(-200.0, -50.0, -60.0)


func _r_gone_apart() -> void:
	var text: String = "\n".join(PackedStringArray(["0 FILE main.ldr", "0 Lamps",
		"0 Name: main.ldr", "0 Author: Brickworks", _light("point", [0, -60, 0]),
		"1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat", "0 !BRICKWORKS COPY 1",
		"1 16 0 24 0 1 0 0 0 1 0 0 0 1 sub.ldr", "0 !BRICKWORKS COPY 2",
		"1 16 -200 24 40 0 0 1 0 1 0 -1 0 0 sub.ldr", "0 NOFILE", "0 FILE sub.ldr", "0 Sub",
		"0 Name: sub.ldr", "0 Author: Brickworks",
		_light("point", [100, -74, 0], {"colour": SUB_GREEN, "aim": [1, 0, 0]}),
		_view_line(SUB_VIEW), "1 14 100 -24 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 4 120 -48 0 1 0 0 0 1 0 0 0 1 3003.dat", "0 NOFILE", ""]))
	await _opened(_put("gone_apart.mpd", text))
	var assemblies: Assemblies = _shell.get("assemblies")
	var paths: PackedStringArray = assemblies.paths()
	var said := PackedStringArray()
	var marks: Array = []
	var places: Array = []
	for path: String in ["Sub#2", "Sub#1"]:
		said.append("%s %s" % [path, await _taken_apart(path)])
		marks.append(await _saved_marks("gone_apart_%d" % marks.size()))
		places.append(_green_places("gone_apart_%d" % (marks.size() - 1)))
	for step: String in ["undo", "undo", "redo", "redo"]:
		_shell.call("run", step)
		await _frames(10)
		marks.append(await _saved_marks("gone_apart_%d" % marks.size()))
		places.append(_green_places("gone_apart_%d" % (marks.size() - 1)))
	var green: String = "L%s@" % SUB_GREEN
	var view: String = "V'%s'@sub" % SUB_VIEW
	var one: Array = ["L#ffffff@model", green + "model", green + "sub", view]
	var both: Array = ["L#ffffff@model", green + "model", green + "model"]
	var none: Array = ["L#ffffff@model", green + "sub", view]
	var want: Array = [one, both, one, none, one, both]
	var where: Array = [[APART_TWO], [APART_ONE, APART_TWO], [APART_TWO], [], [APART_TWO],
		[APART_ONE, APART_TWO]]
	var placed: bool = true
	for n: int in where.size():
		placed = placed and _at_places(places[n], where[n])
	var names: Array = []
	for n: int in want.size():
		names.append("gone_apart_%d" % n)
	var again: Array = await _reopened_marks(names)
	await _opened(ModelStore.SAVE_DIR + "gone_apart_1.mpd")
	var lit: Array = []
	for light: Dictionary in _in_file():
		lit.append(_at(light))
	_check("a lit Sub's two copies (%s) taken apart one by one: %s; each copy's light where it was, "
		% [paths, " | ".join(said)] + "the model's now, its view gone with the last; undone twice "
		+ "and redone twice, saved after each %s, the lights at %s; each opened and saved again "
		% [marks, places] + "the same %s; opened, the model lights %s" % [again, lit],
		said.size() == 2 and said[0].contains("its light went with its parts")
		and not said[0].contains("saved view") and said[1].contains("its light went with its parts")
		and said[1].contains("its saved view went with it") and _same_marks(marks, want)
		and _same_marks(again, want) and placed and lit.size() == 3)


func _view_line(name: String) -> String:
	return VIEW_META + JSON.stringify({"name": name, "yaw": 10, "pitch": -20, "distance": 300,
		"focus": [0, 0, 0]})


func _select(assemblies: Assemblies, path: String) -> void:
	var selection: Dictionary = {}
	for id: int in assemblies.ids_under(path):
		selection[id] = true
	(_main.get("_builder") as Builder).selection = selection


## The copy at [param path] taken apart as a person does (Ungroup), and what
## the status bar said.
func _taken_apart(path: String) -> String:
	_select(_shell.get("assemblies"), path)
	_shell.call("run", "leave_submodel")
	await _frames(10)
	return (_main.get("_bar") as ModelBar).status_text()


## A session's call, as the connector answers it (CommandSocket: one step).
var _sent: int = 0


func _mcp(tool: String, input: Dictionary) -> String:
	_sent += 1
	var socket: CommandSocket = (_main.get("_connector") as ClaudeConnector).rpc
	var answer: Variant = await socket.answer_rpc({"jsonrpc": "2.0", "id": _sent,
		"method": "tools/call", "params": {"name": tool, "arguments": input}})
	await _frames(10)
	var out := PackedStringArray()
	for block: Variant in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		out.append(str((block as Dictionary).get("text", "")))
	return " ".join(out)


## What was held put down beside the model, as a click puts it.
func _put_down(builder: Builder) -> int:
	var carry: Carry = builder.carrying
	var low := Vector3(INF, INF, INF)
	var high := -low
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			low = low.min(brick.transform.origin)
			high = high.max(brick.transform.origin)
	carry.stand_where_lifted(builder.lattice, builder)
	carry.pin()
	for k: int in 6:
		var by := Vector3(high.x - low.x + 4.0 * BrickLattice.STUD * (k + 1), 0.0, 0.0)
		if carry.show_moved(Transform3D(Basis.IDENTITY, by), builder.lattice, builder):
			var put: int = builder.place()
			await _frames(4)
			builder.cancel_carry()
			return put
	builder.cancel_carry()
	return 0


## Saved as [param name], each light (by its colour) and view (by its name) of
## the file and the section it is in, sorted: "L#rrggbb@sub", "V'name'@sub",
## the model's own section "model".
func _saved_marks(name: String) -> PackedStringArray:
	var path: String = ModelStore.SAVE_DIR + name + ".mpd"
	_main.call("save_model", path)
	return _marks(FileAccess.get_file_as_string(path))


## Each of [param names] (saved by [method _saved_marks]) opened and saved
## again, written whole: its marks.
func _reopened_marks(names: Array) -> Array:
	var out: Array = []
	for name: String in names:
		await _opened(ModelStore.SAVE_DIR + name + ".mpd")
		out.append(await _saved_marks(name + "_again"))
	return out


static func _marks(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var own: int = LdrModel.main_end(text)
	var section: String = "model"
	var colour := RegEx.create_from_string("\"colour\":\"(#[0-9a-fA-F]{6})\"")
	var named := RegEx.create_from_string("\"name\":\"([^\"]*)\"")
	var at: int = 0
	for line: String in text.split("\n"):
		if at >= own and LdrModel.section_word(line) == "FILE":
			section = line.strip_edges().substr(6).strip_edges().to_lower().trim_suffix(".ldr")
		at += line.length() + 1
		if line.begins_with(META):
			var found: RegExMatch = colour.search(line)
			out.append("L%s@%s" % [found.get_string(1) if found != null else "?", section])
		elif line.begins_with(VIEW_META):
			var found: RegExMatch = named.search(line)
			out.append("V'%s'@%s" % [found.get_string(1) if found != null else "?", section])
	out.sort()
	return out


static func _same_marks(got: Array, want: Array) -> bool:
	if got.size() != want.size():
		return false
	for n: int in got.size():
		var wanted := PackedStringArray(want[n])
		wanted.sort()
		if PackedStringArray(got[n]) != wanted:
			return false
	return true


## Where each light of the sub-model's colour is in the model's own lines of
## saved file [param name], and the way it shines: [at, aim] each.
func _green_places(name: String) -> Array:
	var text: String = FileAccess.get_file_as_string(ModelStore.SAVE_DIR + name + ".mpd")
	var out: Array = []
	for line: String in _lines_of(text.substr(0, LdrModel.main_end(text))):
		var light: Variant = JSON.parse_string(line.substr(META.length()))
		if light is Dictionary and str((light as Dictionary).get("colour", "")) == SUB_GREEN:
			out.append([_at(light), _aim(light)])
	return out


## Whether [param places] (from [method _green_places]) are [param wanted],
## in any order, each shining +x at [constant APART_ONE] and -z at [constant
## APART_TWO].
static func _at_places(places: Array, wanted: Array) -> bool:
	if places.size() != wanted.size():
		return false
	for want: Vector3 in wanted:
		var aim: Vector3 = Vector3(1, 0, 0) if want == APART_ONE else Vector3(0, 0, -1)
		var found: bool = false
		for place: Array in places:
			if (place[0] as Vector3).distance_to(want) < 0.01 \
					and (place[1] as Vector3).distance_to(aim) < 0.0001:
				found = true
		if not found:
			return false
	return true


## The app's own MPD (or [param whose]'s): the model's lamp in the model, and
## a sub-model "Sub" with [param sub_light] and [param sub_view] of its own.
func _lit_sub(whose: String, sub_light: String, sub_view: String) -> String:
	return "\n".join(PackedStringArray(["0 FILE main.ldr", "0 Lit sub", "0 Name: main.ldr",
		"0 Author: " + whose, _light("point", [0, -60, 0]), "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 1 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 16 100 0 0 1 0 0 0 1 0 0 0 1 sub.ldr",
		"0 NOFILE", "0 FILE sub.ldr", "0 Sub", "0 Name: sub.ldr", "0 Author: " + whose, sub_light,
		sub_view, "1 14 0 0 0 1 0 0 0 1 0 0 0 1 3003.dat", "0 NOFILE", ""]))


## The path of the copy of [param definition] in the model.
static func _path_named(assemblies: Assemblies, definition: String) -> String:
	for path: String in assemblies.paths():
		if Assemblies.definition(Assemblies.leaf(path)) == definition:
			return path
	return ""


## Saved as the change left it, then undone and saved, then redone and saved
## (named [param name]), each file's sub-model light and view looked for in
## the section of [param sections] (in that order): [whether each was in it
## once, the file's one copy of each], [whether the model kept its lamp
## alone in its own lines].
func _saved_through(name: String, sections: Array) -> Array:
	var in_section: Array = []
	var lamp_alone: Array = []
	for n: int in 3:
		if n == 1:
			_shell.call("run", "undo")
			await _frames(5)
		elif n == 2:
			_shell.call("run", "redo")
			await _frames(5)
		var saved: String = ModelStore.SAVE_DIR + "%s_%d.mpd" % [name, n]
		_main.call("save_model", saved)
		var text: String = FileAccess.get_file_as_string(saved)
		var section: String = _section_of(text, str(sections[n]))
		in_section.append(text.count(SUB_GREEN) == 1 and text.count(SUB_VIEW) == 1
			and section.contains(SUB_GREEN) and section.contains(SUB_VIEW))
		var own: String = text.substr(0, LdrModel.main_end(text))
		lamp_alone.append(_lines_of(own).size() == 1 and not own.contains(SUB_GREEN)
			and not own.contains(SUB_VIEW))
	return [in_section, lamp_alone]


## The lines of [param text]'s section [param file] (from its 0 FILE line to
## the next), "" when it has none.
static func _section_of(text: String, file: String) -> String:
	var out := PackedStringArray()
	var inside: bool = false
	for line: String in text.split("\n"):
		if LdrModel.section_word(line) == "FILE":
			inside = line.strip_edges().to_lower().ends_with(" " + file)
		if inside:
			out.append(line)
	return "\n".join(out)


## A value is rounded as a file keeps it before it is checked: a strength or
## a panel's size that rounds to 0 is refused with why, and the two lights
## saved come back as two.
func _r_rounded() -> void:
	_main.call("clear_model")
	await _frames(10)
	for n: int in 3:
		_world.add_brick("3001", 4, Transform3D(Basis.IDENTITY, Vector3(n * 80.0, 24.0, 0.0)))
	_store.touch()
	await _frames(3)
	await _tools.run("light_model", {"op": "add", "kind": "spot"})
	var faint: String = str(await _tools.run("light_model", {"op": "change", "number": 1,
		"strength": 0.0004}))
	await _tools.run("light_model", {"op": "add", "kind": "area"})
	var thin: String = str(await _tools.run("light_model", {"op": "change", "number": 2,
		"size": 0.0004}))
	var kept: Array = _in_file()
	_check("strength 0.0004 and a panel 0.0004 across, which a file keeps as 0, are refused with "
		+ "why: %s / %s" % [faint.left(70), thin.left(60)], faint.begins_with("That is no light: its strength")
		and thin.begins_with("That is no light: its size") and kept.size() == 2
		and float(kept[0]["strength"]) > 0.0 and float(kept[1]["size"]) > 0.0)
	var saved: String = ModelStore.SAVE_DIR + "rounded.ldr"
	_main.call("save_model", saved)
	await _opened(saved)
	_check("...two lights saved come back as %d" % _scene().size(), _scene().size() == 2)


## At most four suns: a fifth refused with why, over MCP and in Render, and
## a file's fifth kept in it unread.
func _r_suns() -> void:
	_main.call("clear_model")
	await _frames(10)
	_world.add_brick("3001", 4, Transform3D(Basis.IDENTITY, Vector3(0.0, 24.0, 0.0)))
	_store.touch()
	await _frames(3)
	var said: Array = []
	for n: int in 5:
		said.append(str(await _tools.run("light_model", {"op": "add", "kind": "directional"})))
	var suns: int = _in_file().size()
	_check("over MCP, four suns put in and a fifth refused with why: %s" % str(said[4]).left(110),
		suns == 4 and str(said[4]).contains("at most 4 suns"))
	_shell.call("run", "render")
	await _frames(6)
	var dialog: Node = _main.get("_render")
	var controls: Dictionary = dialog.call("controls_by_name")
	dialog.call("open")
	await _frames(3)
	var sun: Button = controls.get("render_lamp_add_directional")
	var bulb: Button = controls.get("render_lamp_add_point")
	_check("in Render, Sun cannot be added past four, and says why: %s" % sun.tooltip_text.left(70),
		sun.disabled and sun.tooltip_text.contains("at most 4 suns") and not bulb.disabled)
	(controls["render_close"] as Button).pressed.emit()
	await _frames(3)
	var lines := PackedStringArray()
	for n: int in 5:
		lines.append(_light("directional", [0, -100, 0], {"aim": [cos(n), 1, sin(n)]}))
	var path: String = _put("suns.ldr", "0 Five suns\n0 Name: suns.ldr\n" + "\n".join(lines)
		+ "\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n")
	var note: String = await _opened(path)
	var saved: String = ModelStore.SAVE_DIR + "suns_saved.ldr"
	_main.call("save_model", saved)
	_check("a file's five suns: %d read, the fifth kept (%d lines saved), and said: %s" % [
		_scene().size(), _lines_of(FileAccess.get_file_as_string(saved)).size(),
		note.get_slice(" — ", 2).left(40)], _scene().size() == 4
		and _lines_of(FileAccess.get_file_as_string(saved)).size() == 5
		and note.contains("at most 4 suns"))


## Words of the wrong kind over MCP: refused in words, never stopped by an
## error, nothing changed.
func _r_types() -> void:
	_scene_set([])
	await _tools.run("light_model", {"op": "add", "kind": "point"})
	var before: Array = _in_file()
	var said := PackedStringArray()
	var calls: Array = [{"op": "change", "number": [1]}, {"op": "change", "number": {}},
		{"op": "change", "number": null}, {"op": "change", "number": 1.5},
		{"op": "add", "over": [{}]}, {"op": "add", "over": [1e300]}, {"op": "add", "over": [null]},
		{"op": "remove", "number": "x"}]
	for input: Dictionary in calls:
		said.append(str(await _tools.run("light_model", input)))
	var worded: bool = true
	for words: String in said:
		worded = worded and words.length() > 10 and words.contains("nothing changed")
	_check("light_model given numbers of the wrong kind answers each in words: %s" % said[0].left(60)
		+ " / " + said[4].left(60), worded and _same(_in_file(), before))


## Render's Which never changes a light other than the one it shows: the
## lights changed elsewhere, it lists them again first.
func _r_dialog() -> void:
	_scene_set([])
	await _tools.run("light_model", {"op": "add", "kind": "point", "strength": 1})
	await _tools.run("light_model", {"op": "add", "kind": "spot", "strength": 2})
	_shell.call("run", "render")
	await _frames(6)
	var dialog: Node = _main.get("_render")
	dialog.call("open")
	await _frames(3)
	var which: OptionButton = dialog.get("_lamp")
	which.select(0)
	dialog.call("_show_lamp")
	await _frames(2)
	# The first taken out elsewhere while Render shows it (as light_model, an
	# undo or another side of Build together puts the model's lights), and a
	# drag in the same frame, before Render has drawn again.
	_scene_set(_scene().slice(1))
	dialog.call("_change_lamp", {"strength": 7.0})
	var left: Array = _in_file()
	await _frames(4)
	_check("a light taken out elsewhere while Render shows it: a drag at once changes no other "
		+ "light (the one left at strength %s, 2), and Which lists %d" % [
		str(left[0]["strength"]) if not left.is_empty() else "-", which.item_count],
		left.size() == 1 and is_equal_approx(float(left[0]["strength"]), 2.0)
		and which.item_count == 1)
	dialog.call("_change_lamp", {"strength": 3.0})
	_check("...and once listed again, a drag changes the light shown: %s" % str(
		_in_file()[0]["strength"]), is_equal_approx(float(_in_file()[0]["strength"]), 3.0))
	var controls: Dictionary = dialog.call("controls_by_name")
	(controls["render_close"] as Button).pressed.emit()
	await _frames(3)


## The designer at work refuses what changes the model, not what only reads it.
func _r_gate() -> void:
	var assistant: Node = _main.get("_assistant")
	assistant.set("_busy", true)
	var listing: String = _tools.refusal("light_model", {"op": "list"})
	var bare: String = _tools.refusal("light_model", {})
	var adding: String = _tools.refusal("light_model", {"op": "add"})
	assistant.set("_busy", false)
	_check("while the designer builds, light_model's list is let through and its add is not: "
		+ "\"%s\" / \"%s\"" % [listing.left(40), adding.left(40)], listing.is_empty()
		and bare.is_empty() and not adding.is_empty())


## 200,000 light lines that are no lights: opened no slower than the same
## file of any other meta command this build has no use for ([constant
## JUNK_SLOWER]), and kept; saved within [constant JUNK_SAVE] of the same
## file of comments as long as its lines (lreview measured 2.9 times short
## comments, from the lights' own walk over the text's lines: the open's
## reading answers a save now), and said beside it against short comments
## and the other meta. Each open and save as a person's (main's), three of each,
## taken in turn, the median.
func _r_junk() -> void:
	var body: String = "1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
	var made: Dictionary = {"junk": META + "x", "comments": "0 // x",
		"other metas": "0 !BRICKWORKS FOO x",
		"comments as long": "0 // " + "x".repeat((META + "x").length() - 5)}
	var files: Dictionary = {}
	for which: String in made:
		var lines := PackedStringArray(["0 " + which])
		for n: int in 200000:
			lines.append(made[which])
		files[which] = _put(which.replace(" ", "_") + ".ldr", "\n".join(lines) + "\n" + body)
	var took: Dictionary = {}
	var saves: Dictionary = {}
	for which: String in made:
		took[which] = []
		saves[which] = []
	# Each save a file of its own: each open is another model, and a save over
	# the last one's file is refused (a saved model that is not this one,
	# 629e94284), so every save after the first timed a refusal and the last
	# kept none.
	var saved: String = ModelStore.SAVE_DIR + "junk_saved_0.ldr"
	var written: int = 0
	# A save first, before any is timed: the session's first wrote 6 s.
	_main.call("_open", files["comments"])
	await _frames(30)
	_main.call("save_model", saved)
	var turns: Array = ["comments", "junk", "other metas", "comments as long",
			"comments as long", "other metas", "junk", "comments",
			"comments", "junk", "other metas", "comments as long"]
	for n: int in turns.size():
		var which: String = turns[n]
		_main.call("clear_model")
		await _frames(10)
		var started: int = Time.get_ticks_msec()
		_main.call("_open", files[which])
		(took[which] as Array).append(Time.get_ticks_msec() - started)
		await _frames(30)
		saved = ModelStore.SAVE_DIR + "junk_saved_%d.ldr" % (n + 1)
		started = Time.get_ticks_msec()
		if bool(_main.call("save_model", saved)):
			written += 1
		(saves[which] as Array).append(Time.get_ticks_msec() - started)
		await _frames(10)
	_check("each of the %d timed saves written (%d)" % [turns.size(), written], written == turns.size())
	var opens: Dictionary = {}
	var saving: Dictionary = {}
	for which: String in made:
		opens[which] = _median(took[which])
		saving[which] = _median(saves[which])
	_main.call("_open", files["junk"])
	await _frames(30)
	saved = ModelStore.SAVE_DIR + "junk_saved_last.ldr"
	_main.call("save_model", saved)
	var kept: int = FileAccess.get_file_as_string(saved).count("\n" + META + "x")
	_check("200,000 light lines that are no lights open in %.0f ms against %.0f ms for 200,000 "
		% [opens["junk"], opens["other metas"]] + "of another meta (%s and %s), %.2f times, at most "
		% [str(took["junk"]), str(took["other metas"]), opens["junk"] / maxf(opens["other metas"],
		1.0)] + "%.1f; saved, %d kept" % [JUNK_SLOWER, kept],
		opens["junk"] <= opens["other metas"] * JUNK_SLOWER and kept == 200000)
	_check("...saved in %.0f ms against %.0f ms for 200,000 comments as long as its lines (%s and %s), %.2f times, at most %.1f"
		% [saving["junk"], saving["comments as long"], str(saves["junk"]), str(saves["comments as long"]),
		saving["junk"] / maxf(saving["comments as long"], 1.0), JUNK_SAVE],
		saving["junk"] <= saving["comments as long"] * JUNK_SAVE)
	print("        against short comments %.0f ms (%s): %.2f times; the other "
		% [saving["comments"], str(saves["comments"]), saving["junk"]
		/ maxf(saving["comments"], 1.0)] + "meta %.0f ms (%s): %.2f times; opened, "
		% [saving["other metas"], str(saves["other metas"]), saving["junk"]
		/ maxf(saving["other metas"], 1.0)] + "comments %.0f ms (%s): %.2f times" % [
		opens["comments"], str(took["comments"]), opens["junk"] / maxf(opens["comments"], 1.0)])
	_main.call("clear_model")
	await _frames(10)


static func _median(values: Array) -> float:
	var sorted_values: Array = values.duplicate()
	sorted_values.sort()
	return float(sorted_values[sorted_values.size() / 2]) if not sorted_values.is_empty() else 0.0


# -- the model's suns and bulbs, on this renderer -----------------------------------------
# lreview's measures: the car under 0 to 4 suns of strength 0.3 from round it,
# the picture's mean, in the studio's light and the Dark light; a grid of 576
# neon bricks, and of white ones, in the dark with and without 8 bulbs round
# it, the floor at its left.


func _measures(traced: bool) -> void:
	var method: String = RenderingServer.get_current_rendering_method()
	print("  the model's suns and bulbs (%s)" % method)
	_main.call("clear_model")
	await _frames(30)
	_main.call("_open", "res://models/car.ldr")
	await _frames(400)
	(_main.get("_builder") as Builder).hide_preview()
	var box: AABB = _world.model_bounds()
	var suns: Array = []
	for n: int in 4:
		var angle: float = TAU * n / 8.0
		var sun: Dictionary = _lights.call("made", "directional", box,
			Vector3(cos(angle), -0.6, sin(angle)))
		sun["strength"] = 0.3
		suns.append(sun)
	var means: Dictionary = {}
	for case: Array in [["studio", RenderSettings.Quality.QUICK], ["dark", RenderSettings.Quality.QUICK],
			["studio good", RenderSettings.Quality.GOOD]]:
		var line: Array = []
		for count: int in 5:
			_scene_set(suns.slice(0, count))
			var settings := _measure_settings(case[1], Vector2i(640, 360))
			settings.lighting = str(case[0]).get_slice(" ", 0)
			await _render.render(_world, settings)
			var image: Image = await _render.render(_world, settings)
			line.append(snappedf(_mean(image, 2), 0.1))
			if count == 4:
				image.save_png(OUT + "suns_%s_4_%s.png" % [str(case[0]).replace(" ", "_"), method])
		means[case[0]] = line
		var each: bool = true
		for n: int in range(1, 5):
			each = each and float(line[n]) > float(line[n - 1]) + 0.5
		_check("%s: the car's mean under 0 to 4 suns %s, each adding light" % [case[0], str(line)],
			each)
	_scene_set([])
	for colour: int in [42, 15]:
		_main.call("clear_model")
		await _frames(30)
		for x: int in 24:
			for z: int in 24:
				_world.add_brick("3005", colour if colour != 42 else (42 if (x + z) % 2 == 0 else 38),
					Transform3D(Basis.IDENTITY, Vector3(x * 20.0, 24.0, z * 20.0)))
		await _frames(30)
		var grid: AABB = _world.model_bounds()
		var bulbs: Array = []
		for n: int in 8:
			var angle: float = TAU * n / 8.0
			bulbs.append(_lights.call("made", "point", AABB(grid.position + Vector3(cos(angle), 0,
				sin(angle)) * grid.size.x * 0.4, grid.size * 0.5)))
		# The picture's mean and the floor at its left and its right, as
		# lreview measured them, without the bulbs and with them.
		var floors: Array = []
		var sides: Array = []
		for lit: Array in [[], bulbs]:
			_scene_set(lit)
			var settings := _measure_settings(RenderSettings.Quality.QUICK, Vector2i(1280, 720))
			settings.lighting = "dark"
			await _render.render(_world, settings)
			var image: Image = await _render.render(_world, settings)
			var floor_sum: float = 0.0
			var right_sum: float = 0.0
			for y: int in range(100, 480, 4):
				for x: int in range(0, 300, 4):
					floor_sum += image.get_pixel(x, y).get_luminance()
				for x: int in range(1000, 1280, 4):
					right_sum += image.get_pixel(x, y).get_luminance()
			floors.append(floor_sum / (75.0 * 95.0) * 255.0)
			sides.append([snappedf(_mean(image, 4), 0.1), snappedf(float(floors.back()), 0.1),
				snappedf(right_sum / (70.0 * 95.0) * 255.0, 0.1)])
			image.save_png(OUT + "grid_%s_%s_%s.png" % ["neon" if colour == 42 else "white",
				"bulbs" if not lit.is_empty() else "dark", method])
		_check("%s grid in the dark: 8 bulbs raise the floor at its left from %.1f to %.1f" % [
			"a neon" if colour == 42 else "a white", floors[0], floors[1]],
			float(floors[1]) >= float(floors[0]) + 3.0)
		if colour == 42:
			# The glow kept its own lights: given to the bulbs on Compatibility,
			# the mean fell 177.6 to 117.6 and the far floor went black.
			var none: Array = sides[0]
			var eight: Array = sides[1]
			means["neon"] = sides
			_check("the neon grid's mean and its far floor with 8 bulbs %s within 10%% of "
				% str(eight) + "no bulbs %s (mean, floor left, floor right)" % str(none),
				absf(float(eight[0]) - float(none[0])) <= 0.1 * float(none[0])
				and absf(float(eight[2]) - float(none[2])) <= 0.1 * float(none[2]))
	_scene_set([])
	var against: String = _argument("--means")
	if method == "forward_plus" and not against.is_empty():
		var file: FileAccess = FileAccess.open(against, FileAccess.WRITE)
		file.store_string(JSON.stringify(means))
		file.close()
	elif method == "gl_compatibility" and not against.is_empty():
		var forward: Variant = JSON.parse_string(FileAccess.get_file_as_string(against))
		if not forward is Dictionary or not (forward as Dictionary).has("dark") \
				or not (forward as Dictionary).has("neon"):
			_check("Forward+'s means to match, from %s" % against, false)
		else:
			for count: int in [1, 4]:
				var here: float = float(means["dark"][count])
				var there: float = float(forward["dark"][count])
				_check("Dark, %d sun%s: %.1f here, %.1f under Forward+, %.0f%% apart (15%% at most)"
					% [count, "" if count == 1 else "s", here, there,
					absf(here - there) / there * 100.0], absf(here - there) <= 0.15 * there)
			for n: int in 2:
				var here: Array = means["neon"][n]
				var there: Array = forward["neon"][n]
				var apart: float = 0.0
				for k: int in 3:
					apart = maxf(apart, absf(float(here[k]) - float(there[k])) / float(there[k]))
				_check("the neon grid %s: %s here, %s under Forward+ (mean, floor left, floor "
					% ["with 8 bulbs" if n == 1 else "in the dark", str(here), str(there)]
					+ "right), %.0f%% apart at most (10%%)" % (apart * 100.0), apart <= 0.1)


func _measure_settings(quality: int, size: Vector2i) -> RenderSettings:
	var settings := RenderSettings.new()
	settings.quality = quality
	settings.size = size
	settings.view = "hero"
	settings.seed = 1
	return settings


## A picture's mean luminance, of 255, every [param step]th pixel each way.
static func _mean(image: Image, step: int) -> float:
	var sum: float = 0.0
	var count: int = 0
	for y: int in range(0, image.get_height(), step):
		for x: int in range(0, image.get_width(), step):
			sum += image.get_pixel(x, y).get_luminance()
			count += 1
	return sum / maxf(count, 1.0) * 255.0
