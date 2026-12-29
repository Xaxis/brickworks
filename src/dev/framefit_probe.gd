## In Simple the model sits in the middle of the room the bars leave, as large
## as that room takes, and nothing lies across it (framefit, framefit2).
##
##   godot --path . --resolution 940x940 --script src/dev/framefit_probe.gd -- --pictures=DIR
##
## (the tablets: framefit_tablet_probe, or PROBE_SIZE=1180x1180 and --tablet).
##
## On an iPad in Simple (1180 x 820) the month's challenge lay across the 3D
## view under Save and Share, and a house's top bricks were under it
## (ipadtap's pictures). framefit framed the model clear of the bars, but by
## its box: the house was drawn low and small, a quarter of the room empty
## over it, and Simple's line of what a finger does next lay across its base
## plate (the lead's look, framefit2's brief). Here, measured by what is drawn:
## laid out as a browser of each size lays the studio out (railfit's way: the
## window sized inside Xvfb's larger screen, the browser's scale set), phones
## at 375 x 667, 390 x 844, 430 x 932 and 844 x 390, or with --tablet 820 x
## 1180 and 1180 x 820, in Simple, for a small model (one brick on the new
## sketch's plate), a tall one (a tower of 24 bricks) and the house (346-2,
## opened as a file), after Fit with the month's challenge shown and not and a
## notice shown and not:
##   - the model's picture is found by pixels: the 3D view drawn without the
##     2D over it, with the model and its plate and without them; what
##     differs is the model's mask;
##   - "measure" lines: the share of the mask under each thing drawn over the
##     view (Save, Share, Fit, Undo, Redo, Turn, Copy, Delete and the bin
##     where shown, the notices or a notice's line, the empty plate's offers,
##     Describe it's field, a set's step bar, Simple's line of what a finger
##     does next), under the header or the tray, or at the window's edge;
##     none of it may be under what spans the view (the header, the tray,
##     the notices or their line, a step bar, Describe it's field) or at the
##     edge, and under what floats over it only where the model is larger
##     than the room they leave: kept at its size, they lie over its edge
##     (framefit3: shrunk to clear them, the empty plate at 390 x 844 with
##     text at 130% was a third of the width across). Which it is, the
##     camera says (CadCamera.kept_size); that the kept size is no smaller
##     than before framefit2, framesize_probe measures;
##   - the room left free: the model's room less all of those, Simple's line
##     taking its band (from the line to the room's foot, or from the room's
##     top to the line where it hangs under the bars); of the clear rects in
##     it, the one the picture is drawn largest in. How far the picture's
##     middle is from that rect's ("off"), which must be within [constant
##     FEW] points each way, and how much of it the picture fills ("fill", the
##     larger of its share across and down);
##   - "came" lines: the challenge and a notice coming after the fit, the view
##     untouched, the model framed again clear of them;
##   - at the first size, a finger held down as they come: the view stays
##     where it is while the finger is down, and once it is lifted the model
##     is framed clear of them.
## A "MEASURE|" line per measure for a comparison of trees (the same probe run
## on another tree). Pictures in --pictures=DIR (user://framefit unless named)
## at 390 x 844, 820 x 1180 and 1180 x 820, the house with the challenge
## shown. Exits 1 when a check fails.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")

const TODAY := "2026-12-02"
const SET_FILE := "res://vendor/omr/files/346-2.mpd"
const NOTICE := "The model you were working on could not be opened, so it was kept as it was: " \
	+ "it is in Files, Recovered, under its own name."
const PHONES: Array[Vector2i] = [Vector2i(375, 667), Vector2i(390, 844), Vector2i(430, 932), Vector2i(844, 390)]
const TABLETS: Array[Vector2i] = [Vector2i(820, 1180), Vector2i(1180, 820)]
const PICTURED: Array[Vector2i] = [Vector2i(390, 844), Vector2i(820, 1180), Vector2i(1180, 820)]
## How far, in points, the picture's middle may be from the free room's.
const FEW := 8.0
## A pixel is the model's where the view with it and without it differ by
## more than this (the three channels' differences added, of 765).
const DIFFERS := 36
## Every second pixel each way is read.
const STEP := 2
## The least a clear rect is across and down (a fingertip).
const LEAST := 44.0
## What spans the view: nothing of the model may be under it. The rest
## floats over the view (framesize_probe's split).
const SPANNING: PackedStringArray = ["header", "tray", "notices", "notice_line", "step bar", "ask"]
const WATCHDOG := 2400.0


