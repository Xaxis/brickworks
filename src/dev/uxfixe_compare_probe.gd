## Compare two sets or models as the system's dialog (uxfixE, 12-09; uxaudit4
## item 2). Placed by hand over the model area it opened at x 622 under the
## inspector, its × and Compare button covered: a click on the × landed on
## the inspector and it never closed by a click. Now, with Stress open beside
## it as the audit had it (at a desk), Tools › Compare › Compare two sets or
## models, 7140 for A and the model open now for B:
## - it is the system's dialog (a BwSheet on a phone), on the overlay's layer,
##   titled "Compare two sets or models" in its title row, centred in the
##   window at a desk, inside the window, its ×, fields, tabs, list, shops and
##   answers inside it;
## - its answers at its foot, Swap then Compare at the right, Compare the
##   primary; no word in it sized by hand;
## - the × pressed by a click where it is drawn closes it (Stress stays on),
##   and Escape closes it again opened.
## With --light the same in the light theme; --touch a phone or a tablet as
## the window's size says. Pictures with --pictures=DIR: compare_<theme>_<size>.
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixe_compare_probe.gd -- --pictures=DIR
extends SceneTree

var _main: Node
var _shell: Shell
var _failures: int = 0
var _out: String = ""
var _theme: String = "dark"
var _touch: bool = false
var _tag: String = ""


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
	var path: String = _out.path_join("compare_%s_%s_%s.png" % [_theme, _tag, name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if OS.get_cmdline_user_args().has("--light"):
		_theme = "light"
	_touch = OS.get_cmdline_user_args().has("--touch")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	var window: Vector2i = DisplayServer.window_get_size()
	_tag = "%dx%d" % [window.x, window.y]
	ShellPrefs.kept_by_a_check = true
	if _touch:
		Phone._on = 1
		Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
		Input.emulate_touch_from_mouse = true
		ShellPrefs.put("interface_size", 1.0)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://uxfixe_compare_session.json"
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
	if _theme == "light":
		ThemeChoice.choose("light")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 1:
			break
		await process_frame
	await _settle()
	var stress: StressView = _shell.get("stress")
	if not _touch:
		# Stress open beside it, as the audit had it.
		_shell.run("stress")
		await _settle()
	_check("it can be pressed", _shell.run("compare_sets"))
	await _frames(10)
	var compare: CompareView = _shell.get("compare")
	var controls: Dictionary = compare.controls_by_name()
	var a_number: LineEdit = controls.get("compare_a_number")
	if a_number != null:
		a_number.insert_text_at_caret("7140")
	var b: OptionButton = controls.get("compare_b")
	if b != null and b.get_item_text(0).begins_with("The model open now") and not b.is_item_disabled(0):
		b.select(0)
		b.item_selected.emit(0)
	compare.compare_parts()
	var until: int = Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < until and (compare.comparing or compare.parts == null):
		await process_frame
	await _settle()
	await _placed(compare)
	await _shot("open")
	await _closes_by_click(compare, stress)
	await _closes_by_escape(compare)
	_finish()


## The dialog, its place and everything in it.
func _placed(compare: CompareView) -> void:
	var held: BwPanel = compare.get("_parts_panel")
	var dialog: BwDialog = held.dialog if held != null else null
	_check("open, compared (%s)" % str(compare.parts_fields().get("tabs", [])), compare.is_open()
		and compare.parts != null and not compare.visible)
	if not _check("the system's dialog holds it (%s), up, over everything (layer %d)" % [
			"a sheet" if dialog is BwSheet else "a dialog", dialog.layer if dialog != null else -1],
			dialog != null and dialog.is_shown() and dialog.layer >= BwTheme.OVERLAY_LAYER):
		return
	var title: Label = dialog.get("_title")
	_check("titled in its title row: \"%s\" as %s" % [title.text, title.theme_type_variation],
		title.text == "Compare two sets or models" and title.theme_type_variation == &"DialogTitle"
		and title.is_visible_in_tree())
	var face: Control = dialog.get("_panel")
	var sheet: Rect2 = _on_screen(face)
	var room: Rect2 = root.get_visible_rect()
	_check("inside the %s window: %s" % [_tag, sheet], room.grow(0.5).encloses(sheet))
	if not (dialog is BwSheet):
		_check("centred in the window (%.1f from its middle across, %.1f down)" % [
			absf(sheet.get_center().x - room.get_center().x), absf(sheet.get_center().y - room.get_center().y)],
			absf(sheet.get_center().x - room.get_center().x) <= 1.0
			and absf(sheet.get_center().y - room.get_center().y) <= 1.0)
		_check("as wide as it is meant to be where there is room (%.0f)" % sheet.size.x,
			sheet.size.x >= minf(CompareView.PARTS_SIZE.x, room.size.x - 32.0) - 1.0)
	var outside: Array = []
	for name: String in compare.controls_by_name():
		var control: Control = compare.controls_by_name()[name]
		if control == null or not control.is_visible_in_tree():
			continue
		if not sheet.grow(0.5).encloses(_on_screen(control)):
			outside.append("%s %s" % [name, _on_screen(control)])
	_check("its ×, fields, tabs, list, shops and answers inside it (%s)" % ("all" if outside.is_empty()
		else ", ".join(outside)), outside.is_empty() and compare.controls_by_name().has("compare_close"))
	var swap: Button = compare.controls_by_name().get("compare_swap")
	var go: Button = compare.controls_by_name().get("compare_go")
	_check("its foot: Swap then Compare at the right, Compare the primary (%s, %s)" % [
		_on_screen(swap), _on_screen(go)], swap != null and go != null
		and swap.theme_type_variation == &"SecondaryButton" and go.theme_type_variation == &"PrimaryButton"
		and _on_screen(swap).end.x <= _on_screen(go).position.x
		and _on_screen(go).end.x >= sheet.end.x - 48.0 * _scale(face)
		and _on_screen(swap).position.x > sheet.get_center().x
		and _on_screen(go).position.y > _on_screen(compare.controls_by_name().get("compare_list")).end.y)
	var sized: Array = []
	_by_hand(compare.get("_parts_column"), sized)
	_check("no word in it sized by hand (%s)" % ("none" if sized.is_empty() else ", ".join(sized.slice(0, 5))),
		sized.is_empty())
	var rows: Array = compare.parts_fields().get("rows", [])
	_check("its list shows rows (%d)" % rows.size(), not rows.is_empty())
	# A row names its part in a column of its own (the fifth cell): at a phone's
	# width the number and colour columns once left it none.
	var list: Control = compare.get("_list_rows")
	var first: Control = list.get_child(0) as Control if list != null and list.get_child_count() > 0 else null
	var name: Label = first.get_child(4) as Label if first != null and first.get_child_count() > 4 else null
	var least: float = 60.0 if dialog is BwSheet else 120.0
	_check("a row names its part in a column %.0f wide (at least %.0f): %s" % [name.size.x if name != null
		else 0.0, least, name.text if name != null else "no row"], name != null
		and not name.text.is_empty() and name.size.x >= least)


## Pressed where it is drawn, as a finger or a pointer presses it.
func _click(control: Control) -> void:
	var at: Vector2 = control.get_global_transform_with_canvas() * (control.size / 2.0)
	var screen: Vector2 = root.get_final_transform() * at
	var motion := InputEventMouseMotion.new()
	motion.position = screen
	motion.global_position = screen
	root.push_input(motion)
	await _frames(2)
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		press.position = screen
		press.global_position = screen
		root.push_input(press)
		await _frames(2)


func _closes_by_click(compare: CompareView, stress: StressView) -> void:
	var close: Button = compare.controls_by_name().get("compare_close")
	if not _check("its × is there to click", close != null and close.is_visible_in_tree()):
		return
	var stress_on: bool = stress != null and stress.on
	await _click(close)
	await _settle()
	_check("a click on its × closes it (open: %s)%s" % [compare.is_open(),
		", Stress still on" if stress_on else ""], not compare.is_open()
		and not (compare.get("_parts_panel") as BwPanel).is_open()
		and (not stress_on or stress.on))


func _closes_by_escape(compare: CompareView) -> void:
	_shell.run("compare_sets")
	await _settle()
	_check("opened again, it is up", compare.is_open() and (compare.get("_parts_panel") as BwPanel).is_open())
	# Escape from where the keys are: a field of its own (the set's number).
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	root.push_input(key)
	key = key.duplicate()
	key.pressed = false
	root.push_input(key)
	await _settle()
	_check("Escape closes it", not compare.is_open() and not (compare.get("_parts_panel") as BwPanel).is_open())


## Every control under [param node] with a font size of its own.
func _by_hand(node: Node, into: Array) -> void:
	if node == null:
		return
	for child: Node in node.get_children():
		var control := child as Control
		if control != null and control.has_theme_font_size_override(&"font_size"):
			into.append(control.name)
		_by_hand(child, into)


## [param control]'s rect where it is drawn: its layer's scale included.
func _on_screen(control: Control) -> Rect2:
	if control == null:
		return Rect2()
	var t: Transform2D = control.get_global_transform_with_canvas()
	return Rect2(t.origin, control.size * t.get_scale())


func _scale(control: Control) -> float:
	return control.get_global_transform_with_canvas().get_scale().x


func _finish() -> void:
	print("")
	if _failures == 0:
		print("uxfixe_compare probe: all checks passed")
	else:
		print("uxfixe_compare probe: %d check(s) FAILED" % _failures)
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
