## Every mechanism the site and the docs show in Simulate turns its range,
## with nothing met that does not meet, and a part that does meet still
## stops it where it meets.
##
##   godot --headless --path . --script src/dev/showcase_turns_probe.gd
##
## orrery (2026-12-07): from 1dcbd8f70, when Simulate began finding where a
## motion stops, it stopped the orrery /compare plays at 6.1° of its crank,
## Venus's arm "meeting" Mercury's ring. They are 22 LDU apart as built and
## as turned. The sweep moved a gear ring quarter (24121) as a round part,
## with its box's middle and never turned: a quarter's box is as wide as
## deep, but the part is round about its ring's middle, not its box's, so it
## swung 38 LDU out past its ring. Turned as placed, the ring came round to
## the 12 inside it, which meshes one quarter as built and each of the
## others in turn, and stopped at 36.7°, its next quarter's teeth "meeting"
## the 12's. Here:
##   - every Simulate model on the site or in the docs (SHOWN), read as the
##     app reads it, driven as the page drives it, swept as Simulate sweeps
##     it over its whole cycle on and a turn back: nothing meets;
##   - a gear ring quarter is not round about its box's middle and is tested
##     as placed; a 24, an axle and a bush still are (Exact.round_about);
##   - every quarter of the orrery's Mercury ring meshes the 12 inside it as
##     it comes round (Mechanism.meshes_coming_round), and a gear beside the
##     ring, off its pitch circle, does not;
##   - a real meeting still stops it: a 1 x 1 brick stood in Venus's arm's
##     way, 30° ahead of it, is met by the arm where the parts as placed
##     first overlap, to 0.5°.
## Each is swept over the whole of its cycle, as Simulate sweeps it: the
## orrery's 285.8 crank turns took the sweep that stepped every part
## together most of two hours, and swept a pair at a time take it under a
## second (sweepfast, 2026-12-07).
extends SceneTree

## The mechanisms shown in Simulate: the model, the part that drives it (""
## for the part its sub-assembly's name marks, as Simulate picks), and where
## it is shown. Each is swept over its whole cycle (Simulation.cycle).
const SHOWN: Array = [
	{"model": "res://models/orrery.ldr", "driver": "",
		"where": "web/compare.html's clip (and the landing page's picture of it)"},
	{"model": "res://tests/fixtures/mcpwalk/steering_kart2.ldr", "driver": "2819",
		"where": "docs-site/joints-and-mechanisms.md#simulate (joints-steering)"},
]
## How far ahead of Venus's arm the brick in its way stands, degrees.
const AHEAD := 30.0

