extends SceneTree
## Brickify measured on models from outside, against a plain stack of
## bricks. For docs/BRICKIFY.md: each model at each size laid three ways —
##
##   smooth  Brickify as the panel lays it (slopes, curves, tiles, sideways
##           studs), checked and mended;
##   plain   Brickify with Surface set to plain bricks and plates;
##   greedy  what the simplest converters make: the same measured model cut
##           into whole bricks (a stud across, a brick tall), each course
##           covered greedily by the largest standard brick of one colour
##           that fits, studs up, courses turned alternately. Not mended.
##   upright smooth with its sides laid studs up (Options.snot false): what
##           SNOT is measured against. Only where a job's "arms" names it.
##
## Each is checked as check_design checks a design, and weighed (Balance).
## What it writes, for tools/bench/brickify_bench.py to measure likeness:
##
##   OUT/palette.json                  the colours Brickify may lay, RGB
##   OUT/parts/<id>.f32, <id>.json     a part's triangles in its own frame
##   OUT/<slug>/source.f32             the model's triangles, file units
##   OUT/<slug>/colour.f32             its surface colour, sampled: x y z r g b
##   OUT/<slug>/<studs>/frame.json     file units into the build's LDU
##   OUT/<slug>/<studs>/<arm>.json     the check, the counts, the times, and
##                                     every part with its transform
##   OUT/<slug>/<studs>/<arm>.ldr      the build, to look at or verify
##
##   godot --headless --path . --script src/dev/brickify_bench.gd -- JOBS.json OUT
##
## JOBS.json: {"models": [{"slug", "file", "up", "sizes": [24, 48]}]}.

const ARMS: PackedStringArray = ["smooth", "plain", "greedy"]
## Every arm a job may name, in the order laid.
const ALL_ARMS: PackedStringArray = ["smooth", "upright", "plain", "greedy"]
const COLOUR_SAMPLES := 250000

var _library: PartLibrary
var _checker: Assistant
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _out: String = ""
## Part id -> "curved", "sloped" or "tile": what it does on a surface.
var _kind: Dictionary = {}
var _written: Dictionary = {}


func _initialize() -> void:
	_run()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		print("usage: -- JOBS.json OUTDIR")
		quit(2)
		return
	var jobs: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	_out = args[1]
	DirAccess.make_dir_recursive_absolute(_out.path_join("parts"))
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	_world = BrickWorld.new()
	_world.library = _library
	root.add_child(_world)
	_builder = Builder.new()
	_builder.world = _world
	_builder.library = _library
	root.add_child(_builder)
	_checker = Assistant.new()
	_checker.library = _library
	_checker.world = _world
	_checker.builder = _builder
	_store = ModelStore.new()
	_store.world = _world
	_store.library = _library
	_store.builder = _builder
	_store.keeps = false
	await process_frame
	_kinds()
	var palette: Array = []
	for code: int in Brickify.PALETTE:
		var known: PartLibrary.BrickColor = _library.color(code)
		palette.append({"code": code, "name": known.name,
			"rgb": [known.rgb.r, known.rgb.g, known.rgb.b]})
	_write_json(_out.path_join("palette.json"), palette)
	for job: Dictionary in (jobs as Dictionary).get("models", []):
		await _model(job)
	print("brickify_bench: done")
	quit(0)


## What each part Brickify lays does on a surface, as brickify_probe sorts them.
func _kinds() -> void:
	for entry: Array in Shapes.Plan.SLOPES:
		for id: Variant in [entry[3], entry[4]]:
			if not str(id).is_empty():
				_kind[str(id)] = "curved" if entry[0] == "curved" else "sloped"
	for entry: Array in Shapes.Plan.INVERTED:
		for id: Variant in [entry[3], entry[4]]:
			if not str(id).is_empty():
				_kind[str(id)] = "sloped"
	for id: Variant in Patterns.WEDGES + Shapes.EDGE_PLATES + Shapes.EDGE_BRICKS:
		_kind[str(id)] = "sloped"
	for id: Variant in Shapes.ROUND_PLATES + Shapes.ROUND_BRICKS:
		_kind[str(id)] = "curved"
	for entry: Array in Shapes.TOPS:
		_kind[str(entry[2])] = "tile"
	for id: Variant in Assistant.PANELS.values():
		_kind[str(id)] = "tile"