## api/people.js as it answers the challenge's line: the month's challenge,
## its rules, nothing entered yet (phonechrome_probe's).
class ChallengeShared extends SharedModels:
	var challenge: Variant = null

	func _fetch(path: String, _method: int, _token: String, _body: String, _seconds: float = 90.0) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		if path.begins_with("/api/people?op=challenge_rules"):
			return _wire(200, {"ready": true, "challenge": challenge})
		if path.begins_with("/api/people?op=challenge_entry"):
			return _wire(200, {"entry": null})
		return _wire(404, {"error": "not here"})

	static func _wire(code: int, body: Dictionary) -> Dictionary:
		return {"code": code, "body": JSON.parse_string(JSON.stringify(body))}


var _main: Node
var _simple: Control
var _camera: CadCamera
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _bar: ModelBar
var _line: Control
var _notice: Control
var _tablet: bool = false
var _pictures: String = "user://framefit"
var _models: PackedStringArray = ["small", "tall", "house"]
var _failures: int = 0
var _checks: int = 0
var _size: Vector2i = Vector2i.ZERO
var _fingered: bool = false
## By size: the worst share under something after Fit, the worst middle off,
## the least fill; and after the bars came.
var _worst: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("framefit_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("framefit_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg == "--tablet":
			_tablet = true
		elif arg.begins_with("--models="):
			_models = arg.trim_prefix("--models=").split(",", false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var sizes: Array[Vector2i] = TABLETS if _tablet else PHONES
	root.size = sizes[0]
	await _frames(4)
	Phone._on = 1
	Phone._wide = _tablet
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	root.content_scale_factor = _factor(sizes[0])
	await process_frame
	var fake := ChallengeShared.new()
	fake.challenge = {"id": 78, "title": "Winter village",
		"brief": "A village in the snow.", "starts_on": "2026-12-01",
		"ends_on": "2026-12-31", "entries_until": null, "entering": true, "test": false,
		"page": "https://brickworks.diy/challenge?id=78",
		"rules": {"most_parts": null, "set": null, "tested": false}, "rules_said": []}
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_shared", fake)
	_main.set("challenge_today_for_probe", TODAY)
	# The line itself is what this checks: standing, as before its note.
	_main.set("challenge_line_stands", true)
	root.add_child(_main)
	for _n: int in 2400:
		await process_frame
		if bool(_main.get("_built")):
			break
	if not bool(_main.get("_built")):
		_ok(false, "the app came up")
		_finish()
		return
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	var phone: Node = _main.get("_phone")
	if phone != null:
		phone.set("holds_scale", true)
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	_camera = _main.get("_camera")
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_store.keeps = false
	_bar = _main.get("_bar")
	_notice = _main.get("_restore_notice")
	_ok(bool(_main.call("use_controls", &"simple")), "Simple chosen in the header")
	await _frames(40)
	_simple = _main.get("_simple")
	if not _ok(_simple != null and _simple.is_visible_in_tree(), "Simple's layer is up"):
		_finish()
		return
	# On a phone the challenge's line is a chip of the row a touch screen
	# gathers its notices in, folded in Simple to a notice's line: shown, not
	# drawn where it was made.
	for _n: int in 900:
		await process_frame
		var made: Variant = _main.get("_challenge_line")
		if made is Control and (made as Control).visible and (made as Control).is_inside_tree():
			_line = made
			break
	if not _ok(_line != null, "the month's challenge came up"):
		_finish()
		return
	for model: String in _models:
		if not await _build(model):
			continue
		for size: Vector2i in sizes:
			await _lay(size)
			await _states(model)
			await _came_after(model)
			if not _fingered:
				_fingered = true
				await _finger_down(model)
	_summary()
	_finish()


func _factor(size: Vector2i) -> float:
	if _tablet:
		return Phone.tablet_factor(float(size.x), float(size.y))
	var main_script: GDScript = load("res://src/main.gd")
	return main_script.sized_factor(float(size.x), float(size.y), true, 1.0, true)


func _lay(size: Vector2i) -> void:
	_size = size
	root.size = size
	await _frames(2)
	root.content_scale_factor = _factor(size)
	await _frames(40)
	var window: Rect2 = root.get_visible_rect()
	print("\nframefit: %d x %d, %d x %d points, the model's room %s" % [size.x, size.y,
		roundi(window.size.x), roundi(window.size.y), _said(_simple.call("model_room", window))])


# -- the models ------------------------------------------------------------------------


func _build(model: String) -> bool:
	print("\nframefit: the %s model" % model)
	await _bars(false, false)
	if model == "house":
		_main.call("clear_model")
		await _frames(10)
		var text: String = FileAccess.get_file_as_string(SET_FILE)
		await _bar.open_text_with_progress(text, "346-2")
		for _n: int in 1800:
			if not _store.laying:
				break
			await process_frame
		await _frames(120)
		var floor: FloorLayer = _main.get("_floor")
		print("framefit: 346-2's floor %s, area %s, own plates %d; Simple's world box %s, built %s" % [
			_store.model_floor.kind, floor.area, floor.own_plates().size(), _simple.call("world_box"),
			_main.call("_model_bounds")])
		return _ok(_world.brick_count() > 100, "346-2 opened in Simple (%d parts)" % _world.brick_count())
	_main.call("clear_model")
	await _frames(10)
	_simple.call("new_sketch")
	await _frames(20)
	var levels: int = 1 if model == "small" else 24
	for level: int in levels:
		_put("3001", 4 if level % 2 == 0 else 14, Vector3(0, 24 + 24 * level, 0))
	await _frames(20)
	return _ok(_world.brick_count() >= levels, "the %s model built (%d parts, the plate among them)"
		% [model, _world.brick_count()])


func _put(part: String, colour: int, at: Vector3) -> int:
	var where := Transform3D(Basis.IDENTITY, at)
	var brick_id: int = _world.add_brick(part, colour, where)
	_builder.register(brick_id, part, where)
	return brick_id


# -- the bars --------------------------------------------------------------------------


## The month's challenge and a notice shown or not.
func _bars(challenge: bool, notice: bool) -> void:
	if _line != null and _line.visible != challenge:
		_line.visible = challenge
	if _notice != null:
		if notice and not _notice.visible:
			_notice.call("tell", NOTICE)
		elif not notice and _notice.visible:
			_notice.call("dismiss")
	_main.call("_show_notices")
	await _frames(12)


func _states(model: String) -> void:
	for challenge: bool in [false, true]:
		for notice: bool in [false, true]:
			await _bars(challenge, notice)
			_simple.call("fit")
			await _still()
			var label: String = "%s, challenge %s, notice %s" % [model, "shown" if challenge else "not",
				"shown" if notice else "not"]
			var got: Dictionary = await _measure("after Fit", label)
			_judge(got, "%dx%d %s after Fit" % [_size.x, _size.y, label])
			_keep_worst("after", got)
			if challenge and not notice and model == "house" and PICTURED.has(_size):
				await _pic("%dx%d_house_challenge" % [_size.x, _size.y])


## Fitted with nothing over the view, then the challenge and a notice come
## with the view untouched: framed again clear of them.
func _came_after(model: String) -> void:
	await _bars(false, false)
	_simple.call("fit")
	await _still()
	await _bars(true, true)
	await _frames(20)
	await _still()
	var got: Dictionary = await _measure("came after Fit", "%s, the challenge and a notice" % model)
	_judge(got, "%dx%d %s: the challenge and a notice came after Fit" % [_size.x, _size.y, model])
	_keep_worst("came", got)


## A finger down on the sky beside the model as the bars come: nothing moves
## until it is lifted, then the model is framed clear of them.
func _finger_down(model: String) -> void:
	await _bars(false, false)
	_simple.call("fit")
	await _still()
	var room: Rect2 = _simple.call("model_room", root.get_visible_rect())
	var at := Vector2(room.end.x - 3.0, room.get_center().y)
	var before: Array = _pose()
	_press(at, true)
	await _frames(6)
	await _bars(true, true)
	await _frames(60)
	var held: Array = _pose()
	_ok(str(held) == str(before), "%dx%d %s: with a finger down as the bars come, the view stays where it was"
		% [_size.x, _size.y, model])
	_press(at, false)
	await _frames(20)
	await _still()
	var got: Dictionary = await _measure("finger lifted", "%s, the challenge and a notice" % model)
	_judge(got, "%dx%d %s: once the finger is lifted" % [_size.x, _size.y, model])


func _press(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at * root.content_scale_factor
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _pose() -> Array:
	return [_camera.get("_target_yaw"), _camera.get("_target_pitch"), _camera.get("_target_distance"),
		_camera.get("_target_focus"), _camera.get("_target_frame")]


## Until the view has come to where it was sent, 6 s at most.
func _still() -> void:
	await _frames(4)
	for _n: int in 360:
		if bool(_camera.call("_at_target")):
			break
		await process_frame
	await _frames(4)


# -- the measure -----------------------------------------------------------------------


## What is drawn over the view, by name: [[name, Rect2]], in points. Simple's
## line as it is drawn ("line"); the header and the tray as the room's edges.
func _overs() -> Array:
	var out: Array = []
	for name: String in ["_save", "_share", "_fit", "_undo", "_redo", "_turn", "_copy", "_delete", "_bin",
			"_from_picture", "_describe", "_stop_run", "_notice_line", "_ask", "_pill"]:
		var control: Variant = _simple.get(name)
		if control is Control and (control as Control).is_visible_in_tree():
			out.append(["line" if name == "_pill" else name.trim_prefix("_"), (control as Control).get_global_rect()])
	var strip: Variant = _main.get("_notices")
	if strip is Control and (strip as Control).is_visible_in_tree() and (strip as Control).size.y > 0.0:
		out.append(["notices", (strip as Control).get_global_rect()])
	var steps: Variant = _simple.get("steps_slot")
	if steps is Control and (steps as Control).is_visible_in_tree() and (steps as Control).size.y > 0.0:
		out.append(["step bar", (steps as Control).get_global_rect()])
	var window: Rect2 = root.get_visible_rect()
	out.append(["header", Rect2(0.0, 0.0, window.size.x, float(_simple.call("_header_foot")))])
	var foot: float = float(_simple.call("_model_foot", window.size))
	if foot < window.size.y:
		out.append(["tray", Rect2(0.0, foot, window.size.x, window.size.y - foot)])
	var right: float = float(_simple.call("_model_right", window.size))
	if right < window.size.x:
		out.append(["tray", Rect2(right, 0.0, window.size.x - right, window.size.y)])
	return out


## The model's picture by pixels: the 3D view drawn with no 2D over it, with
## the world and its floor and without; {"points": the mask's samples' count,
## "box": its bounds in points, "under": {name: samples}, "edge": samples at
## the window's edge}.
func _mask(overs: Array) -> Dictionary:
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_disable_2d(viewport, true)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var shown: Image = root.get_texture().get_image()
	var floor: Node3D = _main.get("_floor")
	var floor_was: bool = floor != null and floor.visible
	_world.visible = false
	if floor != null:
		floor.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var bare: Image = root.get_texture().get_image()
	_world.visible = true
	if floor != null:
		floor.visible = floor_was
	RenderingServer.viewport_set_disable_2d(viewport, false)
	await RenderingServer.frame_post_draw
	shown.convert(Image.FORMAT_RGBA8)
	bare.convert(Image.FORMAT_RGBA8)
	var a: PackedByteArray = shown.get_data()
	var b: PackedByteArray = bare.get_data()
	var wide: int = shown.get_width()
	var tall: int = shown.get_height()
	var per: float = float(wide) / root.get_visible_rect().size.x
	# Each cover in pixels, by name.
	var rects: Array = []
	for one: Array in overs:
		var rect: Rect2 = one[1]
		rects.append([one[0], Rect2(rect.position * per, rect.size * per)])
	var count: int = 0
	var edge: int = 0
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var under: Dictionary = {}
	for y: int in range(0, tall, STEP):
		var row: Array = []
		for one: Array in rects:
			var rect: Rect2 = one[1]
			if y >= rect.position.y and y < rect.end.y:
				row.append(one)
		var at: int = y * wide * 4
		for x: int in range(0, wide, STEP):
			var i: int = at + x * 4
			if absi(a[i] - b[i]) + absi(a[i + 1] - b[i + 1]) + absi(a[i + 2] - b[i + 2]) <= DIFFERS:
				continue
			count += 1
			low = low.min(Vector2(x, y))
			high = high.max(Vector2(x + STEP, y + STEP))
			if x < STEP or y < STEP or x >= wide - STEP or y >= tall - STEP:
				edge += 1
			for one: Array in row:
				var rect: Rect2 = one[1]
				if x >= rect.position.x and x < rect.end.x:
					under[one[0]] = int(under.get(one[0], 0)) + 1
					break
	var box := Rect2()
	if count > 0:
		box = Rect2(low / per, (high - low) / per)
	return {"points": count, "box": box, "under": under, "edge": edge}


## The share of the model's picture under something over the view or at the
## window's edge, how far its middle is from the free room's, and how much of
## that room it fills; printed, with what it is under.
func _measure(when: String, label: String) -> Dictionary:
	var overs: Array = _overs()
	var mask: Dictionary = await _mask(overs)
	var window: Rect2 = root.get_visible_rect()
	var room: Rect2 = _simple.call("model_room", window)
	var count: int = mask["points"]
	if count == 0:
		print("  measure %dx%d %s: %s: nothing of the model drawn" % [_size.x, _size.y, when, label])
		return {"under": 1.0, "off": Vector2(INF, INF), "fill": 0.0}
	var picture: Rect2 = mask["box"]
	var under_all: int = mask["edge"]
	var under_span: int = mask["edge"]
	var said: Array[String] = []
	for name: String in mask["under"]:
		under_all += int(mask["under"][name])
		if SPANNING.has(name):
			under_span += int(mask["under"][name])
		said.append("%s %.1f%%" % [name, 100.0 * int(mask["under"][name]) / float(count)])
	if int(mask["edge"]) > 0:
		said.append("the window's edge %.1f%%" % (100.0 * int(mask["edge"]) / float(count)))
	var share: float = minf(1.0, float(under_all) / float(count))
	# The room left free: Simple's line takes its band, and each bar or
	# button the band it takes along the room's edge (bands_of). Where the
	# tree keeps the line a place of its own (SimpleLayer._band_now:
	# framefit2), that place, whatever the words say now: words of one line
	# leave the rest of the place empty, never room for the model.
	var covers: Array[Rect2] = []
	var place: Variant = _simple.get("_band_now")
	for one: Array in overs:
		var name: String = one[0]
		if name == "header" or name == "tray":
			continue
		var rect: Rect2 = one[1]
		if name == "line" and place is Rect2 and (place as Rect2).has_area():
			rect = Rect2((place as Rect2).position + _simple.get_global_rect().position, (place as Rect2).size)
		if name == "line":
			if rect.get_center().y > room.get_center().y:
				rect = Rect2(room.position.x, rect.position.y, room.size.x, room.end.y - rect.position.y)
			else:
				rect = Rect2(room.position.x, room.position.y, room.size.x, rect.end.y - room.position.y)
		covers.append(rect)
	var free: Rect2 = clear_of(room, bands_of(covers, room), picture.size)
	var off: Vector2 = picture.get_center() - free.get_center()
	var fill: float = maxf(picture.size.x / free.size.x, picture.size.y / free.size.y)
	print("  measure %dx%d %s: %s: picture %s; free %s; off (%.0f, %.0f); fill %.0f%%; under %.1f%%%s"
		% [_size.x, _size.y, when, label, _said(picture), _said(free), off.x, off.y, fill * 100.0,
		share * 100.0, (" (" + ", ".join(said) + ")") if not said.is_empty() else ""])
	print("MEASURE|%dx%d|%s|%s|%.4f|%.1f|%.1f|%.4f" % [_size.x, _size.y, when, label, share, off.x, off.y, fill])
	var framed: Rect2 = _shape_drawn()
	if framed.has_area():
		print("    the points framed by drawn at %s" % _said(framed))
	# Where the camera kept the model's size over what floats (CadCamera.kept_size,
	# framefit3); none on a tree without it.
	var kept: Variant = _camera.get("kept_size")
	if kept == true:
		print("    kept at its size: the part clear of what floats is too small for it")
	return {"under": share, "off": off, "fill": fill, "span": minf(1.0, float(under_span) / float(count)),
		"float": minf(1.0, float(under_all - under_span) / float(count)), "kept": kept == true}


## Where the points Simple frames the model by (SimpleLayer._shape) are
## drawn, in points: beside the picture, how much of a gap between the
## picture's middle and the free room's is the points' own. None on a tree
## that frames by the box.
func _shape_drawn() -> Rect2:
	if not _simple.has_method("_shape"):
		return Rect2()
	var shape: PackedVector3Array = _simple.call("_shape")
	var camera: Camera3D = root.get_camera_3d()
	if shape.is_empty() or camera == null:
		return Rect2()
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for point: Vector3 in shape:
		var at: Vector2 = camera.unproject_position(point)
		low = low.min(at)
		high = high.max(at)
	return Rect2(low, high - low)


## None of the model under a bar that spans the view or past the window's
## edge, ever. Under a floating control (a round button, the line, an
## offer) only where the model is larger than the room they leave: kept at
## its size (CadCamera.floats, framefit3), they lie over its edge. Clear of
## them, in the middle of the free room.
func _judge(got: Dictionary, what: String) -> void:
	var span: float = float(got.get("span", got["under"]))
	var floating: float = float(got.get("float", 0.0))
	_ok(span == 0.0, "%s: none of the model under a bar that spans the view (%.1f%%)" % [what, span * 100.0])
	if bool(got.get("kept", false)):
		# Kept at its size: what floats may lie over its edge, and it stands as
		# near the part clear of them as the room lets it.
		return
	_ok(floating == 0.0, "%s: none of the model under a floating control while the room they leave holds it"
		% what + " (%.1f%%)" % (floating * 100.0))
	var off: Vector2 = got["off"]
	_ok(absf(off.x) <= FEW and absf(off.y) <= FEW, "%s: in the middle of the free room (off %.0f, %.0f)"
		% [what, off.x, off.y])


func _keep_worst(kind: String, got: Dictionary) -> void:
	var key: String = "%dx%d %s" % [_size.x, _size.y, kind]
	var was: Dictionary = _worst.get(key, {"under": 0.0, "off": 0.0, "fill": INF})
	var off: Vector2 = got["off"]
	_worst[key] = {"under": maxf(float(was["under"]), float(got["under"])),
		"off": maxf(float(was["off"]), maxf(absf(off.x), absf(off.y))),
		"fill": minf(float(was["fill"]), float(got["fill"]))}


## Each of [param rects] as the band it takes of [param room]: one along the
## room's top or foot the room's whole width down to it or up from it, one at
## a side halfway down the whole height beside it, one in the middle itself;
## none for one inside another's band. The free room is the stage between
## the bars, never a slot between two buttons of a row (SimpleLayer.band_of
## for what may stand anywhere, written out here so the measure is the same
## on every tree).
static func bands_of(rects: Array[Rect2], room: Rect2) -> Array:
	var bands: Array[Rect2] = []
	for rect: Rect2 in rects:
		var cut: Rect2 = rect.intersection(room)
		var band := Rect2()
		if cut.has_area():
			var middle: Vector2 = cut.get_center()
			var quarter: Vector2 = room.size * 0.25
			if middle.y > room.position.y + quarter.y and middle.y < room.end.y - quarter.y:
				if middle.x < room.position.x + quarter.x:
					band = Rect2(room.position.x, room.position.y, cut.end.x - room.position.x, room.size.y)
				elif middle.x > room.end.x - quarter.x:
					band = Rect2(cut.position.x, room.position.y, room.end.x - cut.position.x, room.size.y)
				else:
					band = cut
			elif middle.y < room.get_center().y:
				band = Rect2(room.position.x, room.position.y, room.size.x, cut.end.y - room.position.y)
			else:
				band = Rect2(room.position.x, cut.position.y, room.size.x, room.end.y - cut.position.y)
		bands.append(band)
	var out: Array = []
	for n: int in rects.size():
		if not bands[n].has_area():
			continue
		var cut: Rect2 = rects[n].intersection(room)
		var inside: bool = false
		for m: int in rects.size():
			if m != n and bands[m] != bands[n] and bands[m].encloses(cut):
				inside = true
				break
		if not inside and not out.has(bands[n]):
			out.append(bands[n])
	return out


## Of the rects inside [param room] that none of [param covers] lies over, at
## least [constant LEAST] each way, the one a picture of [param picture]'s
## shape is drawn largest in; the nearest the room's middle of those within
## 2% of that (CadCamera.clear_rect's choice, written out here so the measure
## is the same on every tree).
static func clear_of(room: Rect2, covers: Array, picture: Vector2) -> Rect2:
	var inside: Array[Rect2] = []
	for found: Variant in covers:
		var cut: Rect2 = (found as Rect2).intersection(room)
		if cut.size.x > 0.0 and cut.size.y > 0.0:
			inside.append(cut)
	var free: Array[Rect2] = []
	var tops: Array[float] = [room.position.y]
	var bottoms: Array[float] = [room.end.y]
	for cover: Rect2 in inside:
		tops.append(cover.end.y)
		bottoms.append(cover.position.y)
	for top: float in tops:
		for bottom: float in bottoms:
			if bottom - top < LEAST:
				continue
			var spans: Array[Vector2] = []
			for cover: Rect2 in inside:
				if cover.position.y < bottom and cover.end.y > top:
					spans.append(Vector2(cover.position.x, cover.end.x))
			spans.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
			var from: float = room.position.x
			spans.append(Vector2(room.end.x, room.end.x))
			for span: Vector2 in spans:
				if span.x - from >= LEAST:
					free.append(Rect2(from, top, span.x - from, bottom - top))
				from = maxf(from, span.y)
	if free.is_empty():
		return room
	var wide: float = maxf(picture.x, 0.001)
	var tall: float = maxf(picture.y, 0.001)
	var most: float = 0.0
	for rect: Rect2 in free:
		most = maxf(most, minf(rect.size.x / wide, rect.size.y / tall))
	var best: Rect2 = free[0]
	var nearest: float = INF
	for rect: Rect2 in free:
		if minf(rect.size.x / wide, rect.size.y / tall) < most * 0.98:
			continue
		var away: float = rect.get_center().distance_to(room.get_center())
		if away < nearest:
			nearest = away
			best = rect
	return best


func _said(rect: Rect2) -> String:
	return "P(%d, %d) S(%d, %d)" % [roundi(rect.position.x), roundi(rect.position.y), roundi(rect.size.x),
		roundi(rect.size.y)]


func _summary() -> void:
	print("\nframefit summary (by size, after Fit and after the bars came: the worst share under anything,"
		+ " the worst middle off in points, the least fill of the free room):")
	for key: String in _worst:
		var one: Dictionary = _worst[key]
		print("  %s  under %.1f%%  off %.0f  fill %.0f%%" % [key, float(one["under"]) * 100.0,
			float(one["off"]), float(one["fill"]) * 100.0])


# -- the rest --------------------------------------------------------------------------


func _pic(name: String) -> void:
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_pictures) if _pictures.begins_with("res://") \
		or _pictures.begins_with("user://") else _pictures
	DirAccess.make_dir_recursive_absolute(folder)
	var image: Image = root.get_texture().get_image()
	image.save_png(folder.path_join(name + ".png"))
	print("  picture %s" % folder.path_join(name + ".png"))


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _ok(cond: bool, what: String) -> bool:
	_checks += 1
	if cond:
		print("  ok    ", what)
	else:
		_failures += 1
		print("  FAIL  ", what)
	return cond


func _finish() -> void:
	print("\nframefit probe: %d checks, %s" % [_checks, "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures > 0 else 0)
