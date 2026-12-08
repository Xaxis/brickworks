## Simulate's check of where a mechanism stops, swept a pair at a time
## (Simulation, "the sweep a pair at a time"), in seconds, finding what the
## sweep that stepped every part together found.
##
##   godot --headless --path . --script src/dev/sweepfast_probe.gd
##   ... -- --cross    also crosses more meetings with the old sweep (minutes)
##
## sweepfast (2026-12-07): the old sweep checked about 0.04 crank turns of the
## showcase orrery a second, 36 minutes for the 64 turns it checked and nearly
## two hours for the whole cycle (Neptune's 285.8 turns); in the app "Checking
## where it stops..." stayed up most of an hour. Here:
##   - the orrery's whole cycle, from its crank as Simulate drives it, is
##     checked in under BAR_S seconds of work, in slices of the panel's
##     STOP_SLICE_MS that none overruns by more than OVERRUN_MS, and nothing
##     meets on or back;
##   - the steering kart from its wheel the same, and as the old sweep says;
##   - a 1 x 1 brick stood in the way of a moving arm is met where, and by
##     what, the old sweep meets it: Venus's arm 30 degrees ahead (27.3°),
##     and with --cross Venus's arm behind it (met going back), Mercury's
##     beam ahead, a brick inside its gear ring (its quarters' boxes sweep it,
##     their band never: met by neither), and the kart part furthest from
##     its joint's line.
extends SceneTree

## The whole check of the orrery's cycle, seconds of work at most.
const BAR_S := 10.0
## How far a slice may run past its budget, ms: a shape read or its tree
## built the first time, once a part, on a loaded box.
const OVERRUN_MS := 6.0

var _failures: int = 0
var _library: PartLibrary
var _cross: bool = false