func _model(job: Dictionary) -> void:
	var slug: String = str(job["slug"])
	var path: String = str(job["file"])
	var dir: String = _out.path_join(slug)
	DirAccess.make_dir_recursive_absolute(dir)
	var t0: int = Time.get_ticks_msec()
	var mesh: MeshFile = _read(path)
	var read_ms: int = Time.get_ticks_msec() - t0
	if not mesh.error.is_empty():
		print("%s: %s" % [slug, mesh.error])
		_write_json(dir.path_join("error.json"), {"error": mesh.error})
		return
	var up: String = str(job.get("up", mesh.up))
	print("%s: %d triangles, %s, up %s, read in %d ms" % [slug, mesh.triangle_count(),
		"coloured" if mesh.coloured else "no colour", up, read_ms])
	var source := FileAccess.open(dir.path_join("source.f32"), FileAccess.WRITE)
	source.store_buffer(mesh.positions.to_byte_array())
	source.close()
	_samples(mesh, dir.path_join("colour.f32"))
	_write_json(dir.path_join("source.json"), {"triangles": mesh.triangle_count(),
		"coloured": mesh.coloured, "up": up, "read_ms": read_ms,
		"file": path.get_file()})
	for studs: Variant in job.get("sizes", [24, 48]):
		await _size(mesh, up, int(studs), dir.path_join(str(int(studs))), slug,
			PackedStringArray(job.get("arms", ARMS)))
		var outside: Dictionary = (job.get("outside", {}) as Dictionary).get(str(int(studs)), {})
		if not str(outside.get("file", "")).is_empty():
			await _outside(outside, int(studs), dir.path_join(str(int(studs))), slug)


