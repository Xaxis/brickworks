## The studio by keys alone (uxfixM; uxaudit6 item 4): Tab moves a visible
## ring and never folds the panels, F6 goes from region to region, a click
## leaves no ring, and placing by keys names Enter.
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixm_keys_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixm_keys_probe --pictures=DIR
##
## At 1440 x 900 with the first visit's model, dark and then light, each from
## the model having the keys: after 1, 5 and 14 Tabs the left panel and the
## right column are both still open and the control the keys are on has the
## design system's ring drawn round it (its own focus box, or FocusGuard's
## ring over the frame), read off the screen in the theme's focus colour;
## Shift+Tab goes back to the control before; Tab reaches the model's room,
## where the keys are the model's (nothing focused) and the ring goes round
## the view; F6 from the model goes to the app bar, the next to the tool bar,
## Shift+F6 back; a click on a tool takes it and leaves no ring; a part taken
## by the keys says Enter puts one down. --pictures=DIR (never --out, the
## app's export) takes a picture at each.
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell
var _out: String = ""
var _theme: String = "dark"


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(count: int) -> void:
	for _n: int in count:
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
	var path: String = _out.path_join("keys_%s_%s.png" % [_theme, name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _key(code: Key, shift: bool = false, ctrl: bool = false) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.shift_pressed = shift
		key.ctrl_pressed = ctrl
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame
	await _frames(3)


func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	Input.flush_buffered_events()
	await process_frame
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.position = at
		press.global_position = at
		press.pressed = down
		Input.parse_input_event(press)
		Input.flush_buffered_events()
		await process_frame
	await _frames(4)


func _focused() -> Control:
	return root.gui_get_focus_owner()


func _said(control: Control) -> String:
	if control == null:
		return "nothing"
	var name: String = control.accessibility_name
	if name.is_empty() and control is Button:
		name = (control as Button).text
	return "%s %s" % [control.get_class(), name.left(40)]


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://uxfixm_keys_session.json"
	Account._clear()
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
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
	_shell = _main.get("_shell")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	print("uxfixm_keys: %s" % str(DisplayServer.window_get_size()))
	for theme: String in ["dark", "light"]:
		_theme = theme
		ThemeChoice.choose(theme)
		await _settle()
		await _keys()
	print("uxfixm_keys: %s" % ("passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## Both side panels open, as the first visit at 1440 has them.
func _panels() -> String:
	return "left %s, right %s" % ["open" if bool(_main.call("side_open", "left")) else "FOLDED",
		"open" if bool(_main.call("side_open", "right")) else "FOLDED"]


func _both_open() -> bool:
	return bool(_main.call("side_open", "left")) and bool(_main.call("side_open", "right"))


## The colour on the screen just outside [param control]'s edges, the ring's
## band (BwTokens.FOCUS_OFFSET out, FOCUS_WIDTH wide), the nearest of its four
## sides to the focus colour; or the ring round [param rect] where given.
func _ring_seen(rect: Rect2) -> Color:
	if DisplayServer.get_name() == "headless":
		return Color.TRANSPARENT
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var scale: Transform2D = root.get_final_transform()
	var out: float = BwTokens.FOCUS_OFFSET + BwTokens.FOCUS_WIDTH * 0.5
	var want: Color = BwTokens.colour("focus", _theme == "dark")
	var best: Color = Color.TRANSPARENT
	var best_off: float = INF
	for spot: Vector2 in [Vector2(rect.position.x - out, rect.get_center().y),
			Vector2(rect.end.x + out, rect.get_center().y), Vector2(rect.get_center().x, rect.position.y - out),
			Vector2(rect.get_center().x, rect.end.y + out)]:
		var at: Vector2 = scale * spot
		var x: int = clampi(int(at.x), 0, image.get_width() - 1)
		var y: int = clampi(int(at.y), 0, image.get_height() - 1)
		var seen: Color = image.get_pixel(x, y)
		var off: float = absf(seen.r - want.r) + absf(seen.g - want.g) + absf(seen.b - want.b)
		if off < best_off:
			best_off = off
			best = seen
	return best


func _near_focus(seen: Color) -> bool:
	var want: Color = BwTokens.colour("focus", _theme == "dark")
	return absf(seen.r - want.r) + absf(seen.g - want.g) + absf(seen.b - want.b) < 0.3


## The keys on a control: the ring drawn round it, by the control's own focus
## box or FocusGuard's ring, read off the screen.
func _ringed(on: Control, tag: String) -> void:
	var guard: FocusGuard = _shell.focus_guard
	var own: bool = on != null and FocusGuard.draws_own_ring(on)
	var view: Variant = guard.get("_ring_view")
	var drawn: Rect2 = (view as Control).call("drawn_at") if view != null else Rect2()
	var rect: Rect2 = Rect2()
	if on != null:
		var at: Transform2D = on.get_global_transform_with_canvas()
		rect = Rect2(at.origin, on.size * at.get_scale())
	var seen: Color = await _ring_seen(rect)
	_check("%s: %s, %s, the keys on %s with their focus shown, ringed by %s (on the screen %s)" % [_theme, tag,
		_panels(), _said(on), "its own focus box" if own else "FocusGuard's ring at %s" % str(drawn),
		seen.to_html(false)],
		on != null and on.has_focus(true) and _both_open()
		and (own or drawn.encloses(rect.grow(-0.5)))
		and (DisplayServer.get_name() == "headless" or _near_focus(seen)))


func _keys() -> void:
	print("\n  %s" % _theme)
	var guard: FocusGuard = _shell.focus_guard
	root.gui_release_focus()
	guard.model_keyed = false
	await _frames(4)
	_check("%s: from the model nothing has the keys, %s" % [_theme, _panels()],
		_focused() == null and _both_open())
	# Tab x1, x5, x14.
	var tabs: int = 0
	var before_last: Control = null
	for wanted: int in [1, 5, 14]:
		while tabs < wanted:
			before_last = _focused()
			await _key(KEY_TAB)
			tabs += 1
			# The model's room is a stop of its own: the keys the model's there.
			if _focused() == null:
				await _key(KEY_TAB)
		var on: Control = _focused()
		await _shot("tab_%02d" % wanted)
		await _ringed(on, "%d Tabs" % wanted)
	# Shift+Tab back.
	var at: Control = _focused()
	await _key(KEY_TAB, true)
	if _focused() == null:
		await _key(KEY_TAB, true)
	_check("%s: Shift+Tab goes back (%s to %s, the one before was %s)" % [_theme, _said(at), _said(_focused()),
		_said(before_last)], _focused() != null and _focused() != at and _both_open())
	await _key(KEY_TAB)
	_check("%s: ...and Tab on again (%s)" % [_theme, _said(_focused())], _focused() == at or _focused() == null)
	# Back round to the model's room (fewer stops that way than through the
	# parts): the keys the model's, ringed round the view.
	var reached: bool = false
	for _n: int in 400:
		await _key(KEY_TAB, true)
		# Nothing focused: the model's room, or a field let go of the keys
		# (the app bar's search: the model's too, the next press going on).
		var left: Variant = guard.get("_left")
		if _focused() == null and left is Control and is_instance_valid(left) \
				and (left as Control).has_meta(FocusGuard.MODEL_STOP):
			reached = true
			break
	var view: Control = guard.get("_ring_view")
	await _frames(3)
	var drawn: Rect2 = view.call("drawn_at") if view != null else Rect2()
	var room: Rect2 = _main.call("_model_rect")
	await _shot("model")
	_check("%s: Tab reaches the model's room: the keys the model's, the ring round the view (%s in %s), %s"
		% [_theme, str(drawn), str(room), _panels()],
		reached and guard.model_keyed and room.encloses(drawn) and drawn.get_area() > room.get_area() * 0.8
		and _both_open())
	var camera: CadCamera = _main.get("_camera")
	var yaw: float = camera._target_yaw
	await _key(KEY_LEFT)
	await _frames(10)
	_check("%s: ...where an arrow turns the view (%.3f to %.3f)" % [_theme, yaw, camera._target_yaw],
		not is_equal_approx(yaw, camera._target_yaw) and _focused() == null)
	await _key(KEY_TAB)
	_check("%s: ...and Tab goes on to the view cube's (%s)" % [_theme, _said(_focused())],
		_focused() != null and (_main.get("_gizmo") as Control).is_ancestor_of(_focused()))
	# F6 from region to region.
	root.gui_release_focus()
	guard.model_keyed = false
	await _frames(4)
	var web: bool = OS.has_feature("web")
	await _key(KEY_F6, false, web)
	var first: Control = _focused()
	_check("%s: F6 from the model goes to the app bar (%s)" % [_theme, _said(first)],
		first != null and (_shell.bar as Control).is_ancestor_of(first))
	await _shot("f6_app_bar")
	await _ringed(first, "F6 once")
	var tool_bar: Control = (_main.get("_frame") as Node).get("tool_bar")
	await _key(KEY_F6, false, web)
	_check("%s: the next F6 goes to the tool bar (%s)" % [_theme, _said(_focused())],
		_focused() != null and tool_bar.is_ancestor_of(_focused()))
	await _key(KEY_F6, false, web)
	_check("%s: ...the next to the left panel (%s)" % [_theme, _said(_focused())],
		_focused() != null and (_main.get("_bin_dock") as Control).is_ancestor_of(_focused()))
	await _shot("f6_left_panel")
	await _key(KEY_F6, true, web)
	_check("%s: Shift+F6 back to the tool bar (%s)" % [_theme, _said(_focused())],
		_focused() != null and tool_bar.is_ancestor_of(_focused()))
	# A click on a tool: taken, no ring.
	var tools: Dictionary = tool_bar.call("controls_by_name")
	var place: Control = tools.get("tool_mode_place")
	if _check("%s: the tool bar has Place" % _theme, place != null):
		await _click(place.get_global_rect().get_center())
		await _frames(6)
		var shown: Rect2 = view.call("drawn_at") if view != null else Rect2()
		await _shot("click_place")
		_check("%s: a click on Place takes it (%s) and leaves no ring (focus %s, FocusGuard's ring %s)" % [_theme,
			str(_shell.verbs.mode), _said(_focused()), str(shown)],
			str(_shell.verbs.mode) == "place" and (_focused() == null or not _focused().has_focus(true))
			and shown.size == Vector2.ZERO)
	# A part taken by the keys: the line names Enter.
	_main.call("_on_part_chosen", "3001")
	_main.call("_on_part_chosen_by_keys")
	await _frames(6)
	var hint: String = _shell.verbs.hint()
	_check("%s: a part taken by the keys says Enter puts it down (\"%s\")" % [_theme, hint],
		hint.contains("Enter puts one down") and not hint.contains("click"))
	_main.set("_aim_by_keys", false)
	await _key(KEY_ESCAPE)
	_shell.run("mode_select")
	root.gui_release_focus()
	await _frames(4)
