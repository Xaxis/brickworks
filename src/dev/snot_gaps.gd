extends SceneTree
## Where a model's turned sides leave it in no part: each of its studs and
## plates no part fills with its sides turned that the build with them
## upright fills, said by why. Laid step by step as Brickify.build lays it,
## so what the lay leaves is told from what the mend takes out.
##
##   godot --headless --path . --script src/dev/snot_gaps.gd -- SPEC ...
##   SPEC is bunny:STUDS[:one] (brickify_probe's bunny; one: blue, one colour), block:STUDS
##   (brickify_probe's turned block) or FILE:STUDS:UP
##
## Each line: cells, share of the model, why. "Cut off" is a piece of the core
## beside a shell taken out before the check (Shapes.Plan.cut_off,
## caps_apart), said by where it is against the nearest shell and whether
## the shell gave it back; "a shell's plate" is the shell's and no part of
## it is there.

var _library: PartLibrary
var _checker: Assistant


func _initialize() -> void:
	_run()


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	var world := BrickWorld.new()
	world.library = _library
	root.add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	root.add_child(builder)
	_checker = Assistant.new()
	_checker.library = _library
	_checker.world = world
	_checker.builder = builder
	await process_frame
	for id: String in Brickify.parts_needed(_library):
		_library.mesh_for(id)
	for spec: String in OS.get_cmdline_user_args():
		var bits: PackedStringArray = spec.split(":")
		var mesh: MeshFile
		var options := Brickify.Options.new()
		options.studs = int(bits[1])
		if bits[0] == "bunny":
			var obj: String = BrickifySamples.to_obj(BrickifySamples.bunny())
			mesh = MeshFile.read(obj.to_utf8_buffer(), "bunny.obj")
			if bits.size() > 2 and bits[2] == "one":
				options.colours = "one"
				options.colour = 1
		elif bits[0] == "block":
			mesh = _block()
		else:
			var read: Dictionary = MeshFilePicker.read_path(bits[0])
			mesh = MeshFile.read(read["bytes"], bits[0].get_file(), read["extras"])
			options.up = bits[2]
		var built_covered := PackedByteArray()
		if OS.get_environment("GAPS_BUILD") != "":
			var built: Dictionary = Brickify.build(mesh, options, _checker)
			var report: Dictionary = built.get("report", {})
			if built.has("model"):
				built_covered = Brickify._covered(built["grid"], built["model"], _checker,
					int((report.get("stand", {}) as Dictionary).get("lift", 0)))
			print("BUILD %s: %d parts, %.2f%% in a part, %d mended, stand %s, bond %s, propped %s, lost %s" % [spec,
				(built["model"] as Assistant.Model).placements.size() if built.has("model") else 0,
				100.0 * float(report.get("coverage", 0.0)), int(report.get("mended", 0)),
				str(report.get("stand", {}).get("why", "")), str(report.get("bond", "")),
				str(report.get("propped", "")), str((report.get("lost", {}) as Dictionary).get("regions", []).size())])
		var turned: Dictionary = _lay(mesh, options)
		var upright_options: Brickify.Options = options.copied()
		upright_options.snot = false
		var upright: Dictionary = _lay(mesh, upright_options)
		_tell(spec, turned, upright)
		_cells(turned, upright, built_covered)
		_maps(turned)
	print("snot_gaps: done")
	quit(0)