func _size(mesh: MeshFile, up: String, studs: int, dir: String, slug: String,
		arms: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var grid: Brickify.Grid = null
	for arm: String in ALL_ARMS:
		if not arms.has(arm):
			continue
		var options := Brickify.Options.new()
		options.studs = studs
		options.up = up
		options.smooth = arm != "plain"
		options.snot = arm != "upright"
		var model: Assistant.Model
		var info: Dictionary = {"arm": arm, "studs": studs}
		# How far a stand lifts the model, plates.
		var lift: int = 0
		# What the build said it left out, for where each region it lost went.
		var said_out: Array = []
		var t0: int = Time.get_ticks_msec()
		var cpu0: int = _cpu_ms()
		if arm == "greedy":
			var t1: int = Time.get_ticks_msec()
			if grid == null:
				grid = Brickify.voxelise(mesh, options, _library)
			var measured: int = Time.get_ticks_msec() - t1
			var t2: int = Time.get_ticks_msec()
			model = _greedy(grid, mesh.name)
			info["ms"] = {"measure": measured, "lay": Time.get_ticks_msec() - t2, "check": 0}
			info["mended"] = 0
		else:
			var result: Dictionary = Brickify.build(mesh, options, _checker)
			if result.has("error"):
				print("  %s %d %s: %s" % [slug, studs, arm, result["error"]])
				_write_json(dir.path_join("%s.json" % arm), {"error": result["error"]})
				continue
			model = result["model"]
			grid = result["grid"]
			var report: Dictionary = result["report"]
			said_out = report.get("left_out", [])
			info["ms"] = result["ms"]
			info["mended"] = int(report.get("mended", 0))
			info["coverage"] = float(report.get("coverage", 0.0))
			info["tied"] = int(report.get("tied", 0))
			info["recoloured"] = int(report.get("recoloured", 0))
			info["thin"] = grid.thin
			info["joined"] = (report.get("joined", []) as Array).size()
			info["left_out"] = (report.get("left_out", []) as Array).size()
			info["lost_share"] = float((report.get("lost", {}) as Dictionary).get("share", 0.0))
			info["lost_regions"] = ((report.get("lost", {}) as Dictionary).get("regions", []) as Array).size()
			info["said"] = Brickify.said(result)
			info["cubes"] = Shapes.last.get("cubes", {})
			# How many times the lay was laid again with cubes refused, and the
			# plates refused at the end (Shapes.lay).
			info["relays"] = int(Shapes.last.get("relays", 0))
			info["refused_plates"] = int(Shapes.last.get("refused", 0))
			# Laid again about a joint past its load beside a turned side, and
			# what that came to (Brickify.build).
			info["refused_about"] = report.get("refused_about", {})
			# Which cubes faced out, and which were laid on their side: where
			# a steep face not turned lies (brickify_bench.py faces).
			# Each [x / 2, its foot plate, z / 2], and the way it faces.
			var asked: Array = []
			for cut: Array in [[0, grid.cubes]] + grid.cube_phases:
				# Not the cuts a stud across: their cubes are not on this lattice,
				# and what they turn is in cubes_turned by the cubes of it they lie in.
				if cut.size() > 2:
					continue
				for key: Variant in cut[1]:
					var c: Vector3i = key
					var way: Vector2i = (cut[1] as Dictionary)[key]
					asked.append([c.x, c.y * Brickify.CUBE_PLATES + int(cut[0]), c.z, way.x, way.y])
			info["cubes_asked"] = asked
			var turned: Array = []
			for c: Variant in Shapes.last.get("cubes_kept", []):
				turned.append([(c as Vector3i).x, (c as Vector3i).y, (c as Vector3i).z])
			info["cubes_turned"] = turned
			info["cubes_why"] = Shapes.last.get("cubes_why", [])
			# The stand, by its parts (indices now) and how far it lifts the
			# model: brickify_bench.py lines the model up again and leaves the
			# stand out of the likeness, which is of the model.
			var stand: Dictionary = report.get("stand", {})
			if not stand.is_empty():
				var indices: Array = []
				for placement: Variant in stand.get("placements", []):
					var at: int = model.placements.find(placement)
					if at >= 0:
						indices.append(at)
				var rect: Rect2i = stand["rect"]
				info["stand"] = {"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
					"why": str(stand["why"]), "parts": indices,
					"lift_ldu": int(stand.get("lift", 0)) * 8}
			# The turned sides' fringes, where a build has them, as cubes_turned.
			var fringes: Array = []
			var by_phase: Variant = grid.get("cube_fringes")
			if by_phase is Dictionary:
				for phase: Variant in by_phase:
					for key: Variant in (by_phase as Dictionary)[phase]:
						var c: Vector3i = key
						fringes.append([c.x, c.y * Brickify.CUBE_PLATES + int(phase), c.z])
			info["cubes_fringe"] = fringes
			lift = int(stand.get("lift", 0))
		info["total_ms"] = Time.get_ticks_msec() - t0
		# The CPU the build took, every thread of it, over the same span: what the
		# box's load moves least, and none of the bench's own measures below (round
		# 29's teapot spent 11% more CPU than pre261 after its build was timed,
		# loading the facet brick's mesh here to measure colours).
		info["cpu_ms"] = _cpu_ms() - cpu0 if cpu0 >= 0 else -1
		# Measured once the time is taken.
		if arm != "greedy":
			info["colour"] = _colour_off(grid, model, lift)
			info["under"] = _under(grid, model, lift, (info.get("stand", {}) as Dictionary).get("parts", []))
			info["lost_detail"] = _lost_detail(grid, model, lift, said_out)
		if arm == "greedy":
			info["coverage"] = Brickify.coverage(grid, model, _checker)
		if not FileAccess.file_exists(dir.path_join("frame.json")):
			_write_json(dir.path_join("frame.json"), _frame(mesh, up, studs, grid))
		info["grid"] = [grid.across, grid.tall, grid.deep]
		info["cells"] = grid.cells
		await _record(model, info, dir.path_join(arm), slug)


## The model's colours on its show face against the colours laid there, cell
## by cell: each cell of the model open to the air beside it, over it, or
## under it off the ground, and the part whose box holds the cell's middle
## (of two, the one whose own middle is nearer), as [method Brickify.coverage]
## finds a cell filled. A part turned on its side is a stud wide up the side,
## two and a half plates, and the sixteenth round's fringe laid a truck's
## mirror in its cab's green; no other measure saw it. {"faces", "covered",
## "off", "share" (off over covered), and [covered, off] for "side" (open
## beside it), "turned" and "upright" (by the part there), "cells": each
## cell off, [x, j, z, the model's colour, the part's, 1 if turned], and
## "bare": each cell of the show face no part covers, [x, j, z]}.
func _colour_off(grid: Brickify.Grid, model: Assistant.Model, lift: int) -> Dictionary:
	var total: int = grid.state.size()
	var laid := PackedInt32Array()
	laid.resize(total)
	laid.fill(-1)
	var on_side := PackedByteArray()
	on_side.resize(total)
	var nearest := PackedFloat32Array()
	nearest.resize(total)
	nearest.fill(INF)
	# The ways each cell of the model opens to the air (bits: -x +x -z +z up
	# down); a cell shows the part seen from there.
	var opens := PackedByteArray()
	opens.resize(total)
	for x: int in grid.across:
		for z: int in grid.deep:
			for j: int in grid.tall:
				var i: int = grid.index(x, j, z)
				if grid.state[i] != 1:
					continue
				opens[i] = (1 if _open(grid, x - 1, j, z) else 0) | (2 if _open(grid, x + 1, j, z) else 0) \
					| (4 if _open(grid, x, j, z - 1) else 0) | (8 if _open(grid, x, j, z + 1) else 0) \
					| (16 if _open(grid, x, j + 1, z) else 0) | (32 if j > 0 and _open(grid, x, j - 1, z) else 0)
	for placement: Assistant.Placement in model.placements:
		var part: Lbm.PartMesh = _library.mesh_for(placement.part)
		if part == null:
			continue
		var box: AABB = _checker._transform(placement, part) * part.bounds
		box.position.y -= lift * 8.0
		var middle: Vector3 = box.get_center()
		var turned: int = 0 if placement.face == "up" or placement.face == "down" else 1
		for x: int in range(maxi(0, roundi(box.position.x / 20.0)), mini(grid.across, roundi(box.end.x / 20.0))):
			for z: int in range(maxi(0, roundi(box.position.z / 20.0)), mini(grid.deep, roundi(box.end.z / 20.0))):
				for j: int in range(maxi(0, floori(box.position.y / 8.0)), mini(grid.tall, ceili(box.end.y / 8.0))):
					var centre: float = (j + 0.5) * 8.0
					if centre < box.position.y or centre > box.end.y - 3.9:
						continue
					var i: int = grid.index(x, j, z)
					if grid.state[i] != 1 or opens[i] == 0:
						continue
					# Of the parts whose box holds the cell's middle, the one that
					# reaches nearest the face it opens on is the one seen there: a
					# tile on a turned plate's studs, not the plate behind it, which
					# the middles alone chose where the plate's was nearer along.
					var o: int = opens[i]
					var reach: float = INF
					if o & 1:
						reach = minf(reach, box.position.x - x * 20.0)
					if o & 2:
						reach = minf(reach, (x + 1) * 20.0 - box.end.x)
					if o & 4:
						reach = minf(reach, box.position.z - z * 20.0)
					if o & 8:
						reach = minf(reach, (z + 1) * 20.0 - box.end.z)
					if o & 16:
						reach = minf(reach, (j + 1) * 8.0 - box.end.y)
					if o & 32:
						reach = minf(reach, box.position.y - j * 8.0)
					var gap: float = maxf(reach, 0.0) * 1000.0 \
						+ Vector3((x + 0.5) * 20.0, centre, (z + 0.5) * 20.0).distance_to(middle)
					if gap < nearest[i]:
						nearest[i] = gap
						laid[i] = placement.color
						on_side[i] = turned
	var faces: int = 0
	var covered: int = 0
	var off: int = 0
	var side := [0, 0]
	var by_kind := [[0, 0], [0, 0]]
	var cells: Array = []
	# The show face no part covers, [x, j, z]: set beside the base build's, a part
	# it lays at the model's outline that this one leaves out (a truck's mirror).
	var bare: Array = []
	for x: int in grid.across:
		for z: int in grid.deep:
			for j: int in grid.tall:
				var i: int = grid.index(x, j, z)
				if grid.state[i] != 1:
					continue
				var beside: bool = _open(grid, x + 1, j, z) or _open(grid, x - 1, j, z) \
					or _open(grid, x, j, z + 1) or _open(grid, x, j, z - 1)
				if not beside and not _open(grid, x, j + 1, z) and not (j > 0 and _open(grid, x, j - 1, z)):
					continue
				faces += 1
				if laid[i] < 0:
					bare.append([x, j, z])
					continue
				covered += 1
				var wrong: int = 1 if laid[i] != grid.colour[i] else 0
				off += wrong
				if beside:
					side[0] += 1
					side[1] += wrong
				var kind: Array = by_kind[on_side[i]]
				kind[0] += 1
				kind[1] += wrong
				if wrong == 1:
					cells.append([x, j, z, grid.colour[i], laid[i], on_side[i]])
	return {"faces": faces, "covered": covered, "off": off,
		"share": float(off) / float(maxi(covered, 1)), "side": side,
		"upright": by_kind[0], "turned": by_kind[1], "cells": cells, "bare": bare}


## The parts laid outside the model: no stud or plate of a part's box in a
## cell of the model's own (or hollowed out of it), nor a cell beside or over
## or under one. A prop to the ground under a plane's wing, which the source
## never stands on. A part at the outline, a turned tile on its side or a
## slope over it, is in or beside a cell of it, as the lattice rounds it, and
## not counted. The stand's parts ([param stand]) are not counted: they are
## laid under it on purpose; nor are those in or by the cells the measuring
## added to join a piece of the model apart from the rest (a pillar, a
## bridge), counted as "joins". {"parts": how many outside, "below": of them
## under a column the model has, "beside": in a column it has nothing in,
## "joins", "list": [part, x, plate, z] of the first 40}.
func _under(grid: Brickify.Grid, model: Assistant.Model, lift: int, stand: Array) -> Dictionary:
	var low := PackedInt32Array()
	low.resize(grid.across * grid.deep)
	low.fill(1 << 20)
	for x: int in grid.across:
		for z: int in grid.deep:
			for j: int in grid.tall:
				var i: int = grid.index(x, j, z)
				if grid.state[i] == 1 and (grid.added.is_empty() or grid.added[i] != 2):
					low[x * grid.deep + z] = j
					break
	var below: int = 0
	var beside: int = 0
	var joins: int = 0
	var listed: Array = []
	for n: int in model.placements.size():
		if stand.has(n):
			continue
		var placement: Assistant.Placement = model.placements[n]
		var part: Lbm.PartMesh = _library.mesh_for(placement.part)
		if part == null:
			continue
		var box: AABB = _checker._transform(placement, part) * part.bounds
		box.position.y -= lift * 8.0
		var own: int = 0
		var joined: int = 0
		var under: int = 0
		for x: int in range(roundi(box.position.x / 20.0), maxi(roundi(box.end.x / 20.0),
				roundi(box.position.x / 20.0) + 1)):
			for z: int in range(roundi(box.position.z / 20.0), maxi(roundi(box.end.z / 20.0),
					roundi(box.position.z / 20.0) + 1)):
				var inside: bool = x >= 0 and z >= 0 and x < grid.across and z < grid.deep
				var column: int = low[x * grid.deep + z] if inside else 1 << 20
				for j: int in range(roundi(box.position.y / 8.0), maxi(roundi(box.end.y / 8.0),
						roundi(box.position.y / 8.0) + 1)):
					for near: Vector3i in [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
							Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
						var at := Vector3i(x, j, z) + near
						if at.x < 0 or at.z < 0 or at.y < 0 or at.x >= grid.across \
								or at.z >= grid.deep or at.y >= grid.tall:
							continue
						var i: int = grid.index(at.x, at.y, at.z)
						if grid.state[i] == 1 or grid.state[i] == 3:
							if not grid.added.is_empty() and grid.added[i] == 2:
								joined += 1
							else:
								own += 1
					if j < column and column != 1 << 20:
						under += 1
		if own > 0:
			continue
		if joined > 0:
			joins += 1
			continue
		if under > 0:
			below += 1
		else:
			beside += 1
		if listed.size() < 40:
			listed.append([placement.part, roundi(placement.x), roundi(placement.y) - lift,
				roundi(placement.z)])
	return {"parts": below + beside, "below": below, "beside": beside, "joins": joins,
		"list": listed}


## Whether the cell at [param x], [param j], [param z] is air: outside the
## grid, or a cell of no model (nor of a piece apart that was left out).
## This process's CPU time so far, user and system, all its threads, ms: from
## /proc/self/stat (Linux, ticks of 10 ms); -1 where there is none.
func _cpu_ms() -> int:
	var stat := FileAccess.open("/proc/self/stat", FileAccess.READ)
	if stat == null:
		return -1
	var line: String = stat.get_line()
	# Fields after the name, which is in brackets and may hold spaces: utime is
	# the 14th field of the line and stime the 15th, the 12th and 13th after it.
	var after: PackedStringArray = line.substr(line.rfind(")") + 2).split(" ")
	if after.size() < 13:
		return -1
	return (int(after[11]) + int(after[12])) * 10


## Each region of the model no part fills, down to six cells (Brickify's own
## "lost" says only those a hundredth of the model or more), with what it is
## and where it went: {"regions": the 16 largest, each {"cells", "low",
## "high" ([x, plate, z] in the grid), "where", "thin" (cells the measuring
## added for a part thinner than a stud), "join" (cells it added to join a
## piece apart), "inner" (cells with the model on every side), "said" (the
## build's own left-out line whose parts were there: why it took them out;
## empty where it never laid any)}, "more" (regions past the 16),
## "crumbs" (cells in regions under six)}. What round forty-nine measured
## each model's losses by: Objaverse's moon, laid and taken out, against
## a sliver under a turned side never laid.
func _lost_detail(grid: Brickify.Grid, model: Assistant.Model, lift: int, said_out: Array) -> Dictionary:
	var covered: PackedByteArray = Brickify._covered(grid, model, _checker, lift)
	var seen := PackedByteArray()
	seen.resize(grid.state.size())
	var regions: Array = []
	var crumbs: int = 0
	for start: int in grid.state.size():
		if grid.state[start] != 1 or covered[start] == 1 or seen[start] == 1:
			continue
		var region := PackedInt32Array([start])
		seen[start] = 1
		var n: int = 0
		while n < region.size():
			for next: int in Brickify._faces(grid, region[n]):
				if grid.state[next] == 1 and covered[next] == 0 and seen[next] == 0:
					seen[next] = 1
					region.append(next)
			n += 1
		if region.size() < 6:
			crumbs += region.size()
			continue
		var low := Vector3i(1 << 20, 1 << 20, 1 << 20)
		var high := -low
		var thin: int = 0
		var join: int = 0
		var inner: int = 0
		var column: int = grid.tall * grid.deep
		for i: int in region:
			var at := Vector3i(i / column, i % grid.tall, (i / grid.tall) % grid.deep)
			low = low.min(at)
			high = high.max(at)
			if not grid.added.is_empty():
				thin += 1 if grid.added[i] == 1 else 0
				join += 1 if grid.added[i] == 2 else 0
			var shut: bool = true
			for next: int in Brickify._faces(grid, i):
				shut = shut and grid.state[next] == 1
			inner += 1 if shut and Brickify._faces(grid, i).size() == 6 else 0
		# The build's left-out lines are in the model's plates, a stand's lift
		# over the grid's.
		var why: String = ""
		for one: Variant in said_out:
			if not one is Dictionary or not (one as Dictionary).has("parts"):
				continue
			var a: Vector3i = (one as Dictionary)["low"]
			var b: Vector3i = (one as Dictionary)["high"]
			a.y -= lift
			b.y -= lift
			if a.x <= high.x and b.x >= low.x and a.y <= high.y and b.y >= low.y and a.z <= high.z \
					and b.z >= low.z:
				why = "%d parts: %s" % [int(one["parts"]), str(one["why"])]
				break
		regions.append({"cells": region.size(), "low": [low.x, low.y, low.z], "high": [high.x, high.y, high.z],
			"where": Brickify.where_on(grid, low, high), "thin": thin, "join": join, "inner": inner,
			"said": why})
	regions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["cells"]) > int(b["cells"]))
	return {"regions": regions.slice(0, 16), "more": maxi(0, regions.size() - 16), "crumbs": crumbs}


