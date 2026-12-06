extends SceneTree
## A lift right after a paint or a move on a big model, in frames a person
## cannot see (liftframe). On Orthanc with copies, mirrorwarm took the
## mirrored pass out of the lift's ask after a paint (108 -> 7.6 ms), and
## its walk still drew frames of 51 to 132 ms round the paint, the pick,
## the lift and the putting back. This walks both edits as a person makes
## them, a frame at a time, and says where each frame went.
##
## On Orthanc opened with copies (liftsame's: tower_guard placed twice at the
## top with horn_tip_front_left placed twice inside it), Mirror's weighings
## let go first, as in a fresh session:
## - a paint on a part of the nested copy, a lock in the other copy round
##   it, the nested copy picked, lifted by the builder (lift_selection, which
##   asks the copies) and put back (cancel_carry): no frame from the paint on
##   over 33 ms;
## - the same after a move of a part of the nested copy: a moved copy may lie
##   on its twin mirrored, so the lift's ask tries the mirror.
## Each walk is made twice: once with the builder's own calls, the frames
## timed and checked, the time of every frame over 4 ms split into the call
## itself, each node's _process (in their order, a mark between each two),
## what ran after the nodes (deferred calls, batches written), and each
## handler of a signal the app's scripts declare (its own time, a handler it
## set off taken out); then once with the lift's and the putting back's
## steps made one at a time as the builder makes them, each step timed.
##
##   godot --headless --path . --script src/dev/liftframe_probe.gd

const ORTHANC := "res://models/orthanc.ldr"
const FRAME_BAR_US := 33000
## A frame over this is split into its phases in the log.
const SPLIT_US := 4000
const MARK := "extends Node\nvar t: int = 0\nfunc _process(_d: float) -> void:\n\tt = Time.get_ticks_usec()\n"

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _assemblies: Assemblies

## Handler label -> its own us in the frame being timed.
var _handlers: Dictionary = {}
## Time spent in handlers a handler set off, one entry per handler running.
var _inside: Array = []
## [mark, the label of the node processed just before it]; the first mark
## comes before every node timed.
var _marks: Array = []
var _timed_nodes: Dictionary = {}
## A step's us: label -> us, for the walk made a step at a time.
var _steps: Array = []
## In the walks made a step at a time: Properties' refresh made by
## [method _refresh_split], each of its parts timed into [member _inside_parts],
## and the piece count main's rebuilt handler asks for timed apart.
var _split: bool = false
var _inside_parts: Dictionary = {}
var _inspector: Node = null


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(1500.0).timeout.connect(func() -> void:
		print("liftframe probe: not finished in time")
		quit(1))
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	(_main.get("_store") as ModelStore).keeps = false
	_assemblies = (_main.get("_shell") as Shell).assemblies
	var placed: int = await _open_text(_orthanc_copied())
	await _settle()
	var guard: String = _biggest_copied_top()
	var copies: PackedStringArray = _assemblies.copies_of(guard) if not guard.is_empty() \
		else PackedStringArray()
	var nested: String = _copied_inside(guard)
	if not _check("Orthanc copied opened (%d parts): %s (%d parts) has a copy (%s), %s inside it has one"
			% [placed, guard, _assemblies.ids_under(guard).size(), ", ".join(copies), nested],
			placed > 8000 and not copies.is_empty() and not nested.is_empty()):
		await _end()
		return
	_inspector = _find_inspector(root)
	var wrapped: int = _time_handlers()
	var marked: int = _mark_nodes()
	print("  timing %d handlers of the scripts' signals and %d nodes' _process" % [wrapped, marked])
	print("  the box: %s" % _load_words())
	for edit: String in ["paint", "move"]:
		print("\n== %s then lift, as a person makes them, a frame at a time (cold: Mirror's weighings let go)" % edit)
		await _walk(edit, nested, copies[0], false)
		print("\n== %s then lift, the lift and the putting back a step at a time (cold)" % edit)
		await _walk(edit, nested, copies[0], true)
		print("\n== %s then lift, as a person makes them, a frame at a time (warm: the shapes weighed before)" % edit)
		await _walk(edit, nested, copies[0], false, false)
	print("\n== pick then paint then pick, as a person makes them, a frame at a time")
	await _walk("pick paint pick", nested, copies[0], false, false)
	print("\n== pick then paint then pick, a step at a time")
	await _walk("pick paint pick", nested, copies[0], true, false)
	print("  the box: %s" % _load_words())
	await _end()


