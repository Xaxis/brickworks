## In Simple the model is drawn no smaller than before framefit2 at any text
## size, nothing of it under a bar that spans the view, and a drag aimed at
## the empty plate lands on it (framefit3, 2026-12-04).
##
##   godot --path . --resolution 940x940 --script src/dev/framesize_probe.gd -- --pictures=DIR
##   godot --path . --resolution 1180x1180 --script src/dev/framesize_probe.gd -- --tablet --pictures=DIR
##
## (the tablets: framesize_tablet_probe, or PROBE_SIZE=1180x1180 and --tablet).
##
## framefit2 framed the model clear of everything Simple floats over it. At
## 390 x 844 with text at 130% the hint, Start from a picture and Undo and
## Redo stack up the room, and the empty plate was drawn at a third of the
## width (91% at 100%): a walk's ten drags at iphone@130 all missed it
## (phonewalk). Here, laid out as a browser of each size lays the studio out
## (framefit_probe's way), phones at 375 x 667, 390 x 844, 430 x 932 and 844 x
## 390, or with --tablet 820 x 1180 and 1180 x 820, each with Settings,
## Interface size at 100%, 130% and 150%, for the empty new plate, a tower of
## 24 and the house (346-2), after Fit with the month's challenge shown and
## not:
##   - the model's picture by pixels (the 3D view drawn without the 2D over
##     it, with the model and its plate and without); its share of the
##     window's width and height, and the share of it under each thing drawn
##     over the view;
##   - "span" is what spans the view (the header, the tray, the notices or the
##     challenge's line, a set's step bar, Describe it's field) and the
##     window's edge: none of the model may be under it;
##   - "float" is what floats over the view (Save, Share, Fit, Undo, Redo,
##     Turn, Copy, Delete, the bin, the empty plate's offers, Simple's line of
##     what a finger does next): said, not judged here; the sizes are judged
##     against another tree's run of this probe (framefit3's compare.py, in
##     bench/results/framefit3-2026-12-04: never smaller than 41d29a0c2's);
##   - at 390 x 844 at 130% (and 820 x 1180 at 130% with --tablet), ten drags
##     of a brick from the tray aimed at the empty plate as a person aims, the
##     ghost on the plate's picture a little off where they meant (a
##     fingertip's slip each way), each let go through the layer's own calls:
##     at least eight of the ten on the plate's picture (a plate big enough to
##     hit), and every one on it must put the brick down (one off it is
##     rightly refused: 41d29a0c2's plate, cut by the window's sides, had two
##     off it).
## A "SIZE|" line per measure: SIZE|WxH|text|model|challenge|across|down|span|float|names.
## Pictures at 390 x 844 at 100% and 130% and 1180 x 820 (the empty plate and
## the house, the challenge shown). Exits 1 when a check fails.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")

const TODAY := "2026-12-02"
const SET_FILE := "res://vendor/omr/files/346-2.mpd"
const PHONES: Array[Vector2i] = [Vector2i(375, 667), Vector2i(390, 844), Vector2i(430, 932), Vector2i(844, 390)]
const TABLETS: Array[Vector2i] = [Vector2i(820, 1180), Vector2i(1180, 820)]
const TEXTS: Array[float] = [1.0, 1.3, 1.5]
## Pictured: [size, text].
const PICTURED: Array = [[Vector2i(390, 844), 1.0], [Vector2i(390, 844), 1.3], [Vector2i(1180, 820), 1.0],
	[Vector2i(1180, 820), 1.3]]
## The drags: [size, text].
const DRAGGED: Array = [[Vector2i(390, 844), 1.3], [Vector2i(820, 1180), 1.3]]
const DIFFERS := 36
const STEP := 2
const WATCHDOG := 3000.0
## What spans the view.
const SPANNING: PackedStringArray = ["header", "tray", "notices", "notice_line", "step bar", "ask", "edge"]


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
var _tablet: bool = false
var _pictures: String = "user://framesize"
var _models: PackedStringArray = ["empty", "tall", "house"]
var _texts: Array[float] = TEXTS
var _failures: int = 0
var _checks: int = 0
var _size: Vector2i = Vector2i.ZERO
var _text: float = 1.0


