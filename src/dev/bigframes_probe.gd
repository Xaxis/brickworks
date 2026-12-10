## Select all on a big model, traced piece by piece (bigframes, APP_UX13
## unit 9): the frame Ctrl-A takes, and what each part of it costs.
##
##   godot --headless --path . --script src/dev/bigframes_probe.gd -- [PATH ...]
##
## Headless, so nothing is drawn and what is timed is the app's own code.
## Each PATH (Orthanc and 75969-1 when none is given) is opened as File,
## Open opens a file, then selected whole by Ctrl-A, as a person presses
## it, ROUNDS times: the frame that selected (the press's worst), and every
## handler of the selection's signal timed on its own. Then each piece the
## selection's change runs is timed by itself, the whole model selected:
## finding the parts, the outline's two halves (which batches, and the
## mask's instances), the bin's note, the properties, the outliner, the
## step row, the sub-assembly question. Says each as a median of ROUNDS.
##
## Checks: Ctrl-A selects every part on show; the outline goes round them
## (its mask holds something); and nothing it does takes a part off,
## moves one or leaves one hidden that was not.
##
## The drag (bigdrag, beatall's #2): then a section of SECTION parts, the
## ones standing nearest the model's highest part, is selected, pressed on
## with the Select tool and dragged across the model a move a frame, as a
## person drags it, through Main's own input handler, and let go. Every
## frame of the drag is timed as the main thread's own (its waits for a CPU
## left out) and split by handler: the move's input (Main's handler: the
## aim, the room test, the ghost), each node's processing, Main's process,
## the deferred calls and timers after them, the drawing (headless: the
## server's own bookkeeping), each lap the app names (FrameLaps) and each
## handler of the selection's signal. Checks: the drag carries the section
## and lets it go as one step that undoes to the model as it was; and, with
## --drag-bars, the median drag frame within DRAG_BARS (Orthanc 8 ms, the
## corner shop 4: AHEAD.md's bar, on any box a headless frame's own work).
##
##   godot --headless --path . --script src/dev/bigframes_probe.gd -- --drag-only --drag-bars \
##     res://models/orthanc.ldr res://models/corner_shop.ldr
##
## --drag-only: the drag alone, no Ctrl-A. --no-drag: Ctrl-A alone, as before.
## --moves=N: the drag's moves (DRAG_MOVES). --catch: one move's frame held
## 1.1 s, so `godot -d --profiling` prints that frame's functions.
extends SceneTree

const ROUNDS := 5
const DEFAULT_PATHS := ["res://models/orthanc.ldr", "res://vendor/omr/files/75969-1.mpd"]
## The parts of the section dragged, and the moves of its drag.
const SECTION := 50
const DRAG_MOVES := 60
## The median drag frame's own work, ms, by the model's file name: AHEAD.md's bar.
const DRAG_BARS := {"orthanc": 8.0, "corner_shop": 4.0}

var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _verbs: EditVerbs
var _shell: Shell
var _failures: int = 0
var _spent: Dictionary = {}
var _selecting: bool = true
var _dragging: bool = true
var _drag_bars: bool = false
var _catch: bool = false
var _moves: int = DRAG_MOVES
var _own_clock: bool = false


func _initialize() -> void:
	_run()


