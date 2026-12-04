## Three things a person met walking the studio on a phone, start to finish,
## each checked where the walk met it (phonewalk, 2026-12-04).
##
##   godot --path . --resolution 940x940 --script src/dev/phonewalk_probe.gd -- --pictures=DIR
##
## Laid out as a browser of each size lays the studio out with a finger
## (railfit_probe's way: the window sized inside Xvfb's larger screen, the
## browser's scale set, Interface size chosen as Settings chooses it), at
## 390 x 844 at 100% and 130%, 430 x 932, and 844 x 390 at 100% and 130%:
##
##   menu     In Simple the header's Menu is the only menu (no menu bar, no
##            More): it has Settings…, which opens Settings, and a brick
##            taken from the tray is still in hand after Settings is shut
##            (railfit's self-attack, Settings pressed with a part in hand).
##            Before, the Menu had About, feedback, the docs and Account, and
##            no Settings.
##   framing  In Full, the new model (a 32 x 32 baseplate) fitted: its
##            picture (its box's corners as drawn) fills at least 80% of the
##            room the bars leave, across or down. Framed by the ball round
##            it, it filled 37% across at 390 x 844.
##   tray     In Simple, the Bricks row shows the 2 x 4 and the 2 x 2 whole
##            on the screen. A row with room for fewer than six dropped them,
##            last in order of size, at 130% and on a phone on its side.
##
## A picture of each in --pictures (not --shots or --out: the app's own
## arguments).
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")

## The least share of the free room a fitted model's picture takes.
const FILL := 0.8

