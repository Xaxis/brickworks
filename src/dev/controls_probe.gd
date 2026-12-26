## Press every key the on-screen hint advertises, and check it did
## something.
##
##   godot --headless --path . --script src/dev/controls_probe.gd
##   ... -- --preset=studio     the same, under a keys preset (Keymap):
##                              each key pressed as the preset binds it
##
## Under a preset each check presses the key its action has there: Studio's
## Ctrl-= for +, LDCad's Insert for Q. A check whose action the preset
## leaves with no key (Studio's paint, Mecabricks' F) says so and is not
## pressed; one whose key the preset gave to something else is the same.
## Run with no preset, it then runs itself again under each of the others,
## each in a run of its own, and fails if one does: the suite lists a probe
## once (tools/check.sh --lists).
##
## The hint along the bottom is a promise. A key listed there that does
## nothing is worse than no hint at all, because the person concludes the
## app is broken rather than that they misread it — which is exactly the
## complaint this exists to stop coming back.
##
## So the bindings are not read from the handler; they are read from
## [ControlsHint], the same table the strip is drawn from, and each one
## is pressed for real against a running scene. A key added to the hint
## and forgotten in the handler fails here.
extends SceneTree

var _failures: int = 0
var _finished: bool = false
var _main: Node
## The keys preset this run presses as (Keymap), "" for the app's own.
var _preset: String = ""
## The last key pressed had no key under the preset: the check after it
## says so rather than pass or fail.
var _unbound: String = ""


