## Pictures of a model's pitched roof, for a person judging whether its two
## halves meet at the ridge and rest along their length (owner, 12-07: the
## AI-built sets' roofs "don't physically work nor sit flat"). As the app's own
## camera takes them, without rulers:
##
##   gpu xvfb-run -a godot --path . --resolution 1600x900 \
##     --script src/dev/roof_views.gd -- --model=X.mpd --pictures=PREFIX
##
## Writes PREFIX_hero.png (the three-quarter view), PREFIX_side.png (square on
## to the roof's slope), PREFIX_back.png (the opposite three-quarter),
## PREFIX_roof.png (the roof close, from above a corner), PREFIX_ridge.png (the
## roof close from its gable end, along the ridge: a slit between the halves is
## sky in it) and PREFIX_below.png (the roof close from below, with every part
## under its eaves left out: what each half rests on, and light through a slit).
## The roof is the parts turned off the grid (hinged halves) and what stands
## among them; its ridge runs along the axis they are turned about.
extends SceneTree


func _initialize() -> void:
	_run()


func _arg(prefix: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix + "="):
			return a.substr(prefix.length() + 1)
	return ""


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	var world: BrickWorld = null
	var last: int = -1
	var steady: int = 0
	for _n: int in 3000:
		await process_frame
		world = main.get("_world")
		if world == null:
			continue
		var count: int = world.brick_count()
		if count > 1 and count == last:
			steady += 1
			if steady > 60:
				break
		else:
			steady = 0
		last = count
	if world == null or world.brick_count() < 2:
		print("no model")
		quit(1)
		return
	for _n: int in 30:
		await process_frame
	var prefix: String = _arg("--pictures")
	var library: PartLibrary = world.library
	var bounds: AABB = main.call("_built_bounds")

	# The roof: the two groups of parts leaning opposite ways about one level
	# axis (a palm's tilted trunk leans one way alone), the most parts between them.
	var boxes: Dictionary = {}
	var leans: Dictionary = {}    ## "x|deg" or "z|deg" -> [ids]
	for brick: BrickWorld.Brick in world.bricks():
		var mesh: Lbm.PartMesh = library.mesh_for(brick.part_id)
		if mesh == null:
			continue
		boxes[brick.id] = (brick.transform * mesh.bounds).abs()
		var basis: Basis = brick.transform.basis.orthonormalized()
		if _square(basis):
			continue
		var up: Vector3 = basis.y
		for column: Vector3 in [basis.x, basis.z]:
			if absf(column.y) > absf(up.y):
				up = column
		if up.y < 0.0:
			up = -up
		if up.y < 0.2 or up.y > 0.985:
			continue
		var key: String = ""
		if absf(up.x) < 0.02:
			key = "x|%d" % roundi(rad_to_deg(atan2(up.z, up.y)))
		elif absf(up.z) < 0.02:
			key = "z|%d" % roundi(rad_to_deg(atan2(up.x, up.y)))
		else:
			continue
		if not leans.has(key):
			leans[key] = []
		(leans[key] as Array).append(brick.id)
	var best: Array = []
	var ridge: Vector3 = Vector3.RIGHT
	for one: String in leans:
		for other: String in leans:
			var a: PackedStringArray = one.split("|")
			var b: PackedStringArray = other.split("|")
			if a[0] != b[0] or a[1].to_int() <= 0 or absi(a[1].to_int() + b[1].to_int()) > 3:
				continue
			var both: Array = (leans[one] as Array) + (leans[other] as Array)
			if both.size() > best.size():
				best = both
				ridge = Vector3.RIGHT if a[0] == "x" else Vector3.BACK
	var roof := AABB()
	for i: int in best.size():
		roof = boxes[best[i]] if i == 0 else roof.merge(boxes[best[i]])
	if best.is_empty():
		print("no two roof halves leaning opposite ways: the top half framed")
		roof = AABB(Vector3(bounds.position.x, bounds.get_center().y, bounds.position.z),
			Vector3(bounds.size.x, bounds.size.y * 0.5, bounds.size.z))
	var eave: float = roof.position.y
	# What stands among the roof's parts (a ridge cap, a gable's top) is in its box.
	roof = roof.grow(10.0)
	var across: Vector3 = Vector3.BACK if ridge == Vector3.RIGHT else Vector3.RIGHT
	print("bricks %d bounds %s roof %s ridge along %s eave %.0f" % [
		world.brick_count(), bounds, roof, "x" if ridge == Vector3.RIGHT else "z", eave])

	# Under the eaves, left out for the picture from below.
	var under: Dictionary = {}
	for id: int in boxes:
		if (boxes[id] as AABB).end.y < eave - 2.0:
			under[id] = true

	var shot := ModelShot.new()
	shot.give_up_after = 120.0
	shot.rulers = false
	main.add_child(shot)
	var scenery: Dictionary = (main.get("_store") as ModelStore).scenery
	var views: Array = [
		["hero", "corner", scenery, AABB()],
		["side", "front" if ridge == Vector3.RIGHT else "right", scenery, AABB()],
		["back", "far corner", scenery, AABB()],
		["roof", "corner", scenery, roof],
	]
	for view: Array in views:
		var image: Image = await shot.take(world, view[1], view[2], view[3])
		_save(image, prefix, view[0])
	# Along the ridge from its gable end, a little above it and to one side,
	# so the cap's line runs away into the picture.
	var reach: float = bounds.size.length() * 2.0
	await shot.take(world, "front", scenery, roof)
	_save(await _from(shot, ridge + Vector3.UP * 0.22 + across * 0.12, roof, reach), prefix, "ridge")
	var cut: Dictionary = scenery.duplicate()
	cut.merge(under)
	await shot.take(world, "front", cut, roof)
	_save(await _from(shot, across * 0.55 + Vector3.DOWN * 0.7 + ridge * 0.45, roof, reach), prefix, "below")
	quit(0)