func _open(grid: Brickify.Grid, x: int, j: int, z: int) -> bool:
	if x < 0 or z < 0 or j < 0 or x >= grid.across or z >= grid.deep or j >= grid.tall:
		return true
	return grid.state[grid.index(x, j, z)] == 0 or grid.state[grid.index(x, j, z)] == 2


## An outside tool's build of the same model at the same scale, read as a
## file a person opens, then checked and measured as ours are. Its frame is
## its own: brickify_bench.py lines it up with the model ("align").
func _outside(outside: Dictionary, studs: int, dir: String, slug: String) -> void:
	var text: String = FileAccess.get_file_as_string(str(outside["file"]))
	var opened: Dictionary = _store.open_text(text, slug)
	for _n: int in 3:
		await process_frame
	var model: Assistant.Model = _checker._model_from_world()
	_world.clear()
	_builder.lattice.clear()
	_checker.forget_built()
	var seconds: float = float(outside.get("seconds", 0.0))
	var info: Dictionary = {"arm": "outside", "studs": studs, "mended": 0,
		"ms": {"measure": 0, "lay": roundi(seconds * 1000.0), "check": 0},
		"total_ms": roundi(seconds * 1000.0),
		"opened": {"placed": int(opened.get("placed", 0)), "missing": opened.get("missing_ids", {}),
			"error": str(opened.get("error", ""))},
		"grid": [0, 0, 0], "cells": 0, "align": true}
	await _record(model, info, dir.path_join("outside"), slug)


