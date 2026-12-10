## A row a phone's sheet lets flow still reads as the row it was (reds6).
##
##   godot --path . --resolution 390x844 --script src/dev/rowflow_probe.gd -- --pictures=DIR
##
## TouchSizing lets a row too wide for a phone's sheet flow: it moves the
## row's children into an HFlowContainer inside the row. Settings fitted its
## rows by their second child, which was then gone, and threw a script error
## each time a section was shown at Interface size 150% (phonelook2). Render's
## saved views, the share view's Build together seats, Build it's party chips
## and the parts list's swaps read their rows the same way. Here, on a phone
## at Interface size 150%, each is shown, every row of it made to flow as the
## sheet's fitter does, and read again: Render's views still name their Look
## from it and Queue buttons, the seats and chips still say their words, with
## no script error on the way (probe.sh fails a run that prints one).
extends SceneTree

const VIEW := "Front of the lighthouse"

var _failures: int = 0
var _main: Node
var _pictures: String = ""
var _size_was: float = 1.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no window — this probe needs one")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	var window: Vector2i = DisplayServer.window_get_size()
	Phone._on = 1
	Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
	Input.emulate_touch_from_mouse = true
	_size_was = ShellPrefs.interface_size()
	ShellPrefs.put("interface_size", 1.0)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = false
	var phone: PhoneShell = _main.get("_phone") as PhoneShell
	if not _check("a phone's layout (PhoneShell)", phone != null):
		_finish()
		return
	phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	await _scale_to(1.5)
	print("  at 150%%, %s units across" % root.get_visible_rect().size.x)
	await _render_views()
	# The share view and Build it are a viewer's (a model opened by its link,
	# Main._enter_view): the app started again as one, at 150% again.
	_main.queue_free()
	await _frames(4)
	_main = load("res://src/main.tscn").instantiate()
	_main.set("_viewing", "rowflowprobe")
	root.add_child(_main)
	await _frames(120)
	phone = _main.get("_phone") as PhoneShell
	if phone != null:
		phone.holds_scale = true
	await _scale_to(1.5)
	await _share_seats()
	await _party_chips()
	_finish()


## Render on its Queue tab with a view saved with the model: its row flowed,
## the row's buttons still found by the view's name.
func _render_views() -> void:
	var world: BrickWorld = _main.get("_world")
	world.saved_views = [{"name": VIEW, "yaw": 0.5, "pitch": 0.3, "distance": 400.0,
		"focus": [0.0, 0.0, 0.0], "square": false}]
	_main.call("open_render_queue")
	await _frames(40)
	var render: Control = _main.get("_render") as Control
	var rows: VBoxContainer = render.get("_views_rows") as VBoxContainer if render != null else null
	if not _check("Render open on its Queue tab, the saved view listed (%d rows)" % [
			rows.get_child_count() if rows != null else -1], rows != null and rows.get_child_count() == 1
			and rows.is_visible_in_tree()):
		return
	var flowed: int = _flow_all(rows)
	await _frames(10)
	await _picture("render_views")
	var named: Dictionary = render.call("controls_by_name")
	var look: Button = named.get("render_view_look_" + VIEW) as Button
	var queue: Button = named.get("render_view_queue_" + VIEW) as Button
	_check("its row flowed (%d) and still names Look from it (%s) and Queue (%s)" % [flowed,
		look.text if look != null else "none", queue.text if queue != null else "none"],
		flowed >= 1 and look != null and queue != null and look.text == "Look from it"
		and queue.text == "Queue" and look.is_visible_in_tree() and queue.is_visible_in_tree())
	var held: BwPanel = BwPanel.of(render)
	if held != null and held.dialog != null:
		held.dialog.close(BwDialog.Result.DISMISSED)
	await _frames(20)


## The share view's Build together card with two seats: each seat's row
## flowed, its words still read.
func _share_seats() -> void:
	var view: Control = _main.get("_share_view") as Control
	if not _check("the share view is made", view != null):
		return
	view.call("show_party", {"live": true, "dealt": 1, "seat": 1, "code": "ABCD", "seats": [
		{"name": "Ada", "colour": "#f9c71f", "done": 2, "of": 5, "me": true},
		{"name": "Grace", "colour": "#3c78c3", "done": 1, "of": 5}]})
	await _frames(20)
	var seats: VBoxContainer = view.get("_party_seats") as VBoxContainer
	var flowed: int = _flow_all(seats)
	await _frames(10)
	var said: Array = ((view.call("page_state") as Dictionary).get("party", {}) as Dictionary).get("seats", [])
	_check("Build together's seats flowed (%d) and still say %s" % [flowed, str(said)], flowed == 2
		and said == ["Ada (you) 2 of 5", "Grace 1 of 5"])
	view.call("hide_party")
	await _frames(10)


## Build it's party chips, each a dot and its words: flowed, still read.
func _party_chips() -> void:
	var build: Node = _main.get("_build_mode")
	if not _check("Build it is made", build != null):
		return
	build.call("show_party", [{"name": "Ada", "colour": Color.YELLOW, "done": 2, "of": 5, "me": true},
		{"name": "Grace", "colour": Color.BLUE, "done": 1, "of": 5}], false, false)
	await _frames(10)
	var chips: Control = build.get("_party_row") as Control
	var flowed: int = _flow_all(chips)
	await _frames(4)
	var said: Array = (build.call("_party_page_state") as Dictionary).get("chips", [])
	_check("Build it's party chips flowed (%d) and still say %s" % [flowed, str(said)],
		flowed == 2 and said == ["Ada (you) 2 of 5", "Grace 1 of 5"])


## Every row with two children or more under [param under] let flow as a
## phone's sheet lets a row too wide for it flow (TouchSizing._flow_rows,
## at a width none fits): how many flowed.
func _flow_all(under: Node) -> int:
	if under == null:
		return 0
	TouchSizing._flow_rows(under, 8.0)
	var flowed: int = 0
	for found: Node in under.find_children("*", "HBoxContainer", true, false):
		if found.get_child_count() > 0 and found.get_child(0) is HFlowContainer:
			flowed += 1
	return flowed


## The window drawn at Interface size [param size], as Settings sets it.
func _scale_to(size: float) -> void:
	ShellPrefs.put("interface_size", size)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, size, true)
	if Phone.wide():
		root.content_scale_factor = Phone.tablet_factor(Room.across(), Room.down()) * size
	await _frames(40)


func _picture(what: String) -> void:
	if _pictures.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null:
		var path: String = _pictures.path_join("%s_%dx%d.png" % [what, image.get_width(), image.get_height()])
		if image.save_png(path) == OK:
			print("    picture: %s" % path)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	ShellPrefs.put("interface_size", _size_was)
	print("\n%s" % ("rowflow: every flowed row reads as it was" if _failures == 0
		else "rowflow: %d FAILED" % _failures))
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