func _run() -> void:
	var paths: PackedStringArray = PackedStringArray()
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--drag-only":
			_selecting = false
		elif argument == "--no-drag":
			_dragging = false
		elif argument == "--drag-bars":
			_drag_bars = true
		elif argument == "--catch":
			_catch = true
		elif argument.begins_with("--moves="):
			_moves = maxi(8, int(argument.trim_prefix("--moves=")))
		elif not argument.begins_with("--"):
			paths.append(argument)
	if paths.is_empty():
		paths = PackedStringArray(DEFAULT_PATHS)
	_own_clock = FileAccess.file_exists("/proc/thread-self/schedstat")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_verbs = _main.get("_verbs")
	_shell = _main.get("_shell")
	_wrap(_builder, "selection_changed")
	if _dragging:
		_add_stamps()
	for path: String in paths:
		await _one(path)
	print("bigframes: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _one(path: String) -> void:
	_main.call("clear_model")
	await _frames(10)
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		_check(false, "%s: read" % path.get_file())
		return
	var result: Dictionary = _store.open_text(text, path.get_file().get_basename())
	(_main.get("_bar") as ModelBar).opened.emit(int(result["placed"]))
	await _quiet()
	var every: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and not brick.hidden:
			every[brick.id] = true
	var name: String = path.get_file()
	print("bigframes: %s, %d parts (load %s)" % [name, every.size(), _load()])
	if _dragging:
		await _drag(name)
	if _selecting:
		await _select_all(name, every)


func _select_all(name: String, every: Dictionary) -> void:
	var before: String = _world_state()

	# Ctrl-A as a person presses it: the frames from the press until it has
	# selected, the worst of them, and each handler of the selection's signal.
	var worst: Array = []
	var handlers: Dictionary = {}
	for round: int in ROUNDS:
		_builder.clear_selection()
		await _quiet()
		_spent.clear()
		var frames: Array = []
		var last: int = Time.get_ticks_usec()
		_key(KEY_A, true)
		var after: int = 0
		while frames.size() < 600 and after < 3:
			await process_frame
			var now: int = Time.get_ticks_usec()
			frames.append((now - last) / 1000.0)
			last = now
			if _builder.selection.size() >= every.size():
				after += 1
		worst.append(frames.max())
		for key: String in _spent:
			if not handlers.has(key):
				handlers[key] = []
			(handlers[key] as Array).append(_spent[key] / 1000.0)
	_check(_builder.selection.size() == every.size(), "%s: Ctrl-A selected %d of the %d parts on show"
		% [name, _builder.selection.size(), every.size()])
	print("    the press's worst frame: %s" % _said(worst))
	var keys: Array = handlers.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return _median(handlers[a]) > _median(handlers[b]))
	for key: String in keys:
		print("      %8.1f ms  %s" % [_median(handlers[key]), key])

	# Each piece alone, with the whole model selected.
	var all: Dictionary = _builder.selection.duplicate()
	var outline: SelectionOutline = _main.get("_outline")
	var pieces: Array = [
		["SelectBy.inverse (the parts found)", func() -> void:
			Later.script(&"SelectBy").inverse(_world, {}, _store.scenery)],
		["select_found's loop (no signal)", func() -> void:
			var picked: Dictionary = {}
			for brick_id: int in _builder.shown_only(PackedInt64Array(all.keys())):
				if not _builder.lattice.unseen.has(brick_id) and not _builder.is_locked(brick_id):
					picked[brick_id] = true],
		["world.drawn_as (the outline's batches)", func() -> void: _world.drawn_as(all)],
		["outline, from nothing to all", func() -> void:
			outline.show_selection({})
			outline.show_selection(all)],
		["outline, all again", func() -> void: outline.show_selection(all)],
		["Main._tell_bin_selection", func() -> void: _main.call("_tell_bin_selection")],
		["Assemblies.selected_assembly", func() -> void: _verbs.assemblies.selected_assembly()],
		["Main._say_selected", func() -> void: _main.call("_say_selected", all.size(), "")],
		["Inspector._refresh (state forgotten)", func() -> void:
			if _shell.inspector != null:
				_shell.inspector.set("_shown", "")
				_shell.inspector.call("_refresh", true)],
		["Outliner._mark_selected", func() -> void:
			if _shell.outliner != null:
				_shell.outliner.call("_mark_selected")],
		["StepsBar._mark", func() -> void:
			var steps: StepsBar = _main.get("_steps")
			if steps != null:
				steps.call("_mark")],
	]
	for piece: Array in pieces:
		var times: Array = []
		for _round: int in ROUNDS:
			var t0: int = Time.get_ticks_usec()
			(piece[1] as Callable).call()
			times.append((Time.get_ticks_usec() - t0) / 1000.0)
			await process_frame
		print("    %-42s %s" % [piece[0], _said(times)])
	# The facts every panel reads (SelectionFacts), each part of them from
	# fresh: the walk, then the corner, the measure and the shared path.
	var split: Dictionary = {"walk": [], "corner": [], "size": [], "shared": []}
	var facts: SelectionFacts = null
	for _round: int in ROUNDS:
		_builder.selection_revision += 1
		var t0: int = Time.get_ticks_usec()
		facts = SelectionFacts.of(_builder, _world, _store.library)
		var t1: int = Time.get_ticks_usec()
		facts.corner_box()
		var t2: int = Time.get_ticks_usec()
		facts.size()
		var t3: int = Time.get_ticks_usec()
		facts.shared_path()
		var t4: int = Time.get_ticks_usec()
		(split["walk"] as Array).append((t1 - t0) / 1000.0)
		(split["corner"] as Array).append((t2 - t1) / 1000.0)
		(split["size"] as Array).append((t3 - t2) / 1000.0)
		(split["shared"] as Array).append((t4 - t3) / 1000.0)
		await process_frame
	for key: String in split:
		print("    %-42s %s" % ["SelectionFacts: " + key, _said(split[key])])
	print("    the corner's box %s, the measure's %s" % [facts.corner_box(), facts.size().box])
	_check(outline.visible, "%s: the outline goes round the selection" % name)
	_builder.clear_selection()
	await _quiet()
	_check(_world_state() == before, "%s: selecting changed no part" % name)