## brickify_probe's turned block: a slab twelve units by sixteen tall and four
## thick, turned 30 degrees about its up, so no side is square to x or z.
func _block() -> MeshFile:
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(12, 0), Vector2(12, 16), Vector2(0, 16)]
	var mesh := MeshFile.new()
	mesh.name = "prism"
	mesh.up = "+Y"
	var triangles: Array = []
	for n: int in range(1, outline.size() - 1):
		triangles.append([Vector3(outline[0].x, outline[0].y, 4), Vector3(outline[n].x, outline[n].y, 4),
			Vector3(outline[n + 1].x, outline[n + 1].y, 4)])
		triangles.append([Vector3(outline[0].x, outline[0].y, 0), Vector3(outline[n + 1].x, outline[n + 1].y, 0),
			Vector3(outline[n].x, outline[n].y, 0)])
	for n: int in outline.size():
		var a: Vector2 = outline[n]
		var b: Vector2 = outline[(n + 1) % outline.size()]
		triangles.append([Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(b.x, b.y, 4)])
		triangles.append([Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 4), Vector3(a.x, a.y, 4)])
	var turn := Basis(Vector3.UP, deg_to_rad(30.0))
	for corners: Array in triangles:
		var normal: Vector3 = ((corners[1] as Vector3) - corners[0]).cross((corners[2] as Vector3)
			- corners[0]).normalized()
		for corner: Vector3 in corners:
			mesh.positions.append(turn * corner)
			mesh.normals.append(turn * normal)
			mesh.colours.append(Color.WHITE)
			mesh.uvs.append(Vector2.ZERO)
		mesh.texture_of.append(-1)
	return mesh


## Laid as Brickify.build lays it: what is covered before and after the mend.
func _lay(mesh: MeshFile, options: Brickify.Options) -> Dictionary:
	var grid: Brickify.Grid = Brickify.voxelise(mesh, options, _library)
	var shape: Dictionary = Brickify.pattern(grid, options)
	var trouble: Array = []
	var made: Array = Shapes.lay(shape, trouble, _library)
	var last: Dictionary = Shapes.last.duplicate()
	last["_cuts"] = [[0, shape.get("cubes", {})]] + (shape.get("cube_phases", []) as Array)
	var model := Assistant.Model.new()
	var shells_only := Assistant.Model.new()
	for raw: Dictionary in made:
		var one: Dictionary = raw
		if one.has("panel"):
			var tile: Dictionary = _checker._panel(one, str(one["panel"]))
			one.erase("panel")
			if not tile.is_empty():
				model.placements.append(Assistant.Placement.from_dict(tile))
		var placement := Assistant.Placement.from_dict(one)
		model.placements.append(placement)
		if bool(one.get("_shell", false)):
			shells_only.placements.append(placement)
	Brickify.made_colours(model, options, _library)
	var before: PackedByteArray = Brickify._covered(grid, model, _checker)
	var boxes: Array = []
	for p: Assistant.Placement in shells_only.placements:
		var part: Lbm.PartMesh = _library.mesh_for(p.part)
		if part != null:
			boxes.append(_checker._transform(p, part) * part.bounds)
	var report: Dictionary = Brickify.mend(model, _checker)
	var after: PackedByteArray = Brickify._covered(grid, model, _checker)
	return {"grid": grid, "before": before, "after": after, "mended": int(report.get("mended", 0)),
		"parts": model.placements.size(), "last": last, "boxes": boxes}


func _count(grid: Brickify.Grid, covered: PackedByteArray) -> int:
	var n: int = 0
	for i: int in covered.size():
		if grid.state[i] == 1 and covered[i] == 1:
			n += 1
	return n


