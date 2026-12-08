## Is a build physically right? The strict check a builder applies to a model
## file, on the app's own geometry: each part's exact shape and BrickNet's
## connectors (Exact, as the build check and Tested read them), the app's own
## joints (Joints: a pin, an axle, a clip on a bar, a hinge, a ball, glue), and
## the app's own Tested for whether the finished model stands.
##
##   godot --headless --path . --script src/dev/roof_audit.gd -- [--json=FILE] [--gate] FILE.ldr|FILE.mpd ...
##   godot --headless --path . --script src/dev/roof_audit.gd -- --selftest
##
## --gate prints a line a file for the showcase gate (api/_showcase.js):
## `AUDIT PASS <sha256 of the file's bytes> <name>: 0 faults, ...` with no fault
## of any kind and Tested's stands and whole, else `AUDIT FAIL <sha256> <name>:
## <counts>`, and exits 1 when any file fails.
##
## Owner, 12-07: the AI-built sets' roofs "don't physically work nor sit flat".
## The build check (Assistant._check) and Tested forgive what a builder does
## not: BrickNet joins a stud and a hole 3 LDU apart and 18 degrees off one
## another (Exact.POS_THR, AXIS_THR), a part sunk on a stud is said only past
## 3 LDU (Exact.SUNK_PAST), and a shape may run 1 LDU into another (TAU). So a
## slope hovering 2 LDU over its studs, or a roof panel laid at 15 degrees on
## square studs, counts as held there. This counts what a hand would feel:
##
## - seat: every stud in a hole or tube is measured along the stud's line
##   (hovering: the hole stands past the stud's foot; sunk: behind it, in the
##   stud's own part) and across it, and the two must point the same way.
##   Held only within [constant SEAT] LDU each way and [constant FLAT] (2.6
##   degrees); further off it is a fault, said with how far, and holds nothing.
##   Not a seat at all: a hole with another part between it and the stud (a
##   boot on a ski over a plate's stud), or one the stud's tip does not reach
##   (an inverted slope hung from the plate over it, its hole a plate over the
##   brick below). A part set a lattice cell over its studs because, pressed
##   home, it would reach into another by no more than [constant COLLIDE] (a
##   thick C-clip's 1.45 LDU under its plate, a clip held round a bar a cell
##   up) is seated as a hand presses it. A tube between two or more studs
##   grips them (a 2 x 2's tube; a plant's leaves, a dish on a round brick).
## - held: a part is held when a seated stud, a hinge's own other half, an
##   axle, a ball, a fixed joint (BrickNet), or a joint the app reads itself
##   (Joints: pin, axle, clip on a bar, hinge, ball, glue; a pane in its frame)
##   joins it, through other parts, to a part standing on the ground. A piece
##   no such chain reaches is floating, resting only by touching or in the air.
## - collision: two parts' exact shapes through each other by more than 1 LDU
##   (Exact.TAU, BrickNet's), past what a joint's own parts do (a pin in its
##   hole, a clip on its bar, a hinge's halves, a ball in its socket).
## - roof: a part turned off the grid (a hinged roof's panel) or a slope:
##   seated as above (hovering, sunk, laid at an angle on square studs: "not
##   flat"); every hinge part's hinge meets its other half ("unjoined hinge");
##   two roof halves facing each other meet at their ridge, neither apart by
##   more than [constant RIDGE_GAP] LDU (the 2 LDU lattice) nor through each
##   other ("ridge gap", "ridge overlap"); a half held only along one line
##   (its eave hinges) rests along its far half on something within
##   [constant REST] LDU: a gable cut to the pitch, the other half, a ridge
##   beam ("unrested").
## - stands: the app's own Tested "stands" on the finished model (one step of
##   every part): weighed as it stands, let fall to rest where it tips.
##
## Where it might be wrong: a part with no exact shape (no exact/ file) is
## judged by touch, as held by anything it touches; BrickNet's labels miss
## some joints (a figure's hand on a bar the app reads, see Joints), which the
## Joints layer adds back; the ridge gap is measured from one shape's corners
## to the other's faces, which can read an edge-to-edge gap a little wide; a
## roof whose halves are capped by a ridge row that joins both is passed even
## with a gap under the cap. Each JSON line: {file, parts, unshaped, pieces,
## faults: [{kind, part, name, id, at, other, other_name, measure, said}],
## counts, tested, seat_stats, seconds}.
##
## --selftest runs it on tests/fixtures/roof_audit/: each planted fault must be
## found as its kind, and the good fixtures and the official sets named in
## [constant OFFICIAL] must pass.
extends SceneTree

## How far a stud may stand from its hole, along its line or across it, and be
## seated, in LDU. An LDraw file puts a seated part exactly: the official sets'
## seats measure 0.0 (--selftest prints their largest).
const SEAT := 1.0
## How nearly a stud and its hole must point the same way to be flat: cos 2.6
## degrees. BrickNet's 0.95 is 18 degrees.
const FLAT := 0.999
## How far along its line a hole is looked for over a stud it misses, LDU: a
## plate and a half.
const NEAR_ALONG := 12.0
## ...and across it.
const NEAR_ACROSS := 3.0
## How tall a stud stands over its part, LDU: a hole further over a stud's
## foot than this and [constant SEAT] does not reach it.
const STUD_TALL := 4.0
## How far the app's 2 LDU lattice may set a part over its seat to keep it out
## of what is under it, LDU: one cell.
const LIFT := 2.0
## How near a roof's half must come to something past its joint line, along
## its far half, to rest on it, LDU: half a plate.
const REST := 4.0
## The thickest a roof's half is, square to its lean, LDU: a brick and two
## plates with their studs (a panel of plates and tiles is 16 to 28). A
## turned spire or a raked pylon is thicker than it is wide, and is not one.
const PANEL_THICK := 44.0
## A ridge's halves may stand this far apart, LDU: the lattice's cell.
const RIDGE_GAP := 2.0
## Two roof halves' tops this near are a ridge, LDU: four studs.
const RIDGE_NEAR := 80.0
## How near the lowest part's foot a part stands on the ground, LDU (ExactCheck.ON_GROUND).
const ON_GROUND := 2.5
## Collisions a joint makes and the app forgives, and how deep a part may
## overlap a part it is joined to, LDU: a stud's collar, a pin's ridge.
const JOINT_DEPTH := 6.0
## Two parts through each other further than this are a collision, LDU: the
## 2 LDU lattice's cell.
const COLLIDE := 2.0
const FIXTURES := "res://tests/fixtures/roof_audit/"
## Official sets the check must pass, from the LDraw model repository.
const OFFICIAL: Array = ["res://vendor/omr/files/40448-1.mpd", "res://vendor/omr/files/7815-1.mpd"]

## Set by roof_selftest_probe.gd: the selftest, whatever the command line says.
var selftest_only: bool = false
var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _assistant: Assistant
var _store: ModelStore


func _initialize() -> void:
	_run()


