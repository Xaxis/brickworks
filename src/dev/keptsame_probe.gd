extends SceneTree
## Every answer the app keeps between edits, held to a fresh read after every
## kind of edit (liftframe2). A paint and a move keep the piece count, the
## size and the sub-assembly index they used to throw away; whatever an edit
## does change must still be looked at again.
##
## On Orthanc opened with copies (liftsame's: tower_guard placed twice at the
## top, horn_tip_front_left twice inside it), each answer is first asked, so
## it is kept, then the edit is made, and each answer read as the app reads it
## is held to the same answer worked out afresh, at once and again a few
## frames on. The edits: a move and a paint of a part of the nested copy (its
## twin follows), the copy picked and lifted, put back, a part added, Replace
## of that part, its removal, Undo, Redo, a minifigure stood up by a design's
## tool (add_minifig, a step of a sub-assembly's parts) and that design's
## step undone; then a baseplate laid on the ground beside the model,
## painted, lifted and put back, moved a plate up off the ground, and that
## move undone (liftframe3). The answers:
## - the piece count (Inventory.pieces_of_model) and the outliner's header;
## - the size and weight (ModelSize.of_model), the status bar's size and the
##   model's size in Properties;
## - the sub-assembly index: every path, and the parts under each in order;
## - the copies' frames (frames_now), which read colours and places;
## - the model's own baseplates (FloorLayer.own_plates), which Properties'
##   floor reads whenever nothing is picked;
## - the colours Properties says of a part picked alone (not while that part
##   is in hand: picked again, a part in hand lets the hand go);
## - the hand's plans: how each copy of the nested sub-assembly lies on it
##   (_copies_laid) and the lift's ask of the copies (locked_in_copies).
##
##   godot --headless --path . --script src/dev/keptsame_probe.gd