func _initialize() -> void:
	_run.call_deferred()
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("framesize_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("framesize_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg == "--tablet":
			_tablet = true
		elif arg.begins_with("--models="):
			_models = arg.trim_prefix("--models=").split(",", false)
		elif arg.begins_with("--texts="):
			_texts = []
			for one: String in arg.trim_prefix("--texts=").split(",", false):
				_texts.append(float(one))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures)
		if _pictures.begins_with("user://") else _pictures)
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
	ShellPrefs.put("interface_size", 1.0)
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	root.content_scale_factor = _factor(sizes[0], 1.0)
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
	if not _ok(bool(_main.get("_built")), "the app came up"):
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
	_ok(bool(_main.call("use_controls", &"simple")), "Simple chosen in the header")
	await _frames(40)
	_simple = _main.get("_simple")
	if not _ok(_simple != null and _simple.is_visible_in_tree(), "Simple's layer is up"):
		_finish()
		return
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
			for text: float in _texts:
				await _lay(size, text)
				for challenge: bool in [false, true]:
					await _challenge(challenge)
					_simple.call("fit")
					await _still()
					await _measure(model, challenge)
					if challenge and model != "tall" and _pictured(size, text):
						await _pic("%dx%d_%d_%s" % [size.x, size.y, roundi(text * 100.0), model])
				if model == "empty" and _dragged(size, text):
					for challenge: bool in [false, true]:
						await _challenge(challenge)
						_simple.call("fit")
						await _still()
						await _drags(challenge)
	await _lay(sizes[0], 1.0)
	_finish()


func _pictured(size: Vector2i, text: float) -> bool:
	for one: Array in PICTURED:
		if one[0] == size and is_equal_approx(float(one[1]), text):
			return true
	return false


func _dragged(size: Vector2i, text: float) -> bool:
	for one: Array in DRAGGED:
		if one[0] == size and is_equal_approx(float(one[1]), text):
			return true
	return false


func _factor(size: Vector2i, text: float) -> float:
	if _tablet:
		return Phone.tablet_factor(float(size.x), float(size.y)) * text
	var main_script: GDScript = load("res://src/main.gd")
	return main_script.sized_factor(float(size.x), float(size.y), true, text, true)


## The window at [param size] with Interface size [param text], as a browser
## of that size lays it out.
func _lay(size: Vector2i, text: float) -> void:
	_size = size
	_text = text
	ShellPrefs.put("interface_size", text)
	root.size = size
	await _frames(2)
	root.content_scale_factor = _factor(size, text)
	await _frames(40)
	var window: Rect2 = root.get_visible_rect()
	print("\nframesize: %d x %d at %d%%, %d x %d points, the model's room %s" % [size.x, size.y,
		roundi(text * 100.0), roundi(window.size.x), roundi(window.size.y),
		_said(_simple.call("model_room", window))])


func _build(model: String) -> bool:
	print("\nframesize: the %s model" % model)
	await _challenge(false)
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
	if model == "empty":
		return _ok(_world.brick_count() <= 1, "the new sketch's plate, empty (%d parts)" % _world.brick_count())
	for level: int in 24:
		var where := Transform3D(Basis.IDENTITY, Vector3(0, 24 + 24 * level, 0))
		var brick_id: int = _world.add_brick("3001", 4 if level % 2 == 0 else 14, where)
		_builder.register(brick_id, "3001", where)
	await _frames(20)
	return _ok(_world.brick_count() >= 24, "a tower of 24 built (%d parts)" % _world.brick_count())


func _challenge(shown: bool) -> void:
	if _line != null and _line.visible != shown:
		_line.visible = shown
	_main.call("_show_notices")
	await _frames(12)


## Until the view has come to where it was sent, 6 s at most.
func _still() -> void:
	await _frames(4)
	for _n: int in 360:
		if bool(_camera.call("_at_target")):
			break
		await process_frame
	await _frames(4)


# -- the measure -----------------------------------------------------------------------


## What is drawn over the view, by name: [[name, Rect2]], in points.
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


