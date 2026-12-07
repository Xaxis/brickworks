## tfq4: BestOfTwo's second goes down only over the first's own parts as the
## first ended, and only while each looks as it did; the name a work gave the
## model goes back with its Undo only while the model still has that name.
## Beside tfqrev_probe (a paste after the first ended, a paint), these are the
## rest of what the person can do to the first meanwhile, and the sibling.
##
##   B4 a paste of three parts while the first is still designed: all three
##      stay, and the first with them (tfq5: any step of the person's keeps
##      the first).
##   B5 a part of the first moved, B6 given another build step, B7 locked:
##      the second is not put down over it, and the edit stays.
##   B8 the floor taken into the model after the first ended, as the design's
##      end takes it (the session's step): the second still goes down, in
##      place of the first and of that floor.
##   N0 a work names the bare model and keeps its step: Undo gives the model
##      its name back (undokeep's rule, kept).
##   N1 the person renames the model while the work goes down: Undo of the
##      work leaves the person's name.
## Every file of the person's is held to its sha256.
##
##   godot --headless --path . --script src/dev/tfq4_probe.gd
##   tools/probe.sh tfq4_probe
extends SceneTree

const NEST := "res://src/dev/fixtures/mlattack/kt4review-_nest.mpd"
const SECOND := "0 Second\n0 Name: second.ldr\n1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n" \
	+ "1 14 40 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n"
var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
## With LIFTSAME=1, every lift's ask also asked of pre261's (src/dev/lift_same.gd).
var _same: RefCounted = null
var _store: ModelStore
var _verbs: EditVerbs
var _heard: Callable = Callable()


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_same = load("res://src/dev/lift_same.gd").from_env(_main, "tfq4")
	_store = _main.get("_store")
	_verbs = _main.get("_verbs")
	print("tfq4 at %s" % ProjectSettings.globalize_path("res://"))
	var nest: String = ModelStore.SAVE_DIR + "nest.mpd"
	_write(nest, FileAccess.get_file_as_bytes(NEST))
	var nest_bytes: String = _hash(nest)
	await _two_cases()
	await _name_cases()
	_check("nest.mpd on disk untouched (sha256 %s)" % nest_bytes.substr(0, 12),
		_hash(nest) == nest_bytes)
	print("")
	if _same != null:
		_failures += int(_same.call("report"))
	print("tfq4: %d of %d FAILED" % [_failures, _checks] if _failures > 0
		else "tfq4: all %d held" % _checks)
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


# -- helpers ------------------------------------------------------------------


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _check(what: String, ok: bool) -> void:
	_checks += 1
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1


func _seen(what: String) -> void:
	print("  seen  " + what)


func _parts() -> int:
	return _world.brick_count() - _store.scenery.size()


func _ids() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append(brick.id)
	return out


func _said() -> String:
	var steps: Array = _builder.steps_now()
	return "\"%s\" %d parts, undo %d redo %d, gen %d" % [_store.title, _parts(),
		(steps[0] as Array).size(), (steps[1] as Array).size(), _world.generation()]


static func _hash(path: String) -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "(none)"


