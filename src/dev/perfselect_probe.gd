## perfselect (2026-12-06): what a selection change costs, taken apart, on
## the click that picks a part (the first after the model opens, and four
## more). Scratch instrument for attribution, not in the suite.
##
##   godot --headless --path . --script src/dev/perfselect_probe.gd -- --case=10030
##   godot --headless -d --profiling --path . --script src/dev/perfselect_probe.gd -- --case=10030 --hold
##
## --case= 10030, hotel (10297-1), orthanc, stepped (6685-1); all when not said.
## Each click: the click itself, every listener of Builder.selection_changed
## timed where it is told (wrapped in place, in its order), the rest of the
## click's frame and the next process_frame, all on the main thread's CPU
## clock. Then, on another part, each piece the panels do on a change, alone.
## --hold: the click's frame and the next held 1.1 s each, so that a
## -d --profiling run's once-a-second profile prints exactly those frames
## ("PERFMAP PHASE <case> catch_click<N>_<frame>", parse_catch.py).
extends SceneTree

const MODELS: Array = [
	["10030", "res://vendor/omr/files/10030-1.mpd"],
	["hotel", "res://vendor/omr/files/10297-1.mpd"],
	["orthanc", "res://models/orthanc.ldr"],
	["stepped", "res://vendor/omr/files/6685-1.mpd"],
]
const BAR: Array = ["rotate_held", "find_colour", "duplicate", "swing", "delete", "inspect"]

var _main: Node
var _shell: Shell
var _store: ModelStore
var _world: BrickWorld
var _builder: Builder
var _verbs: EditVerbs
var _camera: CadCamera
var _bar: ModelBar
var _hold: bool = false
var _asked: PackedStringArray = []
## Listener name -> [wall us, cpu us] for the click being measured.
var _spent: Dictionary = {}
var _wrapped: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var cases: String = "10030,hotel,orthanc,stepped"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			cases = arg.trim_prefix("--case=")
		elif arg == "--hold":
			_hold = true
	_asked = cases.split(",", false)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Account.where = "user://probe_session.json"
	Account._clear()
	Phone._on = 0
	Phone._wide = false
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
	root.size = Vector2i(1400, 900)
	await _frames(30)
	_shell = _main.get("_shell")
	_store = _main.get("_store")
	_store.keeps = false
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_verbs = _main.get("_verbs")
	_camera = _main.get("_camera")
	_bar = _main.get("_bar")
	for model: Array in MODELS:
		if str(model[0]) in _asked:
			await _case(str(model[0]), str(model[1]))
	print("\nperfselect_probe: done")
	quit(0)


func _case(tag: String, path: String) -> void:
	print("\n%s: %s" % [tag, path.get_file()])
	_main.call("clear_model")
	await _frames(4)
	var opened: Dictionary = await _bar.open_text_with_progress(FileAccess.get_file_as_string(path),
		path.get_file().get_basename())
	_bar.opened.emit(int(opened.get("placed", 0)))
	for _n: int in 3000:
		if not _store.laying:
			break
		await process_frame
	await _frames(30)
	_verbs.set_mode("select")
	_builder.clear_selection()
	await _frames(10)
	var parts: Array = _clickable()
	print("  %d parts; %d clickable alone found; rounds: %s" % [_world.brick_count(), parts.size(),
		_round_share()])
	if parts.size() < 6:
		print("  too few parts on show")
		return
	_wrap()
	for n: int in 5:
		await _click(tag, n, parts[n])
	_unwrap()
	await _pieces(tag, parts[5])
	for part: Dictionary in parts.slice(6):
		if part["round"]:
			await _pieces(tag, part)
			break
	_builder.clear_selection()
	await _frames(10)


## How many of the model's parts have a round of any kind (Joints
## .ROUND_FAMILY): the share the Hinge's cheap check answers alone.
func _round_share() -> String:
	var with: int = 0
	var all: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		all += 1
		var mesh: Lbm.PartMesh = _shell.library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		for connector: Lbm.Connector in mesh.connectors:
			if Joints.ROUND_FAMILY.has(connector.kind):
				with += 1
				break
	return "%d of %d parts" % [with, all]