var _main: Node
var _phone: PhoneShell
var _shell: Shell
var _pictures: String = "user://phonewalk"
var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("phonewalk_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var first := Vector2i(390, 844)
	root.size = first
	await _frames(4)
	Phone._on = 1
	Phone._wide = false
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	root.content_scale_factor = _factor(first, 1.0)
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_phone = _main.get("_phone") as PhoneShell
	if _phone == null:
		_ok(false, "the phone's layout is made")
		_finish()
		return
	_phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	_shell = _main.get("_shell")
	(_main.get("_store") as ModelStore).keeps = false
	_shell.run("new")
	await _frames(30)
	for one: Array in [[Vector2i(390, 844), 1.0], [Vector2i(390, 844), 1.3], [Vector2i(430, 932), 1.0],
			[Vector2i(844, 390), 1.0], [Vector2i(844, 390), 1.3]]:
		var size: Vector2i = one[0]
		var scale: float = one[1]
		var label: String = "%dx%d_%d" % [size.x, size.y, roundi(scale * 100.0)]
		await _lay(size, scale)
		await _framing(label)
		await _tray(label)
		await _menu(label)
	_finish()


## Full, the model fitted: how much of the free room its picture takes.
func _framing(label: String) -> void:
	_main.call("use_controls", &"full")
	await _frames(30)
	_shell.run("fit_model")
	await _frames(150)
	var camera: CadCamera = _main.get("_camera")
	var box: AABB = _main.call("_built_bounds")
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for n: int in 8:
		var at: Vector2 = camera.unproject_position(box.get_endpoint(n))
		low = low.min(at)
		high = high.max(at)
	var picture := Rect2(low, high - low)
	var room: Rect2 = camera.clear_rect(picture.size)
	var fill: float = 0.0
	if room.size.x > 0.0 and room.size.y > 0.0:
		fill = maxf(picture.size.x / room.size.x, picture.size.y / room.size.y)
	_ok(fill >= FILL and room.encloses(picture.grow(-1.0)),
		"%s: Full, the new model fitted fills %.0f%% of the room the bars leave, inside it (picture %s in %s; at least %.0f%%)"
		% [label, fill * 100.0, _said(picture), _said(room), FILL * 100.0])
	print("MEASURE|%s|full_fit_fill|%.4f" % [label, fill])
	await _picture("full_fit_" + label)


## Simple's Bricks row: the 2 x 4 and the 2 x 2 on the screen, whole.
func _tray(label: String) -> void:
	_main.call("use_controls", &"simple")
	await _frames(40)
	var simple: Control = _main.get("_simple")
	var named: Dictionary = simple.call("controls_by_name")
	var screen: Rect2 = root.get_visible_rect()
	var shown: Array[String] = []
	for key: String in named:
		if key.begins_with("simple_brick_") and (named[key] as Control).is_visible_in_tree():
			shown.append(key.trim_prefix("simple_brick_"))
	for part: Array in [["3001", "2 x 4"], ["3003", "2 x 2"]]:
		var tile: Control = named.get("simple_brick_" + str(part[0])) as Control
		var whole: bool = tile != null and tile.is_visible_in_tree() and screen.encloses(tile.get_global_rect())
		_ok(whole, "%s: Simple's tray shows the %s brick whole on the screen (the row: %s)"
			% [label, part[1], ", ".join(shown)])
	await _picture("simple_tray_" + label)


## Simple's Menu: Settings… in it, opening Settings, a brick in hand kept.
func _menu(label: String) -> void:
	var simple: Control = _main.get("_simple")
	var builder: Builder = _main.get("_builder")
	simple.call("_tap_tile", "3004")
	await _frames(15)
	var held: bool = _in_hand(simple, builder)
	_ok(held, "%s: a tap on the tray's 1 x 2 puts it in hand" % label)
	_phone.call("_open_app_menu")
	await _frames(15)
	var popup: PopupMenu = (_main.get("_bar") as ModelBar).mark.get_popup()
	var words: String = _shell.command("settings").words
	var rows: Array[String] = []
	var at: int = -1
	for index: int in popup.item_count:
		if popup.is_item_separator(index):
			continue
		rows.append(popup.get_item_text(index))
		if popup.get_item_text(index) == words:
			at = index
	_ok(popup.visible, "%s: Menu pressed in Simple drops its menu" % label)
	_ok(at >= 0 and not popup.is_item_disabled(at), "%s: in Simple, Menu has %s (its rows: %s)"
		% [label, words, ", ".join(rows)])
	await _picture("simple_menu_" + label)
	if at < 0:
		popup.hide()
		await _frames(5)
		return
	var id: int = popup.get_item_id(at)
	popup.hide()
	popup.id_pressed.emit(id)
	await _frames(40)
	var dialog: Control = _main.get("_controls") as Control
	var open: bool = dialog != null and dialog.is_visible_in_tree()
	_ok(open, "%s: Menu's %s opens Settings" % [label, words])
	await _picture("simple_settings_" + label)
	if open:
		var done: Button = dialog.get("_done") as Button
		if done != null:
			done.pressed.emit()
		else:
			dialog.hide()
		await _frames(30)
	_ok(not held or _in_hand(simple, builder),
		"%s: the 1 x 2 taken from the tray is still in hand after Settings is shut (chosen \"%s\", held \"%s\")"
		% [label, str(simple.get("_chosen")), str(builder.held_part)])
	# Put away for the next size.
	if str(simple.get("_chosen")) == "3004":
		simple.call("_tap_tile", "3004")
	await _frames(10)


func _in_hand(simple: Control, builder: Builder) -> bool:
	return str(simple.get("_chosen")) == "3004" and not str(builder.held_part).is_empty()


## The window at [param size], at Interface size [param scale], laid out as
## a browser of that size lays it out.
func _lay(size: Vector2i, scale: float) -> void:
	ShellPrefs.put("interface_size", scale)
	root.size = size
	await _frames(2)
	root.content_scale_factor = _factor(size, scale)
	await _frames(40)


func _factor(size: Vector2i, scale: float) -> float:
	var main_script: GDScript = load("res://src/main.gd")
	return main_script.sized_factor(float(size.x), float(size.y), true, scale, true)


func _said(rect: Rect2) -> String:
	return "(%.0f, %.0f) %.0f x %.0f" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null:
		image.save_png(ProjectSettings.globalize_path(_pictures.path_join(name + ".png")))


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _ok(passed: bool, what: String) -> void:
	_checks += 1
	if passed:
		print("  ok    " + what)
	else:
		_failures += 1
		print("  FAIL  " + what)


func _finish() -> void:
	print("phonewalk_probe: %d checks, %d failed" % [_checks, _failures])
	print("pictures in " + ProjectSettings.globalize_path(_pictures))
	quit(1 if _failures > 0 else 0)