func _run() -> void:
	var out_path: String = ""
	var files: Array = []
	var selftest: bool = selftest_only
	var gate: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--json="):
			out_path = argument.trim_prefix("--json=")
		elif argument == "--selftest":
			selftest = true
		elif argument == "--gate":
			gate = true
		elif not argument.begins_with("--"):
			files.append(argument)
	if not await _setup():
		print("roof_audit: no catalogue")
		quit(1)
		return

	if selftest:
		quit(await _selftest())
		return
	var out: FileAccess = null
	if not out_path.is_empty():
		out = FileAccess.open(out_path, FileAccess.WRITE)
		if out == null:
			print("roof_audit: cannot write %s" % out_path)
			quit(1)
			return
	var failed: int = 0
	for path: String in files:
		var row: Dictionary = await _audit(path)
		if out != null:
			out.store_line(JSON.stringify(row))
			out.flush()
		_say(row)
		if gate:
			var line: String = _gate_line(path, row)
			print(line)
			if line.begins_with("AUDIT FAIL"):
				failed += 1
	if out != null:
		out.close()
	print("roof_audit: DONE %d files" % files.size())
	quit(1 if gate and failed > 0 else 0)


## The library, a world and what builds in it, as the app has them; false
## with no catalogue. Also what src/dev/roof_repair.gd audits its tries with.
func _setup() -> bool:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		return false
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
	_store = ModelStore.new()
	_store.world = _world
	_store.library = _library
	_store.builder = _builder
	_store.keeps = false
	await process_frame
	return true


## The line the showcase gate reads for a file (api/_showcase.js): PASS only
## with no fault of any kind and the app's Tested saying it stands in one
## piece; the hash is of the file's bytes, as the gate hashes a body's model.
static func _gate_line(path: String, row: Dictionary) -> String:
	var tested: Dictionary = row.get("tested", {})
	var counts: Dictionary = row.get("counts", {})
	var bad := PackedStringArray()
	for kind: String in counts:
		bad.append("%s %d" % [kind, int(counts[kind])])
	if not str(row.get("error", "")).is_empty():
		bad.append("not read: %s" % row["error"])
	if not bool(tested.get("stands", false)) and not counts.has("does not stand"):
		bad.append("Tested stands: %s" % str(tested.get("stands_why", "not run")))
	if not bool(tested.get("whole", false)):
		bad.append("Tested whole: %s" % str(tested.get("whole_why", "not run")))
	var sha: String = FileAccess.get_sha256(path)
	if bad.is_empty():
		return "AUDIT PASS %s %s: 0 faults, %d parts, stands, one piece" % [sha, path.get_file(),
			int(row.get("parts", 0))]
	return "AUDIT FAIL %s %s: %s" % [sha, path.get_file(), ", ".join(bad)]


func _selftest() -> int:
	var failed: int = 0
	var wanted: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + "expect.json"))
	var names: Array = wanted.keys()
	names.sort()
	for name: String in names:
		var row: Dictionary = await _audit(FIXTURES + name)
		_say(row)
		var kinds: Dictionary = row.get("counts", {})
		var expect: Array = wanted[name]
		var ok: bool
		if expect.is_empty():
			ok = kinds.is_empty() and str(row.get("error", "")).is_empty()
		else:
			ok = true
			for kind: String in expect:
				if not kinds.has(kind):
					ok = false
		print("%s: %s wants %s, found %s" % ["PASS" if ok else "FAIL", name,
			"no fault" if expect.is_empty() else ", ".join(PackedStringArray(expect)), JSON.stringify(kinds)])
		if not ok:
			failed += 1
	for path: String in OFFICIAL:
		if not FileAccess.file_exists(path):
			print("FAIL: %s is not here (tools/omr.py fetch)" % path)
			failed += 1
			continue
		var row: Dictionary = await _audit(path)
		_say(row)
		var ok: bool = (row.get("counts", {}) as Dictionary).is_empty() and str(row.get("error", "")).is_empty()
		print("%s: official %s passes (%d parts, largest seat %s LDU)" % ["PASS" if ok else "FAIL",
			path.get_file(), int(row.get("parts", 0)), str((row.get("seat_stats", {}) as Dictionary).get("max", "?"))])
		if not ok:
			failed += 1
	print("roof_audit selftest: %s (%d failed)" % ["PASS" if failed == 0 else "FAIL", failed])
	return 0 if failed == 0 else 1


func _say(row: Dictionary) -> void:
	var faults: Array = row.get("faults", [])
	print("  %s: %d parts, %d unshaped, %d pieces, %s, %d faults %s (%.1f s)" % [str(row.get("file")),
		int(row.get("parts", 0)), int(row.get("unshaped", 0)), int(row.get("pieces", 0)),
		"stands" if bool((row.get("tested", {}) as Dictionary).get("stands", false)) else "DOES NOT STAND",
		faults.size(), JSON.stringify(row.get("counts", {})), float(row.get("seconds", 0.0))])
	for fault: Dictionary in faults.slice(0, 12):
		print("    %s: %s" % [fault["kind"], fault["said"]])


# -- one file ------------------------------------------------------------------


