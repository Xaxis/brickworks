## The timeline's More and Find a step, reached by a real click in the
## studio's frame (stepsfix, 12-06).
##
##   godot --path . --resolution 1280x800 --script src/dev/timelinemore_probe.gd
##   tools/probe.sh timelinemore_probe --pictures=DIR
##   tools/probe.sh timelinemore_phone_probe --pictures=DIR      a phone's, 390 x 844
##
## The questions unit found the timeline's More and Find a step opening
## nothing in the new frame (studioshell, ngint). Here, as a person does it,
## every press a click (a tap on a phone) at the control's middle in the
## window, never a call of the bar's own function:
## - Full, House with Car (346-2, its author's steps) opened from a file of
##   the person's own; the timeline opened by its button at the model's foot.
## - Reach: a pointer over the middle of each of the timeline's controls in
##   sight, and of each of the frame's (the rail, the view tools, the making
##   tools, the top bar's), is over that control and nothing laid over it.
## - Desk (1280): Find a step's field clicked takes the keys; a part of the
##   model typed lists the steps that place it; a click on one listed goes
##   there. The same model as someone else's (a set's version): the
##   follower's line; its Edit steps clicked is the step editor (its edits
##   on the strip, the find put away while the steps change: editing a mode
##   since d4e2fa0f7, 12-07, as docs-site/instructions.md#following has it),
##   the editor's Done back to the follower's line; where the steps cannot
##   be changed (the viewer's: Main._enter_view) the same button is More,
##   clicked it opens the author's rows at rest, Find a step among them, and
##   clicked again the follower's line.
## - Phone (390, --phone): More tapped opens its sheet; Find… in it tapped
##   opens the find's sheet ready to type in; a part typed lists its steps; a
##   tap on one goes there; its × puts it away.
## Pictures in --pictures=DIR (user://timelinemore unless named).
## Exits non-zero when a check fails.
extends SceneTree

const MODEL := "res://vendor/omr/files/346-2.mpd"
const WATCHDOG := 900.0

var _failures: int = 0
var _main: Node
var _shell: Shell
var _steps: StepsBar
var _store: ModelStore
var _world: BrickWorld
var _phone: bool = false
var _pictures: String = "user://timelinemore"
var _size: String = ""


func _initialize() -> void:
	_run.call_deferred()