# -- the drag (bigdrag) ------------------------------------------------------


## The frame being timed: its stamps by name (own-clock usec), its tag.
var _frame: Dictionary = {}
## The frames closed while timing, each with its laps and signals.
var _timed: Array = []
var _timing: bool = false
## What the frames now timed are of: "press", "lift", "move", "let go".
var _tag: String = ""


class Stamp extends Node:
	var seen: Callable

	func _process(_delta: float) -> void:
		seen.call()


## The first and the last node to process (every node's processing between
## them), the frame's start, and its drawing where the server draws.
func _add_stamps() -> void:
	for first: bool in [true, false]:
		var stamp := Stamp.new()
		stamp.name = "BigframesFirst" if first else "BigframesLast"
		stamp.process_priority = -2000000 if first else 2000000
		var key: String = "first" if first else "last"
		stamp.seen = func() -> void: _stamp(key)
		root.add_child(stamp)
	process_frame.connect(_frame_begins)
	RenderingServer.frame_pre_draw.connect(func() -> void: _stamp("pre"))
	# Laps as the web keeps them, taken here each frame (Main takes them
	# only on the web).
	FrameLaps.on = true


func _stamp(key: String) -> void:
	if _timing:
		_frame[key] = _clock()


## A frame begins: the one before it closed, with the laps the app named in
## it and the selection's handlers' time. Its own work ends where a timer
## made now fires, after every node's processing, the deferred calls and
## the older timers; what follows until the next frame is the engine's own
## (drawing, which headless is nothing, and its sleep between frames).
func _frame_begins() -> void:
	var laps: Dictionary = FrameLaps.take()
	if not _timing:
		return
	var now: int = _clock()
	if _frame.has("begin"):
		_frame["next"] = now
		_frame["laps"] = laps
		_frame["signals"] = _spent.duplicate()
		_timed.append(_frame)
	_spent.clear()
	_frame = {"begin": now, "tag": _tag}
	create_timer(0.0).timeout.connect(func() -> void: _stamp("end"))


## [param event] given to the window at the start of the next frame, where
## the engine gives a person's, and its handling timed: a move a frame.
## Through Input, so the button is held there too: Main lets go of a press
## the system says is not down (_process_main's watchdog).
func _feed(event: InputEvent) -> void:
	await process_frame
	var t0: int = _clock()
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	if _timing:
		_frame["input"] = _clock() - t0


## With --catch, the frame under way held 1.1 s, after its input and before
## its nodes, so the local debugger's profiler (godot -d --profiling, which
## prints one frame a second) prints this one; marked [param name] in the log.
## Its frame is left out of the times.
func _hold(name: String) -> void:
	if not _catch:
		return
	print("BIGFRAMES CATCH %s" % name)
	_frame["held"] = true
	OS.delay_msec(1100)


