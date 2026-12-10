## A set opens at step 1, and the step a model was left at comes back
## (APP_UX13 #1, stepstart).
##
##   godot --path . --resolution 1280x800 --script src/dev/stepstart_probe.gd
##   PROBE_SIZE=1280x800 tools/probe.sh stepstart_probe     a desk's
##   PROBE_SIZE=390x844 tools/probe.sh stepstart_probe      a phone's
##   ... -- --lang=de                                       in German (the app's own --lang)
##
## uxplan13 opened 346-2's own version at 1280 and at 390: "Step 11 of 11",
## Next did nothing, and on a phone Next stayed lit blue at 11/11; and
## fullwalk built a house in Full and found no New step among the step
## controls. Here, with a stand-in library (tools/web/serve.py on
## --serve-port, 14191 unless named) answering six sets:
##   A. each set opened in Simple as Make your own version opens it: its
##      steps at step 1, and Next goes to step 2; at the last step Next and
##      End are off, a press of Next leaves it there, and Done is the one lit
##      (a desk) or the step's number says Done and Next is not blue (a
##      phone); each left at step 3, the next set opened;
##   B. the first set opened again: at step 3, where it was left, kept in the
##      app's settings (ShellPrefs "steps_at") and in no byte of the model;
##   C. the sample car from a file of the person's own: the timeline opened,
##      stepped through and closed changes no byte of the file, no byte of
##      what Save writes and no undo; opened again, at the step it was left;
##   D. New step beside the steps: with a part selected, a step of its own,
##      one undo, Ctrl+Z takes it back to Save's bytes before; with nothing
##      selected, the next part put down is in a new step after the last, and
##      the same for Next step's E with the timeline up.
## pre261 runs it too: what it lacks is said, and its numbers are the
## before. Pictures in --pictures=DIR (shots/stepstart/ unless named).
## Exits non-zero when a check fails.
extends SceneTree

## Six of the library's sets, small enough to open in seconds: 346-2, the
## set uxplan13 met, and five more with steps of their authors'.
const SETS: Array[Array] = [
	["omr-346-2", "346-2", "House with Car", "346-2.mpd"],
	["omr-6365-1", "6365-1", "Summer Cottage", "6365-1.mpd"],
	["omr-1773-1", "1773-1", "Airline Maintenance Vehicle", "1773-1.mpd"],
	["omr-1808-1", "1808-1", "Light Aircraft and Ground Support", "1808-1.mpd"],
	["omr-10156-1", "10156-1", "LEGO Truck", "10156-1.mpd"],
	["omr-1952-1", "1952-1", "Dairy Tanker", "1952-1.mpd"],
]
const WATCHDOG := 900.0
const LEFT_AT := 3

var _failures: int = 0
var _size: String = ""
var _layout: String = "desktop"
var _pictures: String = "res://shots/stepstart/"
var _port: int = 14191
var _server: int = 0
var _main: Node
var _steps: StepsBar
var _store: ModelStore
var _world: BrickWorld
var _builder: Builder
var _shell: Shell
## pre261 opens a set at its end and keeps no place in the settings.
var _new: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _n: int in n:
		await process_frame