## The model in whole bricks: a cell a stud across and a brick tall is in
## where the middle of its middle plate is in, its colour the one most of
## its plates have; each course covered greedily, largest brick first, by
## bricks of one colour, the long way turned on every other course.
func _greedy(grid: Brickify.Grid, title: String) -> Assistant.Model:
	var model := Assistant.Model.new()
	model.name = title
	var courses: int = grid.tall / 3
	for k: int in courses:
		var colour_of := PackedInt32Array()
		colour_of.resize(grid.across * grid.deep)
		colour_of.fill(-1)
		for x: int in grid.across:
			for z: int in grid.deep:
				var middle: int = grid.index(x, 3 * k + 1, z)
				if grid.state[middle] != 1:
					continue
				var votes: Dictionary = {}
				for j: int in range(3 * k, 3 * k + 3):
					var i: int = grid.index(x, j, z)
					if grid.state[i] == 1 and grid.colour[i] >= 0:
						votes[grid.colour[i]] = int(votes.get(grid.colour[i], 0)) + 1
				var best: int = grid.colour[middle]
				for c: Variant in votes:
					if int(votes[c]) > int(votes.get(best, 0)):
						best = int(c)
				colour_of[x * grid.deep + z] = best if best >= 0 else grid.dominant
		var taken := PackedByteArray()
		taken.resize(grid.across * grid.deep)
		# Long way across on even courses, along on odd ones: the table lists
		# each size across first, so odd courses read each pair the other way.
		var sizes: Array = []
		for n: int in range(0, Shapes.CORE_BRICKS.size()):
			sizes.append(Shapes.CORE_BRICKS[n])
		if k % 2 == 1:
			sizes = []
			var n: int = 0
			while n < Shapes.CORE_BRICKS.size():
				var one: Array = Shapes.CORE_BRICKS[n]
				var next: Array = Shapes.CORE_BRICKS[n + 1] if n + 1 < Shapes.CORE_BRICKS.size() else []
				if not next.is_empty() and next[2] == one[2]:
					sizes.append(next)
					sizes.append(one)
					n += 2
				else:
					sizes.append(one)
					n += 1
		for z: int in grid.deep:
			for x: int in grid.across:
				var here: int = x * grid.deep + z
				if colour_of[here] < 0 or taken[here] == 1:
					continue
				var c: int = colour_of[here]
				for entry: Array in sizes:
					var w: int = int(entry[0])
					var d: int = int(entry[1])
					if x + w > grid.across or z + d > grid.deep:
						continue
					var fits: bool = true
					for a: int in w:
						for b: int in d:
							var cell: int = (x + a) * grid.deep + z + b
							if taken[cell] == 1 or colour_of[cell] != c:
								fits = false
								break
						if not fits:
							break
					if not fits:
						continue
					for a: int in w:
						for b: int in d:
							taken[(x + a) * grid.deep + z + b] = 1
					model.placements.append(Assistant.Placement.from_dict({"part": entry[2],
						"color": c, "x": x, "y": 3 * k, "z": z, "rot": entry[3]}))
					break
	return model