func _audit(path: String) -> Dictionary:
	var began: int = Time.get_ticks_msec()
	var row: Dictionary = {"file": path.get_file()}
	var opened: Dictionary = _store.open_text(FileAccess.get_file_as_string(path), path.get_file())
	var bricks: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _library.mesh_for(brick.part_id) != null:
			bricks.append(brick)
	row["parts"] = bricks.size()
	row["missing"] = int(opened.get("missing", 0))
	if bricks.is_empty():
		row["error"] = str(opened.get("error", "nothing placed"))
		return row
	var index_of: Dictionary = {}     ## brick id -> index
	var items: Array = []
	var unshaped: Dictionary = {}
	for i: int in bricks.size():
		var brick: BrickWorld.Brick = bricks[i]
		index_of[brick.id] = i
		var shape: Exact.Shape = Exact.shape_for(_library, brick.part_id)
		if shape == null or not shape.has_pieces():
			items.append(null)
			unshaped[i] = true
		else:
			items.append(Exact.Item.new(shape, brick.transform))
	row["unshaped"] = unshaped.size()
	var faults: Array = []
	var held := Union.new(items.size())
	## Every join, as a list of the parts each part is joined to: what holds a
	## roof's half, and where along it (unrested).
	var links: Dictionary = {}    ## index -> {index: true}
	var seats: Array = []

	# BrickNet's connections, each measured.
	var flawed: Dictionary = {}   ## index -> [fault...] said of its seats
	## Parts whose holes BrickNet puts on some stud, seated or not.
	var on_studs: Dictionary = {}
	for edge: Array in Exact.connections(items):
		var a: int = edge[0]
		var b: int = edge[2]
		var ia: Exact.Item = items[a]
		var ib: Exact.Item = items[b]
		var ka: int = ia.shape.kind[int(edge[1])]
		var kb: int = ib.shape.kind[int(edge[3])]
		var ca: Array = ia.connector(int(edge[1]))
		var cb: Array = ib.connector(int(edge[3]))
		if ka == Exact.STUD or kb == Exact.STUD:
			var stud_i: int = a if ka == Exact.STUD else b
			var hole_i: int = b if ka == Exact.STUD else a
			var stud: Array = ca if ka == Exact.STUD else cb
			var hole: Array = cb if ka == Exact.STUD else ca
			var seat: Dictionary = _seat(stud, hole)
			# A third part between the stud's foot and the hole's mouth: the
			# hole is on that part, not on this stud, however near BrickNet's
			# reach puts them. A skier's boots stand 3 LDU over the plate's
			# studs on the skis between them (qT7YMGiaAy), and the boots' holes
			# were read as hovering 3 LDU on the plate.
			if float(seat["along"]) > SEAT and _between(items, hole_i, stud_i, stud[1], hole[1]):
				continue
			seats.append(absf(float(seat["along"])))
			on_studs[hole_i] = true
			if _seated(seat):
				_join(held, links, a, b)
			else:
				if not flawed.has(hole_i):
					flawed[hole_i] = []
				(flawed[hole_i] as Array).append([stud_i, seat])
		else:
			# A hinge, an axle, a ball, a fixed joint: BrickNet's own reach, as
			# its labels sit (a shutter's hinge is labelled 2 LDU off its
			# window's in the official sets).
			_join(held, links, a, b)

	# A tube standing between studs grips them by its outside, as a 2 x 2
	# brick's tube grips the four studs under it (ExactCheck._gripped_tube,
	# which the app's check holds in the hand). BrickNet mates a stud only with
	# a tube's own middle, so a plant's leaves (4727) on a 2 x 2 round brick,
	# whose middle is an axle hole, and a 4 x 4 dish (3960) on one were read
	# as held by nothing (Kestrel Relay Outpost, Redbrick Halt, Red Band
	# Streamline Diner): each is held by its one tube round the four studs.
	var tubed: Dictionary = {}
	for i: int in items.size():
		var item: Exact.Item = items[i]
		if item == null:
			continue
		for k: int in item.shape.kind.size():
			if item.shape.kind[k] == Exact.HOLE and item.shape.sub[k] == Exact.S_TUBE:
				tubed[i] = true
				break
	if not tubed.is_empty():
		for pair: Vector2i in Exact.candidates(items, -Exact.TAU, func(j: int, i: int) -> bool:
				return tubed.has(i) or tubed.has(j)):
			for way: Array in [[pair.x, pair.y], [pair.y, pair.x]]:
				if tubed.has(way[1]) and held.find(way[0]) != held.find(way[1]) \
						and not ExactCheck._gripped_tube(items[way[0]], items[way[1]]).is_empty():
					_join(held, links, way[0], way[1])

	# The app's own joints: a pin, an axle, a clip on a bar, a hinge, a ball,
	# glue, a pane in its frame.
	var model: Assistant.Model = _assistant._model_from_world()
	var placement_brick: Dictionary = {}   ## placement index -> item index
	for p: int in model.placements.size():
		var id: int = model.placements[p].id
		if index_of.has(id):
			placement_brick[p] = index_of[id]
	var entries: Array = _assistant._mating_entries(model)
	var joined: Dictionary = Joints.both_ways(entries)
	Joints.merge(joined, Joints.balls(entries))
	var placed_at: Dictionary = {}
	for entry: Array in entries:
		placed_at[int(entry[0])] = entry[1]
	_assistant._nest_joins(model, placed_at, joined)
	var with_paths: Array = entries.map(func(entry: Array) -> Array:
		var placement: Assistant.Placement = model.placements[int(entry[0])]
		return entry + [Assemblies.path_from(placement.group, placement.unit)])
	var app_joints: Dictionary = {}   ## "a,b" -> true, item indices
	for found: Dictionary in [joined, Joints.rounds(entries), Joints.held_otherwise(with_paths, _library)]:
		for p: Variant in found:
			for q: Variant in found[p]:
				if placement_brick.has(int(p)) and placement_brick.has(int(q)):
					var a: int = placement_brick[int(p)]
					var b: int = placement_brick[int(q)]
					_join(held, links, a, b)
					app_joints["%d,%d" % [mini(a, b), maxi(a, b)]] = true

	# A part with no exact shape, and a figure's parts (a figure's hips, arms
	# and hands join by pegs BrickNet does not label): held by whatever they
	# touch (lenient).
	var roofs: Dictionary = {}    ## slopes and parts turned off the grid, not a figure's
	for i: int in items.size():
		var figure: bool = _is_figure(bricks[i].part_id)
		if unshaped.has(i) or figure:
			for other: int in _touching(bricks[i].id, index_of):
				_join(held, links, i, other)
		elif _is_slope(bricks[i].part_id) or not Exact.square((items[i] as Exact.Item).at.basis):
			roofs[i] = true

	# Seats a part on no stud misses by more than BrickNet's reach: a hole over
	# a stud, up to NEAR_ALONG off along its line, nothing between them.
	printerr("  [%s] near misses" % path.get_file())
	_near_misses(items, flawed, on_studs)
	## Holes over a stud whose tip does not reach them, by part: what a
	## floating part is said to hover over, and nothing more.
	var open_over: Dictionary = _open_seats(flawed)
	_press_home(items, flawed, held, links, app_joints)
	printerr("  [%s] pieces" % path.get_file())

	# Floating: a piece with no part on the ground.
	var ground: float = INF
	for i: int in items.size():
		ground = minf(ground, _low(items, bricks, i))
	var grounded: Dictionary = {}
	for i: int in items.size():
		if _low(items, bricks, i) <= ground + ON_GROUND:
			grounded[held.find(i)] = true
	var pieces: Dictionary = {}
	for i: int in items.size():
		var r: int = held.find(i)
		if not pieces.has(r):
			pieces[r] = []
		(pieces[r] as Array).append(i)
	row["pieces"] = pieces.size()
	var floating: Dictionary = {}
	var exact: ExactCheck = null
	for r: int in pieces:
		if grounded.has(r):
			continue
		var members: Array = pieces[r]
		# A build of two parts or more parked by its own foot on another, its
		# weight over what it stands on, is a build of its own, as Tested
		# judges it (ExactCheck.rests_on): a car on its baseplate. One part
		# alone left resting is not.
		if members.size() >= 2:
			if exact == null:
				exact = _exact_of(items, bricks, ground)
			if not exact.rests_on(members).is_empty() and exact.rests(members):
				continue
		for i: int in members:
			floating[i] = true
		faults.append(_floating(members, bricks, items, flawed, open_over, index_of))

	# Seats said wherever they are, held or not: a hovering slope beside a
	# seated one still does not sit.
	for i: int in flawed:
		# A miss beyond BrickNet's reach is a fault of a roof part or a part
		# that floats; elsewhere a hole over a lower stud is a part held some
		# other way (on its side, from above) and says nothing.
		if not on_studs.has(i) and not roofs.has(i) and not floating.has(i):
			continue
		var worst: Array = []
		for one: Array in flawed[i]:
			var seat: Dictionary = one[1]
			if worst.is_empty() or _badness(seat) > _badness(worst[1]):
				worst = one
		var seat: Dictionary = worst[1]
		var kind: String = _seat_kind(seat)
		var measure: float = float(seat["along"]) if kind != "not flat" else float(seat["degrees"])
		faults.append(_fault(kind, i, int(worst[0]), bricks, absf(measure),
			"%s %s on %s%s" % [_name(bricks, i), _seat_said(seat), _name(bricks, int(worst[0])),
				" (held by nothing else: floating)" if floating.has(i) else ""]))

	# Collisions past what a joint does.
	printerr("  [%s] collisions" % path.get_file())
	for found: Dictionary in Exact.clashes(items):
		var a: int = found["a"]
		var b: int = found["b"]
		var depth: float = found["depth"]
		# Past the lattice's cell, as the brief's builder judges: an LDraw
		# file's parts meet to the LDU, and BrickNet's TAU of 1 calls the
		# official sets' flexed and rounded drawings collisions.
		if depth <= COLLIDE:
			continue
		if _is_figure(bricks[a].part_id) or _is_figure(bricks[b].part_id):
			continue
		if app_joints.has("%d,%d" % [a, b]) and depth <= JOINT_DEPTH:
			continue
		if _jointed(items[a], items[b]) and depth <= JOINT_DEPTH:
			continue
		faults.append(_fault("collision", b, a, bricks, depth,
			"%s runs %s LDU into %s" % [_name(bricks, b), _n(depth), _name(bricks, a)]))
	for found: Array in Exact.sunk_pairs(items):
		var stud_i: int = found[0]
		var hole_i: int = found[1]
		if _is_figure(bricks[stud_i].part_id) or _is_figure(bricks[hole_i].part_id):
			continue
		faults.append(_fault("sunk", hole_i, stud_i, bricks, float(found[2]),
			"%s is sunk %s LDU down %s's stud" % [_name(bricks, hole_i), _n(float(found[2])),
				_name(bricks, stud_i)]))

	# Roofs: hinges joined, ridges met.
	printerr("  [%s] roofs" % path.get_file())
	faults.append_array(_hinges(items, bricks, roofs, index_of))
	var ridges: Array = []
	var halves: Dictionary = _halves(items, bricks, held)
	faults.append_array(_ridges(items, bricks, held, ridges, halves))
	faults.append_array(_unrested(items, bricks, links, halves))
	row["roof"] = {"slopes_and_turned": roofs.size(), "ridges": ridges}

	# Stands: the app's own Tested, the finished model as one step.
	printerr("  [%s] tested" % path.get_file())
	row["tested"] = await _tested(bricks)
	if not bool((row["tested"] as Dictionary).get("stands", true)):
		faults.append({"kind": "does not stand", "part": "", "name": "", "id": -1, "at": [],
			"other": "", "other_name": "", "measure": 0.0,
			"said": "Tested: %s" % str((row["tested"] as Dictionary).get("stands_why", ""))})

	# One fault per part and kind: the worst.
	faults = _worst_each(faults)
	faults.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return _rank(x) < _rank(y) if _rank(x) != _rank(y) else float(x["measure"]) > float(y["measure"]))
	row["faults"] = faults
	var counts: Dictionary = {}
	for fault: Dictionary in faults:
		counts[fault["kind"]] = int(counts.get(fault["kind"], 0)) + 1
	row["counts"] = counts
	seats.sort()
	row["seat_stats"] = {"seats": seats.size(), "max": snappedf(seats[-1], 0.01) if not seats.is_empty() else 0.0,
		"over_seat": seats.filter(func(s: float) -> bool: return s > SEAT).size()}
	row["seconds"] = float(Time.get_ticks_msec() - began) / 1000.0
	return row


