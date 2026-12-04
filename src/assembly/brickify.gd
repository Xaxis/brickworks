## A sculpt, a scan or any 3D model, laid in LEGO at a size the person picks.
##
## What the CAD programs offer for this is a voxel stack: a stud on every
## cell and every curve a staircase. Here the mesh is only measured — which
## studs and plates it fills, what colour its surface is at each, and
## whether the surface there is a curve or a flat facet — and then laid by
## the brickifier the assistant lays a car or a hull with (Shapes): big
## bricks inside, plates where the surface passes through a course, slopes
## and curved slopes where it falls away, inverted ones under an overhang,
## wedges along a diagonal edge, tiles on top, and bricks with studs on
## their side carrying tiles on a flat flank. Then it is checked as
## check_design checks a design, and mended until it passes in one piece.
##
## Everything here is pure: it reads the mesh and the part library and
## changes neither, so it can run on a worker (BrickifyDialog does, so the
## page keeps drawing while a forty-stud model is worked out).
class_name Brickify
extends RefCounted

## Columns sampled a stud: Shapes asks whether a wedge's cut side follows
## the surface at thirds of a stud.
const FINE := 3
# The sizes, ways up and colours the panel offers are BrickifySize's, so
# the panel opens without this class (src/assembly/brickify_size.gd).
const PLATES := BrickifySize.PLATES
const LEAST_STUDS := BrickifySize.LEAST_STUDS
const MOST_STUDS := BrickifySize.MOST_STUDS
## Which way the file's up is, each turned to stand on the baseplate.
const UPS: PackedStringArray = BrickifySize.UPS
## What a hollowed model keeps: walls two studs thick, and three plates
## under and over its hollow, so its ceiling is plates bonded across.
const WALL_STUDS := 2
const WALL_PLATES := 3
## The colours a model is laid in (BrickifySize.PALETTE).
const PALETTE: Array[int] = BrickifySize.PALETTE
## A colour sample every this many studs along a triangle's longest side.
const SAMPLE_STUDS := 0.35
## A surface with more of the model than this in front of it, studs, is one
## the build hides (a mouth's inside, a second skin), and colours nothing.
const HIDDEN_STUDS := 1.5
## And one with the model's own inside this far in front of it is buried in
## another part of it, and colours nothing.
const BURIED_STUDS := 0.25
## How flat a facet has to be to take straight slopes: its corners' normals
## within this of its own.
const FLAT_DEGREES := 4.0
## What joining a piece apart costs, per step of the way: a stud across or a
## plate up or down through empty air, or along the model's own surface,
## where it is thinner than a stud. A path costing more than [method
## _join_reach] allows is not a join but a new part of the model.
const JOIN_STUD := 5
const JOIN_PLATE := 2
const SURFACE_STUD := 2
const SURFACE_PLATE := 1
## A stand: plates crossing each other's joints, in a colour sets give
## their stands, under a model that stands only on feet no bigger than
## this (a fox's legs a stud or two thick, an aircraft's wheels), or would
## tip, or stands in pieces nothing else joins. By its feet and not by its
## share of its plan: a sphere stands on a twelfth of its plan, and stands.
const STAND_PLATES := 2
const STAND_COLOUR := 0
const THIN_FOOT := 3
## A 1 x 2 plate, a 1 x 1 plate and a 1 x 1 brick: what a join is made of,
## by the numbers LDraw gives them today.
const JOIN_PLATE_PART := "3023b"
const ONE_PLATE := "3024"
const ONE_BRICK := "3005"
## How many plate levels a piece is tied back to the rest at across the
## plane it meets it on side by side (Laid.bond): a piece held past its
## load, and one nothing holds, which needs only to be held.
const BOND_TIES := 3
const BOND_TIES_LOOSE := 2
## Rounds of ties for joints past their load, each weighed ([method _propped]).
const PROP_ROUNDS := 4
## The plates and tiles a stand is laid in: [studs along, part, rot] for a
## strip two studs wide running along x (rot as Shapes.CORE_PLATES has it),
## and along z; one stud wide; tiles on top.
const STAND_ALONG_X: Array = [[8, "3034", 0], [6, "3795", 0], [4, "3020", 0], [3, "3021", 0],
	[2, "3022", 0], [1, "3023b", 1]]
const STAND_ALONG_Z: Array = [[8, "3034", 1], [6, "3795", 1], [4, "3020", 1], [3, "3021", 1],
	[2, "3022", 0], [1, "3023b", 0]]
const STAND_ONE_X: Array = [[6, "3666", 0], [4, "3710", 0], [3, "3623", 0], [2, "3023b", 0],
	[1, "3024", 0]]
const STAND_ONE_Z: Array = [[6, "3666", 1], [4, "3710", 1], [3, "3623", 1], [2, "3023b", 1],
	[1, "3024", 0]]


## What the person chose.
class Options extends RefCounted:
	## Studs along the model's longest side, its height counted in studs too.
	var studs: int = 24
	var up: String = "+Y"
	var hollow: bool = false
	## Slopes, curved slopes, wedges, tiles and studs-sideways panels; off,
	## plain bricks and plates with their studs showing.
	var smooth: bool = true
	## "model" its own colours, "one" all [member colour], "limit" its own
	## colours cut to the [member limit] it uses most.
	var colours: String = "model"
	var colour: int = 71
	var limit: int = 4
	var palette: PackedInt32Array = PackedInt32Array(PALETTE)
	## A stand under it where it needs one (see [constant THIN_FOOT]);
	## off, it is laid as it stands, and said if it would tip.
	var stand: bool = true
	## Its core bonded as a builder bonds it (Shapes' "bond"); off, laid by
	## the colours measured, as [method build] lays it again where the
	## bonded build leaves more of the model out.
	var bond: bool = true
	## Its slopes fitted by distance to the model's own surface (Shapes'
	## "fine"); off, chosen by the flag as before, as [method build] lays it
	## again where the build leaves a region of the model out.
	var near: bool = true
	## Its steep sides laid on their sides (Shapes' "cubes"): each cube of
	## the surface two studs by five plates by two studs that faces out
	## within 30 degrees of level laid in plates, slopes and tiles whose up
	## points out, on bricks with studs on the side; off, every side a
	## staircase of studs up, as [method build] lays it again where the
	## build leaves a region of the model out.
	var snot: bool = true
	## Where something else stands on its top, for its studs to be left there
	## rather than tiled: a grid stud Vector2i(x, z) -> the plates its feet
	## stand at, the grid's own (Shapes' "_carried"). A design's sculpt
	## (Sculpt) with a head or a hat said on it in the same design.
	var carried: Dictionary = {}

	func copied() -> Options:
		var out := Options.new()
		for property: Dictionary in get_property_list():
			if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				out.set(property["name"], get(property["name"]))
		return out


## What a worker says it is doing, for the dialog to show.
class Progress extends RefCounted:
	var _lock := Mutex.new()
	var _said: String = ""
	var _stopped: bool = false

	func say(what: String) -> void:
		_lock.lock()
		_said = what
		_lock.unlock()

	func said() -> String:
		_lock.lock()
		var out: String = _said
		_lock.unlock()
		return out

	## Asked on the main thread (Cancel, the panel closed, the app
	## quitting): the run ends at its next step, with nothing laid.
	func stop() -> void:
		_lock.lock()
		_stopped = true
		_lock.unlock()

	func stopped() -> bool:
		_lock.lock()
		var out: bool = _stopped
		_lock.unlock()
		return out


## The model measured in studs and plates.
class Grid extends RefCounted:
	var across: int = 0
	var deep: int = 0
	var tall: int = 0
	## Studs per unit of the file.
	var scale: float = 1.0
	## Each cell: 0 outside, 1 the model, 2 a piece apart from the rest and
	## left out, 3 hollowed out.
	var state := PackedByteArray()
	var colour := PackedInt32Array()
	## For every third of a stud across and along, where the surface goes
	## in and comes out, in plates: pairs, rising.
	var spans: Array = []
	## Each stud's top: 1 a flat facet, 0 a curve.
	var flat_top := PackedByteArray()
	var dominant: int = 71
	var cells: int = 0
	var dropped: int = 0
	var hollowed: int = 0
	## How much of the surface each colour covers, code -> share.
	var shares: Dictionary = {}
	## Each cell the measuring added: 1 where the surface passes through a
	## part of it thinner than a stud or a plate (a leg, a spout, a wing), 2
	## to join a piece apart to the rest. Solid wherever Shapes samples it.
	var added := PackedByteArray()
	var thin: int = 0
	## Each piece apart that was joined: {"cells": its size, "path": cells
	## added, "to": "the rest" or "the ground", "way": "pillar" or "bridge"}.
	var joins: Array = []
	## What the measuring left out, each {"cells", "low", "high" (Vector3i,
	## studs, plates, studs), "why"}: never silently.
	var left_out: Array = []
	## The stand it is to be laid on, studs (x, z, across, deep), or empty;
	## why it needs one, and its colour.
	var stand := Rect2i()
	var stand_why: String = ""
	var stand_colour: int = STAND_COLOUR
	## What it stands on as measured: studs on the ground, studs of its plan,
	## pieces standing apart on the ground, and the centre of its mass's
	## margin inside what it stands on, studs (negative: it would tip).
	var on_ground: int = 0
	var plan_studs: int = 0
	var standing_apart: int = 0
	var margin: float = 0.0
	## What measuring took, ms, step by step.
	var ms: Dictionary = {}
	## The cubes of the surface that face out (see [method Brickify._cubes]):
	## Vector3i(x / 2, j / 5, z / 2) -> the way out, Vector2i(x, z).
	var cubes: Dictionary = {}
	## The same cubes cut again with their courses started a few plates up
	## ([constant CUBE_PHASES]): [[phase, cubes]], each keyed Vector3i(x / 2,
	## (j - phase) / 5, z / 2). Where the first cut is not turned, one of these
	## may be. Then those cut a stud across ([constant CUBE_ACROSS]): [phase,
	## cubes, shift], keyed Vector3i((x - shift.x) / 2, (j - phase) / 5,
	## (z - shift.y) / 2).
	var cube_phases: Array = []
	## Rays across, for those sides: along x through every third of a stud
	## along z and up, and along z through every third across and up; where
	## each goes in and comes out, studs along it, as [member spans] has them.
	var spans_x: Array = []
	var spans_z: Array = []
	var side_rows: int = 0

	## The model's side where a ray along the way [param facing] points, at
	## [param side_at] studs across it and [param up] plates, leaves the
	## model going that way (or with [param inner], comes into it), nearest
	## [param near] studs along it and within [param reach]; else NAN. What
	## Shapes fits a side laid on its side to, as [method fine] a top.
	func side(facing: Vector2i, side_at: float, up: float, near: float, inner: bool,
			reach: float = 2.0) -> float:
		var along_x: bool = facing.x != 0
		var spans_here: Array = spans_x if along_x else spans_z
		if spans_here.is_empty():
			return NAN
		var fu: int = floori(side_at * FINE)
		var fv: int = floori(up / PLATES * FINE)
		var width: int = (deep if along_x else across) * FINE
		if fu < 0 or fv < 0 or fu >= width or fv >= side_rows:
			return NAN
		var span: PackedFloat32Array = spans_here[fu * side_rows + fv]
		var outward: bool = facing.x + facing.y > 0
		var best: float = NAN
		var gap: float = reach
		for n: int in range(1 if outward != inner else 0, span.size(), 2):
			var d: float = absf(span[n] - near)
			if d <= gap:
				gap = d
				best = span[n]
		return best

	func index(x: int, j: int, z: int) -> int:
		return (x * deep + z) * tall + j

	## The colour at [param p], studs across, plates up and studs along
	## from the grid's corner, or -1 where the model is not: what Shapes
	## samples. At the middle of a stud it is that stud; anywhere else it is
	## the surface itself, for a wedge's cut side to follow.
	func colour_at(p: Vector3) -> int:
		var x: int = floori(p.x)
		var j: int = floori(p.y)
		var z: int = floori(p.z)
		if x < 0 or z < 0 or j < 0 or x >= across or z >= deep or j >= tall:
			return -1
		var i: int = index(x, j, z)
		if p.x - x == 0.5 and p.z - z == 0.5:
			return colour[i] if state[i] == 1 else -1
		if state[i] >= 2 or not inside(p):
			return -1
		return colour[i] if state[i] == 1 else dominant

	## Whether [param p] is inside the surface, to a third of a stud. A cell
	## added for a thin part or a join is solid all through: its surface is
	## thinner than the samples, and a wedge cut to them would take it away.
	func inside(p: Vector3) -> bool:
		if not added.is_empty():
			var x: int = floori(p.x)
			var j: int = floori(p.y)
			var z: int = floori(p.z)
			if x >= 0 and z >= 0 and j >= 0 and x < across and z < deep and j < tall:
				var i: int = index(x, j, z)
				if added[i] != 0 and state[i] == 1:
					return true
		return within(p)

	## Whether [param p] is inside the model's own surface, to a third of a
	## stud across and exactly up: where its rays went in and not yet out.
	func within(p: Vector3) -> bool:
		var fx: int = floori(p.x * FINE)
		var fz: int = floori(p.z * FINE)
		if fx < 0 or fz < 0 or fx >= across * FINE or fz >= deep * FINE:
			return false
		var span: PackedFloat32Array = spans[fx * deep * FINE + fz]
		for k: int in range(0, span.size(), 2):
			if p.y >= span[k] and p.y < span[k + 1]:
				return true
		return false

	## Inside the hollow, for Shapes to keep clear: nothing laid there, and
	## no panel facing into it.
	func hollow_at(p: Vector3) -> int:
		var x: int = floori(p.x)
		var j: int = floori(p.y)
		var z: int = floori(p.z)
		if x < 0 or z < 0 or j < 0 or x >= across or z >= deep or j >= tall:
			return -1
		return 1 if state[index(x, j, z)] == 3 else -1

	## The model's own surface over a stud, at each of its nine thirds of a
	## stud (across, then along: x * FINE + z): where its rays come out (or
	## with [param under], go in) nearest [param near] plates and within
	## [param reach] of it, else NAN. What Shapes fits a surface part to.
	func fine(cell: Vector2i, near: float, under: bool, reach: float = 6.0) -> PackedFloat32Array:
		var out := PackedFloat32Array()
		out.resize(FINE * FINE)
		out.fill(NAN)
		if cell.x < 0 or cell.y < 0 or cell.x >= across or cell.y >= deep:
			return out
		for i: int in FINE:
			for k: int in FINE:
				var span: PackedFloat32Array = spans[(cell.x * FINE + i) * deep * FINE + cell.y * FINE + k]
				var gap: float = reach
				for n: int in range(0 if under else 1, span.size(), 2):
					var d: float = absf(span[n] - near)
					if d <= gap:
						gap = d
						out[i * FINE + k] = span[n]
		return out

	## A flat facet takes straight slopes and a curve curved ones.
	func prefer(cell: Vector2i) -> String:
		if cell.x < 0 or cell.y < 0 or cell.x >= across or cell.y >= deep:
			return "curved"
		return "straight" if flat_top[cell.x * deep + cell.y] == 1 else "curved"


## The turn that stands a model with [param up] on the baseplate.
static func turn_for(up: String) -> Basis:
	return BrickifySize.turn_for(up)


## How big it comes out: studs across, plates up, studs along.
static func size_of(mesh: MeshFile, up: String, studs: int) -> Vector3i:
	return size_in(_turned_bounds(mesh, turn_for(up)), studs)


## The same from its bounds, stood up already.
static func size_in(box: AABB, studs: int) -> Vector3i:
	return BrickifySize.size_in(box, studs)


static func _turned_bounds(mesh: MeshFile, turn: Basis) -> AABB:
	return BrickifySize.turned_bounds(mesh, turn)


# -- measuring ----------------------------------------------------------------