func _write(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_buffer(bytes)
	out.close()


func _bare() -> void:
	_main.call("clear_model")
	await _frames(3)
	_store.begin(ModelStore.UNTITLED)
	_builder.forget_history()
	_main.set("_sample_untouched", false)
	await _frames(6)


func _select(ids: Array) -> void:
	_builder.clear_selection()
	for id: Variant in ids:
		_builder.selection[int(id)] = true
	_builder.selection_changed.emit(_builder.selection.size())


## A BestOfTwo as the panel makes one, hearing the person's puts as start
## does where it listens (the release's lambda into _theirs; tfq5 hears
## nothing), with the first design [param first_parts] laid as one step of
## the first session's: not yet ended.
func _two_with_first(first_parts: int) -> Node:
	await _bare()
	var two: Node = Later.make(&"BestOfTwo")
	two.set("world", _world)
	two.set("builder", _builder)
	two.set("library", _main.get("_library"))
	two.set("store", _store)
	root.add_child(two)
	_heard = (func(id: int, _part: String) -> void: (two.get("_theirs") as Dictionary)[id] = true) \
		if two.get("_theirs") is Dictionary else Callable()
	if _heard.is_valid():
		_builder.placed.connect(_heard)
	# The session's step (Builder.by), as ClaudeStep keeps a call's: tfq5
	# decides by whose each step is.
	Builder.by(Builder.begin("first"), func() -> void:
		var steps: Array = []
		for n: int in first_parts:
			# Standing on the ground (a box below it is through the floor, and a
			# move of it is refused).
			var at := Transform3D(Basis.IDENTITY, Vector3(n * 80.0, 24.0, 0.0))
			var id: int = _world.add_brick("3001", 4, at)
			steps.append({"undo": "remove", "brick": id})
		_builder.record(steps, "the first design"))
	await _frames(3)
	return two


func _end_first(two: Node) -> void:
	two.call("_first_ended", true, "first")


func _done_with(two: Node) -> void:
	if _heard.is_valid() and _builder.placed.is_connected(_heard):
		_builder.placed.disconnect(_heard)
	two.queue_free()
	await _frames(2)


## What a paste held puts down at the first of [param spots] that takes it.
func _put(spots: Array) -> Array:
	var had: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		had[brick.id] = true
	for spot: Vector3 in spots:
		for _n: int in 6:
			_builder.update_preview(spot + Vector3(0, 4000, 0), Vector3.DOWN)
			await process_frame
		if _builder.place() != 0:
			await _frames(3)
			var ids: Array = []
			for brick: BrickWorld.Brick in _world.bricks():
				if not had.has(brick.id):
					ids.append(brick.id)
			return ids
	_builder.cancel_carry()
	return []


# -- BestOfTwo ----------------------------------------------------------------


func _two_cases() -> void:
	print("\n── B: BestOfTwo's second, only over the first's own parts as they were ──")
	# B4: a paste while the first is still designed.
	var two: Node = await _two_with_first(3)
	_select(_ids())
	_verbs.copy()
	_builder.clear_selection()
	var held: int = _verbs.paste()
	var pasted: Array = await _put([Vector3(-1200, 0, 0), Vector3(-1600, 0, 400),
		Vector3(1600, 0, 800)])
	await _frames(3)
	_end_first(two)
	var put: bool = bool(two.call("_put_down", SECOND))
	var kept: int = pasted.filter(func(id: Variant) -> bool: return _world.get_brick(int(id)) != null).size()
	_seen("B4: held %d, pasted %d before the first ended, put %s, kept %d, %s" % [held,
		pasted.size(), put, kept, _said()])
	# Any step of the person's keeps the first (tfq5, BestOfTwo._first_only):
	# tfq4 had the second go down beside the paste.
	_check("B4: all %d parts pasted while the first was designed stay, and the first with them"
		% pasted.size() + " (the second not put over their work)",
		pasted.size() == 3 and kept == 3 and not put and _parts() == 6)
	await _done_with(two)

	# B5: a part of the first moved.
	two = await _two_with_first(3)
	_end_first(two)
	var one: int = int(_ids()[0])
	var was: Vector3 = _world.get_brick(one).transform.origin
	_select([one])
	# As an arrow key nudges it: one step across (Main's arrow handler).
	_main.call("_nudge_by", Vector3i(0, 0, _verbs.across_cells()))
	await _frames(3)
	_builder.clear_selection()
	var now: Vector3 = _world.get_brick(one).transform.origin
	put = bool(two.call("_put_down", SECOND))
	_seen("B5: moved %s -> %s (%s), put %s, %s" % [was, now, _builder.refused_words(), put,
		_said()])
	_check("B5: a part of the first the person moved stays where they put it, the second not put"
		+ " over it", now != was and not put and _world.get_brick(one) != null
		and _world.get_brick(one).transform.origin == now)
	await _done_with(two)

	# B6: a part of the first given another build step.
	two = await _two_with_first(3)
	_end_first(two)
	one = int(_ids()[1])
	var brick: BrickWorld.Brick = _world.get_brick(one)
	var step_was: int = brick.step
	brick.step = step_was + 3
	_builder.record([{"undo": "restep", "brick": one, "step": step_was}], "moved to step")
	await _frames(2)
	put = bool(two.call("_put_down", SECOND))
	_seen("B6: step %d -> %d, put %s, %s" % [step_was, step_was + 3, put, _said()])
	_check("B6: a part of the first the person gave another step keeps it, the second not put"
		+ " over it", not put and _world.get_brick(one) != null
		and _world.get_brick(one).step == step_was + 3)
	await _done_with(two)

	# B7: a part of the first locked.
	two = await _two_with_first(3)
	_end_first(two)
	one = int(_ids()[2])
	_select([one])
	var locked: int = _builder.lock_selection(true)
	put = bool(two.call("_put_down", SECOND))
	_seen("B7: locked %d, put %s, %s" % [locked, put, _said()])
	_check("B7: a part of the first the person locked stays, locked, the second not put over it",
		locked == 1 and not put and _world.get_brick(one) != null and _builder.is_locked(one))
	_builder.unlock_all()
	await _done_with(two)

	# B8: the floor taken into the model after the first ended.
	two = await _two_with_first(3)
	_main.call("_lay_baseplate")
	await _frames(3)
	var floor: int = _store.scenery.size()
	_end_first(two)
	# As the design's end does it (Main, _plate_after_design): as the session
	# that chose the floor.
	Builder.by(Builder.begin("first"), func() -> void: _main.call("floor_part_of_model", true))
	await _frames(3)
	var adopted: int = _parts() - 3
	put = bool(two.call("_put_down", SECOND))
	_seen("B8: floor plates %d, taken into the model %d, put %s, %s" % [floor, adopted, put,
		_said()])
	_check("B8: the floor taken into the model meanwhile goes with the first, the second down"
		+ " alone (2 parts)", floor > 0 and adopted > 0 and put and _parts() == 2)
	await _done_with(two)


# -- the name a work gave the model ------------------------------------------------


## A work naming the bare model [param name] and keeping one step, as the
## panel's design and a session's call do (Main._name_for_work, named_in),
## with [param meanwhile] done between.
func _work_named(name: String, meanwhile: Callable) -> void:
	await _bare()
	_main.call("_name_for_work", name)
	meanwhile.call()
	var id: int = _world.add_brick("3001", 4, Transform3D.IDENTITY)
	_builder.record([{"undo": "remove", "brick": id}], "the work")
	_main.call("named_in", _builder.last_step())
	await _frames(2)


func _name_cases() -> void:
	print("\n── N: the name a work gave the model, given back by its Undo ──")
	await _work_named("Wall", func() -> void: pass)
	var named: String = _store.title
	await _verbs.press("undo")
	await _frames(3)
	_seen("N0: named \"%s\", undone: %s" % [named, _said()])
	_check("N0: nothing done meanwhile, Undo of the work gives the model back its name",
		named == "Wall" and _store.title == ModelStore.UNTITLED and _parts() == 0)

	await _work_named("Wall", func() -> void: _store.title = "My Wall")
	named = _store.title
	await _verbs.press("undo")
	await _frames(3)
	_seen("N1: renamed \"%s\", undone: %s" % [named, _said()])
	_check("N1: renamed by the person meanwhile, Undo of the work leaves their name",
		named == "My Wall" and _store.title == "My Wall" and _parts() == 0)