## A stud and the hole on it, measured: along (+ hovering, - sunk), across,
## and the angle between their ways; the stud's way, which a hole goes down.
static func _seat(stud: Array, hole: Array) -> Dictionary:
	var way: Vector3 = stud[2]
	var gap: Vector3 = (hole[1] as Vector3) - (stud[1] as Vector3)
	var along: float = gap.dot(way)
	var across: float = (gap - way * along).length()
	var dot: float = clampf(way.dot(hole[2]), -1.0, 1.0)
	return {"along": along, "across": across, "dot": dot, "degrees": rad_to_deg(acos(dot)), "way": way}


static func _join(held: Union, links: Dictionary, a: int, b: int) -> void:
	held.join(a, b)
	for pair: Array in [[a, b], [b, a]]:
		if not links.has(pair[0]):
			links[pair[0]] = {}
		(links[pair[0]] as Dictionary)[pair[1]] = true


## The seats of [param flawed] whose stud's tip stops short of the hole by
## more than [constant SEAT]: taken out of it and given back by part. Such a
## hole is open over the stud, not on it. An inverted slope hung from the
## plate over it has its one hole over the brick a plate below (the fox's
## chin, the dragon's 13547s: "hovers 8 LDU"), and a slope over a step has its
## front hole over the lower course: neither stands on those studs nor says
## it does. A part held by nothing else is floating, and said so.
static func _open_seats(flawed: Dictionary) -> Dictionary:
	var open: Dictionary = {}
	for i: int in flawed.keys():
		var kept: Array = []
		for one: Array in flawed[i]:
			if float((one[1] as Dictionary)["along"]) > STUD_TALL + SEAT:
				if not open.has(i):
					open[i] = []
				(open[i] as Array).append(one)
			else:
				kept.append(one)
		if kept.is_empty():
			flawed.erase(i)
		else:
			flawed[i] = kept
	return open


## Parts the file sets a lattice cell over their studs because, pressed home,
## a part of them would reach into another by no more than the audit forgives
## anywhere ([constant COLLIDE]): seated, as a hand presses them. The app
## places on a 2 LDU lattice. A thick C-clip reaches 1.45 LDU under its
## plate's bottom (11476, 63868, 60470b, 61252: their shapes go to -9.45 under
## a plate 8 deep), so one on a plate whose top runs under the clip is set a
## cell high (the castle's 11476); and a clip round another part's bar or
## handle, the canopy's (Dock Loader Mech), the windscreen's (Survey Ship),
## the fish's (the lakeside campsite), holds its plate where the bar is, a
## cell over the studs. Each was read as hovering 2 LDU over studs that hold
## it. Only when every seat of the part is lifted alike, flat and on its
## studs' middles, by at most [constant LIFT], and something is in the way at
## the seat: a part a cell over its studs with nothing in its way hovers (the
## castle's 63868, whose end clip holds nothing and stands past the plate).
func _press_home(items: Array, flawed: Dictionary, held: Union, links: Dictionary,
		_app_joints: Dictionary) -> void:
	for i: int in flawed.keys():
		var lift: float = -1.0
		var way := Vector3.ZERO
		var alike: bool = true
		for one: Array in flawed[i]:
			var seat: Dictionary = one[1]
			var along: float = float(seat["along"])
			if float(seat["dot"]) < FLAT or float(seat["across"]) > SEAT or along <= SEAT \
					or along > LIFT + 0.01 or (lift >= 0.0 and absf(along - lift) > 0.1):
				alike = false
				break
			if lift < 0.0:
				lift = along
				way = seat["way"]
		if not alike or items[i] == null:
			continue
		var item: Exact.Item = items[i]
		var home := Exact.Item.new(item.shape, Transform3D(item.at.basis, item.at.origin - way * lift))
		var deepest: float = 0.0
		for j: int in items.size():
			var other: Exact.Item = items[j]
			if j == i or other == null or _box_gap(home, other) > 0.0:
				continue
			deepest = maxf(deepest, float(Exact.clash(home, other).get("depth", 0.0)))
		if deepest <= 0.25 or deepest > COLLIDE:
			continue
		for one: Array in flawed[i]:
			_join(held, links, i, int(one[0]))
		flawed.erase(i)


static func _seated(seat: Dictionary) -> bool:
	return absf(float(seat["along"])) <= SEAT and float(seat["across"]) <= SEAT and float(seat["dot"]) >= FLAT