## The model's picture by pixels: {"points": samples, "box": bounds in points,
## "under": {name: samples}, "edge": samples at the window's edge, "mask":
## the samples' places in points}.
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
	var rects: Array = []
	for one: Array in overs:
		var rect: Rect2 = one[1]
		rects.append([one[0], Rect2(rect.position * per, rect.size * per)])
	var count: int = 0
	var edge: int = 0
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var under: Dictionary = {}
	var places := PackedVector2Array()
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
			places.append(Vector2(x, y) / per)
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
	return {"points": count, "box": box, "under": under, "edge": edge, "mask": places}


func _measure(model: String, challenge: bool) -> Dictionary:
	var mask: Dictionary = await _mask(_overs())
	var window: Rect2 = root.get_visible_rect()
	var count: int = mask["points"]
	var label: String = "%dx%d %d%% %s, challenge %s" % [_size.x, _size.y, roundi(_text * 100.0), model,
		"shown" if challenge else "not"]
	if count == 0:
		print("SIZE|%dx%d|%d|%s|%s|0|0|1|0|nothing drawn" % [_size.x, _size.y, roundi(_text * 100.0), model,
			"shown" if challenge else "not"])
		_ok(false, "%s: the model is drawn" % label)
		return mask
	var picture: Rect2 = mask["box"]
	var span: int = int(mask["edge"])
	var float_under: int = 0
	var said: Array[String] = []
	for name: String in mask["under"]:
		var n: int = int(mask["under"][name])
		if SPANNING.has(name):
			span += n
		else:
			float_under += n
		said.append("%s %.1f%%" % [name, 100.0 * n / float(count)])
	if int(mask["edge"]) > 0:
		said.append("edge %.1f%%" % (100.0 * int(mask["edge"]) / float(count)))
	var across: float = picture.size.x / window.size.x
	var down: float = picture.size.y / window.size.y
	print("  %s: picture %s, %.0f%% across, %.0f%% down; under %s" % [label, _said(picture), across * 100.0,
		down * 100.0, ", ".join(said) if not said.is_empty() else "nothing"])
	print("SIZE|%dx%d|%d|%s|%s|%.4f|%.4f|%.4f|%.4f|%s" % [_size.x, _size.y, roundi(_text * 100.0), model,
		"shown" if challenge else "not", across, down, span / float(count), float_under / float(count),
		";".join(said)])
	# The eye's distance, the size without the window's edge cutting it: the
	# same window, lens and world on every tree, so the nearer, the larger.
	# And whether the camera kept the size over what floats (framefit3's
	# CadCamera.kept_size; none on an older tree).
	var kept: Variant = _camera.get("kept_size")
	print("DIST|%dx%d|%d|%s|%s|%.3f|%s" % [_size.x, _size.y, roundi(_text * 100.0), model,
		"shown" if challenge else "not", float(_camera.get("_target_distance")),
		"-" if kept == null else ("kept" if kept else "clear")])
	_ok(span == 0, "%s: none of the model under a bar that spans the view (%.1f%%)" % [label,
		100.0 * span / float(count)])
	return mask


# -- the drags -------------------------------------------------------------------------


