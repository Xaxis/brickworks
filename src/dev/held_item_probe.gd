## A figure whose held thing is in the way stands with empty hands, and
## says why; it is never dropped whole for it, nor without a word.
##
##   godot --headless --path . --script src/dev/held_item_probe.gd [-- --pictures=DIR]
##
## The Ideas designers lost whole figures to add_minifig's "Not placed:
## something is in the way" where only what a hand held was: the farmer's
## sack against a horse, the miller's against a leaf plate (ideas2, designs/
## mill FINDINGS.txt §7). For the sack they held (10169), a 1 x 1
## plate is stood where the held thing goes and nowhere the figure's own
## parts do (worked out here first, and said if it cannot be): the figure
## must be placed, its parts without the held one, the answer must name the
## held part and the plate it runs into, and the world must hold the figure.
## A plate in the figure's own way still refuses it.
extends SceneTree

const STUD := 20.0
const PLATE := 8.0

var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _assistant: Assistant
var _failed: int = 0
var _passed: int = 0
## --pictures=DIR: the figure stood with empty hands and its answer, in DIR.
var _pictures: String = ""


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("FAIL: no catalogue")
		quit(1)
		return
	_world = BrickWorld.new()
	_world.library = _library
	get_root().add_child(_world)
	_builder = Builder.new()
	_builder.world = _world
	_builder.library = _library
	get_root().add_child(_builder)
	_assistant = Assistant.new()
	_assistant.library = _library
	_assistant.world = _world
	_assistant.builder = _builder
	get_root().add_child(_assistant)
	await process_frame
	await SetKnowledge.ensure(_builder)
	await _held_in_the_way("10169")
	await _figure_in_the_way()
	print("held item probe: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _clear() -> void:
	_assistant.clear_built()
	_world.clear()
	_builder.lattice.clear()


func _put(part: String, at: Transform3D) -> int:
	var id: int = _world.add_brick(part, 15, at)
	_builder.register(id, part, at)
	return id


## A 6 x 6 plate to stand on, the figure's spot on it, and its parts.
func _stage(args: Dictionary) -> Array:
	_clear()
	# A part's origin is its top: the plate's top at a plate up, where y 1 is.
	_put("3958", Transform3D(Basis.IDENTITY, Vector3(60, PLATE, 60)))
	var made: Array = FigureTool.figure_for(args, _library)
	var parts: Array[Dictionary] = FigureTool.parts_of(made[0], _library)
	var x: float = float(args["x"])
	var z: float = float(args["z"])
	var at: Transform3D = _builder.settle_figure(Vector3((x + 1.0) * STUD, 0.0, (z + 0.5) * STUD), 0)
	at.origin.y = float(args["y"]) * PLATE
	return [parts, at]


## Where a 1 x 1 plate stands in the held part's way and nowhere in the
## figure's own: its transform, or null. Tried at the held part's corners
## and middle, so no turn in the hand takes it clear.
func _blocker_for(parts: Array[Dictionary], at: Transform3D) -> Variant:
	var held: Dictionary = {}
	var empty: Array[Dictionary] = []
	for item: Dictionary in parts:
		if FigureTool.HELD_BY_BAR.has(str(item["slot"])):
			held = item
		else:
			empty.append(item)
	if held.is_empty():
		return null
	var mesh: Lbm.PartMesh = _library.mesh_for(str(held["part"]))
	var box: AABB = ((at * (held["at"] as Transform3D)) * mesh.bounds).abs()
	var tries: Array[Vector3] = [box.get_center()]
	for k: int in 8:
		tries.append(box.get_center().lerp(box.get_endpoint(k), 0.7))
	for point: Vector3 in tries:
		var cell := Vector3(floorf(point.x / STUD) * STUD + 10.0,
			floorf(point.y / PLATE) * PLATE, floorf(point.z / STUD) * STUD + 10.0)
		var where := Transform3D(Basis.IDENTITY, cell)
		var id: int = _put("3024", where)
		var bare_fits: bool = _builder.figure_fits(empty, at)
		var around: Array = FigureTool._model_near(_library, _world, at)
		var fits: Callable = func(trial: Array[Dictionary]) -> bool:
			return _builder.figure_fits(trial, at) and FigureTool._held_clear_of(_library, trial,
				at, around)
		var whole_fits: bool = fits.call(FigureTool.turned_to_fit(_library, parts, fits))
		_world.remove_brick(id)
		_builder.lattice.release(id)
		if bare_fits and not whole_fits:
			return where
	return null


func _held_in_the_way(held: String) -> void:
	var args: Dictionary = {"name": "Holder %s" % held, "x": 2, "z": 2, "y": 1,
		"facing": "+z", "headwear": "none", "accessory": held}
	var staged: Array = _stage(args)
	var where: Variant = _blocker_for(staged[0], staged[1])
	if where == null:
		_say(false, "", "%s: no spot found where only the held part is in the way" % held)
		return
	var plate: int = _put("3024", where)
	var said: String = str(await _assistant.use_tool("add_minifig", args))
	print("    %s" % said.left(500))
	var stood: Array = []
	var holds: bool = false
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.group.begins_with("Holder"):
			stood.append(brick.part_id)
			holds = holds or brick.part_id == held
	_say(said.begins_with("Placed") and stood.size() >= 6 and not holds,
		"%s in the way: the figure stands (%d parts) without it" % [held, stood.size()],
		"%s in the way: not stood with empty hands (parts %s): %s" % [held, stood, said.left(300)])
	_say(said.contains("empty hands") and said.contains(held) and said.contains("#%d 3024" % plate),
		"%s in the way: the answer names it and the plate it runs into" % held,
		"%s in the way: the answer does not say why (%s)" % [held, said.left(400)])
	if not _pictures.is_empty():
		DirAccess.make_dir_recursive_absolute(_pictures)
		var store := ModelStore.new()
		store.world = _world
		store.library = _library
		store.builder = _builder
		store.keeps = false
		store.save_file(_pictures.path_join("empty_hands.ldr"), "Empty hands")
		var line: FileAccess = FileAccess.open(_pictures.path_join("empty_hands.txt"), FileAccess.WRITE)
		line.store_string(said + "\n")
		line.close()


## A plate where the figure's own body goes still refuses it, held thing or
## none: only what is held is let go.
func _figure_in_the_way() -> void:
	var args: Dictionary = {"name": "Blocked", "x": 2, "z": 2, "y": 1, "facing": "+z",
		"headwear": "none", "accessory": "4497"}
	var staged: Array = _stage(args)
	var at: Transform3D = staged[1]
	var head := Transform3D(Basis.IDENTITY, at.origin + Vector3(0, 6 * PLATE, 0))
	var plate: int = _put("3024", Transform3D(Basis.IDENTITY,
		Vector3(floorf(head.origin.x / STUD) * STUD + 10.0, head.origin.y, floorf(head.origin.z / STUD) * STUD + 10.0)))
	var said: String = str(await _assistant.use_tool("add_minifig", args))
	_say(said.begins_with("Not placed") and said.contains("#%d 3024" % plate),
		"a plate in the figure's own way still refuses it, naming the plate",
		"a plate in the figure's own way: %s" % said.left(300))


func _say(ok: bool, good: String, bad: String) -> void:
	if ok:
		_passed += 1
		print("PASS: " + good)
	else:
		_failed += 1
		print("FAIL: " + bad)
