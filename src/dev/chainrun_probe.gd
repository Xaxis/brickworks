## A Technic chain runs on its sprockets (reds15, 2026-12-11). In Simulate its
## links go round the loop as the sprockets turn (Mechanism.chain_runs,
## _pose_chain) and are never tested for room against the teeth they sit on;
## the design check, AUDIT and the Tested mark hold them by the sprockets they
## run on (Joints.chains_on). ideas7's tellurion, a chain keeping Earth
## parallel, stopped at 7.5° of its crank (Earth's teeth into a link that
## stood still) and failed AUDIT with 42 links "held by nothing".
##
##   godot --headless --path . --script src/dev/chainrun_probe.gd
##   ... -- --file=PATH   also a model of one's own: its chains run and held
##
## Built here: two beams with an axle each, a 24 and an 8 on them, a chain
## laid round both (Flex.lay_chain, as the flex tool lays one).
##   - the chain is read round its loop and runs as the 24 turns;
##   - turned by one link's pitch of the 24 (a twelfth of a turn), every link
##     stands exactly where the next one stood, and half that, halfway;
##   - Simulate driven by the 24: the 8 turns 3 times as fast the same way,
##     the links move with them, and nothing meets in 3 turns of the driver
##     (before, its teeth met a link that stood still);
##   - every link that sits on a sprocket is joined to it (Joints.chains_on),
##     and the Tested mark's holding reaches every link from the 24.
## With --file: the same for the model's chains, where Simulate's driver is
## the part the model marks (Simulation.best), or the first sprocket.
extends SceneTree

const Z := Vector3(0, 0, 1)

var _failures: int = 0
var _library: PartLibrary


func _initialize() -> void:
	_run()


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	await process_frame
	await _built()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--file="):
			await _of_file(arg.trim_prefix("--file="))
	print("")
	print("chainrun: every check passed" if _failures == 0 else "chainrun: %d FAILED" % _failures)
	quit(1 if _failures else 0)


# -- built here ---------------------------------------------------------------------

func _built() -> void:
	print("\na chain from a 24 to an 8, built here")
	var world := BrickWorld.new()
	world.library = _library
	world.hold_drawing()
	get_root().add_child(world)
	var held: Dictionary = {}
	# 32523's holes along its local y: turned so they run along z.
	var beam := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
	for x: float in [0.0, 120.0]:
		held[world.add_brick("32523", 71, Transform3D(beam, Vector3(x, 0, -20)))] = true
		world.add_brick("3705", 71, Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)),
			Vector3(x, 0, 0)))
	var big: int = world.add_brick("3648a", 72, Transform3D(Basis.IDENTITY, Vector3(0, 0, 10)))
	var small: int = world.add_brick("3647", 72, Transform3D(Basis.IDENTITY, Vector3(120, 0, 10)))
	var sprockets: Array = []
	for one: Array in [[big, Vector3(0, 0, 10), 12], [small, Vector3(120, 0, 10), 4]]:
		var sprocket := Flex.Sprocket.new()
		sprocket.brick = one[0]
		sprocket.centre = one[1]
		sprocket.axis = Z
		sprocket.links = one[2]
		sprocket.radius = Flex.CHAIN_PITCH * 0.5 / sin(PI / float(sprocket.links))
		sprockets.append(sprocket)
	var laid: Flex.Laid = Flex.lay_chain("chain", sprockets)
	for piece: Dictionary in laid.pieces:
		world.add_brick(str(piece["part"]), 0, piece["at"])
	await _judge("built", world, held, big, 3.0)
	world.queue_free()


# -- a model of one's own -------------------------------------------------------------

func _of_file(path: String) -> void:
	print("\n%s" % path)
	var world := BrickWorld.new()
	world.library = _library
	world.hold_drawing()
	get_root().add_child(world)
	# Its parts as an open places them (restep_probe's _measure), the
	# largest rigid part its base.
	var model: LdrModel = LdrModel.parse(FileAccess.get_file_as_string(path), path.get_file())
	var placed: int = 0
	for item: Variant in model.flatten(_library.parts):
		var placement: LdrModel.Placement = item
		placement.part_id = ModelStore.studio_part(placement.part_id, _library)
		if placement.mirrored:
			Assemblies.unmirror(placement, _library)
		ModelStore.as_moved(placement, _library)
		if not _library.parts.has(placement.part_id):
			continue
		var id: int = world.add_brick(placement.part_id, placement.color_code, placement.transform)
		if id != 0:
			world.get_brick(id).group = placement.group
			world.get_brick(id).unit = placement.unit
			placed += 1
	_check("%s opens (%d parts)" % [path.get_file(), placed], placed > 0)
	await _judge(path.get_file(), world, {}, 0, 0.0)
	world.queue_free()


# -- the checks -------------------------------------------------------------------------

