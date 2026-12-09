## What the docs promise and the new studio must still give a person
## (lostfeat, 12-08): Render's Light (Dark among it), its Lights in the
## model (Add, Bulb: its strength, size, shadows and where it hangs) and
## On a wooden table under Background, each reached in the dialog's choices
## as a person reaches them; and Simple on a desk with its twelve colours and
## More, Black among them, in the left panel.
##
##   godot --path . --resolution 1280x800 --script src/dev/lostfeat_probe.gd -- --pictures=DIR
##
## Render: the choices are a column longer than the dialog. A person learns
## there is more by the column's scroll bar, drawn where the column ends,
## and reaches Light and Lights in the model by scrolling to them: each is
## pressed here only once it is in the column's sight, by the pointer, as a
## hand presses it. The new studio's dialog drew no bar, so nothing said that
## Light, Lights in the model, the stage, Camera and the moving renders were
## under Background. Simple: the left panel's 288 held six swatches of 44 a
## row on two rows, so the twelfth colour, Black, fell off the row.
## --pictures=DIR (not --out, the app's own export) keeps a picture of each.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = "user://lostfeat"
var _render: Control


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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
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
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	var size: Vector2i = DisplayServer.window_get_size()
	print("lostfeat: a %d x %d window, the car of %d parts" % [size.x, size.y, world.brick_count()])
	await _render_dialog(world)
	await _simple_colours()
	_finish()


# -- Render ---------------------------------------------------------------------


func _render_dialog(world: BrickWorld) -> void:
	print("\nRender: Light, Lights in the model and On a wooden table")
	var shell: Shell = _main.get("_shell")
	_check("File › Render… runs", shell.run("render"))
	await _settle()
	_render = _main.get("_render")
	_check("the Render dialog is up", _render != null and _render.is_visible_in_tree())
	if _render == null:
		return
	var choices: ScrollContainer = _render.get("_choices")
	var bar: VScrollBar = choices.get_v_scroll_bar()
	var column: Control = choices.get_child(0) as Control
	print("    the choices: %s tall in a column of %s; its bar shown %s, %s wide at %s" % [
		choices.size.y, column.size.y, bar.visible, bar.size.x, bar.position])
	_check("the choices are longer than the dialog (%d of %d points in sight)" % [
		int(choices.size.y), int(column.size.y)], column.size.y > choices.size.y + 100.0)
	_check("...so the column's scroll bar is shown, beside the choices and inside the dialog",
		bar.visible and bar.size.x >= 4.0 and bar.is_visible_in_tree()
		and _seen_in(bar, _dialog_rect()))
	await _shot("render_open")

	# Light: Dark, only the model's own lights.
	var light: OptionButton = _render.get("_light")
	await _bring_into_sight(light)
	_check("Light is in the column's sight once scrolled to", _in_sight(light))
	var dark: int = -1
	for n: int in light.item_count:
		if str(light.get_item_metadata(n)) == "dark":
			dark = n
	_check("Light offers Dark: only the model's own lights", dark >= 0)
	await _press(light)
	var popup: PopupMenu = light.get_popup()
	_check("Light's list opens under the pointer's press", popup.visible)
	if popup.visible:
		popup.index_pressed.emit(dark)
		popup.hide()
	await _settle()
	var settings: RenderSettings = _render.get("settings")
	_check("...and Dark chosen is the render's light (%s)" % settings.lighting, settings.lighting == "dark")

	# Lights in the model: Add, Bulb.
	var lamps_before: int = world.scene_lights.size()
	var adds: Array = _render.get("_lamp_adds")
	var bulb: Button = adds[0]
	await _bring_into_sight(bulb)
	_check("Lights in the model's Bulb is in sight once scrolled to", _in_sight(bulb))
	await _press(bulb)
	await _settle()
	_check("Add › Bulb hangs a bulb in the model (%d lights, were %d)" % [world.scene_lights.size(), lamps_before],
		world.scene_lights.size() == lamps_before + 1
		and str(world.scene_lights.back()["kind"]) == "point")
	var rows: Control = _render.get("_lamp_rows")
	var strength: Control = _render.get("_lamp_strength")
	var shadows: Control = _render.get("_lamp_shadows")
	_check("...its Strength, Size, Shadows and where it hangs are shown for it",
		rows != null and rows.is_visible_in_tree() and strength.is_visible_in_tree()
		and shadows.is_visible_in_tree())
	await _bring_into_sight(strength)
	await _shot("render_lights")
	var remove: Button = _render.get("_lamp_remove")
	await _bring_into_sight(remove)
	await _press(remove)
	await _settle()
	_check("...and Remove takes it out again (%d lights)" % world.scene_lights.size(),
		world.scene_lights.size() == lamps_before)

	# Background: On a wooden table.
	var stage: OptionButton = _render.get("_stage")
	await _bring_into_sight(stage)
	_check("what the model stands on is in sight once scrolled to", _in_sight(stage))
	var wood: int = -1
	for n: int in stage.item_count:
		if str(stage.get_item_metadata(n)) == "wood":
			wood = n
	_check("it offers On a wooden table", wood >= 0 and stage.get_item_text(wood) == "On a wooden table")
	await _press(stage)
	var list: PopupMenu = stage.get_popup()
	if list.visible:
		list.index_pressed.emit(wood)
		list.hide()
	await _settle()
	_check("...and chosen, the model stands on it (%s)" % settings.stage, settings.stage == "wood")
	await _shot("render_stage")
	_render.call("close")
	await _settle()