func _initialize() -> void:
	_run()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--preset="):
			_preset = arg.trim_prefix("--preset=")
	if not _preset.is_empty():
		if not _preset in Keymap.PRESETS:
			print("no keys preset %s" % _preset)
			quit(1)
			return
		Keymap.use(_preset)
		print("  keys like %s" % Keymap.PRESET_NAMES[_preset])
	await process_frame

	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	# The library and the starting model load over several frames.
	for _n: int in 90:
		await process_frame

	var world: BrickWorld = _main.get("_world")
	var builder: Builder = _main.get("_builder")
	var camera: Node3D = _main.get("_camera")
	if world == null or builder == null:
		print("scene did not come up")
		quit(1)
		return

	# Something to rotate and orbit around. A probe on an empty scene
	# would pass every check by doing nothing to nothing.
	if world.brick_count() == 0:
		var at := Transform3D(Basis.IDENTITY, Vector3(0, 24, 0))
		var id: int = world.add_brick("3001", 4, at)
		builder.register(id, "3001", at)
		await process_frame

	_check("R turns the held part",
		func() -> Variant: return builder.held_rotation, KEY_R)
	_check("] changes the colour",
		func() -> Variant: return builder.held_color, KEY_BRACKETRIGHT)
	_check("[ changes it back",
		func() -> Variant: return builder.held_color, KEY_BRACKETLEFT)
	_check("Shift-E turns the whole model",
		func() -> Variant: return _model_signature(world), KEY_E, true)
	_check("Shift-Q turns it the other way",
		func() -> Variant: return _model_signature(world), KEY_Q, true)
	var verbs: EditVerbs = _main.get("_verbs")
	_press(KEY_Q)
	_assert("Q alone puts the last part in hand", verbs.mode == "place")
	_press(KEY_ESCAPE)
	_assert("...and Escape lets go of it", verbs.mode == "select")
	# E, Next step: the parts down so far make a step (as Studio's E), one
	# undo; and Shift-C puts the keys in the colour's name (2026-10-16).
	var stepped := func() -> int:
		return world.bricks().filter(func(b: BrickWorld.Brick) -> bool: return b.step >= 0).size()
	var unstepped: int = stepped.call()
	_press(KEY_E)
	for _n: int in 4:
		await process_frame
	_assert("E makes a step of the parts put down (%d to %d in a step)"
		% [unstepped, stepped.call()], stepped.call() > unstepped)
	_press(KEY_Z, true)
	for _n: int in 4:
		await process_frame
	_assert("...and Ctrl-Z takes it back (%d in a step)" % stepped.call(),
		stepped.call() == unstepped)
	# Under the studio's frame the colours are the picker's (All colours, grown
	# in the Parts panel or a popover by its foot), and Shift-C puts the keys
	# in its search, typed in sight (007c06304 and 35ed8f9f7, 12-06/07: the
	# bin's own field, which this read, is folded out of sight there).
	_press(KEY_C, false, true)
	for _n: int in 3:
		await process_frame
	var finder: Control = root.gui_get_focus_owner()
	_assert("Shift-C puts the keys in the colour's name, in sight (%s)"
		% (str(finder.get_path()).get_file() if finder != null else "nothing has them"),
		finder is LineEdit and finder.is_visible_in_tree() and _picker_of(finder) != null)
	_press(KEY_ESCAPE)
	for _n: int in 3:
		await process_frame
	_assert("...and Escape gives them back",
		finder == null or root.gui_get_focus_owner() != finder)
	# Pushed off the model first. F on an already-framed scene correctly
	# does nothing, so checking that the transform changed would fail a
	# working key — the question is whether F brings the camera back,
	# not whether it moves it.
	#
	# Where "back" is has to be established by pressing F, not by
	# remembering where the camera was at startup. The checks above turn
	# the model, and F frames the model — so the place it belongs after
	# a quarter turn is not the place it was before one. That only
	# passed while framing took the baseplate in, which barely moves
	# whatever is standing on it. The property worth having is that F is
	# repeatable.
	_press(KEY_F)
	for _n: int in 40:
		await process_frame
	var framed: Transform3D = camera.global_transform
	camera.global_position += Vector3(4000, 2000, 4000)
	await process_frame
	_press(KEY_F)
	for _n: int in 40:
		await process_frame
	_assert("F brings the camera back to the model, off by %.0f" %
		camera.global_position.distance_to(framed.origin),
		camera.global_position.distance_to(framed.origin) < 50.0)

	# The view from the keyboard: + and - (and the keypad, and Page Up and
	# Down) zoom, arrows turn it when nothing is selected, shift and the
	# arrows slide it, and holding any of them keeps it moving. Asked for
	# by the owner: the view only moved with a mouse, a trackpad or fingers.
	builder.clear_selection()
	var distance := func() -> float: return float(camera.get("_target_distance"))
	var was_far: float = distance.call()
	_press(KEY_EQUAL)
	await process_frame
	_assert("+ (the = key) zooms in, %.0f -> %.0f" % [was_far, distance.call()],
		distance.call() < was_far)
	was_far = distance.call()
	_press(KEY_MINUS)
	await process_frame
	_assert("- zooms out, %.0f -> %.0f" % [was_far, distance.call()],
		distance.call() > was_far)
	was_far = distance.call()
	_press(KEY_KP_ADD)
	await process_frame
	_assert("the keypad's + zooms in too", distance.call() < was_far)
	was_far = distance.call()
	_press(KEY_PAGEDOWN)
	await process_frame
	_assert("and Page Down zooms out", distance.call() > was_far)
	var yaw: float = float(camera.get("_target_yaw"))
	_press(KEY_RIGHT)
	await process_frame
	_assert("with nothing selected, the right arrow turns the view",
		not is_equal_approx(float(camera.get("_target_yaw")), yaw))
	var pitch: float = float(camera.get("_target_pitch"))
	_press(KEY_UP)
	await process_frame
	_assert("...and the up arrow tilts it",
		not is_equal_approx(float(camera.get("_target_pitch")), pitch))
	var focus: Vector3 = camera.get("_target_focus")
	_press(KEY_LEFT, false, true)
	await process_frame
	_assert("shift and an arrow slide it",
		not (camera.get("_target_focus") as Vector3).is_equal_approx(focus))
	# Held: past one step, it keeps going. Under a preset that took + off
	# the = key (Studio's Ctrl-=), a press is one step and holding is not.
	if not Keymap.held_as_ever(KEY_EQUAL):
		_unbound = "= held is not the zoom"
	was_far = distance.call()
	var held := InputEventKey.new()
	held.keycode = KEY_EQUAL
	held.physical_keycode = KEY_EQUAL
	held.pressed = true
	Input.parse_input_event(held)
	for _n: int in 60:
		await process_frame
	var one_step: float = was_far / float(camera.get("zoom_step"))
	var let_go := InputEventKey.new()
	let_go.keycode = KEY_EQUAL
	let_go.physical_keycode = KEY_EQUAL
	let_go.pressed = false
	Input.parse_input_event(let_go)
	await process_frame
	_assert("holding + keeps zooming in, %.0f -> %.0f, past one step's %.0f"
		% [was_far, distance.call(), one_step], distance.call() < one_step * 0.97)

	var bin_dock: SideDock = _main.get("_bin_dock")
	var chat_dock: SideDock = _main.get("_chat_dock")
	# From a column showing: a window too narrow for both shows one, and
	# one too narrow for either starts with neither.
	bin_dock.set_open(true, false)
	var columns_were: Array = [bin_dock.is_open(), chat_dock.is_open()]
	# Tab moves the keys and never folds a panel (uxaudit6 #4); Focus the
	# model (Ctrl+\) folds them.
	_press(KEY_TAB)
	await process_frame
	_press(KEY_TAB)
	await process_frame
	_assert("Tab twice folds no panel (%s)" % str(columns_were),
		[bin_dock.is_open(), chat_dock.is_open()] == columns_were)
	get_root().gui_release_focus()

	# The search box has to end up with the caret in it, or "/" is a key
	# that appears to do nothing at all.
	_press(KEY_SLASH)
	await process_frame
	var focused: Control = root.gui_get_focus_owner()
	var typing: float = float(camera.get("_target_distance"))
	# The minus key itself, under every preset: a key that types is typed.
	# _press would send the preset's zoom out instead (Studio's is Ctrl+-),
	# and a key with Ctrl reaches its command from a field (APP_UX7 #4).
	var minus := InputEventKey.new()
	minus.keycode = KEY_MINUS
	minus.unicode = 45
	minus.pressed = true
	root.push_input(minus)
	await process_frame
	_assert("while typing in the search box, - is a minus, not a zoom",
		is_equal_approx(float(camera.get("_target_distance")), typing))
	# One a person can see: under the studio's frame "/" focused the bin's
	# search, folded out of sight under the parts browser, and its focus went
	# at the next key (rel-m385).
	_assert("/ puts the caret in the search box, in sight, got %s" % [focused],
		focused is LineEdit and focused.is_visible_in_tree())
	if focused != null:
		focused.release_focus()

	# Paint and pick need something under the cursor, which in a headless
	# run there is not — so the ray is aimed by hand at a brick whose
	# position is known, which exercises the same hover path a mouse
	# does rather than poking at the hovered id directly.
	# A part in hand, so the ghost and what it is over are what the keys
	# act on; with nothing in hand they act on what is under the pointer,
	# which a headless run has nowhere.
	(_main.get("_verbs") as EditVerbs).set_mode("place")
	var target: BrickWorld.Brick = world.bricks()[0]
	var aim: Vector3 = target.transform.origin
	builder.update_preview(aim + Vector3(0, 400, 0), Vector3.DOWN)
	await process_frame
	_assert("the ray finds a brick to work on", builder.hovered_brick() != 0)

	if builder.hovered_brick() != 0:
		var hit: BrickWorld.Brick = world.get_brick(builder.hovered_brick())
		var was: int = hit.color_code
		var to: int = 1 if was != 1 else 4
		builder.held_color = to
		# C paints the selection and only the selection (APP_UX A11): the
		# brick under the cursor, not selected, keeps its colour.
		builder.clear_selection()
		_press(KEY_C)
		await process_frame
		_assert("C with nothing selected paints nothing, %d" % hit.color_code,
			hit.color_code == was)
		builder.select_brick(hit.id, false)
		_press(KEY_C)
		await process_frame
		_assert("C paints the selection, %d -> %d"
			% [was, hit.color_code], hit.color_code == to)
		builder.clear_selection()
		# The id has to survive. Everything outside BrickWorld refers to
		# a brick by it, so renumbering on recolour orphans the undo
		# entry and leaves the lattice reserving space for a brick that
		# no longer exists.
		_assert("...keeping the same brick", world.get_brick(hit.id) == hit)

		_press(KEY_Z, true)
		await process_frame
		_assert("and undo puts the old colour back, got %d" % hit.color_code,
			hit.color_code == was)

		# A real part, and a different one. An id that does not resolve
		# makes update_preview return before it raycasts, so the hover
		# would be whatever undo left behind — which is nothing, because
		# undo re-aims the preview at the real cursor.
		builder.held_part = "3024" if hit.part_id != "3024" else "3005"
		builder.update_preview(aim + Vector3(0, 400, 0), Vector3.DOWN)
		await process_frame
		var before_pick: String = builder.held_part
		_press(KEY_G)
		await process_frame
		_assert("G picks up the part under the cursor, '%s' -> '%s'"
			% [before_pick, builder.held_part],
			builder.held_part == hit.part_id)
		_assert("...and its colour, got %d" % builder.held_color,
			builder.held_color == hit.color_code)

	# Lifting: the brick comes off, becomes what is held, and undo puts
	# it back exactly where it was.
	builder.update_preview(aim + Vector3(0, 400, 0), Vector3.DOWN)
	await process_frame
	if builder.hovered_brick() != 0:
		var lifted: BrickWorld.Brick = world.get_brick(builder.hovered_brick())
		var lifted_part: String = lifted.part_id
		var lifted_at: Vector3 = lifted.transform.origin
		var before: int = world.brick_count()
		_press(KEY_X)
		await process_frame
		# Into hand: still the model's where it stood, drawn nowhere
		# (handkeep2; it was taken off the model, and lost to a save).
		_assert("X lifts the brick into hand, %d -> %d, in hand %s" % [before, world.brick_count(),
			world.in_hand(lifted.id)], world.brick_count() == before and world.in_hand(lifted.id))
		_assert("...and it is what you are now holding, got '%s'"
			% builder.held_part, builder.held_part == lifted_part)

		_press(KEY_Z, true)
		await process_frame
		var back: bool = false
		for brick: BrickWorld.Brick in world.bricks():
			if brick.part_id == lifted_part and brick.transform.origin.is_equal_approx(lifted_at):
				back = true
		_assert("...and undo puts it back where it was", back)

	var steps: StepsBar = _main.get("_steps")
	_press(KEY_B)
	# The steps are worked out a slice at a time (StepsBar.start).
	for _n: int in 600:
		await process_frame
		if steps.is_playing_back() and not steps.is_starting():
			break
	_assert("B opens the build steps", steps.is_playing_back())

	# Only worth checking when there is more than one step to move
	# between, which the starting model has.
	# B after an edit opens on the last step, the model as it was left
	# (b760c3e0b, 12-13, uxaudit14 #6), so there is no next step to add: the
	# left arrow takes the last step's bricks off, the right puts them back.
	var world_before: int = _drawn(world)
	_press(KEY_LEFT)
	await process_frame
	var stepped_back: int = _drawn(world)
	_assert("left arrow takes the last step's bricks off, %d -> %d"
		% [world_before, stepped_back], stepped_back < world_before)
	_press(KEY_RIGHT)
	await process_frame
	_assert("right arrow adds them back, %d -> %d" % [stepped_back, _drawn(world)],
		_drawn(world) == world_before)

	# The timeline: brick by brick, both ways, in either order.
	_press(KEY_END)
	await process_frame
	_assert("End shows the whole model on the timeline, %d of %d"
		% [steps.shown(), _drawn(world)], _drawn(world) == world.brick_count())
	_press(KEY_HOME)
	await process_frame
	_assert("Home goes back to an empty baseplate, %d drawn" % _drawn(world),
		steps.shown() == 0)
	_press(KEY_SPACE)
	# Real time, not frames: a headless frame is a millisecond, and a small
	# model plays at a brick or two a second.
	await create_timer(2.0).timeout
	_assert("space plays it forward, brick by brick: %d shown" % steps.shown(),
		steps.shown() > 0 and steps.is_playing())
	_press(KEY_SPACE)
	var paused_at: int = steps.shown()
	for _n: int in 10:
		await process_frame
	_assert("...and space again pauses it", steps.shown() == paused_at and not steps.is_playing())
	steps.to_end()
	steps._toggle(-1)
	await create_timer(2.0).timeout
	_assert("Reverse plays it coming apart: %d of %d" % [steps.shown(), world.brick_count()],
		steps.shown() < world.brick_count() - _main.get("_store").scenery.size())
	steps._stop_play()
	steps.set_as_made(true)
	_assert("As made orders it by when each brick was placed",
		steps._order.size() > 0 and steps._order == steps._order.duplicate().map(
			func(n: int) -> int: return n) and _is_sorted(steps._order))
	steps.set_as_made(false)

	# The history: a brick taken out is still in it, shown until the
	# moment it went, and nothing of it is left behind afterwards.
	steps.stop()
	var scenery: Dictionary = _main.get("_store").scenery
	var victim: int = 0
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id):
			victim = brick.id
	var standing: int = world.brick_count()
	world.remove_brick(victim)
	await steps.start(world, _main.get("_library"), scenery)
	steps.set_mode(2)
	var ghosts: int = steps._ghosts.size()
	_assert("the history puts back what was taken out, %d brick(s)" % ghosts, ghosts >= 1)
	steps.to_end()
	await process_frame
	_assert("...and at its end it is the model as it stands, %d drawn" % _drawn(world),
		_drawn(world) == standing - 1)
	var before_removal: int = steps._events.size() - 1
	steps._show(before_removal)
	await process_frame
	_assert("...a change before, the brick taken out is there again, %d drawn" % _drawn(world),
		_drawn(world) == standing)
	# Drawn, and still not in the model: a save made now must be the
	# model as it stands, not as the history is showing it.
	_assert("...while the model is still %d bricks, the ghost not among them"
		% world.brick_count(), world.brick_count() == standing - 1)
	var store: ModelStore = _main.get("_store")
	var during: String = "user://controls_probe_during.ldr"
	var after: String = "user://controls_probe_after.ldr"
	store.export_to(during)
	steps.stop()
	await process_frame
	store.export_to(after)
	_assert("...and a save made with the history open writes no ghost, %d = %d bricks"
		% [_bricks_in(during), _bricks_in(after)],
		_bricks_in(during) == _bricks_in(after) and _bricks_in(after) > 0)
	_assert("leaving the timeline takes the put-back bricks away, %d -> %d"
		% [standing - 1 + ghosts, world.brick_count()], world.brick_count() == standing - 1)
	await steps.start(world, _main.get("_library"), scenery)
	steps.set_mode(0)
	_press(KEY_ESCAPE)
	await process_frame
	_assert("escape leaves the steps rather than quitting",
		not steps.is_playing_back())
	_assert("...and puts the whole model back", _drawn(world) == world.brick_count())
	# With nothing open, Escape does nothing. It used to quit the desktop
	# app, which ended a design run forty-six minutes in. Were it to quit
	# again, the probe stops here and _finalize says so.
	_press(KEY_ESCAPE)
	for _n: int in 5:
		await process_frame
	_assert("escape with nothing open leaves the app running", true)

	# Ctrl-I asks for a 3D model to brickify: on the desktop, its file
	# dialog. Plain I is x-ray; the two once shared the key.
	var brickify: BrickifyDialog = _main.get("_brickify")
	_press(KEY_I, true)
	await process_frame
	var chooser: FileDialog = brickify._picker._dialog if brickify != null else null
	_assert("Ctrl-I asks for a 3D model to brickify", chooser != null and chooser.visible)
	if chooser != null:
		chooser.hide()
	await process_frame

	# Undo is the one that has to be checked by doing, not by pressing:
	# it needs something to undo first.
	var before: int = world.brick_count()
	var placed := Transform3D(Basis.IDENTITY, Vector3(200, 24, 200))
	var new_id: int = world.add_brick("3001", 4, placed)
	builder.register(new_id, "3001", placed)
	builder._history.append({"undo": "remove", "brick": new_id})
	await process_frame
	_press(KEY_Z, true)
	await process_frame
	_assert("Cmd-Z takes a brick back off, %d -> %d" % [before + 1, world.brick_count()],
		world.brick_count() == before)

	if _preset.is_empty():
		for other: String in Keymap.PRESETS:
			if other != "brickworks":
				_under(other)
	print("")
	print("%d failed" % _failures if _failures else "every advertised key does something")
	_finished = true
	quit(1 if _failures else 0)


