## tfqrev2: a fresh review of tfq3 + tfq4 (a refused design gives the example
## car back, and BestOfTwo's second goes down, only over nothing the person
## did meanwhile). Run the same on tfq4 and on the release before it; every
## file of the person's is held to its sha256.
##
## W: edit_model's read-then-apply window, which SurfacePass and FeaturePass
##    act through (tfq4 named it, not fixed), and a session's own call:
##   W1 FeaturePass.lay, W2 SurfacePass._edit, W3 a session's edit_model over
##      MCP. While each is checked the person lays a part and paints one of
##      theirs: both stay as the person left them.
## B: BestOfTwo's second
##   B0 nothing done: the second goes down; one Undo gives the first back
##      exactly, one Redo the second.
##   B9 the person lays a part on the first after it ended: the second is not
##      put down from under it.
##   B10 a paste of the person's in hand as the second goes down: it still
##      goes down whole after.
##   B11 the person mirrors their own part while the first is designed: the
##      mirrored part stays (a mirror makes new parts and says no placed).
## R: the refused design's room
##   R4 a paste in hand on the room as the design is refused: it still goes
##      down whole after, and one Undo takes only it.
## tfq5's own (writes tied to their read; the second by whose steps are kept):
##   W4 an edit_model that paints the part the person paints meanwhile, and
##      W5 one that adds where the person lays a part meanwhile: refused in
##      words, nothing of it applied.
##   B12 inside the first's sub-assembly, and B13 the first saved under a
##      name, as the second is ready (neither keeps a step): the first stays.
## After each case but B12/B13 the model is saved and opened again: every
## part of the person's and the design's own where and in the colour it was.
##
##   godot --headless --path . --script src/dev/tfqrev2_probe.gd
##   tools/probe.sh tfqrev2_probe
extends SceneTree

const CAR := "res://models/car.ldr"
const NEST := "res://src/dev/fixtures/mlattack/kt4review-_nest.mpd"
const SECOND := "0 Second\n0 Name: second.ldr\n1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n" \
	+ "1 14 40 -24 0 1 0 0 0 1 0 0 0 1 3003.dat\n"
var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _connector: ClaudeConnector
var _verbs: EditVerbs
var _next: int = 0
var _bg: Dictionary = {}
var _heard: Callable = Callable()


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	Assistant.design_parts = 1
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
	_connector = _main.get("_connector")
	_verbs = _main.get("_verbs")
	print("tfqrev2 at %s" % ProjectSettings.globalize_path("res://"))
	var nest: String = ModelStore.SAVE_DIR + "nest.mpd"
	_write(nest, FileAccess.get_file_as_bytes(NEST))
	var nest_bytes: String = _hash(nest)
	await _window_cases()
	await _two_cases()
	await _room_cases()
	_check("nest.mpd on disk untouched (sha256 %s)" % nest_bytes.substr(0, 12),
		_hash(nest) == nest_bytes)
	print("")
	print("tfqrev2: %d of %d FAILED" % [_failures, _checks] if _failures > 0
		else "tfqrev2: all %d held" % _checks)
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


func _inventory() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var o: Vector3 = brick.transform.origin
		out.append("%s:%d:%d,%d,%d" % [brick.part_id, brick.color_code, roundi(o.x), roundi(o.y),
			roundi(o.z)])
	out.sort()
	return out


func _said() -> String:
	var steps: Array = _builder.steps_now()
	return "\"%s\" %d parts, undo %d redo %d, gen %d" % [_store.title, _parts(),
		(steps[0] as Array).size(), (steps[1] as Array).size(), _world.generation()]


func _undo_depth() -> int:
	return (_builder.steps_now()[0] as Array).size()


static func _hash(path: String) -> String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "(none)"