func _until(done: Callable, most: int = 600) -> bool:
	for _n: int in most:
		if done.call():
			return true
		await process_frame
	return bool(done.call())


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("stepstart_probe: needs a window")
		quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--pictures="):
			_pictures = argument.trim_prefix("--pictures=").trim_suffix("/") + "/"
		elif argument.begins_with("--serve-port="):
			_port = int(argument.trim_prefix("--serve-port="))
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("stepstart_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		_stop_server()
		quit(1))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var window: Vector2i = DisplayServer.window_get_size()
	_size = "%dx%d" % [window.x, window.y]
	if mini(window.x, window.y) < int(Phone.NARROW):
		_layout = "phone"
	elif window.x < 1000 or window.y > window.x:
		_layout = "tablet"
	Phone._on = 0 if _layout == "desktop" else 1
	Phone._wide = _layout == "tablet"
	_start_server()
	await create_timer(1.5).timeout
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	if _main.get("_shell") == null:
		print("stepstart_probe: SKIPPED, the window did not come up")
		_stop_server()
		quit(3)
		return
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	if _layout == "phone":
		(_main.get("_phone") as Node).set("holds_scale", true)
		for link: Dictionary in root.size_changed.get_connections():
			var call: Callable = link["callable"]
			if call.get_method() == &"_match_screen_density":
				root.size_changed.disconnect(call)
		var main_script: GDScript = _main.get_script()
		root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
			ShellPrefs.interface_size(), true)
	await _frames(20)
	_store = _main.get("_store")
	_store.keeps = false
	_steps = _main.get("_steps")
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_shell = _main.get("_shell")
	_new = ShellPrefs.DEFAULTS.has("steps_at")
	print("stepstart_probe: a %s window, laid out for a %s%s" % [_size, _layout,
		"" if _new else " (pre261: its numbers are the before)"])
	await _sets_at_step_one()
	await _set_again()
	await _own_file()
	await _new_step()
	_stop_server()
	print("\nstepstart_probe: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	quit(1 if _failures else 0)


# -- the stand-in library --------------------------------------------------------


func _start_server() -> void:
	var folder: String = ProjectSettings.globalize_path("user://stepstart_library")
	DirAccess.make_dir_recursive_absolute(folder)
	var models: Array = []
	for set_row: Array in SETS:
		models.append({"id": set_row[0], "kind": "set", "set": set_row[1], "name": set_row[2],
			"theme": "Town", "year": 1990, "parts": 100, "file": "library/omr/%s" % set_row[3],
			"cover": "library/covers/%s.webp" % set_row[0], "author": "the OMR's author",
			"licence": "CCAL 2.0", "page": "https://library.ldraw.org/omr/sets/%s" % set_row[1],
			"alternate_of": null})
	var file := FileAccess.open(folder + "/index.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "models": models}))
	file.close()
	_server = OS.create_process("python3", [ProjectSettings.globalize_path("res://tools/web/serve.py"),
		folder, str(_port), "--library", folder, "--omr", ProjectSettings.globalize_path("res://vendor/omr/files")])
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % _port)


func _stop_server() -> void:
	if _server > 0:
		OS.kill(_server)
		_server = 0


## The set [param id] opened as Make your own version opens it, in Simple.
func _open_own_version(id: String) -> bool:
	if _steps.is_playing_back():
		_steps.stop()
	_main.call("clear_model")
	await _frames(6)
	_main.set("_from_library", id)
	_main.set("_from_library_build", false)
	await _main.call("_maybe_open_library")
	await _frames(30)
	return _world.brick_count() > 10 and not _store.credit.is_empty()


func _steps_up() -> bool:
	var up: bool = await _until(func() -> bool: return _steps.is_playing_back() and not _steps.is_starting(), 900)
	await _frames(20)
	return up


## Simple asks once a model whether to open in Full when it can change none of
## it (uxaudit6 item 5, a9d18351a): five of the six sets are all sub-assemblies.
## A person answers it, Stay in Simple, before pressing Next; unanswered, the
## first press landed beside the question, which closes it, and Next never
## heard it. Pressed as a person presses it, through the window.
func _stay_in_simple() -> void:
	var question: BwDialog = null
	for _n: int in 180:
		question = BwDialog.newest()
		if question != null and question.is_shown() and question.title == tr("Simple can't change this model"):
			break
		question = null
		await process_frame
	if question == null:
		return
	await _frames(10)
	var stay: Button = question.secondary_button()
	await _click(stay.get_screen_transform() * (stay.size * 0.5))
	# Freed once it has closed: a freed capture reads as null.
	await _until(func() -> bool: return question == null or not question.is_shown(), 120)
	_check("...Simple's question answered by Stay in Simple, and gone",
		not is_instance_valid(question) or not question.is_shown())


func _at() -> int:
	var at: Instructions.Step = _steps.current_step()
	return at.number if at != null else 0


func _last() -> int:
	var steps: Array = _steps.steps()
	return (steps[-1] as Instructions.Step).number if not steps.is_empty() else 0


# -- A. six sets at step 1, Next to 2, the last step's Next off -------------------


func _sets_at_step_one() -> void:
	print("\nA. six sets opened as Make your own version: step 1, Next to 2, the last step's Next off")
	if not _check("Simple chosen in the header", bool(_main.call("use_controls", &"simple"))):
		return
	await _frames(30)
	var opened_at: Array = []
	for index: int in SETS.size():
		var row: Array = SETS[index]
		var saved: String = ""
		if not _check("%s opened in Simple as Make your own version opens it (%d parts)"
				% [row[1], _world.brick_count()], await _open_own_version(row[0])):
			continue
		if not _check("...its step bar up", await _steps_up()):
			continue
		await _stay_in_simple()
		saved = _store.saved_text()
		var depth: int = _builder.history_depth()
		opened_at.append("%s %d/%d" % [row[1], _at(), _last()])
		_check("...at step 1 of %d (\"%s\")" % [_last(), _at_words()], _at() == 1 and _last() > 2)
		if index == 0:
			await _pic("A1_%s_opened" % row[1])
		await _click_named("steps_next")
		await _frames(10)
		_check("...Next pressed: step %d" % _at(), _at() == 2)
		_steps.to_end()
		await _frames(10)
		var next: Button = _steps.controls_by_name().get("steps_next")
		_check("...at the last step (%d of %d), Next is off (%s)" % [_at(), _last(),
			"off" if next != null and next.disabled else "on"], next != null and next.disabled)
		await _click_named("steps_next")
		await _frames(6)
		_check("...and pressed, it stays at the last step (%d)" % _at(), _at() == _last())
		if _layout == "phone":
			# Done where its words fit; at 390 the number alone has room.
			_check("...a phone's Next is not the blue one there (%s), and the step says Done or %d/%d (\"%s\")"
				% [", ".join(_blue_of_five()), _last(), _last(), _at_words()],
				not _blue_of_five().has("steps_next")
				and (_at_words().begins_with(tr("Done")) or _at_words() == "%d/%d" % [_last(), _last()]))
		else:
			# One accent, the theme's faces only (stepsbar, 12-07): Done is the
			# strip's secondary, never a blue of its own (uxaudit6 #3).
			var done: Button = _steps.controls_by_name().get("steps_done")
			var face := done.get_theme_stylebox("normal") as StyleBoxFlat if done != null else null
			_check("...Done is the theme's secondary, no blue (%s)" % (done.theme_type_variation
				if done != null else &""), done != null and done.theme_type_variation == &"SecondaryButton"
				and (face == null or face.bg_color != Look.STRONG))
		if index == 0:
			await _pic("A2_%s_last_step" % row[1])
		_steps.to_start()
		for _n: int in LEFT_AT:
			_steps.step_forward()
			await _frames(2)
		# The place kept a second after the last move (StepsBar._keep_soon).
		await create_timer(1.3).timeout
		_check("...left at step %d: the model's Save bytes and undo as they were (%s, %d)"
			% [_at(), "same" if _store.saved_text() == saved else "DIFFER", _builder.history_depth()],
			_at() == LEFT_AT and _store.saved_text() == saved and _builder.history_depth() == depth)
	print("  opened at: %s" % ", ".join(opened_at))


# -- B. the first set again: where it was left --------------------------------


func _set_again() -> void:
	print("\nB. the first set opened again: at the step it was left at")
	var row: Array = SETS[0]
	if not await _open_own_version(row[0]) or not await _steps_up():
		_check("%s opened again, its steps up" % row[1], false)
		return
	var kept: Dictionary = ShellPrefs.value("steps_at") if _new else {}
	_check("%s opened again at step %d of %d (left at %d); %d models' places in the app's settings"
		% [row[1], _at(), _last(), LEFT_AT, kept.size()], _at() == LEFT_AT and kept.size() >= SETS.size())
	await _pic("B1_%s_again" % row[1])
	_check("...and the model's Save names no step it was left at (%s)" % (
		"none" if not _store.saved_text().contains("steps_at") else "it does"),
		not _store.saved_text().contains("steps_at"))
	_steps.stop()
	await _frames(6)


# -- C. a file of the person's own: no byte changed ----------------------------


func _own_file() -> void:
	print("\nC. the sample car from a file of the person's own: the timeline changes no byte")
	if not _check("Full chosen in the header", bool(_main.call("use_controls", &"full"))):
		return
	await _frames(30)
	var path: String = "user://stepstart_car.ldr"
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes("res://models/car.ldr")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	_main.call("clear_model")
	await _frames(6)
	var placed: int = int(_main.call("_open", path))
	await _frames(30)
	var saved: String = _store.saved_text()
	var depth: int = _builder.history_depth()
	_shell.run("timeline")
	if not _check("the car opened (%d parts), its timeline up" % placed, await _steps_up()):
		return
	_check("...at step 1 of %d" % _last(), _at() == 1)
	for _n: int in 2:
		await _click_named("steps_next")
	await create_timer(1.3).timeout
	var left: int = _at()
	_shell.run("timeline")
	await _frames(10)
	_check("stepped to %d and closed: the file's %d bytes as they were (%s), Save's as before (%s), undo %d (was %d)"
		% [left, bytes.size(), "same" if FileAccess.get_file_as_bytes(path) == bytes else "DIFFER",
		"same" if _store.saved_text() == saved else "DIFFER", _builder.history_depth(), depth],
		FileAccess.get_file_as_bytes(path) == bytes and _store.saved_text() == saved
		and _builder.history_depth() == depth and not _steps.is_playing_back())
	_main.call("clear_model")
	await _frames(6)
	_main.call("_open", path)
	await _frames(30)
	_shell.run("timeline")
	if not _check("opened again, its timeline up", await _steps_up()):
		return
	_check("...at step %d, where it was left (%d)" % [_at(), left], _at() == left and left == 3)
	_check("...the file's bytes still as they were", FileAccess.get_file_as_bytes(path) == bytes)


# -- D. New step beside the steps ------------------------------------------------


func _new_step() -> void:
	print("\nD. New step beside the step controls: one undo")
	if not _steps.is_playing_back():
		_shell.run("timeline")
		await _steps_up()
	if _layout == "phone":
		_steps.call("open_more")
		await _frames(10)
	else:
		# At a desk the step edits are Edit steps' (stepsbar, 12-07): New
		# step on the strip beside Merge with next, its pencil pressed.
		var edit: Button = _steps.controls_by_name().get("steps_edit")
		if edit != null and edit.is_visible_in_tree() and not edit.button_pressed:
			# A toggle: pressed in, as a click leaves it (its toggled).
			edit.button_pressed = true
			await _frames(10)
	var named: Dictionary = _steps.controls_by_name()
	var button: Button = named.get("steps_new")
	var shown: bool = button != null and button.is_visible_in_tree()
	await _pic("D1_new_step_shown")
	if not _check("New step is on the bar%s (%s)"
			% [" (in More)" if _layout == "phone" else ", Edit steps on", "shown" if shown else "not shown"], shown):
		return
	if _layout == "phone":
		_steps.call("_close_more")
		await _frames(6)
	# With a part selected: a step of its own after the one showing, a step
	# of more than one part, so the one it leaves is not emptied.
	var wanted: int = 1
	for step: Instructions.Step in _steps.steps():
		if step.brick_ids.size() >= 2 and step.callout == 0:
			wanted = step.number
			break
	_steps.to_start()
	for _n: int in wanted:
		_steps.step_forward()
	await _frames(10)
	var at: Instructions.Step = _steps.current_step()
	var saved: String = _store.saved_text()
	var depth: int = _builder.history_depth()
	var count: int = _last()
	var one: int = int(at.brick_ids[0]) if at != null and not at.brick_ids.is_empty() else -1
	_builder.clear_selection()
	_builder.selection[one] = true
	_builder.selection_changed.emit(1)
	await _press_new()
	await _until(func() -> bool: return _builder.history_depth() != depth, 240)
	await _frames(20)
	_check("a part of step %d selected, New step: %d steps (was %d), one undo (%d, was %d), the part in step %d"
		% [at.number if at != null else -1, _last(), count, _builder.history_depth(), depth, _step_of(one)],
		_last() == count + 1 and _builder.history_depth() == depth + 1)
	await _pic("D2_new_step_made")
	_builder.clear_selection()
	await _key(KEY_Z, true)
	await _until(func() -> bool: return _builder.history_depth() == depth, 240)
	await _frames(20)
	_check("Ctrl+Z: %d steps again, Save's bytes as before (%s), undo %d"
		% [_last(), "same" if _store.saved_text() == saved else "DIFFER", _builder.history_depth()],
		_last() == count and _store.saved_text() == saved and _builder.history_depth() == depth)
	# With nothing selected New step is off and says why, never ending the
	# step and jumping to the end without a word (uxaudit6 #3); Next step's E
	# is the act that ends it: the next part put down starts a step after the
	# last (Shell's step_close).
	if _layout == "phone":
		_steps.call("open_more")
		await _frames(10)
	var new_one: Button = _steps.controls_by_name().get("steps_new")
	var before_off: int = _builder.history_depth()
	_check("nothing selected, New step is off and says why (\"%s\")" % (new_one.tooltip_text
		if new_one != null else ""), new_one != null and new_one.disabled
		and new_one.tooltip_text.begins_with("Select the parts for the new step"))
	if new_one != null:
		new_one.pressed.emit()
		await _frames(6)
	_check("...and pressed anyway, nothing changes (undo %d, was %d)" % [_builder.history_depth(),
		before_off], _builder.history_depth() == before_off)
	if _layout == "phone":
		_steps.call("_close_more")
		await _frames(6)
	for way: String in ["E"]:
		_steps.to_end()
		await _frames(6)
		count = _last()
		if way == "E":
			await _key(KEY_E)
		else:
			await _press_new()
		await _frames(20)
		var made: int = await _paste_one(one)
		await _frames(30)
		_check("nothing selected, %s, a part put down: it is in step %d, a new last step (%d steps, were %d)"
			% [way, _step_of(made), _last(), count], made > 0 and _last() == count + 1 and _step_of(made) == _last())
		if way != "E":
			await _pic("D3_part_in_new_step")
		# Undone as a person undoes, Ctrl+Z, which tells the timeline: the
		# builder's own undo left it on the steps of before, a step too many.
		for _n: int in 6:
			if _builder.history_depth() <= depth:
				break
			await _key(KEY_Z, true)
			await _frames(10)
		await _frames(20)
		_check("undone: %d steps (were %d), Save's bytes as before (%s)" % [_last(), count,
			"same" if _store.saved_text() == saved else "DIFFER"],
			_last() == count and _store.saved_text() == saved)


func _press_new() -> void:
	if _layout == "phone":
		_steps.call("open_more")
		await _frames(10)
	await _click_named("steps_new")
	await _frames(6)
	# Closed again, as a person closes it to build on.
	if _layout == "phone":
		_steps.call("_close_more")
		await _frames(6)


## The timeline's step number that holds [param brick_id], 0 for none.
func _step_of(brick_id: int) -> int:
	for step: Instructions.Step in _steps.steps():
		if step.brick_ids.has(brick_id):
			return step.number
	return 0


## A copy of [param brick_id] put down beside the model, as a paste puts it
## (stepkeep_probe's recipe): the step it takes is the timeline's.
func _paste_one(brick_id: int) -> int:
	_builder.clear_selection()
	_builder.selection[brick_id] = true
	_builder.selection_changed.emit(1)
	_builder.copy_selection()
	_builder.hold_copy(Carry.clipboard)
	var carry: Carry = _builder.carrying
	var box: AABB = _world.model_bounds()
	carry.stand_where_lifted(_builder.lattice, _builder)
	carry.pin()
	var put: int = 0
	for k: int in 6:
		var by := Vector3(box.size.x + 4.0 * BrickLattice.STUD * (k + 1), 0.0, 0.0)
		if carry.show_moved(Transform3D(Basis.IDENTITY, by), _builder.lattice, _builder):
			put = _builder.place()
			break
	await _frames(4)
	_builder.cancel_carry()
	_builder.clear_selection()
	return put


# -- helpers ----------------------------------------------------------------------


func _at_words() -> String:
	var at: Button = _steps.controls_by_name().get("steps_at")
	# As drawn: the button holds the English words, and draws them in the
	# app's language.
	if at != null and at.is_visible_in_tree():
		return at.tr(at.text)
	return str(_steps.page_state().get("caption", ""))


## Which of the phone's five are drawn lit as they stand: the app's primary
## face (its accent, uxaudit6 #3), or the blue it was.
func _blue_of_five() -> Array:
	var blue: Array = []
	var named: Dictionary = _steps.controls_by_name()
	for name: String in ["steps_back", "steps_at", "steps_next", "steps_parts", "steps_more"]:
		var button := named.get(name) as Button
		if button == null:
			continue
		var state: String = "disabled" if button.disabled else ("pressed" if button.button_pressed else "normal")
		var face := button.get_theme_stylebox(state) as StyleBoxFlat
		if face != null and (face.bg_color == Look.STRONG
				or face.bg_color.is_equal_approx(BwTokens.colour("accent", BwTheme.dark))):
			blue.append(name)
	return blue


func _click_named(name: String) -> void:
	var control: Control = _steps.controls_by_name().get(name)
	if control == null or not control.is_visible_in_tree():
		_check("%s is on the screen to press" % name, false)
		return
	# Through the window it is in: a phone's More is a sheet of its own, and
	# its rect alone pressed the model under it.
	await _click(control.get_screen_transform() * (control.size * 0.5))


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	move.relative = Vector2(1, 0)
	Input.parse_input_event(move)
	await _frames(2)
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		press.position = _as_event(at)
		press.global_position = press.position
		Input.parse_input_event(press)
		await _frames(2)
	await _frames(6)


func _key(code: Key, ctrl: bool = false) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.ctrl_pressed = ctrl
		key.pressed = down
		Input.parse_input_event(key)
		await _frames(2)


func _pic(name: String) -> void:
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_pictures) if _pictures.begins_with("res://") \
		or _pictures.begins_with("user://") else _pictures
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png("%s%s_%s.png" % [folder, _size, name])