## This probe again under [param preset], in a run of its own: its lines
## that passed over a key or failed, and whether it passed.
func _under(preset: String) -> void:
	print("\n  keys like %s, in a run of its own" % Keymap.PRESET_NAMES[preset])
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://src/dev/controls_probe.gd",
		"--", "--preset=" + preset], output, true)
	for line: String in "\n".join(output).split("\n"):
		if line.begins_with("  --") or line.contains("FAIL"):
			print("  " + line)
	_assert("every advertised key does something with keys like %s (exit %d)"
		% [Keymap.PRESET_NAMES[preset], code], code == 0)


## The app quitting part way through ends the probe with exit code 0 and
## every check after it unrun, which reads as a pass.
func _finalize() -> void:
	if not _finished:
		print("  FAIL the app quit before the probe finished")
		quit(1)


## How many bricks are actually on screen, which is not the same as how
## many exist while a booklet is up.
func _is_sorted(values: Array) -> bool:
	for n: int in range(1, values.size()):
		if int(values[n]) < int(values[n - 1]):
			return false
	return true


## The colour picker [param control] is in, or null.
func _picker_of(control: Node) -> ColourPicker:
	var at: Node = control
	while at != null:
		if at is ColourPicker:
			return at
		at = at.get_parent()
	return null


## Bricks on screen, the timeline's ghosts included: those are drawn and
## are not in the model, so world.bricks() leaves them out.
func _drawn(world: BrickWorld) -> int:
	var n: int = 0
	for brick: BrickWorld.Brick in world._bricks.values():
		if not brick.hidden:
			n += 1
	return n