static func _seat_kind(seat: Dictionary) -> String:
	if float(seat["dot"]) < FLAT:
		return "not flat"
	if float(seat["along"]) > SEAT:
		return "hover"
	if float(seat["along"]) < -SEAT:
		return "sunk"
	return "off stud"


static func _seat_said(seat: Dictionary) -> String:
	match _seat_kind(seat):
		"not flat":
			return "lies %s degrees off the studs it is on" % _n(float(seat["degrees"]))
		"hover":
			return "hovers %s LDU over the studs it is on" % _n(float(seat["along"]))
		"sunk":
			return "is sunk %s LDU onto the studs it is on" % _n(-float(seat["along"]))
	return "stands %s LDU off the middle of its studs" % _n(float(seat["across"]))


static func _badness(seat: Dictionary) -> float:
	return absf(float(seat["along"])) + float(seat["across"]) + float(seat["degrees"])


## For each part with a hole or tube that takes a stud on its face, the
## nearest stud of another part along that hole's line, within NEAR_ALONG and
## NEAR_ACROSS, pointing nearly the same way, and further off than BrickNet
## joins (POS_THR): a slope hovering 4 LDU over its studs.
func _near_misses(items: Array, flawed: Dictionary, on_studs: Dictionary) -> void:
	var holes: Dictionary = {}   ## item -> [connector entries]
	for i: int in items.size():
		var item: Exact.Item = items[i]
		if item == null or on_studs.has(i):
			continue
		for one: Array in item.world():
			if Exact.takes_on_top(item.shape, int(one[0])):
				if not holes.has(i):
					holes[i] = []
				(holes[i] as Array).append(one)
	if holes.is_empty():
		return
	var only := PackedInt32Array()
	for i: int in items.size():
		if items[i] != null:
			only.append(i)
	for pair: Vector2i in Exact.candidates(items, -NEAR_ALONG, Callable(), only):
		for way: Array in [[pair.x, pair.y], [pair.y, pair.x]]:
			var h: int = way[0]
			var s: int = way[1]
			if not holes.has(h):
				continue
			var stud_item: Exact.Item = items[s]
			for hole: Array in holes[h]:
				var at: Vector3 = hole[1]
				var reach := Vector3.ONE * (NEAR_ALONG + 1.0)
				for k: int in Exact.studs_in(stud_item, at - reach, at + reach):
					var stud: Array = stud_item.connector(k)
					var seat: Dictionary = _seat(stud, hole)
					if float(seat["dot"]) < Exact.AXIS_THR or float(seat["across"]) > NEAR_ACROSS:
						continue
					if absf(float(seat["along"])) > NEAR_ALONG:
						continue
					# Already measured by BrickNet's own pairing.
					if (at - (stud[1] as Vector3)).length() <= Exact.POS_THR:
						continue
					# Nothing between: a part over a plate over the stud is on
					# the plate, not hovering over the stud.
					if float(seat["along"]) > 0.0 and _between(items, h, s, stud[1], at):
						continue
					if not flawed.has(h):
						flawed[h] = []
					(flawed[h] as Array).append([s, seat])


## Whether another part's shape stands between stud [param s]'s foot and hole
## [param h]'s mouth: asked at the stud's tip and halfway.
static func _between(items: Array, h: int, s: int, foot: Vector3, mouth: Vector3) -> bool:
	for t: float in [0.35, 0.5, 0.75]:
		var point: Vector3 = foot.lerp(mouth, t)
		for i: int in items.size():
			if i == h or i == s:
				continue
			var item: Exact.Item = items[i]
			if item == null or point.x < item.lo.x or point.x > item.hi.x or point.y < item.lo.y \
					or point.y > item.hi.y or point.z < item.lo.z or point.z > item.hi.z:
				continue
			if Exact.in_shape(item.shape, item.at.affine_inverse() * point):
				return true
	return false


## A floating piece said: its parts, and what its lowest part rests on.
func _floating(members: Array, bricks: Array, items: Array, flawed: Dictionary,
		open_over: Dictionary, index_of: Dictionary) -> Dictionary:
	var lowest: int = members[0]
	for i: int in members:
		if _low(items, bricks, i) < _low(items, bricks, lowest):
			lowest = i
	var touching: Array = _touching(bricks[lowest].id, index_of).filter(func(o: int) -> bool:
		return not members.has(o))
	var why: String = "in the air, touching nothing" if touching.is_empty() \
		else "resting only by touching %s" % _name(bricks, int(touching[0]))
	var said_seat: Array = (flawed[lowest] as Array)[0] if flawed.has(lowest) \
		else (open_over[lowest] as Array)[0] if open_over.has(lowest) else []
	if not said_seat.is_empty():
		why = "%s %s" % [_seat_said(said_seat[1]), _name(bricks, int(said_seat[0]))]
	var names: Dictionary = {}
	for i: int in members:
		var n: String = bricks[i].part_id
		names[n] = int(names.get(n, 0)) + 1
	var listed: PackedStringArray = PackedStringArray()
	for n: String in names:
		listed.append("%s x%d" % [n, names[n]] if int(names[n]) > 1 else n)
	var fault: Dictionary = _fault("floating", lowest, touching[0] if not touching.is_empty() else -1,
		bricks, float(members.size()), "%d part%s held by nothing (%s): %s, %s" % [members.size(),
			"" if members.size() == 1 else "s", ", ".join(listed.slice(0, 6)), _name(bricks, lowest), why])
	fault["members"] = members.map(func(i: int) -> int: return bricks[i].id)
	return fault


## Every hinge part whose hinge meets no other half: BrickNet's hinge labels,
## each of a part's hinge connectors asked against every part near it.
func _hinges(items: Array, bricks: Array, roofs: Dictionary, index_of: Dictionary) -> Array:
	var out: Array = []
	var only := PackedInt32Array()
	var hinged: Dictionary = {}
	for i: int in items.size():
		var item: Exact.Item = items[i]
		if item != null and item.shape.kind.has(Exact.HINGE):
			only.append(i)
			hinged[i] = false
	if hinged.is_empty():
		return out
	for pair: Vector2i in Exact.candidates(items, -Exact.POS_THR, Callable(), only):
		if not Exact.hinge_between(items[pair.x], items[pair.y]).is_empty():
			hinged[pair.x] = true
			hinged[pair.y] = true
	for i: int in hinged:
		if hinged[i]:
			continue
		# A roof's hinge: turned itself, or touching a part turned off the grid.
		# A window's pane or a door is a hinge part too, and its frame holds it
		# (the app's nest joins).
		var roof: bool = not Exact.square((items[i] as Exact.Item).at.basis)
		for other: int in _touching(bricks[i].id, index_of):
			if roofs.has(other) and not Exact.square((items[other] as Exact.Item).at.basis):
				roof = true
		if roof:
			out.append(_fault("unjoined hinge", i, -1, bricks, 0.0,
				"%s's hinge has no other half on it" % _name(bricks, i)))
	return out


