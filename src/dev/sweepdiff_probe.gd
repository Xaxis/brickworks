## Simulate's fast sweep (a pair at a time, sweepfast) crossed with the old
## one that stepped every part together, on seeded cases: every clash the
## old sweep finds the new one finds at the same turn of the driver to
## 0.5°, and the new one finds no clash the old one does not.
##
##   godot --headless --path . --script src/dev/sweepdiff_probe.gd
##   ... -- --seed=N --cases=N     another draw, or more of them
##   ... -- --only=N               case N alone, each sweep's bisection and the
##                                 exact judge every 0.05° about each answer said
##
## simopen (2026-12-07): sweepfast crossed the two sweeps on five cases by
## hand (sweepfast_probe --cross). Here a fixed seed draws CASES cases over
## three mechanisms: the two-planet orrery (a crank's gear train to Earth's
## arm on the central axle and Mars's on a turntable) driven from its crank,
## from Earth and from Mars; the steering kart from its wheel, and CHAINED
## more at its parts on two joints, one turning on the other (the showcase
## orrery has no Moon on Earth's arm: no part of it is on two); and the
## showcase orrery from its crank, at Mercury's gear ring of quarters, the
## other arms and the gears of its trains. Each case stands a brick (1 x 1,
## 1 x 2 or a round 1 x 1) at a drawn angle about a moving part's joint, a
## drawn fraction of the part's distance from the line out and a drawn
## height along it, and each sweep runs on the same reading of the
## mechanism with it: on, and back. The showcase orrery's sweeps go 0.1
## crank turns either way (the old sweep takes ~24 s a crank turn there);
## the others' their whole check, as Simulate's.
##
## Its first run found one: a kart part met a brick 3.3° back, and the new
## sweep said 4.1°. A pair cut short by an earlier meeting of another pair
## was not tested in between, and the first turn was looked for from the
## other pair's clear test (Simulation._sweep_pair, fixed with it). Where
## the two differ, the exact judge at every 0.05° of the driver says which
## is right: the old sweep tests a slow part only once it has gone 2 LDU, so
## it can meet late (a kart part 6° late in this draw, the new sweep where the
## judge first meets); a new sweep later than the judge, or meeting where
## the judge does not, fails. On 229ee0062, before the fix, this draw fails
## two (the 28th and the 56th).
extends SceneTree

const SEED := 20261207
const CASES := 54
## And this many more at the kart's parts on two joints.
const CHAINED := 6
## The same turn of the driver, degrees.
const SAME_DEGREES := 0.5
## How far the showcase orrery's sweeps go either way, crank turns.
const ORRERY_SPAN := 0.1
const OBSTACLES: Array[String] = ["3005", "3004", "3062b"]

var _failures: int = 0
var _library: PartLibrary
var _rng := RandomNumberGenerator.new()
var _met: int = 0
var _cases: int = 0
var _agreed: int = 0
## Cases where the two differ and the exact judge says the new sweep is right.
var _old_late: int = 0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _arg(name: String, given: int) -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name):
			return int(arg.get_slice("=", 1))
	return given


