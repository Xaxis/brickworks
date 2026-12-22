## The timeline's sheets on a phone held upright: More (by its own More and
## by the Booklet's tools), Go to a step and Find a step (stepsheet,
## 2026-12-22).
##
##   godot --path . --resolution 940x940 --script src/dev/stepsheet_probe.gd -- --pictures=DIR
##   tools/probe.sh stepsheet_probe --pictures=DIR --only=390x844_150_de   one size again
##   tools/probe.sh stepsheet_probe --pictures=DIR --side                  844 x 390 too
##
## stepsload's pictures (moresheet.mjs, 390 x 844): the timeline's More
## stood about 680 points wide on a 390-point phone, Start and
## Reverse off its left edge and Instructions, Plan steps and the booklet's
## line off its right. The sheet draws by the point (BwTheme.surface_scale,
## 735 units across 390 points), and the bar sized what it put in it in the
## window's units: 90% of 735 units, drawn 1.9 times over.
##
## Laid out as a browser of each size lays the studio out (railfit's way),
## House with Car (346-2, the author's steps) opened from a file of the
## person's own and its timeline up, at 390 x 844 and 375 x 667, Interface
## size 100% and 150%, in English and German (--side: 844 x 390 too, a phone
## on its side, by hand: there at 150% in German the phone's row of five runs
## under the rail and More is half covered, a fault of that row's, not of the
## sheets; 12-22):
## - More tapped, and the Booklet's tools (Booklet › Booklet tools, the
##   phone's row): the sheet wholly on the screen; every button, field and
##   slider in it, scrolled to, inside the window and the sheet's list, and a
##   fingertip (44 points) both ways; every word in it whole (a clipped
##   button's or label's words fit it) and every label inside the window.
## - Go to a step and Find a step, the same.
## A picture of each in --pictures (not --shots or --out: the app's own).
## Exits non-zero when a check fails.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")

const MODEL := "res://vendor/omr/files/346-2.mpd"
const WATCHDOG := 1500.0
const LEAST := Phone.TARGET - 0.5