## The dialog the Render panel is shown in, in the window's pixels.
func _dialog_rect() -> Rect2:
	var node: Node = _render
	while node != null:
		if node is PanelContainer and (node as Control).theme_type_variation in [&"Dialog", &"Sheet"]:
			return (node as Control).get_global_rect()
		node = node.get_parent()
	return Rect2()


func _seen_in(control: Control, rect: Rect2) -> bool:
	return rect.has_area() and rect.encloses(control.get_global_rect().grow(-0.5))


## Whether [param control] is whole inside the choices' sight.
func _in_sight(control: Control) -> bool:
	var choices: ScrollContainer = _render.get("_choices")
	return control.is_visible_in_tree() and choices.get_global_rect().grow(0.5).encloses(control.get_global_rect())


## Scrolled to as a person scrolls: the wheel over the choices until the
## control is in sight, at most 60 notches.
func _bring_into_sight(control: Control) -> void:
	var choices: ScrollContainer = _render.get("_choices")
	var over: Vector2 = choices.get_global_rect().get_center()
	for _n: int in 60:
		if _in_sight(control):
			return
		var down: bool = control.get_global_rect().position.y > choices.get_global_rect().position.y
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
		wheel.position = over
		wheel.global_position = over
		wheel.pressed = true
		wheel.factor = 1.0
		Input.parse_input_event(wheel)
		var up: InputEventMouseButton = wheel.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
		await _frames(3)


## The left button pressed and let go in the middle of [param control].
func _press(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	await _frames(3)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = at
	press.global_position = at
	press.pressed = true
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(press)
	await process_frame
	var release: InputEventMouseButton = press.duplicate()
	release.pressed = false
	release.button_mask = 0
	Input.parse_input_event(release)
	await _frames(6)


# -- Simple's colours on a desk -------------------------------------------------


func _simple_colours() -> void:
	print("\nSimple on a desk: twelve colours and More in the left panel")
	_check("Simple is chosen", bool(_main.call("use_controls", &"simple")))
	await _settle()
	var layer: Control = _main.get("_simple")
	var framed: bool = layer != null and bool(layer.call("framed"))
	_check("Simple is in the studio's frame", framed)
	if not framed:
		return
	var swatches: Array = layer.get("_swatches")
	var codes: Array = []
	for swatch: Button in swatches:
		if swatch.is_visible_in_tree():
			codes.append(int(swatch.get_meta("colour")))
	var more: Button = layer.get("_more_colours")
	print("    colours: %s" % str(codes))
	_check("twelve colours in the row (%d)" % codes.size(), codes.size() == 12)
	_check("...Black among them", codes.has(0))
	_check("...and More after them", more != null and more.is_visible_in_tree())
	var tray: Control = layer.get("_foot")
	var panel: Rect2 = tray.get_global_rect()
	var rows: Dictionary = {}
	var whole: bool = true
	var smallest: float = INF
	for swatch: Button in swatches + [more]:
		if not swatch.is_visible_in_tree():
			continue
		rows[roundi(swatch.get_global_rect().position.y)] = true
		whole = whole and panel.grow(0.5).encloses(swatch.get_global_rect())
		smallest = minf(smallest, swatch.size.x / maxf(float(layer.get("_k")), 0.001))
	_check("...on two rows (%d)" % rows.size(), rows.size() == 2)
	_check("...each whole inside the left panel", whole)
	_check("...each a pointer's target, %d points or more (%d)" % [30, int(smallest)], smallest >= 29.5)
	await _shot("simple_colours")


# -- helpers --------------------------------------------------------------------


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	# No frame is drawn without a window, and frame_post_draw never comes.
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
		print("lostfeat probe: Render's Light, Lights in the model and wooden table, and Simple's twelve colours, are a person's")
	else:
		print("lostfeat probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