func _initialize() -> void:
	_cross = OS.get_cmdline_user_args().has("--cross")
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
	_whole("res://models/orrery.ldr", "", true)
	_whole("res://tests/fixtures/mcpwalk/steering_kart2.ldr", "2819", false)
	_in_the_way("res://models/orrery.ldr", "", "Venus", "32316", 30.0, 0.25)
	if _cross:
		_in_the_way("res://models/orrery.ldr", "", "Venus", "32316", -30.0, 0.25)
		_in_the_way("res://models/orrery.ldr", "", "Mercury", "11478", 45.0, 0.25)
		_in_the_way("res://models/orrery.ldr", "", "Mercury", "24121", 45.0, 0.25, false)
		_in_the_way("res://tests/fixtures/mcpwalk/steering_kart2.ldr", "2819", "", "", 20.0, 1.0)
	print("\nsweepfast: %s (%d failed)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)


## [param path]'s parts in a world of their own, as the app opens them, and
## [param extra] ([part, colour, Transform3D] each) after: [world, builder,
## the last part's id].
func _bricks(path: String, extra: Array = []) -> Array:
	var world := BrickWorld.new()
	world.library = _library
	root.add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	root.add_child(builder)
	var placed: Array = []
	for placement: LdrModel.Placement in LdrModel.load_file(path).flatten(_library.parts):
		placed.append([placement.part_id, placement.color_code, placement.transform, placement.group,
			placement.unit])
	for one: Array in extra:
		placed.append([one[0], one[1], one[2], "", ""])
	var last: int = 0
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


## Read, held and driven as Simulate does it (showcase_turns_probe's way).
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


## Swept a pair at a time, in the panel's slices: [ms of work, the longest
## slice in ms, slices].
func _swept(sim: Simulation, span: float) -> Array:
	var took: int = 0
	var longest: int = 0
	var slices: int = 0
	var began: int = Time.get_ticks_usec()
	sim.begin_stops(span)
	longest = Time.get_ticks_usec() - began
	took = longest
	while true:
		var at: int = Time.get_ticks_usec()
		var done: bool = sim.stops_step(SimulatePanel.STOP_SLICE_MS)
		var slice: int = Time.get_ticks_usec() - at
		took += slice
		longest = maxi(longest, slice)
		slices += 1
		if done:
			break
	return [took / 1000.0, longest / 1000.0, slices]


## Swept as before, every part stepped together (begin_stops' other branch).
func _swept_old(sim: Simulation, span: float) -> float:
	var began: int = Time.get_ticks_usec()
	sim.begin_stops(span)
	sim._fast = false
	sim._ready_to_meet()
	sim._sweep = {"way": 1.0, "to": minf(clampf(span, 1.0, Simulation.MOST_CHECKED), sim.loop_reach.y)}
	sim._sweep_from(0.0)
	while not sim.stops_step(50.0):
		pass
	return (Time.get_ticks_usec() - began) / 1e6


func _met(sim: Simulation, met: Dictionary) -> String:
	if met.is_empty():
		return "none"
	return "#%d meets #%d at %s, %s LDU" % [int(met["key"]), int(met["other"]),
		Simulation.angle(float(met["turns"])), Simulation.figure(snappedf(float(met["depth"]), 0.01))]


## The same meeting: the same two parts at the same turn.
func _same(one: Dictionary, other: Dictionary) -> bool:
	if one.is_empty() or other.is_empty():
		return one.is_empty() and other.is_empty()
	return int(one["key"]) == int(other["key"]) and int(one["other"]) == int(other["other"]) \
		and absf(float(one["turns"]) - float(other["turns"])) <= 2.0 * Simulation.MEET_TO


## The whole cycle Simulate checks, from the driver it picks.
func _whole(path: String, driver: String, bar: bool) -> void:
	print("\n%s, its whole cycle" % path.get_file())
	var sim: Simulation = _driven(_bricks(path), driver)
	var cycle: float = sim.cycle()
	var got: Array = _swept(sim, cycle)
	var seconds: float = float(got[0]) / 1000.0
	print("    %d pairs swept of %d moving parts; %s" % [sim._pairs.size(), sim._order.size(),
		" | ".join(sim.stop_lines())])
	_check("its whole cycle, %s turns of %s, checked on and back in %.2f s of work (%d slices; at most %.1f s)"
		% [Simulation.figure(snappedf(cycle, 0.01)), sim.names.get(sim.driver, "?"), seconds, got[2], BAR_S],
		not bar or seconds < BAR_S)
	_check("...on to the end of it (%s of %s turns), and back (%s)" % [Simulation.figure(snappedf(sim.checked.y, 0.01)),
		Simulation.figure(snappedf(cycle, 0.01)), Simulation.figure(snappedf(sim.checked.x, 0.01))],
		absf(sim.checked.y - clampf(cycle, 1.0, Simulation.MOST_TURNS)) < 1e-3 and sim.checked.x < 0.0)
	_check("...nothing meets (on %s, back %s)" % [_met(sim, sim.meets), _met(sim, sim.meets_back)],
		sim.meets.is_empty() and sim.meets_back.is_empty() and sim.stop_on() == INF)
	_check("...no slice of the panel's %d ms ran past %d ms: the longest %.1f ms" % [
		int(SimulatePanel.STOP_SLICE_MS), int(SimulatePanel.STOP_SLICE_MS + OVERRUN_MS), got[1]],
		float(got[1]) <= SimulatePanel.STOP_SLICE_MS + OVERRUN_MS)
	if not bar:
		var old: Simulation = _driven(_bricks(path), driver)
		var took: float = _swept_old(old, cycle)
		_check("...as the old sweep says, in %.2f s (on %s, back %s; checked %s to %s)" % [took,
			_met(old, old.meets), _met(old, old.meets_back), Simulation.figure(snappedf(old.checked.x, 0.01)),
			Simulation.figure(snappedf(old.checked.y, 0.01))], _same(sim.meets, old.meets)
			and _same(sim.meets_back, old.meets_back) and absf(old.checked.y - sim.checked.y) < 1e-6)


## A 1 x 1 brick stood [param degrees] about its joint ahead of the [param
## part]'s middle in body [param named] (any body with one, "" for the
## first; part "" for the part whose middle stands furthest from its joint's
## line): met by the new sweep where, and by what, the old one meets it,
## over [param span] turns on and one back. With [param met] false, met by
## neither: a gear ring quarter's middle is inside its ring, where its box
## sweeps and its band (173 to 209 LDU out) never does.
func _in_the_way(path: String, driver: String, named: String, part: String, degrees: float,
		span: float, met: bool = true) -> void:
	print("\n%s: a 1 x 1 brick %s° %s the %s%s" % [path.get_file(), Simulation.figure(absf(degrees)),
		"ahead of" if degrees > 0.0 else "behind", part if not part.is_empty() else "part going furthest",
		" of " + named if not named.is_empty() else ""])
	var plain: Simulation = _driven(_bricks(path), driver)
	var arm: int = -1
	var pose: Dictionary = plain.placed(0.001)
	var furthest: float = 0.0
	for key: int in plain.model.parts:
		var body: int = plain.model.body_of(key)
		var piece: Mechanism.Piece = plain.model.parts[key]
		if not pose.has(key) or plain.model.joint_of(body) == null \
				or not (named.is_empty() or body == plain.body_named(named)):
			continue
		if part.is_empty():
			var joint: Mechanism.Joint = plain.model.joint_of(body)
			var gone: float = Simulation._off_line((plain.model.rest[key] as Transform3D)
				* piece.mesh.bounds.get_center(), joint.point, joint.way)
			if gone > furthest:
				furthest = gone
				arm = key
		elif piece.part.get_basename() == part:
			arm = key
			break
	_check("the %s turns on its joint (#%d)" % [part, arm], arm >= 0)
	if arm < 0:
		return
	part = (plain.model.parts[arm] as Mechanism.Piece).part.get_basename()
	var joint: Mechanism.Joint = plain.model.joint_of(plain.model.body_of(arm))
	var mesh: Lbm.PartMesh = _library.mesh_for(part)
	var middle: Vector3 = (plain.model.rest[arm] as Transform3D) * mesh.bounds.get_center()
	var soon: Vector3 = (pose[arm] as Transform3D) * mesh.bounds.get_center()
	var way: Vector3 = joint.way.normalized()
	var sign: float = signf(way.dot((middle - joint.point).cross(soon - middle)))
	if sign == 0.0:
		sign = 1.0
	var there: Vector3 = joint.point + Basis(way, deg_to_rad(degrees) * sign) * (middle - joint.point)
	var post_mesh: Lbm.PartMesh = _library.mesh_for("3005")
	var post := Transform3D(Basis.IDENTITY, there - post_mesh.bounds.get_center())
	var made: Array = _bricks(path, [["3005", 4, post]])
	var sim: Simulation = _driven(made, driver)
	var got: Array = _swept(sim, span)
	var old: Simulation = _driven(_bricks(path, [["3005", 4, post]]), driver)
	var took: float = _swept_old(old, span)
	print("    new: on %s, back %s, in %.2f s; old: on %s, back %s, in %.2f s" % [_met(sim, sim.meets),
		_met(sim, sim.meets_back), float(got[0]) / 1000.0, _met(old, old.meets), _met(old, old.meets_back), took])
	var first: Dictionary = sim.meets if degrees > 0.0 else sim.meets_back
	if met:
		_check("the brick (#%d) is met: %s" % [made[2], _met(sim, first)], not first.is_empty()
			and (int(first["other"]) == made[2] or int(first["key"]) == made[2]))
	else:
		_check("the brick (#%d) is met neither way: its box sweeps it, its pieces never" % made[2],
			sim.meets.is_empty() and sim.meets_back.is_empty())
	_check("...where and by what the old sweep meets it, on and back", _same(sim.meets, old.meets)
		and _same(sim.meets_back, old.meets_back))
