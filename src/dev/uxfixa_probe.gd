## Nothing over the model, and one status line (uxfixA; uxaudit3's items 1,
## 2 and 9, docs/STUDIO_LAYOUT.md):
##
##   godot --path . --resolution 390x844 --script src/dev/uxfixa_probe.gd -- --touch
##   PROBE_SIZE=390x844 tools/probe.sh uxfixa_probe --pictures=DIR --touch
##   PROBE_SIZE=1366x1024 tools/probe.sh uxfixa_probe --pictures=DIR --touch
##   PROBE_SIZE=1024x768 tools/probe.sh uxfixa_probe --pictures=DIR --touch
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixa_probe --pictures=DIR
##
## By touch (--touch; a phone or a tablet as the window's size says), the
## first visit's car, Full: a part selected and Move on. The status line a
## zone of its own over the dock (or along the foot beside a phone's rail),
## the model's room ending over it; what was just said on it, the model's
## name still on the top bar; Fit on the bar or More's, never over the model;
## no control of the phone's over the model. The Colour sheet up over Move's
## arrows: the arrows drawn under every bar, sheet and panel (their layer
## under the HUD's). Then Simple: its own Save, Share, Undo, Redo, Fit and
## line never shown, the bar's Undo and one Share, the status line right
## over the tray saying Simple's words, and on a tablet the model's name on
## the bar. At a desk (no --touch): Measure says what it measures on the
## status line, and no words of it lie over the model.
## --pictures=DIR (not --out, the app's export) takes a picture at each.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = "user://uxfixa"
var _touch: bool = false
var _phone: PhoneShell
var _tag: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = true
	_touch = OS.get_cmdline_user_args().has("--touch")
	var window: Vector2i = DisplayServer.window_get_size()
	_tag = "%dx%d" % [window.x, window.y]
	if _touch:
		Phone._on = 1
		Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
		Input.emulate_touch_from_mouse = true
		ShellPrefs.put("interface_size", 1.0)
	Account.where = "user://probe_session.json"
	Account._clear()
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
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	print("uxfixa: a %s window%s" % [_tag, ", by touch" if _touch else ""])
	if _touch:
		await _by_touch()
	else:
		await _at_a_desk()
	_finish()