## Ten drags of a brick aimed at the empty plate's picture, each let go through
## the layer's own calls (a drag ends in _drop_from_tray with the ghost aimed
## lift_points over the finger): each must put the brick down, and is taken
## back by Undo.
func _drags(challenge: bool) -> void:
	var mask: Dictionary = await _mask(_overs())
	var label: String = "%dx%d %d%% the empty plate, challenge %s" % [_size.x, _size.y, roundi(_text * 100.0),
		"shown" if challenge else "not"]
	var box: Rect2 = mask["box"]
	if not _ok(int(mask["points"]) > 0, "%s: the plate is drawn" % label):
		return
	var places: PackedVector2Array = mask["mask"]
	# A fingertip's slip each way, in points.
	var slip: float = 0.35 * Phone.TARGET
	var landed: int = 0
	var on_plate: int = 0
	var landed_on: int = 0
	# Five along each of two rows across the plate as it is drawn (a plate seen
	# from a corner is a diamond: the corners of its box are off it), a fifth
	# to four fifths of the way across.
	var aims: Array[Vector2] = []
	for n: int in 10:
		var row: float = box.position.y + box.size.y * (0.35 if n < 5 else 0.65)
		var across := Vector2(INF, -INF)
		for place: Vector2 in places:
			if absf(place.y - row) <= STEP:
				across = Vector2(minf(across.x, place.x), maxf(across.y, place.x))
		var meant := Vector2(lerpf(across.x, across.y, 0.2 + 0.15 * (n % 5)), row)
		var off := Vector2(slip if n % 2 == 0 else -slip, slip if (n / 2) % 2 == 0 else -slip)
		aims.append(meant + off)
	var lift: float = float(_simple.call("p", float(_simple.get("lift_points"))))
	for aim: Vector2 in aims:
		var on: bool = false
		for place: Vector2 in places:
			if place.distance_to(aim) <= STEP * 1.5:
				on = true
				break
		var finger: Vector2 = aim + Vector2(0.0, lift)
		var before: int = _world.brick_count()
		_simple.call("_take", "3004")
		await _frames(2)
		_simple.call("_drop_from_tray", aim, finger)
		await _frames(6)
		var put: bool = _world.brick_count() > before
		if on:
			on_plate += 1
		if put:
			landed += 1
			if on:
				landed_on += 1
			var undo: Variant = _simple.get("_undo")
			if undo is BaseButton:
				(undo as BaseButton).pressed.emit()
			await _frames(6)
		# What the aim was over, where it missed: Simple's controls and its
		# notices' slot (SimpleLayer.covers), as the window has them.
		var whose: PackedStringArray = []
		if not put:
			for over: Array in _overs():
				if (over[1] as Rect2).has_point(aim):
					whose.append(str(over[0]))
			for name: String in ["notices_slot", "steps_slot", "_foot"]:
				var control: Variant = _simple.get(name)
				if control is Control and (control as Control).is_visible_in_tree() \
						and (control as Control).get_global_rect().has_point(aim):
					whose.append("%s %s" % [name, _said((control as Control).get_global_rect())])
			# And the phone's own (PhoneShell.covers), which SimpleLayer.covers
			# asks too.
			var phone: Variant = _main.get("_phone")
			if phone is Node:
				for name: String in ["_top", "_row", "_fit", "_show_all"]:
					var control: Variant = (phone as Node).get(name)
					if control is Control and (control as Control).is_visible_in_tree() \
							and (control as Control).get_global_rect().has_point(aim):
						whose.append("phone %s %s" % [name, _said((control as Control).get_global_rect())])
		print("  drag: ghost aimed at %s (on the plate's picture: %s), finger at %s: %s%s" % [_at(aim),
			"yes" if on else "no", _at(finger), "put down" if put else "missed (%s)"
			% str((_simple.get("last_drop") as Dictionary).get("why", "?")),
			"" if whose.is_empty() else ", over " + ", ".join(whose)])
	print("DRAG|%dx%d|%d|%s|%d|10|plate %s|on %d, of them put down %d" % [_size.x, _size.y,
		roundi(_text * 100.0), "shown" if challenge else "not", landed, _said(box), on_plate, landed_on])
	_ok(on_plate >= 8, "%s: of ten drags aimed at the plate a fingertip's slip off, %d on its picture (8 at least)"
		% [label, on_plate])
	_ok(landed_on == on_plate, "%s: every drag let go on the plate's picture puts the brick down, %d of %d"
		% [label, landed_on, on_plate])


# -- the rest --------------------------------------------------------------------------


func _pic(name: String) -> void:
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_pictures) if _pictures.begins_with("res://") \
		or _pictures.begins_with("user://") else _pictures
	DirAccess.make_dir_recursive_absolute(folder)
	var image: Image = root.get_texture().get_image()
	image.save_png(folder.path_join(name + ".png"))
	print("  picture %s" % folder.path_join(name + ".png"))


func _said(rect: Rect2) -> String:
	return "P(%d, %d) S(%d, %d)" % [roundi(rect.position.x), roundi(rect.position.y), roundi(rect.size.x),
		roundi(rect.size.y)]


func _at(point: Vector2) -> String:
	return "(%d, %d)" % [roundi(point.x), roundi(point.y)]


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
	print("\nframesize probe: %d checks, %s" % [_checks, "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures > 0 else 0)