func _find_inspector(node: Node) -> Node:
	var script: Script = node.get_script()
	if script != null and script.resource_path.ends_with("/inspector.gd") and node.get("compact") == false:
		return node
	for child: Node in node.get_children():
		var found: Node = _find_inspector(child)
		if found != null:
			return found
	return null


func _end() -> void:
	_builder.unlock_all()
	print("\nliftframe probe: %s" % ("all checks passed" if _failures == 0
		else "%d checks failed" % _failures))
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


# -- the walk ---------------------------------------------------------------------


## [param edit] ("paint" or "move") made on a part of [param nested], a part
## of [param twin] locked, then [param nested]'s parts picked, lifted and put
## back, a frame each, Mirror's weighings let go first. With [param steps],
## the lift and the putting back made a step at a time ([method _lift_steps],
## [method _back_steps]); else by the builder's own calls, every frame from
## the edit on held under FRAME_BAR_US.
func _walk(edit: String, nested: String, twin: String, steps: bool, cold: bool = true) -> void:
	_builder.unlock_all()
	_builder.clear_selection()
	await _frames(2)
	if cold:
		Mirror.forget()
	_split = steps
	var ids: Array = Array(_assemblies.ids_under(nested))
	var brick: BrickWorld.Brick = _world.get_brick(int(ids[ids.size() / 2]))
	var held: int = _a_part_not_in(twin, nested)
	var acts: Dictionary = {2: edit, 8: "lock", 12: "pick", 14: "lift", 18: "put back"}
	if edit == "pick paint pick":
		# A part picked and painted, then another part picked, then the
		# sub-assembly: the pick after a paint finds the model changed.
		acts = {2: "pick one", 6: "paint", 10: "pick other", 14: "pick", 18: "pick none"}
	var other: BrickWorld.Brick = _world.get_brick(held)
	var frames: Array = []
	var ran: Array = []
	var queued: Array = []
	var lifted: int = 0
	var ask: Dictionary = {}
	var weighed: int = 0
	var last: int = Time.get_ticks_usec()
	var sched: PackedInt64Array = _sched()
	for step: int in 24:
		_handlers = {}
		_steps = []
		_inside_parts = {}
		var work_was: Dictionary = _work_marks()
		var rebuilt_was: float = _world.rebuilt_ms
		var act_began: int = Time.get_ticks_usec()
		_inside.append(0)
		match str(acts.get(step, "")):
			"pick one":
				_builder.clear_selection()
				_builder.selection[brick.id] = true
				_builder.selection_changed.emit(_builder.selection.size())
			"pick other":
				_builder.clear_selection()
				_builder.selection[other.id] = true
				_builder.selection_changed.emit(_builder.selection.size())
			"pick none":
				_builder.clear_selection()
			"paint":
				_builder.paint_brick(brick.id, 4 if brick.color_code != 4 else 1)
			"move":
				var to: Transform3D = brick.transform
				to.origin += Vector3(0.0, 6.0 * BrickLattice.STUD, 0.0)
				_builder.move_bricks({brick.id: to})
			"lock":
				_builder.locked[held] = true
			"pick":
				_builder.clear_selection()
				for brick_id: Variant in ids:
					_builder.selection[int(brick_id)] = true
				_builder.selection_changed.emit(_builder.selection.size())
			"lift":
				var shapes: int = Mirror._found.size()
				lifted = _lift_steps() if steps else _builder.lift_selection()
				ask = _assemblies.ask_read.duplicate()
				weighed = Mirror._found.size() - shapes
			"put back":
				if steps:
					_back_steps()
				else:
					_builder.cancel_carry()
				_builder.clear_selection()
		var act_ended: int = Time.get_ticks_usec()
		var act_inside: int = int(_inside.pop_back())
		await process_frame
		var now: int = Time.get_ticks_usec()
		var took: int = now - last
		var sched_now: PackedInt64Array = _sched()
		var cpu_us: int = (sched_now[0] - sched[0]) / 1000
		var queue_us: int = (sched_now[1] - sched[1]) / 1000
		frames.append(took)
		ran.append(cpu_us)
		queued.append(queue_us)
		if acts.has(step) and (took > SPLIT_US or steps):
			print("  CPU frame %d (%s): %.1f ms, the main thread on a CPU %.1f, waiting for one %.1f, neither %.1f"
				% [step, acts[step], took / 1000.0, cpu_us / 1000.0, queue_us / 1000.0,
				(took - cpu_us - queue_us) / 1000.0])
			_say_frame(step, str(acts[step]), took, act_ended - act_began, act_inside,
				act_ended, now, _world.rebuilt_ms - rebuilt_was,
				ask if str(acts[step]) == "lift" else {}, weighed)
			print("    redone: %s" % _work_words(work_was, _work_marks()))
		last = Time.get_ticks_usec()
		sched = _sched()
	var most: int = 0
	var at: int = 0
	for n: int in range(2, frames.size()):
		if int(frames[n]) > most:
			most = int(frames[n])
			at = n
	var said := PackedStringArray()
	var said_cpu := PackedStringArray()
	var said_queue := PackedStringArray()
	for n: int in frames.size():
		said.append("%.1f" % (int(frames[n]) / 1000.0))
		said_cpu.append("%.1f" % (int(ran[n]) / 1000.0))
		said_queue.append("%.1f" % (int(queued[n]) / 1000.0))
	print("  frames ms (%s at 2, lock at 8, pick at 12, lift at 14, put back at 18): %s"
		% [edit, " ".join(said)])
	print("  of them on a CPU: %s" % " ".join(said_cpu))
	print("  of them waiting for a CPU: %s" % " ".join(said_queue))
	var words: String = "%s%s of %s (%d parts, %d lifted, a lock in %s)%s: longest frame %.1f ms (frame %d, %s), bar %d; the lift's ask %.1f ms, %d shapes weighed" \
		% [edit, "" if edit.begins_with("pick") else " then lift", nested, ids.size(), lifted,
		twin, "" if cold else ", warm", most / 1000.0, at, acts.get(at, "between"),
		FRAME_BAR_US / 1000, int(ask.get("us", 0)) / 1000.0, weighed]
	if steps:
		print("  LIFTFRAME measure: " + words)
	else:
		_check(words, most < FRAME_BAR_US and (lifted > 0 or edit.begins_with("pick")))
	_split = false
	_builder.unlock_all()
	_builder.clear_selection()
	_builder.undo()
	await _frames(6)