## File units into the build's own LDU, as Brickify.voxelise measures:
## turned to stand up, from its corner, scaled to the studs asked for and
## centred on its studs; 20 LDU a stud each way.
func _frame(mesh: MeshFile, up: String, studs: int, grid: Brickify.Grid) -> Dictionary:
	var turn: Basis = Brickify.turn_for(up)
	var box: AABB = Brickify._turned_bounds(mesh, turn)
	var shift := Vector3((grid.across - box.size.x * grid.scale) / 2.0, 0.0,
		(grid.deep - box.size.z * grid.scale) / 2.0)
	return {"turn": [turn.x.x, turn.y.x, turn.z.x, turn.x.y, turn.y.y, turn.z.y,
			turn.x.z, turn.y.z, turn.z.z],
		"corner": [box.position.x, box.position.y, box.position.z],
		"scale": grid.scale, "shift": [shift.x, shift.y, shift.z], "studs": studs,
		"grid": [grid.across, grid.tall, grid.deep]}


func _record(model: Assistant.Model, info: Dictionary, stem: String, slug: String) -> void:
	var t0: int = Time.get_ticks_msec()
	var report: Dictionary = _checker._check(model, true, true)
	info["check_ms"] = Time.get_ticks_msec() - t0
	info["parts"] = model.placements.size()
	info["ok"] = bool(report.get("ok", false))
	info["pieces"] = int(report.get("pieces", 0))
	info["loose"] = int(report.get("loose", 0))
	info["summary"] = str(report.get("summary", ""))
	info["problem_kinds"] = report.get("kinds", [])
	info["floating"] = (report.get("floating", []) as Array).size()
	var balance: Balance.Report = report.get("balance")
	if balance != null:
		info["balance"] = {"grams": balance.grams, "margin": balance.margin,
			"tilt": balance.tilt, "bridges": balance.joints.size(), "over": balance.over,
			"adrift": balance.adrift, "stands": balance.stands()}
		# Each joint past its working load: what hangs on what, on how many studs.
		var over: Array = []
		for joint: Balance.JointLoad in balance.joints:
			if joint.ratio > 1.0:
				var held: Assistant.Placement = model.placements[joint.held_by] \
					if joint.held_by >= 0 and joint.held_by < model.placements.size() else null
				var beyond: Assistant.Placement = model.placements[joint.beyond] \
					if joint.beyond >= 0 and joint.beyond < model.placements.size() else null
				over.append({"beyond": joint.beyond_part, "held_by": joint.held_part,
					"beyond_face": beyond.face if beyond != null else "",
					"held_face": held.face if held != null else "", "studs": joint.studs,
					"grams": joint.grams, "ratio": joint.ratio, "hangs": joint.hangs,
					"at": [joint.at.x, joint.at.y, joint.at.z]})
		info["balance"]["over_joints"] = over
	var counts: Dictionary = {"curved": 0, "sloped": 0, "tile": 0, "plain": 0, "sideways": 0}
	var colours: Dictionary = {}
	var lots: Dictionary = {}
	var no_element: Dictionary = {}
	var placed: Array = []
	var lattice := BrickLattice.new()
	var at_of: Array = []
	# The model's own surface: a stand's tiles are not the model's top.
	var stand: Dictionary = {}
	for index: Variant in (info.get("stand", {}) as Dictionary).get("parts", []):
		stand[int(index)] = true
	for index: int in model.placements.size():
		var p: Assistant.Placement = model.placements[index]
		var part: Lbm.PartMesh = _library.mesh_for(p.part)
		if part == null:
			at_of.append(Transform3D())
			continue
		var at: Transform3D = _checker._transform(p, part)
		at_of.append(at)
		lattice.occupy_boxes(index + 1, _builder.boxes_for(part, at))
		if not stand.has(index):
			var kind: String = str(_kind.get(p.part, "plain"))
			counts[kind] = int(counts[kind]) + 1
			if p.face != "up":
				counts["sideways"] = int(counts["sideways"]) + 1
		colours[p.color] = true
		var lot: String = "%s/%d" % [p.part, p.color]
		lots[lot] = int(lots.get(lot, 0)) + 1
		# By the number the part has today: Shapes lays 3023, which LDraw
		# moved to 3023b, and the element list knows only 3023b.
		if _library.element_for(_library.resolve(p.part), p.color).is_empty():
			no_element[lot] = true
		_part_file(p.part, part)
		var b: Basis = at.basis
		var o: Vector3 = at.origin
		placed.append([p.part, p.color, [b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y,
			b.x.z, b.y.z, b.z.z, o.z]])
	# Studs left showing on top, and what the top of each stud of the plan is.
	var bare: int = 0
	var highest: Dictionary = {}
	for index: int in model.placements.size():
		var p: Assistant.Placement = model.placements[index]
		var part: Lbm.PartMesh = _library.mesh_for(p.part)
		if part == null or stand.has(index):
			continue
		var at: Transform3D = at_of[index]
		for connector: Lbm.Connector in part.connectors:
			if connector.kind == "stud" and connector.gender == "male" \
					and (at.basis * connector.axis).normalized().dot(Vector3.UP) > 0.9:
				var tip: Vector3 = at * (connector.position + connector.axis.normalized() * 5.0)
				if lattice.brick_at(BrickLattice.to_cell(tip)) == 0:
					bare += 1
		var box: AABB = at * part.bounds
		for x: int in range(roundi(box.position.x / 20.0), roundi(box.end.x / 20.0)):
			for z: int in range(roundi(box.position.z / 20.0), roundi(box.end.z / 20.0)):
				var key := Vector2i(x, z)
				if not highest.has(key) or box.end.y > float(highest[key][0]):
					highest[key] = [box.end.y, p.part]
	var tops: Dictionary = {"curved": 0, "sloped": 0, "tile": 0, "plain": 0}
	for key: Variant in highest:
		var kind: String = str(_kind.get(str(highest[key][1]), "plain"))
		tops[kind] = int(tops[kind]) + 1
	info["kinds"] = counts
	info["tops"] = tops
	info["bare_studs"] = bare
	info["colours"] = colours.size()
	info["lots"] = lots.size()
	info["lots_no_element"] = no_element.size()
	info["parts_no_element"] = 0
	for lot: Variant in no_element:
		info["parts_no_element"] = int(info["parts_no_element"]) + int(lots[lot])
	info["placed"] = placed
	_write_json(stem + ".json", info)
	print("  %s %d %s: %d parts, %s, %d piece(s), %d mended, %d ms (check %d ms)" % [slug,
		int(info["studs"]), info["arm"], model.placements.size(), info["summary"],
		info["pieces"], int(info.get("mended", 0)), int(info["total_ms"]), int(info["check_ms"])])
	if not model.placements.is_empty():
		_checker._apply(model)
		for _n: int in 3:
			await process_frame
		_store.export_to(stem + ".ldr", "%s %d %s" % [slug, int(info["studs"]), info["arm"]])
		_world.clear()
		_builder.lattice.clear()
		_checker.forget_built()


