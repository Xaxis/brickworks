## A set's step bar comes into Simple and moves nothing a finger may be on its
## way to (sharetap, 2026-12-03).
##
##   godot --path . --resolution 390x844 --script src/dev/steproom_probe.gd
##   tools/probe.sh steproom_probe                          a phone's, as above
##   PROBE_SIZE=820x1180 tools/probe.sh steproom_probe      a tablet's
##   PROBE_SIZE=1280x800 tools/probe.sh steproom_probe      a desk's
##
## A set's version opened in Simple keeps the step bar Full shows, under
## Simple's header (walk4, appwalk3 F7). It is worked out seconds after the
## model is in on a loaded phone, and it came in over Fit, Save and Share and
## put them 160 points lower: a tap on Share as it came landed on the bar and
## opened nothing (8 of 20 at 390 in WebKit). Here, with a stand-in library
## (tools/web/serve.py on --serve-port, 13944 unless named) answering
## omr-346-2, opened in Simple as Make your own version opens it:
##   - every frame from the model in to two seconds after its bar is up,
##     Fit, Save, Share, Undo, Redo, Turn, Copy, Delete and the bin stay where
##     they first stood: each move is named, frame and points;
##   - the bar three steps on and back (it grows and shrinks with a step's
##     parts) moves none of them either;
##   - the bar stands under the row of Fit, Save and Share and over none of
##     the layer's buttons (on a phone on its side it came down over Undo and
##     Redo up the left), inside the window, and the model's room starts
##     under it.
## Pictures in --pictures=DIR (shots/steproom/ unless named): the window and
## its top as the model is in with the bar being worked out, and with the bar
## up. Exits non-zero when a check fails.
extends SceneTree

const SET_ID := "omr-346-2"
const WATCHDOG := 600.0
const WATCHED: Array[String] = ["_fit", "_save", "_share", "_undo", "_redo", "_turn", "_copy", "_delete", "_bin"]

var _failures: int = 0
var _size: String = ""
var _layout: String = "desktop"
var _pictures: String = "res://shots/steproom/"
var _port: int = 13944
var _server: int = 0
var _main: Node
var _simple: Control
var _steps: StepsBar
var _store: ModelStore
var _world: BrickWorld
## Where each watched control first stood once the model was in, and every
## move after: {frame, name, from, to}.
var _first: Dictionary = {}
var _moves: Array[Dictionary] = []
var _watching: bool = false
var _bar_frame: int = -1


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _n: int in n:
		await process_frame