## What the frame's work redid, read before and after it: parts walked by
## Assemblies' passes over the whole model, its index and paths made again,
## the size, the piece count and the outliner's tree counted again, the
## tree's paths written, and the world's revisions.
func _work_marks() -> Dictionary:
	return {"walked": _assemblies._model_walked, "index": _assemblies._indexed_as.duplicate(),
		"paths": _assemblies._paths_as.duplicate(), "size": ModelSize._key.duplicate(),
		"count": Inventory._model_counted_at.duplicate(), "written": BrickWorld.paths_written,
		"revision": _world.revision, "model_revision": _world.model_revision,
		"shapes": Mirror._found.size()}


static func _work_words(was: Dictionary, now: Dictionary) -> String:
	var said := PackedStringArray()
	said.append("walked %d parts" % (int(now["walked"]) - int(was["walked"])))
	for key: String in ["index", "paths", "size", "count"]:
		if now[key] != was[key]:
			said.append("%s made again" % key)
	said.append("paths written +%d" % (int(now["written"]) - int(was["written"])))
	said.append("revision +%d" % (int(now["revision"]) - int(was["revision"])))
	said.append("model_revision +%d" % (int(now["model_revision"]) - int(was["model_revision"])))
	if int(now["shapes"]) != int(was["shapes"]):
		said.append("%d shapes weighed" % (int(now["shapes"]) - int(was["shapes"])))
	return ", ".join(said)