## A part's triangles once, in its own frame, and the colour each surface
## is moulded in (16: the colour it is placed in).
func _part_file(id: String, part: Lbm.PartMesh) -> void:
	if _written.has(id):
		return
	_written[id] = true
	var safe: String = id.replace("/", "_").replace("\\", "_")
	var all := PackedVector3Array()
	var surfaces: Array = []
	for s: int in part.surfaces.size():
		var arrays: Array = part.surfaces[s].surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: Variant = arrays[Mesh.ARRAY_INDEX]
		var before: int = all.size()
		if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
			for i: int in (idx as PackedInt32Array):
				all.append(verts[i])
		else:
			all.append_array(verts)
		var code: int = part.surface_colors[s] if s < part.surface_colors.size() else 16
		var known: PartLibrary.BrickColor = _library.color(code)
		surfaces.append({"triangles": (all.size() - before) / 3, "colour": code,
			"rgb": [known.rgb.r, known.rgb.g, known.rgb.b]})
	var file := FileAccess.open(_out.path_join("parts/%s.f32" % safe), FileAccess.WRITE)
	file.store_buffer(all.to_byte_array())
	file.close()
	_write_json(_out.path_join("parts/%s.json" % safe), {"id": id, "surfaces": surfaces,
		"bounds": [part.bounds.position.x, part.bounds.position.y, part.bounds.position.z,
			part.bounds.size.x, part.bounds.size.y, part.bounds.size.z]})