func _until(done: Callable, most: int = 600) -> bool:
	for _n: int in most:
		if done.call():
			return true
		await process_frame
	return bool(done.call())


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("steproom_probe: needs a window")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--pictures="):
			_pictures = argument.trim_prefix("--pictures=").trim_suffix("/") + "/"
		elif argument.begins_with("--serve-port="):
			_port = int(argument.trim_prefix("--serve-port="))
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("steproom_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		_stop_server()
		quit(1))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var window: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
	if mini(window.x, window.y) < int(Phone.NARROW):
		_layout = "phone"
	elif window.x < 1000 or window.y > window.x:
		_layout = "tablet"
	Phone._on = 0 if _layout == "desktop" else 1
	Phone._wide = _layout == "tablet"
	_start_server()
	await create_timer(1.5).timeout
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	if _main.get("_shell") == null:
		print("steproom_probe: SKIPPED, the window did not come up")
		_stop_server()
		quit(3)
		return
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	if _layout == "phone":
		(_main.get("_phone") as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
	await _frames(20)
	_store = _main.get("_store")
	_store.keeps = false
	_steps = _main.get("_steps")
	_world = _main.get("_world")
	print("steproom_probe: a %s window, laid out for a %s" % [_size, _layout])
	await _bar_comes()
	_stop_server()
	print("\nsteproom_probe: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	quit(1 if _failures else 0)


func _bar_comes() -> void:
	if not _check("Simple chosen in the header", bool(_main.call("use_controls", &"simple"))):
		return
	await _frames(30)
	_simple = _main.get("_simple")
	if not _check("Simple's layer is up", _simple != null and _simple.is_visible_in_tree()):
		return
	process_frame.connect(_watch)
	_main.set("_from_library", SET_ID)
	_main.set("_from_library_build", false)
	await _main.call("_maybe_open_library")
	if not _check("346-2 opened in Simple as Make your own version opens it (%d parts, credited to %s)"
			% [_world.brick_count(), _store.credit.get("by", "nobody")],
			_world.brick_count() > 100 and not _store.credit.is_empty()):
		return
	_watching = true
	var window: Rect2 = _main.get_viewport().get_visible_rect()
	var room_before: Rect2 = _simple.call("model_room", window)
	if not _steps.is_playing_back():
		await _pic("1_model_in")
	var slot: Control = _simple.get("steps_slot")
	var bar_up := func() -> bool:
		return _steps.is_playing_back() and not _steps.is_starting() and _steps.get_parent() == slot \
			and slot.size.y > 0.0
	var up: bool = await _until(bar_up, 1200)
	if not _check("its step bar came up in Simple's place for it", up):
		return
	_bar_frame = Engine.get_process_frames()
	await _frames(120)
	await _pic("2_bar_up")
	var none_moved: String = "from the model in to 2 s after its bar came up, none of Fit, Save, Share, Undo, " \
		+ "Redo, Turn, Copy, Delete and the bin moved (%s)"
	_check(none_moved % _said(_moves), _moves.is_empty())
	var moved_before: int = _moves.size()
	for _n: int in 3:
		_steps.step_forward()
		await _frames(20)
	for _n: int in 3:
		_steps.step_back()
		await _frames(20)
	_check("the bar three steps on and back, as it grows and shrinks with a step's parts, moved none of them (%s)"
		% _said(_moves.slice(moved_before)), _moves.size() == moved_before)
	process_frame.disconnect(_watch)
	var bar: Rect2 = _steps.get_global_rect()
	var row_foot: float = 0.0
	var over: Array[String] = []
	for name: String in ["_fit", "_save", "_share"]:
		var rect: Rect2 = (_simple.get(name) as Control).get_global_rect()
		row_foot = maxf(row_foot, rect.end.y)
		if rect.intersects(bar):
			over.append(name.trim_prefix("_"))
	_check("the bar under the row of Fit, Save and Share, over none of it (the bar's top %d, the row's foot %d%s)"
		% [bar.position.y, row_foot, (", over " + ", ".join(over)) if not over.is_empty() else ""],
		over.is_empty() and bar.position.y >= row_foot - 0.5)
	var covered: Array[String] = []
	for name: String in WATCHED:
		var control: Control = _simple.get(name) as Control
		if control != null and control.is_visible_in_tree() and control.get_global_rect().intersects(bar):
			covered.append(name.trim_prefix("_"))
	_check("the bar over none of the layer's buttons shown (%s)" % (", ".join(covered) if not covered.is_empty()
		else "none"), covered.is_empty())
	_check("the bar inside the window (%s in %s)" % [str(bar), str(window.size)], window.grow(0.5).encloses(bar))
	var room: Rect2 = _simple.call("model_room", window)
	_check("the model's room starts under the bar (%d, the bar's foot %d)" % [room.position.y, bar.end.y],
		room.position.y >= bar.end.y - 1.0)
	var pt: float = _pt()
	print("  the model's room %dx%d pt from %d before the bar, %dx%d pt from %d with it, in %dx%d pt"
		% [room_before.size.x * pt, room_before.size.y * pt, room_before.position.y * pt, room.size.x * pt,
		room.size.y * pt, room.position.y * pt, window.size.x * pt, window.size.y * pt])


## Each frame once the model is in: what moved of the watched controls.
func _watch() -> void:
	if not _watching or _simple == null:
		return
	for name: String in WATCHED:
		var control: Control = _simple.get(name) as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var rect: Rect2 = control.get_global_rect()
		if not _first.has(name):
			_first[name] = rect
		elif not (_first[name] as Rect2).is_equal_approx(rect):
			_moves.append({"frame": Engine.get_process_frames(), "name": name.trim_prefix("_"),
				"from": _first[name], "to": rect})
			_first[name] = rect


## Points of the screen (the window's pixels, a phone's CSS points) to one
## of the layer's units, scaled as the app scales its interface.
func _pt() -> float:
	return float(DisplayServer.window_get_size().x) / maxf(root.get_visible_rect().size.x, 1.0)


func _said(moves: Array) -> String:
	if moves.is_empty():
		return "none"
	var words: Array[String] = []
	for move: Dictionary in moves.slice(0, 6):
		var from: Rect2 = move["from"]
		var to: Rect2 = move["to"]
		words.append("%s %d pt %s at frame %d%s" % [move["name"], roundi((absf(to.position.y - from.position.y)
			+ absf(to.position.x - from.position.x)) * _pt()), "down" if to.position.y > from.position.y
			else "up/across", int(move["frame"]), "" if _bar_frame < 0 else " (bar up at %d)" % _bar_frame])
	return "; ".join(words) + ("; %d more" % (moves.size() - 6) if moves.size() > 6 else "")


# -- the stand-in library --------------------------------------------------------


## serve.py answering the library's index (an omr-346-2 entry of its own, in
## the run's data folder) and library/omr/ from vendor/omr/files.
func _start_server() -> void:
	var folder: String = ProjectSettings.globalize_path("user://steproom_library")
	DirAccess.make_dir_recursive_absolute(folder)
	var index: Dictionary = {"version": 1, "models": [{
		"id": SET_ID, "kind": "set", "set": "346-2", "name": "House with Car",
		"theme": "Town > Classic Town", "year": 1981, "parts": 165,
		"file": "library/omr/346-2.mpd", "cover": "library/covers/%s.webp" % SET_ID,
		"author": "the OMR's author", "licence": "CCAL 2.0",
		"page": "https://library.ldraw.org/omr/sets/346-2", "alternate_of": null}]}
	var file := FileAccess.open(folder + "/index.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(index))
	file.close()
	_server = OS.create_process("python3", [ProjectSettings.globalize_path("res://tools/web/serve.py"),
		folder, str(_port), "--library", folder, "--omr", ProjectSettings.globalize_path("res://vendor/omr/files")])
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % _port)


func _stop_server() -> void:
	if _server > 0:
		OS.kill(_server)
		_server = 0


## The window, and its top third where the row and the bar stand.
func _pic(name: String) -> void:
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_pictures) if _pictures.begins_with("res://") \
		or _pictures.begins_with("user://") else _pictures
	DirAccess.make_dir_recursive_absolute(folder)
	var image: Image = root.get_texture().get_image()
	image.save_png("%s%s_%s.png" % [folder, _size, name])
	var top: Image = image.get_region(Rect2i(0, 0, image.get_width(), int(image.get_height() * 0.4)))
	top.save_png("%s%s_%s_top.png" % [folder, _size, name])