func _by_touch() -> void:
	_phone = _main.get("_phone") as PhoneShell
	if not _check("a phone's or a tablet's layout (PhoneShell)", _phone != null):
		return
	# Drawn at a browser's scale, as phonelook2_probe holds it.
	_phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, 1.0, true)
	if Phone.wide():
		root.content_scale_factor = Phone.tablet_factor(Room.across(), Room.down())
	await _settle()
	var how: String = "a tablet" if _phone.wide else ("a phone on its side" if _phone.side else "a phone upright")
	print("  %s" % how)
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var shell: Shell = _main.get("_shell")
	var bricks: Array = (world.get("_bricks") as Dictionary).values()
	if not _check("the car is on the screen (%d parts)" % bricks.size(), not bricks.is_empty()):
		return
	var chosen: BrickWorld.Brick = bricks[bricks.size() / 2]
	builder.select_brick(chosen.id, false)
	shell.run("mode_move")
	await _settle()
	_strip_checks("Full, a part selected, Move on")
	var name_field: Control = _phone.get("_name")
	_phone.say("Placed Brick 2 x 4")
	await _frames(10)
	var strip_words: Label = _phone.get("_strip_words")
	_check("what was just said is on the status line (\"%s\")" % strip_words.text,
		strip_words.text.begins_with("Placed"))
	_check("...and the model's name stays on the top bar", name_field.is_visible_in_tree()
		and is_equal_approx(name_field.modulate.a, 1.0))
	var fit: Button = _phone.get("_fit")
	var top: Control = _phone.get("_top")
	if _phone.wide or _phone.side:
		_check("Fit on the top bar (%s in %s)" % [fit.get_global_rect(), top.get_global_rect()],
			fit.is_visible_in_tree() and top.get_global_rect().grow(1.0).encloses(fit.get_global_rect()))
	else:
		_check("Fit is More's on a phone held upright, not over the model", not fit.is_visible_in_tree())
	_nothing_over("Full, Move on")
	_bar_said("Full")
	await _shot(_tag + "_full_move")
	# The Colour sheet over Move's arrows.
	var verbs: EditVerbs = _main.get("_verbs")
	var handles: Node = verbs.handles
	_check("Move's arrows are drawn on the selection", handles != null and bool(handles.call("shown")))
	var hud: CanvasLayer = _main.get_node("HUD") as CanvasLayer
	var layers: Array[String] = []
	var over: int = 0
	for layer: Node in _main.find_children("*", "CanvasLayer", true, false):
		if not layer is ViewOverlays:
			continue
		layers.append("%s %d" % [layer.get_parent().name, (layer as CanvasLayer).layer])
		if (layer as CanvasLayer).layer >= hud.layer:
			over += 1
	_check("the arrows, panes and points draw under the HUD's bars, sheets and panels (%s; HUD %d)"
		% [", ".join(layers), hud.layer], not layers.is_empty() and over == 0)
	var colour: Button = _phone.controls_by_name().get("phone_colour")
	colour.pressed.emit()
	await _settle()
	var sheet: Control = _phone.get("_colours")
	_check("the Colour sheet is up with Move on", bool(sheet.call("is_open")) and verbs.mode == "move")
	await _shot(_tag + "_colour_over_move")
	colour.pressed.emit()
	await _settle()
	shell.run("mode_select")
	builder.clear_selection()
	await _settle()
	# Simple.
	_main.call("use_controls", &"simple")
	await _settle()
	await _settle()
	var simple: Node = _main.get("_simple")
	if not _check("Simple is up", simple != null and (simple as CanvasItem).is_visible_in_tree()):
		return
	var own: Array[String] = []
	for name: String in ["_save", "_share", "_undo", "_redo", "_fit", "_pill"]:
		var control: Control = simple.get(name)
		if control != null and control.is_visible_in_tree():
			own.append(name.trim_prefix("_"))
	_check("Simple's own Save, Share, Undo, Redo, Fit and line are not over the model (%s)" % ", ".join(own),
		own.is_empty())
	var undo: Button = _phone.controls_by_name().get("phone_undo")
	_check("the top bar's Undo is Simple's", undo != null and undo.is_visible_in_tree())
	var shares: Array[String] = []
	for found: Node in _main.get_node("HUD").find_children("*share*", "BaseButton", true, false):
		if (found as Control).is_visible_in_tree():
			shares.append(str(found.name))
	_check("one Share (%s)" % ", ".join(shares), shares.size() == 1)
	if _phone.wide or _phone.side:
		_check("the model's name on the top bar in Simple", name_field.is_visible_in_tree())
	_bar_said("Simple")
	var simple_buttons: Dictionary = simple.call("controls_by_name")
	_check("a check's simple_undo presses the bar's Undo", simple_buttons.get("simple_undo") == undo)
	_strip_checks("Simple")
	var tray: Control = simple.get("_foot")
	var strip: Control = _phone.get("_strip")
	if not bool(simple.get("_side")):
		_check("the status line stands right over Simple's tray (%.0f, tray at %.0f)"
			% [strip.get_global_rect().end.y, tray.get_global_rect().position.y],
			absf(strip.get_global_rect().end.y - tray.get_global_rect().position.y) <= 1.0)
	var said: String = str(simple.call("status_words"))
	_check("it says Simple's words (\"%s\", Simple's \"%s\")" % [strip_words.text, said],
		not strip_words.text.is_empty() and said.begins_with(strip_words.text.trim_suffix("…").get_slice(" · ", 0)))
	_nothing_over("Simple")
	await _shot(_tag + "_simple")
	_main.call("use_controls", &"full")
	await _settle()


## The status line where it belongs: shown, a zone of its own the model's
## room ends over, over the dock (or along the foot beside the rail).
func _strip_checks(when: String) -> void:
	var strip: Control = _phone.get("_strip")
	var view: Control = _main.get("_over_model")
	if not _check("%s: the status line shows" % when, strip != null and strip.is_visible_in_tree()):
		return
	var rect: Rect2 = strip.get_global_rect()
	var room: Rect2 = view.get_global_rect()
	var simple: Node = _main.get("_simple")
	if simple != null and (simple as CanvasItem).is_visible_in_tree():
		room = simple.call("model_room", root.get_visible_rect())
	_check("%s: the model's room ends over it (room to %.0f, line from %.0f)" % [when, room.end.y, rect.position.y],
		rect.position.y >= room.end.y - 1.0)
	_check("%s: 28 points high (%.1f)" % [when, rect.size.y / _phone.p(1.0)],
		absf(rect.size.y / _phone.p(1.0) - PhoneShell.STRIP) <= 0.5)
	var row: Control = _phone.get("_row")
	if not _phone.side and row.is_visible_in_tree():
		_check("%s: right over the dock" % when, absf(rect.end.y - row.get_global_rect().position.y) <= 1.0)


