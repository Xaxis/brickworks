## Simulate checks where parts meet over the turns asked, not the cycle alone
## (reds16). ideas7's tellurion turns its Lid once in 24 turns of its Crank
## (the cycle Simulate checks) and its Moon 17 times in 30, carried round on
## the Lid's arm: the Moon is back where it began only after 120 turns, and
## simulate_mechanism said "nothing meets over 24 turns" when 96 and 240 were
## asked. Its Moon is a disc with a globe on its rim, so the globe's path
## round the Lid's line is a loop-the-loop that the second year does not
## retrace. A 1 x 1 round plate (the post) stood at the globe's height just
## outside where the globe is on a turn of the second year, the one nearest 30
## that nothing at that height came near in the first (each part's reach
## across the floor, every 0.04 turns), into the globe by OVERLAP:
##   - the cycle is 24 turns of Crank;
##   - swept over the cycle, nothing meets the post; swept over 48 turns the
##     Moon meets it just short of that turn, and nothing met it before;
##   - over MCP, simulate_mechanism with no turns= says nothing meets over 24
##     turns of the cycle; with turns=48, MEETS at that turn, the Moon's part
##     and the post (6141) by number; the tellurion alone, turns=48: nothing
##     meets over 48 turns (not "of the cycle").
##
##   godot --headless --path . --script src/dev/simturns_probe.gd
extends SceneTree

const MODEL := "res://tests/fixtures/simturns/tellurion.ldr"
## The post: a 1 x 1 round plate.
const POST := "6141"
## The turns asked, and the second year's turns the post may stand at (the
## one nearest 30 that is clear).
const ASKED := 48.0
const FROM := 25.0
const TO := 46.0
## Crank turns between the first year's samples; how far the post reaches
## into the globe where it stands, and clear of everything at its height over
## the first year, LDU.
const SAMPLE := 0.005
const OVERLAP := 6.0
const CLEAR := 3.0

## The turn the post stands at.
var _at: float = 30.0
## The globe's part number, as simulate_mechanism names it.
var _globe: String = ""

