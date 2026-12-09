## One Steps surface (uxfixM, uxaudit6 #3): the left panel's Steps list and the
## timeline edit the same steps the same way, in the theme's ground.
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixm_steps_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh uxfixm_steps_probe --pictures=DIR
##   PROBE_SIZE=390x844 tools/probe.sh uxfixm_steps_probe --pictures=DIR --touch
##
## At a desk, on the kart, dark then light: the Steps list's rows with their
## pictures on the theme's tile (never the booklet's white paper); a row
## right-clicked where it is drawn opens the timeline's own menu on a step
## (Shell's "context_step", one PopupMenu for both) with every Edit steps
## edit in Edit steps' words (Name the step…, New step, Move to step…, Merge
## with next, Delete step); a row double-clicked names the step in place,
## Return keeping it in one undo; Merge with next from the row's menu takes a
## step out of the list, Ctrl+Z puts it back; the timeline's Edit steps shows
## New step off with nothing selected, saying why (it closed the step and
## jumped to the end without a word), and a right-click on the timeline opens
## the same menu; the tool bar says the Steps button "Steps", never
## "Timeline". By touch (--touch, a phone upright, light): the timeline's
## strip in the light theme's ground, Next the app's primary (its yellow,
## never the blue it was), the others secondary.
## --pictures=DIR (not --out, the app's export) takes a picture at each.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = ""
var _touch: bool = false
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
	var path: String = _out.path_join("steps_%s_%s.png" % [_theme, name])
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	_touch = OS.get_cmdline_user_args().has("--touch")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	if _touch:
		var window: Vector2i = DisplayServer.window_get_size()
		Phone._on = 1
		Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
		Input.emulate_touch_from_mouse = true
		ShellPrefs.put("interface_size", 1.0)
	Account.where = "user://uxfixm_steps_session.json"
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
	var store: ModelStore = _main.get("_store")
	store.keeps = false
	_main.call("clear_model")
	await _frames(3)
	_main.call("_open", ProjectSettings.globalize_path("res://models/kart.ldr"))
	var world: BrickWorld = _main.get("_world")
	for _n: int in 1200:
		if world.brick_count() > 20:
			break
		await process_frame
	await _settle()
	print("uxfixm_steps: the kart, %d parts, a %s window%s" % [world.brick_count(),
		str(DisplayServer.window_get_size()), ", by touch" if _touch else ""])
	if _touch:
		_theme = "light"
		ThemeChoice.choose("light")
		await _settle()
		await _phone_strip()
	else:
		await _at_a_desk()
		_theme = "light"
		ThemeChoice.choose("light")
		await _settle()
		await _at_a_desk(true)
	print("uxfixm_steps: %s" % ("passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _left() -> Control:
	var frame: Node = _main.get("_frame")
	return frame.get("left") as Control if frame != null else null


func _list() -> ScrollContainer:
	return _main.find_child("StepsList", true, false) as ScrollContainer


func _rows() -> Dictionary:
	var list: ScrollContainer = _list()
	return list.call("rows_by_name") if list != null else {}


## A click of [param button] where [param control] is drawn, as a person's.
func _click(control: Control, button: MouseButton, double: bool = false) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	Input.warp_mouse(at)
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	await _frames(2)
	for pressed: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = button
		press.pressed = pressed
		press.double_click = double and pressed
		press.position = at
		press.global_position = at
		press.button_mask = (MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT
			else MOUSE_BUTTON_MASK_RIGHT) if pressed else 0
		Input.parse_input_event(press)
		await _frames(2)


func _step_menu() -> PopupMenu:
	var shell: Shell = _main.get("_shell")
	return (shell.get("_contexts") as Dictionary).get("step") as PopupMenu


func _menu_words(menu: PopupMenu) -> Array:
	var out: Array = []
	if menu == null:
		return out
	for index: int in menu.item_count:
		if not menu.is_item_separator(index):
			out.append(menu.get_item_text(index))
	return out


func _at_a_desk(again: bool = false) -> void:
	print("\n%s, 1440 x 900" % _theme)
	var left: Control = _left()
	var shell: Shell = _main.get("_shell")
	var builder: Builder = _main.get("_builder")
	var steps: StepsBar = _main.get("_steps")
	if not _check("the left panel is up", left != null):
		return
	left.call("choose", "Steps")
	var list: ScrollContainer = _list()
	for _n: int in 600:
		if list != null and int((list.call("state") as Dictionary)["rows"]) > 3:
			break
		await process_frame
	# Their pictures drawn in, a few at a time.
	for _n: int in 900:
		if int((list.call("state") as Dictionary)["pictures"]) >= 6:
			break
		await process_frame
	await _settle()
	var rows: Dictionary = _rows()
	_check("the Steps list has a row a step (%d)" % rows.size(), rows.size() > 3)
	await _shot("1_list")
	# The pictures on the theme's tile: no white page under the model.
	var pictures: Node = list.find_child("StepPictures", true, false)
	var texture: Texture2D = pictures.call("picture", 1) if pictures != null else null
	var corner: Color = texture.get_image().get_pixel(1, 1) if texture != null else Color.WHITE
	_check("a step's picture is clear round the model, on the row's tile (corner alpha %.2f)"
		% corner.a, texture != null and corner.a < 0.1)
	# The tool bar says the Steps button by the word it shows.
	var said: Array = []
	for node: Node in root.find_children("*", "Button", true, false):
		var named: String = str((node as Button).accessibility_name)
		if named.begins_with("Timeline") or named.begins_with("Steps,"):
			said.append(named)
	_check("the Steps tool is said \"Steps, B\", never \"Timeline\" (%s)" % ", ".join(said),
		said.has("Steps, B") and not said.any(func(n: String) -> bool: return n.begins_with("Timeline")))
	# A row's right-click: the timeline goes there and the step's own menu opens.
	var row: Control = rows.get("step_row_3")
	if not _check("step 3's row is there", row != null):
		return
	await _click(row, MOUSE_BUTTON_RIGHT)
	for _n: int in 300:
		var shown: PopupMenu = _step_menu()
		if shown != null and shown.visible:
			break
		await process_frame
	await _frames(6)
	var menu: PopupMenu = _step_menu()
	var words: Array = _menu_words(menu)
	_check("right-clicked, step 3's row opens the step's menu, the timeline on step 3 (%s; at %s)"
		% [", ".join(words), str(steps.current_step().number if steps.current_step() != null else -1)],
		menu != null and menu.visible and steps.current_step() != null and steps.current_step().number == 3)
	for word: String in ["Name the step…", "New step", "Move to step…", "Merge with next", "Delete step"]:
		_check("...with %s in Edit steps' words" % word, words.has(word))
	await _shot("2_row_menu")
	menu.hide()
	await _frames(4)
	# Named in place: a double-click, typed, Return; one undo.
	var depth: int = builder.history_depth()
	await _click(row, MOUSE_BUTTON_LEFT)
	await _click(row, MOUSE_BUTTON_LEFT, true)
	await _frames(4)
	var field: LineEdit = list.get("renaming") as LineEdit
	if _check("double-clicked, the row's name is a field in place", field != null and is_instance_valid(field)
			and field.is_visible_in_tree() and field.has_focus()):
		field.text = "Chassis"
		await _shot("3_rename_in_place")
		field.text_submitted.emit(field.text)
		await _settle()
		var named_now: Instructions.Step = null
		for step: Instructions.Step in steps.steps():
			if step.number == 3:
				named_now = step
		_check("Return names step 3 \"Chassis\" (\"%s\"), one undo (%d, was %d), said \"%s\""
			% [named_now.name if named_now != null else "", builder.history_depth(), depth,
			str(shell.bar.get("_status").text) if shell.bar.get("_status") != null else ""],
			named_now != null and named_now.name == "Chassis" and builder.history_depth() == depth + 1)
		await _frames(30)
		await _shot("4_named")
		shell.run("undo")
		await _settle()
	# Merge with next from a row's menu, and Ctrl+Z.
	rows = _rows()
	var count: int = rows.size()
	depth = builder.history_depth()
	row = rows.get("step_row_2")
	await _click(row, MOUSE_BUTTON_RIGHT)
	await _frames(20)
	menu = _step_menu()
	var merge_at: int = -1
	for index: int in menu.item_count:
		if menu.get_item_text(index) == "Merge with next":
			merge_at = index
	if _check("step 2's menu has Merge with next (%d), on (%s)" % [merge_at,
			"on" if merge_at >= 0 and not menu.is_item_disabled(merge_at) else "off"],
			merge_at >= 0 and not menu.is_item_disabled(merge_at)):
		menu.id_pressed.emit(menu.get_item_id(merge_at))
		menu.hide()
		await _settle()
		await _frames(30)
		var list_rows: int = _rows().size()
		_check("Merge with next from the list: %d rows (were %d), one undo (%d, was %d)" % [list_rows,
			count, builder.history_depth(), depth], list_rows == count - 1 and builder.history_depth() == depth + 1)
		shell.run("undo")
		await _settle()
		await _frames(30)
		_check("Ctrl+Z: %d rows again" % _rows().size(), _rows().size() == count)
	# The timeline's Edit steps: New step off with nothing selected, saying why.
	builder.clear_selection()
	builder.selection_changed.emit(0)
	if not steps.visible:
		await _main.call("_toggle_steps")
	steps.call("_set_editing", true)
	await _settle()
	var new_step: Button = steps.controls_by_name().get("steps_new")
	_check("Edit steps: New step is off with nothing selected, and says why (\"%s\")"
		% (new_step.tooltip_text if new_step != null else ""), new_step != null and new_step.disabled
		and new_step.tooltip_text.begins_with("Select the parts for the new step first"))
	var last: int = steps.steps().size()
	var at_before: int = steps.current_step().number if steps.current_step() != null else -1
	depth = builder.history_depth()
	if new_step != null:
		new_step.pressed.emit()
	await _frames(10)
	_check("...pressed anyway: no step closed, the timeline where it was (step %d, was %d), the line says why (\"%s\")"
		% [steps.current_step().number if steps.current_step() != null else -1, at_before,
		str(shell.bar.get("_status").text)], builder.history_depth() == depth
		and steps.steps().size() == last
		and (steps.current_step().number if steps.current_step() != null else -1) == at_before
		and str(shell.bar.get("_status").text).begins_with("Select the parts for the new step"))
	# A part selected: on.
	var one: int = int(steps.current_step().brick_ids[0]) if steps.current_step() != null \
		and not steps.current_step().brick_ids.is_empty() else -1
	if one >= 0:
		builder.select_brick(one, false)
		await _frames(6)
		_check("...a part selected, New step is on", new_step != null and not new_step.disabled)
		builder.clear_selection()
		builder.selection_changed.emit(0)
		await _frames(6)
	await _shot("5_timeline_editing")
	# A right-click on the timeline: the same menu.
	var strip_at: Vector2 = steps.get_global_rect().get_center() + Vector2(0, -steps.size.y * 0.3)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.position = strip_at
	right.global_position = strip_at
	for pressed: bool in [true, false]:
		right = right.duplicate()
		right.pressed = pressed
		Input.parse_input_event(right)
		await _frames(3)
	await _frames(10)
	_check("a right-click on the timeline opens the same menu as the list's row (%s)"
		% ("shown" if _step_menu() != null and _step_menu().visible else "not shown"),
		_step_menu() == menu and menu.visible)
	await _shot("6_timeline_menu")
	if menu != null:
		menu.hide()
	steps.call("_set_editing", false)
	await _frames(6)
	# The step lines on the status line in sentence case (uxaudit6 #0: "made a
	# new step of 1 part; now in step 21", "step 20 is done: ..."). A part of a
	# step with others in it: one alone in its step makes no new step.
	one = -1
	for each: Instructions.Step in steps.steps():
		if each.callout_step == 0 and each.brick_ids.size() >= 2:
			one = int(each.brick_ids[each.brick_ids.size() - 1])
			break
	if one >= 0:
		depth = builder.history_depth()
		builder.select_brick(one, false)
		await _frames(6)
		shell.edit_steps("new")
		await _settle()
		var said_new: String = str(shell.bar.get("_status").text)
		_check("New step on a part: the line a sentence (\"%s\")" % said_new,
			said_new.begins_with("Made a new step of 1 part; now in step"))
		# The inspector's card says the part's new step, as the line does: it
		# kept "Step 1 of 20" after the edit (no part moved, nothing rebuilt).
		var card: Control = _main.get("_selection_card")
		var now_in: String = said_new.get_slice("now in step ", 1).strip_edges()
		var card_step: String = ""
		for _n: int in 600:
			if card != null and (card.get("_stepper") as Control).is_visible_in_tree():
				card_step = (card.get("_step") as Label).text
				if card_step.begins_with("Step %s of " % now_in):
					break
			await process_frame
		_check("...and the inspector's card says the part's new step (\"%s\", the line says step %s)"
			% [card_step, now_in], card_step.begins_with("Step %s of " % now_in))
		await _shot("7_step_line_new")
		if builder.history_depth() > depth:
			shell.run("undo")
			await _settle()
		builder.clear_selection()
		builder.selection_changed.emit(0)
		await _frames(6)
	depth = builder.history_depth()
	shell.edit_steps("close")
	await _settle()
	var said_done: String = str(shell.bar.get("_status").text)
	_check("Next step with nothing put down: the line a sentence (\"%s\")" % said_done,
		said_done.begins_with("Step ") and said_done.contains(" is done: the next part starts step "))
	await _shot("8_step_line_done")
	if builder.history_depth() > depth:
		shell.run("undo")
		await _settle()


func _phone_strip() -> void:
	print("\n%s, a phone upright" % _theme)
	var phone: PhoneShell = _main.get("_phone") as PhoneShell
	if not _check("a phone's layout (PhoneShell)", phone != null):
		return
	# Drawn at a browser's scale, as phonelook2_probe and uxfixa_probe hold it.
	phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	var main_script: GDScript = _main.get_script()
	root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, 1.0, true)
	await _settle()
	var steps: StepsBar = _main.get("_steps")
	if not steps.visible:
		await _main.call("_toggle_steps")
	await _settle()
	await _frames(30)
	var named: Dictionary = steps.controls_by_name()
	var next: Button = named.get("steps_next")
	var back: Button = named.get("steps_back")
	_check("the phone's Next is the app's primary, Back secondary (%s, %s)" % [
		next.theme_type_variation if next != null else &"", back.theme_type_variation if back != null else &""],
		next != null and next.theme_type_variation == &"PrimaryButton"
		and back != null and back.theme_type_variation == &"SecondaryButton")
	var face := next.get_theme_stylebox("normal") as StyleBoxFlat if next != null else null
	_check("...Next's face is the accent (%s), not the blue it was" % (str(face.bg_color) if face != null else "none"),
		face != null and face.bg_color.is_equal_approx(BwTokens.colour("accent", false)))
	var ground := steps.get_theme_stylebox(&"panel") as StyleBoxFlat
	_check("the strip's ground follows light (%s)" % (str(ground.bg_color) if ground != null else "none"),
		ground != null and ground.bg_color.get_luminance() > 0.6)
	await _shot("phone_strip")