func _save(image: Image, prefix: String, name: String) -> void:
	if image == null:
		print("  no picture for %s" % name)
		return
	var path: String = "%s_%s.png" % [prefix, name]
	image.save_png(path)
	print("  wrote %s %dx%d" % [path, image.get_width(), image.get_height()])


static func _square(basis: Basis) -> bool:
	for column: Vector3 in [basis.x, basis.y, basis.z]:
		if maxf(absf(column.x), maxf(absf(column.y), absf(column.z))) < 0.995:
			return false
	return true


## The staged copy from a direction ModelShot's names do not have, framed on
## box as ModelShot frames its close looks.
func _from(shot: ModelShot, direction: Vector3, box: AABB, reach: float) -> Image:
	var camera: Camera3D = shot.get("_camera")
	var viewport: SubViewport = shot.get("_viewport")
	var d: Vector3 = direction.normalized()
	var centre: Vector3 = box.get_center()
	camera.position = centre + d * reach
	camera.look_at(centre, Vector3.BACK if absf(d.y) > 0.95 else Vector3.UP)
	var across: Vector3 = camera.global_transform.basis.x
	var up: Vector3 = camera.global_transform.basis.y
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for i: int in 8:
		var at: Vector3 = (box.get_endpoint(i) - centre)
		var flat := Vector2(at.dot(across), at.dot(up))
		low = low.min(flat)
		high = high.max(flat)
	var middle: Vector2 = (low + high) * 0.5
	camera.position += across * middle.x + up * middle.y
	camera.size = maxf(maxf(high.x - low.x, high.y - low.y) * 1.08, 40.0)
	camera.far = maxf(camera.far, reach * 3.0)
	camera.current = true
	for _try: int in 15:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		for _n: int in 6:
			await process_frame
		await GpuFence.finished()
		var texture: ViewportTexture = viewport.get_texture()
		if texture == null:
			continue
		var image: Image = texture.get_image()
		if image != null and not ModelShot._is_blank(image):
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			return image
	return null