func _run() -> void:
	await process_frame
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	var seed: int = _arg("seed", SEED)
	var count: int = _arg("cases", CASES)
	_rng.seed = seed
	var began: int = Time.get_ticks_msec()
	print("sweepdiff: seed %d, %d cases" % [seed, count + CHAINED])
	# Each mechanism's share of the cases, its drivers ("" for the part its
	# sub-assembly's name marks; a body's name; a part number), the parts a
	# brick is stood by (a body's name and a part number, either "" for any
	# moving), and how far it is swept (0: Simulate's own check).
	# The first three share the cases asked; the draw's 28th, a kart part
	# met at -3.3° back and said at -4.1° before the fix, is the default
	# seed's. Then the kart's parts on two joints, a few cases of their own.
	var plans: Array = [
		{"path": "res://src/dev/fixtures/orrery_two_planets.ldr", "share": 0.45,
			"drivers": ["", "Earth", "Mars"], "near": [["", ""]], "span": 0.0},
		{"path": "res://tests/fixtures/mcpwalk/steering_kart2.ldr", "share": 0.25,
			"drivers": ["2819"], "near": [["", ""]], "span": 0.0},
		{"path": "res://models/orrery.ldr", "share": 0.30, "drivers": [""],
			"near": [["Mercury", "24121"], ["Venus", ""], ["Earth", ""], ["Mars", ""], ["", ""]],
			"span": ORRERY_SPAN},
	]
	var given: int = 0
	for n: int in plans.size():
		var plan: Dictionary = plans[n]
		var share: int = count - given if n == plans.size() - 1 else roundi(count * float(plan["share"]))
		given += share
		_mechanism(plan, share)
	_mechanism({"path": "res://tests/fixtures/mcpwalk/steering_kart2.ldr", "drivers": ["2819"],
		"near": [["chain", ""]], "span": 0.0}, CHAINED)
	count += CHAINED
	var seconds: float = (Time.get_ticks_msec() - began) / 1000.0
	print("\nsweepdiff: %d cases (%d met by the old sweep), %d agreed, %d where the old sweep met late, in %.0f s"
		% [_cases, _met, _agreed, _old_late, seconds])
	_check("every case run by both sweeps (%d of %d)" % [_cases, count], _cases == count)
	_check("the new sweep meets where the old does, to %.1f°, or where the exact judge first does when the old meets later (%d and %d of %d)"
		% [SAME_DEGREES, _agreed, _old_late, _cases], _agreed + _old_late == _cases)
	_check("the draw met something in a third of the cases at least (%d), and missed in a third (%d)" % [
		_met, _cases - _met], _met * 3 >= _cases and (_cases - _met) * 3 >= _cases)
	print("\nsweepdiff: %s (%d failed)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)


## [param plan]'s mechanism, read once, and [param count] cases on it.
func _mechanism(plan: Dictionary, count: int) -> void:
	var path: String = plan["path"]
	print("\n%s: %d cases" % [path.get_file(), count])
	var world := BrickWorld.new()
	world.library = _library
	root.add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	root.add_child(builder)
	for placement: LdrModel.Placement in LdrModel.load_file(path).flatten(_library.parts):
		var id: int = world.add_brick(placement.part_id, placement.color_code, placement.transform)
		if id == 0:
			continue
		var brick: BrickWorld.Brick = world.get_brick(id)
		brick.group = placement.group
		brick.unit = placement.unit
		builder.lattice.occupy_boxes(id, builder.boxes_for(_library.mesh_for(placement.part_id), brick.transform))
	# The joints a drag reads, read once: the brick stood in the way is no
	# joint of anything.
	var plain: Simulation = Simulation.read(world.bricks(), _library, {})
	plain.hold_with(world, builder, null)
	var joints: Bodies = plain.bodies
	var chained: int = 0
	for key: int in plain.model.parts:
		if _chain_of(plain, key) >= 2:
			chained += 1
	print("    %d parts, %d on two joints or more, one turning on the other" % [plain.model.parts.size(), chained])
	for n: int in count:
		var drivers: Array = plan["drivers"]
		var near: Array = plan["near"]
		var driver: String = drivers[_rng.randi() % drivers.size()]
		var by: Array = near[_rng.randi() % near.size()]
		_case(world, builder, joints, plain, driver, str(by[0]), str(by[1]), float(plan["span"]))
	world.queue_free()
	builder.queue_free()


## How many joints that turn [param key]'s body is carried on, from the
## frame out: 2 for the Moon on the Earth's arm.
func _chain_of(sim: Simulation, key: int) -> int:
	var count: int = 0
	var body: int = sim.model.body_of(key)
	for _n: int in 16:
		var joint: Mechanism.Joint = sim.model.joint_of(body)
		if joint == null:
			break
		count += 1
		body = joint.parent
	return count


## The body [param driver] names in [param sim]: the marked one for "", a
## body's name, or the body of the first part of that number.
func _driver_of(sim: Simulation, driver: String) -> int:
	if driver.is_empty():
		var marked: int = sim.marked()
		return marked if marked >= 0 else sim.best()
	if driver.is_valid_int():
		for key: int in sim.model.parts:
			if (sim.model.parts[key] as Mechanism.Piece).part.get_basename() == driver:
				return sim.model.body_of(key)
		return -1
	return sim.body_named(driver)


## One case: a brick drawn about a moving part's joint, both sweeps on the
## same reading with it, compared.
func _case(world: BrickWorld, builder: Builder, joints: Bodies, plain: Simulation, driver: String,
		named: String, part: String, span: float) -> void:
	var body: int = _driver_of(plain, driver)
	if body < 0:
		_check("the driver %s is there" % driver, false)
		return
	plain.drive(body)
	var pose: Dictionary = plain.placed(0.002)
	var chain: bool = named == "chain"
	var near_body: int = plain.body_named(named) if not named.is_empty() and not chain else -1
	var keys: Array = []
	for key: int in plain.moving:
		var piece: Mechanism.Piece = plain.model.parts.get(key)
		if piece == null or piece.mesh == null or not pose.has(key) \
				or plain.model.joint_of(plain.model.body_of(key)) == null:
			continue
		if chain and _chain_of(plain, key) < 2:
			continue
		if near_body >= 0 and plain.model.body_of(key) != near_body \
				and not plain.model.path(plain.model.body_of(key)).has(plain.model.joint_of(near_body)):
			continue
		if not part.is_empty() and piece.part.get_basename() != part:
			continue
		keys.append(key)
	keys.sort()
	if keys.is_empty():
		_check("a moving part of %s%s turned by %s" % [named if not named.is_empty() else "the mechanism",
			" (" + part + ")" if not part.is_empty() else "", driver if not driver.is_empty() else "its crank"], false)
		return
	var key: int = keys[_rng.randi() % keys.size()]
	var piece: Mechanism.Piece = plain.model.parts[key]
	var joint: Mechanism.Joint = plain.model.joint_of(plain.model.body_of(key))
	var way: Vector3 = joint.way.normalized()
	var middle: Vector3 = (plain.model.rest[key] as Transform3D) * piece.mesh.bounds.get_center()
	var soon: Vector3 = (pose[key] as Transform3D) * piece.mesh.bounds.get_center()
	var sign: float = signf(way.dot((middle - joint.point).cross(soon - middle)))
	if sign == 0.0:
		sign = 1.0
	var degrees: float = _rng.randf_range(-170.0, 170.0)
	var out: float = _rng.randf_range(0.3, 1.3)
	var lift: float = _rng.randf_range(-24.0, 24.0)
	var obstacle: String = OBSTACLES[_rng.randi() % OBSTACLES.size()]
	var turn_of: float = _rng.randf_range(0.0, TAU)
	var rel: Vector3 = middle - joint.point
	var along: float = rel.dot(way)
	var radial: Vector3 = rel - way * along
	var there: Vector3 = joint.point + way * (along + lift) + Basis(way, deg_to_rad(degrees) * sign) * radial * out
	var mesh: Lbm.PartMesh = _library.mesh_for(obstacle)
	var at := Transform3D(Basis(Vector3.UP, turn_of), there)
	at.origin -= at.basis * mesh.bounds.get_center()
	var id: int = world.add_brick(obstacle, 4, at)
	_cases += 1
	# -- --only=N: that case alone swept (the draw the same), and where it
	# meets looked at every 0.05° either way of what each sweep said.
	var only: int = _arg("only", 0)
	if only > 0 and only != _cases:
		_agreed += 1
		world.remove_brick(id)
		return
	var sim: Simulation = Simulation.read(world.bricks(), _library, {})
	sim.hold_with(world, builder, joints)
	sim.drive(body)
	var reach: float = span if span > 0.0 else clampf(sim.cycle(), 1.0, Simulation.MOST_TURNS)
	var clock: int = Time.get_ticks_msec()
	if only > 0:
		# The new sweep a unit at a time, its bisections said.
		sim.begin_stops(reach)
		var last: String = ""
		for _n: int in 1000000:
			var phase: String = str(sim._sweep.get("phase", ""))
			if phase == "bisect":
				print("    bisect way %+.0f: low %.4f°, high %.4f°" % [float(sim._sweep["way"]),
					float(sim._sweep["low"]) * 360.0, float(sim._sweep["high"]) * 360.0])
			elif phase != last:
				print("    phase %s, way %s, best_s %s, best_was %s" % [phase, str(sim._sweep.get("way")),
					str(sim._sweep.get("best_s")), str(sim._sweep.get("best_was"))])
			last = phase
			if sim._fast_one():
				break
	_sweep(sim, reach, span > 0.0, true)
	var new_ms: int = Time.get_ticks_msec() - clock
	var new_on: Dictionary = sim.meets.duplicate()
	var new_back: Dictionary = sim.meets_back.duplicate()
	if only > 0:
		for pair: Array in sim._pairs:
			if int(pair[0]) == key or int(pair[1]) == key:
				print("    pair %s: speeds %.2f / %.2f LDU a turn, still %s / %s" % [str(pair),
					float(sim._speed.get(int(pair[0]), -1.0)), float(sim._speed.get(int(pair[1]), 0.0)),
					sim._still.has(int(pair[0])), sim._still.has(int(pair[1]))])
		if not new_back.is_empty():
			var one: int = int(new_back["key"])
			var other: int = int(new_back["other"])
			print("    new back: clear %.3f°, met %.3f°" % [float(new_back.get("clear", 0.0)) * 360.0,
				float(new_back["turns"]) * 360.0])
			var shape: Exact.Shape = sim._shapes[one]
			var other_item: Exact.Item = sim._still.get(other)
			print("    pairs: %s" % str(sim._pairs))
			for pair: Array in sim._pairs:
				if int(pair[0]) != one or int(pair[1]) != other:
					continue
				var mine: float = sim._speed[one]
				var theirs: float = float(sim._speed.get(other, 0.0))
				var near: float = Simulation.STEP_LDU / maxf(mine, theirs)
				var s: float = 0.0
				for _k: int in 12:
					var placed_at: Transform3D = sim._placed_one(one, -s)
					var tested: Transform3D = sim._as_tested(one, placed_at)
					var box: Array = Exact.box_in(shape.lo, shape.hi, tested)
					var lo: Vector3 = box[0]
					var hi: Vector3 = box[1]
					var gap: float = maxf(maxf(maxf(lo.x - other_item.hi.x, other_item.lo.x - hi.x),
						maxf(lo.y - other_item.hi.y, other_item.lo.y - hi.y)),
						maxf(lo.z - other_item.hi.z, other_item.lo.z - hi.z))
					var judged: Dictionary = sim._judge(one, Exact.Item.new(shape, tested),
						Exact.Item.new(shape, placed_at), other, other_item, other_item)
					print("      pair sample at %.3f°: gap %.2f, %s, near %.4f turns" % [-s * 360.0, gap,
						_said_hit(judged), near])
					var step: float = near
					if gap >= -Exact.TAU:
						step = maxf(step, (gap + Exact.TAU) / (mine + theirs))
					s += step
			print("    live %s; standing items %d, grid cells %d; #%d standing %s" % [str(sim._live),
				sim._standing.size(), sim._grid.size(), other, sim._standing_keys.has(other)])
			for deg: float in [-3.0, -3.3, -3.5, -4.0, -4.11, -4.2]:
				var looked: Dictionary = {}
				for live: int in sim._live:
					looked[live] = sim._placed_one(live, deg / 360.0)
				var whole: Dictionary = sim._meeting(sim.placed(deg / 360.0))
				print("      bisect's look at %.2f°: %s; with every part placed: %s" % [deg,
					_said_hit(sim._meeting(looked)), _said_hit(whole)])
			for step: int in range(0, 50):
				var deg: float = -0.1 * step
				var placed_at: Transform3D = sim._placed_one(one, deg / 360.0)
				var tested: Transform3D = sim._as_tested(one, placed_at)
				var box: Array = Exact.box_in(shape.lo, shape.hi, tested)
				var lo: Vector3 = box[0]
				var hi: Vector3 = box[1]
				var gap: float = INF
				if other_item != null:
					gap = maxf(maxf(maxf(lo.x - other_item.hi.x, other_item.lo.x - hi.x),
						maxf(lo.y - other_item.hi.y, other_item.lo.y - hi.y)),
						maxf(lo.z - other_item.hi.z, other_item.lo.z - hi.z))
				var judged: Dictionary = {}
				if other_item != null:
					judged = sim._judge(one, Exact.Item.new(shape, tested), Exact.Item.new(shape, placed_at), other,
						other_item, other_item)
				print("      %.1f°: gap %.2f, judged %s, tested %s placed" % [deg, gap, "met" if not judged.is_empty()
					else "clear", "==" if tested == placed_at else "!="])
	clock = Time.get_ticks_msec()
	_sweep(sim, reach, span > 0.0, false)
	var old_ms: int = Time.get_ticks_msec() - clock
	var old_on: Dictionary = sim.meets.duplicate()
	var old_back: Dictionary = sim.meets_back.duplicate()
	if only > 0:
		for met: Dictionary in [old_on, new_on, old_back, new_back]:
			if met.is_empty():
				continue
			var at_deg: float = float(met["turns"]) * 360.0
			var seen: PackedStringArray = PackedStringArray()
			for step: int in range(-40, 41):
				var deg: float = at_deg + step * 0.05
				var hit: Dictionary = sim._meeting(sim.placed(deg / 360.0))
				seen.append("%.2f:%s" % [deg, "x" if not hit.is_empty() else "."])
			print("    about %.2f°: %s" % [at_deg, " ".join(seen)])
			for one: int in [int(met["key"]), int(met["other"])]:
				if not sim.model.parts.has(one) or not sim.placed(met["turns"]).has(one):
					print("    #%d stands" % one)
					continue
				var whole: Transform3D = sim.placed(float(met["turns"]))[one]
				var alone: Transform3D = sim._placed_one(one, float(met["turns"]))
				print("    #%d: a follower %s, held by a loop %s, in a chain of %d joints; placed alone %.3f LDU and %.4f rad from placed with the rest"
					% [one, sim.followers.has(one), sim.holds.any(func(h: Dictionary) -> bool:
						return (h["keys"] as Dictionary).has(one)), (sim._chain.get(one, []) as Array).size(),
					whole.origin.distance_to(alone.origin),
					(whole.basis.orthonormalized() * alone.basis.orthonormalized().inverse()).get_rotation_quaternion().get_angle()])
	world.remove_brick(id)
	var met: bool = not old_on.is_empty() or not old_back.is_empty()
	if met:
		_met += 1
	var agree: bool = _same(old_on, new_on) and _same(old_back, new_back)
	if agree:
		_agreed += 1
	# Where they differ, the exact judge at every 0.05° of the driver from
	# where it was built says which is right: the new sweep is, when it
	# meets where the judge first does and the old meets later.
	var judged: String = ""
	var right: bool = agree
	if not agree:
		right = true
		for sense: float in [1.0, -1.0]:
			var old: Dictionary = old_on if sense > 0.0 else old_back
			var new: Dictionary = new_on if sense > 0.0 else new_back
			if _same(old, new):
				continue
			var upto: float = 360.0 * reach
			for said: Dictionary in [old, new]:
				if not said.is_empty():
					upto = minf(upto, absf(float(said["turns"])) * 360.0 + 2.0 * SAME_DEGREES)
			var first: float = _first_judged(sim, sense, upto)
			var new_deg: float = absf(float(new["turns"])) * 360.0 if not new.is_empty() else INF
			var old_deg: float = absf(float(old["turns"])) * 360.0 if not old.is_empty() else INF
			var new_right: bool = absf(new_deg - first) <= SAME_DEGREES or (new_deg == INF and first == INF)
			right = right and new_right and old_deg >= first - SAME_DEGREES
			judged += " %s: the exact judge first meets at %s, so the %s" % ["on" if sense > 0.0 else "back",
				"none" if first == INF else "%.2f°" % (sense * first),
				"new sweep is right and the old one late" if new_right and old_deg > first
				else "new sweep is WRONG"]
		if right:
			_old_late += 1
	_check("#%d %s %.0f° %s #%d (%s, %s), %.2fx out, %+.0f LDU, driven by %s: on old %s new %s; back old %s new %s (old %d ms, new %d ms)%s"
		% [_cases, obstacle, absf(degrees), "ahead of" if degrees > 0.0 else "behind", key,
		piece.part.get_basename(), sim.names.get(sim.model.body_of(key), "?"), out, lift,
		driver if not driver.is_empty() else "its crank", _said(old_on), _said(new_on), _said(old_back),
		_said(new_back), old_ms, new_ms, judged], right)


## The first turn of the driver, degrees from where it was built [param
## way], where the exact judge finds two parts meet, looked at every 0.05°
## up to [param upto]: INF for none.
func _first_judged(sim: Simulation, way: float, upto: float) -> float:
	var at: float = 0.05
	while at <= upto + 1e-9:
		if not sim._meeting(sim.placed(way * at / 360.0)).is_empty():
			return at
		at += 0.05
	return INF


## Swept on and back over [param reach] turns, the new way or the old.
## [param short]: no further either way than [param reach] (a loop's reach
## is what bounds both sweeps' ends).
func _sweep(sim: Simulation, reach: float, short: bool, fast: bool) -> void:
	sim.begin_stops(reach)
	if short:
		sim.loop_reach = Vector2(-reach, reach)
	if fast:
		if short:
			sim._sweep["to"] = reach
	else:
		sim._fast = false
		sim._ready_to_meet()
		sim._sweep = {"way": 1.0, "to": minf(clampf(reach, 1.0 if not short else reach, Simulation.MOST_TURNS),
			sim.loop_reach.y)}
		sim._sweep_from(0.0)
	while not sim.stops_step(50.0):
		pass


func _said_hit(hit: Dictionary) -> String:
	return "clear" if hit.is_empty() else "#%d/#%d" % [int(hit["key"]), int(hit["other"])]


func _said(met: Dictionary) -> String:
	if met.is_empty():
		return "none"
	return "#%d/#%d at %s" % [int(met["key"]), int(met["other"]), Simulation.angle(float(met["turns"]))]


## The same clash: both none, or both at the same turn of the driver.
func _same(old: Dictionary, new: Dictionary) -> bool:
	if old.is_empty() or new.is_empty():
		return old.is_empty() and new.is_empty()
	return absf(float(old["turns"]) - float(new["turns"])) * 360.0 <= SAME_DEGREES
