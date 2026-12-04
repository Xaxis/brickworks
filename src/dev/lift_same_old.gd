extends Assemblies
## Assemblies as pre261 (eb1d2204a) had the lift's ask of the copies, kept
## beside the app's to prove 04bac5909 answers as it did (reds376,
## liftsame_probe and the probes run with LIFTSAME=1, src/dev/lift_same.gd):
## locked_in_copies, _index and _any_copied verbatim from eb1d2204a, every
## other method the app's. Never used by the app.


func locked_in_copies(ids: Array) -> String:
	if builder.locked.is_empty() or ids.is_empty():
		return ""
	var lifting: Dictionary = {}
	for brick_id: Variant in ids:
		lifting[int(brick_id)] = true
	_index()
	# Each level asked once, and each level's parts paired in one go, as the
	# follow pairs them: Orthanc lifted whole asks each sub-model once, where
	# asking a part at a time read its sub-model once a part.
	var whole: Dictionary = {}
	var round_it: Dictionary = {}
	var by_level: Dictionary = {}
	for brick_id: int in lifting:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick == null or scenery.has(brick_id):
			continue
		var own: String = path_of(brick)
		if not round_it.has(own):
			var up: String = own
			while not up.is_empty() and _all_of(up, lifting, whole):
				up = parent_of(up)
			round_it[own] = up
		var level: String = round_it[own]
		if level.is_empty():
			continue
		if not by_level.has(level):
			by_level[level] = []
		(by_level[level] as Array).append({"part": brick.part_id, "color": brick.color_code,
			"at": brick.transform, "id": brick_id})
	for level: String in by_level:
		for copy: Array in _copies_laid(level):
			var other: String = copy[0]
			var twins: Dictionary = _laid_on(by_level[level], _read_then(other), copy[1])
			for twin: int in twins.values():
				if builder.locked.has(twin) and not lifting.has(twin):
					var held: BrickWorld.Brick = world.get_brick(twin)
					return lock_words(other, held.part_id if held != null else "")
	return ""


func _index() -> void:
	var model: Array = _model()
	if _indexed and (_passing > 0 or model == _indexed_as):
		return
	_indexed = true
	_indexed_as = model
	_under.clear()
	for brick: BrickWorld.Brick in world.bricks():
		if scenery.has(brick.id):
			continue
		var path: String = ""
		for segment: String in segments(path_of(brick)):
			path = join(path, segment)
			var listed: Variant = _under.get(path)
			if listed == null:
				listed = []
				_under[path] = listed
			(listed as Array).append(brick)


func _any_copied(asked: Array) -> bool:
	var own: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id):
			own[path_of(brick)] = true
	var every: Dictionary = {}
	for at: String in own:
		var path: String = ""
		for segment: String in segments(at):
			path = join(path, segment)
			every[path] = true
	for path: String in asked:
		var name: String = definition(leaf(path))
		for other: String in every:
			if other == path or within(other, path) or within(path, other):
				continue
			if definition(leaf(other)) == name:
				return true
	return false