var _main: Node
var _phone: PhoneShell
var _shell: Shell
var _steps: StepsBar
var _pictures: String = "user://stepsheet"
var _failures: int = 0
var _checks: int = 0
var _lang: String = "en"
## --only=390x844_150_de,...: those sizes alone, to look at one again.
var _only: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("stepsheet_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",", false)
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("stepsheet_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var first := Vector2i(390, 844)
	root.size = first
	await _frames(4)
	# As a browser of this size lays it out with a finger (railfit).
	Phone._on = 1
	Phone._wide = false
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	Keymap.reset()
	Keymap.use("brickworks")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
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
	await SignInHelper.put_away_first_screen(_main)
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
	_steps = _main.get("_steps")
	(_main.get("_store") as ModelStore).keeps = false
	await _open(MODEL, "House with Car")
	var world: BrickWorld = _main.get("_world")
	_ok(world.brick_count() > 20, "House with Car opened (%d parts)" % world.brick_count())
	var sizes: Array[Vector2i] = [Vector2i(390, 844), Vector2i(375, 667)]
	if OS.get_cmdline_user_args().has("--side"):
		sizes.append(Vector2i(844, 390))
	for lang: String in ["en", "de"]:
		for size: Vector2i in sizes:
			for scale: float in [1.0, 1.5]:
				var label: String = "%dx%d_%d_%s" % [size.x, size.y, roundi(scale * 100.0), lang]
				if not _only.is_empty() and not _only.has(label):
					continue
				await _lay(size, scale, lang)
				await _sheets(size, scale, lang)
	await _lay(first, 1.0, "en")
	_finish()


## The window at [param size], at Interface size [param scale], in
## [param lang], laid out as a browser of that size lays it out.
func _lay(size: Vector2i, scale: float, lang: String) -> void:
	_close_all()
	await _frames(4)
	if lang != _lang:
		Language.choose(lang)
		_lang = lang
		await _frames(10)
	ShellPrefs.put("interface_size", scale)
	root.size = size
	await _frames(2)
	root.content_scale_factor = _factor(size, scale)
	await _frames(40)


func _factor(size: Vector2i, scale: float) -> float:
	var main_script: GDScript = load("res://src/main.gd")
	return main_script.sized_factor(float(size.x), float(size.y), true, scale, true)


func _sheets(size: Vector2i, scale: float, lang: String) -> void:
	var label: String = "%dx%d_%d_%s" % [size.x, size.y, roundi(scale * 100.0), lang]
	await _timeline_up(label)
	if not _steps.is_playing_back():
		return
	# 1. By the timeline's own More, tapped.
	var more: Control = _steps.controls_by_name().get("steps_more") as Control
	_ok(more != null and more.is_visible_in_tree(), "%s: the timeline's More in sight" % label)
	if more != null and more.is_visible_in_tree():
		var screen: Rect2 = root.get_visible_rect()
		_ok(screen.grow(0.5).encloses(_on_screen(more)), "%s: the timeline's More inside the window %s"
			% [label, _r(_on_screen(more))])
		await _tap_on(more)
		await _frames(20)
		if _steps.get("_more_sheet") == null:
			var hovered: Control = more.get_viewport().gui_get_hovered_control()
			var path: String = str(hovered.get_path()) if hovered != null else "nothing"
			print("  --    %s: the tap on More at %s went to %s (%s)" % [label, _r(_on_screen(more)),
				_said(hovered) if hovered != null else "nothing", path])
			await _picture("missed_" + label)
		await _judge(_steps.get("_more_sheet"), "more_" + label, "More (its own)", 30)
	_close_all()
	await _frames(6)
	# 2. By the Booklet's tools, as the phone's row in More › Booklet runs it.
	_ok(_shell.run("booklet_tools"), "%s: the Booklet's tools can be run" % label)
	await _frames(20)
	await _judge(_steps.get("_more_sheet"), "booklet_" + label, "More (Booklet tools)", 30)
	_close_all()
	await _frames(6)
	# 3. Go to a step, by the step's number between Back and Next.
	var at: Control = _steps.controls_by_name().get("steps_at") as Control
	if at != null and at.is_visible_in_tree():
		await _tap_on(at)
		await _frames(20)
		await _judge(_steps.get("_go_sheet"), "goto_" + label, "Go to a step", 5)
	else:
		_ok(false, "%s: the step's number (Go to a step) in sight" % label)
	_close_all()
	await _frames(6)
	# 4. Find a step, from More.
	_steps.call("open_find")
	await _frames(20)
	await _judge(_steps.get("_find_sheet"), "find_" + label, "Find a step", 1)
	_close_all()
	await _frames(6)


func _timeline_up(label: String) -> void:
	if not _steps.is_playing_back():
		_shell.run("timeline")
		var until: int = Time.get_ticks_msec() + 120 * 1000
		while Time.get_ticks_msec() < until:
			if _steps.is_playing_back() and not _steps.is_starting():
				break
			await process_frame
		await _frames(20)
	_ok(_steps.is_playing_back() and str(_steps.bar_state().get("bar", "")) == "phone",
		"%s: the timeline up, the phone's bar (%s)" % [label, str(_steps.bar_state().get("bar", ""))])


## [param held]: the sheet open, [param what] it is; at least [param least]
## controls in it. Every control in sight once scrolled to, inside the window
## and its list, a fingertip; every word whole.
func _judge(held: Variant, picture: String, what: String, least: int) -> void:
	var label: String = picture.substr(picture.find("_") + 1)
	var sheet: BwDialog = held as BwDialog if is_instance_valid(held) else null
	_ok(sheet != null and sheet.is_shown(), "%s: %s opens" % [label, what])
	if sheet == null or not sheet.is_shown():
		return
	await _frames(20)
	var screen: Rect2 = root.get_visible_rect()
	var k: float = Phone.per_point(root)
	var face: Control = sheet.get("_panel") as Control
	var whole: Rect2 = _on_screen(face)
	_ok(screen.grow(0.5).encloses(whole), "%s: %s wholly on the screen %s in %s" % [label, what, _r(whole),
		_r(screen)])
	if not screen.grow(0.5).encloses(whole):
		_say_widest(face, screen.size.x / face.get_global_transform_with_canvas().get_scale().x
			- face.get_theme_stylebox("panel").get_minimum_size().x)
	await _picture(picture)
	var controls: Array[Control] = []
	var labels: Array[Label] = []
	var walk: Array[Node] = [face]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		walk.append_array(node.get_children())
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if control is BaseButton or control is LineEdit or (control is Range and not (control is ScrollBar)):
			controls.append(control)
		elif control is Label:
			labels.append(control as Label)
	var outside: Array[String] = []
	var small: Array[String] = []
	var cut: Array[String] = []
	for control: Control in controls:
		await _into_sight(control)
		var at: Rect2 = _on_screen(control)
		var list: Rect2 = _list_rect(control)
		if not screen.grow(0.5).encloses(at) or not list.grow(0.5).encloses(at):
			outside.append("%s %s" % [_said(control), _r(at)])
		if at.size.x / k < LEAST or at.size.y / k < LEAST:
			small.append("%s %.0fx%.0f" % [_said(control), at.size.x / k, at.size.y / k])
		var button := control as Button
		if button != null and not button.text.is_empty():
			# On one line, its words; wrapped, its longest word.
			var wraps: bool = button.autowrap_mode != TextServer.AUTOWRAP_OFF
			if wraps or button.clip_text or button.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
				var needs: float = _words_wide(button, button.atr(button.text), wraps) \
					+ button.get_theme_stylebox("normal").get_minimum_size().x
				if needs > button.size.x + 1.0:
					cut.append("%s needs %.0f of %.0f" % [_said(control), needs, button.size.x])
	for words: Label in labels:
		if words.text.strip_edges().is_empty():
			continue
		await _into_sight(words)
		var at: Rect2 = _on_screen(words)
		if at.position.x < screen.position.x - 0.5 or at.end.x > screen.end.x + 0.5:
			outside.append("label \"%s\" %s" % [words.atr(words.text).left(24), _r(at)])
		var wrapped: bool = words.autowrap_mode != TextServer.AUTOWRAP_OFF
		if wrapped or words.clip_text or words.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
			var needs: float = _words_wide(words, words.atr(words.text), wrapped)
			if needs > words.size.x + 1.0:
				cut.append("label \"%s\" needs %.0f of %.0f" % [words.atr(words.text).left(24), needs, words.size.x])
	_ok(controls.size() >= least, "%s: %s holds %d controls (at least %d)" % [label, what, controls.size(), least])
	_ok(outside.is_empty(), "%s: %s, every control and line inside the window and its list once scrolled to%s"
		% [label, what, "" if outside.is_empty() else ": " + "; ".join(outside.slice(0, 8))
			+ (" and %d more" % (outside.size() - 8) if outside.size() > 8 else "")])
	_ok(small.is_empty(), "%s: %s, every control a fingertip (%d points) both ways%s" % [label, what,
		roundi(Phone.TARGET), "" if small.is_empty() else ": " + "; ".join(small.slice(0, 8))
			+ (" and %d more" % (small.size() - 8) if small.size() > 8 else "")])
	_ok(cut.is_empty(), "%s: %s, every word whole%s" % [label, what, "" if cut.is_empty()
		else ": " + "; ".join(cut.slice(0, 6))])
	# Back to its head, as a person sees it opened.
	for found: Node in face.find_children("*", "ScrollContainer", true, false):
		(found as ScrollContainer).scroll_vertical = 0
	await _frames(3)


## How wide [param text] is in [param control]'s font: on one line, or its
## longest word where it [param wraps].
func _words_wide(control: Control, text: String, wraps: bool) -> float:
	var font: Font = control.get_theme_font("font")
	var size: int = control.get_theme_font_size("font_size")
	if not wraps:
		return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var longest: float = 0.0
	for word: String in text.replace("\n", " ").split(" ", false):
		longest = maxf(longest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return longest


## What in [param face] asks for more width than [param room] (the window, in
## its own units): the deepest such controls, each with what holds it.
func _say_widest(face: Control, room: float) -> void:
	var walk: Array[Node] = [face]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		walk.append_array(node.get_children())
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if control.get_combined_minimum_size().x <= room:
			continue
		var deeper: bool = false
		for child: Node in control.get_children():
			var inner := child as Control
			if inner != null and inner.is_visible_in_tree() and inner.get_combined_minimum_size().x > room:
				deeper = true
		if deeper:
			continue
		var holders: Array[String] = []
		var up: Node = control
		while up != null and up != face and holders.size() < 5:
			holders.append("%s(%.0f)" % [up.name, (up as Control).get_combined_minimum_size().x if up is Control
				else 0.0])
			up = up.get_parent()
		var layer: CanvasLayer = control.get_canvas_layer_node()
		print("  --    asks more than the window's %.0f: %s; %s, held %.0f wide, offered %.0f, its layer at %.2f"
			% [room, " < ".join(holders), _said(control), control.custom_minimum_size.x, LaidOut.offered(control),
				layer.scale.x if layer != null else 1.0])


## [param control] scrolled into sight in every list round it.
func _into_sight(control: Control) -> void:
	var up: Node = control.get_parent()
	var moved: bool = false
	while up != null and up is Control:
		if up is ScrollContainer:
			(up as ScrollContainer).ensure_control_visible(control)
			moved = true
		up = up.get_parent()
	if moved:
		await _frames(2)


## Where the innermost list [param control] is in shows on the screen (the
## window where it is in none).
func _list_rect(control: Control) -> Rect2:
	var out: Rect2 = root.get_visible_rect()
	var up: Node = control.get_parent()
	while up != null and up is Control:
		if up is ScrollContainer:
			out = out.intersection(_on_screen(up as Control))
		up = up.get_parent()
	return out


## Where [param control] is drawn in the window's canvas, through the
## sheet's layer and its scale.
func _on_screen(control: Control) -> Rect2:
	var at: Transform2D = control.get_global_transform_with_canvas()
	return Rect2(at.origin, control.size * at.get_scale())


func _tap_on(control: Control) -> void:
	var at: Vector2 = _as_event(_on_screen(control).get_center())
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.warp_mouse(at)
	Input.parse_input_event(move)
	await _frames(2)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = at
		event.global_position = at
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(2)


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _open(path: String, called: String) -> void:
	_steps.stop()
	_main.call("clear_model")
	await _frames(4)
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress(FileAccess.get_file_as_string(path), called)
	bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(30)


func _close_all() -> void:
	for dialog: BwDialog in BwDialog.open_now():
		dialog.close(BwDialog.Result.DISMISSED)


func _said(control: Control) -> String:
	if control is Button and not (control as Button).text.is_empty():
		return "\"%s\"" % control.atr((control as Button).text)
	if control is LineEdit:
		return "a field"
	return "%s %s" % [control.get_class(), control.name]


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(_pictures).path_join(name + ".png"))


func _r(at: Rect2) -> String:
	return "(%d,%d %dx%d)" % [roundi(at.position.x), roundi(at.position.y), roundi(at.size.x), roundi(at.size.y)]


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if cond:
		print("  ok    ", what)
	else:
		_failures += 1
		print("  FAIL  ", what)


func _finish() -> void:
	print("\nstepsheet probe: %d checks, %s" % [_checks, "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures > 0 else 0)