## Roof halves: parts turned off the grid (not figures' parts), in groups of
## one turn joined to each other, each group's up its parts' up. Two groups
## whose ups lean opposite ways and come within RIDGE_NEAR of each other are a
## ridge: their nearest parts must meet, neither apart by more than RIDGE_GAP
## nor through each other, unless a part held to both covers it.
func _ridges(items: Array, bricks: Array, held: Union, measured: Array, halves: Dictionary) -> Array:
	var out: Array = []
	var turned: Dictionary = halves["ups"]
	var groups: Dictionary = halves["groups"]
	if turned.size() < 2:
		return out
	var keys: Array = groups.keys()
	var said: Dictionary = {}
	var facing: Array = []    ## [key, key, nearest pair]
	var least: Dictionary = {}    ## key -> the nearest any half facing it comes
	for x: int in keys.size():
		for y: int in range(x + 1, keys.size()):
			var one: Array = _tops(items, groups[keys[x]])
			var other: Array = _tops(items, groups[keys[y]])
			var up_a: Vector3 = turned[one[0]]
			var up_b: Vector3 = turned[other[0]]
			var flat_a := Vector2(up_a.x, up_a.z).normalized()
			var flat_b := Vector2(up_b.x, up_b.z).normalized()
			# Leaning opposite ways, about parallel ridge lines, each on the
			# side it leans to: a ridge, not a valley or two roofs back to back.
			if flat_a.dot(flat_b) > -0.95:
				continue
			var from_a: Vector3 = _middle(items, other) - _middle(items, one)
			if Vector2(from_a.x, from_a.z).dot(flat_a) > 0.0:
				continue
			var nearest: Array = _nearest_pair(items, one, other)
			if nearest.is_empty():
				continue
			var gap: float = nearest[2]
			if gap > RIDGE_NEAR:
				continue
			facing.append([keys[x], keys[y], nearest])
			for key: String in [keys[x], keys[y]]:
				least[key] = minf(float(least.get(key, INF)), gap)
	for pair: Array in facing:
		var nearest: Array = pair[2]
		var gap: float = nearest[2]
		# A ridge is two halves each the other's nearest facing half: a
		# gambrel's steep lower half faces the upper half across the ridge
		# too, which meets its own other half first (its break is below).
		if gap > float(least[pair[0]]) + 0.001 or gap > float(least[pair[1]]) + 0.001:
			continue
		# A roof's two halves: what unrested asks of (a wing, a hatch or a
		# solar panel on one hinge is meant to stand out in the air).
		(halves["paired"] as Dictionary)[pair[0]] = true
		(halves["paired"] as Dictionary)[pair[1]] = true
		var a: int = nearest[0]
		var b: int = nearest[1]
		var key: String = "%d,%d" % [mini(a, b), maxi(a, b)]
		if said.has(key):
			continue
		said[key] = true
		var clash: Dictionary = Exact.clash(items[a], items[b])
		measured.append([snappedf(gap, 0.1), bricks[a].id, bricks[b].id,
			snappedf(float(clash.get("depth", 0.0)), 0.1), _capped(items, a, b, held)])
		if not clash.is_empty():
			out.append(_fault("ridge overlap", b, a, bricks, float(clash["depth"]),
				"roof halves run %s LDU into each other at the ridge: %s and %s" % [
					_n(float(clash["depth"])), _name(bricks, a), _name(bricks, b)]))
		elif gap > RIDGE_GAP and not _capped(items, a, b, held):
			out.append(_fault("ridge gap", b, a, bricks, gap,
				"roof halves stand %s LDU apart at the ridge: %s and %s, nothing over the gap" % [
					_n(gap), _name(bricks, a), _name(bricks, b)]))
	out.append_array(_breaks(items, bricks, measured, halves))
	return out


## A gambrel's breaks: a half no ridge pairs, leaning the same way as a paired
## half above it and steeper, whose top comes within RIDGE_NEAR of it, is that
## roof's lower half. It is a roof's half too (unrested asks of it), and it must
## meet the half above at the break as a ridge's halves meet: neither apart by
## more than RIDGE_GAP nor through each other.
func _breaks(items: Array, bricks: Array, measured: Array, halves: Dictionary) -> Array:
	var out: Array = []
	var turned: Dictionary = halves["ups"]
	var groups: Dictionary = halves["groups"]
	var paired: Dictionary = halves["paired"]
	for key: String in groups:
		if paired.has(key):
			continue
		var tops: Array = _tops(items, groups[key])
		var up: Vector3 = turned[tops[0]]
		var flat := Vector2(up.x, up.z).normalized()
		var best: Array = []
		for other: String in groups:
			if not paired.has(other) or other == key:
				continue
			var members: Array = groups[other]
			var above: Vector3 = turned[members[0]]
			if Vector2(above.x, above.z).normalized().dot(flat) < 0.95 or above.y <= up.y:
				continue
			if _middle(items, members).y <= _middle(items, groups[key]).y:
				continue
			var nearest: Array = _nearest_pair(items, tops, members)
			if not nearest.is_empty() and float(nearest[2]) <= RIDGE_NEAR \
					and (best.is_empty() or float(nearest[2]) < float(best[2])):
				best = nearest
		if best.is_empty():
			continue
		paired[key] = true
		var a: int = best[0]
		var b: int = best[1]
		var gap: float = best[2]
		var clash: Dictionary = Exact.clash(items[a], items[b])
		measured.append([snappedf(gap, 0.1), bricks[a].id, bricks[b].id,
			snappedf(float(clash.get("depth", 0.0)), 0.1), false])
		if not clash.is_empty():
			out.append(_fault("ridge overlap", b, a, bricks, float(clash["depth"]),
				"a gambrel's halves run %s LDU into each other at its break: %s and %s" % [
					_n(float(clash["depth"])), _name(bricks, a), _name(bricks, b)]))
		elif gap > RIDGE_GAP:
			out.append(_fault("ridge gap", b, a, bricks, gap,
				"a gambrel's halves stand %s LDU apart at its break: %s and %s" % [
					_n(gap), _name(bricks, a), _name(bricks, b)]))
	return out


## Roof halves: roofing parts turned off the grid, leaning (up off vertical
## and not on its side), in groups of one lean (to 3 degrees) joined into one
## piece: {"ups": {item: its up}, "groups": {key: [members]}}.
func _halves(items: Array, bricks: Array, held: Union) -> Dictionary:
	var turned: Dictionary = {}
	for i: int in items.size():
		var item: Exact.Item = items[i]
		if item == null or Exact.square(item.at.basis) or not _is_roofing(bricks[i].part_id):
			continue
		var up: Vector3 = item.at.basis.y.normalized()
		if up.y < 0.2 or up.y > 0.985:
			continue
		turned[i] = up
	var groups: Dictionary = {}
	for i: int in turned:
		var up: Vector3 = turned[i]
		var key: String = "%d|%d|%d|%d" % [held.find(i), roundi(up.x * 20.0), roundi(up.y * 20.0),
			roundi(up.z * 20.0)]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(i)
	return {"ups": turned, "groups": groups, "paired": {}}