func _tell(spec: String, turned: Dictionary, upright: Dictionary) -> void:
	var grid: Brickify.Grid = turned["grid"]
	var cells: int = grid.cells
	print("GAPS %s: %d cells; turned %.2f%% in a part before the mend, %.2f%% after (%d mended, %d parts); upright %.2f%%, %.2f%% (%d mended, %d parts)" % [
		spec, cells, 100.0 * _count(grid, turned["before"]) / cells,
		100.0 * _count(grid, turned["after"]) / cells, turned["mended"], turned["parts"],
		100.0 * _count(grid, upright["before"]) / cells, 100.0 * _count(grid, upright["after"]) / cells,
		upright["mended"], upright["parts"]])
	var last: Dictionary = turned["last"]
	var shelled: Dictionary = last.get("shelled", {})
	var cut: Dictionary = last.get("cut_cells", {})
	var given: Dictionary = last.get("given_back", {})
	var frames: Array = last.get("shell_frames", [])
	var why: Dictionary = {}
	var examples: Dictionary = {}
	var up_after: PackedByteArray = upright["after"]
	var tb: PackedByteArray = turned["before"]
	var ta: PackedByteArray = turned["after"]
	for x: int in grid.across:
		for z: int in grid.deep:
			for j: int in grid.tall:
				var i: int = grid.index(x, j, z)
				if grid.state[i] != 1 or ta[i] == 1:
					continue
				var key := Vector3i(x, j, z)
				var w: String
				if up_after[i] == 0:
					w = "upright misses it too"
				elif tb[i] == 1:
					w = "taken out by the mend"
				elif cut.has(key):
					w = "cut off (%s), %s, %s" % [cut[key], _where(key, frames),
						"given back" if given.has(key) else "the core's"]
					if OS.get_environment("GAPS_WHY") != "" and not given.has(key):
						w += ": " + _cube_why(key, last)
				elif shelled.has(key):
					var centre := Vector3((x + 0.5) * 20.0, (j + 0.5) * 8.0, (z + 0.5) * 20.0)
					var near: float = INF
					for box: AABB in turned["boxes"]:
						near = minf(near, centre.clamp(box.position, box.end).distance_to(centre))
					w = "a shell's plate, no part of it there, the nearest %s" % (
						"within 4 LDU" if near <= 4.0 else ("within 10 LDU" if near <= 10.0 else "further"))
				else:
					var beside: bool = false
					for step: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1),
							Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
						beside = beside or shelled.has(key + step)
					w = "beside a shell, no part" if beside else "elsewhere, no part"
				why[w] = int(why.get(w, 0)) + 1
				if not examples.has(w):
					examples[w] = []
				if (examples[w] as Array).size() < 6:
					(examples[w] as Array).append(key)
	var pick: String = OS.get_environment("GAPS_AT")
	if not pick.is_empty():
		var b: PackedStringArray = pick.split(",")
		var at := Vector3i(int(b[0]), int(b[1]), int(b[2]))
		print("  around %s, plates %d up, x across, z down: . air, # filled, c cut, g given back and cut, S shell's, u shell's and empty, o empty" % [str(at), at.y - 3])
		for dz: int in range(-3, 4):
			var row: String = "   "
			for j: int in range(at.y - 3, at.y + 4):
				for dx: int in range(-3, 4):
					var k := Vector3i(at.x + dx, j, at.z + dz)
					var ch: String = " "
					if k.x >= 0 and k.z >= 0 and k.x < grid.across and k.z < grid.deep and k.y >= 0 and k.y < grid.tall:
						var i: int = grid.index(k.x, k.y, k.z)
						if shelled.has(k):
							ch = "S" if ta[i] == 1 else "u"
						elif cut.has(k):
							ch = "g" if given.has(k) else "c"
						elif grid.state[i] == 1:
							ch = "#" if ta[i] == 1 else "o"
						else:
							ch = "."
					row += ("*" if k == at else ch)
				row += "  "
			print(row)
	var lines: Array = []
	for w: Variant in why:
		lines.append("  %5d %5.2f%%  %s  e.g. %s" % [why[w], 100.0 * int(why[w]) / cells, w, str(examples[w])])
	lines.sort()
	lines.reverse()
	for line: String in lines:
		print(line)
	print("  %d shells, %d plates theirs, %d given back, %d cut off; cubes %s; joined %d, cut %d" % [
		frames.size(), shelled.size(), given.size(), cut.size(), str(last.get("cubes", {})),
		int(last.get("joined_cut_off", 0)), int(last.get("cut_off", 0))])


