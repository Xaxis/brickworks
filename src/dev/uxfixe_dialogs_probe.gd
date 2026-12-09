## One dialog for every surface over the model (uxfixE; uxaudit4 item 5):
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixe_dialogs_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixe_dialogs_probe --pictures=DIR
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixe_dialogs_probe --pictures=DIR --light
##   PROBE_SIZE=390x844 tools/probe.sh uxfixe_dialogs_probe --pictures=DIR --phone
##
## At a desk, the car open, Render, Make a part, Send feedback, Minifigure,
## Settings, Share, Versions and Your account opened from their commands as a
## person opens them: each one title, in the DialogTitle role in its title
## row, the same size in all eight; its answers together at the right, the
## secondary then the primary, inside the window; no shadow drawn under its
## foot past the dim (the black wedge under Settings and Share); Render one
## choice of what to make and one Render; Make a part's first row in sight
## under its preview; Your account under the account's button, its right
## edge at the button's, no dim, a click beside it closing it. --phone: Share
## and Settings as sheets, their answers inside the window. --pictures=DIR
## (not --out, the app's export) takes a picture of each.
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell
var _bar: Node
var _out: String = ""
var _theme: String = "dark"
var _phone: bool = false
var _title_sizes: Dictionary = {}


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
	var path: String = _out.path_join("dialogs_%s_%s.png" % [_theme if not _phone else "390", name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  uxfixe_dialogs: needs a window (its pictures and its drawn faces are the point)")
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
	_bar = _main.get("_bar")
	var world: BrickWorld = _main.get("_world")
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
	if world.brick_count() <= 20:
		_main.call("_open", ProjectSettings.globalize_path("res://models/car.ldr"))
		for _n: int in 600:
			await process_frame
			if world.brick_count() > 20:
				break
	if OS.get_cmdline_user_args().has("--light"):
		_theme = "light"
		ThemeChoice.choose("light")
	await _settle()
	if _phone:
		for name: String in ["share", "settings"]:
			await _surface(name)
	else:
		for name: String in ["render", "part_maker", "feedback", "minifig", "settings", "share",
				"versions"]:
			await _surface(name)
		_same_titles()
		await _account()
	ThemeChoice.choose("system")
	_finish()


## The newest dialog up, once [param name]'s command has opened it.
func _surface(name: String) -> void:
	print("\n  %s" % name)
	_check("%s opens from its command" % name, _shell.run(name))
	var dialog: BwDialog = null
	for _n: int in 240:
		await process_frame
		dialog = BwDialog.newest()
		if dialog != null and dialog.is_shown():
			break
	await _settle()
	if not _check("%s is up as the system's dialog (%s)" % [name, dialog.get_class() if dialog != null else "none"],
			dialog != null and dialog.is_shown()):
		return
	var panel: Control = dialog.get_node(^"%Panel") as Control
	var title: Label = dialog.get_node(^"%Title") as Label
	var room: Rect2 = Rect2(Vector2.ZERO, dialog.room_size())
	var face: Rect2 = _in_layer(dialog, panel)
	_title_sizes[name] = title.get_theme_font_size(&"font_size")
	var titles: int = 0
	for label: Node in panel.find_children("*", "Label", true, false):
		if (label as Label).is_visible_in_tree() and (label as Label).theme_type_variation == &"DialogTitle":
			titles += 1
	_check("%s: one title, \"%s\", the DialogTitle role in its title row (%d px; %d titles)" % [name,
		title.text, _title_sizes[name], titles], title.theme_type_variation == &"DialogTitle"
		and title.get_parent().name == "TitleRow" and titles == 1 and not title.text.is_empty())
	_check("%s: whole inside the window (%s in %s)" % [name, face, room],
		room.grow(0.5).encloses(face))
	_answers(name, dialog, panel, face)
	if name == "part_maker":
		_first_row(dialog)
	if name == "render":
		_render_foot(dialog)
	await _shot(name)
	await _no_wedge(name, dialog, panel)
	dialog.close(BwDialog.Result.DISMISSED)
	await _settle()


## [param control]'s rect in the dialog's layer units (the layer is drawn at
## the surfaces' scale).
func _in_layer(dialog: BwDialog, control: Control) -> Rect2:
	var k: float = maxf(dialog.scale.x, 0.01)
	var screen: Transform2D = control.get_global_transform_with_canvas()
	return Rect2(screen.origin / k, control.size * screen.get_scale() / k)


## Its answers together at the right: the primary the last, each secondary
## in its row just before it, the row's right end at the face's right margin;
## a sheet's stacked, inside the window.
func _answers(name: String, dialog: BwDialog, panel: Control, face: Rect2) -> void:
	var primary: Button = null
	for found: Node in panel.find_children("*", "Button", true, false):
		var button := found as Button
		if button.is_visible_in_tree() and button.theme_type_variation == &"PrimaryButton":
			primary = button
	if primary == null:
		_check("%s shows only: no answers, its × alone" % name, true)
		return
	var row: Control = primary.get_parent() as Control
	var at: Rect2 = _in_layer(dialog, primary)
	var margin: float = panel.get_theme_stylebox(&"panel").get_margin(SIDE_RIGHT)
	var secondaries := PackedStringArray()
	var ordered: bool = true
	for sibling: Node in row.get_children():
		var other := sibling as Button
		if other == null or other == primary or not other.is_visible_in_tree():
			continue
		var there: Rect2 = _in_layer(dialog, other)
		secondaries.append(other.text)
		if dialog is BwSheet:
			continue
		ordered = ordered and there.end.x <= at.position.x + 0.5 and there.position.x > face.get_center().x
	var right: bool = dialog is BwSheet or absf(at.end.x - (face.end.x - margin)) <= 24.0
	_check("%s: its answers %s then \"%s\" together at the right (primary's right %.0f, face's %.0f)" % [name,
		", ".join(secondaries) if not secondaries.is_empty() else "(none)", primary.text, at.end.x,
		face.end.x - margin], ordered and right
		and Rect2(Vector2.ZERO, dialog.room_size()).grow(0.5).encloses(at))


## Make a part opens with its first row in sight under its preview: the
## field given the keys, scrolled out above, left a blue underline (uxaudit4
## read it as a tab strip).
func _first_row(dialog: BwDialog) -> void:
	var field: Control = dialog.get_viewport().gui_get_focus_owner()
	var scroll: ScrollContainer = null
	var up: Node = field.get_parent() if field != null else null
	while up != null and scroll == null:
		scroll = up as ScrollContainer
		up = up.get_parent()
	var seen: Rect2 = scroll.get_global_rect() if scroll != null else Rect2()
	_check("Make a part: the field given the keys (%s) whole in sight in its scroll (%s in %s)" % [
		field.get_class() if field != null else "none", field.get_global_rect() if field != null else Rect2(),
		seen], field != null and scroll != null and seen.grow(0.5).encloses(field.get_global_rect()))


## Render: one choice of what to make and one Render, which says it and makes it.
func _render_foot(dialog: BwDialog) -> void:
	var render: Control = null
	for found: Node in dialog.find_children("*", "", true, false):
		if found is RenderDialog:
			render = found as Control
	var named: Dictionary = render.call("controls_by_name") if render != null else {}
	var go: Button = named.get("render_go") as Button
	var turntable: Button = named.get("render_kind_turntable") as Button
	_check("Render: one choice of what to make (Picture, Turntable, Animation, Building) and one Render (\"%s\")"
		% (go.text if go != null else "none"), go != null and turntable != null
		and go.theme_type_variation == &"PrimaryButton" and go.text == "Render picture"
		and dialog.held_foot() != null and dialog.held_foot().is_ancestor_of(go))
	if turntable == null or go == null:
		return
	turntable.pressed.emit()
	await _frames(2)
	_check("Render: Turntable chosen, Render says so (\"%s\"), the segment marked" % go.text,
		go.text == "Render turntable" and turntable.button_pressed)
	(named["render_kind_picture"] as Button).pressed.emit()


## No wedge under its foot: the face's shadow the raised one (e2, 12 units
## dropped 6), not the toast's 28 dropped 14 that drew a black wedge under
## Settings and Share on the dim (the model under the dim varies too much
## for a pixel to judge; the pictures show it).
func _no_wedge(name: String, dialog: BwDialog, panel: Control) -> void:
	if dialog is BwSheet:
		return
	var face := panel.get_theme_stylebox(&"panel") as StyleBoxFlat
	_check("%s: its shadow ends close under its foot (%d units dropped %.0f)" % [name,
		face.shadow_size if face != null else -1, face.shadow_offset.y if face != null else -1.0],
		face != null and face.shadow_size + face.shadow_offset.y <= 18.0)
	await process_frame


func _same_titles() -> void:
	var sizes: Array = []
	for name: String in _title_sizes:
		if not sizes.has(_title_sizes[name]):
			sizes.append(_title_sizes[name])
	_check("every title the same size: %s" % str(_title_sizes), sizes.size() == 1)


## Your account: under the account's button, its right edge at the button's,
## no dim; a click beside it puts it away.
func _account() -> void:
	print("\n  account")
	var button: Control = (_bar.call("controls_by_name") as Dictionary).get("account") as Control
	_bar.emit_signal(&"account_wanted")
	var dialog: BwDialog = null
	for _n: int in 240:
		await process_frame
		dialog = BwDialog.newest()
		if dialog != null and dialog.is_shown():
			break
	await _settle()
	if not _check("Your account opens", dialog != null and dialog.is_shown()):
		return
	var panel: Control = dialog.get_node(^"%Panel") as Control
	var face: Rect2 = _in_layer(dialog, panel)
	var at: Rect2 = _in_layer(dialog, button)
	var scrim: Control = dialog.get_node(^"%Scrim") as Control
	var title: Label = dialog.get_node(^"%Title") as Label
	_check("Your account stands under the account's button (face %s, button %s), its right edge at the button's, no dim"
		% [face, at], dialog.anchored() and face.position.y >= at.end.y and face.position.y - at.end.y <= 12.0
		and absf(face.end.x - at.end.x) <= BwPopover.EDGE + 1.0 and not scrim.visible
		and title.theme_type_variation == &"DialogTitle")
	await _shot("account")
	# A click on the model beside it.
	var k: float = maxf(dialog.scale.x, 0.01)
	var beside: Vector2 = Vector2(face.position.x - 200.0, face.end.y + 100.0) * k
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = beside
		click.global_position = beside
		Input.parse_input_event(click)
		Input.flush_buffered_events()
		await process_frame
	await _settle()
	_check("a click beside it puts it away", not dialog.is_shown())
	_bar.emit_signal(&"account_wanted")
	await _settle()
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	for down: bool in [true, false]:
		key.pressed = down
		Input.parse_input_event(key.duplicate())
		Input.flush_buffered_events()
		await process_frame
	await _settle()
	_check("Escape puts it away", BwDialog.newest() == null or not BwDialog.newest().is_shown())


func _finish() -> void:
	print("")
	print("  %s  uxfixe_dialogs: %d failed" % ["ok  " if _failures == 0 else "FAIL", _failures])
	if _main != null:
		_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