## Roof halves held only along one line, with nothing under their far half:
## a panel hung on its eave hinges whose top end rests on nothing swings when
## it is pressed, which is the owner's "the roofs don't sit flat on the sets".
## A half is a panel (thin square to its lean, [constant PANEL_THICK] at most,
## and two studs or more up its slope), and its joint line is where its joins
## to parts outside it are, measured up the slope. Its far half is from
## halfway between that line and its further edge on: joined there too (a
## ridge's clip or hinge joining it to the other half, studs into a gable) it
## is held; else that half must come within [constant REST] of something
## outside it that reaches there (the other half met at the ridge, a gable cut
## to the pitch, a ridge beam).
func _unrested(items: Array, bricks: Array, links: Dictionary, halves: Dictionary) -> Array:
	var out: Array = []
	var ups: Dictionary = halves["ups"]
	var groups: Dictionary = halves["groups"]
	for key: String in groups:
		if not (halves["paired"] as Dictionary).has(key):
			continue
		var members: Array = groups[key]
		var mine: Dictionary = {}
		for i: int in members:
			mine[i] = true
		var up: Vector3 = ups[members[0]]
		var slope: Vector3 = (Vector3.UP - up * up.y).normalized()
		# How far up the slope, and how thick, by the parts' corners.
		var low: float = INF
		var high: float = -INF
		var under: float = INF
		var over: float = -INF
		var at: Dictionary = {}    ## member -> [lowest, highest] up the slope
		for i: int in members:
			var item: Exact.Item = items[i]
			var span := Vector2(INF, -INF)
			for corner: Vector3 in _corners(item):
				var s: float = corner.dot(slope)
				span = Vector2(minf(span.x, s), maxf(span.y, s))
				under = minf(under, corner.dot(up))
				over = maxf(over, corner.dot(up))
			at[i] = span
			low = minf(low, span.x)
			high = maxf(high, span.y)
		if over - under > PANEL_THICK or high - low < 2.0 * 20.0 - 0.5:
			continue
		# Where it is joined to what is not it: its joint line, the middle of
		# those joins up the slope.
		var joined: Array = []
		for i: int in members:
			for j: Variant in links.get(i, {}):
				if not mine.has(int(j)):
					var span: Vector2 = at[i]
					joined.append((span.x + span.y) * 0.5)
					break
		if joined.is_empty():
			continue    # joined to nothing outside it: floating, said there
		var line: float = 0.0
		for s: float in joined:
			line += s
		line /= float(joined.size())
		# Its far half: from halfway between that line and its further edge (an
		# eave's overhang is the short side of its hinges).
		var near_end: bool = high - line >= line - low
		var middle: float = (line + high) * 0.5 if near_end else (line + low) * 0.5
		# Joined in its far half too (a ridge's clip, studs into a gable): held.
		if joined.any(func(s: float) -> bool: return (s > middle) if near_end else (s < middle)):
			continue
		# The half away from its joint line must rest on something.
		var far: Array = members.filter(func(i: int) -> bool:
			var span: Vector2 = at[i]
			return (span.y > middle) if near_end else (span.x < middle))
		# What it rests on must reach the far half itself: a tile running the
		# panel's whole length lies on the eave's hinge bases too.
		var rests: bool = false
		for i: int in far:
			var item: Exact.Item = items[i]
			for j: int in items.size():
				var other: Exact.Item = items[j]
				if other == null or mine.has(j) or _box_gap(item, other) > REST:
					continue
				var reach := Vector2(INF, -INF)
				for corner: Vector3 in _corners(other):
					reach = Vector2(minf(reach.x, corner.dot(slope)), maxf(reach.y, corner.dot(slope)))
				if (reach.y <= middle) if near_end else (reach.x >= middle):
					continue
				if minf(_gap(item, other), _gap(other, item)) <= REST:
					rests = true
					break
			if rests:
				break
		if rests:
			continue
		# Said at its far edge's part.
		var top: int = far[0]
		for i: int in far:
			var further: bool = ((at[i] as Vector2).y > (at[top] as Vector2).y) if near_end \
				else ((at[i] as Vector2).x < (at[top] as Vector2).x)
			if further:
				top = i
		var pitch: float = rad_to_deg(acos(clampf(up.y, -1.0, 1.0)))
		out.append(_fault("unrested", top, -1, bricks, high - low,
			"a roof's half leaning %s degrees, %s studs up its slope, is held only along its %s and its %s half rests on nothing (nothing within %s LDU of it): %s. Cut the gable under it to the pitch, or meet or join the other half at the ridge" % [
				_n(pitch), _n((high - low) / 20.0), "eave" if near_end else "top", "upper" if near_end else "lower",
				_n(REST), _name(bricks, top)]))
	return out


## The corners of a part's shape where it stands.
static func _corners(item: Exact.Item) -> Array:
	var out: Array = []
	var lo: Vector3 = item.shape.lo
	var hi: Vector3 = item.shape.hi
	for x: float in [lo.x, hi.x]:
		for y: float in [lo.y, hi.y]:
			for z: float in [lo.z, hi.z]:
				out.append(item.at * Vector3(x, y, z))
	return out


## A roof half's parts at its top: within a plate and a half of its highest.
static func _tops(items: Array, members: Array) -> Array:
	var top: float = -INF
	for i: int in members:
		top = maxf(top, (items[i] as Exact.Item).high().y)
	return members.filter(func(i: int) -> bool: return (items[i] as Exact.Item).high().y >= top - 12.0)


static func _middle(items: Array, members: Array) -> Vector3:
	var sum := Vector3.ZERO
	for i: int in members:
		sum += (items[i] as Exact.Item).at.origin
	return sum / float(members.size())


## The nearest pair of parts of two groups and how far apart: [a, b, gap].
## Asked by their shapes of the few pairs whose boxes come nearest, within
## RIDGE_NEAR: a turned part's box stands past it, so the nearest boxes are
## not always the nearest parts, but they are among the nearest few.
func _nearest_pair(items: Array, one: Array, other: Array) -> Array:
	var near: Array = []
	for a: int in one:
		var ia: Exact.Item = items[a]
		for b: int in other:
			var by_box: float = _box_gap(ia, items[b])
			if by_box <= RIDGE_NEAR:
				near.append([by_box, a, b])
	near.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var best: Array = []
	for pair: Array in near.slice(0, 6):
		var a: int = pair[1]
		var b: int = pair[2]
		var gap: float = minf(_gap(items[a], items[b]), _gap(items[b], items[a]))
		if best.is_empty() or gap < float(best[2]):
			best = [a, b, gap]
	return best


static func _box_gap(a: Exact.Item, b: Exact.Item) -> float:
	var most: float = 0.0
	for k: int in 3:
		most = maxf(most, maxf(a.lo[k] - b.hi[k], b.lo[k] - a.hi[k]))
	return most


## How far [param a]'s nearest corner stands outside [param b]'s shape:
## each corner's distance to each of b's convex pieces is the most it stands
## past any of the piece's faces (exact where a face is nearest, a little
## short across an edge), and the least of those over every corner.
static func _gap(a: Exact.Item, b: Exact.Item) -> float:
	var best: float = INF
	var to_b: Transform3D = b.at.affine_inverse() * a.at
	for piece: Exact.Piece in a.shape.pieces:
		for v: Vector3 in piece.verts:
			var p: Vector3 = to_b * v
			for other: Exact.Piece in b.shape.pieces:
				var past: float = -INF
				for n: int in other.normals.size():
					var normal: Vector3 = other.normals[n]
					var d: float = normal.dot(p)
					past = maxf(past, maxf(d - other.spans[2 * n + 1], other.spans[2 * n] - d))
				best = minf(best, maxf(past, 0.0))
	return best


