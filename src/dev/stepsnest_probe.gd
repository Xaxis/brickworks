## One count of steps everywhere (uxfixU, uxaudit9 #6): the left panel's Steps
## list counts the model's steps as the timeline does, a sub-assembly's own
## steps nested under the step that puts it on, and no row says "0 parts".
##
##   PROBE_SIZE=1440x900 tools/probe.sh stepsnest_probe --pictures=DIR
##   godot --path . --resolution 1440x900 --script src/dev/stepsnest_probe.gd -- --pictures=DIR
##
## On the orrery (502 parts, sub-assemblies built in steps of their own, the
## crank among them): the list opened with the timeline down says "N steps",
## N the plan's last step number; the timeline brought up says "Step 1 of N"
## with the same N; no row says 0 parts; the step that puts the crank on
## reads "Step 6 · Crank goes in", "Built in 3 steps" under it, its own steps
## folded; the timeline sent to that step unfolds them (nested rows shown,
## its row lit); its "Built in" line clicked where it is drawn folds them,
## clicked again shows them; and the first picture of a row in sight lands
## while the rows in sight are the ones asked for. Uxaudit9 saw "151 steps"
## beside "Step 40 of 87", and "Step 6 · 0 parts".
## --pictures=DIR (not --out, the app's export) takes a picture at each.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = ""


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
	var path: String = _out.path_join("stepsnest_%s.png" % name)
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://stepsnest_session.json"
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
	_main.call("_open", ProjectSettings.globalize_path("res://models/orrery.ldr"))
	var world: BrickWorld = _main.get("_world")
	for _n: int in 1800:
		if world.brick_count() > 400:
			break
		await process_frame
	await _settle()
	print("stepsnest: the orrery, %d parts, a %s window" % [world.brick_count(), str(DisplayServer.window_get_size())])
	await _walk()
	print("stepsnest: %s" % ("passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _left() -> Control:
	var frame: Node = _main.get("_frame")
	return frame.get("left") as Control if frame != null else null


func _list() -> ScrollContainer:
	return _main.find_child("StepsList", true, false) as ScrollContainer


func _state() -> Dictionary:
	var list: ScrollContainer = _list()
	return list.call("state") if list != null else {}


## A left click where [param at] is in the window, as a person's.
func _click_at(at: Vector2) -> void:
	Input.warp_mouse(at)
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	await _frames(2)
	for pressed: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = pressed
		press.position = at
		press.global_position = at
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(press)
		await _frames(2)


## The row of the step that puts a sub-assembly on, with its own steps: the
## crank's where the model has it, else the first such.
func _holder() -> Button:
	var list: ScrollContainer = _list()
	var first: Button = null
	for child: Node in list.find_child("StepsRows", true, false).get_children():
		var kids: Array = child.get("kids")
		if kids == null or kids.is_empty():
			continue
		if str(child.get("title")).contains("Crank"):
			return child as Button
		if first == null:
			first = child as Button
	return first


func _walk() -> void:
	var left: Control = _left()
	var shell: Shell = _main.get("_shell")
	var steps: StepsBar = _main.get("_steps")
	if not _check("the left panel is up", left != null):
		return
	# The list on its own, the timeline down: its plan worked out.
	var opened: int = Time.get_ticks_msec()
	left.call("choose", "Steps")
	var list: ScrollContainer = _list()
	for _n: int in 2400:
		var now: Dictionary = _state()
		if int(now.get("rows", 0)) > 3 and bool(now.get("current", false)):
			break
		await process_frame
	var state: Dictionary = _state()
	print("    the list: %s" % str(state))
	# Its pictures, the rows in sight first.
	for _n: int in 1800:
		if int(_state().get("pictures", 0)) >= 4:
			break
		await process_frame
	state = _state()
	var first_ms: int = int(state.get("first_picture_ms", -1))
	_check("a row in sight has its picture %d ms after the rows were made (%d ms after the tab was pressed)"
		% [first_ms, Time.get_ticks_msec() - opened], first_ms >= 0)
	_check("the pictures drawn are of the rows in sight: %s" % str(_in_sight_pictures()),
		_in_sight_pictures()[0] >= mini(4, _in_sight_pictures()[1]))
	await _settle()
	await _shot("1_list")
	var listed: int = int(state.get("steps", -1))
	_check("the note says the model's steps: \"%s\" (%d steps, %d nested rows)" % [state.get("note", ""), listed,
		int(state.get("nested", 0))], str(state.get("note", "")) == "%d steps" % listed)
	_check("no row says it puts on 0 parts (%d do)" % int(state.get("no_parts", -1)), int(state.get("no_parts", -1)) == 0)
	_check("the sub-assemblies' own steps are nested, folded while the timeline is down (%d of %d shown)"
		% [int(state.get("nested_shown", -1)), int(state.get("nested", 0))],
		int(state.get("nested", 0)) > 0 and int(state.get("nested_shown", -1)) == 0)
	var holder: Button = _holder()
	if not _check("a step that puts a sub-assembly on: \"%s\", \"%s\""
			% [str(holder.get("title")) if holder != null else "none",
			str(holder.call("fold_words")) if holder != null else ""],
			holder != null and str(holder.get("title")).contains("goes in")
			and str(holder.call("fold_words")).begins_with("Built in")):
		return
	# The timeline up: its count is the list's.
	shell.run("timeline")
	for _n: int in 2400:
		if steps.visible and not steps.steps().is_empty():
			break
		await process_frame
	await _settle()
	var last: int = steps.steps()[-1].number if not steps.steps().is_empty() else -1
	for _n: int in 600:
		if bool(_state().get("current", false)) and int(_state().get("steps", -1)) == last:
			break
		await process_frame
	state = _state()
	_check("the timeline counts %d steps, the list \"%s\"" % [last, state.get("note", "")],
		last > 0 and str(state.get("note", "")) == "%d steps" % last and int(state.get("steps", -1)) == last)
	# Sent to the step that puts the crank on: its own steps shown under it, it lit.
	holder = _holder()
	var number: int = int(holder.get("number"))
	await steps.show_step(number)
	await _settle()
	state = _state()
	holder = _holder()
	_check("the timeline on step %d (\"%s\"): its sub-assembly's steps shown under it (%d), its row lit (%d)"
		% [number, str(holder.get("title")), int(state.get("nested_shown", 0)), int(state.get("lit", -1))],
		int(state.get("nested_shown", 0)) == (holder.get("kids") as Array).size() and int(state.get("lit", -1)) == number
		and bool(holder.get("open")))
	await _shot("2_crank_open")
	# Its "Built in" line clicked where it is drawn: folded, then shown again.
	var fold: Rect2 = holder.call("fold_rect")
	var at: Vector2 = holder.get_global_transform() * fold.get_center()
	await _click_at(at)
	await _settle()
	state = _state()
	_check("its \"Built in\" line clicked: folded (%d shown), the timeline still on step %d (%d)"
		% [int(state.get("nested_shown", -1)), number, steps.current_step().number if steps.current_step() != null else -1],
		int(state.get("nested_shown", -1)) == 0 and not bool(holder.get("open"))
		and steps.current_step() != null and steps.current_step().number == number)
	await _shot("3_folded")
	await _click_at(holder.get_global_transform() * (holder.call("fold_rect") as Rect2).get_center())
	await _settle()
	state = _state()
	_check("clicked again: shown (%d)" % int(state.get("nested_shown", 0)),
		int(state.get("nested_shown", 0)) == (holder.get("kids") as Array).size())
	# A nested row pressed: the timeline goes inside the sub-assembly.
	var kid: Button = (holder.get("kids") as Array)[0]
	await _click_at(kid.get_global_rect().get_center())
	await _settle()
	var inside: Instructions.Step = steps.current_step()
	_check("its first nested row pressed: the timeline on the sub-assembly's step 1 of step %d (%s)"
		% [number, "%d/%d" % [inside.number, inside.callout_step] if inside != null else "none"],
		inside != null and inside.number == number and inside.callout_step == 1)
	await _shot("4_inside")
	# The tab away, the timeline on step 40, the tab again: the list on step
	# 40's row, and the rows in sight there drawn first.
	left.call("choose", "Parts")
	await _settle()
	await steps.show_step(40)
	await _settle()
	var again: int = Time.get_ticks_msec()
	left.call("choose", "Steps")
	var seen: Array = [0, 0]
	var lit: Button = null
	var on: bool = false
	# The lit row brought into sight first, then the pictures there.
	for _n: int in 2400:
		await process_frame
		lit = null
		for child: Node in list.find_child("StepsRows", true, false).get_children():
			if (child as Button).button_pressed:
				lit = child as Button
		on = lit != null and list.get_global_rect().grow(1.0).encloses(lit.get_global_rect())
		seen = _in_sight_pictures()
		if on and seen[1] > 0 and seen[0] >= mini(4, seen[1]):
			break
	_check("the tab again on step 40: its row in sight (%s), the rows round it drawn first (%d of %d in sight in %d ms)"
		% [str(lit.get("title")) if lit != null else "none", seen[0], seen[1], Time.get_ticks_msec() - again],
		on and seen[0] >= mini(4, seen[1]))
	await _settle()
	await _shot("5_step_40")


## [pictures drawn of the rows in sight, rows in sight].
func _in_sight_pictures() -> Array:
	var list: ScrollContainer = _list()
	var pictures: Node = list.find_child("StepPictures", true, false)
	var rows: Node = list.find_child("StepsRows", true, false)
	var top: float = list.get_global_rect().position.y
	var bottom: float = list.get_global_rect().end.y
	var drawn: int = 0
	var seen: int = 0
	for child: Node in rows.get_children():
		var row: Control = child as Control
		if not row.visible:
			continue
		var box: Rect2 = row.get_global_rect()
		if box.end.y < top or box.position.y > bottom:
			continue
		seen += 1
		if pictures.call("picture", int(row.get("index"))) != null:
			drawn += 1
	return [drawn, seen]