func _button(at: Vector2, down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = _as_event(at)
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	return event


func _motion(at: Vector2, by: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	event.relative = root.get_final_transform().basis_xform(by)
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	return event


## A point of the view as the window's events give it, which the window
## turns back into the view's: headless there is no window, and a point
## given as the view's reached Main 25 times over (825 x 629 at 20640 x 15741).
func _as_event(at: Vector2) -> Vector2:
	return root.get_final_transform() * at


## A section of SECTION parts dragged across the model and let go, every
## frame timed and split by handler (the class note).
func _drag(name: String) -> void:
	var model: String = name.get_basename()
	_verbs.set_mode("select")
	_builder.clear_selection()
	await _quiet()
	var view: Rect2 = (_main.call("model_cover") as Dictionary)["view"]
	# What the pointer finds where, over a grid on the model's view.
	var under: Dictionary = {}   ## brick -> the grid's points on it
	for i: int in 48:
		for j: int in 32:
			var p: Vector2 = view.position + Vector2((i + 0.5) / 48.0 * view.size.x,
				(j + 0.5) / 32.0 * view.size.y)
			var id: int = _verbs.brick_at(p)
			if id != 0 and not _store.scenery.has(id):
				if not under.has(id):
					under[id] = []
				(under[id] as Array).append(p)
	var section: Array = _section(under, SECTION)
	if section.size() < SECTION:
		_check(false, "%s: a section of %d parts to drag (%d found)" % [name, SECTION, section.size()])
		return
	# Pressed where the pointer finds the section's highest part seen.
	var at: Vector2 = (under[section[0]] as Array)[0]
	for brick_id: int in section:
		_builder.selection[brick_id] = true
	_builder.selection_changed.emit(_builder.selection.size())
	await _quiet()
	# The joints read, as a person's press a moment after opening finds them
	# (GrabDrag reads them on a worker once the model stands still): before,
	# a press says "a moment, then drag again" and carries nothing.
	var grab: GrabDrag = _main.get("_grab_drag")
	if grab != null and not grab.is_ready():
		grab.read_soon()
		for _n: int in 3000:
			await process_frame
			if grab.is_ready():
				break
		_check(grab.is_ready(), "%s: the joints read before the press" % name)
		await _quiet()
	var before: String = _world_state()
	var text_before: String = _store.to_text(_store.title).sha256_text()
	var depth: int = _builder.history_depth()
	_timed.clear()
	_timing = true
	# Frames with the section selected and nothing happening: what any frame
	# costs here, beside which a move's is read.
	_tag = "idle"
	await _frames(30)
	_tag = "press"
	await _feed(_button(at, true))
	if int(_main.get("_press_brick")) == 0:
		print("    the press took no part: at %s, over a panel %s, pending %s" % [at,
			_main.call("_over_panel_at", at), _main.get("_pending_left")]
			+ "; pressed at %s, verb '%s', tool %s, ghost %s (carrying %s, figure %s), under it %d, view tool %s"
			% [_main.get("_press_at"), _main.get("_pending_verb"), _verbs.mode, _verbs.shows_ghost(),
			_builder.is_carrying(), _builder.is_holding_figure(), _verbs.brick_at(_main.get("_press_at")),
			_verbs.is_view_tool()])
	_tag = "lift"
	var last: Vector2 = at + Vector2(8.0, 0.0)
	await _feed(_motion(last, Vector2(8.0, 0.0)))
	_hold("lift_" + model)
	var carried: int = _builder.carrying.count() if _builder.is_carrying() else 0
	if carried == 0:
		print("    nothing carried: pressed at %s on %d (the pointer finds %d there), grabbing %s, dragging %s, the tool %s"
			% [at, section[0], _verbs.brick_at(at), _main.get("_grabbing"), _main.get("_dragging_part"),
			_verbs.mode] + "; the press's part now %d, the layer %s, the bar says '%s', locked %s"
			% [_main.get("_press_brick"), _main.get("_layer"), _shell.status.message.text,
			_builder.is_locked(section[0])])
	var last_clear := Vector2(-1, -1)
	var clear: int = 0
	var reread: Dictionary = {}
	_tag = "move"
	for m: int in _moves:
		var path := Vector2(view.size.x * 0.34 * sin(m * 0.11), view.size.y * 0.28 * sin(m * 0.17))
		var p: Vector2 = at.lerp(view.get_center() + path, minf(1.0, (m + 1) / 8.0))
		await _feed(_motion(p, p - last))
		if m == _moves / 2 or m == _moves / 2 + 1:
			_hold("move%d_%s" % [m, model])
		last = p
		if _builder.is_carrying() and _builder.carrying.is_aimed() and _builder.carrying.can_place():
			last_clear = p
			clear += 1
		# What the section in hand set off: the model weighed without it, its
		# joints read ahead (bigdrag: both wait for the let-go).
		if bool(_main.get("_weighing")):
			reread["weighed"] = int(reread.get("weighed", 0)) + 1
		if grab != null and grab.is_reading():
			reread["joints read"] = int(reread.get("joints read", 0)) + 1
	# Let go where it last stood clear, as a person brings it back there.
	var end: Vector2 = last_clear if last_clear.x >= 0.0 else at
	await _feed(_motion(end, end - last))
	# Held still there: the marks round the hand found again (JointMarks waits
	# for the hand to stand while parts carried move).
	var marks: Node = _shell.joint_marks if _shell != null else null
	if marks != null and bool(marks.get("on")):
		var worked: int = int(marks.get("worked"))
		await _frames(4)
		_check(int(marks.get("worked")) > worked, "%s: the marks round the hand found once it stands (%d)"
			% [name, int(marks.get("worked")) - worked])
	_tag = "let go"
	await _feed(_button(end, false))
	await _frames(3)
	_timing = false
	_frame = {}
	await _quiet()
	var landed: bool = _builder.history_depth() != depth
	var moved: bool = _world_state() != before
	# Weighed once put down: the status bar answers for the model as it stands.
	for _n: int in 1200:
		if not bool(_main.get("_weighing")) and int(_main.get("_said_revision")) == _world.revision:
			break
		await process_frame
	var answered: bool = int(_main.get("_said_revision")) == _world.revision
	_check(reread.is_empty(), "%s: nothing weighs the model or reads its joints while the section is in hand (%s)"
		% [name, "none" if reread.is_empty() else ", ".join(reread.keys().map(func(k: String) -> String:
			return "%s in %d move frames" % [k, reread[k]]))])
	_check(answered, "%s: the model weighed once the section is down" % name)
	if landed:
		_builder.undo()
		await _quiet()
	var undone: bool = _world_state() == before and _store.to_text(_store.title).sha256_text() == text_before
	print("    the drag: %d parts chosen, %d carried, %d moves (%d clear), let go %s, undone to the model as it was: %s"
		% [section.size(), carried, _moves, clear, "and put down" if landed and moved else "and not put down",
		undone])
	_check(carried >= SECTION, "%s: the drag carried the section (%d of %d)" % [name, carried, SECTION])
	_check(landed and moved and undone, "%s: let go as one step that undoes to the model as it was" % name)
	for frame: Dictionary in _timed:
		if not ["idle", "move"].has(str(frame["tag"])) and frame.has("end"):
			print("    the %s's frame: %.2f ms" % [frame["tag"], (int(frame["end"]) - int(frame["begin"])) / 1000.0])
	_said_frames(model, "idle", "a frame with nothing happening")
	var stats: Dictionary = _said_frames(model, "move", "a move's frame")
	print("BIGFRAMES DRAG %s median %.2f p95 %.2f worst %.2f" % [model, stats["p50"], stats["p95"],
		stats["most"]])
	if _drag_bars and DRAG_BARS.has(model):
		var bar: float = DRAG_BARS[model]
		_check(stats["p50"] <= bar, "%s: a move's frame takes %.2f ms at the median, of %.0f ms"
			% [model, stats["p50"], bar])


## [param count] parts on show from the highest the pointer finds ([param
## seen]) out, nearest it first: the top of the model, as a person boxes a
## roof or a tower's top to move it, with little or nothing resting on it.
func _section(seen: Dictionary, count: int) -> Array:
	var middles: Dictionary = {}
	var top: int = 0
	var top_y: float = -INF
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id) or brick.hidden or _builder.is_locked(brick.id):
			continue
		var part: Lbm.PartMesh = _store.library.mesh_for(brick.part_id)
		if part == null:
			continue
		var box: AABB = brick.transform * part.bounds
		middles[brick.id] = box.get_center()
		if seen.has(brick.id) and box.end.y > top_y:
			top_y = box.end.y
			top = brick.id
	if top == 0:
		return []
	var from: Vector3 = middles[top]
	var ids: Array = middles.keys()
	ids.sort_custom(func(a: int, b: int) -> bool:
		return (middles[a] as Vector3).distance_squared_to(from) \
			< (middles[b] as Vector3).distance_squared_to(from))
	return ids.slice(0, count)


## The drag's frames tagged [param tag], each the main thread's own time,
## split by handler: median, 95th centile and worst over them, ms. Their
## centiles.
func _said_frames(model: String, tag: String, said: String) -> Dictionary:
	var moves: Array = []
	var parts: Dictionary = {}   ## name -> [ms a frame]
	var engine: Array = []
	for frame: Dictionary in _timed:
		if str(frame["tag"]) != tag or frame.has("held"):
			continue
		if not frame.has("end"):
			print("    a %s frame with no end stamped: left out" % tag)
			continue
		var whole: float = (int(frame["end"]) - int(frame["begin"])) / 1000.0
		moves.append(whole)
		engine.append((int(frame["next"]) - int(frame["end"])) / 1000.0)
		var input_end: int = int(frame["begin"]) + int(frame.get("input", 0))
		var split: Dictionary = {
			"input: the move (Main's handlers: aim, room, ghost)": int(frame.get("input", 0)),
			"the frame's start, before the nodes": int(frame.get("first", input_end)) - input_end,
			"the nodes' processing": int(frame.get("last", 0)) - int(frame.get("first", 0)),
			"deferred calls, timers": int(frame["end"]) - int(frame.get("last", frame["end"])),
		}
		for key: String in split:
			_add_to(parts, key, split[key] / 1000.0)
		for lap: String in (frame["laps"] as Dictionary):
			_add_to(parts, "  lap " + lap, float(frame["laps"][lap]))
		for handler: String in (frame["signals"] as Dictionary):
			_add_to(parts, "  selection_changed: " + handler, int(frame["signals"][handler]) / 1000.0)
	var stats: Dictionary = _centiles(moves)
	if moves.is_empty():
		return stats
	print("    %s, the main thread's own: median %.2f ms, p95 %.2f, worst %.2f (%d frames, load %s)"
		% [said, stats["p50"], stats["p95"], stats["most"], moves.size(), _load()])
	print("      %-58s %8s %8s %8s" % ["by handler, ms a frame", "median", "p95", "worst"])
	var keys: Array = parts.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		return _centiles(_padded(parts[a], moves.size()))["p95"] \
			> _centiles(_padded(parts[b], moves.size()))["p95"])
	for key: String in keys:
		var each: Dictionary = _centiles(_padded(parts[key], moves.size()))
		print("      %-58s %8.2f %8.2f %8.2f" % [key, each["p50"], each["p95"], each["most"]])
	var after: Dictionary = _centiles(engine)
	print("      %-58s %8.2f %8.2f %8.2f" % ["(not the frame's: the engine's sleep and drawing after)",
		after["p50"], after["p95"], after["most"]])
	# The slowest few, each whole: what the 95th centile is made of.
	var slowest: Array = _timed.filter(func(frame: Dictionary) -> bool:
		return str(frame["tag"]) == tag and not frame.has("held") and frame.has("end"))
	slowest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["end"]) - int(a["begin"]) > int(b["end"]) - int(b["begin"]))
	for frame: Dictionary in slowest.slice(0, 4):
		var laps: Array = (frame["laps"] as Dictionary).keys().filter(func(lap: String) -> bool:
			return float(frame["laps"][lap]) >= 0.5).map(func(lap: String) -> String:
				return "%s %.1f" % [lap, float(frame["laps"][lap])])
		print("      slow: %.2f ms (input %.2f, nodes %.2f); laps (the clock's) %s"
			% [(int(frame["end"]) - int(frame["begin"])) / 1000.0, int(frame.get("input", 0)) / 1000.0,
			(int(frame.get("last", 0)) - int(frame.get("first", 0))) / 1000.0, ", ".join(laps)])
	return stats


static func _add_to(parts: Dictionary, key: String, ms: float) -> void:
	if not parts.has(key):
		parts[key] = []
	(parts[key] as Array).append(ms)


## [param values] with a 0 for each frame that had none of it.
static func _padded(values: Array, frames: int) -> Array:
	var out: Array = values.duplicate()
	while out.size() < frames:
		out.append(0.0)
	return out


static func _centiles(values: Array) -> Dictionary:
	if values.is_empty():
		return {"p50": 0.0, "p95": 0.0, "most": 0.0}
	var sorted: Array = values.duplicate()
	sorted.sort()
	return {"p50": float(sorted[sorted.size() / 2]),
		"p95": float(sorted[mini(sorted.size() - 1, int(ceil(sorted.size() * 0.95)) - 1)]),
		"most": float(sorted.back())}


## Microseconds of the main thread's own: the clock less the time it stood
## ready with no CPU free (perfdrag's). Its time on a CPU (schedstat's first
## field) moves only at the scheduler's tick, a millisecond, too coarse for
## a frame's pieces; the engine's sleep between frames (the app's
## low-processor mode, about 7 ms) is left out by where the frame is cut
## ([method _frame_begins]).
func _clock() -> int:
	var now: int = Time.get_ticks_usec()
	if not _own_clock:
		return now
	var file: FileAccess = FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if file == null:
		return now
	return now - int(file.get_line().get_slice(" ", 1)) / 1000


## Every part's number, place, colour and whether hidden: what selecting
## must leave as it was.
func _world_state() -> String:
	var lines := PackedStringArray()
	for brick: BrickWorld.Brick in _world.bricks():
		lines.append("%d %s %d %s %s" % [brick.id, brick.part_id, brick.color_code, brick.transform,
			brick.hidden])
	lines.sort()
	return "\n".join(lines).md5_text()


func _wrap(target: Object, signal_name: String) -> void:
	var index: int = 0
	for connection: Dictionary in target.get_signal_connection_list(signal_name):
		var callable: Callable = connection["callable"]
		var flags: int = connection["flags"]
		var label: String = "%s #%d" % [_callable_name(callable), index]
		index += 1
		var wrapped: Callable = func(a: Variant) -> void:
			var t0: int = Time.get_ticks_usec()
			if callable.get_argument_count() == 0:
				callable.call()
			else:
				callable.call(a)
			_spent[label] = int(_spent.get(label, 0)) + Time.get_ticks_usec() - t0
		target.disconnect(signal_name, callable)
		target.connect(signal_name, wrapped, flags)


static func _callable_name(callable: Callable) -> String:
	var target: Object = callable.get_object()
	var where: String = ""
	if target != null:
		var script: Script = target.get_script()
		where = script.resource_path.get_file() if script != null else target.get_class()
	return "%s.%s" % [where, callable.get_method()]


func _check(passed: bool, line: String) -> void:
	print("  %s  %s" % ["ok  " if passed else "FAIL", line])
	if not passed:
		_failures += 1


static func _median(values: Array) -> float:
	var sorted: Array = values.duplicate()
	sorted.sort()
	return float(sorted[sorted.size() / 2]) if not sorted.is_empty() else 0.0


static func _said(values: Array) -> String:
	var sorted: Array = values.duplicate()
	sorted.sort()
	return "median %7.1f ms, %7.1f to %7.1f" % [_median(values), float(sorted.front()),
		float(sorted.back())]


static func _load() -> String:
	var file: FileAccess = FileAccess.open("/proc/loadavg", FileAccess.READ)
	var text: String = file.get_line() if file != null else ""
	return text.get_slice(" ", 0) if not text.is_empty() else "unknown"


func _quiet() -> void:
	for _n: int in 600:
		await process_frame
		if not Working.is_busy() and not _world.is_being_laid():
			break
	await _frames(20)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _key(code: Key, command: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		event.meta_pressed = command and OS.get_name() == "macOS"
		Input.parse_input_event(event)