## Parts on show a click picks out alone, inside the sub-model each is in (as
## clickfast_probe finds them), spread through the model.
func _clickable() -> Array:
	var ids: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			ids.append(brick.id)
	ids.sort()
	var found: Array = []
	var stride: int = maxi(1, ids.size() / 80)
	var n: int = 0
	while n < ids.size() and found.size() < 12:
		var brick_id: int = ids[n]
		n += stride
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		var path: String = Assemblies.path_of(brick)
		_enter(path)
		var at: Vector2 = _point_on(brick_id)
		if at == Vector2.INF:
			continue
		_builder.set_block_signals(true)
		_builder.select_brick(brick_id, false)
		var alone: bool = _builder.selection.size() == 1 and _builder.selection.has(brick_id) \
			and (_shell.assemblies == null or _shell.assemblies.selected_assembly().is_empty())
		_builder.clear_selection()
		_builder.set_block_signals(false)
		if alone:
			found.append({"id": brick_id, "at": at, "part": brick.part_id, "path": path,
				"round": _rounded(brick.part_id)})
	_enter("")
	return found


func _rounded(part_id: String) -> bool:
	var mesh: Lbm.PartMesh = _shell.library.mesh_for(part_id)
	if mesh == null:
		return false
	for connector: Lbm.Connector in mesh.connectors:
		if Joints.ROUND_FAMILY.has(connector.kind):
			return true
	return false


func _enter(path: String) -> void:
	var tree: Assemblies = _shell.assemblies
	if tree == null or tree.entered == path:
		return
	if path.is_empty():
		tree.leave_to("")
	else:
		tree.enter(path)


func _point_on(brick_id: int) -> Vector2:
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	if brick == null:
		return Vector2.INF
	var view: Rect2 = root.get_visible_rect()
	var centre: Vector2 = _camera.screen_of(brick.transform.origin + Vector3(0, -6, 0))
	for offset: Vector2 in [Vector2.ZERO, Vector2(0, 4), Vector2(0, -4), Vector2(4, 0),
			Vector2(-4, 0), Vector2(0, 8), Vector2(0, -8)]:
		var at: Vector2 = centre + offset
		if view.has_point(at) and _verbs.brick_at(at) == brick_id:
			return at
	return Vector2.INF


## Every listener of the selection's change timed where it is told.
func _wrap() -> void:
	for link: Dictionary in _builder.selection_changed.get_connections():
		var call: Callable = link["callable"]
		var flags: int = int(link["flags"])
		var name: String = _name_of(call)
		_builder.selection_changed.disconnect(call)
		var wrapper: Callable = func(count: int) -> void:
			var t0: int = Time.get_ticks_usec()
			var c0: int = _cpu_us()
			call.call(count)
			var was: Array = _spent.get(name, [0, 0])
			_spent[name] = [int(was[0]) + Time.get_ticks_usec() - t0, int(was[1]) + _cpu_us() - c0]
		_builder.selection_changed.connect(wrapper, flags)
		_wrapped.append([wrapper, call, flags])


func _unwrap() -> void:
	for kept: Array in _wrapped:
		_builder.selection_changed.disconnect(kept[0])
	for kept: Array in _wrapped:
		_builder.selection_changed.connect(kept[1], kept[2])
	_wrapped.clear()


func _name_of(call: Callable) -> String:
	var target: Object = call.get_object()
	var where: String = target.get_class() if target != null else "?"
	if target != null and target.get_script() != null:
		where = str((target.get_script() as Script).resource_path.get_file())
	return "%s.%s" % [where, call.get_method()]