## [param world]'s chains run and are held. [param driver]: the part Simulate
## is driven by, 0 for the model's own mark; [param ratio] what the other
## sprocket turns for a turn of it, 0 for not asked.
func _judge(name: String, world: BrickWorld, held: Dictionary, driver: int, ratio: float) -> void:
	var bricks: Array = world.bricks()
	var sim: Simulation = Simulation.read(bricks, _library, held)
	var model: Mechanism = sim.model
	var running: Array = model.chains.filter(func(chain: Mechanism.Chain) -> bool:
		return chain.sprockets.size() >= 2)
	_check("%s: a chain on two sprockets or more is read (%d chains, %s)" % [name, model.chains.size(),
		model.couplings_said()], not running.is_empty())
	if running.is_empty():
		return
	var chain: Mechanism.Chain = running[0]
	var body: int = model.body_of(driver) if driver != 0 else sim.best()
	if body < 0:
		body = model.body_of(chain.sprockets[0].key)
	var solved: Dictionary = sim.drive(body)
	_check("%s: driven by %s, it turns (%s)" % [name, sim.named_with_parts(body, 2), solved.get("said", "")],
		bool(solved.get("ok", false)))
	_check("%s: the chain runs: its %d links read round one loop, carried by body %d" % [name,
		chain.links.size(), chain.carrier], model.chain_runs(chain) and chain.loop.size() == chain.links.size())
	if not model.chain_runs(chain):
		return
	# A link's pitch of the sprocket it is reckoned by: each link where the
	# next stood. Half of it: halfway between.
	var rate: float = model._chain_rate(chain)
	var pitch_angle: float = 1.0 / absf(chain.per_radian * rate)
	for share: float in [1.0, 0.5]:
		var posed: Dictionary = model.pose(pitch_angle * share)
		# Where the carrier has gone: a part of it, against where it stood.
		var carry := Transform3D.IDENTITY
		var of_carrier: Array = model.bodies.get(chain.carrier, [])
		if not of_carrier.is_empty():
			var one: int = int(of_carrier[0])
			carry = (posed[one] as Transform3D) * (model.rest[one] as Transform3D).affine_inverse()
		var worst: float = 0.0
		var n: int = chain.loop.size()
		var forward: float = signf(chain.per_radian * rate)
		for i: int in n:
			var from: Transform3D = model.rest[chain.loop[i]]
			var to: Transform3D = model.rest[chain.loop[posmod(i + int(forward), n)]]
			var want: Vector3 = carry * from.origin.lerp(to.origin, share)
			worst = maxf(worst, (posed[chain.loop[i]] as Transform3D).origin.distance_to(want))
		_check("%s: turned %s of a link's pitch, every link stands %s the next one's place, to %.4f LDU"
			% [name, "the whole" if share == 1.0 else "half", "at" if share == 1.0 else "halfway to", worst],
			worst < 0.01)
	if ratio > 0.0:
		var other: Mechanism.Gear = chain.sprockets[1] if model.body_of(chain.sprockets[0].key) == body \
			else chain.sprockets[0]
		var got: float = float(sim.rates.get(model.body_of(other.key), 0.0))
		_check("%s: the other sprocket turns %.4f of the driver's turn, the same way (%.0f by their links)"
			% [name, got, ratio], absf(got - ratio) < 1e-4)
	var moving: Dictionary = {}
	for key: Variant in sim.moving:
		moving[int(key)] = true
	_check("%s: Simulate moves its %d links with the sprockets" % [name, chain.links.size()],
		chain.links.all(func(key: int) -> bool: return moving.has(key)))
	sim.begin_stops(3.0)
	var since: int = Time.get_ticks_msec()
	while not sim.stops_step(100.0) and Time.get_ticks_msec() - since < 600000:
		await process_frame
	var pair: Array = sim.meeting_pair()
	_check("%s: in 3 turns of the driver nothing meets (%s; checked to %.2f turns)" % [name,
		"none" if pair.is_empty() else "#%d %s meets #%d %s at %.3f turns" % [pair[0],
		world.get_brick(int(pair[0])).part_id, pair[1], world.get_brick(int(pair[1])).part_id,
		float(sim.meets.get("turns", 0.0))], sim.checked.y], pair.is_empty())
	# Held: each link on a sprocket joined to it, and every link reached.
	var entries: Array = []
	for brick: BrickWorld.Brick in bricks:
		entries.append([brick.id, brick.transform, _library.mesh_for(brick.part_id), brick.part_id,
			Assemblies.path_of(brick)])
	var on: Dictionary = Joints.chains_on(entries, _library)
	var sprocket_keys: Array = chain.sprockets.map(func(gear: Mechanism.Gear) -> int: return gear.key)
	var seated: int = 0
	for key: int in chain.links:
		if on.has(key):
			seated += 1
	_check("%s: %d of its %d links sit on a sprocket, each joined to it (%s)" % [name, seated,
		chain.links.size(), sprocket_keys.filter(func(key: int) -> bool: return on.has(key))],
		seated >= 2 and sprocket_keys.any(func(key: int) -> bool: return on.has(key)))
	var lattice := BrickLattice.new()
	lattice.keeps_columns = false
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	for brick: BrickWorld.Brick in bricks:
		var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
		if mesh != null:
			lattice.occupy_boxes(brick.id, builder.boxes_for(mesh, brick.transform))
	builder.free()
	var holding: Dictionary = {}
	await Tested.holds_into(holding, bricks, lattice, _library)
	var near: Dictionary = holding["near"]
	var reached: Dictionary = {int(sprocket_keys[0]): true}
	var queue: Array = [int(sprocket_keys[0])]
	while not queue.is_empty():
		var here: int = queue.pop_back()
		for next: Variant in (near.get(here, {}) as Dictionary):
			if not reached.has(int(next)):
				reached[int(next)] = true
				queue.append(int(next))
	var held_links: int = chain.links.filter(func(key: int) -> bool: return reached.has(key)).size()
	_check("%s: the Tested mark's holding reaches %d of the %d links from the sprocket" % [name, held_links,
		chain.links.size()], held_links == chain.links.size())


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