## Whether a part held to both [param a]'s piece and [param b]'s covers the
## gap between them: a ridge cap joined to both halves.
func _capped(items: Array, a: int, b: int, held: Union) -> bool:
	if held.find(a) != held.find(b):
		return false
	var ia: Exact.Item = items[a]
	var ib: Exact.Item = items[b]
	var lo: Vector3 = ia.lo.min(ib.lo)
	var hi: Vector3 = ia.hi.max(ib.hi)
	var middle: Vector3 = (ia.at.origin + ib.at.origin) * 0.5
	for i: int in items.size():
		var item: Exact.Item = items[i]
		if item == null or i == a or i == b or held.find(i) != held.find(a):
			continue
		if item.hi.y < middle.y or item.lo.x > hi.x or item.hi.x < lo.x or item.lo.z > hi.z or item.hi.z < lo.z:
			continue
		if _box_gap(item, ia) <= RIDGE_GAP and _box_gap(item, ib) <= RIDGE_GAP:
			return true
	return false


## Whether two parts are joined by a joint whose parts are meant to overlap:
## a hinge's halves, a pin or axle in its hole, a clip on its bar, a ball.
static func _jointed(a: Exact.Item, b: Exact.Item) -> bool:
	if a == null or b == null:
		return false
	if not Exact.hinge_between(a, b).is_empty():
		return true
	for edge: Array in Exact.connections([a, b]):
		var kind: int = a.shape.kind[int(edge[1])] if int(edge[0]) == 0 else b.shape.kind[int(edge[1])]
		if kind != Exact.STUD and kind != Exact.HOLE:
			return true
	return false


func _low(items: Array, bricks: Array, i: int) -> float:
	var item: Exact.Item = items[i]
	if item != null:
		return item.low().y
	var mesh: Lbm.PartMesh = _library.mesh_for(bricks[i].part_id)
	return mesh.lowest_at(bricks[i].transform) if mesh != null else 0.0


func _touching(brick_id: int, index_of: Dictionary) -> Array:
	var boxes: PackedInt32Array = _builder.lattice.boxes_of(brick_id)
	var grown := PackedInt32Array()
	grown.resize(boxes.size())
	for n: int in range(0, boxes.size(), 6):
		for k: int in 3:
			grown[n + k] = boxes[n + k] - 1
			grown[n + 3 + k] = boxes[n + 3 + k] + 1
	var out: Array = []
	for other: int in _builder.lattice.blockers_boxes(grown, brick_id):
		if index_of.has(other):
			out.append(index_of[other])
	return out


func _is_figure(part_id: String) -> bool:
	var info: PartLibrary.PartInfo = _library.parts.get(_library.resolve(part_id))
	return info != null and (info.category.contains("Minifig") or info.name.contains("Minifig"))


## What a roof's half is laid in: plates, tiles, slopes, bricks, wedges,
## panels and hinges; not a windmill's lattice sail or a pin.
func _is_roofing(part_id: String) -> bool:
	var info: PartLibrary.PartInfo = _library.parts.get(_library.resolve(part_id))
	if info == null:
		return false
	for kind: String in ["Plate", "Tile", "Slope", "Brick", "Wedge", "Panel", "Hinge", "Roof"]:
		if info.name.begins_with(kind) or info.category.begins_with(kind):
			return true
	return false


func _exact_of(items: Array, bricks: Array, ground: float) -> ExactCheck:
	var shapes: Dictionary = {}
	for i: int in items.size():
		if items[i] != null:
			shapes[bricks[i].part_id] = (items[i] as Exact.Item).shape
	var exact := ExactCheck.new(shapes, items.size())
	exact.ground = ground
	for i: int in items.size():
		exact.place(i, bricks[i].part_id, bricks[i].transform)
	return exact


func _is_slope(part_id: String) -> bool:
	var info: PartLibrary.PartInfo = _library.parts.get(_library.resolve(part_id))
	return info != null and (info.category.begins_with("Slope") or info.name.begins_with("Slope")
		or info.name.begins_with("Roof"))


func _tested(bricks: Array) -> Dictionary:
	var step := Instructions.Step.new()
	step.index = 1
	step.number = 1
	var ids := PackedInt64Array()
	for brick: BrickWorld.Brick in bricks:
		ids.append(brick.id)
		step.parts[brick.part_id] = int(step.parts.get(brick.part_id, 0)) + 1
	step.brick_ids = ids
	var steps: Array[Instructions.Step] = [step]
	var found: Dictionary = await Tested.check(_world, _builder.lattice, _library, steps, _store.scenery,
		Working.Job.new())
	var tests: Dictionary = found.get("tests", {})
	var stands: Dictionary = tests.get("stands", {})
	var whole: Dictionary = tests.get("whole", {})
	return {"stands": bool(stands.get("ok", true)), "stands_why": str(stands.get("why", "")),
		"whole": bool(whole.get("ok", true)), "whole_why": str(whole.get("why", ""))}


func _fault(kind: String, i: int, other: int, bricks: Array, measure: float, said: String) -> Dictionary:
	var brick: BrickWorld.Brick = bricks[i]
	var at: Vector3 = brick.transform.origin
	return {"kind": kind, "part": brick.part_id, "name": _name(bricks, i), "id": brick.id,
		"at": [snappedf(at.x, 0.1), snappedf(at.y, 0.1), snappedf(at.z, 0.1)],
		"other": bricks[other].part_id if other >= 0 else "", "other_id": bricks[other].id if other >= 0 else -1,
		"other_name": _name(bricks, other) if other >= 0 else "", "measure": snappedf(measure, 0.01),
		"said": said}


func _name(bricks: Array, i: int) -> String:
	var brick: BrickWorld.Brick = bricks[i]
	var info: PartLibrary.PartInfo = _library.parts.get(_library.resolve(brick.part_id))
	var at: Vector3 = brick.transform.origin
	return "%s %s at (%d, %d, %d)" % [brick.part_id, "(" + info.name.strip_edges() + ")" if info != null else "",
		roundi(at.x), roundi(at.y), roundi(at.z)]


static func _rank(fault: Dictionary) -> int:
	return ["floating", "ridge gap", "ridge overlap", "unjoined hinge", "unrested", "hinge apart", "hover",
		"sunk", "not flat", "off stud", "collision", "does not stand"].find(str(fault["kind"]))


static func _worst_each(faults: Array) -> Array:
	var best: Dictionary = {}
	for fault: Dictionary in faults:
		var key: String = "%s|%d" % [fault["kind"], int(fault["id"])]
		if not best.has(key) or float(fault["measure"]) > float((best[key] as Dictionary)["measure"]):
			best[key] = fault
	return best.values()


static func _n(value: float) -> String:
	return str(snappedf(value, 0.1))


## Parts joined into pieces.
class Union extends RefCounted:
	var root := PackedInt32Array()

	func _init(count: int) -> void:
		root.resize(count)
		for i: int in count:
			root[i] = i

	func find(i: int) -> int:
		while root[i] != i:
			root[i] = root[root[i]]
			i = root[i]
		return i

	func join(a: int, b: int) -> void:
		var x: int = find(a)
		var y: int = find(b)
		if x != y:
			root[maxi(x, y)] = mini(x, y)