func _click(tag: String, n: int, part: Dictionary) -> void:
	_enter(part["path"])
	_builder.clear_selection()
	await _frames(8)
	_spent.clear()
	var c0: int = _cpu_us()
	var t0: int = Time.get_ticks_usec()
	_verbs.click(part["at"], false)
	var click_us: int = Time.get_ticks_usec() - t0
	var click_cpu: int = _cpu_us() - c0
	if _hold:
		print("PERFMAP PHASE %s catch_click%d_0" % [tag, n])
		OS.delay_msec(1100)
	var c1: int = _cpu_us()
	await process_frame
	var next_cpu: int = _cpu_us() - c1
	if _hold:
		print("PERFMAP PHASE %s catch_click%d_1" % [tag, n])
		OS.delay_msec(1100)
	# The frames after, the most on a CPU.
	var most: float = 0.0
	var at_frame: int = 0
	for f: int in 60:
		var c: int = _cpu_us()
		await process_frame
		var spent: float = (_cpu_us() - c) / 1000.0
		if spent > most:
			most = spent
			at_frame = f + 1
	var listeners := PackedStringArray()
	var names: Array = _spent.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return int(_spent[a][1]) > int(_spent[b][1]))
	for name: String in names:
		if int(_spent[name][1]) >= 100:
			listeners.append("%s %.1f" % [name, int(_spent[name][1]) / 1000.0])
	print("  %s click %d (%d %s%s): click %.1f ms (%.1f cpu), next frame %.1f cpu, then the most %.1f cpu at +%d; listeners cpu: %s"
		% [tag, n, part["id"], part["part"], ", a round" if part["round"] else "", click_us / 1000.0,
			click_cpu / 1000.0,
			next_cpu / 1000.0, most, at_frame, ", ".join(listeners)])


## Each piece a selection change does, alone, on a part not clicked before.
func _pieces(tag: String, part: Dictionary) -> void:
	_enter(part["path"])
	_builder.clear_selection()
	await _frames(8)
	_builder.set_block_signals(true)
	_builder.select_brick(int(part["id"]), false)
	_builder.selection_revision += 1
	_builder.set_block_signals(false)
	var said := PackedStringArray()
	for round: int in 2:
		for command: String in BAR:
			said.append("can(%s) %.2f" % [command, _time(func() -> void: _shell.can(command))])
		said.append("_swinging %.2f" % _time(func() -> void: _builder.call("_swinging")))
		var alive: PackedInt64Array = _builder.call("_swinging")
		said.append("_joint_of %.2f" % _time(func() -> void: _builder.call("_joint_of", alive)))
		said.append("hinge_angle %.2f (%s)" % [_time(func() -> void: _builder.hinge_angle()),
			_builder.hinge_angle()])
		if _builder.has_method("hinge_offered"):
			said.append("hinge_offered %.2f (%s)" % [_time(func() -> void: _builder.call("hinge_offered")),
				_builder.call("hinge_offered")])
		var frame: Variant = _main.get("_frame")
		var sel_bar: Control = frame.get("selection_bar") if frame != null else null
		if sel_bar != null:
			var bounds_of: Callable = sel_bar.get("bounds_of")
			said.append("bar bounds_of %.2f" % _time(func() -> void: bounds_of.call()))
			sel_bar.set("_colour_shown", -2)
			said.append("bar _show_colour %.2f" % _time(func() -> void: sel_bar.call("_show_colour")))
			said.append("bar follow %.2f" % _time(func() -> void: sel_bar.call("follow", true)))
		var card: Control = _main.get("_selection_card")
		if card != null:
			card.set("_shown_for", "")
			card.set("_swatches_for", "")
			said.append("card refresh %.2f" % _time(func() -> void: card.call("refresh")))
		var outline: Variant = _main.get("_outline")
		if outline != null:
			said.append("outline %.2f" % _time(func() -> void: outline.show_selection(_builder.selection)))
		said.append("bin %.2f" % _time(func() -> void: _main.call("_tell_bin_selection")))
		said.append("look_under %.2f" % _time(func() -> void: _main.call("_look_under_again")))
		said.append("say_selected %.2f" % _time(func() -> void: _main.call("_say_selected", 1, "")))
		said.append("facts %.2f" % _time(func() -> void:
			SelectionFacts.of(_builder, _world, _shell.library)))
		if frame != null and frame.get("rail") != null:
			var rail: Object = frame.get("rail")
			said.append("rail %.2f" % _time(func() -> void: rail.call("show_state")))
		print("  %s pieces %s (%d %s%s): %s" % [tag, "cold" if round == 0 else "warm", part["id"],
			part["part"], ", a round" if part["round"] else "", ", ".join(said)])
		said.clear()
	_builder.clear_selection()
	await _frames(8)


func _time(call: Callable) -> float:
	var c0: int = _cpu_us()
	call.call()
	return (_cpu_us() - c0) / 1000.0


func _cpu_us() -> int:
	var file := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if file == null:
		return Time.get_ticks_usec()
	var fields: PackedStringArray = file.get_line().split(" ", false)
	return fields[0].to_int() / 1000 if fields.size() >= 2 else Time.get_ticks_usec()


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame
