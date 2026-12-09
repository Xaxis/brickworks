## The minifigure builder's colours on the one colour picker (polish5):
##
##   godot --path . --resolution 1440x900 --script src/dev/polish5_minifig_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh polish5_minifig_probe --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh polish5_minifig_probe --pictures=DIR --light
##   PROBE_SIZE=390x844 tools/probe.sh polish5_minifig_probe --pictures=DIR --phone
##
## Minifigure opened from its command as a person opens it, the torso's slot
## pressed (on a phone: its row, the slot's choices taking the slots' turn):
## its colours are the ColourPicker every other host shows (All colours, the
## phone's Colour sheet, Simple's), not a strip of 14-unit squares of its
## own: named swatches, what the torso comes in first under "… comes in",
## each with in how many sets, then the colours by kind; the torso's colour
## lit. Dark Blue clicked where it shows colours the torso at once, lit, and
## the note under the parts says "Torso: Dark Blue."; the hips follow the
## legs as before. The colours at a desk are a row and a half of swatches
## tall, under the parts, inside the dialog; on a phone their own list,
## inside the window. --pictures=DIR (not --out, the app's export) takes
## minifig_<theme or 390>_colours.png and _dark_blue.png.
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell
var _out: String = ""
var _theme: String = "dark"
var _phone: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out.path_join("minifig_%s_%s.png" % [_theme if not _phone else "390", name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  polish5_minifig: needs a window (its pictures and the swatches clicked are the point)")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	_phone = OS.get_cmdline_user_args().has("--phone")
	ShellPrefs.kept_by_a_check = true
	if _phone:
		Phone._on = 1
		Phone._wide = false
		Input.emulate_touch_from_mouse = true
		ShellPrefs.put("interface_size", 1.0)
	Account.where = "user://probe_session.json"
	Account._clear()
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
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	_shell = _main.get("_shell")
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
	if OS.get_cmdline_user_args().has("--light"):
		_theme = "light"
		ThemeChoice.choose("light")
	await _settle()
	await _colours()
	ThemeChoice.choose("system")
	print("\npolish5_minifig: %d failures" % _failures)
	print("polish5_minifig: %s" % ("passed" if _failures == 0 else "FAILED"))
	quit(0 if _failures == 0 else 1)


func _colours() -> void:
	print("\n  The minifigure builder's colours")
	_check("Minifigure opens from its command", _shell.run("minifig"))
	var dialog: BwDialog = null
	for _n: int in 240:
		await process_frame
		dialog = BwDialog.newest()
		if dialog != null and dialog.is_shown():
			break
	await _settle()
	var figures: MinifigDialog = _main.get("_figures")
	if not _check("it is up (%s)" % (figures.get_class() if figures != null else "none"),
			figures != null and figures.is_visible_in_tree()):
		return
	var torso: Button = (figures.get("_slot_buttons") as Dictionary).get("torso")
	await _press(torso)
	await _settle()
	var picker: Variant = figures.get("_palette")
	if not _check("the torso's colours are the one picker, ColourPicker (%s)" % [picker],
			picker is ColourPicker):
		return
	var colours: ColourPicker = picker
	var lead: Label = colours.find_child("PartColoursTitle", true, false) as Label
	var shown: int = int(figures.figure.colours["torso"])
	var lit: Control = colours.swatch(shown)
	_check("what the torso comes in leads: \"%s\", its colour (%d) lit" % [lead.text if lead != null else "none",
		shown], lead != null and lead.text.ends_with("comes in") and lit != null and bool(lit.get("lit")))
	var box: Rect2 = (dialog.get_node(^"%Panel") as Control).get_global_rect() if dialog != null else Rect2()
	var window: Rect2 = Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var at: Rect2 = colours.get_global_rect()
	var whole: Control = colours if not _phone else figures.get("_palette_scroll") as Control
	var tall: float = whole.get_global_rect().size.y if whole != null else 0.0
	_check("the colours %.0f units tall, a row and more of swatches (%.0f a row), inside the %s"
		% [tall, colours.row_tall(), "window" if _phone else "dialog"],
		tall >= colours.row_tall() * 1.15 and (window.encloses(at.intersection(window)) if _phone
			else box.grow(1.0).encloses(at)))
	await _shot("colours")
	var blue: Control = figures.colour_swatch(272)
	await _frames(4)
	if not _check("Dark Blue is in the picker", blue != null):
		return
	await _press(blue)
	await _settle()
	var now: int = int(figures.figure.colours["torso"])
	var note: Label = figures.get("_colour_note")
	_check("Dark Blue clicked colours the torso at once, lit, said under the parts: \"%s\"" % note.text,
		now == 272 and bool((colours.swatch(272) as Control).get("lit"))
		and not bool((colours.swatch(shown) as Control).get("lit")) and note.text == "Torso: Dark Blue.")
	await _shot("dark_blue")


## [param control] pressed where it is drawn, scrolled into sight first, as a
## person clicks it (or taps it on a phone).
func _press(control: Control) -> void:
	if control == null:
		_check("there is a control to press", false)
		return
	var scroll: Node = control.get_parent()
	while scroll != null and not (scroll is ScrollContainer):
		scroll = scroll.get_parent()
	if scroll != null:
		(scroll as ScrollContainer).ensure_control_visible(control)
		await _frames(4)
	# Where it is drawn: the dialog's layer is at the surfaces' scale.
	var at: Vector2 = (_main.get_viewport().get_final_transform()
		* (_main.call("drawn_rect", control) as Rect2)).get_center()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		Input.parse_input_event(click)
		await _frames(3)