## No control of the phone's own, or Simple's, over the model's room but in
## a sheet: the cube's corner is a phone's Fit no more.
func _nothing_over(when: String) -> void:
	var view: Rect2 = (_main.get("_over_model") as Control).get_global_rect()
	var simple: Node = _main.get("_simple")
	var in_simple: bool = simple != null and (simple as CanvasItem).is_visible_in_tree()
	if in_simple:
		view = simple.call("model_room", root.get_visible_rect())
	var on_model: Array[String] = []
	var places: Array[Node] = [_phone]
	if in_simple:
		places.append(simple)
	for place: Node in places:
		for found: Node in place.find_children("*", "Control", true, false):
			var control := found as Control
			if not (control is BaseButton or control is Label) or not control.is_visible_in_tree():
				continue
			if control is Label and (control as Label).text.strip_edges().is_empty():
				continue
			if _in_sheet(control):
				continue
			# The empty plate's own offers (Start from a picture, Describe it),
			# its empty state while nothing is built: not of the bars, and the
			# desk's bell they go to there has no touch home yet.
			if str(control.name) in ["simple_from_picture", "simple_describe", "simple_stop_run"]:
				print("    the empty plate's offer: %s" % control.name)
				continue
			var rect: Rect2 = control.get_global_rect()
			if rect.grow(-1.0).intersects(view):
				on_model.append("%s %s" % [control.name, rect])
	for line: String in on_model.slice(0, 8):
		print("    on the model: " + line)
	_check("%s: nothing of the bars over the model (%d)" % [when, on_model.size()], on_model.is_empty())


## The top bar's controls shown, left to right, in points: a measure.
func _bar_said(when: String) -> void:
	var name_field: Control = _phone.get("_name")
	var row: Node = name_field.get_parent()
	var said: Array[String] = []
	for child: Node in row.get_children():
		var control := child as Control
		if control != null and control.is_visible_in_tree():
			var rect: Rect2 = control.get_global_rect()
			said.append("%s %.0f+%.0f" % [control.name, rect.position.x / _phone.p(1.0), rect.size.x / _phone.p(1.0)])
	print("  measure top_bar %s: %s" % [when, ", ".join(said)])


func _in_sheet(control: Control) -> bool:
	var up: Node = control
	while up != null and up != _phone:
		if up is PhoneShell.Sheet:
			return true
		var script: Script = up.get_script() as Script
		if script != null and script.get_global_name() in [&"SimpleMore", &"Notices"]:
			return true
		up = up.get_parent()
	return false


func _at_a_desk() -> void:
	var verbs: EditVerbs = _main.get("_verbs")
	var shell: Shell = _main.get("_shell")
	shell.run("measure")
	await _settle()
	var measure: Node3D = _main.get("_measure")
	if not _check("Measure is out", measure != null and measure.active):
		return
	_check("the status line says what it measures (\"%s\")" % verbs.hint(),
		verbs.hint() == str(measure.call("words")) and verbs.hint().begins_with("Measuring"))
	var over: Array[String] = []
	for found: Node in (_main.get("_over_model") as Control).find_children("*", "Label", true, false):
		var label := found as Label
		if label.is_visible_in_tree() and label.text.begins_with("Measuring"):
			over.append(label.name)
	_check("...and no words of it over the model (%s)" % ", ".join(over), over.is_empty())
	await _shot(_tag + "_measure")
	shell.run("measure")
	await _settle()
	_check("Measure put away, the line says the tool again", not measure.active
		and not verbs.hint().begins_with("Measuring"))


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _finish() -> void:
	print("")
	if _failures == 0:
		print("uxfixa probe: nothing over the model, one status line")
	else:
		print("uxfixa probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