## The frame of [param act] at [param step], [param took] us in all, split:
## the act's call ([param call_us], of it [param inside_us] in handlers), the
## nodes' _process by the marks, what ran after them to [param now], the
## batches written, the handlers, the lift's ask and its steps.
func _say_frame(step: int, act: String, took: int, call_us: int, inside_us: int,
		call_ended: int, now: int, rebuilt: float, ask: Dictionary, weighed: int) -> void:
	var nodes: Array = []
	var first: int = int((_marks[0][0] as Node).get("t"))
	var before: int = first - call_ended
	var prev: int = first
	for n: int in range(1, _marks.size()):
		var t: int = int((_marks[n][0] as Node).get("t"))
		if t > 0 and prev > 0:
			nodes.append([t - prev, str(_marks[n][1])])
		prev = t
	var last_mark: int = prev
	var processed: int = last_mark - first
	nodes.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var top := PackedStringArray()
	for each: Array in nodes.slice(0, 6):
		if int(each[0]) >= 200:
			top.append("%s %.1f" % [each[1], int(each[0]) / 1000.0])
	var handlers: Array = []
	for label: String in _handlers:
		handlers.append([int(_handlers[label]), label])
	handlers.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var named := PackedStringArray()
	var handled: int = 0
	for each: Array in handlers:
		handled += int(each[0])
		if named.size() < 8 and int(each[0]) >= 200:
			named.append("%s %.1f" % [each[1], int(each[0]) / 1000.0])
	print("  PHASES frame %d (%s) %.1f ms: call %.1f (handlers in it %.1f), before the nodes %.1f, nodes %.1f, after the nodes %.1f (batches written %.1f); every handler %.1f"
		% [step, act, took / 1000.0, call_us / 1000.0, inside_us / 1000.0, before / 1000.0,
		processed / 1000.0, (now - last_mark) / 1000.0, rebuilt, handled / 1000.0])
	if not top.is_empty():
		print("    nodes: %s" % ", ".join(top))
	if not named.is_empty():
		print("    handlers: %s" % ", ".join(named))
	if not _inside_parts.is_empty():
		var parts := PackedStringArray()
		for label: String in _inside_parts:
			if int(_inside_parts[label]) >= 100:
				parts.append("%s %.1f" % [label, int(_inside_parts[label]) / 1000.0])
		print("    inside: %s" % ", ".join(parts))
	if not ask.is_empty():
		print("    the ask: %.1f ms, %d shapes weighed first; %s" % [int(ask.get("us", 0)) / 1000.0,
			weighed, _ask_words(ask)])
	if not _steps.is_empty():
		var parts := PackedStringArray()
		for each: Array in _steps:
			parts.append("%s %.1f" % [each[0], int(each[1]) / 1000.0])
		print("    steps: %s" % ", ".join(parts))


static func _ask_words(ask: Dictionary) -> String:
	var parts := PackedStringArray()
	for key: String in ask:
		if key.ends_with("_us") and int(ask[key]) >= 100:
			parts.append("%s %.1f" % [key.trim_suffix("_us"), int(ask[key]) / 1000.0])
	return ", ".join(parts)


## Builder.lift_selection a step at a time, each step timed into _steps.
## The parts lifted.
func _lift_steps() -> int:
	var t: int = Time.get_ticks_usec()
	var alive: PackedInt64Array = _builder._moving_selection()
	t = _step("selection read", t)
	if alive.is_empty():
		return 0
	if _world.motions != null and not _world.motions.locks.is_empty():
		var lifted: Dictionary = {}
		for brick_id: int in alive:
			lifted[brick_id] = true
		_world.motions.lock_split(lifted, _world, _builder)
		t = _step("joint locks", t)
	var refused: bool = _builder._twin_locked(Array(alive))
	t = _step("the ask of the copies", t)
	if refused:
		return 0
	_builder.put_hand_back()
	t = _step("hand let go", t)
	var parts: Array = Carry.gather(_world, _builder.library, Array(alive), true)
	t = _step("gathered", t)
	_builder.carry_grip = null
	_builder._grip_chosen = false
	var held: Array = []
	for item: Dictionary in parts:
		held.append(int(item["brick"]))
	_builder._take_into_hand(held)
	t = _step("into hand", t)
	_builder.clear_selection()
	t = _step("selection let go", t)
	_builder.carrying.library = _builder.library
	_builder.carrying.hold(parts, true)
	t = _step("ghost made", t)
	return parts.size()


## Builder.cancel_carry a step at a time, each step timed into _steps.
func _back_steps() -> void:
	var t: int = Time.get_ticks_usec()
	var back: Array = _builder._put_hand_back() \
		if _builder.carrying.lifted and _builder.holds_lift() else []
	t = _step("put back where they stood", t)
	_builder.carrying.drop()
	_builder.carry_grip = null
	t = _step("ghost let go", t)
	if not back.is_empty():
		_builder.selection.clear()
		for brick_id: int in back:
			_builder.selection[brick_id] = true
		_builder.selection_changed.emit(_builder.selection.size())
	t = _step("picked again", t)