func _bricks_in(path: String) -> int:
	var n: int = 0
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("1 "):
			n += 1
	return n


## A number that changes whenever any brick moves, so a rotation can be
## detected without knowing where it should have ended up.
func _model_signature(world: BrickWorld) -> float:
	var total: float = 0.0
	for brick: BrickWorld.Brick in world.bricks():
		var at: Vector3 = brick.transform.origin
		total += at.x * 7.0 + at.y * 13.0 + at.z * 29.0
	return total


func _check(what: String, reading: Callable, key: int, shift: bool = false) -> void:
	var before: Variant = reading.call()
	_press(key, false, shift)
	_assert(what, reading.call() != before)


func _assert(what: String, ok: bool) -> void:
	if not _unbound.is_empty():
		print("  --   %s: not under %s (%s)" % [what, _preset, _unbound])
		_unbound = ""
		return
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


## Delivered the way the window delivers one, so it travels the same path
## a real press does — including past the "is someone typing?" guard that
## a direct call to the handler would skip.
func _press(keycode: int, command: bool = false, shift: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	event.meta_pressed = command
	event.shift_pressed = shift
	if not _preset.is_empty():
		# The key that does it under the preset: the action this key does
		# out of the box, and that action's key there.
		var native: int = Keymap.accel_of(event)
		var action: String = Keymap.native_action(native)
		var now: String = Keymap.action_of(native)
		if not action.is_empty() and not keycode in Keymap.FIXED \
				and not (keycode in Keymap.TIMELINE_KEYS and _timeline()):
			var key: int = Keymap.key_of(action)
			if key == 0:
				_unbound = "%s has no key" % Keymap.words(action)
				return
			event = Keymap.press_of(key)
		elif action.is_empty() and not now.is_empty():
			_unbound = "%s is %s" % [Keymap.listed_key(native), Keymap.words(now)]
			return
	root.push_input(event)


func _timeline() -> bool:
	var steps: StepsBar = _main.get("_steps") if _main != null else null
	return steps != null and steps.is_playing_back()