func _write(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	out.store_buffer(bytes)
	out.close()


func _text(content: Variant) -> String:
	if content is String:
		return content
	var words := PackedStringArray()
	if content is Array:
		for block: Variant in content:
			if block is Dictionary and str((block as Dictionary).get("type", "")) == "text":
				words.append(str((block as Dictionary).get("text", "")))
	return "\n".join(words)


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


## A part laid by the person, standing on the ground at [param x], [param z].
func _lay(x: float, z: float, colour: int = 4, y: float = 24.0) -> int:
	return _builder.put_part("3001", colour, Transform3D(Basis.IDENTITY, Vector3(x, y, z)))


# -- W: edit_model's read-then-apply window ------------------------------------


func _call_as(chat: String, tool: String, arguments: Dictionary) -> String:
	_next += 1
	var request: Dictionary = {"jsonrpc": "2.0", "id": _next, "method": "tools/call",
		"params": {"name": tool, "arguments": arguments,
			"_meta": {"brickworks/chat": {"chat": chat, "since": "2026-10-27T06:00:00Z"}}}}
	var sitting: Dictionary = _connector._sitting(request)
	_connector._begin(sitting, tool, arguments)
	var answer: Variant = _connector._taught(sitting, tool,
		await _connector.rpc.answer_rpc(request))
	return _text(((answer as Dictionary).get("result", {}) as Dictionary).get("content", []))


func _feature_lay(assistant: Node, bricks: Array) -> void:
	_bg = {}
	var feature := FeaturePass.new(assistant)
	var ids: Array[int] = await feature.lay(bricks, [], Builder.begin("feature"))
	_bg["said"] = "laid %d" % ids.size()
	_bg["done"] = true


func _surface_edit(assistant: Node, bricks: Array) -> void:
	_bg = {}
	var surface := SurfacePass.new(assistant)
	var none: Array[int] = []
	var ids: Array[int] = await surface._edit(bricks, none, false, Builder.begin("surface"))
	_bg["said"] = "laid %d (%s)" % [ids.size(), str(surface.get("_why_not"))]
	_bg["done"] = true


func _session_edit(bricks: Array) -> void:
	_bg = {}
	_bg["said"] = await _call_as("w3", "edit_model", {"add": bricks})
	_bg["done"] = true


## The person's model of three parts, laid by hand; [param start] (given the
## assistant and those three) begins an edit through the window, and the
## person lays a part and paints one of theirs the first frame its check is
## out, the part at [param lay_at] (by default beside the model, away from
## the edit). With [param refused], the edit is to be refused in words and
## nothing of it applied (tfq5: it changes what the person changed, or works
## where they laid). Then the model is saved and opened again ([method
## _reopened]).
func _mid_edit(case: String, start: Callable, refused: bool = false,
		lay_at: Transform3D = Transform3D(Basis.IDENTITY, Vector3(-400, 24, 0))) -> void:
	await _bare()
	var theirs: Array = [_lay(0, 0), _lay(80, 0), _lay(160, 0)]
	await _frames(3)
	var assistant: Node = _main.get("_assistant")
	var before: int = _undo_depth()
	start.call(assistant, theirs)
	var mid: bool = false
	var frames: int = 0
	var mine: int = 0
	var painted: bool = false
	for n: int in 1200:
		if _bg.has("done"):
			break
		if bool(assistant.get("_standing_held")):
			mine = _builder.put_part("3001", 1, lay_at)
			painted = _builder.paint_brick(int(theirs[1]), 14)
			mid = true
			frames = n
			break
		await process_frame
	for _n: int in 3000:
		if _bg.has("done"):
			break
		await process_frame
	await _frames(5)
	var kept: bool = mine != 0 and _world.get_brick(mine) != null
	var still: BrickWorld.Brick = _world.get_brick(int(theirs[1]))
	var colour: int = still.color_code if still != null else -1
	_seen("%s (mid %s at %d; laid %d, painted %s): %s; said: %s" % [case, mid, frames, mine,
		painted, _said(), str(_bg.get("said", "")).strip_edges().split("\n")[0].left(160)])
	_check("%s: the part the person laid while the edit was checked stays" % case,
		mid and mine != 0 and kept)
	_check("%s: the part the person painted while the edit was checked keeps their colour (%d)"
		% [case, colour], mid and painted and colour == 14)
	var steps: int = _undo_depth() - before
	_seen("%s: steps kept since the person's three: %d" % [case, steps])
	if refused:
		var said: String = str(_bg.get("said", ""))
		_check("%s: the edit is refused in words and nothing of it applied (%d parts, %d steps"
			% [case, _parts(), steps] + " since: the person's two)",
			said.contains("changed while it was checked") and _parts() == 4 and steps == 2)
	await _reopened(case, theirs + [mine])


func _window_cases() -> void:
	print("\n── W: edit_model's read-then-apply window ──")
	var one: Array = [{"part": "3001", "color": 2, "x": 20, "y": 0, "z": 10, "rot": 0}]
	await _mid_edit("W1 FeaturePass.lay", func(a: Node, _t: Array) -> void: _feature_lay(a, one))
	await _mid_edit("W2 SurfacePass._edit", func(a: Node, _t: Array) -> void: _surface_edit(a, one))
	await _mid_edit("W3 a session's edit_model", func(_a: Node, _t: Array) -> void:
		_session_edit(one))
	# tfq5's own. W4: the edit paints the part the person paints meanwhile.
	await _mid_edit("W4 an edit_model painting the part the person painted",
		func(_a: Node, t: Array) -> void: _call_bg("w4", "edit_model",
			{"add": one, "recolor": [{"bricks": [int(t[1])], "color": 2}]}), true)
	# W5: the edit adds where the person lays a part meanwhile: where it lands
	# is learnt from the same edit on the same model first.
	await _bare()
	for x: float in [0.0, 80.0, 160.0]:
		_lay(x, 0)
	await _frames(3)
	var known: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		known[brick.id] = true
	await _call_as("w5a", "edit_model", {"add": one})
	var spot := Transform3D()
	var learnt: bool = false
	for brick: BrickWorld.Brick in _world.bricks():
		if not known.has(brick.id) and not _store.scenery.has(brick.id):
			spot = brick.transform
			learnt = true
	_seen("W5: the edit's part lands at %s (%s)" % [spot.origin, learnt])
	await _mid_edit("W5 an edit_model adding where the person laid a part",
		func(_a: Node, _t: Array) -> void: _call_bg("w5", "edit_model", {"add": one}), true, spot)


func _call_bg(chat: String, tool: String, arguments: Dictionary) -> void:
	_bg = {}
	_bg["said"] = await _call_as(chat, tool, arguments)
	_bg["done"] = true


# -- the save path: saved and opened again ------------------------------------


## Every part but the floor as its file keeps it: part, colour, and place and
## turn to a thousandth, sorted.
func _records() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			out.append(_record(brick))
	out.sort()
	return out


static func _record(brick: BrickWorld.Brick) -> String:
	var t: Transform3D = brick.transform
	var numbers := PackedStringArray()
	for v: Vector3 in [t.origin, t.basis.x, t.basis.y, t.basis.z]:
		for n: int in 3:
			numbers.append("%.3f" % v[n])
	return "%s %d %s" % [brick.part_id, brick.color_code, " ".join(numbers)]


## The save path after [param case]: the model as the case left it is saved,
## opened again, and has every part of the person's ([param person], ids now)
## and every other one (the design's own change) where and in the colour it
## was, compared as text.
func _reopened(case: String, person: Array) -> void:
	var before: Array = _records()
	var theirs: Array = []
	for id: Variant in person:
		var brick: BrickWorld.Brick = _world.get_brick(int(id)) if int(id) != 0 else null
		if brick != null:
			theirs.append(_record(brick))
	var name: String = "tfq5-reopen-%s" % case.get_slice(" ", 0).get_slice(":", 0).to_lower()
	var saved: bool = _store.save_as(name, true)
	var path: String = ModelStore.saved_path(name)
	_main.call("clear_model")
	await _frames(3)
	_main.call("_open", path)
	for _n: int in 600:
		if _store.awaited.is_empty():
			break
		await process_frame
	await _frames(6)
	var after: Array = _records()
	var left: Dictionary = {}
	for record: String in after:
		left[record] = int(left.get(record, 0)) + 1
	var lost: Array = []
	for record: String in before:
		if int(left.get(record, 0)) > 0:
			left[record] = int(left[record]) - 1
		else:
			lost.append(record)
	var gone_theirs: int = theirs.filter(func(r: Variant) -> bool: return lost.has(r)).size()
	_seen("%s reopened: saved %s (sha256 %s), %d parts before, %d after, %d of the person's"
		% [case.get_slice(" ", 0), saved, _hash(path).substr(0, 12), before.size(), after.size(),
			theirs.size()] + ("; lost %s" % str(lost.slice(0, 3)) if not lost.is_empty() else ""))
	_check("%s: saved and opened again, each of the person's %d parts and the design's own %d"
		% [case.get_slice(" ", 0), theirs.size(), before.size() - theirs.size()]
		+ " where and in the colour they were", saved and lost.is_empty() and gone_theirs == 0
		and after.size() == before.size())


# -- B: BestOfTwo ----------------------------------------------------------------


## A BestOfTwo as the panel makes one, hearing the person's puts as start
## does where it listens (the release's lambda into _theirs; tfq5 decides by
## the steps' authors and hears nothing), with the first design
## [param first_parts] laid as one step of the first session's (Builder.by), as
## ClaudeStep keeps a session's call: not yet ended.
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
	Builder.by(Builder.begin("first"), func() -> void:
		var steps: Array = []
		for n: int in first_parts:
			var at := Transform3D(Basis.IDENTITY, Vector3(n * 80.0, 24.0, 0.0))
			var id: int = _world.add_brick("3001", 4, at)
			steps.append({"undo": "remove", "brick": id})
		_builder.record(steps, "the first design"))
	await _frames(3)
	return two


func _done_with(two: Node) -> void:
	if _heard.is_valid() and _builder.placed.is_connected(_heard):
		_builder.placed.disconnect(_heard)
	two.queue_free()
	await _frames(2)


func _two_cases() -> void:
	print("\n── B: BestOfTwo's second ──")
	# B0: nothing done; Undo and Redo of the swap.
	var two: Node = await _two_with_first(3)
	two.call("_first_ended", true, "first")
	var first: Array = _inventory()
	var put: bool = bool(two.call("_put_down", SECOND))
	var second: Array = _inventory()
	await _verbs.press("undo")
	await _frames(3)
	var undone: Array = _inventory()
	await _verbs.press("redo")
	await _frames(3)
	_seen("B0: put %s, %s" % [put, _said()])
	_check("B0: nothing done, the second goes down (2 parts); one Undo gives the first back"
		+ " exactly, one Redo the second", put and second.size() == 2 and undone == first
		and _inventory() == second)
	await _reopened("B0", [])
	await _done_with(two)

	# B9: the person lays a part on the first after it ended.
	two = await _two_with_first(3)
	two.call("_first_ended", true, "first")
	var under: int = int(_ids()[2])
	var on: Vector3 = _world.get_brick(under).transform.origin
	var mine: int = _lay(on.x, on.z, 1, on.y + 24.0)
	await _frames(3)
	var before: Array = _inventory()
	put = bool(two.call("_put_down", SECOND))
	var stands_on: bool = _world.get_brick(under) != null
	_seen("B9: laid %d on %d at %s, put %s, under it still %s, %s" % [mine, under,
		on + Vector3(0, 24, 0), put, stands_on, _said()])
	_check("B9: the part the person laid on the first still stands on it: the second not put"
		+ " down from under it", mine != 0 and _world.get_brick(mine) != null
		and (not put or stands_on))
	if put:
		await _verbs.press("undo")
		await _frames(3)
		_check("B9: one Undo gives back the model as the person left it", _inventory() == before)
	else:
		await _reopened("B9", [mine])
	await _done_with(two)

	# B10: a paste of the person's in hand as the second goes down.
	two = await _two_with_first(3)
	two.call("_first_ended", true, "first")
	_select(_ids())
	_verbs.copy()
	_builder.clear_selection()
	var held: int = _verbs.paste()
	await _frames(3)
	put = bool(two.call("_put_down", SECOND))
	await _frames(3)
	var pasted: Array = await _put([Vector3(-1200, 0, 0), Vector3(-1600, 0, 400),
		Vector3(1600, 0, 800)])
	_seen("B10: held %d, put %s, pasted after %d, %s" % [held, put, pasted.size(), _said()])
	_check("B10: the paste in the person's hand as the second went down still goes down whole"
		+ " (%d of %d)" % [pasted.size(), held], held == 3 and pasted.size() == held)
	await _reopened("B10", pasted)
	await _done_with(two)

	# B11: the person mirrors their own part while the first is designed.
	two = await _two_with_first(3)
	mine = _lay(-400, 0, 1)
	await _frames(2)
	_select([mine])
	var mirrored: int = _verbs.mirror()
	await _frames(3)
	var made: Array = _builder.selection.keys()
	var theirs: Dictionary = two.get("_theirs") if two.get("_theirs") is Dictionary else {}
	two.call("_first_ended", true, "first")
	put = bool(two.call("_put_down", SECOND))
	var kept: int = made.filter(func(id: Variant) -> bool: return _world.get_brick(int(id)) != null).size()
	_seen("B11: laid %d, mirrored %d -> %s (heard as theirs %d), put %s, kept %d, %s" % [mine,
		mirrored, str(made), made.filter(func(id: Variant) -> bool: return theirs.has(id)).size(),
		put, kept, _said()])
	_check("B11: the part the person mirrored while the first was designed stays (%d of %d)"
		% [kept, made.size()], mirrored > 0 and not made.is_empty() and kept == made.size())
	await _reopened("B11", [mine] + made)
	await _done_with(two)

	# tfq5's own. B12: the person enters the first's sub-assembly after it
	# ended (no step kept): a part they put down now goes into it, so the
	# second is not put over it.
	two = await _two_with_first(3)
	_select(_ids())
	Builder.by(Builder.begin("first"), func() -> void: _builder.name_group("Tower"))
	_builder.clear_selection()
	two.call("_first_ended", true, "first")
	var assemblies: Assemblies = (_main.get("_shell") as Shell).assemblies
	_builder.select_brick(int(_ids()[0]), false)
	var tower: String = assemblies.selected_assembly()
	_builder.clear_selection()
	assemblies.enter(tower)
	await _frames(3)
	var inside: Array = _inventory()
	put = bool(two.call("_put_down", SECOND))
	_seen("B12: inside \"%s\", put %s, held \"%s\", %s" % [tower, put, str(two.get("held")),
		_said()])
	_check("B12: inside the first's sub-assembly as the second is ready, the first stays",
		not tower.is_empty() and not put and _inventory() == inside)
	assemblies.leave_to("")
	await _done_with(two)

	# B13: the person saves the first under a name after it ended (no step
	# kept): the second is not put over what they saved.
	two = await _two_with_first(3)
	two.call("_first_ended", true, "first")
	var named: bool = _store.save_as("tfq5-b13-mine", true)
	var kept_first: Array = _inventory()
	put = bool(two.call("_put_down", SECOND))
	_seen("B13: saved %s, put %s, held \"%s\", %s" % [named, put, str(two.get("held")), _said()])
	_check("B13: the first saved by the person as the second is ready stays as they saved it",
		named and not put and _inventory() == kept_first)
	await _done_with(two)


# -- R: the refused design's room -------------------------------------------------


func _spawned(chat: String, tool: String, arguments: Dictionary) -> void:
	_bg = {}
	_bg["said"] = await _call_as(chat, tool, arguments)
	_bg["done"] = true


## A design that does not hold together, big enough that its check gives
## frames back while it works.
func _floating(name: String) -> Dictionary:
	var bricks: Array = []
	for n: int in 12:
		bricks.append({"part": "3001", "color": 4, "x": (n % 4) * 5, "y": 30 + 3 * (n / 4),
			"z": 0, "rot": 0})
	return {"name": name, "description": "a slender tower", "floor": "none", "bricks": bricks,
		"assemblies": [{"name": "block", "x_from": 0, "x_to": 20, "z_from": 0, "z_to": 2}],
		"features": []}


func _room_cases() -> void:
	print("\n── R: a refused design's room ──")
	# R4: a paste in hand on the room as the design is refused.
	await _bare()
	_main.set("_sample_untouched", int(_main.call("_open", CAR)) > 0)
	_main.call("_lay_baseplate")
	await _frames(20)
	var some: Array = _ids().slice(0, 3)
	_select(some)
	_verbs.copy()
	_builder.clear_selection()
	_bg = {}
	_spawned("r4", "submit_design", _floating("Floating Four"))
	var held: int = 0
	var mid: bool = false
	for _n: int in 1200:
		if _bg.has("done"):
			break
		if CommandSocket.at_work() and not bool(_main.call("car_untouched")):
			held = _verbs.paste()
			mid = true
			break
		await process_frame
	for _n: int in 3000:
		if _bg.has("done"):
			break
		await process_frame
	await _frames(10)
	var car: bool = bool(_main.call("car_untouched"))
	var depth: int = _undo_depth()
	var pasted: Array = await _put([Vector3(-1200, 0, 0), Vector3(-1600, 0, 400),
		Vector3(1600, 0, 800)])
	var after: Array = _inventory()
	_seen("R4 (mid %s, held %d): car back %s, pasted after %d, %s; said: %s" % [mid, held, car,
		pasted.size(), _said(), str(_bg.get("said", "")).strip_edges().split("\n")[-1].left(200)])
	_check("R4: the paste the person held at the refusal still goes down whole (%d of %d)"
		% [pasted.size(), held], mid and held == 3 and pasted.size() == held)
	await _verbs.press("undo")
	await _frames(3)
	_check("R4: one Undo takes only the paste off (%d parts back to %d)" % [after.size(),
		_parts()], _parts() == after.size() - pasted.size() and _undo_depth() == depth)
	await _reopened("R4", [])