## The model in studs and plates: which cells it fills, the colour of each,
## and whether its top is a curve or a facet.
## With [param progress], its sides' cubes and rays ask the run's stop: on a
## 48-stud armadillo they are more than a second's work.
static func voxelise(mesh: MeshFile, options: Options, library: PartLibrary,
		progress: Progress = null) -> Grid:
	var start: int = Time.get_ticks_msec()
	var grid := Grid.new()
	var turn: Basis = turn_for(options.up)
	var count: int = mesh.triangle_count()
	var box: AABB = _turned_bounds(mesh, turn)
	var longest: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	if count == 0 or longest <= 0.0:
		return grid
	var studs: int = clampi(options.studs, LEAST_STUDS, MOST_STUDS)
	grid.scale = float(studs) / longest
	var size: Vector3i = size_in(box, studs)
	grid.across = size.x
	grid.tall = size.y
	grid.deep = size.z
	# Into the grid's own units, studs across and along and plates up, in
	# the middle of its studs and standing on the ground.
	var shift := Vector3((grid.across - box.size.x * grid.scale) / 2.0, 0.0,
		(grid.deep - box.size.z * grid.scale) / 2.0)
	var points := PackedVector3Array()
	points.resize(count * 3)
	for n: int in points.size():
		var p: Vector3 = turn * mesh.positions[n] - box.position
		points[n] = Vector3(p.x * grid.scale + shift.x, p.y * grid.scale * PLATES,
			p.z * grid.scale + shift.z)
	# Which way round its faces are wound: outward faces enclose a positive
	# volume. A file wound the other way is read the other way.
	var volume: float = 0.0
	for t: int in count:
		volume += points[3 * t].dot(points[3 * t + 1].cross(points[3 * t + 2]))
	var outward: float = 1.0 if volume >= 0.0 else -1.0
	var flat: PackedByteArray = _flat_faces(mesh)

	var fw: int = grid.across * FINE
	var fd: int = grid.deep * FINE
	var hits: Array = []
	hits.resize(fw * fd)
	# A ray up through the middle of every third of a stud. Off the exact
	# middle by a hair, so one that meets two triangles' shared edge does
	# not count it twice.
	const NUDGE_X := 0.0000731
	const NUDGE_Z := 0.0000419
	for t: int in count:
		var a: Vector3 = points[3 * t]
		var b: Vector3 = points[3 * t + 1]
		var c: Vector3 = points[3 * t + 2]
		var d: float = (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
		if absf(d) < 0.0000001:
			continue
		var up: float = (b - a).cross(c - a).y * outward
		var x0: int = maxi(0, ceili(minf(a.x, minf(b.x, c.x)) * FINE - 0.5 - 0.01))
		var x1: int = mini(fw - 1, floori(maxf(a.x, maxf(b.x, c.x)) * FINE - 0.5 + 0.01))
		var z0: int = maxi(0, ceili(minf(a.z, minf(b.z, c.z)) * FINE - 0.5 - 0.01))
		var z1: int = mini(fd - 1, floori(maxf(a.z, maxf(b.z, c.z)) * FINE - 0.5 + 0.01))
		for fx: int in range(x0, x1 + 1):
			var px: float = (fx + 0.5) / FINE + NUDGE_X
			for fz: int in range(z0, z1 + 1):
				var pz: float = (fz + 0.5) / FINE + NUDGE_Z
				var w1: float = ((px - a.x) * (c.z - a.z) - (c.x - a.x) * (pz - a.z)) / d
				if w1 < 0.0 or w1 > 1.0:
					continue
				var w2: float = ((b.x - a.x) * (pz - a.z) - (px - a.x) * (b.z - a.z)) / d
				if w2 < 0.0 or w1 + w2 > 1.0:
					continue
				var column: int = fx * fd + fz
				if hits[column] == null:
					hits[column] = []
				(hits[column] as Array).append(Vector3(a.y + (b.y - a.y) * w1 + (c.y - a.y) * w2,
					1.0 if up > 0.0 else -1.0, t))

	grid.spans.resize(fw * fd)
	var nothing := PackedFloat32Array()
	grid.flat_top.resize(grid.across * grid.deep)
	for column: int in fw * fd:
		if hits[column] == null:
			grid.spans[column] = nothing
			continue
		var list: Array = hits[column]
		list.sort()
		grid.spans[column] = _spans(list)
	# The studs: inside where the middle of the stud is, plate by plate.
	var total: int = grid.across * grid.deep * grid.tall
	grid.state.resize(total)
	grid.colour.resize(total)
	grid.colour.fill(-1)
	for x: int in grid.across:
		for z: int in grid.deep:
			var column: int = (x * FINE + 1) * fd + z * FINE + 1
			var span: PackedFloat32Array = grid.spans[column]
			for k: int in range(0, span.size(), 2):
				for j: int in range(maxi(0, ceili(span[k] - 0.5)),
						mini(grid.tall, ceili(span[k + 1] - 0.5))):
					grid.state[grid.index(x, j, z)] = 1
			# Its top: the highest face the ray leaves by.
			if hits[column] != null:
				var top: float = -INF
				var face: int = -1
				for hit: Vector3 in (hits[column] as Array):
					if hit.y > 0.0 and hit.x > top:
						top = hit.x
						face = int(hit.z)
				if face >= 0:
					grid.flat_top[x * grid.deep + z] = flat[face]
	var clock: int = Time.get_ticks_msec()
	grid.ms["spans"] = clock - start
	var touched: PackedByteArray = _touched(grid, points, count)
	grid.ms["touched"] = Time.get_ticks_msec() - clock
	clock = Time.get_ticks_msec()
	_thin(grid, touched)
	_two_plates(grid)
	grid.ms["thin"] = Time.get_ticks_msec() - clock
	clock = Time.get_ticks_msec()
	_join(grid, touched, studs)
	grid.ms["join"] = Time.get_ticks_msec() - clock
	if options.hollow:
		_hollow(grid)
	for i: int in total:
		if grid.state[i] == 1:
			grid.cells += 1
	clock = Time.get_ticks_msec()
	_colour(grid, mesh, points, outward, options, library)
	grid.ms["colour"] = Time.get_ticks_msec() - clock
	clock = Time.get_ticks_msec()
	grid.stand_colour = _stand_colour(grid, options, library)
	_stance(grid, options)
	grid.ms["stance"] = Time.get_ticks_msec() - clock
	if options.smooth and options.snot:
		clock = Time.get_ticks_msec()
		var across: Array = []
		var cuts: Array = _cubes(grid, points, count, outward, progress, [0] + Array(CUBE_PHASES), across)
		grid.cubes = cuts[0] if not cuts.is_empty() else {}
		if not grid.cubes.is_empty():
			for n: int in cuts.size() - 1:
				grid.cube_phases.append([CUBE_PHASES[n], cuts[n + 1]])
			# Cut a stud across last: tried only where every cut before left
			# the side upright.
			grid.cube_phases.append_array(across)
			grid.side_rows = ceili(grid.tall / PLATES * FINE)
			grid.spans_x = _side_spans(grid, points, count, outward, true, progress)
			grid.spans_z = _side_spans(grid, points, count, outward, false, progress)
		grid.ms["cubes"] = Time.get_ticks_msec() - clock
	return grid


## The rays of [member Grid.spans_x] (or with [param along_x] false,
## spans_z): as the rays up are cast, along x or z.
static func _side_spans(grid: Grid, points: PackedVector3Array, count: int, outward: float,
		along_x: bool, progress: Progress = null) -> Array:
	var fu: int = (grid.deep if along_x else grid.across) * FINE
	var fv: int = grid.side_rows
	var hits: Array = []
	hits.resize(fu * fv)
	# Only the rays through a cube facing this way are asked (Shapes fits a
	# shell's slopes inside its cubes): a third of a stud round each.
	var wanted := PackedByteArray()
	wanted.resize(fu * fv)
	for cut: Array in [[0, grid.cubes]] + grid.cube_phases:
		var phase: int = cut[0]
		var cubes: Dictionary = cut[1]
		for key: Variant in cubes:
			var way: Vector2i = cubes[key]
			if (way.x != 0) != along_x:
				continue
			var c: Vector3i = key
			var across: int = c.z if along_x else c.x
			var j0: int = c.y * CUBE_PLATES + phase
			for iu: int in range(maxi(0, across * CUBE_STUDS * FINE - 1), mini(fu, (across + 1) * CUBE_STUDS * FINE + 1)):
				for iv: int in range(maxi(0, floori(j0 / PLATES * FINE) - 1),
						mini(fv, ceili((j0 + CUBE_PLATES) / PLATES * FINE) + 1)):
					wanted[iu * fv + iv] = 1
	const NUDGE_U := 0.0000613
	const NUDGE_V := 0.0000287
	for t: int in count:
		if t % 4096 == 0 and _stopping(progress):
			return []
		var a: Vector3 = points[3 * t]
		var b: Vector3 = points[3 * t + 1]
		var c: Vector3 = points[3 * t + 2]
		# Across the ray and up (in studs), and along it.
		var au: float = a.z if along_x else a.x
		var bu: float = b.z if along_x else b.x
		var cu: float = c.z if along_x else c.x
		var av: float = a.y / PLATES
		var bv: float = b.y / PLATES
		var cv: float = c.y / PLATES
		var d: float = (bu - au) * (cv - av) - (cu - au) * (bv - av)
		if absf(d) < 0.0000001:
			continue
		var n: Vector3 = (b - a).cross(c - a) * outward
		var way: float = n.x if along_x else n.z
		var u0: int = maxi(0, ceili(minf(au, minf(bu, cu)) * FINE - 0.5 - 0.01))
		var u1: int = mini(fu - 1, floori(maxf(au, maxf(bu, cu)) * FINE - 0.5 + 0.01))
		var v0: int = maxi(0, ceili(minf(av, minf(bv, cv)) * FINE - 0.5 - 0.01))
		var v1: int = mini(fv - 1, floori(maxf(av, maxf(bv, cv)) * FINE - 0.5 + 0.01))
		var aw: float = a.x if along_x else a.z
		var bw: float = b.x if along_x else b.z
		var cw: float = c.x if along_x else c.z
		for iu: int in range(u0, u1 + 1):
			var pu: float = (iu + 0.5) / FINE + NUDGE_U
			for iv: int in range(v0, v1 + 1):
				if wanted[iu * fv + iv] == 0:
					continue
				var pv: float = (iv + 0.5) / FINE + NUDGE_V
				var w1: float = ((pu - au) * (cv - av) - (cu - au) * (pv - av)) / d
				if w1 < 0.0 or w1 > 1.0:
					continue
				var w2: float = ((bu - au) * (pv - av) - (pu - au) * (bv - av)) / d
				if w2 < 0.0 or w1 + w2 > 1.0:
					continue
				var column: int = iu * fv + iv
				if hits[column] == null:
					hits[column] = []
				(hits[column] as Array).append(Vector3(aw + (bw - aw) * w1 + (cw - aw) * w2,
					1.0 if way > 0.0 else -1.0, t))
	var out: Array = []
	out.resize(fu * fv)
	var nothing := PackedFloat32Array()
	for column: int in fu * fv:
		if hits[column] == null:
			out[column] = nothing
			continue
		var list: Array = hits[column]
		list.sort()
		out[column] = _spans(list)
	return out


## A cube of the surface is two studs by five plates by two studs, as
## Lambrecht's are [lambrecht]: as long every way (40 LDU), so a cube turned
## on its side fills the same box. One faces out where the model's surface
## in it, its triangles' areas summed by the way each faces, turns from
## level by under [constant STEEP] (sine, 25 degrees): a side steeper than 65
## degrees. Between 60 and 69 the 65 degree slopes laid upright do as well
## (unit 4): turned from 60, Spot's steep faces turned from the model 0.8
## degrees more and the side views of both it and the Stanford bunny stood
## further off. Unit 5's fifth round turned from 60 again, cut at every phase:
## a quarter of the steep surface of Bob and the bunny lies between 60 and 69,
## turned 11% and 32% and 46 degrees from the model, and turned from 60, 43%
## and 45%, every steep face of the three at 48 studs 0.4 degrees nearer; but
## the probe's bunny at 28 studs fell to 96.4% in a part (bar 97%). Its sixth
## round joined what the shells cut off, and turned from 65 degrees: on Bob,
## the Stanford bunny and 3DBenchy at 48 studs 46% of the steep faces from
## 43% at 69, 7.2% nearer the model than studs up from 6.4%, every run 98.2%
## or more in a part. From 60, 52% and 8.6%, but the probe's blue bunny at
## 20 studs 96.2% in a part and Bob at 48 studs 1.16 times m137's parts; and
## from 63 (sine 0.46) the blue bunny 96.6% too. Measured half a stud inside the surface, so a side within half a
## stud of a cube's back (no stud of the model in that cube) is the cube
## behind's; only where the surface in it is at least [constant CUBE_AREA]
## square studs and mostly faces one way ([constant CUBE_AGREES]). A side
## square to x or z is turned too: left upright, Spot's flanks turned from
## the model 0.9 degrees more.
const CUBE_STUDS := 2
const CUBE_PLATES := 5
## The lattice of cubes is cut again with its courses started this many
## plates up, in turn, and a side the cuts before leave upright is laid on
## its side in these, where no shell has any of it. A cube five plates tall
## at a side's top or foot holds the side and the top or the underside it
## turns into, which face different ways, or a cap a plate or two thick
## over it that its shell would leave standing on its edge: at 48 studs,
## 69% and 68% of the steep surface of Bob and the Stanford bunny lay in a
## cube facing out, and 90% and 85% in one at some phase. Cut again two
## plates up alone, 31% of the steep faces of Bob, the bunny and 3DBenchy
## were turned, from 27%; at every phase, 37%.
const CUBE_PHASES: Array[int] = [2, 4, 1, 3]
## And cut again a stud across, along x and along z, at each of those
## phases, where a cube of the first cut held a wall whose two faces cancel:
## a wall a stud and a half to two studs thick lies in one cube or in two as
## the lattice falls. In one, its faces cancel and it was left stacked; in
## two, one face is laid on its side with the other half of the wall as its
## core, held by side studs in it. 3DBenchy's hull and cabin walls at 48
## studs: 40% of its steep faces stacked as too thin, 71% of them on a wall
## 1.5 to 2 studs thick, where 42% of the faces it does turn stand on such
## walls. Only the cubes facing along the cut, over a cube that cancelled.
const CUBE_ACROSS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]
const STEEP := 0.42
const CUBE_AREA := 1.0
const CUBE_AGREES := 0.6
const CUBE_IN := 0.5
## How far round the parts either side of a joint past its working load
## beside a turned side the cubes are refused when the model is laid again
## ([method _refused_about]): studs across and along, and plates up and down.
## A cube is refused where any plate of it is.
const REFUSED_STUDS := 2
const REFUSED_PLATES := 5


static func _cubes(grid: Grid, points: PackedVector3Array, count: int, outward: float,
		progress: Progress = null, phases: Array = [0], across: Variant = null) -> Array:
	# Summed a stud and a plate at a time first, so each cut's cubes are the
	# sums of two by five by two: one pass over the model for every phase.
	var sums: Dictionary = {}    ## Vector3i(x, plate, z) -> Vector3, area times the way out
	var areas: Dictionary = {}   ## the same -> float, square studs
	var iso := Vector3(1.0, 1.0 / PLATES, 1.0)
	for t: int in count:
		if t % 4096 == 0 and _stopping(progress):
			return []
		var a: Vector3 = points[3 * t]
		var b: Vector3 = points[3 * t + 1]
		var c: Vector3 = points[3 * t + 2]
		var ab: Vector3 = (b - a) * iso
		var ac: Vector3 = (c - a) * iso
		var n: Vector3 = ab.cross(ac) * (0.5 * outward)
		var area: float = n.length()
		if area < 0.000001:
			continue
		var inward: Vector3 = -n / area * CUBE_IN
		var longest: float = maxf(ab.length(), maxf(ac.length(), (ac - ab).length()))
		var k: int = clampi(ceili(longest), 1, 8)
		var share: Vector3 = n / float(k * k)
		var each: float = area / float(k * k)
		for i: int in k:
			for m: int in k - i:
				for flip: int in 2:
					if flip == 1 and i + m >= k - 1:
						continue
					var u: float = (i + (1.0 if flip == 0 else 2.0) / 3.0) / k
					var v: float = (m + (1.0 if flip == 0 else 2.0) / 3.0) / k
					var p: Vector3 = a + (b - a) * u + (c - a) * v
					p += Vector3(inward.x, inward.y * PLATES, inward.z)
					var key := Vector3i(floori(p.x), floori(p.y), floori(p.z))
					sums[key] = (sums.get(key, Vector3.ZERO) as Vector3) + share
					areas[key] = float(areas.get(key, 0.0)) + each
	var out: Array = []
	for phase: int in phases:
		var cancel: Dictionary = {}
		out.append(_cubes_cut(sums, areas, phase, Vector2i.ZERO, {}, cancel))
		# A stud across, over the cubes whose faces cancelled.
		if not across is Array or cancel.is_empty():
			continue
		for shift: Vector2i in CUBE_ACROSS:
			var wanted: Dictionary = {}
			for raw: Variant in cancel:
				var c: Vector3i = raw
				wanted[c] = true
				wanted[c - Vector3i(shift.x, 0, shift.y)] = true
			var cut: Dictionary = _cubes_cut(sums, areas, phase, shift, wanted, {})
			if not cut.is_empty():
				(across as Array).append([phase, cut, shift])
	return out


## One cut of [method _cubes]: the bins [param sums] and [param areas]
## summed into cubes with their courses started [param phase] plates up and
## the lattice [param shift] studs across, and those that face out kept.
## With [param wanted], only those cubes, and only those facing along the
## shift; [param cancel] gets each cube whose faces cancel.
static func _cubes_cut(sums: Dictionary, areas: Dictionary, phase: int, shift: Vector2i,
		wanted: Dictionary, cancel: Dictionary) -> Dictionary:
	var cube_sums: Dictionary = {}
	var cube_areas: Dictionary = {}
	for key: Variant in sums:
		var bin: Vector3i = key
		var cube := Vector3i(floori(float(bin.x - shift.x) / CUBE_STUDS), floori(float(bin.y - phase) / CUBE_PLATES),
			floori(float(bin.z - shift.y) / CUBE_STUDS))
		if not wanted.is_empty() and not wanted.has(cube):
			continue
		cube_sums[cube] = (cube_sums.get(cube, Vector3.ZERO) as Vector3) + (sums[bin] as Vector3)
		cube_areas[cube] = float(cube_areas.get(cube, 0.0)) + float(areas[bin])
	var cubes: Dictionary = {}
	var keys: Array = cube_sums.keys()
	keys.sort()
	for key: Variant in keys:
		var sum: Vector3 = cube_sums[key]
		var area: float = cube_areas[key]
		if area < CUBE_AREA:
			continue
		if sum.length() < CUBE_AGREES * area:
			cancel[key] = true
			continue
		var way: Vector3 = sum.normalized()
		if absf(way.y) >= STEEP:
			continue
		var facing: Vector2i = Vector2i(1 if way.x > 0.0 else -1, 0) if absf(way.x) >= absf(way.z) \
			else Vector2i(0, 1 if way.z > 0.0 else -1)
		if not wanted.is_empty() and (facing.x != 0) != (shift.x != 0):
			continue
		cubes[key] = facing
	return cubes


## The stand's colour: the one colour asked for, the darkest of the colours
## it is cut to, or black, as sets' stands are.
static func _stand_colour(grid: Grid, options: Options, library: PartLibrary) -> int:
	if options.colours == "one":
		return options.colour
	if options.colours == "limit" and library != null and not grid.shares.is_empty():
		var darkest: int = grid.dominant
		var least: float = INF
		for code: Variant in grid.shares:
			var known: PartLibrary.BrickColor = library.color(int(code))
			if known != null and known.rgb.get_luminance() < least:
				least = known.rgb.get_luminance()
				darkest = int(code)
		return darkest
	return STAND_COLOUR


# -- what is thinner than a stud ----------------------------------------------