## GAPS_CELLS="x,j,z;x,j,z": each cell's story, from the lay to the build: in the
## shape, open beside (-x +x -z +z) or over or under, the shell's or cut off
## (given back or not), the nearest shell, covered by the lay, after the mend,
## by the whole build (GAPS_BUILD), and by the upright lay.
func _cells(turned: Dictionary, upright: Dictionary, built: PackedByteArray) -> void:
	var asked: String = OS.get_environment("GAPS_CELLS")
	if asked.is_empty():
		return
	var grid: Brickify.Grid = turned["grid"]
	var last: Dictionary = turned["last"]
	var shelled: Dictionary = last.get("shelled", {})
	var cut: Dictionary = last.get("cut_cells", {})
	var given: Dictionary = last.get("given_back", {})
	for one: String in asked.split(";", false):
		var b: PackedStringArray = one.split(",")
		var key := Vector3i(int(b[0]), int(b[1]), int(b[2]))
		if key.x < 0 or key.z < 0 or key.y < 0 or key.x >= grid.across or key.z >= grid.deep \
				or key.y >= grid.tall:
			print("  CELL %s: outside the grid" % str(key))
			continue
		var i: int = grid.index(key.x, key.y, key.z)
		var opens: PackedStringArray = []
		for step: Array in [[Vector3i(-1, 0, 0), "-x"], [Vector3i(1, 0, 0), "+x"], [Vector3i(0, 0, -1), "-z"],
				[Vector3i(0, 0, 1), "+z"], [Vector3i(0, 1, 0), "up"], [Vector3i(0, -1, 0), "down"]]:
			var k: Vector3i = key + (step[0] as Vector3i)
			if k.x < 0 or k.z < 0 or k.y < 0 or k.x >= grid.across or k.z >= grid.deep or k.y >= grid.tall \
					or grid.state[grid.index(k.x, k.y, k.z)] != 1:
				opens.append(str(step[1]))
		var whose: String = "the core's"
		if shelled.has(key):
			whose = "the shell's"
		elif cut.has(key):
			whose = "cut off (%s)%s" % [str(cut[key]), ", given back" if given.has(key) else ""]
		print("  CELL %s: state %d colour %d, open %s; %s; nearest shell %s; laid %d, mended %d, built %s, upright %d" % [
			str(key), grid.state[i], grid.colour[i], ",".join(opens), whose,
			_where(key, last.get("shell_frames", [])), (turned["before"] as PackedByteArray)[i],
			(turned["after"] as PackedByteArray)[i], str(built[i]) if not built.is_empty() else "-",
			(upright["after"] as PackedByteArray)[i]])


## GAPS_MAP="x,j,z;x,j,z": round each cell, plates [x - 3, x + 3] by [j - 3,
## j + 3] by [z - 3, z + 3], whose each plate is: a letter for a core part
## the lay kept (the same letter, the same part; upper case where the lay
## covers the plate), a digit for one cut off (cut_off, caps_apart: the
## plan's cut_parts where it has them), S a shell's covered, u a shell's
## open, g given back and open, o the model's and open, . air. Then each
## part a letter or digit stands for.
func _maps(turned: Dictionary) -> void:
	var asked: String = OS.get_environment("GAPS_MAP")
	if asked.is_empty():
		return
	var grid: Brickify.Grid = turned["grid"]
	var last: Dictionary = turned["last"]
	var plan: Variant = last.get("plan")
	if not plan is Shapes.Plan:
		print("  MAP: no plan")
		return
	var shelled: Dictionary = last.get("shelled", {})
	var given: Dictionary = last.get("given_back", {})
	var ta: PackedByteArray = turned["after"]
	var whose: Dictionary = {}    ## plate -> [kind, index]
	var made: Array = (plan as Shapes.Plan).made
	for n: int in made.size():
		for p: Vector3i in Shapes.Plan.plates_of(made[n]):
			whose[p] = ["kept", n]
	var cut_parts: Array = (plan as Shapes.Plan).get("cut_parts") if (plan as Shapes.Plan).get("cut_parts") != null else []
	for n: int in cut_parts.size():
		for p: Vector3i in Shapes.Plan.plates_of(cut_parts[n]):
			whose[p] = ["cut", n]
	var letters: String = "abcdefghijklmnopqrstuvwxyz"
	for one: String in asked.split(";", false):
		var b: PackedStringArray = one.split(",")
		var at := Vector3i(int(b[0]), int(b[1]), int(b[2]))
		var names: Dictionary = {}    ## [kind, index] -> letter
		var cuts: Dictionary = {}
		print("  MAP %s, plates %d to %d left to right, x across each, z down" % [str(at), at.y - 3, at.y + 3])
		for dz: int in range(-3, 4):
			var row: String = "   "
			for j: int in range(at.y - 3, at.y + 4):
				for dx: int in range(-3, 4):
					var k := Vector3i(at.x + dx, j, at.z + dz)
					var ch: String = " "
					if k.x >= 0 and k.z >= 0 and k.x < grid.across and k.z < grid.deep and k.y >= 0 \
							and k.y < grid.tall:
						var i: int = grid.index(k.x, k.y, k.z)
						var w: Variant = whose.get(k)
						if w != null and str(w[0]) == "kept":
							if not names.has(w[1]):
								names[w[1]] = letters[names.size() % 26]
							ch = str(names[w[1]])
							if ta[i] == 1:
								ch = ch.to_upper()
						elif w != null:
							if not cuts.has(w[1]):
								cuts[w[1]] = str(cuts.size() % 10)
							ch = str(cuts[w[1]])
						elif shelled.has(k):
							ch = "S" if ta[i] == 1 else "u"
						elif given.has(k) and ta[i] == 0:
							ch = "g"
						elif grid.state[i] == 1:
							ch = "#" if ta[i] == 1 else "o"
						else:
							ch = "."
					row += ("*" if k == at and ch == "." else ch)
				row += "  "
			print(row)
		for n: Variant in names:
			print("    %s: %s" % [names[n], _said_part(made[n])])
		for n: Variant in cuts:
			print("    %s: cut %s" % [cuts[n], _said_part(cut_parts[n])])