func _step(label: String, since: int) -> int:
	var now: int = Time.get_ticks_usec()
	_steps.append([label, now - since])
	return Time.get_ticks_usec()


# -- the timers -------------------------------------------------------------------


## Every connection to a signal the app's scripts declare, on every node
## under the main scene and on the shell's, the builder's and the world's
## own objects, made through a timer: the same handlers in the same order
## with the same flags. How many.
func _time_handlers() -> int:
	var objects: Array = []
	var nodes: Array = []
	_nodes_under(root, nodes)
	for node: Node in nodes:
		objects.append([node, _node_label(node)])
	var shell: Object = _main.get("_shell")
	for named: Array in [[_assemblies, "assemblies"], [_main.get("_store"), "store"],
			[_builder.carrying, "carry"], [_builder.lattice, "lattice"],
			[_world.motions, "motions"], [shell, "shell"]]:
		if named[0] != null and not named[0] is Node:
			objects.append(named)
	var count: int = 0
	for named: Array in objects:
		count += _time_signals(named[0], named[1])
	return count


func _time_signals(object: Object, label: String) -> int:
	var script: Script = object.get_script()
	if script == null or not script.resource_path.begins_with("res://src/") \
			or script.resource_path.begins_with("res://src/dev/"):
		return 0
	var count: int = 0
	var seen: Dictionary = {}
	for signal_info: Dictionary in script.get_script_signal_list():
		var name: StringName = signal_info["name"]
		if seen.has(name):
			continue
		seen[name] = true
		var arity: int = (signal_info["args"] as Array).size()
		var connections: Array = object.get_signal_connection_list(name)
		for connection: Dictionary in connections:
			object.disconnect(name, connection["callable"])
		for n: int in connections.size():
			var target: Callable = connections[n]["callable"]
			var flags: int = int(connections[n]["flags"])
			var said: String = "%s.%s>%s" % [label, name, _callable_label(target, n)]
			object.connect(name, _timer(target, said, arity), flags)
			count += 1
	return count


func _timer(target: Callable, label: String, arity: int) -> Callable:
	match arity:
		0:
			return func() -> void: _timed(target, label, [])
		1:
			return func(a: Variant) -> void: _timed(target, label, [a])
		2:
			return func(a: Variant, b: Variant) -> void: _timed(target, label, [a, b])
		3:
			return func(a: Variant, b: Variant, c: Variant) -> void: _timed(target, label, [a, b, c])
	return func(a: Variant, b: Variant, c: Variant, d: Variant) -> void:
		_timed(target, label, [a, b, c, d])


func _timed(target: Callable, label: String, args: Array) -> void:
	_inside.append(0)
	var began: int = Time.get_ticks_usec()
	if _split and _inspector != null and target.get_object() == _inspector \
			and (label.contains(".selection_changed>") or label.contains(".rebuilt>")):
		_refresh_split(_inspector)
	elif _split and label.ends_with("main._on_rebuilt"):
		# The piece count it asks for, timed apart, then the rest of it.
		var t: int = Time.get_ticks_usec()
		_piece_count()
		_part("main: piece count", t)
		if target.is_valid():
			target.callv(args)
	elif target.is_valid():
		target.callv(args)
	var took: int = Time.get_ticks_usec() - began
	var inner: int = int(_inside.pop_back())
	_handlers[label] = int(_handlers.get(label, 0)) + took - inner
	if not _inside.is_empty():
		_inside[_inside.size() - 1] = int(_inside[_inside.size() - 1]) + took


## Inventory.pieces_of_model as main asks it, its key read from what the build
## has: the undo history's depth before liftframe2, so the probe runs on
## either side of it.
func _piece_count() -> int:
	var store: ModelStore = _main.get("_store")
	var args: Array = [_world, _builder.library, store.scenery]
	for method: Dictionary in (Inventory as Script).get_script_method_list():
		if str(method["name"]) == "pieces_of_model" and (method["args"] as Array).size() == 4:
			args.append(_builder.history_depth())
	return int((Inventory as Script).callv("pieces_of_model", args))


