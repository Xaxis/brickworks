## tabpaint (rel-m410): a phone's and a tablet's Colour sheet opens on the
## colours a builder reaches for, and a finger's tap on one paints the
## selection, one undo step.
##
##   godot --path . --resolution 768x1024 --script src/dev/tabpaint_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1024x768 tools/probe.sh tabpaint_probe --pictures=@out
##   PROBE_SIZE=390x844 tools/probe.sh tabpaint_probe --pictures=@out
##
## Laid out as a browser this size lays it out (a tablet's panel down the
## right at 768 x 1024 and 1024 x 768, a phone's sheet at 390 x 844), dark
## then light: one part selected, Colour tapped in the foot row. Then Blue's
## swatch is whole in sight in the sheet as it opens, under no list's foot
## (Main._cut_off) and inside the window, with no scrolling; Dark Blue, a
## colour from the kinds below, is there too, further down. Blue tapped by a
## finger where it is drawn paints the part Blue, one step on the history,
## and one Undo puts the part's own colour back.
##
## rel-m410 (uxfixD's one picker in the sheet, four named swatches across)
## had Blue ten rows under the tablet panel's foot at 768 x 1024 and
## 1024 x 768: the sheet listed Solid from white through the greens first,
## and tablet_flow's tap went off the screen. --pictures=DIR keeps each
## sheet as it opens, <size>_<theme>_colours.png.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
const BLUE := 1
const DARK_BLUE := 272

var _failures: int = 0
var _main: Node
var _out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device: this probe needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	Account._clear()
	var size: Vector2i = DisplayServer.window_get_size()
	# As a browser this size lays it out (Phone._wanted, with a finger).
	Phone._on = 1
	Phone._wide = float(mini(size.x, size.y)) >= Phone.NARROW
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	var factor: float = Phone.tablet_factor(Room.across(), Room.down()) * ShellPrefs.interface_size() \
		if Phone.wide() else main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
	root.content_scale_factor = factor
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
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
	await SignInHelper.put_away_first_screen(_main)
	var phone: PhoneShell = _main.get("_phone") as PhoneShell
	if not _check("laid out for a finger, %s (%d x %d)" % ["wide, a tablet's" if Phone.wide() else "a phone's",
			size.x, size.y], phone != null):
		_finish()
		return
	phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	root.content_scale_factor = factor
	var library: PartLibrary = _main.get("_library")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 900:
		if library.search_ready() and world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		var theme: String = "dark" if dark else "light"
		print("\n%s" % theme)
		await _round(phone, theme)
	BwTheme.set_dark(self, true)
	_finish()


## One part selected, Colour tapped, Blue judged in sight and tapped, Undo.
func _round(phone: PhoneShell, theme: String) -> void:
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var shell: Shell = _main.get("_shell")
	builder.empty_hand()
	shell.run("mode_select")
	await _settle()
	var part: BrickWorld.Brick = null
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		if brick is BrickWorld.Brick and not (brick as BrickWorld.Brick).color_code in [BLUE, DARK_BLUE]:
			part = brick
			break
	if not _check("a part to paint", part != null):
		return
	var own: int = part.color_code
	builder.clear_selection()
	builder.selection[part.id] = true
	builder.selection_changed.emit(1)
	await _settle()
	await _tap(phone.controls_by_name().get("phone_colour"))
	await _settle()
	var named: Dictionary = phone.controls_by_name()
	_check("Colour: the sheet is open (%s)" % str(named.has("phone_panel_colour")), named.has("phone_panel_colour"))
	var blue: Control = named.get("phone_swatch_%d" % BLUE)
	var window: Rect2 = root.get_visible_rect()
	var cut: Control = _main.call("_cut_off", blue) as Control if blue != null else null
	var seen: bool = blue != null and blue.is_visible_in_tree() and cut == null \
		and window.grow(0.5).encloses(blue.get_global_rect())
	_check("Blue whole in sight as the sheet opens, nothing scrolled (%s%s)" % [
		str(blue.get_global_rect()) if blue != null else "no swatch",
		", under %s's foot" % cut.name if cut != null else ""], seen)
	var far: Control = named.get("phone_swatch_%d" % DARK_BLUE)
	_check("Dark Blue listed too, further down (%s)" % [str(far.get_global_rect()) if far != null else "none"],
		far != null and blue != null and far.get_global_rect().position.y > blue.get_global_rect().position.y)
	await _shot(theme + "_colours")
	if not seen:
		await _tap(named.get("phone_sheet_colour_done"))
		await _settle()
		return
	var depth: int = builder.history_depth()
	await _tap(blue)
	await _settle()
	_check("Blue tapped: the part is Blue (%d, was %d), one step (%d to %d)" % [part.color_code, own, depth,
		builder.history_depth()], part.color_code == BLUE and builder.history_depth() == depth + 1)
	shell.run("undo")
	await _settle()
	_check("Undo: its own colour back (%d)" % part.color_code, part.color_code == own)
	if (phone.controls_by_name() as Dictionary).has("phone_panel_colour"):
		await _tap(phone.controls_by_name().get("phone_sheet_colour_done"))
		await _settle()


## A finger's tap where [param control] is drawn, the pointer there first so
## a button counts its press (Main heard it as a person's).
func _tap(control: Control) -> void:
	if control == null:
		_check("a control to tap", false)
		return
	var at: Vector2 = root.get_final_transform() * (control.get_screen_transform() * (control.size * 0.5))
	Input.warp_mouse(at)
	await _frames(3)
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = at
		touch.pressed = down
		Input.parse_input_event(touch)
		await _frames(4)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty():
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var size: Vector2i = DisplayServer.window_get_size()
	var path: String = ProjectSettings.globalize_path(_out.path_join("%dx%d_%s.png" % [size.x, size.y, name]))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _finish() -> void:
	print("")
	if _failures == 0:
		print("tabpaint probe: the Colour sheet opens on Blue in sight, and a tap on it paints, one undo")
	else:
		print("tabpaint probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