var _failures: int = 0
var _library: PartLibrary


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	for shown: Dictionary in SHOWN:
		_turns(shown)
	_round_parts()
	_ring_meshes()
	_met_in_the_way()
	print("\nshowcase_turns: %s (%d failed)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)


## [param path]'s parts put down in a world of their own, as the app opens
## them, with their sub-assemblies' names and their room taken in the
## builder's lattice; [param extra] ([part, colour, Transform3D] each) put
## down after them. [world, builder, the last part's id].
func _bricks(path: String, extra: Array = []) -> Array:
	var world := BrickWorld.new()
	world.library = _library
	root.add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	root.add_child(builder)
	var last: int = 0
	var placed: Array = []
	for placement: LdrModel.Placement in LdrModel.load_file(path).flatten(_library.parts):
		placed.append([placement.part_id, placement.color_code, placement.transform, placement.group,
			placement.unit])
	for one: Array in extra:
		placed.append([one[0], one[1], one[2], "", ""])
	for one: Array in placed:
		var id: int = world.add_brick(one[0], one[1], one[2])
		if id == 0:
			continue
		var brick: BrickWorld.Brick = world.get_brick(id)
		brick.group = one[3]
		brick.unit = one[4]
		builder.lattice.occupy_boxes(id, builder.boxes_for(_library.mesh_for(one[0]), brick.transform))
		last = id
	return [world, builder, last]


## Read and held as Simulate reads a model under 600 parts (SimulatePanel.
## read_mechanism, _held), and driven as it drives it: from the body
## [param part] is in, or the one its sub-assembly's name marks.
func _driven(made: Array, part: String) -> Simulation:
	var world: BrickWorld = made[0]
	var sim: Simulation = Simulation.read(world.bricks(), _library, {})
	sim.hold_with(world, made[1], null)
	var body: int = sim.marked()
	if not part.is_empty():
		for brick: BrickWorld.Brick in world.bricks():
			if brick.part_id.get_basename() == part and sim.model.parts.has(brick.id):
				body = sim.model.body_of(brick.id)
				break
	if body >= 0:
		sim.drive(body)
	return sim


## Swept as Simulate sweeps (begin_stops, stops_step), [param turns] on.
func _swept(sim: Simulation, turns: float) -> int:
	var began: int = Time.get_ticks_msec()
	sim.begin_stops(turns)
	while not sim.stops_step(50.0):
		pass
	return Time.get_ticks_msec() - began


func _turns(shown: Dictionary) -> void:
	var path: String = shown["model"]
	print("\n%s, shown in %s" % [path.get_file(), shown["where"]])
	var sim: Simulation = _driven(_bricks(path), str(shown["driver"]))
	_check("it turns from %s (%s)" % [sim.names.get(sim.driver, "nothing"), sim.solved.get("said", "")],
		sim.driver >= 0 and bool(sim.solved.get("ok", false)) and not sim.moving.is_empty())
	if sim.moving.is_empty():
		return
	var turns: float = sim.cycle()
	var took: int = _swept(sim, turns)
	print("    swept %s back to %s on in %d ms: %s" % [Simulation.angle(sim.checked.x),
		Simulation.angle(sim.checked.y), took, " | ".join(sim.stop_lines())])
	_check("nothing meets over %s of %s's turn on and back (on %s, back %s)" % [
		Simulation.angle(turns), sim.names.get(sim.driver, "?"), _met(sim, sim.meets),
		_met(sim, sim.meets_back)], sim.meets.is_empty() and sim.meets_back.is_empty()
		and sim.stall.is_empty() and sim.stop_on() == INF)
	_check("...checked all of it: %s on of %s" % [Simulation.angle(sim.checked.y), Simulation.angle(turns)],
		sim.checked.y >= minf(turns, sim.loop_reach.y) - 1e-3)


func _met(sim: Simulation, met: Dictionary) -> String:
	if met.is_empty():
		return "none"
	return "%s at %s, %s LDU" % [sim.meeting_pair(), Simulation.angle(float(met["turns"])),
		Simulation.figure(snappedf(float(met["depth"]), 0.01))]


## The sweep's round parts: a gear ring quarter is not one, a gear, an axle
## and a bush are.
func _round_parts() -> void:
	print("\nround parts (Exact.round_about)")
	for one: Array in [["24121", "a gear ring quarter, its box 218 across and deep"],
			["3022", "a plate 2 x 2, square"]]:
		var shape: Exact.Shape = Exact.shape_for(_library, one[0])
		var mesh: Lbm.PartMesh = _library.mesh_for(one[0])
		_check("%s (%s) is not round about its upright through its box's middle" % [one[1], one[0]],
			shape != null and mesh != null and not Exact.round_about(shape, mesh.bounds, 1))
	for one: Array in [["24121", false, "a gear ring quarter"], ["3648b", true, "a 24 tooth gear"],
			["32270", true, "a 12 tooth double bevel"], ["3704", true, "an axle 2"], ["3713", true, "a bush"]]:
		var shape: Exact.Shape = Exact.shape_for(_library, one[0])
		var mesh: Lbm.PartMesh = _library.mesh_for(one[0])
		var axis: int = Simulation._round_axis(_library.parts.get(one[0]), mesh.bounds, shape) \
			if mesh != null else -2
		_check("the sweep takes %s (%s) as %s (axis %d)" % [one[2], one[0], "round about its own axis"
			if one[1] else "round about none", axis], shape != null and (axis >= 0) == bool(one[1]))
	# In the orrery's sweep: every quarter of every ring tested as placed.
	var sim: Simulation = _driven(_bricks("res://models/orrery.ldr"), "")
	# Each part's shape and roundness are read as the sweep goes, a slice a
	# frame (sweepfast), so it is swept first.
	_swept(sim, 1.0)
	var at: Dictionary = sim.placed(0.1)
	var quarters: int = 0
	var as_placed: int = 0
	var gears_round: int = 0
	for key: int in sim.model.parts:
		var part: String = (sim.model.parts[key] as Mechanism.Piece).part.get_basename()
		if part == "24121" and at.has(key):
			quarters += 1
			if sim._as_tested(key, at[key]) == at[key] and not sim._round.has(key):
				as_placed += 1
		elif not Mechanism.spec_of(part).is_empty() and sim._round.has(key):
			gears_round += 1
	_check("the orrery's %d moving ring quarters are each tested as placed, 36° into the crank's turn (%d)"
		% [quarters, as_placed], quarters >= 16 and as_placed == quarters)
	_check("...and its gears still as round, never for their facets (%d)" % gears_round, gears_round > 0)


## Every quarter of a ring meshes the gear on its pitch circle as it comes
## round; a gear off the circle does not.
func _ring_meshes() -> void:
	print("\na ring's quarters coming round (Mechanism.meshes_coming_round)")
	var sim: Simulation = _driven(_bricks("res://models/orrery.ldr"), "")
	var mercury: int = sim.body_named("Mercury")
	var quarters: Array = []
	for key: int in sim.model.bodies.get(mercury, []):
		if (sim.model.parts[key] as Mechanism.Piece).part.get_basename() == "24121":
			quarters.append(key)
	var inside: int = -1
	for coupling: Mechanism.Coupling in sim.model.couplings:
		if coupling.how == "ring" and quarters.has(coupling.one.key):
			inside = coupling.other.key
	var coming: int = 0
	for key: int in quarters:
		if sim.model.meshes_coming_round(key, inside) and sim.model.meshes_coming_round(inside, key):
			coming += 1
	_check("Mercury's ring: %d quarters, the gear inside it #%d meshes each as it comes round (%d)"
		% [quarters.size(), inside, coming], quarters.size() == 4 and inside >= 0 and coming == 4)
	var off: int = 0
	var tried: int = 0
	for gear: Mechanism.Gear in sim.model.gears:
		if gear.kind == "ring" or gear.key == inside or gear.body == mercury:
			continue
		tried += 1
		if sim.model.meshes_coming_round(quarters[0], gear.key):
			off += 1
	_check("...and none of the model's %d other gears, off its pitch circle, does (%d)" % [tried, off],
		tried > 0 and off == 0)


## A 1 x 1 brick stood in Venus's arm's way: met by the arm where, turned as
## placed, the two first overlap.
func _met_in_the_way() -> void:
	print("\na real meeting: a 1 x 1 brick %d° ahead of Venus's arm" % int(AHEAD))
	var plain: Simulation = _driven(_bricks("res://models/orrery.ldr"), "")
	var venus: int = plain.body_named("Venus")
	var arm: int = -1
	for key: int in plain.model.bodies.get(venus, []):
		if (plain.model.parts[key] as Mechanism.Piece).part.get_basename() == "32316":
			arm = key
	var joint: Mechanism.Joint = plain.model.joint_of(venus)
	_check("Venus's arm (#%d) turns on its joint" % arm, arm >= 0 and joint != null)
	if arm < 0 or joint == null:
		return
	var arm_mesh: Lbm.PartMesh = _library.mesh_for("32316")
	var middle: Vector3 = (plain.model.rest[arm] as Transform3D) * arm_mesh.bounds.get_center()
	var way: Vector3 = joint.way.normalized()
	# Ahead: the way the arm goes as the crank turns on.
	var soon: Vector3 = (plain.placed(0.001)[arm] as Transform3D) * arm_mesh.bounds.get_center()
	var sign: float = signf(way.dot((middle - joint.point).cross(soon - middle)))
	var there: Vector3 = joint.point + Basis(way, deg_to_rad(AHEAD) * sign) * (middle - joint.point)
	var post_mesh: Lbm.PartMesh = _library.mesh_for("3005")
	var post := Transform3D(Basis.IDENTITY, there - post_mesh.bounds.get_center())
	var made: Array = _bricks("res://models/orrery.ldr", [["3005", 4, post]])
	var post_id: int = made[2]
	var sim: Simulation = _driven(made, "")
	var turns: float = 0.25
	_swept(sim, turns)
	var met: Array = sim.meeting_pair()
	var at: float = sim.stop_on()
	# Where the parts, turned as placed, first overlap: every Venus part
	# against the brick, every 0.05° of the crank.
	var shape: Exact.Shape = Exact.shape_for(_library, "3005")
	var still := Exact.Item.new(shape, post)
	var truth: float = INF
	var step: float = 0.05 / 360.0
	var t: float = 0.0
	while t <= turns and truth == INF:
		var pose: Dictionary = sim.placed(t)
		for key: int in sim.model.bodies.get(venus, []):
			var theirs: Exact.Shape = Exact.shape_for(_library, (sim.model.parts[key] as Mechanism.Piece).part)
			if theirs != null and pose.has(key) \
					and not Exact.clash(Exact.Item.new(theirs, pose[key]), still).is_empty():
				truth = t
				break
		t += step
	_check("Simulate stops it where Venus meets the brick (#%d): %s, %s; as placed they first overlap at %s"
		% [post_id, met, Simulation.angle(at) if at != INF else "nowhere",
		Simulation.angle(truth) if truth != INF else "nowhere"],
		met.size() == 2 and met[1] == post_id and sim.model.body_of(int(met[0])) == venus
		and truth != INF and absf(at - truth) <= 0.5 / 360.0)