## Every cell the surface passes through, whether or not it holds the
## middle of the cell: a triangle against each cell its box reaches, by
## separating axes (Akenine-Möller). A triangle inside one cell, which is
## most of a scan's, is that cell's without a test.
static func _touched(grid: Grid, points: PackedVector3Array, count: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(grid.state.size())
	var top_x: int = grid.across - 1
	var top_j: int = grid.tall - 1
	var top_z: int = grid.deep - 1
	for t: int in count:
		var a: Vector3 = points[3 * t]
		var b: Vector3 = points[3 * t + 1]
		var c: Vector3 = points[3 * t + 2]
		var low: Vector3 = a.min(b).min(c)
		var high: Vector3 = a.max(b).max(c)
		var x0: int = clampi(floori(low.x), 0, top_x)
		var x1: int = clampi(floori(high.x), 0, top_x)
		var j0: int = clampi(floori(low.y), 0, top_j)
		var j1: int = clampi(floori(high.y), 0, top_j)
		var z0: int = clampi(floori(low.z), 0, top_z)
		var z1: int = clampi(floori(high.z), 0, top_z)
		if x0 == x1 and j0 == j1 and z0 == z1:
			out[grid.index(x0, j0, z0)] = 1
			continue
		for x: int in range(x0, x1 + 1):
			for z: int in range(z0, z1 + 1):
				for j: int in range(j0, j1 + 1):
					var i: int = grid.index(x, j, z)
					if out[i] == 0 and _crosses(a, b, c, Vector3(x + 0.5, j + 0.5, z + 0.5)):
						out[i] = 1
	return out


## Whether the triangle a b c meets the unit cell round [param centre].
static func _crosses(a: Vector3, b: Vector3, c: Vector3, centre: Vector3) -> bool:
	var v0: Vector3 = a - centre
	var v1: Vector3 = b - centre
	var v2: Vector3 = c - centre
	if minf(v0.x, minf(v1.x, v2.x)) > 0.5 or maxf(v0.x, maxf(v1.x, v2.x)) < -0.5 \
			or minf(v0.y, minf(v1.y, v2.y)) > 0.5 or maxf(v0.y, maxf(v1.y, v2.y)) < -0.5 \
			or minf(v0.z, minf(v1.z, v2.z)) > 0.5 or maxf(v0.z, maxf(v1.z, v2.z)) < -0.5:
		return false
	var e0: Vector3 = v1 - v0
	var e1: Vector3 = v2 - v1
	var e2: Vector3 = v0 - v2
	var n: Vector3 = e0.cross(e1)
	if absf(n.dot(v0)) > 0.5 * (absf(n.x) + absf(n.y) + absf(n.z)):
		return false
	for e: Vector3 in [e0, e1, e2]:
		if _parted(Vector3(0.0, -e.z, e.y), v0, v1, v2) \
				or _parted(Vector3(e.z, 0.0, -e.x), v0, v1, v2) \
				or _parted(Vector3(-e.y, e.x, 0.0), v0, v1, v2):
			return false
	return true


## Whether [param axis] separates the triangle from the unit cell round 0.
static func _parted(axis: Vector3, v0: Vector3, v1: Vector3, v2: Vector3) -> bool:
	var p0: float = axis.dot(v0)
	var p1: float = axis.dot(v1)
	var p2: float = axis.dot(v2)
	var r: float = 0.5 * (absf(axis.x) + absf(axis.y) + absf(axis.z))
	return minf(p0, minf(p1, p2)) > r or maxf(p0, maxf(p1, p2)) < -r


## The cells a part of the model thinner than a stud or a plate passes
## through, kept: measured only where the middle of a cell is inside, a
## fox's legs never reached the grid, its body floated and the mend took
## every part out. A cell the surface passes through counts where nothing
## measured is beside it, above it, below it or on a diagonal, so a thick
## body comes out no fatter; then the cells it passes through between such
## a part and the body, so the two meet. One plate thick, it is made two
## after ([method _two_plates]).
static func _thin(grid: Grid, touched: PackedByteArray) -> void:
	var total: int = grid.state.size()
	grid.added.resize(total)
	var tall: int = grid.tall
	var column: int = grid.tall * grid.deep
	var candidates := PackedInt32Array()
	for i: int in total:
		if touched[i] == 1 and grid.state[i] == 0:
			candidates.append(i)
	if candidates.is_empty():
		return
	var thin := PackedInt32Array()
	for i: int in candidates:
		var x: int = i / column
		var z: int = (i / tall) % grid.deep
		var j: int = i % tall
		var near: bool = false
		for dx: int in range(maxi(x - 1, 0), mini(x + 2, grid.across)):
			for dz: int in range(maxi(z - 1, 0), mini(z + 2, grid.deep)):
				var base: int = (dx * grid.deep + dz) * tall
				for dj: int in range(maxi(j - 1, 0), mini(j + 2, tall)):
					if grid.state[base + dj] == 1:
						near = true
						break
				if near:
					break
			if near:
				break
		if not near:
			thin.append(i)
	for i: int in thin:
		grid.added[i] = 1
	if thin.is_empty():
		return
	# Where a thin part meets the body: the cells it passes through there.
	var seams := PackedInt32Array()
	for i: int in candidates:
		if grid.added[i] != 0:
			continue
		for n: int in _faces(grid, i):
			if grid.added[n] == 1:
				seams.append(i)
				break
	for i: int in seams:
		grid.added[i] = 1
	for i: int in thin + seams:
		grid.state[i] = 1
	grid.thin = thin.size() + seams.size()


## A part one plate thick made two, so its plates can cross each other's
## joints: plates side by side in one layer hold nothing. Each such cell,
## measured or passed through (_thin), is given the one under it (over it
## on the ground), added, so it is laid plain. Only the thin parts' were
## once, and a wing measured a plate thick, the Bell X-1's at 48 studs, came
## apart at its tip in plates the check took out (42 of its studs and
## plates, with its sides turned or upright), so its turned build was laid
## again whole.
static func _two_plates(grid: Grid) -> void:
	var total: int = grid.state.size()
	if grid.added.size() != total:
		grid.added.resize(total)
	var tall: int = grid.tall
	var thicker := PackedInt32Array()
	for i: int in total:
		if grid.state[i] != 1:
			continue
		var j: int = i % tall
		if j + 1 < tall and grid.state[i + 1] == 1 or j > 0 and grid.state[i - 1] == 1:
			continue
		if j > 0:
			thicker.append(i - 1)
		elif j + 1 < tall:
			thicker.append(i + 1)
	for i: int in thicker:
		grid.state[i] = 1
		grid.added[i] = 1
	grid.thin += thicker.size()


## The cells beside [param i], above and below it, inside the grid.
static func _faces(grid: Grid, i: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var tall: int = grid.tall
	var column: int = grid.tall * grid.deep
	var x: int = i / column
	var z: int = (i / tall) % grid.deep
	var j: int = i % tall
	if j > 0:
		out.append(i - 1)
	if j + 1 < tall:
		out.append(i + 1)
	if z > 0:
		out.append(i - tall)
	if z + 1 < grid.deep:
		out.append(i + tall)
	if x > 0:
		out.append(i - column)
	if x + 1 < grid.across:
		out.append(i + column)
	return out


# -- pieces apart -------------------------------------------------------------


## The model's pieces, each its cells, largest first: cells joined face to
## face.
static func _pieces(grid: Grid) -> Array:
	var total: int = grid.state.size()
	var seen := PackedByteArray()
	seen.resize(total)
	var out: Array = []
	for start: int in total:
		if grid.state[start] != 1 or seen[start] == 1:
			continue
		var piece := PackedInt32Array([start])
		seen[start] = 1
		var n: int = 0
		while n < piece.size():
			for next: int in _faces(grid, piece[n]):
				if grid.state[next] == 1 and seen[next] == 0:
					seen[next] = 1
					piece.append(next)
			n += 1
		out.append(piece)
	out.sort_custom(func(a: PackedInt32Array, b: PackedInt32Array) -> bool:
		return a.size() > b.size())
	return out


## How far a piece apart may be joined from, in the join's costs: four
## studs across empty air at 24 studs, eight at 48.
static func _join_reach(studs: int) -> int:
	return JOIN_STUD * maxi(4, studs / 6)


## Join, don't drop. Each piece apart from the largest is joined to the
## rest by the cheapest way there: along the model's own surface where it
## is thinner than a stud, else straight through the air, a plate up or
## down costing less than a stud across, so a join is a pillar more than a
## bridge. The largest piece, if it stands on nothing, is stood on the
## ground or on a piece that is. A piece too far to join that stands on the
## ground is kept, for a stand to join; any other is left out, and said.
## Taking every piece but the largest out (as this once did) laid nothing at
## all for a fox whose body floated over legs it had not measured.
static func _join(grid: Grid, touched: PackedByteArray, studs: int) -> void:
	if grid.added.is_empty():
		grid.added.resize(grid.state.size())
	var pieces: Array = _pieces(grid)
	if pieces.is_empty():
		return
	var cells: int = 0
	for piece: PackedInt32Array in pieces:
		cells += piece.size()
	# A speck: a few cells of a scan's dust, which a stand would not be
	# built for.
	var speck: int = maxi(4, cells / 400)
	var main: PackedInt32Array = pieces[0]
	var kept := PackedInt32Array(main)
	var grounded: Array = []
	for n: int in range(1, pieces.size()):
		var piece: PackedInt32Array = pieces[n]
		if piece.size() >= speck and _on_ground(grid, piece):
			grounded.append(n)
			kept.append_array(piece)
	# The largest piece, standing on nothing: a pillar to the ground, or to
	# a piece that stands on it.
	if not _on_ground(grid, main):
		var reach: Dictionary = _reach(grid, touched, main, -1, 1 << 20)
		var dist: PackedInt32Array = reach["dist"]
		var best: int = -1
		for x: int in grid.across:
			for z: int in grid.deep:
				var i: int = grid.index(x, 0, z)
				if dist[i] >= 0 and (best < 0 or dist[i] < dist[best]):
					best = i
		for n: int in grounded:
			for i: int in (pieces[n] as PackedInt32Array):
				if dist[i] >= 0 and (best < 0 or dist[i] < dist[best]):
					best = i
		if best >= 0:
			var path: PackedInt32Array = _trace(grid, reach, best)
			path.append_array(_widened(grid, path))
			path.append_array(_two_thick(grid, path))
			grid.joins.append({"cells": main.size(), "path": path.size(),
				"to": "the ground", "way": "pillar"})
			kept.append_array(path)
	var rest: Array = []
	for n: int in range(1, pieces.size()):
		if not grounded.has(n):
			rest.append(n)
	if rest.is_empty():
		return
	var limit: int = _join_reach(studs)
	var reach: Dictionary = _reach(grid, touched, kept, JOIN_STUD * 2, limit)
	var dist: PackedInt32Array = reach["dist"]
	# What holds a piece joined here: the rest, and each piece joined, with its
	# way. A post stands only on that.
	var held := PackedByteArray()
	held.resize(grid.state.size())
	for i: int in kept:
		held[i] = 1
	for n: int in rest:
		var piece: PackedInt32Array = pieces[n]
		# From the cell beside it the way there is cheapest, and of those the
		# one nearest its middle: from the first found, a pillar stood under a
		# corner of a cube and carried it on one stud's edge.
		var middle := Vector2.ZERO
		for i: int in piece:
			middle += Vector2(i / (grid.tall * grid.deep), (i / grid.tall) % grid.deep)
		middle /= float(piece.size())
		var best: int = -1
		var off: float = INF
		for i: int in piece:
			for next: int in _faces(grid, i):
				if grid.state[next] == 1 or dist[next] < 0:
					continue
				var here: float = Vector2(next / (grid.tall * grid.deep),
					(next / grid.tall) % grid.deep).distance_to(middle)
				if best < 0 or dist[next] < dist[best] or (dist[next] == dist[best] and here < off):
					best = next
					off = here
		if best >= 0:
			var path: PackedInt32Array = _trace(grid, reach, best)
			var way: String = _way(path)
			var to_ground: bool = bool(reach.get("grounded", false))
			if to_ground and piece.size() < speck:
				# A speck joined only by a pillar of its own to the floor is dust.
				for i: int in path:
					grid.state[i] = 0
					grid.added[i] = 0
			else:
				# Held where its weight is when the way, levered from where it
				# meets what holds it, is past what one stud of it holds.
				var centre: Vector2 = middle + Vector2(0.5, 0.5)
				var root: int = path[path.size() - 1]
				var lever: float = Vector2(root / (grid.tall * grid.deep) + 0.5,
					(root / grid.tall) % grid.deep + 0.5).distance_to(centre)
				var post: Dictionary = _post(grid, piece, centre, held) \
					if _past_a_stud(piece.size(), lever) else {}
				var under: PackedInt32Array = post.get("cells", PackedInt32Array())
				if bool(post.get("rest", false)):
					# The post stands on the model: it is the join, and the way
					# across the air is not laid.
					for i: int in path:
						grid.state[i] = 0
						grid.added[i] = 0
					path = under
					way = "pillar"
					to_ground = false
				else:
					if piece.size() >= speck:
						path.append_array(_widened(grid, path))
					path.append_array(_two_thick(grid, path))
					path.append_array(under)
				for i: int in piece + path:
					held[i] = 1
				var join: Dictionary = {"cells": piece.size(), "path": path.size(),
					"to": "the ground" if to_ground else "the rest", "way": way}
				if not under.is_empty() and not bool(post.get("rest", false)):
					join["post"] = under.size()
				grid.joins.append(join)
				continue
		for i: int in piece:
			grid.state[i] = 2
		grid.dropped += piece.size()
		grid.left_out.append(_described(grid, piece,
			"a speck apart from the rest" if piece.size() < speck
			else "a piece apart from the rest, too far from it to join"))


## Whether a piece has a cell on the ground.
static func _on_ground(grid: Grid, piece: PackedInt32Array) -> bool:
	for i: int in piece:
		if i % grid.tall == 0:
			return true
	return false


## The cheapest way from [param sources] to every cell, as far as [param
## limit]: {"dist" (-1 not reached), "from"}. Through the model's cells
## free, along its surface cheaply, through the air dearly; from the ground
## too, at [param ground] more, when it is not -1 (a piece may stand on its
## own pillar). By buckets, the costs being small whole numbers.
static func _reach(grid: Grid, touched: PackedByteArray, sources: PackedInt32Array,
		ground: int, limit: int) -> Dictionary:
	var total: int = grid.state.size()
	var dist := PackedInt32Array()
	dist.resize(total)
	dist.fill(-1)
	var from := PackedInt32Array()
	from.resize(total)
	from.fill(-1)
	# Arrays, not packed ones: a packed array in a dictionary is copied on
	# every append.
	var buckets: Dictionary = {}    ## distance -> Array of cells
	for i: int in sources:
		dist[i] = 0
		from[i] = i
	buckets[0] = Array(sources)
	if ground >= 0:
		for x: int in grid.across:
			for z: int in grid.deep:
				var i: int = grid.index(x, 0, z)
				var d: int = ground + _cost(grid, touched, i, true)
				if d <= limit and (dist[i] < 0 or d < dist[i]):
					dist[i] = d
					from[i] = -2
					if not buckets.has(d):
						buckets[d] = []
					(buckets[d] as Array).append(i)
	var d: int = 0
	while d <= limit and not buckets.is_empty():
		if not buckets.has(d):
			d += 1
			continue
		var here: Array = buckets[d]
		var n: int = 0
		while n < here.size():
			var i: int = here[n]
			n += 1
			if dist[i] != d:
				continue
			for next: int in _faces(grid, i):
				var nd: int = d + _cost(grid, touched, next, absi(next - i) == 1)
				if nd > limit or (dist[next] >= 0 and nd >= dist[next]):
					continue
				dist[next] = nd
				from[next] = i
				# A free step, into the model, lands in this same bucket and is
				# read before it is done.
				if not buckets.has(nd):
					buckets[nd] = []
				(buckets[nd] as Array).append(next)
		buckets.erase(d)
		d += 1
	return {"dist": dist, "from": from}


## What a step into cell [param i] costs: nothing into the model, little
## along its surface, more through the air; a plate up or down is less
## than a stud across.
static func _cost(grid: Grid, touched: PackedByteArray, i: int, upright: bool) -> int:
	if grid.state[i] == 1:
		return 0
	if touched[i] == 1:
		return SURFACE_PLATE if upright else SURFACE_STUD
	return JOIN_PLATE if upright else JOIN_STUD


## The way back from [param start] to where [param reach] began, its cells
## made the model's: the cells added. Says in reach["grounded"] whether it
## began on the ground.
static func _trace(grid: Grid, reach: Dictionary, start: int) -> PackedInt32Array:
	var from: PackedInt32Array = reach["from"]
	var path := PackedInt32Array()
	var at: int = start
	reach["grounded"] = false
	for _step: int in grid.state.size():
		if grid.state[at] != 1:
			grid.state[at] = 1
			grid.added[at] = 2
			path.append(at)
		var back: int = from[at]
		if back == -2:
			reach["grounded"] = true
			break
		if back < 0 or back == at:
			break
		at = back
	return path


## A path two studs square, not one: the cells beside each of its cells on
## one side and the next, made the model's, for a join to be 2 x 2 bricks and
## plates, four studs to a joint, and not a column of 1 x 1s that a cube on
## it bends over. The cells added.
static func _widened(grid: Grid, path: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var column: int = grid.tall * grid.deep
	for i: int in path:
		var x: int = i / column
		var z: int = (i / grid.tall) % grid.deep
		var dx: int = column if x + 1 < grid.across else -column
		var dz: int = grid.tall if z + 1 < grid.deep else -grid.tall
		for next: int in [i + dx, i + dz, i + dx + dz]:
			if next >= 0 and next < grid.state.size() and grid.state[next] == 0:
				grid.state[next] = 1
				grid.added[next] = 2
				out.append(next)
	return out


## A join's cells one plate thick made two, as [method _two_plates] makes a
## thin part's, which ran before the join was laid: a way across the air one
## plate thick is laid in plates side by side in one layer, each a piece of
## its own, and what it was to join hangs on nothing. Objaverse's moon at 48
## studs, a flat disc floating free six studs behind its mountains (no stick
## in the file), was joined by such a bridge, two studs wide and a plate
## thick; laid, the bridge was six plates apart, the moon (122 parts) a piece
## that touched only them, which no tie could reach, and the check took it
## out, turned build or not (round forty-nine). Each such cell is given the
## one under it, or over it where that is not free: the cells added. A
## pillar's are each on the one under it already, and stay as they were.
static func _two_thick(grid: Grid, path: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var tall: int = grid.tall
	for i: int in path:
		var j: int = i % tall
		if j + 1 < tall and grid.state[i + 1] == 1 or j > 0 and grid.state[i - 1] == 1:
			continue
		var next: int = -1
		if j > 0 and grid.state[i - 1] == 0:
			next = i - 1
		elif j + 1 < tall and grid.state[i + 1] == 0:
			next = i + 1
		if next < 0:
			continue
		grid.state[next] = 1
		grid.added[next] = 2
		out.append(next)
	return out


## Whether a piece of [param cells] studs and plates, its centre of mass
## [param lever] studs across from where its way meets what holds it, is past
## what one stud of that way holds: its weight (a 2 x 4 brick's, [constant
## Balance.BRICK_GRAMS], over the 24 it fills, a cell) levered that far,
## against a stud's working load ([constant Balance.ALLOWABLE_N]) half a stud
## from the edge it would turn on, as Balance weighs a joint. One stud is the
## weakest joint a way laid in plates may have: Objaverse's moon at 48 studs
## (456 cells, 11.8 studs from its way's root) hung that way's plates on one
## and two studs at up to 9.9 times their working load (round fifty).
static func _past_a_stud(cells: int, lever: float) -> bool:
	var newtons: float = cells * Balance.BRICK_GRAMS / 24.0 / 1000.0 * Balance.GRAVITY
	return newtons * lever > Balance.ALLOWABLE_N * 0.5


## A post two studs square under [param piece]'s centre of mass ([param
## centre], studs across and along), from under its lowest cell in each of
## the post's columns straight down to what [param held] holds, or the
## ground: where a builder holds a piece out in the air, its moon on a stick,
## never the tip of an arm. Its cells made the model's (added), in
## {"cells", "rest": whether every column stands on the model, not the
## ground}; nothing where the piece has no cell over the post's columns, or
## a column would stand on what nothing holds yet (a piece apart, which may
## yet be left out), or on the piece's own way.
static func _post(grid: Grid, piece: PackedInt32Array, centre: Vector2,
		held: PackedByteArray) -> Dictionary:
	var tall: int = grid.tall
	var column: int = tall * grid.deep
	var x0: int = clampi(roundi(centre.x - 1.0), 0, maxi(grid.across - 2, 0))
	var z0: int = clampi(roundi(centre.y - 1.0), 0, maxi(grid.deep - 2, 0))
	# The piece's lowest plate in each of the post's columns.
	var lowest: Dictionary = {}    ## Vector2i -> plate
	for i: int in piece:
		var at := Vector2i(i / column, (i / tall) % grid.deep)
		if at.x >= x0 and at.x <= x0 + 1 and at.y >= z0 and at.y <= z0 + 1:
			lowest[at] = mini(int(lowest.get(at, tall)), i % tall)
	if lowest.is_empty():
		return {}
	var top: int = tall
	for at: Variant in lowest:
		top = mini(top, int(lowest[at]))
	var cells := PackedInt32Array()
	var rest: bool = true
	for x: int in range(x0, mini(x0 + 2, grid.across)):
		for z: int in range(z0, mini(z0 + 2, grid.deep)):
			var j: int = int(lowest.get(Vector2i(x, z), top)) - 1
			while j >= 0 and grid.state[grid.index(x, j, z)] != 1:
				cells.append(grid.index(x, j, z))
				j -= 1
			if j < 0:
				rest = false
			elif held[grid.index(x, j, z)] != 1:
				return {}
	for i: int in cells:
		grid.state[i] = 1
		grid.added[i] = 2
	return {"cells": cells, "rest": rest}


## Whether a path is more up and down than across.
static func _way(path: PackedInt32Array) -> String:
	var upright: int = 0
	for n: int in range(1, path.size()):
		if absi(path[n] - path[n - 1]) == 1:
			upright += 1
	return "pillar" if upright * 2 >= path.size() - 1 else "bridge"


## A piece said by where it is: its cells, its corners in studs and plates,
## and why.
static func _described(grid: Grid, piece: PackedInt32Array, why: String) -> Dictionary:
	var low := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var high := -low
	var column: int = grid.tall * grid.deep
	for i: int in piece:
		var at := Vector3i(i / column, i % grid.tall, (i / grid.tall) % grid.deep)
		low = low.min(at)
		high = high.max(at)
	return {"cells": piece.size(), "low": low, "high": high, "why": why}


# -- what it stands on --------------------------------------------------------


## The most studs any one foot stands on: the cells on the ground in pieces
## side by side.
static func _widest_foot(feet: Dictionary) -> int:
	var seen: Dictionary = {}
	var widest: int = 0
	for key: Variant in feet:
		if seen.has(key):
			continue
		var count: int = 0
		var stack: Array = [key]
		seen[key] = true
		while not stack.is_empty():
			var here: Vector2i = stack.pop_back()
			count += 1
			for step: Vector2i in Shapes.OUT:
				var next: Vector2i = here + step
				if feet.has(next) and not seen.has(next):
					seen[next] = true
					stack.append(next)
		widest = maxi(widest, count)
	return widest


## Whether it stands as measured, and the stand it is laid on if not: on
## feet none bigger than [constant THIN_FOOT] studs (a fox's legs, an
## aircraft's wheels); with its centre of mass within half a stud of the
## edge of what it stands on, or past it; or in pieces on the ground that
## nothing else joins. A stand covers what it stands on and its centre of
## mass a stud and a half round, and a stud more, inside its own bounds.
## Balance weighs it once laid.
static func _stance(grid: Grid, options: Options) -> void:
	var feet: Dictionary = {}       ## Vector2i -> true
	var mass := Vector2.ZERO
	var count: int = 0
	var plan: int = 0
	for x: int in grid.across:
		for z: int in grid.deep:
			var base: int = grid.index(x, 0, z)
			var any: bool = false
			for j: int in grid.tall:
				if grid.state[base + j] == 1:
					any = true
					mass += Vector2(x + 0.5, z + 0.5)
					count += 1
			if any:
				plan += 1
			if grid.state[base] == 1:
				feet[Vector2i(x, z)] = true
	grid.on_ground = feet.size()
	grid.plan_studs = plan
	if count == 0:
		return
	mass /= float(count)
	var corners := PackedVector2Array()
	for key: Variant in feet:
		var cell: Vector2i = key
		corners.append_array([Vector2(cell), Vector2(cell.x + 1, cell.y),
			Vector2(cell.x + 1, cell.y + 1), Vector2(cell.x, cell.y + 1)])
	var hull: PackedVector2Array = Geometry2D.convex_hull(corners)
	if hull.size() > 1 and hull[0].is_equal_approx(hull[hull.size() - 1]):
		hull.resize(hull.size() - 1)
	grid.margin = float(Balance.margin_in(hull, mass)["margin"]) if hull.size() >= 3 else -1.0
	var ground_pieces: int = 0
	for piece: PackedInt32Array in _pieces(grid):
		if _on_ground(grid, piece):
			ground_pieces += 1
	grid.standing_apart = ground_pieces
	if not options.stand or feet.is_empty():
		return
	var why: String = ""
	if ground_pieces > 1:
		why = "it stands in %d pieces that only the ground would join" % ground_pieces
	elif grid.margin < 0.0:
		why = "it would tip, its centre of mass %s studs past what it stands on" % Balance.studs(
			-grid.margin)
	elif grid.margin < Balance.SPARE:
		why = "it would all but tip, its centre of mass %s studs inside what it stands on" \
			% Balance.studs(grid.margin)
	elif _widest_foot(feet) <= THIN_FOOT:
		why = "it stands on %d stud%s, on feet none bigger than %d" % [grid.on_ground,
			"" if grid.on_ground == 1 else "s", THIN_FOOT]
	if why.is_empty():
		return
	var low := Vector2i(floori(mass.x - 1.5), floori(mass.y - 1.5))
	var high := Vector2i(ceili(mass.x + 1.5), ceili(mass.y + 1.5))
	for key: Variant in feet:
		var foot: Vector2i = key
		low = low.min(foot)
		high = high.max(foot + Vector2i.ONE)
	low = (low - Vector2i.ONE).max(Vector2i.ZERO)
	high = (high + Vector2i.ONE).min(Vector2i(grid.across, grid.deep))
	grid.stand = Rect2i(low, high - low)
	grid.stand_why = why


## Where a column is inside, from the faces a ray up it crosses: in at a
## face looking down, out at one looking up, and inside wherever more have
## been gone in by than come out of — so two shells that overlap, a body and
## the ears pushed into it, are one solid. A surface whose faces disagree
## which way is out is read the old way instead: in, out, in, out. And one
## left open — a scanned statue with no underside, a sculpt with no top —
## is closed: from the ground, where the first face the ray meets faces up
## and so was met from inside; never up into the sky.
static func _spans(list: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var winding: int = 0
	var start: float = 0.0
	var sound: bool = true
	var last := Vector3(-INF, 0.0, -1.0)
	var hits: Array[Vector3] = []
	for hit: Vector3 in list:
		# The same face twice, from a seam the ray ran along.
		if hit.y == last.y and absf(hit.x - last.x) < 0.0001:
			continue
		last = hit
		hits.append(hit)
	for hit: Vector3 in hits:
		var before: int = winding
		winding += -1 if hit.y > 0.0 else 1
		if winding < 0:
			sound = false
			break
		if before == 0 and winding > 0:
			start = hit.x
		elif before > 0 and winding == 0 and hit.x - start > 0.001:
			out.append(start)
			out.append(hit.x)
	if sound and winding == 0:
		return out
	out = PackedFloat32Array()
	if hits.size() % 2 == 1:
		if hits[0].y > 0.0:
			hits.push_front(Vector3(0.0, -1.0, -1.0))
		else:
			hits.pop_back()
	for n: int in range(0, hits.size() - 1, 2):
		out.append(hits[n].x)
		out.append(hits[n + 1].x)
	return out


## Each triangle flat (1) where its corners' normals are its own: a facet,
## not part of a curve.
static func _flat_faces(mesh: MeshFile) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(mesh.triangle_count())
	var limit: float = cos(deg_to_rad(FLAT_DEGREES))
	for t: int in mesh.triangle_count():
		var a: Vector3 = mesh.positions[3 * t]
		var face: Vector3 = (mesh.positions[3 * t + 1] - a).cross(mesh.positions[3 * t + 2] - a)
		if face.length_squared() <= 0.0:
			continue
		face = face.normalized()
		var flat: bool = true
		for corner: int in 3:
			if absf(mesh.normals[3 * t + corner].dot(face)) < limit:
				flat = false
				break
		out[t] = 1 if flat else 0
	return out


## Hollowed: every cell further in than the walls left out. Worked out as
## a box worn away from the outside one direction at a time.
static func _hollow(grid: Grid) -> void:
	var total: int = grid.state.size()
	var deep_in := PackedByteArray()
	deep_in.resize(total)
	for i: int in total:
		deep_in[i] = 1 if grid.state[i] == 1 else 0
	deep_in = _worn(grid, deep_in, Vector3i(1, 0, 0), WALL_STUDS)
	deep_in = _worn(grid, deep_in, Vector3i(0, 0, 1), WALL_STUDS)
	deep_in = _worn(grid, deep_in, Vector3i(0, 1, 0), WALL_PLATES)
	# In whole courses, so the walls round the hollow are bricks: cut through
	# a course, the hollow's floor and ceiling were a layer of plates each and
	# a hollow sphere came out a fifth more parts than a solid one.
	for x: int in grid.across:
		for z: int in grid.deep:
			for k: int in grid.tall / 3:
				var whole: bool = true
				for n: int in 3:
					whole = whole and deep_in[grid.index(x, 3 * k + n, z)] == 1
				if not whole:
					continue
				for n: int in 3:
					grid.state[grid.index(x, 3 * k + n, z)] = 3
					grid.hollowed += 1


## [param cells] kept only where [param reach] more of them run on either
## side along [param along].
static func _worn(grid: Grid, cells: PackedByteArray, along: Vector3i,
		reach: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(cells.size())
	var size := Vector3i(grid.across, grid.tall, grid.deep)
	var length: int = size.x if along.x == 1 else (size.y if along.y == 1 else size.z)
	var before := PackedInt32Array()
	before.resize(length)
	for a: int in (size.y if along.x == 1 else size.x):
		for b: int in (size.y if along.z == 1 else size.z):
			var line := PackedInt32Array()
			line.resize(length)
			for n: int in length:
				var at: Vector3i = _on_line(along, a, b, n)
				line[n] = grid.index(at.x, at.y, at.z)
			var run: int = 0
			for n: int in length:
				run = run + 1 if cells[line[n]] == 1 else 0
				before[n] = run
			run = 0
			for n: int in range(length - 1, -1, -1):
				run = run + 1 if cells[line[n]] == 1 else 0
				if before[n] > reach and run > reach:
					out[line[n]] = 1
	return out


## The [param n]th cell of the line along [param along] through the two
## other coordinates [param a] and [param b], as Vector3i(x, j, z).
static func _on_line(along: Vector3i, a: int, b: int, n: int) -> Vector3i:
	if along.x == 1:
		return Vector3i(n, a, b)
	if along.z == 1:
		return Vector3i(a, b, n)
	return Vector3i(a, n, b)


# -- colour -------------------------------------------------------------------


## The colour of each cell: the surface's colour over it, matched to a real
## LEGO colour as a mosaic is (in Oklab, where equal distances look equally
## different), each surface cell the colour most of its surface is, and the
## inside the colour of the surface nearest it, or under that the colour
## the model is most of.
static func _colour(grid: Grid, mesh: MeshFile, points: PackedVector3Array,
		outward: float, options: Options, library: PartLibrary) -> void:
	if options.colours == "one" or not mesh.coloured:
		_one_colour(grid, options.colour)
		return
	var palette: PackedInt32Array = options.palette
	var lab: Array[Vector3] = []
	for code: int in palette:
		var known: PartLibrary.BrickColor = library.color(code) if library != null else null
		lab.append(HiddenColours.lab(known.rgb if known != null else Color.MAGENTA))
	# Every sample: the cell it colours, its colour to a 32nd, how much
	# surface it stands for.
	var cells := PackedInt32Array()
	var keys := PackedInt32Array()
	var weights := PackedFloat32Array()
	for t: int in mesh.triangle_count():
		# In studs all three ways, for the area and the step inward.
		var a: Vector3 = points[3 * t] * Vector3(1.0, 1.0 / PLATES, 1.0)
		var ab: Vector3 = points[3 * t + 1] * Vector3(1.0, 1.0 / PLATES, 1.0) - a
		var ac: Vector3 = points[3 * t + 2] * Vector3(1.0, 1.0 / PLATES, 1.0) - a
		var normal: Vector3 = ab.cross(ac)
		var area: float = normal.length() / 2.0
		if area <= 0.0:
			continue
		normal = normal / (2.0 * area) * outward
		var longest: float = maxf(ab.length(), maxf(ac.length(), (ac - ab).length()))
		var n: int = clampi(ceili(longest / SAMPLE_STUDS), 1, 96)
		var weight: float = area / float(n * n)
		for i: int in n:
			for k: int in n - i:
				for second: int in (2 if i + k + 1 < n else 1):
					var u: float = (i + (2.0 if second == 1 else 1.0) / 3.0) / n
					var v: float = (k + (2.0 if second == 1 else 1.0) / 3.0) / n
					var on: Vector3 = a + ab * u + ac * v
					var cell: int = _shown_at(grid, on, normal)
					if cell < 0:
						continue
					var c: Color = mesh.colour_at(t, Vector3(1.0 - u - v, u, v))
					cells.append(cell)
					keys.append((roundi(clampf(c.r, 0.0, 1.0) * 31.0) << 10)
						| (roundi(clampf(c.g, 0.0, 1.0) * 31.0) << 5)
						| roundi(clampf(c.b, 0.0, 1.0) * 31.0))
					weights.append(weight)
	if cells.is_empty():
		_one_colour(grid, options.colour)
		return
	var nearest: Dictionary = {}     ## key -> palette index
	var area_of: Dictionary = {}     ## palette index -> area
	for s: int in keys.size():
		var at: int = _nearest(keys[s], lab, nearest, [])
		area_of[at] = float(area_of.get(at, 0.0)) + weights[s]
	# Cut to the colours it uses most, the rest matched again among them.
	if options.colours == "limit":
		var ranked: Array = area_of.keys()
		ranked.sort_custom(func(p: int, q: int) -> bool: return area_of[p] > area_of[q])
		var kept: Array = ranked.slice(0, maxi(1, options.limit))
		nearest = {}
		area_of = {}
		for s: int in keys.size():
			var at: int = _nearest(keys[s], lab, nearest, kept)
			area_of[at] = float(area_of.get(at, 0.0)) + weights[s]
	var votes: Dictionary = {}       ## cell -> {palette index: area}
	for s: int in keys.size():
		var at: int = nearest[keys[s]]
		if not votes.has(cells[s]):
			votes[cells[s]] = {}
		var vote: Dictionary = votes[cells[s]]
		vote[at] = float(vote.get(at, 0.0)) + weights[s]
	var most: int = -1
	var all_area: float = 0.0
	for at: Variant in area_of:
		all_area += float(area_of[at])
		if most < 0 or float(area_of[at]) > float(area_of[most]):
			most = int(at)
	grid.dominant = palette[most]
	for at: Variant in area_of:
		grid.shares[palette[int(at)]] = float(area_of[at]) / maxf(all_area, 0.000001)
	var frontier: Array[int] = []
	for cell: Variant in votes:
		var vote: Dictionary = votes[cell]
		var best: int = -1
		for at: Variant in vote:
			if best < 0 or float(vote[at]) > float(vote[best]):
				best = int(at)
		grid.colour[int(cell)] = palette[best]
		frontier.append(int(cell))
	# Inward from the surface two cells, then the main colour: hidden, and
	# one colour is fewer, larger bricks.
	for _depth: int in 2:
		var next: Array[int] = []
		for i: int in frontier:
			var x: int = i / (grid.deep * grid.tall)
			var z: int = (i / grid.tall) % grid.deep
			var j: int = i % grid.tall
			for step: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0),
					Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				var o := Vector3i(x, j, z) + step
				if o.x < 0 or o.y < 0 or o.z < 0 or o.x >= grid.across or o.y >= grid.tall \
						or o.z >= grid.deep:
					continue
				var k: int = grid.index(o.x, o.y, o.z)
				if grid.state[k] == 1 and grid.colour[k] < 0:
					grid.colour[k] = grid.colour[i]
					next.append(k)
		frontier = next
	for i: int in grid.state.size():
		if grid.state[i] == 1 and grid.colour[i] < 0:
			grid.colour[i] = grid.dominant


static func _one_colour(grid: Grid, one: int) -> void:
	for i: int in grid.state.size():
		if grid.state[i] == 1:
			grid.colour[i] = one
	grid.dominant = one
	grid.shares = {one: 1.0}


## The cell whose face shows the surface at [param on] (studs all three
## ways), which faces [param faces]: going out from just inside it, the last
## of the model's cells before the air; or, where the grid stops short of the
## surface, the first going in. A cell is coloured by what can be seen of it,
## as ObjToSchematic's smart averaging colours a block by its visible faces
## only: a sample stepped a fixed way in landed in a cell under the one that
## shows, and the one that shows took its colour from its neighbours. -1 for
## a surface the build hides: more of the model than [constant HIDDEN_STUDS]
## in front of it.
static func _shown_at(grid: Grid, on: Vector3, faces: Vector3) -> int:
	# Buried in another part of the model: a figure's head under its hair,
	# whose skin coloured the hair's cells. A quarter of a stud out, past the
	# third of a stud the surface is measured to, it is still inside, and a
	# quarter in too. Inside ahead and not behind, it is a face wound the
	# other way round from the rest, and faces the other way.
	var ahead: Vector3 = on + faces * BURIED_STUDS
	var behind: Vector3 = on - faces * BURIED_STUDS
	var normal: Vector3 = faces
	if grid.within(Vector3(ahead.x, ahead.y * PLATES, ahead.z)):
		if grid.within(Vector3(behind.x, behind.y * PLATES, behind.z)):
			return -1
		normal = -faces
	var cell: int = _cell_of(grid, on - normal * 0.3)
	if cell < 0:
		cell = _cell_of(grid, on)
	if cell < 0:
		for k: int in range(1, 5):
			cell = _cell_of(grid, on - normal * (0.3 + 0.25 * k))
			if cell >= 0:
				return cell
		return -1
	var from: Vector3 = on - normal * 0.3
	for k: int in range(1, ceili(HIDDEN_STUDS / 0.25) + 1):
		var next: int = _cell_of(grid, from + normal * (0.25 * k))
		if next < 0:
			return cell
		cell = next
	return -1


## The model's cell holding [param p] (studs all three ways), or -1.
static func _cell_of(grid: Grid, p: Vector3) -> int:
	var x: int = floori(p.x)
	var j: int = floori(p.y * PLATES)
	var z: int = floori(p.z)
	if x < 0 or z < 0 or j < 0 or x >= grid.across or z >= grid.deep or j >= grid.tall:
		return -1
	var i: int = grid.index(x, j, z)
	return i if grid.state[i] == 1 else -1


## The palette colour nearest a sampled one, among [param among] (indices)
## or all of them, as an eye judges (CIEDE2000); remembered by its key.
## Oklab's straight line sent a dark grey to Reddish Brown before Black, and
## Spot's black patches came out brown. The few nearest in a straight line
## in L*a*b* are weighed, which CIEDE2000 never puts more than twice as far.
static func _nearest(key: int, lab: Array[Vector3], known: Dictionary,
		among: Array) -> int:
	if known.has(key):
		return known[key]
	var c := Color(float((key >> 10) & 31) / 31.0, float((key >> 5) & 31) / 31.0,
		float(key & 31) / 31.0)
	var here: Vector3 = HiddenColours.lab(c)
	var straight := PackedFloat32Array()
	straight.resize(lab.size())
	var least: float = INF
	for n: int in lab.size():
		if not among.is_empty() and not among.has(n):
			straight[n] = INF
			continue
		straight[n] = here.distance_to(lab[n])
		least = minf(least, straight[n])
	var best: int = -1
	var gap: float = INF
	for n: int in lab.size():
		if straight[n] > 2.0 * least + 2.0:
			continue
		var d: float = HiddenColours.de2000(here, lab[n])
		if d < gap:
			gap = d
			best = n
	known[key] = best
	return best


## Every part in a colour the LEGO Group makes it in, by Rebrickable's elements: one
## whose colour no element of it comes in is laid in the nearest that does,
## as an eye judges, among the palette (or, cut to a few colours, among
## those). 1.3% of smooth's parts were in a colour no one can buy them in.
## One colour asked for is kept as asked. How many parts changed colour.
static func made_colours(model: Assistant.Model, options: Options, library: PartLibrary) -> int:
	if library == null or options.colours == "one":
		return 0
	var among: Array[int] = []
	if options.colours == "limit":
		for placement: Assistant.Placement in model.placements:
			if not among.has(placement.color):
				among.append(placement.color)
	else:
		for code: int in options.palette:
			among.append(code)
	var labs: Dictionary = {}
	for code: int in among:
		var known: PartLibrary.BrickColor = library.color(code)
		if known != null:
			labs[code] = HiddenColours.lab(known.rgb)
	var chosen: Dictionary = {}     ## "part/colour" -> colour
	var changed: int = 0
	for placement: Assistant.Placement in model.placements:
		var key: String = "%s/%d" % [placement.part, placement.color]
		if not chosen.has(key):
			var id: String = library.resolve(placement.part)
			var best: int = placement.color
			var own: PartLibrary.BrickColor = library.color(placement.color)
			if own != null and library.element_for(id, placement.color).is_empty():
				var here: Vector3 = HiddenColours.lab(own.rgb)
				var gap: float = INF
				for code: Variant in labs:
					if library.element_for(id, int(code)).is_empty():
						continue
					var d: float = HiddenColours.de2000(here, labs[code])
					if d < gap:
						gap = d
						best = int(code)
			chosen[key] = best
		if int(chosen[key]) != placement.color:
			placement.color = int(chosen[key])
			changed += 1
	return changed


# -- laying -------------------------------------------------------------------


## The shape Shapes lays: the grid as its solid, the hollow as a cut kept
## clear, and the surface as asked. Its pieces kept, every one: what Shapes
## cannot join, [method mend] joins, and only what nothing joins is taken
## out, and said.
static func pattern(grid: Grid, options: Options) -> Dictionary:
	var size: Array = [grid.across, grid.tall, grid.deep]
	var cuts: Array = []
	if grid.hollowed > 0:
		cuts.append({Shapes.GRID: {"from": [0, 0, 0], "size": size, "colour_at": grid.hollow_at,
			"keep": true}})
	var shape: Dictionary = {"pattern": "shape", "at": {"x": 0, "y": 0, "z": 0}, "color": grid.dominant,
		"solids": [{Shapes.GRID: {"from": [0, 0, 0], "size": size, "colour_at": grid.colour_at}}],
		"cuts": cuts,
		"surface": "mixed" if options.smooth else "none",
		"top": "smooth" if options.smooth else "studs",
		"panels": options.smooth, "wedges": options.smooth,
		"stitch_first": true, "keep_pieces": true, "colour_shown": true, "bond": options.bond,
		"sold_in": options.palette,
		# One colour asked for is kept (made_colours does not recolour it), so
		# every slope is chosen in it only where it is sold so, by the flag too.
		"sold_only": options.colours == "one",
		"plain_at": _plain_columns(grid),
		"prefer": grid.prefer, "most_cells": grid.across * grid.deep * grid.tall + 1}
	if options.near:
		shape["fine"] = grid.fine
	if not options.carried.is_empty():
		shape["_carried"] = options.carried
	if not grid.cubes.is_empty():
		shape["sideways"] = true
		shape["cubes"] = grid.cubes
		shape["cube_phases"] = grid.cube_phases
		if options.near:
			shape["side_fine"] = grid.side
	return shape


## The columns a cell the measuring added stands in (a part thinner than a
## stud, a join), laid plain: a wing two plates thick in tiles, wedges and
## slopes came apart in loose bits that were taken out, where in plates
## with their studs it held, as Surface plain lays it.
static func _plain_columns(grid: Grid) -> Dictionary:
	var out: Dictionary = {}
	if grid.added.is_empty():
		return out
	var column: int = grid.tall * grid.deep
	for i: int in grid.added.size():
		if grid.added[i] != 0 and grid.state[i] == 1:
			out[Vector2i(i / column, (i / grid.tall) % grid.deep)] = true
	return out


## Every part Brickify may lay, to be loaded before a worker reads them: by
## the numbers Shapes knows them by, and with [param library], the numbers
## LDraw gives them today, which is what goes down.
static func parts_needed(library: PartLibrary = null) -> PackedStringArray:
	var out: Dictionary = {}
	for table: Array in [Shapes.CORE_BRICKS, Shapes.CORE_PLATES, Shapes.TOPS]:
		for entry: Array in table:
			out[str(entry[2])] = true
	for table: Array in [Shapes.Plan.SLOPES, Shapes.Plan.INVERTED]:
		for entry: Array in table:
			for id: Variant in [entry[3], entry[4]]:
				if not str(id).is_empty():
					out[str(id)] = true
	for id: Variant in Shapes.ROUND_PLATES + Shapes.EDGE_PLATES + Patterns.WEDGES \
			+ Shapes.ROUND_BRICKS + Shapes.EDGE_BRICKS:
		out[str(id)] = true
	for id: String in ["30414", "11211", "87087", JOIN_PLATE_PART, ONE_PLATE, ONE_BRICK, Shapes.LEDGE_PART,
			Shapes.CORNER_PLATE]:
		out[id] = true
	for id: Variant in Assistant.PANELS.values():
		out[str(id)] = true
	for table: Array in [STAND_ALONG_X, STAND_ONE_X]:
		for entry: Array in table:
			out[str(entry[1])] = true
	if library != null:
		for id: Variant in out.keys():
			out[library.resolve(str(id))] = true
	return PackedStringArray(out.keys())


## The tables filled on first use, filled here on the main thread rather
## than by a worker laying a model. A part that had not arrived when one was
## filled is not in it, and would never be laid: those are filled again now
## it may be here. A coroutine.
##
## A frame given back between each table and each part ([param job]'s
## slices): filled in one go, on a browser's first Brickify, they held the
## page for two seconds before anything else happened.
static func warm(library: PartLibrary, job: Working.Job = null) -> void:
	for key: Variant in Shapes._parts.keys():
		if (Shapes._parts[key] as Dictionary).is_empty():
			Shapes._parts.erase(key)
	for key: Variant in Shapes._plans.keys():
		if str(Shapes._plans[key]).is_empty():
			Shapes._plans.erase(key)
	# A windscreen read on a worker before its geometry was loaded was kept
	# as none (bigedit, 2026-11-06): read again.
	for key: Variant in Shapes._screens.keys():
		if (Shapes._screens[key] as Dictionary).is_empty():
			Shapes._screens.erase(key)
	if Patterns._wedge_shapes.size() < 4 * Patterns.WEDGES.size():
		Patterns._wedge_shapes.clear()
		Patterns._wedge_prints.clear()
	Shapes._edge_parts.clear()
	Style.norms()
	if job != null:
		await job.next()
	Patterns.wedge_shapes(library)
	if job != null:
		await job.next()
	Shapes.edge_parts(library, 1)
	if job != null:
		await job.next()
	Shapes.edge_parts(library, 3)
	for table: Array in [Shapes.Plan.SLOPES, Shapes.Plan.INVERTED]:
		for entry: Array in table:
			for id: Variant in [entry[3], entry[4]]:
				if job != null and job.due():
					await job.next()
				if not str(id).is_empty():
					Shapes.part(library, str(id), table == Shapes.Plan.INVERTED)
	for id: String in parts_needed(library):
		Minifig.slot_for(library.parts.get(id))
	# The element list, read on first asking: here, not on the worker, which
	# asks it which colours each part is made in (made_colours).
	library.element_for(ONE_BRICK, STAND_COLOUR)


## What is laying a model off the main thread now, from filling the tables
## for it (warm) until its worker is collected: the Brickify panel, or a
## design's sculpt (Assistant). Null when nothing is. Set and read on the
## main thread only.
##
## A build reads and fills Shapes' and Patterns' tables as it goes, which
## are not locked: its own warm clears some of them, and laying a shape
## writes what it said (Shapes.said, Shapes.last). Two builds at once, or a
## design's shapes read on the main thread meanwhile, is two threads in one
## table, which crashed the app before (WorkerTasks.first_here, and a static
## table assigned on two threads, racefix 2026-10-20). So one lays at a time,
## and a design is read once none is (Assistant._sculpt_ready).
static var _laying: Object = null


## Wait, a frame at a time, until nothing is laying a model, then [param by]
## is: a coroutine. Not even [param by] lays two at once (a session's call
## and the app's own loop, both asking one assistant). Something freed while
## it laid holds nothing.
static func begin_laying(by: Object) -> void:
	await laid()
	_laying = by


static func end_laying(by: Object) -> void:
	if _laying == by:
		_laying = null


## Wait, a frame at a time, until nothing is laying a model: a coroutine,
## returning at once when nothing is.
static func laid() -> void:
	while _laying != null and is_instance_valid(_laying):
		await (Engine.get_main_loop() as SceneTree).process_frame


## Measure, lay, stand, check and weigh: {"model", "report", "grid",
## "trouble", "ms"}, or {"error", "studs"} (a size that keeps it, or 0).
## Every part in [method parts_needed] must already be loaded.
##
## The report is the last check's, with what was done to it: "mended"
## (parts taken out), "tied" (parts added to join pieces), "joined" (the
## measuring's joins), "left_out" (each piece taken out, where and why),
## "lost" (the model's own cells no part fills, in regions), "stand" (the
## stand it was given and why, or empty), "balance" (Balance.Report) and
## "coverage".
static func build(mesh: MeshFile, options: Options, checker: Assistant,
		progress: Progress = null, suggest: bool = true) -> Dictionary:
	var library: PartLibrary = checker.library
	var times: Dictionary = {}
	var t0: int = Time.get_ticks_msec()
	# A try at another size (_keeps_at) stops with the run, and says nothing
	# over the run's own "trying it at".
	var telling: Progress = progress if suggest else null
	if telling != null:
		telling.say("measuring the model")
	var grid: Grid = voxelise(mesh, options, library, progress)
	times["measure"] = Time.get_ticks_msec() - t0
	if _stopping(progress):
		return _stopped_run()
	for step: Variant in grid.ms:
		times["measure." + str(step)] = grid.ms[step]
	if grid.cells == 0:
		return _cannot(mesh, options, checker, progress, suggest,
			"at %d studs there is nothing of it to lay" % options.studs)
	if telling != null:
		telling.say("laying %s studs of it in bricks" % _comma(grid.cells))
	var t1: int = Time.get_ticks_msec()
	var trouble: Array = []
	var shape: Dictionary = pattern(grid, options)
	if progress != null:
		shape["stop"] = progress.stopped
	var made: Array = Shapes.lay(shape, trouble, library)
	var model: Assistant.Model = _model_of(made, mesh.name, checker)
	# In colours the parts are made in before it is checked, so what the check
	# says of colours is said of these; and once more at the end, for the
	# joins and props it adds.
	var recoloured: int = made_colours(model, options, library)
	times["lay"] = Time.get_ticks_msec() - t1
	for step: Variant in (Shapes.last.get("ms", {}) as Dictionary):
		times["lay." + str(step)] = Shapes.last["ms"][step]
	for step: Variant in (Shapes.last.get("stitch", {}) as Dictionary):
		times["lay.stitch." + str(step)] = Shapes.last["stitch"][step]
	if _stopping(progress):
		return _stopped_run()
	if model.placements.is_empty():
		return _cannot(mesh, options, checker, progress, suggest, "at %d studs it came to no bricks%s"
			% [options.studs, ": " + "; ".join(PackedStringArray(trouble)) if not trouble.is_empty() else ""])
	if telling != null:
		telling.say("checking %s parts hold together" % _comma(model.placements.size()))
	var t2: int = Time.get_ticks_msec()
	var stand: Dictionary = {}
	if grid.stand.has_area():
		stand = lay_stand(model, grid.stand, grid.stand_why, checker, options.smooth,
			grid.stand_colour)
	times["check.stand"] = Time.get_ticks_msec() - t2
	var t3: int = Time.get_ticks_msec()
	var report: Dictionary = mend(model, checker, progress, grid,
		STAND_PLATES if not stand.is_empty() else 0)
	times["check.mend"] = Time.get_ticks_msec() - t3
	if _stopping(progress):
		return _stopped_run()
	var balance: Balance.Report = report.get("balance")
	# Weighed, and it would tip after all, or all but (Balance's half a stud,
	# as the grid was judged): stood on a stand under what it stands on and
	# its centre of mass, and checked again.
	if options.stand and stand.is_empty() and balance != null and not balance.empty \
			and balance.needs_help() and not model.placements.is_empty():
		var under: Rect2i = _stand_under(model, checker, balance)
		if under.has_area():
			var why: String = ("it would tip, its centre of mass %s studs past what it stands on"
				% Balance.studs(-balance.margin)) if balance.margin < 0.0 else ("it would all but "
				+ "tip, its centre of mass %s studs inside what it stands on" % Balance.studs(
					balance.margin))
			stand = lay_stand(model, under, why, checker, options.smooth, grid.stand_colour)
			report = _again(mend(model, checker, progress, grid, STAND_PLATES), report)
			balance = report.get("balance")
	times["check"] = Time.get_ticks_msec() - t2
	if _stopping(progress):
		return _stopped_run()
	report["recoloured"] = recoloured + made_colours(model, options, library)
	var lift: int = STAND_PLATES if not stand.is_empty() else 0
	if not stand.is_empty():
		stand["lift"] = lift
	report["stand"] = stand
	report["joined"] = grid.joins
	report["thin"] = grid.thin
	report["left_out"] = grid.left_out + (report["left_out"] as Array)
	_cover(report, grid, model, checker, lift)
	if model.placements.is_empty():
		return _cannot(mesh, options, checker, progress, suggest,
			"at %d studs nothing of it held together" % options.studs)
	var out: Dictionary = {"model": model, "report": report, "grid": grid, "trouble": trouble,
		"ms": times}
	# A part held past its working load beside a turned side has the cubes
	# about it refused in the lay itself and the model laid again, only the
	# region about them anew (_refused_about); the build with fewer such parts
	# kept. Studs up, a core bonds an overhang across the plates the shell
	# took: the armadillo at 24 studs hung a 1 x 2 plate on one stud of
	# another, 40 plates over the ground, beside a shell facing out along x,
	# where upright it had none. Patched upright after the lay in plates
	# alone, the fox's neck at 48 studs held, but left 0.6% of the fox in no
	# part and 20 more cells of its face showing (round twenty-two).
	# Laid again so twice at most, the second time from the first's lay, with
	# what it refused and the joints it left: Smithsonian-2 at 48 studs went
	# from four such joints to one.
	# After the ties, and only for what they leave past its load: a joint tied
	# inside the model (_tied) costs one check, a lay again a lay and its mend,
	# and the fox at 48 studs, laid again first, kept its first build and was
	# tied there anyway (round twenty-five). Each build laid again is tied as
	# the first was, and the one with fewer such joints kept.
	var t4: int = Time.get_ticks_msec()
	if balance != null and balance.over > 0:
		report = _tied(out, checker, grid, lift, options)
		balance = report.get("balance")
	times["check.props"] = Time.get_ticks_msec() - t4
	times["check"] = int(times["check"]) + int(times["check.props"])
	var relaid: bool = false
	var tried: Array = []
	var t5: int = Time.get_ticks_msec()
	for _again: int in 2:
		if not (options.snot and options.smooth and balance != null and balance.over > 0) \
				or _stopping(progress):
			break
		var near: Array[Vector3i] = _past_load_by_shells(out["model"], checker, balance, lift)
		if near.is_empty():
			break
		var first: Dictionary = Shapes.last
		var other: Dictionary = _refused_about(near, shape, report, grid, options, checker,
			progress, mesh.name, lift)
		var weighed: Balance.Report = other.get("report", {}).get("balance")
		var spent: Dictionary = other.get("spent", {})
		if weighed != null and weighed.over > 0 and not _stopping(progress):
			var t6: int = Time.get_ticks_msec()
			weighed = _tied(other, checker, grid, lift, options).get("balance")
			spent["props"] = Time.get_ticks_msec() - t6
		var better: bool = weighed != null and weighed.over < balance.over \
			and float(other["report"]["coverage"]) >= float(report["coverage"]) - 0.005
		# What the lay again came to, kept or not, and where its time went,
		# for the bench to say.
		tried.append({"near": near.size(), "over_before": balance.over,
			"over": weighed.over if weighed != null else -1,
			"coverage_before": float(report["coverage"]),
			"coverage": float(other["report"]["coverage"]) if other.has("report") else -1.0,
			"kept": better, "ms": spent})
		if not better:
			# The cubes the bench reads (Shapes.last's "cubes_kept") are the
			# build kept, and so is the lay laid again from.
			Shapes.last = first
			break
		out["model"] = other["model"]
		out["report"] = other["report"]
		report = out["report"]
		balance = weighed
		relaid = true
	if not tried.is_empty():
		times["check.refused"] = Time.get_ticks_msec() - t5
		times["check"] = int(times["check"]) + int(times["check.refused"])
		report["refused_about"] = tried
	if _stopping(progress):
		return _stopped_run()
	times["check.checks"] = int(report.get("checks", 0))
	times["check.checks_ms"] = int(report.get("checks_ms", 0))
	# The lay itself, kept for that, let go.
	Shapes.last.erase("plan")
	# A bonded core is kept only if it keeps as much of the model. Where the
	# bonded build leaves a region of it out, it is laid again by the colours
	# measured and the one that fills more of the model kept, the time of both
	# counted. A temple scene at 48 studs, bonded, lost the moon on its stick,
	# which its stitch could no longer join, where the colours measured kept it.
	# Laid again with its slopes by the flag too, as before both: unbonded with
	# its slopes fitted by distance, the temple lost the moon again. And with
	# its sides upright: laid first upright and bonded, then unbonded, the
	# temple was laid three times, twice `main`'s time.
	if not relaid and (options.bond or (options.near or options.snot) and options.smooth) \
			and not (report["lost"]["regions"] as Array).is_empty():
		var unbonded: Options = options.copied()
		unbonded.bond = false
		unbonded.near = false
		unbonded.snot = false
		var other: Dictionary = build(mesh, unbonded, checker, progress, false)
		if other.has("model"):
			# Laid again to win back what the first left out: where the second
			# leaves out every region the first did, it won none of it back, and
			# the first is kept unless it fills half a point more. The temple at
			# 48 studs loses the moon on its stick either way, and its turned
			# sides were thrown away for a quarter of a point elsewhere.
			var first: float = float(report["coverage"])
			var second: float = float(other["report"]["coverage"])
			var bonded: bool = second <= first or second <= first + 0.005 \
				and not _wins_back(report["lost"]["regions"], other["report"]["lost"]["regions"])
			var kept: Dictionary = out if bonded else other
			var spent: Dictionary = other["ms"] if bonded else times
			for step: String in ["measure", "lay", "check"]:
				kept["ms"][step] = int(kept["ms"].get(step, 0)) + int(spent.get(step, 0))
			kept["report"]["bond"] = "bonded" if bonded else "laid again unbonded"
			out = kept
			report = out["report"]
	# What it lost is said; and where most of it went, a size that keeps it.
	if suggest and float(report["coverage"]) < 0.75:
		out["studs"] = _keeps_at(mesh, options, checker, progress)
	return out


## Shapes' parts as a model named [param name].
static func _model_of(made: Array, name: String, checker: Assistant) -> Assistant.Model:
	var model := Assistant.Model.new()
	model.name = name
	for raw: Dictionary in made:
		var one: Dictionary = raw
		if one.has("panel"):
			# A brick with studs on its side, turned to face out, and the tile
			# laid on them flat against the side — as a design's are.
			var tile: Dictionary = checker._panel(one, str(one["panel"]))
			one.erase("panel")
			if not tile.is_empty():
				model.placements.append(Assistant.Placement.from_dict(tile))
		model.placements.append(Assistant.Placement.from_dict(one))
	return model


## Whether a build that leaves out [param after] wins back any region of
## [param before] (each [method _lost]'s): one whose box meets none of
## [param after]'s.
static func _wins_back(before: Array, after: Array) -> bool:
	for a: Dictionary in before:
		var met: bool = false
		for b: Dictionary in after:
			var low: Vector3i = (a["low"] as Vector3i).max(b["low"])
			var high: Vector3i = (a["high"] as Vector3i).min(b["high"])
			met = met or (low.x <= high.x and low.y <= high.y and low.z <= high.z)
		if not met:
			return true
	return false


## The plates of each part on either side of a stud joint past its working
## load that lies beside a turned side's plates (Shapes.last's "shelled"),
## the grid's own, lifted [param lift] plates by a stand; [] where none does.
static func _past_load_by_shells(model: Assistant.Model, checker: Assistant,
		balance: Balance.Report, lift: int) -> Array[Vector3i]:
	var shelled: Dictionary = Shapes.last.get("shelled", {})
	var out: Array[Vector3i] = []
	if shelled.is_empty():
		return out
	for one: Balance.JointLoad in balance.joints:
		if one.ratio <= 1.0:
			break
		var plates: Array[Vector3i] = []
		var beside: bool = false
		for index: int in [one.beyond - 1, one.held_by - 1]:
			if index < 0 or index >= model.placements.size():
				continue
			var placement: Assistant.Placement = model.placements[index]
			var part: Lbm.PartMesh = checker.library.mesh_for(placement.part)
			if part == null:
				continue
			var box: AABB = checker._transform(placement, part) * part.bounds
			for x: int in range(roundi(box.position.x / 20.0), roundi(box.end.x / 20.0)):
				for z: int in range(roundi(box.position.z / 20.0), roundi(box.end.z / 20.0)):
					for j: int in range(roundi(box.position.y / 8.0) - lift, roundi(box.end.y / 8.0) - lift):
						var p := Vector3i(x, j, z)
						plates.append(p)
						for step: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1),
								Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
							beside = beside or shelled.has(p + step)
		if beside:
			out.append_array(plates)
	return out


## The cubes about [param near] (the grid's plates, as [method
## _past_load_by_shells] gives them: the parts either side of a joint past its
## working load) refused in the lay itself, every cut's cube within a stud and
## two plates of them ([constant REFUSED_STUDS], [constant REFUSED_PLATES]),
## and the model laid again from the lay it came from (Shapes.last's "plan",
## as Shapes.lay's "_prior"): only the region about them anew, by the lay's own
## rules, its slopes and colours, not patched in plates after it. Stood and
## mended as [method build] does, its joints left for the caller to tie on
## the build it keeps: {"model", "report" (with [param report]'s counts
## carried)}; {} where the lay is not at hand.
static func _refused_about(near: Array[Vector3i], shape: Dictionary, report: Dictionary,
		grid: Grid, options: Options, checker: Assistant, progress: Progress, name: String,
		lift: int) -> Dictionary:
	var prior: Variant = Shapes.last.get("plan")
	if not prior is Shapes.Plan:
		return {}
	var refused: Dictionary = (prior as Shapes.Plan).refused.duplicate()
	for p: Vector3i in near:
		for dx: int in range(-REFUSED_STUDS, REFUSED_STUDS + 1):
			for dz: int in range(-REFUSED_STUDS, REFUSED_STUDS + 1):
				for dy: int in range(-REFUSED_PLATES, REFUSED_PLATES + 1):
					refused[p + Vector3i(dx, dy, dz)] = true
	var asked: Dictionary = shape.duplicate()
	asked["refused"] = refused
	asked["_prior"] = prior
	var trouble: Array = []
	# Where its time goes, for the bench (round twenty-four: the fox's lay
	# again was 13.9 s of its 35.4 and nothing said which step).
	var spent: Dictionary = {}
	var clock: int = Time.get_ticks_msec()
	var made: Array = Shapes.lay(asked, trouble, checker.library)
	spent["lay"] = Time.get_ticks_msec() - clock
	spent["shells_reused"] = int(Shapes.last.get("trials_reused", 0))
	if made.is_empty():
		return {}
	var again: Assistant.Model = _model_of(made, name, checker)
	var recoloured: int = made_colours(again, options, checker.library)
	# On the stand the first stood on, its own parts.
	var stand: Dictionary = report.get("stand", {})
	if not stand.is_empty():
		stand = lay_stand(again, stand["rect"], str(stand["why"]), checker, options.smooth,
			grid.stand_colour)
		stand["lift"] = lift
	clock = Time.get_ticks_msec()
	# The parts the first lay's mend took out for running into others, where
	# they run into others here too, are taken out before its first check.
	var mended: Dictionary = mend(again, checker, progress, grid, lift,
		report.get("overlapped", {}))
	spent["mend"] = Time.get_ticks_msec() - clock
	spent["mend_checks"] = int(mended.get("checks", 0))
	# A model of its own, not the first mended again: what the first's mend
	# left out or mended is not this one's (counted twice, the fox at 48 studs
	# said the same 8 parts left out twice). Only the time of both checks. Its
	# joints are tied by the caller once one of the two is kept.
	var out: Dictionary = mended
	out["checks"] = int(mended.get("checks", 0)) + int(report.get("checks", 0))
	out["checks_ms"] = int(mended.get("checks_ms", 0)) + int(report.get("checks_ms", 0))
	out["left_out"] = grid.left_out + (mended.get("left_out", []) as Array)
	out["recoloured"] = recoloured
	out["stand"] = stand
	for key: String in ["joined", "thin"]:
		out[key] = report[key]
	_cover(out, grid, again, checker, lift)
	return {"model": again, "report": out, "spent": spent}



## Props under the stud joints [param report] has past their working load
## (a pillar under what each carries, down to whatever is under that or the
## ground), kept only if fewer joints are past their load and nothing more
## is loose: the check with them in, its "propped" how many parts they took,
## or [param report] as it was. A figure's arm held out on one stud, a car's
## bumper hung under its body.
##
## Rounds, each weighed and kept only where fewer joints are past their load:
## ties across a plane first, a pillar where none ties ([method _prop]), every
## part of it inside the model as measured ([param source], lifted [param
## lift] plates by a stand; null for anywhere). A tie lays the parts beside
## its joint again, so the rest of the joints of that piece wait for the next
## weighing, which ties them in turn: Smithsonian-2 at 48 studs, its wings
## two plates thick with their joints in line across both, was tied at one
## wing root while the other waited, and the round after it, pillars alone,
## stood its wings on five 1 x 1 pillars to the ground. A toy car's fender
## column at 48 studs, tied once, kept all seven of its joints past their
## load; tied again it is held.
static func _propped(model: Assistant.Model, checker: Assistant, report: Dictionary,
		source: Grid = null, lift: int = 0) -> Dictionary:
	report["propped"] = 0
	report["bonded"] = 0
	# What the rounds kept laid, by its key (_key_of): never laid again by a
	# later round. The fox's second round laid its first's tie again for the
	# joint under it, and its head hung on one stud again.
	var laid: Dictionary = {}
	for _round: int in PROP_ROUNDS:
		var balance: Balance.Report = report.get("balance")
		if balance == null or balance.over == 0:
			return report
		var was: Array[Assistant.Placement] = model.placements.duplicate()
		var made: Dictionary = {}
		var props: Vector2i = _prop(model, checker, balance, source, lift, laid, made)
		if props == Vector2i.ZERO:
			break
		var after: Dictionary = checker._check(model, true, true, false, false)
		var weighed: Balance.Report = after.get("balance")
		# Fewer joints past their load, or as many held nearer it: the fox's
		# head tied to its neck at 11.1 times its load left two joints of its
		# muzzle at 3.1, which the next round ties.
		if weighed != null and (weighed.over < balance.over or weighed.over == balance.over
					and _past(weighed) < _past(balance) - 0.5) \
				and _loose(after) <= _loose(report) and bool(after.get("ok", false)) \
				== bool(report.get("ok", false)):
			after = _again(after, report)
			after["propped"] = int(report.get("propped", 0)) + props.x
			after["bonded"] = int(report.get("bonded", 0)) + props.y
			# What the build said of itself before (its stand, coverage, what
			# the measuring joined), which a check does not say.
			for key: Variant in report:
				if not after.has(key):
					after[key] = report[key]
			report = after
			laid.merge(made)
		else:
			model.placements = was
			break
	return report


## How far past their working load [param balance]'s joints are, together:
## each one's load over its working load, less one.
static func _past(balance: Balance.Report) -> float:
	var sum: float = 0.0
	for one: Balance.JointLoad in balance.joints:
		if one.ratio <= 1.0:
			break
		sum += one.ratio - 1.0
	return sum


## The build [param out] ({"model", "report"}) with its stud joints past their
## working load tied inside the model ([method _propped]), what it laid
## coloured and what it covers counted again: its report, in [param out] too.
static func _tied(out: Dictionary, checker: Assistant, grid: Grid, lift: int,
		options: Options) -> Dictionary:
	var model: Assistant.Model = out["model"]
	var report: Dictionary = _propped(model, checker, out["report"], grid, lift)
	report["recoloured"] = int(report.get("recoloured", 0)) \
		+ made_colours(model, options, checker.library)
	if int(report.get("propped", 0)) + int(report.get("bonded", 0)) > 0:
		_cover(report, grid, model, checker, lift)
	out["report"] = report
	return report


## Whether [param progress] was told to stop.
static func _stopping(progress: Progress) -> bool:
	return progress != null and progress.stopped()


## What a run stopped part way gives back: nothing laid.
static func _stopped_run() -> Dictionary:
	return {"error": "stopped", "stopped": true, "studs": 0}


## A later check's report carrying what an earlier mend did: the parts it took
## out and put in, and what it said it left out.
static func _again(later: Dictionary, earlier: Dictionary) -> Dictionary:
	later["mended"] = int(later.get("mended", 0)) + int(earlier.get("mended", 0))
	later["checks"] = int(later.get("checks", 0)) + int(earlier.get("checks", 0))
	later["checks_ms"] = int(later.get("checks_ms", 0)) + int(earlier.get("checks_ms", 0))
	later["tied"] = int(later.get("tied", 0)) + int(earlier.get("tied", 0))
	later["left_out"] = (earlier.get("left_out", []) as Array) + (later.get("left_out", []) as Array)
	return later


## Props under each stud joint past its working load, worst first, where the
## weight it carries is: the piece beyond the joint (what its studs alone
## hold up) found, and tied back across the plane it meets the rest on side
## by side where it does ([method Laid.bond], [constant BOND_TIES] levels);
## else the shortest pillar of 1 x 1s from under the parts of it nearest its
## centre of mass down onto a stud of anything else, or the ground; failing
## those, under the part beyond the joint itself. A column a stud across
## under a toy car's 225 g fender had six joints past their load, each
## propped under the column itself. A joint whose piece a tie has laid again
## is left to the next weighing: the studs read here are not what is there.
## A part alone past its load is tied as a piece is: a 1 x 6 plate on one
## stud of a wing's root, side by side with the root's own plates, is laid
## again with them as a course across. Nothing goes where [param source] (the
## model as measured, the parts [param lift] plates over it) is not. How many
## parts the props put in (x) and ties (y).
static func _prop(model: Assistant.Model, checker: Assistant, balance: Balance.Report,
		source: Grid = null, lift: int = 0, laid: Dictionary = {}, made: Dictionary = {}) -> Vector2i:
	var before: int = model.placements.size()
	var ties: int = 0
	var propped: int = 0
	var room := Laid.new(model, checker, source, lift)
	room.loads = true
	if not laid.is_empty():
		for n: int in before:
			if laid.has(_key_of(model.placements[n])):
				room.fixed[n] = true
	# Parts on parts by their studs, as Balance reads them.
	var joined: Dictionary = {}    ## index -> {index: true}
	for cell: Variant in room.studs:
		var below: int = int(room.studs[cell])
		var above: int = int(room.owner.get(cell, -1))
		if above < 0 or above == below:
			continue
		if not joined.has(below):
			joined[below] = {}
		if not joined.has(above):
			joined[above] = {}
		(joined[below] as Dictionary)[above] = true
		(joined[above] as Dictionary)[below] = true
	var done: Dictionary = {}
	for one: Balance.JointLoad in balance.joints.slice(0, 16):
		if one.ratio <= 1.0:
			break
		var index: int = one.beyond - 1
		var held: int = one.held_by - 1
		if index < 0 or index >= before or done.has(index):
			continue
		done[index] = true
		var piece: Dictionary = _beyond(joined, index, held, before / 2)
		if room.relaid.has(index) or room.relaid.has(held) \
				or piece.keys().any(func(n: Variant) -> bool: return room.relaid.has(n)):
			continue
		var rest: Dictionary = {}
		for n: int in model.placements.size():
			if not piece.has(n):
				rest[n] = true
		var size_was: int = model.placements.size()
		if not piece.is_empty():
			var tied: int = room.bond(piece.keys(), rest, BOND_TIES)
			if tied > 0 or piece.size() > 1 and _prop_under(room, piece, rest):
				ties += tied
				# A joint inside a piece tied is weighed as it was: what hangs
				# beyond it is the same. The fox at 48 studs, its head tied to
				# its neck, still hung its muzzle on two studs at 3.1 times
				# their load, a check later.
				if tied == 0:
					propped += model.placements.size() - size_was
					for n: Variant in piece:
						done[n] = true
				continue
		rest = {}
		for n: int in model.placements.size():
			if n != index:
				rest[n] = true
		room.pillar([index], rest, true, 24)
		propped += model.placements.size() - size_was
	for n: int in model.placements.size():
		if (n >= before or room.relaid.has(n)) and not room.dropped.has(n):
			made[_key_of(model.placements[n])] = true
	_take_out(model, room.dropped)
	return Vector2i(propped, ties)


## The parts reached from [param from] by studs without crossing to
## [param held], as indices; empty where that is more than [param most] (the
## joint is not what holds them all).
static func _beyond(joined: Dictionary, from: int, held: int, most: int) -> Dictionary:
	var piece: Dictionary = {from: true}
	var stack: Array[int] = [from]
	while not stack.is_empty():
		var n: int = stack.pop_back()
		for m: Variant in joined.get(n, {}):
			if int(m) == held and n == from or piece.has(m):
				continue
			if int(m) == held:
				return {}
			piece[m] = true
			stack.append(int(m))
			if piece.size() > most:
				return {}
	return piece


## A pillar under [param piece] where its weight is: from under the parts of
## it nearest its centre of mass (by the plates they fill), the nearest first.
static func _prop_under(room: Laid, piece: Dictionary, rest: Dictionary) -> bool:
	var mass := Vector2.ZERO
	var cells: int = 0
	for n: Variant in piece:
		for cell: Vector3i in room.cells_of.get(int(n), []):
			mass += Vector2(cell.x + 0.5, cell.z + 0.5)
			cells += 1
	if cells == 0:
		return false
	mass /= cells
	var order: Array = piece.keys()
	order.sort_custom(func(a: Variant, b: Variant) -> bool:
		return _reach_of(room, int(a), mass) < _reach_of(room, int(b), mass))
	# Those with nothing of the piece under them first: a part inside it has
	# no way down.
	var tried: int = 0
	for n: Variant in order:
		var open: bool = false
		for cell: Vector3i in room.cells_of.get(int(n), []):
			open = open or cell.y == int(room.low_of[int(n)]) and not piece.has(
				int(room.owner.get(cell - Vector3i(0, 1, 0), -1)))
		if not open:
			continue
		tried += 1
		# Onto the model itself, not the ground: a pillar from a figure's arm
		# to the floor held it, and stood a stud and more off the figure.
		if room.pillar([int(n)], rest, false, 24):
			return true
		if tried >= 24:
			break
	return false


## How far [param index]'s nearest stud is from [param at], studs.
static func _reach_of(room: Laid, index: int, at: Vector2) -> float:
	var best: float = INF
	for cell: Vector3i in room.cells_of.get(index, []):
		best = minf(best, at.distance_to(Vector2(cell.x + 0.5, cell.z + 0.5)))
	return best


## Why nothing was laid, and the smallest size tried that lays it whole:
## {"error", "studs"}.
static func _cannot(mesh: MeshFile, options: Options, checker: Assistant, progress: Progress,
		suggest: bool, why: String) -> Dictionary:
	if _stopping(progress):
		return _stopped_run()
	var studs: int = _keeps_at(mesh, options, checker, progress) if suggest else 0
	var words: String = why
	if studs > 0:
		words += " — at %d studs it is laid whole" % studs
	elif suggest:
		words += " — nor at any size up to %d studs" % MOST_STUDS
	return {"error": words, "studs": studs}


## The smallest size above the one asked that lays the model whole (at
## least 95% of it in a part, nothing left out), by half again each try; 0
## for none up to [constant MOST_STUDS].
static func _keeps_at(mesh: MeshFile, options: Options, checker: Assistant,
		progress: Progress) -> int:
	var studs: int = options.studs
	while studs < MOST_STUDS:
		if _stopping(progress):
			return 0
		studs = mini(MOST_STUDS, maxi(studs + 4, ceili(studs * 1.5)))
		if progress != null:
			progress.say("trying it at %d studs" % studs)
		var tried := Options.new()
		tried.studs = studs
		tried.up = options.up
		tried.hollow = options.hollow
		tried.smooth = options.smooth
		tried.colours = options.colours
		tried.colour = options.colour
		tried.limit = options.limit
		tried.palette = options.palette
		tried.stand = options.stand
		var result: Dictionary = build(mesh, tried, checker, progress, false)
		if result.has("model"):
			var report: Dictionary = result["report"]
			if float(report["coverage"]) >= 0.95 and (report["left_out"] as Array).is_empty():
				return studs
	return 0


# -- the stand ------------------------------------------------------------------


## Under the model as laid: what it stands on and its centre of mass (as
## Balance found it) a stud and a half round, a stud more all round, inside
## its own plan.
static func _stand_under(model: Assistant.Model, checker: Assistant,
		balance: Balance.Report) -> Rect2i:
	var low := Vector2i(1 << 20, 1 << 20)
	var high := -low
	var plan_low := low
	var plan_high := high
	for placement: Assistant.Placement in model.placements:
		var part: Lbm.PartMesh = checker.library.mesh_for(placement.part)
		if part == null:
			continue
		var box: AABB = checker._transform(placement, part) * part.bounds
		var a := Vector2i(roundi(box.position.x / 20.0), roundi(box.position.z / 20.0))
		var b := Vector2i(roundi(box.end.x / 20.0), roundi(box.end.z / 20.0))
		plan_low = plan_low.min(a)
		plan_high = plan_high.max(b)
		if box.position.y < 4.0:
			low = low.min(a)
			high = high.max(b)
	if high.x <= low.x:
		return Rect2i()
	var centre := Vector2(balance.rest_centre.x, balance.rest_centre.z) / 20.0
	low = low.min(Vector2i(floori(centre.x - 1.5), floori(centre.y - 1.5))) - Vector2i.ONE
	high = high.max(Vector2i(ceili(centre.x + 1.5), ceili(centre.y + 1.5))) + Vector2i.ONE
	low = low.max(plan_low)
	high = high.min(plan_high)
	return Rect2i(low, high - low)


## A stand of [param rect] under the model, as a set gives a figure or an
## aircraft one: the model lifted onto it, two plates whose joints cross
## (strips two studs wide along x under strips along z, each strip's joints
## where the strips of the other layer run over them), and tiles over what
## the model does not stand on. {"rect", "why", "parts" (how many),
## "placements" (the stand's own, which a mend may renumber but not
## replace)}.
static func lay_stand(model: Assistant.Model, rect: Rect2i, why: String, checker: Assistant,
		tiles: bool = true, colour: int = STAND_COLOUR) -> Dictionary:
	for placement: Assistant.Placement in model.placements:
		placement.y += STAND_PLATES
	var first: int = model.placements.size()
	var add := func(part: String, x: int, y: int, z: int, rot: int) -> void:
		model.placements.append(Assistant.Placement.from_dict({"part": part,
			"color": colour, "x": x, "y": y, "z": z, "rot": rot}))
	# The lower layer: strips along x, two studs deep, their joints at even
	# studs from the corner, each strip starting long or short in turn.
	for k: int in range(0, rect.size.y, 2):
		var wide: int = mini(2, rect.size.y - k)
		var runs: Array = _runs(rect.size.x, 8 if (k / 2) % 2 == 0 else 4, 8 if wide == 2 else 6)
		var x: int = 0
		for length: int in runs:
			var entry: Array = _strip_part(length, wide, true)
			add.call(str(entry[1]), rect.position.x + x, 0, rect.position.y + k, int(entry[2]))
			x += length
	# The upper layer: strips along z, the first a stud wide so their sides
	# fall where the lower strips run on, their joints at odd studs, so every
	# joint of each layer has a strip of the other over or under it.
	var strips: Array = [[0, mini(1, rect.size.x)]]
	for a: int in range(1, rect.size.x, 2):
		strips.append([a, mini(2, rect.size.x - a)])
	for n: int in strips.size():
		var a: int = strips[n][0]
		var wide: int = strips[n][1]
		var runs: Array = _runs(rect.size.y, 3 if n % 2 == 0 else 1, 8 if wide == 2 else 6)
		var z: int = 0
		for length: int in runs:
			var entry: Array = _strip_part(length, wide, false)
			add.call(str(entry[1]), rect.position.x + a, 1, rect.position.y + z, int(entry[2]))
			z += length
	if tiles:
		_tile_stand(model, rect, first, checker, colour)
	return {"rect": rect, "why": why, "parts": model.placements.size() - first,
		"placements": model.placements.slice(first)}


## A strip [param length] long cut into plates: [param first] studs, then
## as long as plates come ([param longest]), five and seven as an even
## length and a 1. So every joint is an even number of studs on from the
## first one: the first's length says whether those are even or odd.
static func _runs(length: int, first: int, longest: int) -> Array:
	var out: Array = []
	var left: int = length
	var start: int = mini(first, left)
	if start > 0:
		out.append(start)
		left -= start
	while left > 0:
		var next: int = mini(longest, left)
		if next == 7 or next == 5:
			next -= 1
		out.append(next)
		left -= next
	return out


## The plate for [param length] studs of a strip [param wide] studs (1 or
## 2), along x or along z: [length, part, rot].
static func _strip_part(length: int, wide: int, along_x: bool) -> Array:
	var table: Array = (STAND_ALONG_X if along_x else STAND_ALONG_Z) if wide == 2 \
		else (STAND_ONE_X if along_x else STAND_ONE_Z)
	for entry: Array in table:
		if int(entry[0]) == length:
			return entry
	return table[table.size() - 1]


## Tiles over the stand's top where the model does not stand on it, so it
## reads as a stand and not as a baseplate.
static func _tile_stand(model: Assistant.Model, rect: Rect2i, first: int,
		checker: Assistant, colour: int) -> void:
	var taken: Dictionary = {}      ## Vector2i -> true: the model stands there
	for index: int in first:
		var placement: Assistant.Placement = model.placements[index]
		if placement.y > STAND_PLATES + 3:
			continue
		var part: Lbm.PartMesh = checker.library.mesh_for(placement.part)
		if part == null:
			continue
		var box: AABB = checker._transform(placement, part) * part.bounds
		if box.position.y > (STAND_PLATES + 1) * 8.0 - 1.0:
			continue
		for x: int in range(floori(box.position.x / 20.0 + 0.01), ceili(box.end.x / 20.0 - 0.01)):
			for z: int in range(floori(box.position.z / 20.0 + 0.01), ceili(box.end.z / 20.0 - 0.01)):
				taken[Vector2i(x, z)] = true
	var free: Dictionary = {}
	for x: int in range(rect.position.x, rect.end.x):
		for z: int in range(rect.position.y, rect.end.y):
			if not taken.has(Vector2i(x, z)):
				free[Vector2i(x, z)] = true
	for z: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var corner := Vector2i(x, z)
			if not free.has(corner):
				continue
			for entry: Array in Shapes.TOPS:
				var w: int = int(entry[0])
				var d: int = int(entry[1])
				var fits: bool = true
				for a: int in w:
					for b: int in d:
						fits = fits and free.has(corner + Vector2i(a, b))
				if not fits:
					continue
				for a: int in w:
					for b: int in d:
						free.erase(corner + Vector2i(a, b))
				model.placements.append(Assistant.Placement.from_dict({"part": str(entry[2]),
					"color": colour, "x": x, "y": STAND_PLATES, "z": z, "rot": int(entry[3])}))
				break


# -- what it fills, and what it lost ------------------------------------------


## Each cell of the model a part fills, its studs and plates inside a part
## (1), as laid [param lift] plates up.
static func _covered(grid: Grid, model: Assistant.Model, checker: Assistant,
		lift: int = 0) -> PackedByteArray:
	var covered := PackedByteArray()
	covered.resize(grid.state.size())
	for placement: Assistant.Placement in model.placements:
		var part: Lbm.PartMesh = checker.library.mesh_for(placement.part)
		if part == null:
			continue
		var box: AABB = checker._transform(placement, part) * part.bounds
		box.position.y -= lift * 8.0
		for x: int in range(maxi(0, roundi(box.position.x / 20.0)),
				mini(grid.across, roundi(box.end.x / 20.0))):
			for z: int in range(maxi(0, roundi(box.position.z / 20.0)),
					mini(grid.deep, roundi(box.end.z / 20.0))):
				for j: int in range(maxi(0, floori(box.position.y / 8.0)),
						mini(grid.tall, ceili(box.end.y / 8.0))):
					var centre: float = (j + 0.5) * 8.0
					if centre < box.position.y or centre > box.end.y - 3.9:
						continue
					var i: int = grid.index(x, j, z)
					if grid.state[i] == 1:
						covered[i] = 1
	return covered


## [param report]'s "coverage" (the share of the model in a part) and "lost"
## ([method _lost]) for [param model] as laid [param lift] plates up.
static func _cover(report: Dictionary, grid: Grid, model: Assistant.Model, checker: Assistant,
		lift: int) -> void:
	var covered: PackedByteArray = _covered(grid, model, checker, lift)
	var count: int = 0
	for one: int in covered:
		count += one
	report["coverage"] = float(count) / float(maxi(grid.cells, 1))
	report["lost"] = _lost(grid, covered)


## How much of the model the parts fill: its studs and plates inside a part,
## over all of them. A model can pass the check having lost an ear.
static func coverage(grid: Grid, model: Assistant.Model, checker: Assistant,
		lift: int = 0) -> float:
	if grid.cells == 0:
		return 0.0
	var count: int = 0
	for one: int in _covered(grid, model, checker, lift):
		count += one
	return float(count) / float(grid.cells)


## The model's cells no part fills, in regions face to face, each big enough
## to be a feature (a spout, an ear: a hundredth of the model or six cells)
## said where it is: {"share", "regions": [{"cells", "low", "high", "why"}]}.
## Coverage alone said 98% for a teapot that had lost its spout and handle.
static func _lost(grid: Grid, covered: PackedByteArray) -> Dictionary:
	var total: int = grid.state.size()
	var seen := PackedByteArray()
	seen.resize(total)
	var uncovered: int = 0
	var regions: Array = []
	var least: int = maxi(6, grid.cells / 100)
	for start: int in total:
		if grid.state[start] != 1 or covered[start] == 1 or seen[start] == 1:
			continue
		var region := PackedInt32Array([start])
		seen[start] = 1
		var n: int = 0
		while n < region.size():
			for next: int in _faces(grid, region[n]):
				if grid.state[next] == 1 and covered[next] == 0 and seen[next] == 0:
					seen[next] = 1
					region.append(next)
			n += 1
		uncovered += region.size()
		if region.size() >= least:
			regions.append(_described(grid, region, "no part fills it"))
	regions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["cells"]) > int(b["cells"]))
	return {"share": float(uncovered) / float(maxi(grid.cells, 1)), "regions": regions}


## Where a piece or region is on the model, in words a person can find it
## by: "at its top left, toward the front".
static func where_on(grid: Grid, low: Vector3i, high: Vector3i) -> String:
	var middle := Vector3(low + high) / 2.0 + Vector3(0.5, 0.5, 0.5)
	var words: PackedStringArray = []
	var up: float = middle.y / float(maxi(grid.tall, 1))
	words.append("top" if up > 0.67 else ("bottom" if up < 0.33 else "middle"))
	var side: float = middle.x / float(maxi(grid.across, 1))
	if side < 0.33:
		words.append("left")
	elif side > 0.67:
		words.append("right")
	var along: float = middle.z / float(maxi(grid.deep, 1))
	var toward: String = ""
	if along < 0.33:
		toward = ", toward the back"
	elif along > 0.67:
		toward = ", toward the front"
	return "at its %s%s" % [" ".join(words), toward]


# -- saying what it came to -----------------------------------------------------


## What a Brickify came to, in words, for the panel's status line and a
## session's answer: whether it is one piece and stands (weighed, not
## assumed), on what, what was joined, and what was left out, where and
## why. "buildable" only when it is one piece, passes the check, stands and
## no stud joint is past its working load.
static func said(result: Dictionary) -> String:
	var report: Dictionary = result["report"]
	var grid: Grid = result["grid"]
	var out := PackedStringArray()
	var one_piece: bool = bool(report.get("ok", false)) and int(report.get("pieces", 0)) <= 1
	var balance: Balance.Report = report.get("balance")
	var weighed: bool = balance != null and not balance.empty
	var stands: bool = weighed and balance.stands()
	var over: int = balance.over if weighed else 0
	if one_piece and stands and over == 0:
		out.append("buildable in one piece")
	elif one_piece:
		out.append("in one piece")
	else:
		out.append("not buildable as laid (%s)" % str(report.get("summary", "")))
	var stand: Dictionary = report.get("stand", {})
	var on: String
	if not stand.is_empty():
		var rect: Rect2i = stand["rect"]
		on = "on a stand %d × %d studs, added because %s" % [rect.size.x, rect.size.y,
			str(stand["why"])]
	else:
		on = "on %d stud%s of its own" % [grid.on_ground, "" if grid.on_ground == 1 else "s"]
	if weighed:
		if balance.margin >= 0.0:
			out.append("it stands %s, %s studs inside its %s edge" % [on,
				Balance.studs(balance.margin), balance.edge])
		else:
			out.append("it would tip %s, %s studs past its %s edge" % [on,
				Balance.studs(-balance.margin), balance.edge])
		if over > 0:
			out.append("%d stud joint%s past %s working load" % [over, "" if over == 1 else "s",
				"its" if over == 1 else "their"])
	var joins: Array = report.get("joined", [])
	var tied: int = int(report.get("tied", 0))
	if not joins.is_empty() or tied > 0:
		var ways: Dictionary = {}
		for one: Dictionary in joins:
			var way: String = "a pillar to the ground" if str(one["to"]) == "the ground" \
				else ("a pillar" if str(one["way"]) == "pillar" else "a bridge")
			if one.has("post"):
				way += " propped by a post under its weight"
			ways[way] = int(ways.get(way, 0)) + 1
		var named := PackedStringArray()
		for way: String in ways:
			named.append(way if int(ways[way]) == 1 else "%d × %s" % [ways[way], way])
		if tied > 0:
			named.append("%d part%s across the joints" % [tied, "" if tied == 1 else "s"])
		out.append("joined, not dropped: %s" % ", ".join(named))
	var propped: int = int(report.get("propped", 0))
	if propped > 0:
		out.append("%d part%s propping what was held out on too few studs" % [propped,
			"" if propped == 1 else "s"])
	var bonded: int = int(report.get("bonded", 0))
	if bonded > 0:
		out.append("%d part%s laid across where what was held out on too few studs met the rest side by side"
			% [bonded, "" if bonded == 1 else "s"])
	if grid.thin > 0:
		out.append("its parts thinner than a stud kept a stud thick")
	var gone := PackedStringArray()
	for one: Dictionary in report.get("left_out", []):
		var what: String = ("%d part%s" % [one["parts"], "" if int(one["parts"]) == 1 else "s"]) \
			if one.has("parts") else ("%d studs and plates" % int(one["cells"]))
		gone.append("%s %s (%s)" % [what, where_on(grid, one["low"], one["high"]), one["why"]])
	var lost: Dictionary = report.get("lost", {})
	for one: Dictionary in (lost.get("regions", []) as Array).slice(0, 3):
		gone.append("%d studs and plates %s that no part fills" % [int(one["cells"]),
			where_on(grid, one["low"], one["high"])])
	if gone.is_empty():
		out.append("nothing of it left out")
	else:
		out.append("left out: %s" % "; ".join(gone.slice(0, 4)))
	if int(result.get("studs", 0)) > 0:
		out.append("at %d studs it is laid whole" % int(result["studs"]))
	return "; ".join(out)


# -- checking and mending -------------------------------------------------------


## Checked and weighed as check_design checks a design, and mended until it
## passes in one piece. Join, don't drop: a piece apart, or parts nothing
## holds, are first joined to the rest by the least that reaches (_tie), and
## only what nothing joins is taken out, and said. A part overlapping one
## before it is taken out. The report of the last check, with "mended" (how
## many parts came out), "tied" (how many went in to join) and "left_out"
## (each round's parts taken out: {"parts", "low", "high" in studs and plates,
## "why"}).
##
## In as few checks as it can, each of which on a big model is most of its
## time: what collides goes in one round, two rounds of joins at most, and
## then what is still apart and what floats go together. Twelve rounds of one
## kind at a time took a temple scene's check from 6 s to 290. A join goes
## only where [param source], the model as measured (lifted [param lift]
## plates by a stand), is; null for anywhere. The report's "overlapped" is
## each part taken out for running into another ([method _key_of]).
##
## [param known] is a mend before it of the same lay, laid again about a
## region (its "overlapped"): a part it took out that runs into another here
## too is taken out before the first check, not found by it. The fox at 48
## studs, laid again about its neck, was checked once for the same eight
## parts its first lay had been checked for, and once more without them.
static func mend(model: Assistant.Model, checker: Assistant,
		progress: Progress = null, source: Grid = null, lift: int = 0,
		known: Dictionary = {}) -> Dictionary:
	var clock: Dictionary = {"checks": 0, "checks_ms": 0}
	var taken_out: int = 0
	var tied: int = 0
	var tying: int = 0
	var left_out: Array = []
	var overlapped: Dictionary = {}
	if not known.is_empty():
		var again: Dictionary = {}
		for index: Variant in _overlapping(model, checker):
			var key: String = _key_of(model.placements[int(index)])
			if known.has(key):
				again[int(index)] = true
				overlapped[key] = true
		if not again.is_empty():
			left_out.append(_parts_said(model, again, checker,
				"it ran into the part beside it, or never arrived"))
			taken_out += _take_out(model, again)
	var report: Dictionary = _timed(model, checker, clock)
	for _round: int in 8:
		if _stopping(progress):
			break
		# A model with nothing in it comes back without a count of pieces.
		if bool(report.get("ok", false)) and int(report.get("pieces", 0)) <= 1:
			break
		# What runs into what: by the lattice, or by the parts' real shapes (the
		# exact check), which the lattice let through — a curved slope's
		# underside in the brick beside it. Taken out first, alone: what it
		# leaves held is checked again.
		var drop: Dictionary = {}
		var kinds: Array = report.get("kinds", [])
		if kinds.has("overlap") or kinds.has("unknown part") or kinds.has("not loaded"):
			drop = _overlapping(model, checker)
		if kinds.has("collision"):
			for index: Variant in report.get("colliding", []):
				drop[int(index)] = true
		if not drop.is_empty():
			left_out.append(_parts_said(model, drop, checker,
				"it ran into the part beside it, or never arrived"))
			for index: Variant in drop:
				overlapped[_key_of(model.placements[int(index)])] = true
			taken_out += _take_out(model, drop)
			report = _timed(model, checker, clock)
			continue
		var loose: int = _loose(report)
		if loose > 1 and tying < 2:
			tying += 1
			# A copy, not a count: a tie lays parts again in their own slots.
			var was: Array[Assistant.Placement] = model.placements.duplicate()
			var added: int = _tie(model, checker, report, source, lift)
			if added > 0:
				var after: Dictionary = _timed(model, checker, clock)
				# Kept only if it joined something: parts that join nothing are
				# taken back, not left to be taken out as floating.
				if _loose(after) < loose:
					tied += added
					report = after
					continue
				model.placements = was
			tying = 2
		# What nothing could join or hold, taken out together, and said.
		var floating: Dictionary = {}
		for index: Variant in report.get("floating", []) + report.get("unheld", []):
			floating[int(index)] = true
		var apart: Dictionary = _apart(model, checker) if int(report.get("pieces", 0)) > 1 else {}
		# And what only rests where it is, joined by nothing, which the lattice
		# here has joined to what it rests on: the forty-stud bunny laid upright
		# stood a 1 x 1 brick so, a piece of its own in the check's count.
		for index: Variant in report.get("come_away", []):
			apart[int(index)] = true
		for index: Variant in floating:
			apart.erase(index)
		if floating.is_empty() and apart.is_empty():
			break
		# Never the body: when most of it is what nothing holds, it is kept and
		# the check says so, rather than the model taken out for its crumbs.
		if floating.size() * 2 > model.placements.size():
			break
		if not floating.is_empty():
			left_out.append(_parts_said(model, floating, checker, "nothing could hold it up"))
		if not apart.is_empty():
			left_out.append(_parts_said(model, apart, checker, "nothing could join it to the rest"))
		floating.merge(apart)
		taken_out += _take_out(model, floating)
		report = _timed(model, checker, clock)
	# Weighed already if it passed whole; what ends the mend otherwise is
	# weighed now, for the line to say whether it stands.
	if not report.has("balance") and not model.placements.is_empty():
		report = _timed(model, checker, clock, true)
	report["mended"] = taken_out
	report["tied"] = tied
	report["left_out"] = left_out
	report["checks"] = clock["checks"]
	report["checks_ms"] = clock["checks_ms"]
	report["overlapped"] = overlapped
	return report


## A placement as a key: its part, colour, place and turn.
static func _key_of(placement: Assistant.Placement) -> String:
	return "%s %d %.2f %.2f %.2f %s %d" % [placement.part, placement.color, placement.x,
		placement.y, placement.z, placement.face, placement.rot]


## The check, counted and timed into [param clock]; weighed only when it
## passes in one piece, which is when the mend stops, or [param weigh]; and
## without its advice, which nothing here reads: a quarter of each check of
## a forty-stud scan.
static func _timed(model: Assistant.Model, checker: Assistant, clock: Dictionary,
		weigh: bool = false) -> Dictionary:
	var t: int = Time.get_ticks_msec()
	var report: Dictionary = checker._check(model, true, weigh, true, false)
	clock["checks"] = int(clock["checks"]) + 1
	clock["checks_ms"] = int(clock["checks_ms"]) + Time.get_ticks_msec() - t
	return report


## The placements [param drop] names taken out of [param model]: how many.
static func _take_out(model: Assistant.Model, drop: Dictionary) -> int:
	var kept: Array[Assistant.Placement] = []
	for index: int in model.placements.size():
		if not drop.has(index):
			kept.append(model.placements[index])
	var gone: int = model.placements.size() - kept.size()
	model.placements = kept
	return gone


## How far a check is from one piece that holds: its pieces, and the parts
## nothing holds up, by the lattice (floating) or by the parts' real shapes
## (unheld). One when it is whole.
static func _loose(report: Dictionary) -> int:
	return maxi(1, int(report.get("pieces", 0))) + (report.get("floating", []) as Array).size() \
		+ (report.get("unheld", []) as Array).size()


## The placements [param drop] says, as one: how many, their corners in
## studs and plates, and why they went.
static func _parts_said(model: Assistant.Model, drop: Dictionary, checker: Assistant,
		why: String) -> Dictionary:
	var low := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var high := -low
	for index: Variant in drop:
		var placement: Assistant.Placement = model.placements[int(index)]
		var part: Lbm.PartMesh = checker.library.mesh_for(placement.part)
		var at := Vector3i(roundi(placement.x), roundi(placement.y), roundi(placement.z))
		low = low.min(at)
		high = high.max(at)
		if part != null:
			var box: AABB = checker._transform(placement, part) * part.bounds
			high = high.max(Vector3i(roundi(box.end.x / 20.0) - 1, roundi(box.end.y / 8.0) - 1,
				roundi(box.end.z / 20.0) - 1))
	return {"parts": drop.size(), "low": low, "high": high, "why": why}


## What stands where in a laid model, on the stud and plate grid: each
## cell's part, each part's lowest plate, and the studs standing up into each
## cell, with the lattice the check uses to say whether a part fits. What
## [method _tie] joins pieces with.
class Laid extends RefCounted:
	var model: Assistant.Model
	var checker: Assistant
	var lattice := BrickLattice.new()
	var owner: Dictionary = {}       ## Vector3i(x, plate, z) -> index
	var studs: Dictionary = {}       ## Vector3i -> index whose stud reaches up into it
	var low_of: Dictionary = {}      ## index -> its lowest plate
	var cells_of: Dictionary = {}    ## index -> Array[Vector3i]
	var studs_of: Dictionary = {}    ## index -> the cells its studs reach up into
	## The core's plain plates and bricks by the id they are laid as, each
	## Vector3i(studs along x at rot 0, along z, plates tall); and each size's
	## [id, rot], for laying a course of them again ([method bond]).
	var plain: Dictionary = {}
	var sizes: Dictionary = {}
	var by_tall: Dictionary = {1: [], 3: []}    ## plates tall -> its sizes, largest first
	## The slots of placements a tie laid again as one part fewer: taken out
	## by the caller once it reads no more indices ([method Brickify._take_out]).
	var dropped: Dictionary = {}
	## The slots a tie laid again: what a caller read of them before (who is
	## on whose studs) is no longer so.
	var relaid: Dictionary = {}
	## How many pieces the room's parts make by their studs ([method pieces]),
	## as last counted; -1 not counted since a part went in.
	var pieces_now: int = -1
	## The slots a tie lays no course again through: what an earlier round of
	## ties laid ([method Brickify._propped]).
	var fixed: Dictionary = {}
	## Whether the room ties joints past their load ([method Brickify._prop]),
	## not pieces apart (the mend's [method Brickify._tie]).
	var loads: bool = false
	## The model as measured, and how far a stand lifts the laid parts over
	## it, plates: a part added to hold or join others goes only where the
	## model is ([method inside]). Null: anywhere.
	var source: Grid = null
	var lift: int = 0

	func _init(laid: Assistant.Model, check: Assistant, measured: Grid = null, lifted: int = 0) -> void:
		model = laid
		checker = check
		source = measured
		lift = lifted
		lattice.keeps_columns = false
		for kind: Array in [[Shapes.CORE_PLATES, 1], [Shapes.CORE_BRICKS, 3]]:
			for entry: Array in kind[0]:
				var size := Vector3i(int(entry[0]), int(entry[1]), int(kind[1]))
				var id: String = Shapes.current(checker.library, str(entry[2]))
				if not sizes.has(size):
					sizes[size] = [id, int(entry[3])]
					(by_tall[size.z] as Array).append(size)
				if int(entry[3]) == 0:
					plain[id] = size
					plain[str(entry[2])] = size
		for tall: int in by_tall:
			(by_tall[tall] as Array).sort_custom(func(p: Vector3i, q: Vector3i) -> bool:
				return p.x * p.y > q.x * q.y)
		for index: int in model.placements.size():
			take(index)

	func take(index: int) -> void:
		var placement: Assistant.Placement = model.placements[index]
		var part: Lbm.PartMesh = checker.library.mesh_for(placement.part)
		if part == null:
			return
		var at: Transform3D = checker._transform(placement, part)
		lattice.occupy_boxes(index + 1, checker.builder.boxes_for(part, at))
		var box: AABB = at * part.bounds
		var j0: int = roundi(box.position.y / 8.0)
		var j1: int = maxi(j0 + 1, ceili((box.end.y - 4.5) / 8.0))
		var cells: Array[Vector3i] = []
		for x: int in range(roundi(box.position.x / 20.0), maxi(roundi(box.end.x / 20.0),
				roundi(box.position.x / 20.0) + 1)):
			for z: int in range(roundi(box.position.z / 20.0), maxi(roundi(box.end.z / 20.0),
					roundi(box.position.z / 20.0) + 1)):
				for j: int in range(j0, j1):
					var cell := Vector3i(x, j, z)
					owner[cell] = index
					cells.append(cell)
		cells_of[index] = cells
		low_of[index] = j0
		var up: Array[Vector3i] = []
		for connector: Lbm.Connector in part.connectors:
			if connector.kind != "stud" or connector.gender != "male" \
					or (at.basis * connector.axis).normalized().dot(Vector3.UP) < 0.9:
				continue
			var tip: Vector3 = at * (connector.position + connector.axis.normalized() * 5.0)
			var cell := Vector3i(floori(tip.x / 20.0), floori(tip.y / 8.0), floori(tip.z / 20.0))
			studs[cell] = index
			up.append(cell)
		studs_of[index] = up

	## [param index] taken out of the room, its slot in the model left as it
	## is.
	func release(index: int) -> void:
		lattice.release(index + 1)
		for cell: Vector3i in cells_of.get(index, []):
			if int(owner.get(cell, -1)) == index:
				owner.erase(cell)
		for cell: Vector3i in studs_of.get(index, []):
			if int(studs.get(cell, -1)) == index:
				studs.erase(cell)
		cells_of.erase(index)
		low_of.erase(index)
		studs_of.erase(index)

	## [param placement] into slot [param index] (the end, one past the last),
	## where it fits: whether it went in.
	func set_at(index: int, placement: Assistant.Placement) -> bool:
		var part: Lbm.PartMesh = checker.library.mesh_for(placement.part)
		if part == null or lattice.collides_boxes(checker.builder.boxes_for(part,
				checker._transform(placement, part))):
			return false
		if index < model.placements.size():
			model.placements[index] = placement
		else:
			model.placements.append(placement)
		take(index)
		return true

	## Whether a part fits there, and if it does, in: the index it went in at,
	## or -1.
	func put(part_id: String, colour: int, x: int, y: int, z: int, rot: int) -> int:
		if y < 0:
			return -1
		var part: Lbm.PartMesh = checker.library.mesh_for(part_id)
		if part == null:
			return -1
		var placement := Assistant.Placement.from_dict({"part": part_id, "color": colour,
			"x": x, "y": y, "z": z, "rot": rot})
		var boxes: PackedInt32Array = checker.builder.boxes_for(part,
			checker._transform(placement, part))
		if lattice.collides_boxes(boxes):
			return -1
		model.placements.append(placement)
		take(model.placements.size() - 1)
		pieces_now = -1
		return model.placements.size() - 1

	func open_at(cell: Vector3i) -> bool:
		return cell.y >= 0 and not owner.has(cell)

	## Whether [param cell] is in the model as measured (its own cells, or
	## hollowed out of it), or beside one ([constant OUTLINE]): where a part
	## added to hold or join others may go.
	## Smithsonian-2 at 48 studs stood on five 1 x 1 pillars from under its
	## wings to the ground, which the plane never touches, and a judge looking
	## at the build named them every time.
	func inside(cell: Vector3i) -> bool:
		if source == null:
			return true
		for step: Vector3i in OUTLINE:
			var x: int = cell.x + step.x
			var j: int = cell.y - lift + step.y
			var z: int = cell.z + step.z
			if x < 0 or z < 0 or j < 0 or x >= source.across or z >= source.deep or j >= source.tall:
				continue
			var state: int = source.state[source.index(x, j, z)]
			if state == 1 or state == 3:
				return true
		return false

	## A cell and the six beside, over and under it: the model's outline as
	## the lattice rounds it, one cell either way ([method inside]). A pillar
	## down the side of a wall the model stands on is at its outline; one
	## through the air under a wing, a cell or more from it, is not, as the
	## bench counts it (brickify_bench's "under"). Kept to the cells
	## themselves, the objaverse scene at 48 studs left 72 parts more out,
	## nothing to hold them.
	const OUTLINE: Array[Vector3i] = [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

	## Whether every plate of the column at [param x], [param z] from plate
	## [param from] up to [param to] (both kept) is [method inside].
	func inside_column(x: int, z: int, from: int, to: int) -> bool:
		for j: int in range(from, to + 1):
			if not inside(Vector3i(x, j, z)):
				return false
		return true

	## How many pieces the parts in the room make, joined by their studs
	## alone (a part on another's studs), as Balance reads them.
	func pieces() -> int:
		var joined: Dictionary = {}    ## index -> [index]
		for cell: Variant in studs:
			var below: int = int(studs[cell])
			var above: int = int(owner.get(cell, -1))
			if above < 0 or above == below:
				continue
			if not joined.has(below):
				joined[below] = []
			if not joined.has(above):
				joined[above] = []
			(joined[below] as Array).append(above)
			(joined[above] as Array).append(below)
		var seen: Dictionary = {}
		var count: int = 0
		for index: Variant in cells_of:
			if seen.has(index):
				continue
			count += 1
			seen[index] = true
			var queue: Array = [index]
			while not queue.is_empty():
				var n: Variant = queue.pop_back()
				for m: Variant in joined.get(n, []):
					if not seen.has(m):
						seen[m] = true
						queue.append(m)
		return count

	## Whether a stud rising into [param cell] from the plate under it goes
	## into part [param index], by the part's real cover and not its box: an
	## inverted slope's box reaches out over air its underside never does, and
	## a plate under it there joined nothing and stood alone.
	func takes(cell: Vector3i, index: int) -> bool:
		var tip := Vector3(cell.x * 20.0 + 10.0, cell.y * 8.0 + 5.0, cell.z * 20.0 + 10.0)
		return lattice.brick_at(BrickLattice.to_cell(tip)) == index + 1

	## A 1 x 2 plate under the joint where a part of [param piece] and one of
	## [param rest] stand side by side on the same plate, its studs in both;
	## or over it, on a stud of each. At the model's outline: a stud of it at
	## least [method inside]. Whether one went in.
	func across(piece: Array, rest: Dictionary) -> bool:
		for over: bool in [false, true]:
			for index: Variant in piece:
				var colour: int = model.placements[int(index)].color
				for cell: Vector3i in cells_of.get(int(index), []):
					for step: Vector2i in Shapes.OUT:
						var next := Vector3i(cell.x + step.x, cell.y, cell.z + step.y)
						var at := Vector3i(mini(cell.x, next.x), 0, mini(cell.z, next.z))
						var rot: int = 0 if step.x != 0 else 1
						if not over:
							var below := Vector3i(cell.x, cell.y - 1, cell.z)
							var other: int = int(owner.get(next, -1))
							if cell.y != int(low_of[int(index)]) or not rest.has(other) \
									or not open_at(below) or not open_at(next - Vector3i(0, 1, 0)) \
									or not inside(below) and not inside(next - Vector3i(0, 1, 0)) \
									or not takes(cell, int(index)) or not takes(next, other):
								continue
							if put(JOIN_PLATE_PART, colour, at.x, cell.y - 1, at.z, rot) >= 0:
								return true
						else:
							var up := Vector3i(cell.x, cell.y + 1, cell.z)
							var beside := Vector3i(next.x, next.y + 1, next.z)
							if int(studs.get(up, -1)) != int(index) \
									or not rest.has(int(studs.get(beside, -1))) \
									or not open_at(up) or not open_at(beside) \
									or not inside(up) and not inside(beside):
								continue
							if put(JOIN_PLATE_PART, colour, at.x, cell.y + 1, at.z, rot) >= 0:
								return true
		return false

	## A pillar of 1 x 1 bricks and plates from under [param piece] down onto
	## a stud of [param rest], or onto the ground when [param ground]; or up
	## from a stud of the piece to the underside of the rest. The shortest
	## there is, no taller than [param most] plates, and every plate of it
	## [method inside] the model: to the ground only where the model itself
	## comes down to it. Whether one went in.
	func pillar(piece: Array, rest: Dictionary, ground: bool, most: int) -> bool:
		var best: Array = []             ## [x, from plate, plates, colour]
		for index: Variant in piece:
			var colour: int = model.placements[int(index)].color
			for cell: Vector3i in cells_of.get(int(index), []):
				# Down, from its underside.
				if cell.y == int(low_of[int(index)]) and open_at(cell - Vector3i(0, 1, 0)) \
						and takes(cell, int(index)):
					var j: int = cell.y - 1
					while j >= 0 and open_at(Vector3i(cell.x, j, cell.z)):
						j -= 1
					var lands: bool = j < 0 and ground
					if j >= 0:
						lands = rest.has(int(studs.get(Vector3i(cell.x, j + 1, cell.z), -1)))
					var plates: int = cell.y - 1 - j
					if lands and plates <= most and (best.is_empty() or plates < int(best[2])) \
							and inside_column(cell.x, cell.z, j + 1, cell.y - 1):
						best = [cell.x, j + 1, plates, colour, cell.z]
				# Up, from a stud of its top.
				var up := Vector3i(cell.x, cell.y + 1, cell.z)
				if int(studs.get(up, -1)) == int(index) and open_at(up):
					var j: int = up.y
					while j - up.y <= most and open_at(Vector3i(cell.x, j, cell.z)):
						j += 1
					var other: int = int(owner.get(Vector3i(cell.x, j, cell.z), -1))
					var plates: int = j - up.y
					if rest.has(other) and plates <= most and takes(Vector3i(cell.x, j, cell.z), other) \
							and (best.is_empty() or plates < int(best[2])) \
							and inside_column(cell.x, cell.z, up.y, j - 1):
						best = [cell.x, up.y, plates, colour, cell.z]
		if best.is_empty():
			return false
		var y: int = int(best[1])
		var left: int = int(best[2])
		var made: Array = []
		while left > 0:
			var tall: int = 3 if left >= 3 else 1
			var at: int = put(ONE_BRICK if tall == 3 else ONE_PLATE, int(best[3]), int(best[0]), y,
				int(best[4]), 0)
			if at < 0:
				# Taken back: a pillar part way is a part held by nothing. Out
				# of the room too, or a tie after it reads a slot that is gone.
				for n: int in made:
					release(n)
					model.placements.remove_at(n)
				return false
			made.push_front(at)
			y += tall
			left -= tall
		return true

	## Ties across the plane where [param piece] meets [param rest] side by
	## side with no stud across it, as a builder ties a section back to the
	## core: at up to [param most] plate levels, a plain plate or brick of the
	## piece and one of the rest beside it there, of one colour, laid again as
	## that level of the two with a part of the core's that crosses the plane,
	## a stud or more on each side and its studs in both. A brick whose course
	## is not the other's is laid as the three plates it is. The strongest tie
	## first (most studs on its weaker side, then the fewest parts more), then
	## each as far up or down the plane from those laid as there is, two
	## plates or more. The fox at 48 studs, its core a stud deep behind a
	## turned flank, hung its head from one stud of a 1 x 3 plate at 10.3
	## times its load, the head's bricks and the body's plates side by side
	## across the plane under it. How many ties went in.
	func bond(piece: Array, rest: Dictionary, most: int) -> int:
		var inside: Dictionary = {}
		for index: Variant in piece:
			inside[int(index)] = true
		var plans: Array = []
		var seen: Dictionary = {}
		for index: Variant in piece:
			var a: int = int(index)
			if not _plain_at(a):
				continue
			for cell: Vector3i in cells_of[a]:
				for step: Vector2i in Shapes.OUT:
					var b: int = int(owner.get(Vector3i(cell.x + step.x, cell.y, cell.z + step.y), -1))
					if b < 0 or inside.has(b) or not rest.has(b) or not _plain_at(b) \
							or model.placements[b].color != model.placements[a].color \
							or seen.has(Vector3i(a, b, cell.y)):
						continue
					seen[Vector3i(a, b, cell.y)] = true
					var plan: Dictionary = _course_across(a, b, cell.y)
					if not plan.is_empty():
						plans.append(plan)
		if loads:
			plans = _at_hanging_plate(plans, inside)
		plans.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
			return int(p["score"]) > int(q["score"]))
		var levels: Array[int] = []
		var used: Dictionary = {}
		while levels.size() < most:
			var pick: int = -1
			var far: int = -1
			for n: int in plans.size():
				var plan: Dictionary = plans[n]
				if used.has(int(plan["a"])) or used.has(int(plan["b"])):
					continue
				var gap: int = 1 << 20
				for level: int in levels:
					gap = mini(gap, absi(level - int(plan["level"])))
				if gap >= 2 and gap > far:
					far = gap
					pick = n
			if pick < 0:
				break
			var chosen: Dictionary = plans[pick]
			plans.remove_at(pick)
			if _lay_across(chosen, inside, rest):
				levels.append(int(chosen["level"]))
				used[int(chosen["a"])] = true
				used[int(chosen["b"])] = true
		return levels.size()

	## [param plans] ([method _course_across]) with a brick a part of
	## [param piece] (index -> true) hangs under by its studs laid again as its
	## three plates only to be tied at the bottom plate, the one the part hangs
	## from: tied at another, the part hangs from the bottom plate alone, by
	## its studs into the tie. The fox at 48 studs had its head's 1 x 2 brick
	## tied at its middle plate, and the head hung from the bottom plate at
	## 3.1 times its load, a round and a whole-model check later; refused that
	## tie, the round ties another, and holds. Only the plate a part hangs
	## from: what stands on a brick presses down through all three plates to
	## wherever the tie is, and refused its other plates the milk truck's
	## round left three joints past their load. And only in the rounds that
	## tie a joint past its load ([member loads]): the mend's ties join a
	## piece apart, hanging from nothing yet, and refused them the objaverse
	## scene lost a brick and its tile, a hole down to the ground.
	func _at_hanging_plate(plans: Array, piece: Dictionary) -> Array:
		var hangs: Dictionary = {}    ## a -> the plate the piece hangs from it by
		for plan: Dictionary in plans:
			var a: int = plan["a"]
			if _as_plates(plan) and not hangs.has(a):
				hangs[a] = _hung_from(a, piece)
		return plans.filter(func(plan: Dictionary) -> bool:
			var at: int = int(hangs.get(int(plan["a"]), -1))
			return at < 0 or not _as_plates(plan) or int(plan["level"]) == at)

	## Whether [param plan] lays its brick a again as plates, a plate across.
	func _as_plates(plan: Dictionary) -> bool:
		return (plain[model.placements[int(plan["a"])].part] as Vector3i).z > 1 \
			and (plain[((plan["parts"] as Array)[0] as Assistant.Placement).part] as Vector3i).z == 1

	## The lowest plate of [param index] where a part of [param piece] hangs
	## under it by its studs, or -1.
	func _hung_from(index: int, piece: Dictionary) -> int:
		var low: int = int(low_of.get(index, 0))
		for cell: Vector3i in cells_of.get(index, []):
			if cell.y != low:
				continue
			var under: int = int(studs.get(cell, -1))
			if under != index and piece.has(under):
				return low
		return -1

	## Whether [param index] is a plain plate or brick of the core's, studs
	## up, here.
	func _plain_at(index: int) -> bool:
		if index < 0 or index >= model.placements.size() or dropped.has(index) \
				or fixed.has(index) or not cells_of.has(index):
			return false
		var placement: Assistant.Placement = model.placements[index]
		return placement.face == "up" and plain.has(placement.part) \
			and (plain[placement.part] as Vector3i).z == (cells_of[index] as Array).size() \
				/ maxi(1, (plain[placement.part] as Vector3i).x * (plain[placement.part] as Vector3i).y)

	## How plain parts [param a] and [param b], side by side on plate
	## [param j], are laid again so that a part crosses from one to the other
	## there: {"a", "b", "level", "score", "parts": the placements, the one
	## across first, "mine" and "theirs": the cells of the level that were
	## a's and b's}; {} where none fits across. One course of bricks where both
	## are bricks of one course, else plates, a brick laid as its three.
	func _course_across(a: int, b: int, j: int) -> Dictionary:
		var colour: int = model.placements[a].color
		var tall_a: int = (plain[model.placements[a].part] as Vector3i).z
		var tall_b: int = (plain[model.placements[b].part] as Vector3i).z
		var low_a: int = low_of[a]
		var low_b: int = low_of[b]
		var tall: int = tall_a if tall_a == tall_b and low_a == low_b else 1
		var y: int = low_a if tall > 1 else j
		var mine: Dictionary = {}
		var theirs: Dictionary = {}
		var low := Vector2i(1 << 20, 1 << 20)
		var high := -low
		for pair: Array in [[a, mine], [b, theirs]]:
			for cell: Vector3i in cells_of[int(pair[0])]:
				if cell.y == y:
					var at := Vector2i(cell.x, cell.z)
					(pair[1] as Dictionary)[at] = true
					low = low.min(at)
					high = high.max(at)
		# The plates of a brick off this level, as the brick's foot.
		var others: Array = []
		if tall == 1:
			for pair: Array in [[low_a, tall_a, mine], [low_b, tall_b, theirs]]:
				if int(pair[1]) == 1:
					continue
				var foot: Dictionary = pair[2]
				var corner := Vector2i(1 << 20, 1 << 20)
				var far := -corner
				for at: Vector2i in foot:
					corner = corner.min(at)
					far = far.max(at)
				var plate: Array = sizes.get(Vector3i(far.x - corner.x + 1, far.y - corner.y + 1, 1), [])
				if plate.is_empty():
					return {}
				for k: int in range(int(pair[0]), int(pair[0]) + 3):
					if k != y:
						others.append(_placement(plate, colour, corner.x, k, corner.y))
		var union: Dictionary = mine.merged(theirs)
		var best: Dictionary = {}
		for size: Vector3i in by_tall[tall]:
			if size.x > high.x - low.x + 1 or size.y > high.y - low.y + 1:
				continue
			for x0: int in range(low.x, high.x - size.x + 2):
				for z0: int in range(low.y, high.y - size.y + 2):
					var ours: int = 0
					var yours: int = 0
					var fits: bool = true
					for dx: int in size.x:
						for dz: int in size.y:
							var at := Vector2i(x0 + dx, z0 + dz)
							fits = fits and union.has(at)
							ours += 1 if mine.has(at) else 0
							yours += 1 if theirs.has(at) else 0
					if not fits or ours == 0 or yours == 0:
						continue
					var left: Dictionary = union.duplicate()
					for dx: int in size.x:
						for dz: int in size.y:
							left.erase(Vector2i(x0 + dx, z0 + dz))
					var rest: Array = _tiled(left, tall, colour, y)
					var count: int = 1 + rest.size() + others.size()
					var score: int = mini(ours, yours) * 1000 - count * 10 + ours + yours
					if best.is_empty() or score > int(best["score"]):
						best = {"a": a, "b": b, "level": y, "score": score, "mine": mine,
							"theirs": theirs, "parts": [_placement(sizes[size], colour, x0, y, z0)]
								+ rest + others}
		return best

	## [param left] (Vector2i -> true) laid in the core's parts [param tall]
	## plates tall at plate [param y], largest first from each corner, as
	## [method Brickify._upright_about] lays a course.
	func _tiled(left: Dictionary, tall: int, colour: int, y: int) -> Array:
		var out: Array = []
		var cells: Array = left.keys()
		cells.sort()
		var open: Dictionary = left.duplicate()
		for key: Variant in cells:
			var corner: Vector2i = key
			if not open.has(corner):
				continue
			for size: Vector3i in by_tall[tall]:
				var fits: bool = true
				for dx: int in size.x:
					for dz: int in size.y:
						fits = fits and open.has(corner + Vector2i(dx, dz))
				if not fits:
					continue
				for dx: int in size.x:
					for dz: int in size.y:
						open.erase(corner + Vector2i(dx, dz))
				out.append(_placement(sizes[size], colour, corner.x, y, corner.y))
				break
		return out

	func _placement(kind: Array, colour: int, x: int, y: int, z: int) -> Assistant.Placement:
		return Assistant.Placement.from_dict({"part": str(kind[0]), "color": colour, "x": x, "y": y,
			"z": z, "rot": int(kind[1])})

	## [param plan] ([method _course_across]) laid in place of its two parts,
	## the part across into a's slot, the next into b's, the rest after the
	## last; kept only where the part across has its studs in a part of
	## [param inside] (the piece) and in one of [param rest], over or under
	## it. Each new part after it joins the side whose cells it took. Whether
	## it went in.
	func _lay_across(plan: Dictionary, inside: Dictionary, rest: Dictionary) -> bool:
		var a: int = plan["a"]
		var b: int = plan["b"]
		var was_a: Assistant.Placement = model.placements[a]
		var was_b: Assistant.Placement = model.placements[b]
		var parts: Array = plan["parts"]
		var count: int = model.placements.size()
		if pieces_now < 0:
			pieces_now = pieces()
		var pieces_before: int = pieces_now
		release(a)
		release(b)
		var slots: Array[int] = []
		var side_of: Dictionary = {a: -1}    ## a new part's slot -> 0 the piece's, 1 the rest's
		var ok: bool = true
		for n: int in parts.size():
			var slot: int = a if n == 0 else (b if n == 1 else model.placements.size())
			if not set_at(slot, parts[n]):
				ok = false
				break
			slots.append(slot)
			if n > 0:
				var at := Vector2i(roundi((parts[n] as Assistant.Placement).x),
					roundi((parts[n] as Assistant.Placement).z))
				side_of[slot] = 0 if (plan["mine"] as Dictionary).has(at) \
					else (1 if (plan["theirs"] as Dictionary).has(at) else -1)
		if parts.size() == 1:
			side_of[b] = -1
		var joins: Array[bool] = [false, false]
		if ok:
			var tall: int = (plain[(parts[0] as Assistant.Placement).part] as Vector3i).z
			for cell: Vector3i in cells_of[a]:
				var near: Array[int] = []
				if cell.y == int(low_of[a]):
					near.append(int(studs.get(cell, -1)))
				var over := cell + Vector3i(0, 1, 0)
				if cell.y == int(low_of[a]) + tall - 1 and owner.has(over) and takes(over, int(owner[over])):
					near.append(int(owner[over]))
				for other: int in near:
					var side: int = int(side_of[other]) if side_of.has(other) \
						else (0 if inside.has(other) else (1 if rest.has(other) else -1))
					if side >= 0:
						joins[side] = true
			ok = joins[0] and joins[1]
		# Nor where the course laid again leaves a part of it, or one on it,
		# joined to nothing: Smithsonian-2's wing root at 48 studs, tied at four
		# joints at once, went from one piece to three, 25 parts loose, and
		# every tie was taken back.
		if ok:
			var now: int = pieces()
			ok = now <= pieces_before
			if ok:
				pieces_now = now
		if not ok:
			for slot: int in slots:
				release(slot)
			model.placements.resize(count)
			model.placements[a] = was_a
			model.placements[b] = was_b
			take(a)
			take(b)
			return false
		if parts.size() == 1:
			dropped[b] = true
		for slot: int in slots:
			relaid[slot] = true
		relaid[b] = true
		for slot: Variant in side_of:
			if int(slot) == a:
				continue
			inside.erase(slot)
			rest.erase(slot)
			if int(side_of[slot]) == 0:
				inside[slot] = true
			elif int(side_of[slot]) == 1:
				rest[slot] = true
		return true


## Pieces apart joined to the largest, and parts nothing holds up joined to
## what is held: each by the least that reaches, its own course laid again
## across the plane where it stands beside the rest ([method Laid.bond],
## nothing added outside the model), a 1 x 2 plate across a joint where the
## two stand side by side, else the shortest pillar of 1 x 1s from one onto
## the other's studs. A figure at 48 studs, its hands' fronts turned on a
## core a stud deep, met its arms side by side and lost both hands to the
## mend. A largest piece none of which is held is stood on the ground. One
## join a piece a round. Nothing added where [param source] (the model as
## measured, the parts lifted [param lift] plates over it) is not. How many
## parts went in and ties laid.
static func _tie(model: Assistant.Model, checker: Assistant, report: Dictionary,
		source: Grid = null, lift: int = 0) -> int:
	var pieces: Array = (report.get("each_piece", []) as Array).duplicate()
	if pieces.is_empty():
		return 0
	pieces.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	var floating: Dictionary = {}
	for index: Variant in report.get("floating", []) + report.get("unheld", []):
		floating[int(index)] = true
	var before: int = model.placements.size()
	var room := Laid.new(model, checker, source, lift)
	# What is held of the largest piece; each part of it nothing holds up
	# (resting under an overhang it does not clutch) is a piece to join too.
	var rest: Dictionary = {}
	var groups: Array = []
	for index: Variant in pieces[0]:
		if floating.has(int(index)):
			groups.append([int(index)])
		else:
			rest[int(index)] = true
	if rest.is_empty():
		# None of it held: a pillar down to the ground, or onto anything that
		# is held (a stand it floats over).
		groups = []
		var held: Dictionary = {}
		for index: int in before:
			if not floating.has(index):
				held[index] = true
		for index: Variant in pieces[0]:
			held.erase(int(index))
		if room.pillar(pieces[0], held, true, 24):
			for index: Variant in pieces[0]:
				rest[int(index)] = true
	groups.append_array(pieces.slice(1))
	# Ties and the parts the rest put in, counted apart: a tie can lay one part
	# where two were, and a count of what came and went said it did nothing.
	var joins: int = model.placements.size() - before
	for piece: Array in groups:
		var made: int = model.placements.size()
		var tied: int = room.bond(piece, rest, BOND_TIES_LOOSE)
		joins += tied
		if tied > 0 or room.across(piece, rest) or room.pillar(piece, rest, false, 12):
			for index: Variant in piece:
				rest[int(index)] = true
			for index: int in range(made, model.placements.size()):
				rest[index] = true
			if tied == 0:
				joins += model.placements.size() - made
	_take_out(model, room.dropped)
	return joins


## The placements that run into one before them, or whose part is not here.
static func _overlapping(model: Assistant.Model, checker: Assistant) -> Dictionary:
	var lattice := BrickLattice.new()
	lattice.keeps_columns = false
	var out: Dictionary = {}
	for index: int in model.placements.size():
		var placement: Assistant.Placement = model.placements[index]
		var part: Lbm.PartMesh = checker.library.mesh_for(placement.part)
		if part == null:
			out[index] = true
			continue
		var boxes: PackedInt32Array = checker.builder.boxes_for(part,
			checker._transform(placement, part))
		if lattice.collides_boxes(boxes):
			out[index] = true
			continue
		lattice.occupy_boxes(index + 1, boxes)
	return out


## Every placement but those of the largest piece, pieces found as the
## check finds them: a part on another, or a stud of one in the other.
static func _apart(model: Assistant.Model, checker: Assistant) -> Dictionary:
	var lattice := BrickLattice.new()
	lattice.keeps_columns = false
	var boxes_of: Dictionary = {}
	var at_of: Dictionary = {}
	for index: int in model.placements.size():
		var placement: Assistant.Placement = model.placements[index]
		var part: Lbm.PartMesh = checker.library.mesh_for(placement.part)
		if part == null:
			continue
		var at: Transform3D = checker._transform(placement, part)
		var boxes: PackedInt32Array = checker.builder.boxes_for(part, at)
		if lattice.collides_boxes(boxes):
			continue
		lattice.occupy_boxes(index + 1, boxes)
		boxes_of[index] = boxes
		at_of[index] = at
	var joined: Dictionary = {}
	for index: Variant in boxes_of:
		joined[index] = []
	for index: Variant in boxes_of:
		var packed: PackedInt32Array = boxes_of[index]
		var over := PackedInt32Array()
		over.resize(packed.size())
		for n: int in range(0, packed.size(), 6):
			over[n] = packed[n]
			over[n + 1] = packed[n + 4]
			over[n + 2] = packed[n + 2]
			over[n + 3] = packed[n + 3]
			over[n + 4] = packed[n + 4] + 1
			over[n + 5] = packed[n + 5]
		for above: int in lattice.blockers_boxes(over, int(index) + 1):
			if above > 0 and joined.has(above - 1):
				(joined[index] as Array).append(above - 1)
				(joined[above - 1] as Array).append(index)
		var part: Lbm.PartMesh = checker.library.mesh_for(model.placements[int(index)].part)
		for connector: Lbm.Connector in part.connectors:
			if connector.kind != "stud" or connector.gender != "male":
				continue
			var tip: Vector3 = (at_of[index] as Transform3D) * (connector.position
				+ connector.axis.normalized() * 5.0)
			var reached: int = lattice.brick_at(BrickLattice.to_cell(tip))
			if reached > 0 and reached - 1 != int(index) and joined.has(reached - 1):
				(joined[index] as Array).append(reached - 1)
				(joined[reached - 1] as Array).append(index)
	var best: Array = []
	var seen: Dictionary = {}
	for start: Variant in boxes_of:
		if seen.has(start):
			continue
		var piece: Array = [start]
		seen[start] = true
		var n: int = 0
		while n < piece.size():
			for next: Variant in joined[piece[n]]:
				if not seen.has(next):
					seen[next] = true
					piece.append(next)
			n += 1
		if piece.size() > best.size():
			best = piece
	var keep: Dictionary = {}
	for index: Variant in best:
		keep[int(index)] = true
	var out: Dictionary = {}
	for index: int in model.placements.size():
		if not keep.has(index):
			out[index] = true
	return out


static func _comma(value: int) -> String:
	var text: String = str(value)
	var out := ""
	for index: int in text.length():
		if index > 0 and (text.length() - index) % 3 == 0:
			out += ","
		out += text[index]
	return out