## Its surface colour where it is, by area: what the bricks are scored against.
func _samples(mesh: MeshFile, path: String) -> void:
	var total: float = 0.0
	var areas := PackedFloat32Array()
	areas.resize(mesh.triangle_count())
	for t: int in mesh.triangle_count():
		var a: Vector3 = mesh.positions[3 * t]
		var area: float = (mesh.positions[3 * t + 1] - a).cross(mesh.positions[3 * t + 2] - a).length() / 2.0
		areas[t] = area
		total += area
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261015
	var out := PackedFloat32Array()
	for t: int in mesh.triangle_count():
		var n: int = floori(areas[t] / maxf(total, 1e-12) * COLOUR_SAMPLES + rng.randf())
		for _s: int in n:
			var u: float = rng.randf()
			var v: float = rng.randf()
			if u + v > 1.0:
				u = 1.0 - u
				v = 1.0 - v
			var b := Vector3(1.0 - u - v, u, v)
			var p: Vector3 = mesh.positions[3 * t] * b.x + mesh.positions[3 * t + 1] * b.y \
				+ mesh.positions[3 * t + 2] * b.z
			var c: Color = mesh.colour_at(t, b)
			for value: float in [p.x, p.y, p.z, c.r, c.g, c.b]:
				out.append(value)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(out.to_byte_array())
	file.close()


## The file with what it names beside it, as the desktop's picker reads it.
func _read(path: String) -> MeshFile:
	var read: Dictionary = MeshFilePicker.read_path(path)
	return MeshFile.read(read["bytes"], path.get_file(), read["extras"])


func _write_json(path: String, data: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