## Whether to lay the window out for a phone: timelinemore_phone_probe's.
func _on_a_phone_wanted() -> bool:
	return false


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("timelinemore_probe: needs a window")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--pictures="):
			_pictures = argument.trim_prefix("--pictures=")
	_phone = OS.get_cmdline_user_args().has("--phone") or _on_a_phone_wanted()
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("timelinemore_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	if _phone:
		Phone._on = 1
		Phone._wide = false
		Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	Keymap.reset()
	Keymap.use("brickworks")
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
	if _phone and not OS.has_feature("web"):
		# A phone draws at a browser's scale, as open_menu_reach holds it.
		(_main.get("_phone") as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	await _frames(40)
	_store = _main.get("_store")
	_store.keeps = false
	_shell = _main.get("_shell")
	_world = _main.get("_world")
	_steps = _main.get("_steps")
	var window := Vector2i(DisplayServer.window_get_size())
	_size = "%dx%d" % [window.x, window.y]
	print("timelinemore_probe: a %s window, %s" % [_size, "laid out for a phone" if _phone
		else "the desk's studio frame"])
	await _open(MODEL, "House with Car")
	_check("House with Car opened (%d parts)" % _world.brick_count(), _world.brick_count() > 20)
	if _phone:
		await _on_a_phone()
	else:
		await _on_a_desk()
	print("\ntimelinemore_probe: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	_world.clear()
	await _frames(6)
	quit(1 if _failures > 0 else 0)


# -- a desk ------------------------------------------------------------------


func _on_a_desk() -> void:
	var frame: Node = _main.get("_frame")
	_check("the studio's frame is mounted", frame != null)
	if frame == null:
		return
	# The timeline opened by its button at the model's foot.
	var foot: Dictionary = frame.call("controls_by_name")
	var timeline: Button = foot.get("studio_timeline")
	_check("the making tools at the model's foot have Timeline", timeline != null
		and timeline.is_visible_in_tree())
	await _click_on(timeline)
	await _steps_up()
	_check("a click on Timeline opens the timeline (%s)" % _steps_said(), _steps.is_playing_back())
	await _frames(30)
	_check("...and Timeline is lit while it is up", timeline.button_pressed)
	await _shot("1_timeline")
	print("\n1. every control of the timeline and the frame's foot reached where it is drawn")
	await _reach_all(_steps.controls_by_name(), "the timeline's")
	# The rail, the view tools and the making tools (each also under the old
	# toolbar's name, the same button), and the top bar's.
	await _reach_all(foot, "the frame's")

	print("\n2. Find a step, the person's own model (the author's rows)")
	var state: Dictionary = _steps.bar_state()
	_check("the author's rows are up (%s)" % state["bar"], state["bar"] == "author")
	await _find_by_click("own")

	print("\n3. the same model as someone else's: the follower's line, Edit steps")
	_check("the timeline still up (%s), Timeline lit" % _steps_said(), _steps.is_playing_back()
		and timeline.button_pressed)
	_store.credit = {"name": "A Builder", "by": "a_builder"}
	await _timeline_again(timeline, "")
	state = _steps.bar_state()
	_check("...and again opens the follower's line (%s)" % state["bar"], state["bar"] == "follower")
	var edit: Button = _steps.controls_by_name().get("steps_edit")
	var find: Control = _steps.controls_by_name().get("steps_find")
	_check("its Edit steps (\"%s\") is in sight, Find a step not" % (edit.text if edit != null else ""),
		edit != null and edit.is_visible_in_tree() and edit.text == tr("Edit steps")
		and not (find != null and find.is_visible_in_tree()))
	await _shot("3_follower")
	await _reach_all(_steps.controls_by_name(), "the follower's")
	# A model followed that is the person's to change (a set's Build it, a
	# gallery model's copy): Edit steps is the step editor, its edits on the
	# strip and the speed and the find put away while the steps change; the
	# editor's own Done brings the follower's line back.
	await _click_on(edit)
	await _frames(10)
	state = _steps.bar_state()
	var named: Dictionary = _steps.controls_by_name()
	var edits_done: Button = named.get("steps_edit_done")
	_check("a click on it opens the step editor (%s, editing %s): New step and its Done in sight, the "
		% [state["bar"], _steps.is_editing_steps()] + "find put away",
		state["bar"] == "author" and _steps.is_editing_steps()
		and (named["steps_new"] as Control).is_visible_in_tree()
		and edits_done != null and edits_done.is_visible_in_tree()
		and not (named["steps_find"] as Control).is_visible_in_tree())
	await _shot("3_edit_steps")
	await _reach_all(named, "the step editor's")
	await _click_on(edits_done)
	await _frames(10)
	state = _steps.bar_state()
	_check("its Done clicked brings the follower's line back (%s, editing %s)" % [state["bar"],
		_steps.is_editing_steps()], state["bar"] == "follower" and not _steps.is_editing_steps())

	print("\n3b. the same where the steps cannot be changed (the viewer's): More, Find a step in it")
	# As Main._enter_view has it before the timeline opens there.
	_steps.editable = false
	await _timeline_again(timeline, " (the steps not to be changed)")
	edit = _steps.controls_by_name().get("steps_edit")
	_check("the follower's line with More (\"%s\") in sight" % (edit.text if edit != null else ""),
		_steps.bar_state()["bar"] == "follower" and edit != null and edit.is_visible_in_tree()
		and edit.text == tr("More"))
	await _click_on(edit)
	await _frames(10)
	state = _steps.bar_state()
	_check("a click on it opens the author's rows at rest (%s, editing %s, no edits: %s)" % [state["bar"],
		state["editing"], not _steps.is_editing_steps()], state["bar"] == "author" and bool(state["editing"])
		and not _steps.is_editing_steps())
	await _shot("3_more_open")
	await _find_by_click("followed")
	edit = _steps.controls_by_name().get("steps_edit")
	await _click_on(edit)
	await _frames(10)
	state = _steps.bar_state()
	_check("More clicked again, back to the follower's line (%s)" % state["bar"], state["bar"] == "follower")
	_steps.editable = true
	_store.credit = {}

	print("\n4. Timeline at the foot follows the timeline however it is put away or opened")
	var done: Button = _steps.controls_by_name().get("steps_done")
	await _click_on(done)
	await _frames(30)
	_check("the timeline's Done clicked puts it away, Timeline not lit (%s)" % timeline.button_pressed,
		not _steps.is_playing_back() and not timeline.button_pressed)
	await _press_key(KEY_B)
	await _steps_up()
	await _frames(30)
	_check("B opens it again, Timeline lit (%s, %s)" % [_steps_said(), timeline.button_pressed],
		_steps.is_playing_back() and timeline.button_pressed)

	print("\n5. the rail's More")
	var rail_more: Button = foot.get("tool_more")
	await _click_on(rail_more)
	await _frames(10)
	var measure: Button = (frame.call("controls_by_name") as Dictionary).get("tool_measure")
	_check("a click on the rail's More opens its tools, Measure among them",
		measure != null and measure.is_visible_in_tree())
	if measure != null:
		await _reach(measure, "Measure in More's tools")
		await _click_on(measure)
		await _frames(10)
		_check("Measure clicked there is on, the rail's More lit (%s)" % rail_more.button_pressed,
			_shell.ticked("measure") == 1 and rail_more.button_pressed)
		_shell.run("measure")
		await _frames(10)


## Timeline at the model's foot clicked to put the timeline away, and again
## to open it, lit as it is up or away.
func _timeline_again(timeline: Button, why: String) -> void:
	await _click_on(timeline)
	for _n: int in 300:
		if not _steps.is_playing_back():
			break
		await process_frame
	await _frames(30)
	_check("Timeline clicked again puts it away%s, Timeline not lit (%s)" % [why, timeline.button_pressed],
		not _steps.is_playing_back() and not timeline.button_pressed)
	await _click_on(timeline)
	await _steps_up()
	await _frames(30)
	_check("...and a click again opens it, lit (%s, %s)" % [_steps_said(), timeline.button_pressed],
		_steps.is_playing_back() and timeline.button_pressed)


func _press_key(keycode: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _frames(4)


## Find a step's field clicked, a part of the model typed, the first listed
## step clicked.
func _find_by_click(whose: String) -> void:
	var field: Control = _steps.controls_by_name().get("steps_find")
	_check("Find a step is in sight (%s)" % _said(field), field != null and field.is_visible_in_tree())
	if field == null or not field.is_visible_in_tree():
		return
	await _reach(field, "Find a step")
	await _click_on(field)
	await _frames(4)
	var typed: LineEdit = _steps.find_field()
	_check("a click on it takes the keys", typed.has_focus())
	await _typed_find(typed)
	var chips: Array = _steps.get("_found_chips")
	var shown: Array = chips.filter(func(chip: Button) -> bool: return chip.is_visible_in_tree())
	_check("\"%s\" typed lists the steps that place it (%d listed, %d found)" % [typed.text, shown.size(),
		(_steps.get("_hits") as Array).size()], not shown.is_empty())
	await _shot("2_found_" + whose)
	if shown.is_empty():
		return
	var chip: Button = shown[-1]
	var step: int = int(chip.get_meta("step", -1))
	await _reach(chip, "a listed step")
	await _click_on(chip)
	await _frames(8)
	_check("a click on the last listed (%s) goes there (lit %d)" % [chip.text, _steps.row_state()["lit"]],
		_steps.row_state()["lit"] == step)
	# Emptied as its × does (Escape with the field let go is the timeline's
	# own key, and puts it away).
	_steps.clear_find()
	await _frames(4)


# -- a phone ------------------------------------------------------------------


func _on_a_phone() -> void:
	_shell.run("timeline")
	await _steps_up()
	_check("the timeline up (%s), the phone's bar (%s)" % [_steps_said(), _steps.bar_state()["bar"]],
		_steps.is_playing_back() and _steps.bar_state()["bar"] == "phone")
	await _shot("1_timeline")
	print("\n1. every control of the timeline reached where it is drawn")
	await _reach_all(_steps.controls_by_name(), "the timeline's")
	print("\n2. More, then Find… in it")
	var more: Control = _steps.controls_by_name().get("steps_more")
	_check("More is in sight (%s)" % _said(more), more != null and more.is_visible_in_tree())
	if more == null or not more.is_visible_in_tree():
		return
	await _tap_on(more)
	await _frames(20)
	# A BwDialog (a BwSheet on a phone) since f900704e8: the engine's grey
	# dialog this read until 12-22 ended the probe here with a script error.
	var sheet: BwDialog = _steps.get("_more_sheet")
	_check("a tap on More opens its sheet", sheet != null and sheet.visible)
	await _shot("2_more")
	if sheet == null or not sheet.visible:
		return
	# What the sheet holds and shows, not what it covers, nor what its slide
	# has scrolled out of sight below.
	await _reach_all(_steps.controls_by_name(), "More's", func(name: String) -> bool:
		var control: Control = _steps.controls_by_name()[name]
		return sheet.is_ancestor_of(control) and _in_its_slide(control))
	var open: Control = _steps.controls_by_name().get("steps_find")
	_check("Find… is in More (%s)" % _said(open), open != null and open.is_visible_in_tree())
	if open == null or not open.is_visible_in_tree():
		return
	await _tap_on(open)
	await _frames(12)
	var finding: BwDialog = _steps.get("_find_sheet")
	var field: LineEdit = _steps.find_field()
	_check("a tap on Find… opens the find's sheet, ready to type in",
		finding != null and finding.visible and field.has_focus())
	if finding == null or not finding.visible:
		return
	await _typed_find(field)
	var chips: Array = _steps.get("_found_chips")
	var shown: Array = chips.filter(func(chip: Button) -> bool: return chip.is_visible_in_tree())
	_check("\"%s\" typed lists the steps that place it (%d listed)" % [field.text, shown.size()],
		not shown.is_empty())
	await _shot("3_found")
	if shown.is_empty():
		return
	var chip: Button = shown[-1]
	var step: int = int(chip.get_meta("step", -1))
	await _reach(chip, "a listed step")
	await _tap_on(chip)
	await _frames(8)
	_check("a tap on the last listed (%s) goes there (lit %d)" % [chip.text, _steps.row_state()["lit"]],
		_steps.row_state()["lit"] == step)
	# No Done: its × puts it away (StepsBar._sheet_of).
	var done: Button = finding.close_button()
	await _tap_on(done)
	await _frames(20)
	_check("its × tapped puts the find's sheet away",
		_steps.get("_find_sheet") == null and (not is_instance_valid(finding) or not finding.visible))


# -- reaching ------------------------------------------------------------------


## Each control of [param named] in sight (and [param only] says so), the
## pointer over its middle over it and nothing laid over it.
func _reach_all(named: Dictionary, whose: String, only: Callable = Callable()) -> void:
	var missed: Array[String] = []
	var reached: int = 0
	for name: String in named:
		var control: Control = named[name] as Control
		if control == null or not control.is_visible_in_tree() or (only.is_valid() and not only.call(name)):
			continue
		if not (control is BaseButton or control is LineEdit or control is Range):
			continue
		if control is BaseButton and (control as BaseButton).disabled:
			continue
		var hit: Control = await _over(control)
		if hit == control or (hit != null and control.is_ancestor_of(hit)):
			reached += 1
		else:
			missed.append("%s under %s" % [name, _path(hit)])
	_check("%s %d controls in sight each reached where it is drawn%s" % [whose, reached,
		(": " + "; ".join(missed)) if not missed.is_empty() else ""], missed.is_empty() and reached > 0)


## Whether [param control]'s middle is inside every scroll it sits in.
func _in_its_slide(control: Control) -> bool:
	var at: Vector2 = control.get_global_rect().get_center()
	var up: Node = control.get_parent()
	while up != null and up is Control:
		if up is ScrollContainer and not (up as Control).get_global_rect().has_point(at):
			return false
		up = up.get_parent()
	return true


func _reach(control: Control, what: String) -> void:
	var hit: Control = await _over(control)
	_check("the pointer over %s is over it (%s)" % [what, _path(hit)],
		hit == control or (hit != null and control.is_ancestor_of(hit)))


## What the pointer is over at [param control]'s middle: the control a click
## there would go to.
func _over(control: Control) -> Control:
	var at: Vector2 = _on_screen(control).get_center()
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	Input.warp_mouse(move.position)
	Input.parse_input_event(move)
	await _frames(3)
	return control.get_viewport().gui_get_hovered_control()


func _path(control: Control) -> String:
	if control == null:
		return "nothing"
	var parent: Node = control.get_parent()
	return "%s in %s" % [control.name, parent.name if parent != null else "-"]


# -- doing ------------------------------------------------------------------


func _open(path: String, called: String) -> void:
	_steps.stop()
	_main.call("clear_model")
	await _frames(4)
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress(FileAccess.get_file_as_string(path), called)
	bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(30)


func _steps_up() -> void:
	var until: int = Time.get_ticks_msec() + 120 * 1000
	while Time.get_ticks_msec() < until:
		if _steps.is_playing_back() and not _steps.is_starting():
			break
		await process_frame
	await _frames(20)


func _steps_said() -> String:
	var row: Dictionary = _steps.row_state()
	return "%d steps, at %d" % [int(row["numbers"]), int(row["lit"])]


## A part of the model's own typed into the find: the number of the part the
## model has most of.
func _typed_find(field: LineEdit) -> void:
	var counts: Dictionary = {}
	for brick: Variant in _world.bricks():
		var part: String = str(brick.part_id).get_basename()
		counts[part] = int(counts.get(part, 0)) + 1
	var most: String = ""
	for part: String in counts:
		if most.is_empty() or int(counts[part]) > int(counts[most]):
			most = part
	for character: String in most:
		var down := InputEventKey.new()
		down.keycode = OS.find_keycode_from_string(character.to_upper())
		down.physical_keycode = down.keycode
		down.unicode = character.unicode_at(0)
		down.pressed = true
		Input.parse_input_event(down)
		await process_frame
		var up: InputEventKey = down.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
		await process_frame
	await _frames(10)
	_check("typed \"%s\", the field says \"%s\"" % [most, field.text], field.text == most)


func _tap_on(control: Control) -> void:
	await _click_on(control)


func _click_on(control: Control) -> void:
	if control == null:
		return
	var at: Vector2 = _on_screen(control).get_center()
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	Input.warp_mouse(move.position)
	Input.parse_input_event(move)
	await _frames(2)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(2)


## Where [param control] is drawn in the window: a sheet's controls drawn by
## its layer, at the sheet's scale (BwTheme.surface_scale).
func _on_screen(control: Control) -> Rect2:
	var at: Transform2D = control.get_global_transform_with_canvas()
	return Rect2(at.origin, control.size * at.get_scale())


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _said(control: Control) -> String:
	if control == null:
		return "none"
	if control is Button:
		return "\"%s\"" % (control as Button).text
	if control is LineEdit:
		return "a field, \"%s\"" % (control as LineEdit).placeholder_text
	return str(control.name)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(named: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(_pictures).path_join("%s_%s.png" % [named, _size]))