## [param label]'s us since [param since] added to the frame's split parts;
## the time now.
func _part(label: String, since: int) -> int:
	var now: int = Time.get_ticks_usec()
	_inside_parts[label] = int(_inside_parts.get(label, 0)) + now - since
	return now


## Inspector._refresh as it is made, each part of it timed into
## [member _inside_parts] (the walks made a step at a time).
func _refresh_split(inspector: Node) -> void:
	var t: int = Time.get_ticks_usec()
	var shell: Shell = inspector.get("shell")
	if shell == null or inspector.get("_body") == null or inspector.get("put_away"):
		return
	var ids: Array = shell.builder.selection.keys()
	var bricks: Array[BrickWorld.Brick] = []
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = shell.world.get_brick(brick_id)
		if brick != null:
			bricks.append(brick)
	(inspector.get("_count") as Label).text = "nothing selected" if bricks.is_empty() else (
		"1 part" if bricks.size() == 1 else "%d parts" % bricks.size())
	t = _part("inspector: count", t)
	if bricks.is_empty() != bool(inspector.get("_idle")):
		var idle: bool = bricks.is_empty()
		inspector.set("_idle", idle)
		var open: bool = inspector.get("_open")
		(inspector.get("_scroll") as Control).visible = open and not idle
		(inspector.get("floor_picker") as Control).visible = open and idle
		t = _part("inspector: idle shown", t)
		if idle:
			inspector.call("_show_floor")
			t = _part("inspector: floor", t)
		inspector.emit_signal("idled", idle)
		t = _part("inspector: idled", t)
	inspector.call("_show_credit")
	t = _part("inspector: credit", t)
	inspector.call("_show_size")
	t = _part("inspector: size", t)
	if not inspector.get("_open"):
		return
	var assembly: String = ""
	if shell.assemblies != null and not bricks.is_empty():
		assembly = shell.assemblies.selected_assembly()
		t = _part("inspector: selected_assembly", t)
	var state: String = inspector.call("_state_of", bricks)
	t = _part("inspector: state", t)
	if state == str(inspector.get("_shown")):
		return
	inspector.set("_shown", state)
	inspector.call("_stop_joining")
	assembly = shell.assemblies.selected_assembly() \
		if shell.assemblies != null and not bricks.is_empty() else ""
	inspector.call("_buttons_for", not assembly.is_empty())
	t = _part("inspector: buttons", t)
	if bricks.is_empty():
		inspector.call("_show_nothing")
		t = _part("inspector: show nothing", t)
	elif not assembly.is_empty():
		inspector.call("_show_many", bricks)
		t = _part("inspector: show many", t)
		inspector.call("_show_assembly", assembly, bricks.size())
		t = _part("inspector: show assembly", t)
	elif bricks.size() == 1:
		inspector.call("_show_one", bricks[0])
		t = _part("inspector: show one", t)
	else:
		inspector.call("_show_many", bricks)
		t = _part("inspector: show many", t)


static func _callable_label(target: Callable, n: int) -> String:
	var object: Object = target.get_object()
	var where: String = "?"
	if object != null and object.get_script() != null:
		where = (object.get_script() as Script).resource_path.get_file().get_basename()
	elif object != null:
		where = object.get_class()
	var method: String = str(target.get_method())
	if method.is_empty() or method.begins_with("<"):
		method = "lambda%d" % n
	return "%s.%s" % [where, method]


## A mark after each node that runs _process, in the order they run (their
## priority, then the tree's), each node given a priority of its own in
## that order: how many nodes.
func _mark_nodes() -> int:
	var nodes: Array = []
	_nodes_under(root, nodes)
	var processing: Array = []
	for n: int in nodes.size():
		var node: Node = nodes[n]
		if node.is_processing():
			processing.append([node.process_priority, n, node])
	processing.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1])))
	var script := GDScript.new()
	script.source_code = MARK
	script.reload()
	var first: Node = script.new()
	first.name = "LiftframeMark0"
	first.process_priority = -2000000000
	root.add_child(first)
	_marks = [[first, ""]]
	for n: int in processing.size():
		var node: Node = processing[n][2]
		node.process_priority = -1999999000 + 2 * n
		var mark: Node = script.new()
		mark.name = "LiftframeMark%d" % (n + 1)
		mark.process_priority = -1999999000 + 2 * n + 1
		root.add_child(mark)
		_marks.append([mark, _node_label(node)])
		_timed_nodes[node] = true
	return processing.size()