func _said_part(one: Dictionary) -> String:
	var flags: PackedStringArray = []
	for key: Variant in one:
		if str(key).begins_with("_") and one[key] is bool and bool(one[key]):
			flags.append(str(key))
	return "%s colour %s at %s,%s,%s rot %s h %s cells %s %s %s" % [one.get("part"), one.get("color"), one.get("x"),
		one.get("y"), one.get("z"), one.get("rot"), one.get("_h", 1), str(one.get("_cells", [])),
		" ".join(flags), str(one.get("_why_cut", ""))]


## Where cell [param key] is against the nearest shell, in its frame: in its
## box, behind it (between it and the core), past its face, over or under it,
## at its end, or off a corner.
func _where(key: Vector3i, frames: Array) -> String:
	var best: String = "no shell near"
	var best_d: int = 1 << 30
	for frame: Dictionary in frames:
		var facing: Vector2i = frame["facing"]
		var lt: Vector2i = Shapes.Plan._lane(Vector2i(key.x, key.z), facing, frame["along"])
		var face: int = frame["face"]
		var deep: int = ceili(float(frame["depth"]) / Shapes.PLATES_PER_STUD)
		var top: int = frame["top"]
		var bottom: int = top - roundi(float(frame["rows"]) * Shapes.PLATES_PER_STUD)
		var da: int = maxi(0, maxi(int(frame["a0"]) - lt.x, lt.x - (int(frame["a1"]) - 1)))
		var dt: int = maxi(0, maxi(face - lt.y, lt.y - (face + deep - 1)))
		var dj: int = maxi(0, maxi(bottom - key.y, key.y - (top - 1)))
		var d: int = da + dt + dj
		if d >= best_d:
			continue
		best_d = d
		if d == 0:
			best = "in its box"
		elif da == 0 and dj == 0:
			best = "behind it" if lt.y < face else "past its face"
		elif da == 0 and dt == 0:
			best = "over it" if key.y >= top else "under it"
		elif dj == 0 and dt == 0:
			best = "at its end"
		else:
			best = "off its corner"
	return best


## The cube [param key] is in at the cut whose cube was asked, and why it
## stayed upright; or "in no cube facing out".
func _cube_why(key: Vector3i, last: Dictionary) -> String:
	var whys: Dictionary = {}
	for one: Array in last.get("cubes_why", []):
		whys[Vector3i(int(one[0]), int(one[1]), int(one[2]))] = str(one[3])
	var out: PackedStringArray = []
	for cut: Array in last.get("_cuts", []):
		var phase: int = cut[0]
		var c := Vector3i(floori(key.x / 2.0), floori((key.y - phase) / 5.0), floori(key.z / 2.0))
		if (cut[1] as Dictionary).has(c):
			out.append("%d:%s" % [phase, whys.get(Vector3i(c.x, c.y * 5 + phase, c.z), "?")])
	return "in no cube facing out" if out.is_empty() else ",".join(out)
