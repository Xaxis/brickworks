## The studio's frame in fixed zones (studio2, 12-07; docs/STUDIO_LAYOUT.md):
## pictures of it beside the layout's, and the checks that its zones keep
## their promises: no visible control's rectangle over another's, nothing but
## the view cube over the model, no words cut or under 12 px, and on a phone
## every target 44 or more.
##
##   godot --path . --resolution 1440x900 --script src/dev/studio2_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh studio2_probe --pictures=DIR
##   PROBE_SIZE=1280x800 tools/probe.sh studio2_probe --pictures=DIR
##   PROBE_SIZE=1024x768 tools/probe.sh studio2_probe --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh studio2_probe --pictures=DIR --phone
##
## The first visit's car, the first screen put away, Full; nothing selected,
## then a part selected with Rotate on, each dark and light; then Simple.
## --pictures=DIR (not --out, the app's export) takes a picture of each.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = "user://studio2"
var _phone: bool = false
var _tag: String = ""


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--tag="):
			_tag = arg.trim_prefix("--tag=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	_phone = OS.get_cmdline_user_args().has("--phone")
	if _phone:
		Phone._on = 1
		Phone._wide = false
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
	var builder: Builder = _main.get("_builder")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	var tag: String = _tag if not _tag.is_empty() else "%dx%d" % [size.x, size.y]
	print("studio2: a %d x %d window%s" % [size.x, size.y, ", laid out for a finger" if _phone else ""])
	_check("the model is on the screen (%d parts)" % world.brick_count(), world.brick_count() > 0)
	var frame: Node = _main.get("_frame")
	if not _phone:
		_check("the studio's frame is mounted", frame != null)
		if frame == null:
			_finish()
			return
		await _zones(frame)
	builder.clear_selection()
	await _settle()
	_look("nothing selected")
	await _shot(tag + "_dark_nothing")
	var bricks: Array = (world.get("_bricks") as Dictionary).values()
	var chosen: BrickWorld.Brick = null
	for brick: Variant in bricks:
		if brick is BrickWorld.Brick and str((brick as BrickWorld.Brick).part_id).begins_with("3004"):
			chosen = brick
			break
	if chosen == null and not bricks.is_empty():
		chosen = bricks[bricks.size() / 2]
	if chosen != null:
		builder.select_brick(chosen.id, false)
		var shell: Shell = _main.get("_shell")
		shell.run("mode_rotate")
		await _settle()
		_check("one part selected", builder.selection.size() == 1)
		_look("a part selected, Rotate on")
		await _shot(tag + "_dark_selected")
		BwTheme.set_dark(self, false)
		await _settle()
		_look("light, a part selected")
		await _shot(tag + "_light_selected")
		shell.run("mode_select")
		builder.clear_selection()
		await _settle()
		await _shot(tag + "_light_nothing")
		BwTheme.set_dark(self, true)
		await _settle()
	if not _phone:
		_main.call("use_controls", &"simple")
		await _settle()
		await _settle()
		_look("Simple")
		await _shot(tag + "_dark_simple")
		_main.call("use_controls", &"full")
		await _settle()
	_finish()


## The six zones: their sizes, each beside the next, nothing over the model.
func _zones(frame: Node) -> void:
	var bar: Control = _main.get("_bar")
	var tool_bar: Control = frame.get("tool_bar")
	var left: Control = frame.get("left")
	var inspector: Control = frame.get("inspector")
	var shell: Shell = _main.get("_shell")
	var status: Control = shell.status
	var view: Control = _main.get("_over_model")
	_check("the app bar is 44 high (%.0f)" % bar.size.y, absf(bar.size.y - 44.0) <= 2.0)
	_check("the tool bar is 56 high, under it (%.0f)" % tool_bar.size.y, absf(tool_bar.size.y - 56.0) <= 1.0
		and absf(tool_bar.global_position.y - bar.get_global_rect().end.y) <= 1.0)
	_check("the status bar is 28 high, at the foot (%.0f)" % status.size.y, absf(status.size.y - 28.0) <= 2.0)
	_check("the left panel is beside the model (%s, model %s)" % [left.get_global_rect(), view.get_global_rect()],
		left.is_visible_in_tree() and left.get_global_rect().end.x <= view.get_global_rect().position.x + 1.0)
	var wide: float = root.get_visible_rect().size.x
	# Both side columns from Main.SIDES_BOTH_FROM across; narrower they take
	# turns and the model keeps 60% (tools/web/fit_check.mjs at 1100 x 700).
	var both_from: float = float((_main.get_script() as Script).get_script_constant_map()["SIDES_BOTH_FROM"])
	var points: float = Room.across()
	if points >= both_from:
		_check("the inspector is beside the model (%s)" % inspector.get_global_rect(),
			inspector.is_visible_in_tree() and inspector.get_global_rect().position.x >= view.get_global_rect().end.x - 1.0)
	else:
		_check("under %.0f points across the inspector waits for View (%.0f)" % [both_from, points],
			not inspector.is_visible_in_tree())
		_check("...and the model keeps 60%% of the width (%.0f%%)" % (view.size.x / wide * 100.0),
			view.size.x / wide >= 0.6)
		shell.run("panel_properties")
		await _settle()
		_check("View's Inspector stands beside the model in the left panel's place (%s)" % inspector.get_global_rect(),
			inspector.is_visible_in_tree() and not left.is_visible_in_tree()
			and inspector.get_global_rect().position.x >= view.get_global_rect().end.x - 1.0
			and view.size.x / wide >= 0.6)
		shell.run("panel_properties")
		await _settle()
		_check("closed again, the left panel is back", left.is_visible_in_tree() and not inspector.is_visible_in_tree())
	var tools: Dictionary = tool_bar.call("controls_by_name")
	var order: Array[String] = []
	# The Booklet's panel in Instructions' place since stepsbar (12-07): the
	# bar's Booklet is booklet_tools.
	for command: String in ["mode_select", "mode_place", "mode_move", "mode_rotate", "mode_hinge", "mode_connect",
			"mode_paint", "mode_clone", "mode_hide", "mode_delete", "timeline", "stability", "booklet_tools", "render"]:
		if tools.has("tool_" + command):
			order.append(command)
	_check("the tool bar holds the layout's 14 tools (%d)" % order.size(), order.size() == 14)
	var xs: Array[float] = []
	for command: String in order:
		xs.append((tools["tool_" + command] as Control).global_position.x)
	var sorted: Array[float] = xs.duplicate()
	sorted.sort()
	_check("...in the layout's order", xs == sorted)
	print("  measure window_units %.0f" % wide)
	# In the window's pixels, as a picture of it measures them: a short
	# window drew the bars and every word smaller than the layout (shortscreen).
	var px: float = root.content_scale_factor * _stretch()
	print("  measure bars_px app %.1f tool %.1f status %.1f (%.3f px a unit)" % [bar.size.y * px,
		tool_bar.size.y * px, status.size.y * px, px])


## The frame as it stands: no control over another, nothing but the view
## cube over the model, no words cut or under 12 px, a phone's targets 44.
func _look(when: String) -> void:
	var controls: Array[Control] = []
	_collect(_main.get_node("HUD"), controls)
	var scale: float = root.content_scale_factor * _stretch()
	var view: Control = _main.get("_over_model")
	var cube: Control = _main.get("_gizmo")
	var view_rect: Rect2 = view.get_global_rect() if view != null else Rect2()
	var overlaps: Array[String] = []
	var over_model: Array[String] = []
	var small: Array[String] = []
	var cut: Array[String] = []
	var fingers: Array[String] = []
	var rects: Array[Rect2] = []
	var smallest: float = INF
	var smallest_words: String = ""
	for control: Control in controls:
		rects.append(_seen_rect(control))
	for i: int in controls.size():
		var a: Control = controls[i]
		var ra: Rect2 = rects[i]
		if ra.size.x < 1.0 or ra.size.y < 1.0:
			continue
		if view != null and ra.grow(-1.0).intersects(view_rect) and not _under(a, cube) and not _under(a, view) \
				and not _is_viewport_part(a):
			over_model.append("%s %s" % [a.name, ra])
		if view != null and _under(a, view) and not _under(a, cube) and not _is_viewport_part(a):
			over_model.append("%s %s" % [a.name, ra])
		for j: int in range(i + 1, controls.size()):
			var b: Control = controls[j]
			var rb: Rect2 = rects[j]
			if rb.size.x < 1.0 or rb.size.y < 1.0 or _under(a, b) or _under(b, a):
				continue
			var both: Rect2 = ra.intersection(rb)
			if both.size.x > 1.0 and both.size.y > 1.0:
				overlaps.append("%s %s / %s %s" % [_path(a), ra, _path(b), rb])
		var words: String = _words(a)
		if not words.is_empty():
			var font_size: int = a.get_theme_font_size(&"font_size")
			if font_size * scale < smallest:
				smallest = font_size * scale
				smallest_words = words.left(20)
			if font_size * scale < 11.5:
				small.append("%s \"%s\" %.1f px" % [a.name, words.left(20), font_size * scale])
			if _cut(a, words):
				cut.append("%s \"%s\"" % [_path(a), words.left(30)])
		if _phone and (a is BaseButton or a is LineEdit) and (ra.size.x * scale < 43.5 or ra.size.y * scale < 43.5):
			fingers.append("%s %.0fx%.0f" % [a.name, ra.size.x * scale, ra.size.y * scale])
	for line: String in overlaps.slice(0, 8):
		print("    over: " + line)
	_check("%s: no control over another (%d)" % [when, overlaps.size()], overlaps.is_empty())
	for line: String in over_model.slice(0, 8):
		print("    on the model: " + line)
	_check("%s: nothing but the view cube over the model (%d)" % [when, over_model.size()], over_model.is_empty())
	print("  measure smallest_word %.1f px \"%s\" (%s)" % [smallest, smallest_words, when])
	for line: String in small.slice(0, 8):
		print("    small: " + line)
	_check("%s: no words under 12 px (%d)" % [when, small.size()], small.is_empty())
	for line: String in cut.slice(0, 8):
		print("    cut: " + line)
	_check("%s: no words cut (%d)" % [when, cut.size()], cut.is_empty())
	if _phone:
		for line: String in fingers.slice(0, 8):
			print("    small target: " + line)
		_check("%s: every target 44 or more (%d)" % [when, fingers.size()], fingers.is_empty())


## How many window pixels a unit of the interface is.
func _stretch() -> float:
	var size: Vector2i = DisplayServer.window_get_size()
	var visible: Vector2 = root.get_visible_rect().size
	return float(size.x) / visible.x / root.content_scale_factor if visible.x > 0.0 else 1.0


## What a person sees and presses: buttons, fields, words, pictures, in sight.
func _collect(node: Node, into: Array[Control]) -> void:
	var control := node as Control
	if control != null and not control.is_visible_in_tree():
		return
	if node is Window:
		return
	if control != null and (control is BaseButton or control is LineEdit or control is Label
			or control is TextureRect or control is Tree or control is RichTextLabel):
		if control.mouse_filter != Control.MOUSE_FILTER_IGNORE or control is Label or control is TextureRect:
			if not (control is Label and (control as Label).text.strip_edges().is_empty()) \
					and control.modulate.a > 0.05 and control.self_modulate.a > 0.05:
				into.append(control)
				if control is BaseButton or control is LineEdit or control is Tree:
					return
	for child: Node in node.get_children():
		_collect(child, into)


## [param control]'s rectangle as far as the boxes that clip it let it show.
func _seen_rect(control: Control) -> Rect2:
	var rect: Rect2 = control.get_global_rect()
	var up: Node = control.get_parent()
	while up != null:
		if up is Control and ((up as Control).clip_contents or up is ScrollContainer):
			rect = rect.intersection((up as Control).get_global_rect())
		up = up.get_parent()
	return rect


func _under(node: Node, above: Node) -> bool:
	return above != null and (node == above or above.is_ancestor_of(node))


## The model's own marks drawn in its room (the gizmos' words, the marquee,
## the comments' pins): of the scene, not controls laid over it.
func _is_viewport_part(control: Control) -> bool:
	var up: Node = control
	while up != null:
		if up.name in [&"Marquee", &"PinsView", &"PartPins", &"Measure", &"PivotMark"]:
			return true
		up = up.get_parent()
	return false


func _words(control: Control) -> String:
	if control is Label:
		return (control as Label).text
	if control is Button:
		return (control as Button).text
	return ""


## Whether [param words] are wider than the room [param control] gives them.
func _cut(control: Control, words: String) -> bool:
	var font: Font = control.get_theme_font(&"font")
	var font_size: int = control.get_theme_font_size(&"font_size")
	if font == null:
		return false
	if control is Label:
		var label := control as Label
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
			return false
		# The status line's hint is cut at a word with "…" by design, its
		# whole words in its tooltip (StatusBar): not words lost.
		if label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING and label.tooltip_text == label.text:
			return false
		var wide: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		return wide > label.size.x + 1.0
	if control is Button:
		var button := control as Button
		if button.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and not button.clip_text:
			return false
		var room: float = button.size.x
		var box: StyleBox = button.get_theme_stylebox(&"normal")
		if box != null:
			room -= box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT)
		if button.icon != null and button.vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER:
			room -= button.icon.get_width() + button.get_theme_constant(&"h_separation")
		var wide: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		return wide > room + 1.0
	return false


func _path(control: Control) -> String:
	var parent: Node = control.get_parent()
	return "%s/%s" % [parent.name if parent != null else "", control.name]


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


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("studio2 probe: the frame's zones keep the layout")
	else:
		print("studio2 probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
