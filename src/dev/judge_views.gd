## The pictures Brickify's picture judge is shown (tools/bench/brickify_judge.py): a build's
## front and corner as the assistant's own camera takes them (bench_views.gd), and with
## --judge_source the model it was laid from, in the build's own frame, by the same camera
## framed on the build, so the judge sets each beside the other at one size.
##
##   gpu xvfb-run -a godot --display-driver x11 --path . --resolution 1600x900 \
##     --script src/dev/judge_views.gd -- --model=BUILD.ldr --views_out=PREFIX [--views=front,corner] \
##     [--judge_source=MODEL_FILE --judge_frame=frame.json --judge_placed=ARM.json] [--judge_only_source]
##
## Writes PREFIX_{view}.png for the build and, with --judge_source, PREFIX_source_{view}.png.
## frame.json (brickify_bench.gd) takes the file's units into the build's LDU; ARM.json's
## "placed" says where the bench laid each part, so the frame the app opened the build in is
## found from its parts (the same bricks, read back from the .ldr) and the model put there too.
extends SceneTree


func _initialize() -> void:
	_run()


func _arg(prefix: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix + "="):
			return a.substr(prefix.length() + 1)
	return ""


func _has(flag: String) -> bool:
	return OS.get_cmdline_user_args().has(flag)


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
	if world == null:
		print("no world")
		quit(1)
		return
	print("bricks %d" % world.brick_count())
	for _n: int in 30:
		await process_frame
	var shot := ModelShot.new()
	shot.give_up_after = 120.0
	# No ruler: the judge compares the build with its model, not sizes in studs.
	shot.rulers = false
	main.add_child(shot)
	var prefix: String = _arg("--views_out")
	var views: PackedStringArray = (_arg("--views") if not _arg("--views").is_empty()
		else "front,corner").split(",", false)
	var scenery: Dictionary = (main.get("_store") as ModelStore).scenery
	var wrote: int = 0
	if not _has("--judge_only_source"):
		for view: String in views:
			wrote += int(await _take(shot, world, view, scenery, "%s_%s.png" % [prefix, view]))
	if not _arg("--judge_source").is_empty():
		var source: Node3D = _source(world, main)
		if source == null:
			quit(1)
			return
		# The camera is framed on the build's parts (staged as before); the
		# stage is hidden and the model drawn in its place.
		if shot.get("_stage") == null:
			await shot.take(world, views[0], scenery, AABB())
		(shot.get("_stage") as Node3D).visible = false
		shot.drawn_with = source
		for view: String in views:
			wrote += int(await _take(shot, world, view, scenery, "%s_source_%s.png" % [prefix, view]))
	print("wrote %d" % wrote)
	quit(0 if wrote > 0 else 1)


func _take(shot: ModelShot, world: BrickWorld, view: String, scenery: Dictionary, path: String) -> bool:
	var image: Image = await shot.take(world, view, scenery, AABB())
	if image == null:
		print("  no picture for %s" % path)
		return false
	image.save_png(path)
	print("  wrote %s %dx%d" % [path, image.get_width(), image.get_height()])
	return true


## The model file as a node in the world's frame: frame.json into the bench's frame, then the
## bench's frame into the one the app opened the .ldr in, found by its parts' places.
func _source(world: BrickWorld, main: Node) -> Node3D:
	var path: String = _arg("--judge_source")
	var frame: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_arg("--judge_frame")))
	var arm: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_arg("--judge_placed")))
	var read: Dictionary = MeshFilePicker.read_path(path)
	var mesh: MeshFile = MeshFile.read(read["bytes"], path.get_file(), read["extras"])
	if not mesh.error.is_empty():
		print("source: %s" % mesh.error)
		return null
	var t: Array = frame["turn"]
	var turn := Basis(Vector3(t[0], t[3], t[6]), Vector3(t[1], t[4], t[7]), Vector3(t[2], t[5], t[8]))
	var corner := Vector3(frame["corner"][0], frame["corner"][1], frame["corner"][2])
	var shift := Vector3(frame["shift"][0], 0.0, frame["shift"][2])
	var s: float = float(frame["scale"]) * 20.0
	# File units into the bench's LDU (brickify_bench.py's to_ldu).
	var to_bench := Transform3D(turn.scaled(Vector3(s, s, s)), (shift * 20.0) - corner * s)
	# The bench's frame into the world's: the parts' middles in each, every axis tried either way.
	var placed := PackedVector3Array()
	for one: Array in arm["placed"]:
		var m: Array = one[2]
		placed.append(Vector3(m[3], m[7], m[11]))
	# The workspace's baseplate is no part of the build (ModelShot leaves it out too).
	var scenery: Dictionary = (main.get("_store") as ModelStore).scenery
	var laid := PackedVector3Array()
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id):
			laid.append(brick.transform.origin)
	var best := Transform3D.IDENTITY
	var miss: float = INF
	for sx: float in [1.0, -1.0]:
		for sy: float in [1.0, -1.0]:
			for sz: float in [1.0, -1.0]:
				var flip := Basis.from_scale(Vector3(sx, sy, sz))
				var a := _box(placed, flip)
				var b := _box(laid, Basis.IDENTITY)
				var off: float = (a.size - b.size).length()
				if off < miss:
					miss = off
					best = Transform3D(flip, b.position - a.position)
	print("source: %d triangles, %d parts placed, %d bricks laid, frame off by %.1f LDU, %s" % [
		mesh.triangle_count(), placed.size(), laid.size(), miss, best])
	var node := MeshInstance3D.new()
	node.mesh = _mesh_of(mesh)
	node.transform = best * to_bench
	return node


static func _box(points: PackedVector3Array, flip: Basis) -> AABB:
	var box := AABB(flip * points[0], Vector3.ZERO)
	for p: Vector3 in points:
		box = box.expand(flip * p)
	return box


## The file's triangles with its own colours: a surface per texture, its corners' colours
## times the texture, both sides drawn (a file's winding is its maker's).
static func _mesh_of(mesh: MeshFile) -> ArrayMesh:
	var out := ArrayMesh.new()
	var by_texture: Dictionary = {}
	for t: int in mesh.triangle_count():
		var which: int = mesh.texture_of[t]
		if which >= mesh.textures.size():
			which = -1
		# An Array, not a PackedInt32Array: a packed array is copied out of the dictionary.
		if not by_texture.has(which):
			by_texture[which] = []
		(by_texture[which] as Array).append(t)
	for which: int in by_texture:
		var tris: Array = by_texture[which]
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var colours := PackedColorArray()
		var uvs := PackedVector2Array()
		for t: int in tris:
			for k: int in 3:
				points.append(mesh.positions[3 * t + k])
				normals.append(mesh.normals[3 * t + k])
				colours.append(mesh.colours[3 * t + k])
				uvs.append(mesh.uvs[3 * t + k])
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colours
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.roughness = 0.6
		if which >= 0:
			var image: Image = mesh.textures[which].duplicate()
			if image.is_compressed():
				image.decompress()
			image.generate_mipmaps()
			material.albedo_texture = ImageTexture.create_from_image(image)
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		out.surface_set_material(out.get_surface_count() - 1, material)
	return out