func _nodes_under(node: Node, into: Array) -> void:
	into.append(node)
	for child: Node in node.get_children():
		if not str(child.name).begins_with("LiftframeMark"):
			_nodes_under(child, into)


static func _node_label(node: Node) -> String:
	var script: Script = node.get_script()
	var file: String = script.resource_path.get_file().get_basename() if script != null \
		else node.get_class()
	return "%s(%s)" % [file, node.name] if str(node.name) != file else file


static func _load_words() -> String:
	var file: FileAccess = FileAccess.open("/proc/loadavg", FileAccess.READ)
	var line: String = file.get_line() if file != null else "?"
	return "load %s of %d cores" % [line.get_slice(" ", 0), OS.get_processor_count()]


## The main thread's time on a CPU and waiting in the run queue for one, ns,
## so far (Linux's schedstat): a frame's time on a CPU is the app's work,
## its wait for one the box's load.
static func _sched() -> PackedInt64Array:
	var file: FileAccess = FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if file == null:
		return PackedInt64Array([0, 0])
	var words: PackedStringArray = file.get_line().split(" ", false)
	if words.size() < 2:
		return PackedInt64Array([0, 0])
	return PackedInt64Array([int(words[0]), int(words[1])])


# -- the model --------------------------------------------------------------------


func _a_part_not_in(path: String, other: String) -> int:
	for brick_id: int in _assemblies.ids_under(path):
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		if brick != null and not Assemblies.path_of(brick).begins_with(other):
			return brick_id
	return int(_assemblies.ids_under(path)[0])


## The model's copied paths at the top with the most parts.
func _biggest_copied_top() -> String:
	var best: String = ""
	var size: int = 0
	for path: String in _assemblies.paths():
		if path.contains("/") or _assemblies.copies_of(path).is_empty():
			continue
		var here: int = _assemblies.ids_under(path).size()
		if here > size:
			best = path
			size = here
	return best


## A copied path inside [param path].
func _copied_inside(path: String) -> String:
	if path.is_empty():
		return ""
	for other: String in _assemblies.paths():
		if Assemblies.parent_of(other) == path and not _assemblies.copies_of(other).is_empty():
			return other
	return ""


func _settle() -> void:
	for _n: int in 600:
		await process_frame
		if _assemblies.frames_current():
			break
	await _frames(10)


## [param text] opened as the bar opens a file; the parts placed.
func _open_text(text: String) -> int:
	_main.call("clear_model")
	await _frames(4)
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress(text, "model")
	bar.opened.emit(int(opened.get("placed", 0)))
	return int(opened.get("placed", 0))


## Orthanc with copies made in its file, as liftsame_probe makes it:
## horn_tip_back_left and grey_wizard placed twice at the top, tower_guard
## twice with horn_tip_front_left placed twice inside it.
func _orthanc_copied() -> String:
	var lines: PackedStringArray = FileAccess.get_file_as_string(ORTHANC).split("\n")
	var out := PackedStringArray()
	var file: String = ""
	for line: String in lines:
		var bare: String = line.strip_edges()
		if bare.to_lower().begins_with("0 file "):
			file = bare.substr(7).strip_edges().to_lower()
		out.append(line.trim_suffix("\r"))
		if not bare.begins_with("1 "):
			continue
		var name: String = bare.get_slice(" ", bare.get_slice_count(" ") - 1).to_lower()
		if file == "orthanc.ldr" and name in ["horn_tip_back_left.ldr", "grey_wizard.ldr",
				"tower_guard.ldr"]:
			var words: PackedStringArray = bare.split(" ", false)
			words[2] = str(float(words[2]) + 640.0)
			out.append(" ".join(words))
		elif file == "tower_guard.ldr" and out.size() > 0 and not out.has("0 liftsame"):
			out.append("0 liftsame")
			out.append("1 16 0 -400 0 1 0 0 0 1 0 0 0 1 horn_tip_front_left.ldr")
			out.append("1 16 200 -400 0 1 0 0 0 1 0 0 0 1 horn_tip_front_left.ldr")
	return "\n".join(out)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