const ORTHANC := "res://models/orthanc.ldr"

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _assemblies: Assemblies
var _shell: Shell
var _store: ModelStore
var _nested: String = ""
## A part of the nested copy, the one moved and painted.
var _part: int = 0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	_checks += 1
	if not ok:
		print("  FAIL  %s" % what)
		_failures += 1
	return ok


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(2400.0).timeout.connect(func() -> void:
		print("keptsame probe: not finished in time")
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
	_store = _main.get("_store")
	_store.keeps = false
	_shell = _main.get("_shell")
	_assemblies = _shell.assemblies
	var placed: int = await _open_text(_orthanc_copied())
	await _settle()
	var guard: String = _biggest_copied_top()
	_nested = _copied_inside(guard)
	if not _check("Orthanc copied opened (%d parts), %s has a copied sub-assembly inside it (%s)"
			% [placed, guard, _nested], placed > 8000 and not _nested.is_empty()):
		await _end()
		return
	var ids: PackedInt64Array = _assemblies.ids_under(_nested)
	_part = int(ids[ids.size() / 2])
	print("  outliner %s, Properties %s" % ["open" if _shell.outliner.get("_open") else "folded",
		"open" if _shell.inspector.get("_open") else "folded"])
	await _edit("nothing (as opened)", func() -> bool: return true)
	await _edit("a move of a part of %s" % _nested, func() -> bool:
		var brick: BrickWorld.Brick = _world.get_brick(_part)
		var to: Transform3D = brick.transform
		to.origin += Vector3(0.0, 6.0 * BrickLattice.STUD, 0.0)
		return _builder.move_bricks({_part: to}) > 0)
	await _edit("a paint of it", func() -> bool:
		var brick: BrickWorld.Brick = _world.get_brick(_part)
		return _builder.paint_brick(_part, 4 if brick.color_code != 4 else 1))
	await _edit("%s picked and lifted" % _nested, func() -> bool:
		_builder.clear_selection()
		for brick_id: int in _assemblies.ids_under(_nested):
			_builder.selection[brick_id] = true
		_builder.selection_changed.emit(_builder.selection.size())
		return _builder.lift_selection() > 0)
	await _edit("put back", func() -> bool:
		var back: bool = _builder.cancel_carry()
		_builder.clear_selection()
		return back)
	var added: Array = [0]
	await _edit("a part added (3001, off to the side)", func() -> bool:
		var box: AABB = _world.model_bounds()
		var at := Transform3D(Basis.IDENTITY, Vector3(box.end.x + 20.0 * BrickLattice.STUD, 0.0,
			box.get_center().z).snapped(Vector3.ONE * BrickLattice.STUD))
		added[0] = _builder.put_part("3001", 4, at)
		return int(added[0]) != 0)
	await _edit("Replace of it (3001 by 3003)", func() -> bool:
		var before: Dictionary = _ids()
		_builder.clear_selection()
		_builder.selection[int(added[0])] = true
		_builder.selection_changed.emit(1)
		var swapped: Vector2i = _builder.replace_selection("3003")
		for brick_id: int in _ids():
			if not before.has(brick_id):
				added[0] = brick_id
		_builder.clear_selection()
		return swapped.x > 0 and _world.get_brick(int(added[0])) != null \
			and _world.get_brick(int(added[0])).part_id == "3003")
	await _edit("its removal", func() -> bool:
		return _builder.remove_brick_id(int(added[0])))
	await _edit("Undo (the part back)", func() -> bool:
		return _builder.undo())
	await _edit("Redo (the part off again)", func() -> bool:
		return _builder.redo())
	await _edit("a design's step (add_minifig stands a figure up)", func() -> bool:
		var assistant: Assistant = _main.get("_assistant")
		var box: AABB = _world.model_bounds()
		var across: int = ceili(box.end.x / BrickLattice.STUD) + 12
		for x: int in [across, across + 12, -across]:
			var said: String = str(await assistant.use_tool("add_minifig",
				{"x": x, "z": 0, "facing": "+z", "name": "Kept"}))
			if said.begins_with("Placed"):
				return true
			print("    add_minifig at x %d: %s" % [x, said.left(120)])
		return false)
	await _edit("Undo of the design's step", func() -> bool:
		return _builder.undo())
	# The model's own baseplate (FloorLayer.own_plates), kept across a paint,
	# a lift and a put back, read again when one comes, goes off the ground
	# or comes back to it.
	var plate: Array = [0]
	await _edit("a baseplate laid on the ground beside it (3867)", func() -> bool:
		var box: AABB = _world.model_bounds()
		var at := Transform3D(Basis.IDENTITY, Vector3(box.end.x + 40.0 * BrickLattice.STUD, 0.0,
			box.get_center().z).snapped(Vector3.ONE * BrickLattice.STUD))
		plate[0] = _builder.put_part("3867", 2, at)
		return int(plate[0]) != 0)
	await _edit("a paint of the baseplate", func() -> bool:
		return _builder.paint_brick(int(plate[0]), 1))
	await _edit("the baseplate lifted and put back", func() -> bool:
		_builder.clear_selection()
		_builder.selection[int(plate[0])] = true
		_builder.selection_changed.emit(1)
		var lifted: bool = _builder.lift_selection() > 0
		await _frames(2)
		var back: bool = _builder.cancel_carry()
		_builder.clear_selection()
		return lifted and back)
	await _edit("the baseplate moved a plate up, off the ground", func() -> bool:
		var to: Transform3D = _world.get_brick(int(plate[0])).transform
		to.origin += Vector3(0.0, 8.0, 0.0)
		return _builder.move_bricks({int(plate[0]): to}) > 0)
	await _edit("Undo (the baseplate on the ground again)", func() -> bool:
		return _builder.undo())
	await _end()


func _end() -> void:
	_builder.unlock_all()
	# Said as tools/probe.sh reads a probe's result: with only "424 checks,
	# all passed" it took the run for one that proved nothing (liftframe3).
	print("\nkeptsame probe: %d of %d checks pass%s" % [_checks - _failures, _checks,
		"" if _failures == 0 else ", %d failed" % _failures])
	_world.clear()
	await _frames(4)
	quit(1 if _failures > 0 else 0)


## Each answer asked so it is kept, [param act] made, then each held to a
## fresh read at once and four frames on.
func _edit(what: String, act: Callable) -> void:
	_answers(true)
	var t: int = Time.get_ticks_msec()
	var made: bool = bool(await act.call())
	print("\n== %s: %s (%d ms)" % [what, "made" if made else "NOT MADE", Time.get_ticks_msec() - t])
	_check("%s was made" % what, made)
	var at_once: int = _failures
	_answers(false, "at once")
	await _frames(4)
	_answers(false, "4 frames on")
	print("  %s" % ("every kept answer the same as a fresh read" if _failures == at_once
		else "%d kept answers differ" % (_failures - at_once)))


## Every answer as the app reads it, held to a fresh read; with [param warm]
## only asked, to be kept.
func _answers(warm: bool, when: String = "") -> void:
	var scenery: Dictionary = _store.scenery
	var library: PartLibrary = _builder.library
	# The piece count.
	var counted: int = _piece_count()
	var fresh_count: int = Inventory.pieces_in(_world, library, scenery)
	# The size and weight.
	var size: ModelSize = ModelSize.of_model(_world, library, scenery, ModelSize.coming(_store))
	var fresh_size: ModelSize = ModelSize.of_bricks(_world.bricks(), library, scenery,
		_world.out_offsets())
	# The status bar's size, nothing picked.
	var picked: Dictionary = _builder.selection.duplicate()
	_builder.selection.clear()
	var status: StatusBar = _shell.status
	status.call("_show_size")
	var said_size: String = (status.get("_size") as Label).text
	# Properties' size of the model, nothing picked.
	var inspector: Inspector = _shell.inspector
	inspector.call("_refresh", false)
	var said_model: String = (inspector.get("_model_size") as Label).text
	# The outliner's header (folded) or its tree (open).
	var outliner: Outliner = _shell.outliner
	outliner.call("_refresh", false)
	var header: String = (outliner.get("_count") as Label).text
	var tree_said: String = str(outliner.get("_shown_base"))
	# The index, the frames and the hand's plans.
	var paths: PackedStringArray = _assemblies.paths()
	_assemblies.call("_index")
	var under: Dictionary = _assemblies.get("_under")
	var frames: Dictionary = _assemblies.frames_now()
	var laid: String = _laid_words(_assemblies.call("_copies_laid", _nested))
	var nested_ids: Array = Array(_assemblies.ids_under(_nested))
	var ask: String = _assemblies.locked_in_copies(nested_ids)
	# The model's own baseplates, which Properties' floor reads whenever
	# nothing is picked.
	var floor_layer: FloorLayer = _main.get("_floor")
	var plates: Array = Array(floor_layer.own_plates())
	plates.sort()
	# Properties' colours of the part picked alone. Not while it is in hand:
	# a part in hand picked again lets the hand go (Builder._living_selection,
	# as a session's pick by number does), and the put back after it found
	# nothing to put back (liftframe2's run, on pre261 and on its own).
	var in_hand: bool = _world.in_hand(_part)
	var colours: String = ""
	if not in_hand:
		_pick({_part: true})
		inspector.call("_refresh", false)
		colours = _inspector_words(inspector)
		_pick(picked)
	if warm:
		return
	var tag: String = " (%s)" % when
	_check("piece count %d = %d afresh%s" % [counted, fresh_count, tag], counted == fresh_count)
	_check("size and weight %s = %s afresh%s" % [_size_words(size), _size_words(fresh_size), tag],
		_size_words(size) == _size_words(fresh_size))
	_check("status bar's size \"%s\" = \"%s\" afresh%s" % [said_size, fresh_size.words(), tag],
		said_size == fresh_size.words())
	var model_lines := PackedStringArray()
	if not fresh_size.is_empty():
		model_lines = PackedStringArray([fresh_size.studs_words(), fresh_size.centimetre_words(),
			fresh_size.weight_words()])
		if fresh_size.left_out > 0:
			model_lines.append(fresh_size.left_out_words())
	# Under the studio's frame Properties are put away (Inspector.put_away) and
	# say nothing: the model's size is the status line's, held above.
	if inspector.get("_open") and not inspector.compact and not inspector.put_away:
		_check("Properties' model size = afresh%s" % tag, said_model == "\n".join(model_lines))
	if outliner.get("_open") and outliner.is_visible_in_tree():
		_check("outliner's tree = the tree afresh%s" % tag,
			tree_said.begins_with(str(outliner.call("_state_of", _assemblies.tree()))))
	else:
		_check("outliner's header \"%s\" = afresh%s" % [header, tag],
			header == Counted.of(fresh_count, "part"))
	var walked: Dictionary = _walk()
	var fresh_paths := PackedStringArray(walked.keys())
	fresh_paths.sort()
	_check("%d paths = %d afresh%s" % [paths.size(), fresh_paths.size(), tag], paths == fresh_paths)
	var wrong: PackedStringArray = []
	for path: String in walked:
		var kept: Array = under.get(path, [])
		var mine: PackedInt64Array = []
		for brick: BrickWorld.Brick in kept:
			mine.append(brick.id)
		if mine != PackedInt64Array(walked[path]):
			wrong.append("%s (%d kept, %d afresh)" % [path, mine.size(), (walked[path] as Array).size()])
	for path: String in under:
		if not walked.has(path):
			wrong.append("%s kept, gone afresh" % path)
	_check("the index: every path's parts in order = afresh%s%s" % [tag,
		"" if wrong.is_empty() else ": " + ", ".join(wrong.slice(0, 4))], wrong.is_empty())
	var fresh_frames: Dictionary = _assemblies.file_frames()
	_check("the copies' frames (%d) = afresh%s" % [frames.size(), tag],
		_frames_words(frames) == _frames_words(fresh_frames))
	_assemblies.set("_copies_key", [])
	_assemblies.set("_plan", {})
	var fresh_laid: String = _laid_words(_assemblies.call("_copies_laid", _nested))
	_check("how %s's copies lie on it = afresh%s" % [_nested, tag], laid == fresh_laid)
	_assemblies.set("_copies_key", [])
	_assemblies.set("_plan", {})
	var fresh_ask: String = _assemblies.locked_in_copies(nested_ids)
	_check("the lift's ask of the copies \"%s\" = afresh%s" % [ask, tag], ask == fresh_ask)
	var fresh_plates: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and floor_layer.is_ground_plate(brick):
			fresh_plates.append(brick.id)
	fresh_plates.sort()
	_check("the model's own baseplates %s = %s afresh%s" % [plates, fresh_plates, tag],
		plates == fresh_plates)
	if in_hand:
		return
	_pick({_part: true})
	inspector.set("_shown", "")
	inspector.call("_refresh", false)
	var fresh_colours: String = _inspector_words(inspector)
	_pick(picked)
	_check("Properties' colour of the part \"%s\" = afresh%s" % [colours.get_slice("\n", 0), tag],
		colours == fresh_colours)


## Path -> the ids under it in the model's order, walked afresh.
func _walk() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var path: String = ""
		for segment: String in Assemblies.segments(Assemblies.path_of(brick)):
			path = Assemblies.join(path, segment)
			if not out.has(path):
				out[path] = []
			(out[path] as Array).append(brick.id)
	return out


func _size_words(size: ModelSize) -> String:
	return "%s %d parts %d left out %.3f g top %.3f" % [size.box, size.parts, size.left_out,
		size.grams, size.body_top]


func _frames_words(frames: Dictionary) -> String:
	var keys: Array = frames.keys()
	keys.sort()
	var out := PackedStringArray()
	for key: Variant in keys:
		out.append("%s=%s" % [key, var_to_str(frames[key])])
	return "\n".join(out)


func _laid_words(laid: Variant) -> String:
	var out := PackedStringArray()
	for entry: Variant in laid as Array:
		var row: Array = entry
		var fit: Dictionary = row[1] if row.size() > 1 and row[1] is Dictionary else {}
		var clear: Array = (row[2] as Dictionary).keys() if row.size() > 2 and row[2] is Dictionary else []
		clear.sort()
		out.append("%s %s %s %s %s %s" % [row[0], fit.get("at"), fit.get("mirrored"),
			fit.get("score"), clear, row.slice(3)])
	return "\n".join(out)


func _inspector_words(inspector: Inspector) -> String:
	return "%s\n%s\n%s" % [(inspector.get("_colour") as Label).text,
		(inspector.get("_title") as Label).text, (inspector.get("_ids") as Label).text]


## The selection made [param ids] in place: whoever holds the builder's
## selection keeps holding it.
func _pick(ids: Dictionary) -> void:
	_builder.selection.clear()
	for brick_id: Variant in ids:
		_builder.selection[brick_id] = true


func _ids() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		out[brick.id] = true
	return out


## Inventory.pieces_of_model as the app asks it, in either form: with the
## history's depth (pre261) or without (since liftframe2).
func _piece_count() -> int:
	var args: Array = [_world, _builder.library, _store.scenery]
	for method: Dictionary in (Inventory as Script).get_script_method_list():
		if str(method["name"]) == "pieces_of_model" and (method["args"] as Array).size() == 4:
			args.append(_builder.history_depth())
	return int((Inventory as Script).callv("pieces_of_model", args))


# -- the model (liftframe_probe's) --------------------------------------------------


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


func _open_text(text: String) -> int:
	_main.call("clear_model")
	await _frames(4)
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress(text, "model")
	bar.opened.emit(int(opened.get("placed", 0)))
	return int(opened.get("placed", 0))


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