var _failures: int = 0
var _library: PartLibrary
var _main: Node
var _socket: CommandSocket
var _next: int = 0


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
	var post: Transform3D = _sweeps()
	if post != Transform3D():
		await _over_mcp(post)
	print("\nsimturns: %s (%d failed)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	if _main != null:
		_main.queue_free()
		await process_frame
	quit(0 if _failures == 0 else 1)


# -- Simulation alone, as sweepfast_probe reads it -------------------------------------


## [param path]'s parts in a world of their own, and [param extra] ([part,
## colour, Transform3D] each) after: [world, builder, the last part's id].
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


func _driven(made: Array) -> Simulation:
	var world: BrickWorld = made[0]
	var sim: Simulation = Simulation.read(world.bricks(), _library, {})
	sim.hold_with(world, made[1], null)
	var body: int = sim.marked()
	if body >= 0:
		sim.drive(body)
	return sim


func _swept(sim: Simulation, span: float) -> void:
	sim.begin_stops(span)
	while not sim.stops_step(50.0):
		pass


func _met(sim: Simulation, met: Dictionary) -> String:
	if met.is_empty():
		return "none"
	return "#%d meets #%d at %s" % [int(met["key"]), int(met["other"]), Simulation.angle(float(met["turns"]))]


## The post's place (just outside the Moon's globe at turn [member _at]),
## after the sweeps; the identity when it cannot be had.
func _sweeps() -> Transform3D:
	print("\nthe tellurion, swept in Simulation")
	var plain: Simulation = _driven(_bricks(MODEL))
	var cycle: float = plain.cycle()
	_check("its cycle is 24 turns of %s (%s)" % [plain.names.get(plain.driver, "?"), Simulation.figure(cycle)],
		absf(cycle - 24.0) < 0.01 and str(plain.names.get(plain.driver, "")) == "Crank")
	# The Moon's topmost part (its globe), and the Lid's line it is carried
	# round: every line here stands upright, so a part's band of height
	# stays as it is built and only its place across the floor moves.
	var lid: int = plain.body_named("Lid")
	var lid_joint: Mechanism.Joint = plain.model.joint_of(lid) if lid >= 0 else null
	if lid_joint == null:
		_check("the Lid (%d) turns on a joint" % lid, false)
		return Transform3D()
	var axis := Vector2(lid_joint.point.x, lid_joint.point.z)
	# The globe: of the moving parts furthest out from the Lid's line (the
	# Moon disc's rim, a stud's width either way), the one standing highest.
	var out_of: Dictionary = {}
	var furthest: float = 0.0
	for part: int in plain.moving:
		var piece: Mechanism.Piece = plain.model.parts.get(part)
		if piece == null:
			continue
		var middle: Vector3 = (plain.model.rest[part] as Transform3D) * piece.mesh.bounds.get_center()
		out_of[part] = Vector2(middle.x, middle.z).distance_to(axis)
		furthest = maxf(furthest, float(out_of[part]))
	var key: int = -1
	# The world stands y up (LdrModel turns LDraw's y down over).
	var top: float = -INF
	for part: int in out_of:
		if float(out_of[part]) < furthest - 10.0:
			continue
		var box: AABB = (plain.model.rest[part] as Transform3D) * (plain.model.parts[part] as Mechanism.Piece).mesh.bounds
		if box.end.y > top:
			top = box.end.y
			key = part
	_check("the Moon's globe (#%d %s) is carried round the Lid's line, %s LDU out, on the Moon (%s)" % [key,
		(plain.model.parts[key] as Mechanism.Piece).part.get_basename() if key >= 0 else "?",
		Simulation.figure(snappedf(furthest, 0.1)), plain.names.get(plain.model.body_of(key), "?") if key >= 0 else "?"],
		key >= 0 and absf(lid_joint.way.normalized().y) > 0.99)
	if key < 0:
		return Transform3D()
	_globe = (plain.model.parts[key] as Mechanism.Piece).part.get_basename()
	var globe: AABB = (plain.model.rest[key] as Transform3D) * (plain.model.parts[key] as Mechanism.Piece).mesh.bounds
	var post_mesh: Lbm.PartMesh = _library.mesh_for(POST)
	# The post's band: the middle of the globe's height, where only the globe
	# of the Moon is (its disc and plates are lower).
	var band := Vector2(globe.get_center().y - post_mesh.bounds.size.y * 0.5,
		globe.get_center().y + post_mesh.bounds.size.y * 0.5)
	var post_reach: float = maxf(post_mesh.bounds.size.x, post_mesh.bounds.size.z) * 0.5
	# Every moving part reaching into that band, with its reach across the
	# floor from its middle; and where each is over the first year.
	var near: Array[int] = []
	var reach: Dictionary = {}
	for part: int in plain.moving:
		var piece: Mechanism.Piece = plain.model.parts.get(part)
		if piece == null:
			continue
		var box: AABB = (plain.model.rest[part] as Transform3D) * piece.mesh.bounds
		if box.position.y <= band.y and box.end.y >= band.x:
			near.append(part)
			reach[part] = maxf(piece.mesh.bounds.size.x, piece.mesh.bounds.size.z) * 0.5
	var path := PackedVector2Array()
	var reaches := PackedFloat32Array()
	var steps: int = int(ceilf(cycle / SAMPLE))
	for n: int in steps + 1:
		var pose: Dictionary = plain.placed(minf(n * SAMPLE, cycle))
		for part: int in near:
			if not pose.has(part):
				continue
			var at: Vector3 = (pose[part] as Transform3D) * (plain.model.parts[part] as Mechanism.Piece).mesh.bounds.get_center()
			path.append(Vector2(at.x, at.z))
			reaches.append(float(reach[part]))
	var globe_reach: float = float(reach.get(key, maxf(globe.size.x, globe.size.z) * 0.5))
	# On each turn of the second year: the post just outside the globe, on
	# the line out from the Lid's, into it by OVERLAP; kept the turn nearest
	# 30 where nothing in the band came within CLEAR of it in the first year.
	var chosen: float = -1.0
	var best: float = -INF
	var clearest: float = -INF
	var clearest_at: float = FROM
	var turn: float = FROM
	while turn <= TO + 1e-6:
		var c3: Vector3 = (plain.placed(turn)[key] as Transform3D) * (plain.model.parts[key] as Mechanism.Piece).mesh.bounds.get_center()
		var c := Vector2(c3.x, c3.z)
		var q: Vector2 = c + (c - axis).normalized() * (globe_reach + post_reach - OVERLAP)
		var clear: float = INF
		for n: int in path.size():
			clear = minf(clear, q.distance_to(path[n]) - reaches[n] - post_reach)
		if clear > clearest:
			clearest = clear
			clearest_at = turn
		if clear > CLEAR and (chosen < 0.0 or absf(turn - 30.0) < absf(chosen - 30.0)):
			chosen = turn
			best = clear
		turn += 0.05
	_at = chosen if chosen >= 0.0 else clearest_at
	best = best if chosen >= 0.0 else clearest
	var c3_at: Vector3 = (plain.placed(_at)[key] as Transform3D) * (plain.model.parts[key] as Mechanism.Piece).mesh.bounds.get_center()
	var c_at := Vector2(c3_at.x, c3_at.z)
	var q_at: Vector2 = c_at + (c_at - axis).normalized() * (globe_reach + post_reach - OVERLAP)
	_check(("a turn of the second year where the Moon's globe (#%d) reaches a place nothing reached in the "
		+ "first: turn %s, the post %s LDU into the globe and %s LDU clear of all %d parts in its band over "
		+ "the first year (%d places)") % [key, Simulation.figure(_at), Simulation.figure(OVERLAP),
		Simulation.figure(snappedf(best, 0.1)), near.size(), path.size()], best > CLEAR)
	var there := Vector3(q_at.x, (band.x + band.y) * 0.5, q_at.y)
	var post := Transform3D(Basis.IDENTITY, there - post_mesh.bounds.get_center())
	var cycle_made: Array = _bricks(MODEL, [[POST, 4, post]])
	var over_cycle: Simulation = _driven(cycle_made)
	_swept(over_cycle, cycle)
	_check("swept over the cycle (%s turns), nothing meets the post: on %s, back %s" % [
		Simulation.figure(over_cycle.checked.y), _met(over_cycle, over_cycle.meets),
		_met(over_cycle, over_cycle.meets_back)], over_cycle.meets.is_empty() and over_cycle.meets_back.is_empty()
		and absf(over_cycle.checked.y - cycle) < 1e-3)
	var asked_made: Array = _bricks(MODEL, [[POST, 4, post]])
	var over_asked: Simulation = _driven(asked_made)
	_swept(over_asked, ASKED)
	var met: Dictionary = over_asked.meets
	var brick: int = asked_made[2]
	var other: int = -1
	if not met.is_empty():
		other = int(met["other"]) if int(met["key"]) == brick else int(met["key"]) \
			if int(met["other"]) == brick else -1
	_check("swept over %s turns, the globe (#%d) meets the post (#%d) just short of turn %s: %s" % [
		Simulation.figure(ASKED), other, brick, Simulation.figure(_at), _met(over_asked, met)], not met.is_empty()
		and float(met["turns"]) > _at - 1.0 and float(met["turns"]) <= _at + Simulation.MEET_TO
		and other == key)
	return post


# -- over MCP, as a session asks ---------------------------------------------------------


func _over_mcp(post: Transform3D) -> void:
	print("\nsimulate_mechanism over MCP")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: Variant = _main.get("_playback")
	if playback != null:
		playback.stop()
	_socket = CommandSocket.new()
	_socket.assistant = _main.get("_assistant")
	_socket.app = _main
	_main.add_child(_socket)
	await process_frame
	var text: String = FileAccess.get_file_as_string(MODEL)
	var lines: PackedStringArray = text.split("\n")
	var second: int = -1
	for n: int in range(1, lines.size()):
		if lines[n].begins_with("0 FILE "):
			second = n
			break
	lines.insert(second, "1 4 %s %s.dat" % [LdrModel._line_numbers(post), POST])
	DirAccess.make_dir_recursive_absolute(ModelStore.SAVE_DIR)
	_write(ModelStore.SAVE_DIR + "probe simturns.ldr", text)
	_write(ModelStore.SAVE_DIR + "probe simturns post.ldr", "\n".join(lines))
	if not await _open("probe simturns post"):
		return
	var said: String = await _say("simulate_mechanism", {})
	print("    no turns=:\n      %s" % said.replace("\n", "\n      "))
	_check("with no turns=, nothing meets over the cycle: \"%s\"" % _line_of(said, "Range"),
		said.contains("nothing meets over 24 turns of the cycle") and not said.contains("MEETS"))
	said = await _say("simulate_mechanism", {"turns": ASKED})
	print("    turns=%s:\n      %s" % [Simulation.figure(ASKED), said.replace("\n", "\n      ")])
	var found: RegExMatch = RegEx.create_from_string("MEETS: at ([0-9.]+) turns of Crank's turn, (.*) meets (.*), ").search(said)
	var at: float = float(found.get_string(1)) if found != null else -1.0
	var who: String = (found.get_string(2) + " | " + found.get_string(3)) if found != null else ""
	_check("with turns=%s, MEETS at %s turns, the globe (%s) and the post (%s): %s" % [Simulation.figure(ASKED),
		Simulation.figure(at), _globe, POST, who], at > _at - 1.0 and at <= _at + 0.01
		and who.contains(" %s)" % POST) and who.contains(" %s)" % _globe))
	if not await _open("probe simturns"):
		return
	said = await _say("simulate_mechanism", {"turns": ASKED})
	print("    the tellurion alone, turns=%s:\n      %s" % [Simulation.figure(ASKED), said.replace("\n", "\n      ")])
	_check("the tellurion alone, turns=%s: \"%s\"" % [Simulation.figure(ASKED), _line_of(said, "Range")],
		said.contains("nothing meets over 48 turns.") and not said.contains("MEETS"))


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _line_of(text: String, begins: String) -> String:
	for line: String in text.split("\n"):
		if line.begins_with(begins):
			return line
	return "(no %s line)" % begins


func _open(name: String) -> bool:
	var opened: String = await _say("open_model", {"name": name, "discard_changes": true})
	for _n: int in 600:
		await process_frame
		var store: Variant = _main.get("_store")
		var world: Variant = _main.get("_world")
		if store != null and (store as ModelStore).awaited.is_empty() and world != null \
				and (world as BrickWorld).brick_count() > 0:
			break
	_check("%s opens: %s" % [name, opened.get_slice("\n", 0)], opened.begins_with("Opened"))
	for _n: int in 30:
		await process_frame
	var playback: Variant = _main.get("_playback")
	if playback != null and (playback as BuildPlayback).is_playing():
		(playback as BuildPlayback).stop()
	return opened.begins_with("Opened")


func _say(tool: String, arguments: Dictionary) -> String:
	_next += 1
	var answer: Variant = await _socket.answer_rpc({"jsonrpc": "2.0", "id": _next,
		"method": "tools/call", "params": {"name": tool, "arguments": arguments}})
	var text: String = ""
	for block: Dictionary in ((answer as Dictionary).get("result", {}) as Dictionary).get("content", []):
		text += str(block.get("text", ""))
	var job: RegExMatch = RegEx.create_from_string("^Started job (\\d+)").search(text)
	if job != null and tool != "job":
		for _n: int in 600:
			var polled: String = await _say("job", {"id": int(job.get_string(1))})
			if not polled.contains(" is still going"):
				return polled
	return text
