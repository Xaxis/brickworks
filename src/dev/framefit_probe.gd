## In Simple the model is framed in the room the bars leave, never under them
## (framefit, 2026-12-04).
##
##   godot --path . --resolution 940x940 --script src/dev/framefit_probe.gd -- --pictures=DIR
##
## (the tablets: framefit_tablet_probe, or PROBE_SIZE=1180x1180 and --tablet).
##
## On an iPad in Simple (1180 x 820) the month's challenge lay across the 3D
## view under Save and Share, and a house's top bricks were under it
## (ipadtap's pictures, pre261 and ipadtap alike): what is under a bar can be
## neither seen nor tapped. Here, laid out as a browser of each size lays the
## studio out (railfit's way: the window sized inside Xvfb's larger screen,
## the browser's scale set), phones at 375 x 667, 390 x 844, 430 x 932 and
## 844 x 390, or with --tablet 820 x 1180 and 1180 x 820, in Simple, for a
## small model (one brick on the new sketch's plate), a tall one (a tower of
## 24 bricks) and the house (346-2, opened as a file):
##   - after Fit, with the month's challenge shown and not, and a notice shown
##     and not: how much of the model's box as drawn (the 8 corners of the
##     world Simple frames, SimpleLayer.world_box) lies under anything over
##     the view (Save, Share, Fit, Undo, Redo, Turn, Copy, Delete and the bin
##     where shown, the notices or a notice's line, the empty plate's offers,
##     Describe it's field, a set's step bar, the header, the tray) or off the
##     window; printed as "measure" lines, and none of it may be (Simple's own
##     line of what a finger does next is said, not counted: a finger goes
##     through it);
##   - the challenge and a notice coming after the fit, the view untouched:
##     the model framed again clear of them ("came" lines);
##   - at the first size, a finger held down as they come: the view stays
##     where it is while the finger is down, and once it is lifted the model
##     is framed clear of them.
## Pictures in --pictures=DIR (user://framefit unless named) at 390 x 844 and
## 1180 x 820, the house with the challenge shown. Exits 1 when a check fails.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")

const TODAY := "2026-12-02"
const SET_FILE := "res://vendor/omr/files/346-2.mpd"
const NOTICE := "The model you were working on could not be opened, so it was kept as it was: " \
	+ "it is in Files, Recovered, under its own name."
const PHONES: Array[Vector2i] = [Vector2i(375, 667), Vector2i(390, 844), Vector2i(430, 932), Vector2i(844, 390)]
const TABLETS: Array[Vector2i] = [Vector2i(820, 1180), Vector2i(1180, 820)]
const PICTURED: Array[Vector2i] = [Vector2i(390, 844), Vector2i(1180, 820)]
## The model's drawn box is sampled on a grid this many points each way.
const GRID := 48
const WATCHDOG := 1500.0


## api/people.js as it answers the challenge's line: the month's challenge,
## its rules, nothing entered yet (phonechrome_probe's).
class ChallengeShared extends SharedModels:
	var challenge: Variant = null

	func _fetch(path: String, _method: int, _token: String, _body: String) -> Dictionary:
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
## The worst share of a model under something after a fit, by size: for the
## summary at the end.
var _worst: Dictionary = {}
var _came: Dictionary = {}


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
	for _n: int in 900:
		await process_frame
		var made: Variant = _main.get("_challenge_line")
		if made is Control and (made as Control).is_visible_in_tree():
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
			var share: float = _measure("after Fit: " + label)
			_ok(share == 0.0, "%dx%d %s: none of the model under a bar after Fit (%.1f%%)"
				% [_size.x, _size.y, label, share * 100.0])
			var key: String = "%dx%d" % [_size.x, _size.y]
			_worst[key] = maxf(float(_worst.get(key, 0.0)), share)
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
	var share: float = _measure("came after Fit: %s, the challenge and a notice" % model)
	_ok(share == 0.0, "%dx%d %s: the challenge and a notice come after Fit, the model framed clear of them (%.1f%%)"
		% [_size.x, _size.y, model, share * 100.0])
	var key: String = "%dx%d" % [_size.x, _size.y]
	_came[key] = maxf(float(_came.get(key, 0.0)), share)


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
	var share: float = _measure("finger lifted: %s, the challenge and a notice" % model)
	_ok(share == 0.0, "%dx%d %s: once the finger is lifted, the model framed clear of them (%.1f%%)"
		% [_size.x, _size.y, model, share * 100.0])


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


## What is drawn over the view, by name: [[name, Rect2]].
func _overs() -> Array:
	var out: Array = []
	for name: String in ["_save", "_share", "_fit", "_undo", "_redo", "_turn", "_copy", "_delete", "_bin",
			"_from_picture", "_describe", "_stop_run", "_notice_line", "_ask"]:
		var control: Variant = _simple.get(name)
		if control is Control and (control as Control).is_visible_in_tree():
			out.append([name.trim_prefix("_"), (control as Control).get_global_rect()])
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


## The share of the model's drawn box under something over the view or off
## the window, sampled on a grid; printed with what it is under.
func _measure(label: String) -> float:
	var box: AABB = _simple.call("world_box")
	var drawn := Rect2()
	for n: int in 8:
		var corner: Vector3 = box.get_endpoint(n)
		if _camera.is_position_behind(corner):
			print("  measure %dx%d %s: a corner behind the eye" % [_size.x, _size.y, label])
			return 1.0
		var at: Vector2 = _camera.unproject_position(corner)
		drawn = Rect2(at, Vector2.ZERO) if n == 0 else drawn.expand(at)
	var overs: Array = _overs()
	var window: Rect2 = root.get_visible_rect()
	var under: int = 0
	var by: Dictionary = {}
	for i: int in GRID:
		for j: int in GRID:
			var point: Vector2 = drawn.position + drawn.size * Vector2((i + 0.5) / GRID, (j + 0.5) / GRID)
			var hit: String = ""
			if not window.has_point(point):
				hit = "off the window"
			else:
				for one: Array in overs:
					if (one[1] as Rect2).has_point(point):
						hit = one[0]
						break
			if not hit.is_empty():
				under += 1
				by[hit] = int(by.get(hit, 0)) + 1
	var share: float = float(under) / float(GRID * GRID)
	var said: Array[String] = []
	for name: String in by:
		said.append("%s %.1f%%" % [name, 100.0 * by[name] / float(GRID * GRID)])
	var room: Rect2 = _simple.call("model_room", window)
	var pill: Variant = _simple.get("_pill")
	var crosses: bool = pill is Control and (pill as Control).is_visible_in_tree() \
		and (pill as Control).get_global_rect().intersects(drawn)
	print("  measure %dx%d %s: box %s, %.0f%% of the room's height and %.0f%% of its width; under %.1f%%%s%s"
		% [_size.x, _size.y, label, _said(drawn), 100.0 * drawn.size.y / room.size.y,
		100.0 * drawn.size.x / room.size.x, share * 100.0,
		(" (" + ", ".join(said) + ")") if not said.is_empty() else "",
		"; Simple's line crosses it (not counted)" if crosses else ""])
	return share


func _said(rect: Rect2) -> String:
	return "P(%d, %d) S(%d, %d)" % [roundi(rect.position.x), roundi(rect.position.y), roundi(rect.size.x),
		roundi(rect.size.y)]


func _summary() -> void:
	print("\nframefit summary (the worst share of a model under a bar after Fit; after the bars came):")
	for key: String in _worst:
		print("  %s  after Fit %.1f%%   came %.1f%%" % [key, float(_worst[key]) * 100.0,
			float(_came.get(key, 0.0)) * 100.0])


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
