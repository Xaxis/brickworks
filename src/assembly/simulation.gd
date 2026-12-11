## A model's mechanism, read for Tools, Simulate mechanism and for a session's
## simulate_mechanism: what turns from a driver, how fast, which of it goes
## round once in how many turns of what, and the frames of its cycle for the
## balance. Phase P1b of docs/MECHANISMS.md, with P1c's period readout.
##
## A thin layer over [Mechanism], which reads the bodies, joints and gears
## off the parts and solves them. This names what it found the way a person
## and a session know it: a body by the sub-assembly its parts are in
## ("Earth", "Mars arm"), else by its gear and part numbers ("the 24 tooth
## gear #7"). Pure, as Mechanism is: it reads the bricks it is given and
## changes none of them. The panel poses a copy of what it says
## (BrickWorld.set_drawn), and the renderer a copy of its own.
##
## What turns is read against the base: the baseplate, when there is one,
## and everything standing on its studs (in a socket or not: a turntable's
## base resting on a plate is held with it), else the largest rigid part.
## Periods are counted in that frame, the sidereal one: a planet's arm goes
## round once against the base in that many turns of the reference.
##
## Where the motion stops ([method begin_stops], docs/MECHANISMS.md section
## 39): the first turn of the driver where a moving part meets another, by
## their exact shapes, over the whole cycle; how far the driver goes either
## way (its range), as far as what meets and its loop's closing let it; and
## where a motor that turns it stalls, its torque against the weight it
## lifts through the train.
class_name Simulation
extends RefCounted

## Sidereal orbital periods, days: NASA's planetary fact sheets
## (nssdc.gsfc.nasa.gov/planetary/factsheet), and the Moon's sidereal month.
## A body named after one is compared with its real period, when the
## reference is named after one too ("Mars: 1.96 Earth years; real 1.8808").
const PERIODS := {"mercury": 87.969, "venus": 224.701, "earth": 365.256, "moon": 27.3217,
	"mars": 686.980, "jupiter": 4332.589, "saturn": 10759.22, "uranus": 30685.4,
	"neptune": 60189.0, "pluto": 90560.0}

## A sub-assembly named with one of these is the driver unless another is
## picked: what the model marks as what a hand or a motor turns.
const MARKS := ["crank", "driver", "drive", "motor", "handle"]
## A sub-assembly named with one of these words is held still with the
## base: a frame held to the rest by what the parts do not record (friction,
## a part the reader misses), named so by a person or a session.
const BASES := ["base", "frame", "stand", "chassis"]

## The motors a model is driven from, by part (every number the catalogue
## has for one, its case with and without its cable): [what it is called,
## its torque stalled (N·cm), its speed with no load (rpm), the volts both
## are at, its hub]. A motor's output turns in its case ([method
## split_output]): the axle hole in its face, or for a hub the round disc
## LEGO calls "rotating disc with crosshole and building interface", whose
## axle hole and four pin holes turn together (and the cross hole through to
## the back of a SPIKE Prime motor). The hub is [the middle of its face, its
## radius], LDU in the part's own frame (u9363's and u9534's, the hub LDraw
## draws at 0 -50 0); [] for an output that is its axle hole alone.
##
## Power Functions and 9 V: Philippe Hurbain's measurements at 9 V
## (philohome.com/motors/motorcomp.htm; stalled torque there is "VERY
## imprecise", read off the most weight each lifted).
##
## The angular motors: LEGO Education's technical specification sheets for
## the Technic large (45602), medium (45603) and small (45607) angular
## motors, "all performance data is based on a 7.2V power supply" (5 V for
## the small, SPIKE Essential's): stalled 25, 18 and 5 N·cm, with no load
## 175, 185 and 110 rpm. Hurbain measured the large and the medium at 9 V,
## 33.5 N·cm and 213 rpm, 13.5 N·cm and 228 rpm. The maker's are taken for
## the SPIKE Prime and Robot Inventor motors, at their hub's own 7.2 V (its
## battery); Hurbain's 9 V for the dark grey large motor (69730, 88017),
## which is in Control+ sets, on the Technic hub's six AA cells. The
## medium's grey one is Robot Inventor's (51515), and is taken at 7.2 V too.
##
## Powered Up L (22169, 88013) and XL (22172, 88014), the simple medium
## linear motor (21980, 45303, WeDo 2.0's) and Boost's medium linear motor
## (26913, 88008): Hurbain's at 9 V, their hubs' six cells; LEGO publishes
## none for them. Each one's stall he extrapolated, its thermistor cutting
## it off first (the simple medium's at about half its stall current).
##
## The Powered Up train motor (88011, 28740) has no LDraw part, so no
## model can hold one.
const MOTORS := {
	"58120c01": ["Power Functions M motor", 11.0, 405.0, 9.0, []],
	"58120": ["Power Functions M motor", 11.0, 405.0, 9.0, []],
	"99499c01": ["Power Functions L motor", 18.0, 390.0, 9.0, []],
	"99499": ["Power Functions L motor", 18.0, 390.0, 9.0, []],
	"58121c01": ["Power Functions XL motor", 40.0, 220.0, 9.0, []],
	"58121": ["Power Functions XL motor", 40.0, 220.0, 9.0, []],
	"87577": ["Power Functions E-motor", 3.4, 780.0, 9.0, []],
	"47154c01": ["9 V geared motor", 6.0, 460.0, 9.0, []],
	"71427": ["9 V mini-motor", 6.0, 360.0, 9.0, []],
	# The first 9 V Technic motor, ungeared (2838c01, moved to 74569p01):
	# Hurbain's at 9 V, 4100 rpm with no load, 0.72 N·cm stalled.
	"74569p01": ["9 V Technic motor", 0.72, 4100.0, 9.0, []],
	"2838c01": ["9 V Technic motor", 0.72, 4100.0, 9.0, []],
	# spike motors
	"54675c01": ["SPIKE Prime large angular motor", 25.0, 175.0, 7.2, [Vector3(0, 50, 0), 29.0]],
	"54675": ["SPIKE Prime large angular motor", 25.0, 175.0, 7.2, [Vector3(0, 50, 0), 29.0]],
	"69730c01": ["Technic large angular motor", 33.5, 213.0, 9.0, [Vector3(0, 50, 0), 29.0]],
	"69730": ["Technic large angular motor", 33.5, 213.0, 9.0, [Vector3(0, 50, 0), 29.0]],
	"54696p01c01": ["SPIKE Prime medium angular motor", 18.0, 185.0, 7.2, [Vector3(0, 50, 0), 29.0]],
	"54696p01": ["SPIKE Prime medium angular motor", 18.0, 185.0, 7.2, [Vector3(0, 50, 0), 29.0]],
	"54696p02c01": ["Technic medium angular motor", 18.0, 185.0, 7.2, [Vector3(0, 50, 0), 29.0]],
	"54696p02": ["Technic medium angular motor", 18.0, 185.0, 7.2, [Vector3(0, 50, 0), 29.0]],
	"68488c01": ["SPIKE Essential small angular motor", 5.0, 110.0, 5.0, [Vector3(0, 50, 0), 29.0]],
	"68488": ["SPIKE Essential small angular motor", 5.0, 110.0, 5.0, [Vector3(0, 50, 0), 29.0]],
	"22169c01": ["Powered Up L motor", 26.0, 315.0, 9.0, []],
	"22169": ["Powered Up L motor", 26.0, 315.0, 9.0, []],
	"22172c01": ["Powered Up XL motor", 22.0, 330.0, 9.0, []],
	"22172": ["Powered Up XL motor", 22.0, 330.0, 9.0, []],
	"21980c01": ["Powered Up simple medium linear motor", 11.0, 380.0, 9.0, []],
	"21980": ["Powered Up simple medium linear motor", 11.0, 380.0, 9.0, []],
	"26913c01": ["Powered Up medium linear motor (Boost)", 9.5, 255.0, 9.0, []],
	"26913": ["Powered Up medium linear motor (Boost)", 9.5, 255.0, 9.0, []],
	# end spike motors
}
## How far behind a hub's face its pin holes reach, LDU: a Technic hole's
## depth.
const HUB_DEPTH := 20.0
## The angular motors' hub as a part of its own (u9363, moved to u9363p01,
## and u9363p02), and where its face is in its own frame: a motor drawn in
## its pieces ([method motors_in]).
const HUBS := ["u9363", "u9363p01", "u9363p02"]
const HUB_ALONE := [Vector3.ZERO, 29.0]

## A body turns when its rate is more than this, in turns of the driver's.
const STILL := 1e-6
## A cycle is at most this many turns of the driver.
const MOST_TURNS := 10000.0

var model: Mechanism
var library: PartLibrary
## Body -> its name, said the way the person and a session know it.
var names: Dictionary = {}
## Body -> its parts' brick ids.
var keys_of: Dictionary = {}
## Body -> true: named by what it is, its part ([method _parts_name]), which
## says its number already ([method named_with_parts]).
var _by_parts: Dictionary = {}
## "the baseplate and what stands on it" or "the largest rigid part".
var base_said: String = ""
## The body that drives, -1 for none.
var driver: int = -1
## What Mechanism.solve said for it.
var solved: Dictionary = {}
## Body -> turns against the base for one turn of the driver, about its own
## line read one way for every body ([method axis_of]): the same sign as the
## driver's turns the same way round, on a parallel line.
var rates: Dictionary = {}
## The bodies that turn, fastest first, the ground and the driver left out.
var turning: Array = []
## Brick ids of the parts that move: every part not on the ground.
var moving: Array = []
## The driver taken hold of as a drag takes it (docs/MECHANISMS.md, section
## 27), its gears turned by this reading (its ground the base): set where
## the driver closes a loop that moves what this reading has no equation
## for, a pinion's rack, a crank's rod and slider, or where this reading
## locks and the loop does not. Every pose and rate is then Grab's. Null
## for a gear train, which a drag turns by this reading's rates, and for a
## driver a drag does not turn on its own line: the gear reading's poses
## are drawn.
var grab: Grab = null
## Why Grab's model is not drawn, "" when it is or nothing was asked.
var grab_note: String = ""
## What Grab reads it in ([method hold_with]): null for a read of bricks alone.
var world: BrickWorld = null
var builder: Builder = null
var bodies: Bodies = null
## The baseplate's ids, as the reading was given them.
var scenery_ids: Dictionary = {}
## Body -> how a loop moves it that is not a steady turn, for one turn of the
## driver: {"slide": LDU on along its line, "stroke": LDU back and forth,
## "rock": degrees either way}.
var travels: Dictionary = {}
## Grab's degrees for a turn of the driver here: its line may run the other way.
var _grab_sign: float = 1.0
## Body -> a drag holding it on a joint this reading has no equation for (a
## hinge, a click hinge, a clip on a bar, a stud), or null where a drag does
## not turn it: read once a body is asked about ([method can_drive]).
var _drags: Dictionary = {}
## The joint readings whose universal joints this reading has taken in.
var _universals_from: Dictionary = {}
## Each motor's brick id -> its part, and each body a motor turns -> the
## motor's brick id.
var motors: Dictionary = {}
var motored: Dictionary = {}


## Read the mechanism in [param bricks] (BrickWorld.Brick), the parts in
## [param scenery] (id -> true: the baseplate) holding everything on their
## studs still. Names come from each brick's sub-assembly.
static func read(bricks: Array, from: PartLibrary, scenery: Dictionary = {}) -> Simulation:
	var out := Simulation.new()
	out.library = from
	out.scenery_ids = scenery
	var list: Array = []
	var held: Array = []
	var named_base: bool = false
	var labels: Dictionary = {}   ## brick id -> its sub-assembly's name
	var framed: Dictionary = {}   ## brick id -> true: in a sub-assembly named as the frame
	var pieces: Dictionary = {}   ## a motor drawn in its pieces: its hub's id -> the others'
	var motor_parts: Dictionary = Simulation.motors_in(bricks, from, pieces)
	for item: Variant in bricks:
		var brick: BrickWorld.Brick = item
		var mesh: Lbm.PartMesh = from.mesh_for(brick.part_id)
		if mesh == null:
			continue
		var path: String = Assemblies.path_of(brick)
		var label: String = Assemblies.label(path) if not path.is_empty() else ""
		labels[brick.id] = label
		var entry: Dictionary = {"key": brick.id, "part": brick.part_id, "at": brick.transform, "mesh": mesh}
		var motor_part: String = str(motor_parts.get(brick.id, ""))
		if not motor_part.is_empty():
			var split: Array = Simulation.split_output(mesh, HUB_ALONE if pieces.has(brick.id)
				else (MOTORS[motor_part] as Array)[4])
			if not (split[1] as Dictionary).is_empty():
				out.motors[brick.id] = motor_part
				entry["mesh"] = split[0]
				entry["output"] = split[1]
				entry["joined"] = pieces.get(brick.id, [])
		list.append(entry)
		if scenery.has(brick.id):
			held.append(brick.id)
		elif Simulation.names_a_base(label):
			named_base = true
			framed[brick.id] = true
	if framed.is_empty():
		out.model = Mechanism.build(list, held)
	else:
		out.model = Mechanism.build(list, Simulation._frame_held(list, held, framed, from))
	if held.is_empty():
		out.base_said = "the largest rigid part"
	else:
		out.base_said = "the baseplate and what stands on its studs" if not scenery.is_empty() \
			else "what is held on it"
		if named_base:
			out.base_said += ", with the sub-assemblies named as its frame"
	out._base_head = out.base_said
	out._say_roots()
	out._name_bodies(labels)
	out._find_motors()
	return out


## [member base_said] with the pieces that stand apart from the base, each on
## a frame of its own.
func _say_roots() -> void:
	base_said = _base_head
	if not model.roots.is_empty():
		base_said += "; %s apart from it, %s" % [
			"a piece" if model.roots.size() == 1 else "%d pieces" % model.roots.size(),
			"held by its largest part" if model.roots.size() == 1 else "each held by its largest part"]


var _base_head: String = ""


## The motor [param part_id] is, its key in [constant MOTORS], or "". A
## model file's own copy of a motor is that motor: read as the part
## (Mechanism.reads_as), or named for it where its drawing differs. 42114's
## and 42131's large angular motors are each a cable's end, "42114 - 69730",
## LDCad's, its case drawn without the stub the cable's path draws on: not
## alike enough to be read as the part (CustomParts.copy_of), and its output
## where the motor's is ([method split_output] finds it there, or none).
static func motor_of(from: PartLibrary, part_id: String) -> String:
	var made: String = Mechanism.reads_as(part_id)
	if MOTORS.has(made):
		return made
	var named: String = CustomParts.named_for(from, part_id) if from != null else ""
	return named if MOTORS.has(named) else ""


## The motors among [param bricks] (BrickWorld.Brick): brick id -> its key
## in [constant MOTORS]. A motor's own part ([method motor_of]), or one drawn
## in its pieces: a sub-model named for a motor with a hub, holding its
## case's pieces and its hub (42114's steering motor, "69730": u9367, u9368,
## u9390 and u9391, and the hub u9363p01), keyed by its hub, which turns in
## the pieces as one case. Into [param pieces], each such hub's id -> its
## case's pieces' ids.
static func motors_in(bricks: Array, from: PartLibrary, pieces: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	var drawn: Dictionary = {}   ## the sub-model's path -> [motor, its hub's id, its pieces' ids]
	# Each part number and each sub-model asked once: Orthanc's 10,101 parts
	# are a few hundred numbers in a few dozen sub-models, and asking each
	# part held Wiring's read at 57 ms (wfix2).
	var made_of: Dictionary = {}   ## part id -> its key in MOTORS, or ""
	var drawn_at: Dictionary = {}  ## a part's path -> [the drawn motor's sub-model, its key], or []
	for item: Variant in bricks:
		var brick: BrickWorld.Brick = item
		var made: Variant = made_of.get(brick.part_id)
		if made == null:
			made = Simulation.motor_of(from, brick.part_id)
			made_of[brick.part_id] = made
		if not (made as String).is_empty():
			out[brick.id] = made
			continue
		var path: String = Assemblies.path_of(brick)
		var found: Variant = drawn_at.get(path)
		if found == null:
			found = Simulation.drawn_motor_at(path)
			drawn_at[path] = found
		if (found as Array).is_empty():
			continue
		var at: String = (found as Array)[0]
		if not drawn.has(at):
			drawn[at] = [(found as Array)[1], -1, []]
		if brick.part_id in HUBS and int(drawn[at][1]) < 0:
			drawn[at][1] = brick.id
		else:
			(drawn[at][2] as Array).append(brick.id)
	for at: String in drawn:
		var it: Array = drawn[at]
		if int(it[1]) >= 0:
			out[int(it[1])] = it[0]
			pieces[int(it[1])] = it[2]
	return out


## The outermost sub-model on [param path] named for a motor drawn in its
## pieces, and that motor's key in [constant MOTORS]: [its path, the key],
## or [] for none.
static func drawn_motor_at(path: String) -> Array:
	var steps: PackedStringArray = path.split("/", false)
	for n: int in steps.size():
		var named: String = steps[n].get_slice("#", 0).trim_suffix(".dat")
		named = named.substr(named.rfind(" - ") + 3) if named.contains(" - ") else named
		if MOTORS.has(named) and not ((MOTORS[named] as Array)[4] as Array).is_empty():
			return ["/".join(steps.slice(0, n + 1)), named]
	return []


## A motor's [param mesh] split into its case and its output, which turns in
## it ([member Mechanism.Piece.output]): [the case's Lbm.PartMesh, {"mesh":
## the output's holes, "point", "way": its line}], the second empty when no
## output is found. Read as drawn, the output is keyed to the case and
## stands still. The output is the axle holes on the line through its face's
## axle hole, either way along it (a SPIKE Prime motor's cross hole through
## to its back), and with [param hub] ([constant MOTORS]) every hole in the
## hub's face: those within its radius of the line, facing out along it, no
## further behind the face than [constant HUB_DEPTH]. The motor's other
## holes, all round it, are its case's, by which it is held.
static func split_output(mesh: Lbm.PartMesh, hub: Array) -> Array:
	var face_at: Vector3 = hub[0] if not hub.is_empty() else Vector3.INF
	var face: Lbm.Connector = null
	for connector: Lbm.Connector in mesh.connectors:
		if connector.kind != "axle_hole":
			continue
		if face == null or (not hub.is_empty() and connector.position.distance_to(face_at)
				< face.position.distance_to(face_at)):
			face = connector
	if face == null or (not hub.is_empty() and face.position.distance_to(face_at) > 1.0):
		return [mesh, {}]
	var point: Vector3 = face.position
	var way: Vector3 = face.axis.normalized()
	var radius: float = float(hub[1]) if not hub.is_empty() else 0.0
	var case := Lbm.PartMesh.new()
	case.bounds = mesh.bounds
	case.boxes = mesh.boxes
	case.sockets = mesh.sockets
	case.cell_ldu = mesh.cell_ldu
	var holes := Lbm.PartMesh.new()
	holes.bounds = mesh.bounds
	for connector: Lbm.Connector in mesh.connectors:
		var middle: Vector3 = connector.position + connector.axis * connector.length * 0.5
		var along: float = (middle - point).dot(way)
		var across: float = ((middle - point) - way * along).length()
		var turns: bool = connector.kind == "axle_hole" \
			and Mechanism._same_line(point, way, connector.position, connector.axis.normalized())
		if radius > 0.0 and not Mechanism._hole_kind(connector).is_empty() \
				and absf(connector.axis.normalized().dot(way)) > 0.99 and across <= radius \
				and along <= 1.0 and along >= -HUB_DEPTH - 1.0:
			turns = true
		(holes if turns else case).connectors.append(connector)
	return [case, {"mesh": holes, "point": point, "way": way}]


## The bodies the motors turn: each one's output's ([method
## Mechanism.output_body]).
func _find_motors() -> void:
	motored.clear()
	for key: int in motors:
		var body: int = model.output_body(key)
		if body >= 0:
			motored[body] = key


## What a frame named so holds still, with [param held] (the baseplate's):
## each body of [param framed] parts as the parts join them, but a body held
## to the frame only by a pin or an axle the frame lists, which turns in it
## with what is on it. The telescope's Stand lists the friction pin its
## tilt chain's idler is read fixed to (docs/MECHANISMS.md, section 27):
## held whole, the frame held the idler, and the chain read locked. Nor a
## body that turns on a joint the parts record: the name holds what the
## parts do not (a turntable's base on a studless beam), and does not
## overrule an axle in a round hole. A real set's "Chassis" is a stage of
## its build, gears, steering and wheels and all: held body by body, 8448-1's
## steering and gearbox stood still with it (APP_UX8 kinefuncs).
##
## Whether a body turns on a joint depends on the body its piece is read
## from, its largest: read so, the orrery's Earth, an axle with six parts on
## it, outweighed its Frame's beam, the beam turned on Earth's axle and the
## turntable's base on Mars's arm, nothing was held, and the crank between
## Earth and Mars locked (kinefix). So a piece whose largest body is not the
## frame's is read from the frame's largest body in it. Read from there, a
## body of the frame that hangs by its hole on an axle the frame does not
## name, which turns in it, is the frame too, joined to the rest by what the
## file leaves out: the telescope's second Stand tower, with only the axles
## that turn in it between it and the first.
static func _frame_held(list: Array, held: Array, framed: Dictionary, from: PartLibrary) -> Array:
	var loose: Mechanism = Mechanism.build(list, held)
	var largest: Dictionary = {}   ## the body a piece is read from -> the frame's largest body in it
	for body: int in loose.bodies:
		var piece: int = loose.frame_under(body)
		if piece < 0 or (piece == loose.ground and not held.is_empty()) \
				or not _frame_holds(loose, body, framed, from) or _frame_holds(loose, piece, framed, from):
			continue
		var size: int = (loose.bodies[body] as Array).size()
		var had: int = int(largest.get(piece, -1))
		if had < 0 or size > (loose.bodies[had] as Array).size() or (size == (loose.bodies[had] as Array).size() and body < had):
			largest[piece] = body
	if not largest.is_empty():
		var anchors: Array = held.duplicate()
		var read_again: Dictionary = {}   ## body -> true: in a piece now read from the frame
		for body: int in loose.bodies:
			if largest.has(loose.frame_under(body)):
				read_again[body] = true
		for piece: int in largest:
			anchors.append_array(loose.bodies[largest[piece]])
		loose = Mechanism.build(list, anchors)
		for _round: int in 8:
			var more: Array = []
			for joint: Mechanism.Joint in loose.tree:
				if read_again.has(joint.child) and joint.a_turns and joint.b == joint.child \
						and not _framed_body(loose, joint.parent, framed) \
						and _frame_holds(loose, joint.child, framed, from):
					more.append_array(loose.bodies[joint.child])
			if more.is_empty():
				break
			anchors.append_array(more)
			loose = Mechanism.build(list, anchors)
	var out: Array = held.duplicate()
	for body: int in loose.bodies:
		if loose.joint_of(body) != null:
			continue
		var all_framed: bool = true
		for key: int in loose.bodies[body]:
			if not framed.has(key) and not held.has(key):
				all_framed = false
				break
		if all_framed or _frame_holds(loose, body, framed, from):
			out.append_array(loose.bodies[body])
	return out


## Whether [param body] has a part the frame names.
static func _framed_body(loose: Mechanism, body: int, framed: Dictionary) -> bool:
	for key: int in loose.bodies.get(body, []):
		if framed.has(key):
			return true
	return false


## Whether [param body] has a part the frame names that holds, not a pin or
## an axle that turns in it.
static func _frame_holds(loose: Mechanism, body: int, framed: Dictionary, from: PartLibrary) -> bool:
	for key: int in loose.bodies.get(body, []):
		if not framed.has(key):
			continue
		var info: PartLibrary.PartInfo = from.parts.get((loose.parts[key] as Mechanism.Piece).part)
		var name: String = info.name if info != null else ""
		if not (name.begins_with("Technic Pin") or name.begins_with("Technic Axle")):
			return true
	return false


# -- names ----------------------------------------------------------------------


## Each body named. By its sub-assembly where it is most of it ("Earth", "Tilt
## wheel"); else by what it is ([method _parts_name]). A sub-assembly that
## holds the whole model named every group in it after the model: a kart's
## steering wheel, its wheels and its gears were all "car", "car (#3)", "car
## (#22)" (joints-steering, captions 12-08).
func _name_bodies(labels: Dictionary) -> void:
	names.clear()
	keys_of.clear()
	_by_parts.clear()
	var whole: Dictionary = {}   ## label -> how many parts it has, in every body
	for key: Variant in labels:
		var label: String = str(labels[key])
		if not label.is_empty():
			whole[label] = int(whole.get(label, 0)) + 1
	var taken: Dictionary = {}   ## name -> the bodies called it
	for body: int in model.bodies:
		var keys: Array = model.bodies[body]
		keys_of[body] = keys
		if body == model.ground:
			names[body] = "the base"
			continue
		var counted: Dictionary = {}
		for key: int in keys:
			var label: String = str(labels.get(key, ""))
			if not label.is_empty():
				counted[label] = int(counted.get(label, 0)) + 1
		var best: String = ""
		for label: String in counted:
			if best.is_empty() or int(counted[label]) > int(counted[best]):
				best = label
		# The sub-assembly's name is this body's only where the body is most
		# of it; a few of its parts turning in it are a group of their own.
		var name: String = best if not best.is_empty() and int(counted[best]) * 2 > int(whole.get(best, 0)) else ""
		if name.is_empty():
			name = _parts_name(body)
			_by_parts[body] = true
		if not taken.has(name):
			taken[name] = []
		(taken[name] as Array).append(body)
		names[body] = name
	# One name, several bodies: the one with most parts keeps it, the rest
	# are told apart by their first part's number.
	for name: String in taken:
		var those: Array = taken[name]
		if those.size() < 2:
			continue
		those.sort_custom(func(a: int, b: int) -> bool:
			return (keys_of[a] as Array).size() > (keys_of[b] as Array).size())
		for n: int in range(1, those.size()):
			names[those[n]] = "%s (#%d)" % [name, _first_key(those[n])]


func _first_key(body: int) -> int:
	var least: int = 0
	for key: int in keys_of.get(body, []):
		if least == 0 or key < least:
			least = key
	return least


## A body named by what is in it: the largest of its parts a person sees it
## by, not an axle, a pin or a bush ("the Technic Steering Wheel Small #26",
## a steering column's wheel before its 8 tooth gear), a gear by its teeth;
## else its first parts by number.
func _parts_name(body: int) -> String:
	var keys: Array = (keys_of.get(body, []) as Array).duplicate()
	keys.sort()
	var gears: Dictionary = {}   ## key -> its Mechanism.Gear
	for one: Mechanism.Gear in model.gears:
		if one.body == body:
			gears[one.key] = one
	var largest: int = -1
	var most: float = -1.0
	var info: PartLibrary.PartInfo = null
	for key: int in keys:
		var piece: Mechanism.Piece = model.parts[key]
		var known: PartLibrary.PartInfo = library.parts.get(piece.part) if library != null else null
		if known != null and (known.name.begins_with("Technic Axle") or known.name.begins_with("Technic Pin")
				or known.name.begins_with("Technic Bush")):
			continue
		var size: Vector3 = piece.mesh.bounds.size if piece.mesh != null else Vector3.ZERO
		if size.x * size.y * size.z > most:
			most = size.x * size.y * size.z
			largest = key
			info = known
	if largest < 0 and not gears.is_empty():
		largest = gears.keys()[0]
	if gears.has(largest):
		var gear: Mechanism.Gear = gears[largest]
		var kind: String = "worm" if gear.kind == "worm" else ("%d tooth %s" % [gear.teeth,
			"ring" if gear.kind == "ring" else "gear"])
		return "the %s #%d" % [kind, gear.key]
	if info != null and not info.name.is_empty():
		# Its name up to what sets it apart ("Wheel Rim 8×18", not "… with
		# Deep Centre Groove and Axle Hole"): the number tells it apart.
		var shown: String = PartWords.shown(info.name, info.id)
		return "the %s #%d" % [shown.get_slice(" with ", 0).strip_edges(), largest]
	var said := PackedStringArray()
	for key: int in keys.slice(0, 2):
		said.append("#%d %s" % [key, (model.parts[key] as Mechanism.Piece).part])
	if keys.size() > 2:
		said.append("%d more" % (keys.size() - 2))
	return ", ".join(said)


## A body's name with its parts by number, for a session: "Earth (#12 3707,
## #13 32269, and 4 more)".
func named_with_parts(body: int, most: int = 3) -> String:
	var name: String = str(names.get(body, "?"))
	var keys: Array = (keys_of.get(body, []) as Array).duplicate()
	keys.sort()
	# Named by its parts already, or by its part and that part's number.
	if (name.begins_with("#") and keys.size() <= 2) or (_by_parts.has(body) and name.begins_with("the ")):
		return name
	var said := PackedStringArray()
	for key: int in keys.slice(0, most):
		said.append("#%d %s" % [key, (model.parts[key] as Mechanism.Piece).part])
	if keys.size() > most:
		said.append("and %d more" % (keys.size() - most))
	return "%s (%s)" % [name, ", ".join(said)]


## The body a session or the person names: a part's number (any part of
## it), a sub-assembly's name, or a body's name as said here. -1 for none.
func body_named(asked: String) -> int:
	var text: String = asked.strip_edges().trim_prefix("#")
	if text.is_valid_int():
		var key: int = int(text)
		if model.parts.has(key):
			return model.body_of(key)
		return -1
	var lower: String = asked.strip_edges().to_lower()
	for body: int in names:
		if str(names[body]).to_lower() == lower:
			return body
	for body: int in names:
		if str(names[body]).to_lower().begins_with(lower):
			return body
	return -1


## Whether a sub-assembly's name says it is the base: a word of [constant
## BASES] in it ("Frame", "Base plate", "Stand"), not part of a longer word.
static func names_a_base(label: String) -> bool:
	for word: String in label.to_lower().replace("-", " ").replace("_", " ").split(" ", false):
		if word in BASES:
			return true
	return false


## The planet a name is of, lower case, or "".
static func planet_in(name: String) -> String:
	var words: PackedStringArray = name.to_lower().replace("'", " ").replace("(", " ").split(" ",
		false)
	for word: String in words:
		if PERIODS.has(word):
			return word
	return ""


# -- driving ------------------------------------------------------------------------


## Whether a body can be driven: it turns on a joint of its own, in this
## reading or, held as a drag holds it ([method hold_with]), on a hinge, a
## clip or a stud a drag turns it on, as a person's drag on it would.
func can_drive(body: int) -> bool:
	return _on_joint(body) or (body >= 0 and not model.is_frame(body) and _drag_of(body) != null)


## Whether [param body] turns on a joint of this reading's own.
func _on_joint(body: int) -> bool:
	return body >= 0 and not model.is_frame(body) and model.joint_of(body) != null


## The drag that turns [param body] where this reading has no joint for it:
## its part taken hold of as a person's drag takes it, turning on its line;
## null when a drag would not turn it, or nothing is held ([method hold_with]).
func _drag_of(body: int) -> Grab:
	if _drags.has(body):
		return _drags[body]
	_drags[body] = null
	if world == null or builder == null or bodies == null or not model.bodies.has(body):
		return null
	for key: int in model.bodies[body]:
		if not bodies.body_of.has(key) or world.get_brick(key) == null:
			continue
		var held := Grab.new()
		held.world = world
		held.builder = builder
		held.library = library
		held.bodies = bodies
		held.shared_mechanism = model
		held.begin(key, world.get_brick(key).transform.origin)
		if held.state == "moves" and held.mode == "turn":
			_drags[body] = held
		elif held.state == "locked" and held.why.contains(Motions.UNLOCK_WORDS):
			# A joint the person locked holds it (jointlock): said by drive.
			_lock_said[body] = held.why
		break
	return _drags[body]


## Bodies a drag would turn but for a joint locked: body -> its words.
var _lock_said: Dictionary = {}


## The words of the first joint locked (Motions.locks) the drive just solved
## turns, one of its parts against the other; "" for none. Simulate's driver
## stops at a lock as a drag does (jointlock): a lock is the person's, set to
## hold a pose, and a motor that turned through it would undo it.
func _lock_turned() -> String:
	if world == null or world.motions == null or world.motions.locks.is_empty():
		return ""
	var body_of: Dictionary = {}
	for one: int in model.bodies:
		for key: Variant in model.bodies[one]:
			body_of[int(key)] = one
	for lock: Motions.Lock in world.motions.locks:
		var a: int = Motions.lock_part(lock.a, world, builder)
		var b: int = Motions.lock_part(lock.b, world, builder)
		if not body_of.has(a) or not body_of.has(b) or int(body_of[a]) == int(body_of[b]):
			continue
		var one: int = body_of[a]
		var other: int = body_of[b]
		var spun: Vector3 = (Vector3.ZERO if model.is_frame(one) else model.omega(one)) \
			- (Vector3.ZERO if model.is_frame(other) else model.omega(other))
		if spun.length() > STILL:
			return Motions.lock_words(lock, world, library, builder)
	return ""


## The body the model marks as its driver: what a motor's output turns, else
## a sub-assembly named Crank, Motor, Handle, Driver; or -1.
func marked() -> int:
	for body: int in motored:
		if can_drive(body):
			return body
	for body: int in names:
		var lower: String = str(names[body]).to_lower()
		for mark: String in MARKS:
			if lower.contains(mark) and can_drive(body):
				return body
	return -1


## The body to drive when none is marked or picked: of those with a gear
## that turn on a joint, the one that turns most of the train and leaves
## least undecided; a locked train's first, so that driving it says what
## locks it. -1 when nothing could be driven.
func best() -> int:
	var tried: Dictionary = {}
	var best_body: int = -1
	var best_score: float = -INF
	var best_moved: int = 0
	var locked: int = -1
	for gear: Mechanism.Gear in model.gears:
		var body: int = gear.body
		if tried.has(body) or not _on_joint(body):
			continue
		tried[body] = true
		if tried.size() > 24:
			break
		var said: Dictionary = model.solve({body: 1.0})
		if not bool(said["ok"]):
			if locked < 0:
				locked = body
			continue
		var moved: int = 0
		for joint: Mechanism.Joint in model.tree:
			if absf(joint.rate) > STILL:
				moved += 1
		# Most turned, least left free.
		var score: float = float(moved) - 4.0 * float(said["freedoms"])
		if score > best_score:
			best_score = score
			best_body = body
			best_moved = moved
	# A train that locks from one of its gears is said to: a gear turning
	# alone on its axle, meshing nothing, is no driver to hide that behind.
	if locked >= 0 and (best_body < 0 or best_moved <= 1):
		return locked
	return best_body


## Drive [param body] one turn: every rate, what turns, what moves. Returns
## Mechanism.solve's answer.
func drive(body: int, loops_now: bool = true) -> Dictionary:
	driver = body
	_hold_plan = {}
	rates.clear()
	turning.clear()
	moving.clear()
	followers.clear()
	holds.clear()
	if not can_drive(body):
		var why: String = str(_lock_said.get(body, ""))
		solved = {"ok": false, "locked": false, "said": why if not why.is_empty()
			else "that part turns on nothing", "culprits": [], "meshes": [], "free": [], "freedoms": 0,
			"lock": why}
		return solved
	if not _on_joint(body):
		return _drive_by_drag(body)
	solved = model.solve({body: 1.0})
	var held: String = _lock_turned() if bool(solved.get("ok", false)) else ""
	if not held.is_empty():
		solved = {"ok": false, "locked": false, "said": held, "culprits": [], "meshes": [], "free": [],
			"freedoms": 0, "lock": held}
		return solved
	var unit: float = model.spin(body, axis_of(body))
	if absf(unit) < 1e-12:
		unit = 1.0
	for one: int in model.bodies:
		if model.is_frame(one) or model.floating.has(one):
			continue
		var rate: float = model.spin(one, axis_of(one)) / unit
		rates[one] = rate
		if one != body and absf(rate) > STILL:
			turning.append(one)
	turning.sort_custom(func(a: int, b: int) -> bool:
		return absf(float(rates[a])) > absf(float(rates[b])))
	for one: int in model.bodies:
		if not model.is_frame(one) and not model.floating.has(one) and model.moves(one, STILL):
			moving.append_array(model.bodies[one])
	# And a chain's links, run round by its sprockets.
	for chain: Mechanism.Chain in model.chains:
		if model.chain_runs(chain):
			moving.append_array(chain.links)
	_take_hold(body)
	if grab == null:
		_hold_begin(body)
		if loops_now:
			while not hold_step(INF):
				pass
	return solved


## The loops a drive begun with loops_now false holds ([method _hold_begin])
## and what follows them, read a drag at a time within [param budget_ms]:
## true once all are, and [member moving] whole. Its rates and readout are
## the drive's already: Simulate shows them on the frame it drives, and the
## orrery's three drags (35 ms of that frame on the desktop, a browser's
## several times that) come on the frames after (simopen).
func hold_step(budget_ms: float) -> bool:
	if _hold_plan.is_empty():
		return true
	var began: int = Time.get_ticks_usec()
	while not _hold_one():
		if float(Time.get_ticks_usec() - began) / 1000.0 >= budget_ms:
			return false
	_follow(int(_hold_plan["driver"]))
	_hold_plan = {}
	return true


## The loops the gear train turns on beyond its driver, each held by a drag
## on the turning body that closes it: a crankshaft's rods and pistons, a
## pinion's rack and what the rack steers, an actuator's rod on the screw a
## gear turns. The gear reading turns the train and cannot close them: the
## wheels of 42063-1's bike turned and its boxer's pistons stood, the
## steering wheel turned and the rack stood (APP_UX8 kinefuncs). Each
## {grab, sign (the grab's degrees for a turn of the driver, over 360),
## rates (the tree's [rate, free] as the grab solved it), keys (brick id ->
## true: what its loop places)}.
var holds: Array = []
## Drags asked at most this many bodies of a train, and for no longer than
## this, ms: each reads its section and its loop.
const HOLDS_MOST := 6
const HOLDS_MS := 3000.0


## [member holds] for a drive of [param driver_body] by the gear reading:
## what [method _hold_one] asks a drag at a time ([member _hold_plan]), and
## what follows ([method _follow]) once they are asked ([method hold_step]).
func _hold_begin(driver_body: int) -> void:
	holds.clear()
	_hold_plan = {"driver": driver_body, "asked": [], "at": 0, "work_ms": 0.0}
	if world == null or builder == null or bodies == null or not bool(solved.get("ok", false)):
		return
	var turns: Callable = func(one: int) -> bool:
		return not model.is_frame(one) and not model.floating.has(one) \
			and model.omega(one).length() > STILL
	# The body a loop is driven by, from a body in it: the one turning
	# against something that does not turn (a crank, not its rod), as a
	# person would take hold of it.
	var input_of: Callable = func(one: int) -> int:
		for _n: int in 16:
			var joint: Mechanism.Joint = model.joint_of(one)
			if joint == null or not bool(turns.call(joint.parent)):
				break
			one = joint.parent
		return one if bool(turns.call(one)) else -1
	# The bodies a drag would hold a loop by: a pinion's whose rack the
	# reading leaves standing (an actuator's screw is one), and an end of a
	# joint that closes a loop where the drag's joints read it.
	var asked: Array = []
	for mesh: Racks.Pinion in bodies.racks():
		if not model.parts.has(mesh.gear) or not model.parts.has(mesh.rack) \
				or bool(turns.call(model.body_of(mesh.rack))):
			continue
		var one: int = int(input_of.call(model.body_of(mesh.gear)))
		if one >= 0 and one != driver_body and not asked.has(one):
			asked.append(one)
	for link: Bodies.Link in bodies.closing:
		for pair: Array in link.pairs:
			for key: int in pair:
				if not model.parts.has(key):
					continue
				var one: int = int(input_of.call(model.body_of(key)))
				if one >= 0 and one != driver_body and not asked.has(one):
					asked.append(one)
	if asked.is_empty():
		return
	var driver_rates: Array = _tree_rates()
	var placed_by: Dictionary = {}   ## brick id -> true, held already
	# The driver turns as it is turned, with what it carries: a drag on a loop
	# the train turns places them where its loop carries them, without the
	# driver's own turn. 42113-1's rotor blade, folded on its hinge, stood as
	# a drag on its engine's loop had it, 0.01 of the 1.5 it was turned (kinefix).
	var drivers_joint: Mechanism.Joint = model.joint_of(driver_body)
	for one: int in model.bodies:
		if one == driver_body or (drivers_joint != null and model.path(one).has(drivers_joint)):
			for key: int in model.bodies[one]:
				placed_by[key] = true
	# Nor what the gear reading turns at a rate it decides: a drag's loop
	# turns no gear, and a 16 on a shaft the train turned stood where the
	# loop put it (42049-1's claw, 8275-1's tracks, kinefix).
	var by_gears: Dictionary = {}   ## brick id -> true
	var undecided: Array = solved.get("free", [])
	for one: int in model.bodies:
		if not undecided.has(one) and not model.is_frame(one) and model.moves(one, STILL):
			for key: int in model.bodies[one]:
				by_gears[key] = true
	_hold_plan["asked"] = asked
	_hold_plan["driver_rates"] = driver_rates
	_hold_plan["placed_by"] = placed_by
	_hold_plan["by_gears"] = by_gears


## The next body [member _hold_plan] asks a drag of read, its hold kept when
## it holds a loop: true once none is left (or [constant HOLDS_MOST] are
## held, or [constant HOLDS_MS] of work is spent), with what they hold put
## in [member moving].
func _hold_one() -> bool:
	var asked: Array = _hold_plan.get("asked", [])
	var at: int = int(_hold_plan.get("at", 0))
	if at >= asked.size() or holds.size() >= HOLDS_MOST or float(_hold_plan["work_ms"]) > HOLDS_MS:
		for hold: Dictionary in holds:
			for key: Variant in hold["keys"]:
				if not moving.has(key):
					moving.append(key)
		return true
	_hold_plan["at"] = at + 1
	var began: int = Time.get_ticks_usec()
	_hold_body(int(asked[at]), _hold_plan["driver_rates"], _hold_plan["placed_by"], _hold_plan["by_gears"])
	_hold_plan["work_ms"] = float(_hold_plan["work_ms"]) + float(Time.get_ticks_usec() - began) / 1000.0
	return false


## A drag on [param one] asked whether it holds a loop the gear reading
## cannot close, and its hold kept in [member holds] when it does.
func _hold_body(one: int, driver_rates: Array, placed_by: Dictionary, by_gears: Dictionary) -> void:
	var joint: Mechanism.Joint = model.joint_of(one)
	if joint == null:
		return
	var rate: float = joint.rate
	var part: int = -1
	for key: int in model.bodies.get(one, []):
		if bodies.body_of.has(key) and world.get_brick(key) != null and not placed_by.has(key):
			part = key
			break
	if part < 0:
		return
	var held := Grab.new()
	held.world = world
	held.builder = builder
	held.library = library
	held.bodies = bodies
	held.shared_mechanism = model
	held.begin(part, world.get_brick(part).transform.origin)
	var held_rates: Array = _tree_rates()
	_set_tree_rates(driver_rates)
	if held.state != "moves" or held.mode != "turn" or held.linkage == null \
			or not Bodies._same_line(held.pivot, held.axis.normalized(), joint.point, joint.way.normalized()):
		return
	var sign: float = rate * (1.0 if held.axis.dot(joint.way) > 0.0 else -1.0)
	var hold: Dictionary = {"grab": held, "sign": sign, "rates": held_rates, "keys": {}}
	# What its loop places that the gear reading does not place so: the
	# drag's own section, its loop and what hangs on them, not the train
	# the gear reading turns with it.
	var step: Dictionary = _hold_pose(hold, 1.0 / 72.0)
	for key: Variant in step.keys():
		if not model.rest.has(key):
			step.erase(key)
	var gear_at: Dictionary = model.pose_of(TAU / 72.0, step)
	for key: Variant in step:
		if held.coupled.has(key) or placed_by.has(key) or by_gears.has(key):
			continue
		var one_at: Transform3D = step[key]
		var other_at: Transform3D = gear_at[key]
		var turned: Basis = one_at.basis.orthonormalized() * other_at.basis.orthonormalized().inverse()
		if one_at.origin.distance_to(other_at.origin) > 0.05 or turned.get_rotation_quaternion().get_angle() > 0.002:
			(hold["keys"] as Dictionary)[key] = true
	if (hold["keys"] as Dictionary).is_empty():
		return
	# The whole of what it moves is its, as one: a rod it swings with the
	# piston it pushes.
	for key: Variant in step:
		if not held.coupled.has(key) and not placed_by.has(key) and not by_gears.has(key):
			(hold["keys"] as Dictionary)[key] = true
			placed_by[key] = true
	holds.append(hold)


## A drive's loops still to be asked ([method _hold_begin]): {} when none is.
var _hold_plan: Dictionary = {}


## The tree's joints' rates as solved: [rate, free] for each, in order.
func _tree_rates() -> Array:
	var out: Array = []
	for joint: Mechanism.Joint in model.tree:
		out.append([joint.rate, joint.free])
	return out


func _set_tree_rates(rates: Array) -> void:
	for n: int in mini(rates.size(), model.tree.size()):
		model.tree[n].rate = float(rates[n][0])
		model.tree[n].free = bool(rates[n][1])


## Where [param hold]'s drag places what it moves with the driver [param
## turns] turns: the gear reading solved as that drag solved it while it is
## asked, and put back after.
func _hold_pose(hold: Dictionary, turns: float) -> Dictionary:
	var held: Grab = hold["grab"]
	var mine: Array = _tree_rates()
	_set_tree_rates(hold["rates"])
	var degrees: float = turns * 360.0 * float(hold["sign"])
	_walk_loop(deg_to_rad(degrees), held.linkage)
	var out: Dictionary = held.transforms_at(degrees)
	_set_tree_rates(mine)
	return out


## What hangs on a body the gear reading turns by a joint it has no equation
## for, each with the moving part that carries it: brick id -> carrier's id.
## A loader's bucket on its click hinge at the arms' ends, a flap on a clip:
## the gear reading reads such a part floating, or as a piece of its own,
## and left it where it was built while the arms rose (8260-1, 8418-1); it
## goes round with what carries it, as a drag carries it (Grab's followers).
var followers: Dictionary = {}


## [member followers] for a drive of [param body], from the joints a drag
## reads: the rest of each moving part's rigid body, and every body hung
## beyond it, but what the gear reading itself places on the driver's piece
## (its frame, a gear it holds still), and nothing beyond that.
func _follow(body: int) -> void:
	followers.clear()
	if bodies == null or moving.is_empty():
		return
	var piece: int = model.frame_under(body)
	var mine: Dictionary = {}
	var carrier_of: Dictionary = {}   ## Bodies body -> a moving part in it
	for key: int in moving:
		mine[key] = true
		var one: int = int(bodies.body_of.get(key, -1))
		# Not a body the drag's joints hold as the ground: where they read a
		# part the gear reading turns as gripped to the frame, the frame's
		# parts hung on it. 42042's gearbox axle, gripped by an axle joiner,
		# swung a round plate on the far fairing 200 LDU out round its line,
		# into the panel it stands on, and its crane stopped at 0° (simopen,
		# once Simulate had the drag's joints for a model of 1,404 parts).
		if one >= 0 and not carrier_of.has(one) and not bodies.anchors.has(one):
			carrier_of[one] = key
	var rides: Callable = func(key: int) -> bool:
		if mine.has(key):
			return true
		if not model.rest.has(key):
			return false
		var under: int = model.frame_under(model.body_of(key))
		return under < 0 or under != piece
	for one: int in carrier_of:
		var carrier: int = carrier_of[one]
		var stack: Array = [one]
		while not stack.is_empty():
			var at: int = stack.pop_back()
			for key: int in bodies.members.get(at, PackedInt64Array()):
				if not mine.has(key) and not followers.has(key) and bool(rides.call(key)):
					followers[key] = carrier
			for kid: int in bodies.children.get(at, []):
				if carrier_of.has(kid):
					continue
				var all_ride: bool = true
				for key: int in bodies.members.get(kid, PackedInt64Array()):
					if model.rest.has(key) and not bool(rides.call(key)):
						all_ride = false
						break
				if all_ride:
					stack.append(kid)
	moving.append_array(followers.keys())


# -- Grab's model --------------------------------------------------------------------


## Read in [param in_world] as a drag reads it, with the joints [param
## joints] (GrabDrag's, read ahead; read here when null): the next [method
## drive] turns the driver as Grab turns it.
func hold_with(in_world: BrickWorld, by: Builder, joints: Bodies = null) -> void:
	world = in_world
	builder = by
	bodies = joints
	_drags.clear()
	if bodies == null and world != null and builder != null:
		bodies = Bodies.read(world, library, builder.lattice, scenery_ids, builder.locked.duplicate())
		bodies.racks()
		bodies.revision = world.revision
	# The universal joints a drag's joints find, in this reading as GrabDrag
	# puts them in its own: a drive shaft through two of them turns what is at
	# its far end (42063-1's boxer, its pistons at the end of the swing arm's
	# shaft, stood while the wheel turned).
	if bodies != null and model.universals.is_empty() and not _universals_from.has(bodies):
		_universals_from[bodies] = true
		model.join_universals(bodies.universals(), bodies)
		model.join_floating(bodies)
		_say_roots()


## Drive [param body] as a drag on it turns it, on a joint this reading has
## no equation for (a door on its hinge, a flap on a clip): every pose is the
## drag's, gears it drives turning by their teeth, a loop it closes as the
## loop allows, and every rate read off those poses.
func _drive_by_drag(body: int) -> Dictionary:
	grab = _drag_of(body)
	grab_note = ""
	travels.clear()
	_grab_sign = 1.0
	solved = {"ok": true, "locked": false, "said": "", "culprits": [], "meshes": [], "free": [],
		"freedoms": 0}
	moving = (_grab_pose(0.01) as Dictionary).keys()
	_read_loop(body)
	solved["said"] = "turned as a drag turns it, %s" % (grab.link.words() if grab.link != null
		else "on its joint")
	return solved


## Take hold of [param body] as a drag would: through this gear reading, on
## the driver's own line. Its poses are then Grab's, and where its loop moves
## what this reading cannot (a rack, a slider, a rod), every rate is read off
## those poses.
func _take_hold(body: int) -> void:
	grab = null
	grab_note = ""
	travels.clear()
	if world == null or builder == null or bodies == null:
		return
	var joint: Mechanism.Joint = model.joint_of(body)
	if joint == null:
		return
	var part: int = -1
	for key: int in model.bodies.get(body, []):
		if bodies.body_of.has(key) and world.get_brick(key) != null:
			part = key
			break
	if part < 0:
		grab_note = "no part of it is in the joints a drag reads"
		return
	var held := Grab.new()
	held.world = world
	held.builder = builder
	held.library = library
	held.bodies = bodies
	held.shared_mechanism = model
	held.begin(part, world.get_brick(part).transform.origin)
	if held.state != "moves" or held.mode != "turn":
		grab_note = held.why if not held.why.is_empty() else "a drag %s it" % (
			"slides" if held.mode == "slide" else "cannot turn")
		return
	if not Bodies._same_line(held.pivot, held.axis.normalized(), joint.point, joint.way.normalized()):
		grab_note = "a drag turns it on another line"
		return
	if held.linkage == null:
		# A gear train: a drag turns it by this reading's rates, and this
		# reading's poses are drawn, as they always were.
		grab_note = "a gear train, turned by the gear reading as a drag turns it"
		return
	grab = held
	_grab_sign = 1.0 if held.axis.dot(joint.way) > 0.0 else -1.0
	if not bool(solved.get("locked", false)) and not _loop_moves_more(body):
		grab = null
		grab_note = "the gear reading moves all the loop does"
		return
	moving = (_grab_pose(0.01) as Dictionary).keys()
	_read_loop(body)


## Whether the loop moves a part the gear reading leaves where it stands, or
## stands one where the gear reading moves it, a little way into a turn: a
## rack's tube, a slider, a connecting rod the gear reading spins round.
func _loop_moves_more(body: int) -> bool:
	var step: float = 1.0 / 72.0
	var loop_at: Dictionary = _grab_pose(step)
	var gear_at: Dictionary = model.pose(step * TAU)
	var keys: Dictionary = {}
	for key: Variant in loop_at:
		keys[key] = true
	for key: Variant in gear_at:
		keys[key] = true
	for key: Variant in keys:
		var was: Transform3D = model.rest.get(key, world.get_brick(int(key)).transform \
			if world.get_brick(int(key)) != null else Transform3D.IDENTITY)
		var one: Transform3D = loop_at.get(key, was)
		var other: Transform3D = gear_at.get(key, was)
		var turned: Basis = one.basis.orthonormalized() * other.basis.orthonormalized().inverse()
		if one.origin.distance_to(other.origin) > 0.05 or turned.get_rotation_quaternion().get_angle() > 0.002:
			return true
	return false


## Where everything a drag on the driver moves stands with it [param turns]
## turns from where it was built: brick id -> Transform3D.
func _grab_pose(turns: float) -> Dictionary:
	var degrees: float = turns * 360.0 * _grab_sign
	if grab.linkage != null:
		_walk_loop(deg_to_rad(degrees))
	return grab.transforms_at(degrees)


## A loop is solved from the pose last kept, in steps: kept on the way to
## [param value] (radians), a step at most [constant LOOP_LEG], so a scrub
## across the cycle follows the loop round as a drag does.
func _walk_loop(value: float, loop: Linkage = null) -> void:
	if loop == null:
		loop = grab.linkage
	for _n: int in 4096:
		var from: float = loop.kept_value()
		if absf(value - from) <= LOOP_LEG:
			return
		var next: float = from + signf(value - from) * LOOP_LEG
		var got: float = loop.reach(next)
		if absf(got - from) < 1e-6:
			return
		loop.keep()


const LOOP_LEG := 0.5


## Every rate read off Grab's poses over a turn of the driver: a body that
## turns steadily turns as many times as it goes round in one; one that goes
## back and forth (a rod's rock, a slider's stroke) or slides on (a rack) is
## said in [member travels]. A loop moves what the gear reading reads locked,
## or not at all.
func _read_loop(body: int) -> void:
	var frames: int = 72
	var last: Dictionary = {}     ## body -> its turn, unwrapped, radians
	var turned: Dictionary = {}   ## body -> [least, most] turn
	var along: Dictionary = {}    ## body -> [least, most, last] LDU on its line
	var reached: float = 0.0
	var by_joint: bool = _on_joint(body)
	var loop: Linkage = grab.linkage
	var start: Array = loop.kept_state() if loop != null else []
	for n: int in frames + 1:
		var turns: float = float(n) / float(frames)
		var at: Dictionary = _grab_pose(turns)
		var got: float = absf(loop.reach(deg_to_rad(turns * 360.0 * _grab_sign))) if loop != null \
			else absf(deg_to_rad(turns * 360.0))
		if n > 0 and got < absf(deg_to_rad(turns * 360.0)) - 1e-4:
			# The loop stops there: a rack at the end of its rod.
			break
		reached = turns
		for one: int in model.bodies:
			# A drag moves what this reading reads floating too: a door on its
			# hinge, and what it carries.
			if model.is_frame(one) or (model.floating.has(one) and by_joint):
				continue
			var key: int = model.bodies[one][0]
			if not at.has(key):
				continue
			var line: Vector3 = axis_of(one)
			var move: Transform3D = (at[key] as Transform3D) * (model.rest[key] as Transform3D).affine_inverse()
			var q := Quaternion(move.basis.orthonormalized())
			var twist: float = 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(line), q.w)
			var was: float = float(last.get(one, 0.0))
			var now: float = was + wrapf(twist - wrapf(was, -PI, PI), -PI, PI)
			last[one] = now
			var span: Array = turned.get(one, [0.0, 0.0])
			turned[one] = [minf(span[0], now), maxf(span[1], now)]
			var centre: Vector3 = (model.rest[key] as Transform3D).origin
			var slid: float = ((at[key] as Transform3D).origin - centre).dot(model.joint_axis(one).normalized()) \
				if model.joint_of(one) != null else 0.0
			var reach_span: Array = along.get(one, [0.0, 0.0, 0.0])
			along[one] = [minf(reach_span[0], slid), maxf(reach_span[1], slid), slid]
	if loop != null:
		loop.restore_kept(start)
	rates.clear()
	turning.clear()
	var unit: float = maxf(reached, 1.0 / float(frames))
	var rate_of_driver: float = float(last.get(body, TAU * unit)) / (TAU * unit)
	if absf(rate_of_driver) < STILL:
		rate_of_driver = 1.0
	for one: int in last:
		var net: float = float(last[one]) / (TAU * unit) / rate_of_driver
		var span: Array = turned[one]
		var swing: float = rad_to_deg(float(span[1]) - float(span[0]))
		var steady: float = 360.0 * unit * absf(net)
		rates[one] = net
		if one != body and steady > 1.0 and swing < steady * 1.02 + 1.0:
			# Round and on, never back: a gear the loop turns.
			turning.append(one)
		elif one != body and swing > 1.0:
			travels[one] = {"rock": swing / 2.0}
			rates[one] = 0.0
		elif one != body:
			rates[one] = 0.0
		var slide: Array = along.get(one, [0.0, 0.0, 0.0])
		var stroke: float = float(slide[1]) - float(slide[0])
		if one != body and stroke > 0.5:
			var said: Dictionary = travels.get(one, {})
			if absf(absf(float(slide[2])) - stroke) < 0.01 * stroke + 0.05:
				said["slide"] = float(slide[2]) / unit
			else:
				said["stroke"] = stroke
			travels[one] = said
	turning.sort_custom(func(a: int, b: int) -> bool:
		return absf(float(rates[a])) > absf(float(rates[b])))
	# Decided now: the loop says how each of them goes.
	var free: Array = (solved.get("free", []) as Array).filter(func(one: int) -> bool:
		return not travels.has(one) and not turning.has(one))
	solved["free"] = free
	if bool(solved.get("locked", false)) or not bool(solved.get("ok", true)):
		solved["ok"] = true
		solved["locked"] = false
		solved["meshes"] = []
		solved["culprits"] = []
	if loop != null:
		solved["said"] = "moved as a drag moves it: %s" % loop.said()


## A body's line, read one way for every body: pointing up, else right,
## else towards the front, so that two on parallel lines read alike.
func axis_of(body: int) -> Vector3:
	var way: Vector3 = model.joint_axis(body).normalized()
	if model.joint_of(body) == null and grab != null and not _on_joint(driver):
		# Driven by a drag on a joint this reading has none for: what it moves
		# with no joint here turns on the drag's line.
		way = grab.axis.normalized()
	for n: int in [1, 0, 2]:
		if absf(way[n]) > 1e-4:
			return way if way[n] > 0.0 else -way
	return way


## Whether two bodies turn on parallel lines, so one's turns can be counted
## in the other's.
func parallel(a: int, b: int) -> bool:
	return absf(axis_of(a).dot(axis_of(b))) > 0.99


## How many turns of [param reference] one turn of [param body] takes,
## both against the base: its period in the reference's turns, negative
## when it goes round the other way. NAN when they turn on lines that are
## not parallel, or either stands still.
func period_in(body: int, reference: int) -> float:
	if not rates.has(body) or not rates.has(reference) or not parallel(body, reference):
		return NAN
	var mine: float = float(rates[body]) * (1.0 if axis_of(body).dot(axis_of(reference)) > 0.0 else -1.0)
	var theirs: float = float(rates[reference])
	if absf(mine) < STILL or absf(theirs) < STILL:
		return NAN
	return theirs / mine


## The real period of [param body] in [param reference]'s, when both are
## named after planets: Mars in Earth years 1.8808. NAN otherwise.
func real_period(body: int, reference: int) -> float:
	var planet: String = planet_in(str(names.get(body, "")))
	var unit: String = planet_in(str(names.get(reference, "")))
	if planet.is_empty() or unit.is_empty() or planet == unit:
		return NAN
	return float(PERIODS[planet]) / float(PERIODS[unit])


## What a reference's turns are called: "Earth years", "turns of Mars's arm".
func unit_of(reference: int) -> String:
	var name: String = str(names.get(reference, ""))
	var planet: String = planet_in(name)
	if planet == "moon":
		return "months of the Moon"
	if not planet.is_empty():
		return "%s years" % planet.capitalize()
	return "turns of %s" % name


## Driver turns for every body that turns to go round at least once:
## a turn of the slowest, at least one of the driver's.
func cycle() -> float:
	var slowest: float = INF
	for body: int in turning:
		slowest = minf(slowest, absf(float(rates[body])))
	if slowest == INF:
		return 1.0
	return clampf(1.0 / slowest, 1.0, MOST_TURNS)


## Driver turns for one turn of [param reference] (or of the driver, -1).
func turns_for(reference: int) -> float:
	if reference < 0 or not rates.has(reference) or absf(float(rates[reference])) < STILL:
		return 1.0
	return clampf(1.0 / absf(float(rates[reference])), 1.0 / 64.0, MOST_TURNS)


# -- where everything stands ------------------------------------------------------


## Where every part that moves stands with the driver turned [param turns]
## turns: brick id -> Transform3D.
func placed(turns: float) -> Dictionary:
	if grab != null:
		return _grab_pose(turns)
	var all: Dictionary = model.pose(turns * TAU)
	var out: Dictionary = {}
	for key: int in moving:
		if not followers.has(key) and all.has(key):
			out[key] = all[key]
	for hold: Dictionary in holds:
		var at: Dictionary = _hold_pose(hold, turns)
		for key: Variant in hold["keys"]:
			if at.has(key):
				out[key] = at[key]
	for key: int in followers:
		var carrier: int = followers[key]
		if not out.has(carrier):
			continue
		out[key] = ((out[carrier] as Transform3D) * (model.rest[carrier] as Transform3D).affine_inverse()) \
			* (model.rest[key] as Transform3D)
	return out


## The frames of [param turns] of the driver, [param frames] of them, as
## Balance.measure takes poses: {label, turns, transforms}.
func poses(turns: float, frames: int) -> Array:
	var out: Array = []
	var driver_name: String = str(names.get(driver, "the driver"))
	for n: int in maxi(frames, 1):
		var t: float = turns * float(n) / float(maxi(frames, 1))
		out.append({"label": "%s %s" % [driver_name, Simulation.turned(t)], "turns": t,
			"transforms": placed(t)})
	return out


## A driver's turn as said: "at 270°", "2.75 turns in".
static func turned(turns: float) -> String:
	if turns < 1.0 - 1e-6:
		return "at %d°" % roundi(turns * 360.0)
	# To one decimal: a count running on as it plays, its four figures
	# ("Crank 8.1914 turns in") ran past the panel's edge (uxaudit10 #7).
	return "%s turns in" % Simulation.figure(snappedf(turns, 0.1))


## A number as a person reads it: four figures, no trailing zeros.
static func figure(value: float) -> String:
	if absf(value) >= 1000.0:
		return "%d" % roundi(value)
	var said: String = "%.4f" % value if absf(value) < 10.0 else "%.2f" % value
	if said.contains("."):
		said = said.rstrip("0").rstrip(".")
	return said


## Which turning body reaches furthest past the edge of [param hull] (x and
## z, LDU, as Balance.Report.support) over [param frames]: {body, studs (past
## the edge, positive past it), edge, label}. Empty when nothing turns.
func furthest_out(hull: PackedVector2Array, frames: Array) -> Dictionary:
	if hull.size() < 3 or turning.is_empty():
		return {}
	var best: Dictionary = {}
	for body: int in turning:
		var keys: Array = keys_of.get(body, [])
		if keys.is_empty():
			continue
		# The corners of each of its parts' boxes where they stand, carried
		# round with the body as one.
		var corners := PackedVector3Array()
		for key: int in keys:
			var piece: Mechanism.Piece = model.parts[key]
			if piece.mesh == null:
				continue
			var box: AABB = piece.mesh.bounds
			for n: int in 8:
				corners.append(piece.at * (box.position + box.size * Vector3(n & 1, (n >> 1) & 1,
					(n >> 2) & 1)))
		if corners.is_empty():
			continue
		var one: int = keys[0]
		var rest: Transform3D = model.rest[one]
		for frame: Dictionary in frames:
			var at: Dictionary = frame.get("transforms", {})
			if not at.has(one):
				continue
			var moved: Transform3D = (at[one] as Transform3D) * rest.affine_inverse()
			for corner: Vector3 in corners:
				var there: Vector3 = moved * corner
				var standing: Dictionary = Balance.margin_in(hull, Vector2(there.x, there.z))
				var past: float = -float(standing["margin"]) / BrickLattice.STUD
				if best.is_empty() or past > float(best["studs"]):
					best = {"body": body, "studs": past, "edge": standing["edge"],
						"label": str(frame.get("label", ""))}
	return best


# -- where it stops ----------------------------------------------------------------------


## A moving part is tested where it has gone at most this far since the last
## test, LDU (Grab's PATH_LDU): no part is thin enough to step through. A
## slow part is tested less often than a fast one, and a round one turning
## about its own axis only once it goes somewhere ([method _as_tested]).
const STEP_LDU := 2.0
## Nor a step more than this, turns of the driver, nor less.
const MOST_STEP := 1.0 / 72.0
const LEAST_STEP := 1e-6
## The first turn where two parts meet is found to within this, turns
## (0.01°).
const MEET_TO := 0.01 / 360.0
## How far back the driver is turned for the far end of its range, turns.
const BACK_TURNS := 1.0
## How much of the cycle is checked at most, turns of the driver.
const MOST_CHECKED := 64.0
## A joint's parts are forgiven the pieces its line goes through within this,
## LDU, as Grab forgives them (PAIR_ACROSS_SLACK).
const ON_THE_LINE := 0.25
## A part named so, whose bounds are as wide as deep about one of its axes, is
## round about that axis (Grab's _round_on): turning about it, it sweeps only
## where it is.
const ROUND_WORDS: Array[String] = ["tyre", "tire", "wheel", "gear", "pulley", "rim", "round",
	"bush", "disk", "cone", "axle", "pin"]
## g·LDU per radian to N·cm: grams to kg, g, LDU (0.4 mm) to metres, and N·m
## to N·cm.
const TORQUE_N_CM := 0.001 * Balance.GRAVITY * Balance.MM_PER_LDU * 0.001 * 100.0
## The parts stood still are found near a moving one in cells this big, LDU.
const GRID := 40.0

## Whether [method stops_step] is done.
var stops_done: bool = true
## Forward from where it was built, as Play turns it: the first turn of the
## driver where a moving part meets another, {turns, clear (the last turn
## checked clear), key (the moving part), other, depth (LDU)}; empty when
## nothing meets. [member meets_back] the same, turning back.
var meets: Dictionary = {}
var meets_back: Dictionary = {}
## How far the loop the driver closes lets it go, turns, back and on;
## -INF and INF where it lets it go round.
var loop_reach := Vector2(-INF, INF)
## How far it was checked, turns, back and on.
var checked := Vector2.ZERO
## The motor that turns the driver (its brick id, 0 for none), where it
## stalls {turns, needs (N·cm)}, and where it is asked most {turns, needs}.
var motor: int = 0
var stall: Dictionary = {}
var heaviest: Dictionary = {}
## Whether that motor's case hangs on its own output: on nothing the base
## holds still, it goes round with what it turns and lifts nothing against
## it, so nothing is weighed and no stall is found (said NOT FIXED instead).
var unfixed: bool = false
## The torque the weight asks of that motor to turn the driver on at each
## step of the sweeps, N·cm (less than 0 where the weight helps it on):
## Vector2(turns, needs), going on and, on the sweep back, back. What a hub's
## program stalls a move on, either way and from anywhere
## (HubProgram.reach_in); the stall above is the first going on from 0.
var asked := PackedVector2Array()
var asked_back := PackedVector2Array()
## Whether the motion came round with nothing meeting: after the turns
## checked every moving body is back where it was built, so they repeat.
var periodic: bool = false
## Parts with no exact shape, which nothing is judged against.
var unshaped: int = 0

var _sweep: Dictionary = {}
var _shapes: Dictionary = {}      ## brick id -> Exact.Shape
var _corners: Dictionary = {}     ## brick id -> its bounds' eight corners
var _body: Dictionary = {}        ## brick id -> its body
var _tested: Dictionary = {}      ## brick id -> [where it was last tested, the turn]
var _round: Dictionary = {}       ## brick id -> [its middle, the axis it is round about]
var _grams: Dictionary = {}       ## brick id -> [grams, the middle of its shape]
var _standing: Array = []         ## Exact.Item of each part that does not move
var _standing_keys := PackedInt64Array()
var _grid: Dictionary = {}        ## Vector3i -> PackedInt32Array of _standing
var _forgiven: Dictionary = {}    ## Vector2i(lower, higher) -> Exact.Forgiven, null or true
var _moves: Dictionary = {}       ## brick id -> true, for each part that moves


## Begin finding where the driver's motion stops: [param span] turns on, as
## Play turns it (the cycle), and a turn back, unless it came round on with
## nothing meeting (going back then passes the same places). [method
## stops_step] goes on with it a little at a time.
func begin_stops(span: float) -> void:
	meets = {}
	meets_back = {}
	stall = {}
	heaviest = {}
	asked = PackedVector2Array()
	asked_back = PackedVector2Array()
	periodic = false
	loop_reach = Vector2(-INF, INF)
	checked = Vector2.ZERO
	motor = int(motored.get(driver, 0))
	# Its case moves, and reaches the base only through the output it turns.
	# A case carried by something else that turns (a turntable another
	# motor turns) reaches it through that, and is weighed as before.
	var turns_on: Mechanism.Joint = model.joint_of(driver)
	unfixed = motor != 0 and moving.has(motor) and turns_on != null \
		and model.path(model.body_of(motor)).has(turns_on)
	stops_done = moving.is_empty()
	if stops_done:
		return
	if grab != null and grab.linkage != null and not grab.linkage.is_slide():
		loop_reach = _loop_reach()
	# The gear reading's own tree, every pose a function of the turn alone:
	# swept a pair at a time, over the whole of the cycle asked.
	_fast = grab == null and holds.is_empty()
	if _fast:
		_ready_clear()
		_sweep = {"phase": "ready", "n": 0, "keys": model.parts.keys(), "way": 1.0,
			"to": clampf(span, 1.0, MOST_TURNS)}
		return
	_ready_to_meet()
	_sweep = {"way": 1.0, "to": minf(clampf(span, 1.0, MOST_CHECKED), loop_reach.y)}
	_sweep_from(0.0)


## Go on finding where it stops for at most [param budget_ms]; true once done.
func stops_step(budget_ms: float) -> bool:
	if stops_done:
		return true
	var began: int = Time.get_ticks_usec()
	if _fast:
		while float(Time.get_ticks_usec() - began) / 1000.0 < budget_ms:
			if _fast_one():
				stops_done = true
				return true
		return false
	while float(Time.get_ticks_usec() - began) / 1000.0 < budget_ms:
		if not _sweep_one():
			continue
		if float(_sweep["way"]) > 0.0 and not (meets.is_empty() and _comes_round(checked.y)):
			_sweep = {"way": -1.0, "to": maxf(-BACK_TURNS, loop_reach.x)}
			_sweep_from(0.0)
			continue
		if float(_sweep["way"]) > 0.0:
			periodic = true
		if checked.x == 0.0:
			# Round on with nothing meeting, and back to where it began: going
			# back passes the same places.
			checked.x = -checked.y
		stops_done = true
		# A loop's pose kept where it was built again.
		placed(0.0)
		return true
	return false


## Where the driver stops going on, turns: where something meets, a motor
## stalls or its loop goes no further; INF for nowhere.
func stop_on() -> float:
	var at: float = loop_reach.y
	if not meets.is_empty():
		at = minf(at, float(meets["turns"]))
	if not stall.is_empty():
		at = minf(at, float(stall["turns"]))
	return at


## And going back, turns; -INF for nowhere.
func stop_back() -> float:
	var at: float = loop_reach.x
	if not meets_back.is_empty():
		at = maxf(at, float(meets_back["turns"]))
	return at


## The two parts that meet first going on, or none.
func meeting_pair() -> Array:
	if meets.is_empty():
		return []
	return [int(meets["key"]), int(meets["other"])]


## How far the driver's loop closes either way from where it was built, a
## turn at most: Linkage walked there and asked for the last of the way.
func _loop_reach() -> Vector2:
	var loop: Linkage = grab.linkage
	var start: Array = loop.kept_state()
	var out := Vector2(-INF, INF)
	for way: float in [1.0, -1.0]:
		loop.restore_kept(start)
		var asked: float = way * TAU * _grab_sign
		_walk_loop(asked)
		var got: float = loop.reach(asked)
		if absf(got - asked) > 1e-4:
			out[1 if way > 0.0 else 0] = got / (TAU * _grab_sign)
	loop.restore_kept(start)
	return out


## Each part's shape, reach and weight, and what stands still put in a grid
## to be found near what moves.
func _ready_to_meet() -> void:
	_ready_clear()
	for key: int in model.parts:
		_ready_part(key)


## [method _ready_to_meet] begun: what it fills emptied.
func _ready_clear() -> void:
	_shapes.clear()
	_corners.clear()
	_body.clear()
	_round.clear()
	_grams.clear()
	_standing.clear()
	_standing_keys = PackedInt64Array()
	_grid.clear()
	_forgiven.clear()
	_moves.clear()
	_run_links.clear()
	unshaped = 0
	for key: Variant in moving:
		_moves[int(key)] = true
	for chain: Mechanism.Chain in model.chains:
		if model.chain_runs(chain):
			for key: int in chain.links:
				_run_links[key] = true


## A chain's links as it runs (Mechanism.chain_runs): never tested for room.
## Each goes only where another of its links stood, round the loop the
## carrier holds, so what one could meet a link as built meets already; and
## on their sprockets' teeth they are where they work. Tested, a tellurion's
## chain stopped Earth's sprocket at 7.5°, its teeth into a link that stood
## still (ideas7).
var _run_links: Dictionary = {}


## And one part of it: its shape, and where it stands or how it moves.
func _ready_part(key: int) -> void:
	if _run_links.has(key):
		return
	var piece: Mechanism.Piece = model.parts[key]
	var shape: Exact.Shape = Exact.shape_for(library, piece.part)
	if shape == null or not shape.has_pieces():
		unshaped += 1
		shape = null
	else:
		_shapes[key] = shape
	if not _moves.has(key):
		if shape != null:
			var item := Exact.Item.new(shape, piece.at)
			for cell: Vector3i in Simulation._cells(item):
				var there: PackedInt32Array = _grid.get(cell, PackedInt32Array())
				there.append(_standing.size())
				_grid[cell] = there
			_standing.append(item)
			_standing_keys.append(key)
		return
	if piece.mesh != null:
		var box: AABB = piece.mesh.bounds
		var corners := PackedVector3Array()
		for n: int in 8:
			corners.append(box.position + box.size * Vector3(n & 1, (n >> 1) & 1, (n >> 2) & 1))
		_corners[key] = corners
		_body[key] = model.body_of(key)
		var round: int = Simulation._round_axis(library.parts.get(piece.part), box, shape)
		if round >= 0:
			_round[key] = [box.get_center(), Vector3(round == 0, round == 1, round == 2)]
		var info: PartLibrary.PartInfo = library.parts.get(piece.part)
		if info != null:
			_grams[key] = [Stability.grams(info), box.get_center()]


## The axis [param info]'s part is round about (0, 1 or 2 of its own), or -1:
## named as round, as wide as deep about it to 2 LDU, and its [param shape]
## round about the line through its box's middle (Exact.round_about): a gear,
## a wheel, an axle, a pin, a bush, a round brick; not a gear ring's quarter.
## A part with no shape is never tested, so is said round by its name and box.
static func _round_axis(info: PartLibrary.PartInfo, box: AABB, shape: Exact.Shape = null) -> int:
	if info == null:
		return -1
	var name: String = info.name.to_lower()
	var named: bool = false
	for word: String in ROUND_WORDS:
		if name.contains(word):
			named = true
			break
	if not named:
		return -1
	var best: int = -1
	for k: int in 3:
		var across: float = absf(box.size[(k + 1) % 3] - box.size[(k + 2) % 3])
		if across <= 2.0 and (best < 0 or across < absf(box.size[(best + 1) % 3]
				- box.size[(best + 2) % 3])) and (shape == null or Exact.round_about(shape, box, k)):
			best = k
	return best


## Where [param key] is tested with the part at [param at]: a part round
## about its own axis, turned about it alone since it was built, sweeps only
## where it is, so it is tested as it was built moved to where its middle has
## gone (Grab's _shape_at). An axle turning in its hole, a gear on its pin,
## then never meet them for being drawn in facets; and are not tested again
## till they go somewhere.
func _as_tested(key: int, at: Transform3D) -> Transform3D:
	var round: Array = _round.get(key, [])
	if round.is_empty() or not model.rest.has(key):
		return at
	var stood: Basis = (model.rest[key] as Transform3D).basis
	var axis: Vector3 = round[1]
	if absf((at.basis * axis).normalized().dot((stood * axis).normalized())) < 1.0 - 1e-6:
		return at
	var middle: Vector3 = round[0]
	return Transform3D(stood, at * middle - stood * middle)


static func _cells(item: Exact.Item) -> Array:
	var out: Array = []
	var lo := Vector3i((item.lo / GRID).floor())
	var hi := Vector3i((item.hi / GRID).floor())
	for x: int in range(lo.x, hi.x + 1):
		for y: int in range(lo.y, hi.y + 1):
			for z: int in range(lo.z, hi.z + 1):
				out.append(Vector3i(x, y, z))
	return out


func _sweep_from(at: float) -> void:
	var pose: Dictionary = placed(at)
	_sweep["at"] = at
	_sweep["step"] = 1.0 / 360.0
	_sweep["pose"] = pose
	_sweep["weight"] = _weight_up(pose)
	_sweep["needs"] = NAN
	_sweep["needs_at"] = 0.0
	# Where it was built every part is let be.
	_tested.clear()
	for key: Variant in pose:
		_tested[key] = [_as_tested(int(key), pose[key]), at]


## One step of the sweep: on to the next turn where nothing has gone more
## than [constant STEP_LDU], and what meets there. True when this way is done.
func _sweep_one() -> bool:
	var way: float = _sweep["way"]
	var at: float = _sweep["at"]
	var to: float = _sweep["to"]
	if (to - at) * way <= LEAST_STEP:
		return true
	var step: float = _sweep["step"]
	var next: float = at + way * step
	if (to - next) * way < 0.0:
		next = to
	var pose: Dictionary = placed(next)
	var was: Dictionary = _sweep["pose"]
	var travel: float = 0.0
	var moved: Dictionary = {}
	var shown: Dictionary = {}
	for key: Variant in pose:
		shown[key] = _as_tested(int(key), pose[key])
		var gone: float = _moved(int(key), _as_tested(int(key), was.get(key, pose[key])), shown[key])
		moved[key] = gone
		travel = maxf(travel, gone)
	if travel > STEP_LDU and absf(next - at) > LEAST_STEP * 2.0:
		_sweep["step"] = absf(next - at) * 0.5
		return false
	# A part is tested before another step like this one would take it more
	# than STEP_LDU from where it was last tested, and every part at the end.
	var last: bool = (to - next) * way <= LEAST_STEP
	var due: Dictionary = {}
	for key: Variant in pose:
		var tested: Array = _tested.get(key, [shown[key], at])
		if last or _moved(int(key), tested[0], shown[key]) + float(moved[key]) > STEP_LDU:
			due[key] = true
	var hit: Dictionary = {} if due.is_empty() else _meeting(pose, due)
	if not hit.is_empty():
		var found: Dictionary = _first_meeting(_clear_for(hit, at), next, hit)
		if way > 0.0:
			meets = found
			checked.y = float(found["turns"])
		else:
			meets_back = found
			checked.x = float(found["turns"])
		return true
	for key: Variant in due:
		_tested[key] = [shown[key], next]
	if motor != 0 and not unfixed:
		if way > 0.0:
			_weigh_step(at, next, pose)
		else:
			_weigh_back(at, next, pose)
	_sweep["at"] = next
	_sweep["pose"] = pose
	if way > 0.0:
		checked.y = next
	else:
		checked.x = next
	# The next step as long as takes the part that goes furthest most of
	# STEP_LDU.
	var grow: float = 2.0 if travel <= 0.0 else clampf(STEP_LDU * 0.9 / travel, 0.5, 2.0)
	_sweep["step"] = clampf(absf(next - at) * grow, LEAST_STEP, MOST_STEP)
	return last


## How far any point of a part has gone from [param from] to [param to],
## LDU: a corner of its bounds' furthest (a turn and a slide move each point
## by an affine sum of where it is, which is greatest at a corner).
func _moved(key: int, from: Transform3D, to: Transform3D) -> float:
	var most: float = 0.0
	for corner: Vector3 in _corners.get(key, PackedVector3Array()):
		most = maxf(most, (from * corner).distance_to(to * corner))
	return most


# -- the sweep a pair at a time --------------------------------------------------------
#
# sweepfast (2026-12-07): the sweep above steps every moving part together,
# as far as the fastest goes 2 LDU, and tests every due part against all the
# others at each step. On the orrery that was 2,200 steps a crank turn at
# 11 ms each, 36 minutes for the 64 turns it checked, and nearly two hours
# for the whole of Neptune's 285.8. A gear reading's tree (no drag, no holds)
# poses every part as a function of the turn alone, so here each pair that
# can meet is swept on its own:
#   - each moving part's tested box is carried by its joints (_chain), and
#     goes no faster than the sum of each joint's rate times how far the box
#     can be from its line (_speed), so where two boxes are apart nothing
#     needs testing until the gap could close, and near they are tested every
#     STEP_LDU either goes, as the sweep above tests a part;
#   - what can never reach another is never paired: the boxes of where each
#     could ever be (_reach), and about a line every joint that moves them is
#     parallel to, how near and far from it and how far along it each comes
#     (_annulus): Venus's arm and Mercury's ring go round one line, 22 LDU
#     apart;
#   - a pair moved by one joint, or two on one line, repeats after a turn of
#     it against the other (_period), and is swept that far only;
#   - toothed pairs in mesh, forgiven always, are never swept.
# The first meeting is then found between the last turn its pair was clear
# and the first it met, as before, over every part that is paired.

## A part whose tested box goes no faster than this, LDU a turn of the
## driver, stands still as tested: a gear on its own axle.
const STILL_LDU := 1e-6
## Lines as near parallel as this (the cosine), and as near as this (LDU),
## are one.
const SAME_WAY := 1.0 - 1e-6
const SAME_LINE := 1e-3
## How long one pair is swept before the slice reads its clock, µs.
const PAIR_US := 1500
## Pieces a ring of them takes in at a time ([method _piece_ring]).
const RING_PIECES := 100

## Whether this sweep is the one a pair at a time.
var _fast: bool = false
var _chain: Dictionary = {}       ## brick id -> Array of Mechanism.Joint that turn it, ground first
var _carry: Dictionary = {}       ## brick id -> those that move its tested box
var _spun: Dictionary = {}        ## brick id -> its middle, for a part tested as moved by it alone
var _speed: Dictionary = {}       ## brick id -> LDU a turn its tested box's corners go at most
var _reach: Dictionary = {}       ## brick id -> [lo, hi] of where its tested box can ever be
var _box: Dictionary = {}         ## brick id -> its shape's box's eight corners where it was built
var _still: Dictionary = {}       ## brick id -> Exact.Item, for a part that never moves as tested
var _order: Dictionary = {}       ## brick id -> its place in placed()'s order
var _annuli: Dictionary = {}      ## "key line" -> [_annulus]
var _piece_rings: Dictionary = {} ## "key line" -> [_piece_ring so far, the next piece]
var _pending: bool = false        ## a ring of pieces asked for is not all in yet
var _pairs: Array = []            ## [key, other, period] of each pair swept
var _live: Array = []             ## the moving parts paired, in placed()'s order


## One piece of the sweep a pair at a time, none longer than a few ms: true
## once it is all done.
func _fast_one() -> bool:
	var n: int = _sweep["n"]
	match str(_sweep["phase"]):
		"ready":
			var keys: Array = _sweep["keys"]
			if n < keys.size():
				_ready_part(int(keys[n]))
				_sweep["n"] = n + 1
				return false
			_order.clear()
			for key: Variant in placed(0.0):
				_order[int(key)] = _order.size()
			_chain.clear()
			_carry.clear()
			_spun.clear()
			_speed.clear()
			_reach.clear()
			_box.clear()
			_still.clear()
			_annuli.clear()
			_piece_rings.clear()
			_pairs.clear()
			var movers: Array = _order.keys().filter(func(key: int) -> bool: return _shapes.has(key))
			_sweep.merge({"phase": "parts", "n": 0, "movers": movers}, true)
		"parts":
			var movers: Array = _sweep["movers"]
			if n < movers.size():
				_fast_part(int(movers[n]))
				_sweep["n"] = n + 1
				return false
			_sweep.merge({"phase": "near", "n": 0, "maybe": []}, true)
		"near":
			var movers: Array = _sweep["movers"]
			if n < movers.size():
				_near(n, movers, _sweep["maybe"])
				_sweep["n"] = n + 1
				return false
			_sweep.merge({"phase": "pair", "n": 0}, true)
		"pair":
			var maybe: Array = _sweep["maybe"]
			if n < maybe.size():
				var pair: Vector2i = maybe[n]
				if _pair_up(pair.x, pair.y):
					_sweep["n"] = n + 1
				return false
			var live: Dictionary = {}
			for pair: Array in _pairs:
				live[pair[0]] = true
				if _moves.has(pair[1]):
					live[pair[1]] = true
			_live = live.keys()
			_live.sort_custom(func(a: int, b: int) -> bool: return int(_order[a]) < int(_order[b]))
			_sweep_way(1.0)
		"sweep":
			if n >= _pairs.size():
				return _swept()
			if _sweep_pair(_pairs[n]):
				_sweep.merge({"n": n + 1, "s": -1.0}, true)
		"bisect":
			return _bisect_one()
		"weigh":
			if _weigh_one():
				if float(_sweep["way"]) > 0.0 and checked.x < 0.0 and not periodic:
					_sweep["way"] = -1.0
					_sweep["to"] = checked.x
					_sweep_from(0.0)
					return false
				placed(0.0)
				return true
	return false


## Each moving part's joints, how fast its tested box goes, and where it can
## ever be.
func _fast_part(key: int) -> void:
	var body: int = model.body_of(int(followers[key]) if followers.has(key) else key)
	var chain: Array = []
	for joint: Mechanism.Joint in model.path(body):
		if joint.rate != 0.0:
			chain.append(joint)
	_chain[key] = chain
	var at: Transform3D = model.rest[key]
	var shape: Exact.Shape = _shapes[key]
	var corners := PackedVector3Array()
	for n: int in 8:
		corners.append(at * (shape.lo + (shape.hi - shape.lo) * Vector3(n & 1, (n >> 1) & 1, (n >> 2) & 1)))
	_box[key] = corners
	var carry: Array = chain
	var round: Array = _round.get(key, [])
	if not round.is_empty():
		# Tested as moved by its middle alone while every joint turns it about
		# lines along its own axis ([method _as_tested]); then the joints whose
		# lines run through its middle never move it.
		var axis: Vector3 = (at.basis * (round[1] as Vector3)).normalized()
		var along: bool = true
		for joint: Mechanism.Joint in chain:
			along = along and absf(axis.dot(joint.way.normalized())) >= SAME_WAY
		if along:
			var middle: Vector3 = at * (round[0] as Vector3)
			_spun[key] = middle
			carry = chain.duplicate()
			while not carry.is_empty() and Simulation._off_line(middle, (carry.back() as Mechanism.Joint).point,
					(carry.back() as Mechanism.Joint).way) < SAME_LINE:
				carry.pop_back()
	_carry[key] = carry
	var speed: float = 0.0
	if _spun.has(key):
		speed = Simulation._speed_of(_spun[key], carry)
	else:
		for corner: Vector3 in corners:
			speed = maxf(speed, Simulation._speed_of(corner, carry))
	_speed[key] = speed
	if speed <= STILL_LDU:
		var item := Exact.Item.new(shape, _as_tested(key, at))
		_still[key] = item
		_reach[key] = [item.lo, item.hi]
		return
	var first: Mechanism.Joint = carry[0]
	var ring: Array = _annulus(key, first.point, first.way.normalized())
	if not ring.is_empty():
		_reach[key] = Simulation._ring_box(ring, first.point, first.way.normalized())
		return
	# Joints on lines across each other: within the furthest any corner can
	# be from the first joint's point.
	var most: float = 0.0
	if _spun.has(key):
		var middle: Vector3 = _spun[key]
		var size: float = 0.0
		for corner: Vector3 in corners:
			size = maxf(size, corner.distance_to(middle))
		most = Simulation._chain_reach(middle, carry) + size
	else:
		for corner: Vector3 in corners:
			most = maxf(most, Simulation._chain_reach(corner, carry))
	_reach[key] = [first.point - Vector3.ONE * most, first.point + Vector3.ONE * most]


## How far [param point] can be from [param chain]'s first joint's point,
## LDU, as every joint turns: from its last's point, and on from each joint's
## point to the one before (each turn keeps those apart as they were).
static func _chain_reach(point: Vector3, chain: Array) -> float:
	var k: int = chain.size() - 1
	var reach: float = point.distance_to((chain[k] as Mechanism.Joint).point)
	for i: int in range(k - 1, -1, -1):
		reach += (chain[i + 1] as Mechanism.Joint).point.distance_to((chain[i] as Mechanism.Joint).point)
	return reach


## How fast [param point] (where it was built) can go as [param chain]'s
## joints turn, LDU a turn of the driver: each joint's rate times how far the
## point can be from its line, as far as from its last joint's line, and no
## further than [method _chain_reach] from each joint before.
static func _speed_of(point: Vector3, chain: Array) -> float:
	if chain.is_empty():
		return 0.0
	var k: int = chain.size() - 1
	var last: Mechanism.Joint = chain[k]
	var sum: float = absf(last.rate) * Simulation._off_line(point, last.point, last.way)
	var reach: float = point.distance_to(last.point)
	for i: int in range(k - 1, -1, -1):
		var joint: Mechanism.Joint = chain[i]
		reach += (chain[i + 1] as Mechanism.Joint).point.distance_to(joint.point)
		sum += absf(joint.rate) * reach
	return TAU * sum


## How far [param point] is from the line through [param on] along [param way].
static func _off_line(point: Vector3, on: Vector3, way: Vector3) -> float:
	var off: Vector3 = point - on
	var unit: Vector3 = way.normalized()
	return (off - unit * off.dot(unit)).length()


## Where part [param key]'s tested box can ever be about the line through
## [param point] along [param way] (a unit vector), when every joint that
## moves it is parallel to the line: [least and most distance from the line,
## least and most along it]; empty when one is not. With [param pieces], of
## its own convex pieces rather than its box: a gear ring quarter's box
## reaches in to the ring's middle, the quarter a band at its rim.
func _annulus(key: int, point: Vector3, way: Vector3, pieces: bool = false) -> Array:
	var said: String = "%d %s %s %s" % [key, point, way, pieces]
	if _annuli.has(said):
		return _annuli[said]
	var carry: Array = _carry.get(key, []) if float(_speed.get(key, 0.0)) > STILL_LDU else []
	var ring: Array = []
	var parallel: bool = true
	for joint: Mechanism.Joint in carry:
		parallel = parallel and absf(joint.way.normalized().dot(way)) >= SAME_WAY
	var corners: PackedVector3Array = _box[key] if _box.has(key) else Simulation._corners_of(_still[key])
	if pieces and _spun.has(key) and parallel and not carry.is_empty():
		# Its pieces' corners where it was built, round its middle below.
		corners = PackedVector3Array()
		for piece: Exact.Piece in (_shapes[key] as Exact.Shape).pieces:
			for vert: Vector3 in piece.verts:
				corners.append((model.rest[key] as Transform3D) * vert)
	if not parallel:
		ring = []
	elif carry.is_empty():
		ring = _piece_ring(key, (_still[key] as Exact.Item).at, point, way) if pieces \
			else Simulation._box_ring(corners, point, way)
		if ring.is_empty():
			return ring
	else:
		var inner: Mechanism.Joint = carry.back()
		if _spun.has(key):
			var middle: Vector3 = _spun[key]
			var off: float = Simulation._off_line(middle, inner.point, way)
			ring = [off, off, middle.dot(way), middle.dot(way)]
		elif pieces:
			ring = _piece_ring(key, model.rest[key], inner.point, way)
			if ring.is_empty():
				return ring
		else:
			ring = Simulation._box_ring(corners, inner.point, way)
		# Carried round each joint before it, then round the line asked.
		var from: Vector3 = inner.point
		for i: int in range(carry.size() - 2, -1, -1):
			var joint: Mechanism.Joint = carry[i]
			ring = Simulation._round_line(ring, Simulation._off_line(from, joint.point, way))
			from = joint.point
		ring = Simulation._round_line(ring, Simulation._off_line(from, point, way))
		if _spun.has(key):
			# The box, unturned, about its middle wherever that goes.
			var middle: Vector3 = _spun[key]
			var wide: float = 0.0
			var down: float = INF
			var up: float = -INF
			for corner: Vector3 in corners:
				var off: Vector3 = corner - middle
				var along: float = off.dot(way)
				wide = maxf(wide, (off - way * along).length())
				down = minf(down, along)
				up = maxf(up, along)
			ring = [maxf(0.0, float(ring[0]) - wide), float(ring[1]) + wide, float(ring[2]) + down,
				float(ring[3]) + up]
	_annuli[said] = ring
	return ring


## A ring about a line carried round another line [param apart] LDU from it
## and parallel: how near and far from that one it can come.
static func _round_line(ring: Array, apart: float) -> Array:
	var near: float = float(ring[0])
	var far: float = float(ring[1])
	var least: float = 0.0
	if apart < near:
		least = near - apart
	elif apart > far:
		least = apart - far
	return [least, apart + far, ring[2], ring[3]]


## A box's [param corners] about the line through [param point] along
## [param way]: [least and most distance from it, least and most along it].
## Least is to the box's shadow on a plane across the line, 0 where the line
## goes through it.
static func _box_ring(corners: PackedVector3Array, point: Vector3, way: Vector3) -> Array:
	var u: Vector3 = way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var v: Vector3 = way.cross(u)
	var flat := PackedVector2Array()
	var most: float = 0.0
	var down: float = INF
	var up: float = -INF
	for corner: Vector3 in corners:
		var off: Vector3 = corner - point
		var spot := Vector2(off.dot(u), off.dot(v))
		flat.append(spot)
		most = maxf(most, spot.length())
		down = minf(down, corner.dot(way))
		up = maxf(up, corner.dot(way))
	return [Simulation._shadow_off(flat), most, down, up]


## How near the middle of a plane comes to the convex hull of [param flat]
## (points on it): 0 inside.
static func _shadow_off(flat: PackedVector2Array) -> float:
	var hull: PackedVector2Array = Geometry2D.convex_hull(flat)
	if hull.size() >= 4 and Geometry2D.is_point_in_polygon(Vector2.ZERO, hull):
		return 0.0
	if hull.size() < 2:
		return hull[0].length() if hull.size() == 1 else 0.0
	var least: float = INF
	for i: int in hull.size() - 1:
		least = minf(least, Geometry2D.get_closest_point_to_segment(Vector2.ZERO, hull[i], hull[i + 1]).length())
	return least


## [method _box_ring] of part [param key]'s convex pieces as it stands at
## [param at]: least the nearest any piece's shadow comes, the rest of their
## corners. [constant RING_PIECES] pieces a call, kept between calls (a beam
## 15 has 1,655): the ring once every piece is in, else empty, and
## [member _pending] set.
func _piece_ring(key: int, at: Transform3D, point: Vector3, way: Vector3) -> Array:
	var said: String = "%d %s %s" % [key, point, way]
	var got: Array = _piece_rings.get(said, [INF, 0.0, INF, -INF, 0])
	var shape: Exact.Shape = _shapes[key]
	var from: int = got[4]
	if from < shape.pieces.size():
		var u: Vector3 = way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		var v: Vector3 = way.cross(u)
		for p: int in range(from, mini(from + RING_PIECES, shape.pieces.size())):
			var flat := PackedVector2Array()
			for vert: Vector3 in shape.pieces[p].verts:
				var corner: Vector3 = at * vert
				var off: Vector3 = corner - point
				var spot := Vector2(off.dot(u), off.dot(v))
				flat.append(spot)
				got[1] = maxf(got[1], spot.length())
				got[2] = minf(got[2], corner.dot(way))
				got[3] = maxf(got[3], corner.dot(way))
			if not flat.is_empty():
				got[0] = minf(got[0], Simulation._shadow_off(flat))
		got[4] = mini(from + RING_PIECES, shape.pieces.size())
		_piece_rings[said] = got
	if int(got[4]) < shape.pieces.size():
		_pending = true
		return []
	return got.slice(0, 4)


## The box round a ring about the line through [param point] along [param
## way]: [lo, hi].
static func _ring_box(ring: Array, point: Vector3, way: Vector3) -> Array:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var far: float = float(ring[1])
	for along: float in [float(ring[2]), float(ring[3])]:
		var at: Vector3 = point + way * (along - point.dot(way))
		lo = lo.min(at)
		hi = hi.max(at)
	var across := Vector3(sqrt(maxf(0.0, 1.0 - way.x * way.x)), sqrt(maxf(0.0, 1.0 - way.y * way.y)),
		sqrt(maxf(0.0, 1.0 - way.z * way.z))) * far
	return [lo - across, hi + across]


static func _corners_of(item: Exact.Item) -> PackedVector3Array:
	var out := PackedVector3Array()
	for n: int in 8:
		out.append(item.at * (item.shape.lo + (item.shape.hi - item.shape.lo) * Vector3(n & 1, (n >> 1) & 1, (n >> 2) & 1)))
	return out


## The pairs moving part [param n] of [param movers] could make, by where
## each can ever be, put in [param maybe]: with each moving part after it,
## and each part that stands.
func _near(n: int, movers: Array, maybe: Array) -> void:
	var key: int = movers[n]
	var reach: Array = _reach[key]
	var lo: Vector3 = reach[0]
	var hi: Vector3 = reach[1]
	for m: int in range(n + 1, movers.size()):
		var other: int = movers[m]
		if grab == null and _body.get(key, -1) == _body.get(other, -2):
			continue
		var theirs: Array = _reach[other]
		if Simulation._apart(lo, hi, theirs[0], theirs[1]):
			continue
		maybe.append(Vector2i(key, other))
	for s: int in _standing.size():
		var item: Exact.Item = _standing[s]
		if not Simulation._apart(lo, hi, item.lo, item.hi):
			maybe.append(Vector2i(key, _standing_keys[s]))


## Whether two boxes overlap by no more than TAU along some axis, as
## Exact.candidates passes them by.
static func _apart(lo: Vector3, hi: Vector3, o_lo: Vector3, o_hi: Vector3) -> bool:
	return minf(hi.x, o_hi.x) - maxf(lo.x, o_lo.x) <= Exact.TAU \
		or minf(hi.y, o_hi.y) - maxf(lo.y, o_lo.y) <= Exact.TAU \
		or minf(hi.z, o_hi.z) - maxf(lo.z, o_lo.z) <= Exact.TAU


## [param key] (moving) and [param other] swept as a pair, unless about a
## line they both go round they never come near, or they are toothed parts
## in mesh. False while a ring of pieces it needs is still being taken in:
## asked again.
func _pair_up(key: int, other: int) -> bool:
	if not _still.has(other) and not _moves.has(other):
		_still[other] = _standing[_standing_keys.find(other)]
		_box[other] = Simulation._corners_of(_still[other])
	var lines: Array = []
	for one: int in [key, other]:
		var carry: Array = _carry.get(one, []) if float(_speed.get(one, 0.0)) > STILL_LDU else []
		if not carry.is_empty():
			lines.append(carry[0])
	for pieces: bool in [false, true]:
		for joint: Mechanism.Joint in lines:
			var way: Vector3 = joint.way.normalized()
			_pending = false
			var mine: Array = _annulus(key, joint.point, way, pieces)
			var theirs: Array = _annulus(other, joint.point, way, pieces)
			if _pending:
				return false
			if not mine.is_empty() and not theirs.is_empty() and (float(mine[1]) < float(theirs[0])
					or float(theirs[1]) < float(mine[0]) or float(mine[3]) < float(theirs[2])
					or float(theirs[3]) < float(mine[2])):
				return true
	var pair := Vector2i(mini(key, other), maxi(key, other))
	if not _forgiven.has(pair):
		_forgiven[pair] = _forgive(pair.x, pair.y)
	if not _forgiven[pair] is bool:
		_pairs.append([key, other, _period(key, other)])
	return true


## Turns of the driver after which [param key] and [param other] stand as
## they did against each other again: one joint's turn when one joint moves
## the one against the other, or two on one line, each the other's way; 0
## when they never move against each other; INF when nothing short is
## known.
func _period(key: int, other: int) -> float:
	var one: Array = _carry.get(key, []) if float(_speed.get(key, 0.0)) > STILL_LDU else []
	var two: Array = _carry.get(other, []) if float(_speed.get(other, 0.0)) > STILL_LDU else []
	if not _spun.has(key) and not _spun.has(other):
		# The joints both hang from move them together.
		var common: int = 0
		while common < mini(one.size(), two.size()) and one[common] == two[common]:
			common += 1
		one = one.slice(common)
		two = two.slice(common)
		if one.is_empty() and two.is_empty():
			return 0.0
		if one.size() == 1 and two.size() == 1:
			var a: Mechanism.Joint = one[0]
			var b: Mechanism.Joint = two[0]
			var dot: float = a.way.normalized().dot(b.way.normalized())
			if absf(dot) >= SAME_WAY and Simulation._off_line(b.point, a.point, a.way) < SAME_LINE:
				var rate: float = absf(b.rate * signf(dot) - a.rate)
				return 0.0 if rate < STILL else 1.0 / rate
	var joints: Dictionary = {}
	for joint: Mechanism.Joint in one + two:
		joints[joint] = true
	if joints.is_empty():
		return 0.0
	if joints.size() == 1:
		return 1.0 / absf((joints.keys()[0] as Mechanism.Joint).rate)
	return INF


## Where part [param key] stands with the driver turned [param turns], as
## [method placed] has it.
func _placed_one(key: int, turns: float) -> Transform3D:
	var at := Transform3D.IDENTITY
	var angle: float = turns * TAU
	for joint: Mechanism.Joint in _chain[key]:
		var turn := Basis(joint.way, joint.rate * angle)
		var both: Transform3D = at * Transform3D(turn, joint.point - turn * joint.point)
		at = Transform3D(both.basis.orthonormalized(), both.origin)
	return at * (model.rest[key] as Transform3D)


## Begin sweeping every pair [param way] (1 on, -1 back).
func _sweep_way(way: float) -> void:
	_sweep["phase"] = "sweep"
	_sweep["way"] = way
	if way < 0.0:
		_sweep["to"] = maxf(-BACK_TURNS, loop_reach.x)
	_sweep["n"] = 0
	_sweep["s"] = -1.0
	_sweep["best"] = {}
	_sweep["best_s"] = INF


## Tests of one pair along its sweep, for [constant PAIR_US] at most: true
## once the pair is done, met or swept as far as it goes before it repeats.
## Apart, nothing is tested till the gap could close at both their speeds;
## near, every STEP_LDU either goes.
func _sweep_pair(pair: Array) -> bool:
	var key: int = pair[0]
	var other: int = pair[1]
	var period: float = pair[2]
	var way: float = _sweep["way"]
	var end: float = absf(float(_sweep["to"]))
	if period > 0.0:
		end = minf(end, period)
	var best: float = _sweep["best_s"]
	var s: float = _sweep["s"]
	var was: float = float(_sweep.get("was", 0.0))
	if s < 0.0:
		# Two that never move against each other are tested once, at the
		# end, as the sweep above tests every part there.
		s = end if period == 0.0 else 0.0
		was = 0.0
	var mine: float = _speed[key]
	var theirs: float = float(_speed.get(other, 0.0))
	var both: float = mine + theirs
	var near: float = STEP_LDU / maxf(mine, theirs) if maxf(mine, theirs) > STILL_LDU else INF
	var shape: Exact.Shape = _shapes[key]
	var still: Exact.Item = _still.get(key)
	var other_still: Exact.Item = _still.get(other)
	var began: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() - began < PAIR_US:
		# Past where another pair met first, it is tested there, not left: its
		# last test may be well short of that turn, and a meeting of its own
		# in between came after the other's clear test, where the first turn
		# was looked for from (simopen's differential: a kart part met a brick
		# at -3.3° going back, said at -4.1°, the bisection begun at -4.11°
		# from another pair's clear test while this pair's last was at 0°).
		# Two that never move against each other meet everywhere or nowhere.
		var cut: bool = false
		if s > best:
			if period == 0.0 or best <= was:
				return true
			s = best
			cut = true
		var turns: float = way * s
		var at: Transform3D
		var tested: Transform3D
		var lo: Vector3
		var hi: Vector3
		if still != null:
			tested = still.at
			lo = still.lo
			hi = still.hi
		else:
			at = _placed_one(key, turns)
			tested = _as_tested(key, at)
			var box: Array = Exact.box_in(shape.lo, shape.hi, tested)
			lo = box[0]
			hi = box[1]
		var other_at: Transform3D
		var other_tested: Transform3D
		var o_lo: Vector3
		var o_hi: Vector3
		if other_still != null:
			other_tested = other_still.at
			o_lo = other_still.lo
			o_hi = other_still.hi
		else:
			other_at = _placed_one(other, turns)
			other_tested = _as_tested(other, other_at)
			var box: Array = Exact.box_in(_shapes[other].lo, _shapes[other].hi, other_tested)
			o_lo = box[0]
			o_hi = box[1]
		# The most they stand apart along any axis (less than -TAU: near).
		var gap: float = maxf(maxf(maxf(lo.x - o_hi.x, o_lo.x - hi.x), maxf(lo.y - o_hi.y, o_lo.y - hi.y)),
			maxf(lo.z - o_hi.z, o_lo.z - hi.z))
		if gap < -Exact.TAU and s > 0.0:
			if still != null:
				at = _placed_one(key, turns)
			var item: Exact.Item = still if still != null else Exact.Item.new(shape, tested)
			var other_item: Exact.Item = other_still
			var other_turned: Exact.Item = other_still
			if other_still == null:
				other_item = Exact.Item.new(_shapes[other], other_tested)
				other_turned = Exact.Item.new(_shapes[other], other_at)
			elif _moves.has(other):
				other_turned = Exact.Item.new(_shapes[other], _placed_one(other, turns))
			var hit: Dictionary = _judge(key, item, Exact.Item.new(shape, at), other, other_item, other_turned)
			if not hit.is_empty():
				# Met at the same turn as the pair before: the first turn is
				# looked for from the earlier of the two clear tests.
				if s >= best:
					_sweep["best_was"] = minf(float(_sweep["best_was"]), was)
					return true
				_sweep["best"] = hit
				_sweep["best_s"] = s
				_sweep["best_was"] = was
				return true
		if s >= end or cut:
			return true
		var step: float = near
		if gap >= -Exact.TAU:
			step = maxf(step, (gap + Exact.TAU) / both) if both > STILL_LDU else INF
		was = s
		s = minf(s + step, end)
	_sweep["s"] = s
	_sweep["was"] = was
	return false


## Every pair swept this way: on to where they first meet, or the other way,
## or done.
func _swept() -> bool:
	var way: float = _sweep["way"]
	var best: Dictionary = _sweep["best"]
	if not best.is_empty():
		_sweep["phase"] = "bisect"
		_sweep["low"] = way * float(_sweep["best_was"])
		_sweep["high"] = way * float(_sweep["best_s"])
		_sweep["hit"] = best
		_sweep["n"] = 0
		return false
	if way > 0.0:
		checked.y = float(_sweep["to"])
	else:
		checked.x = float(_sweep["to"])
	return _way_done()


## The first turn where they meet, between [code]low[/code] (clear) and
## [code]high[/code] (met), one halving at a time: every part paired is
## tested there, as [method _first_meeting] does.
func _bisect_one() -> bool:
	var low: float = _sweep["low"]
	var high: float = _sweep["high"]
	var n: int = _sweep["n"]
	if absf(high - low) > MEET_TO and n < 40:
		var middle: float = (low + high) * 0.5
		var pose: Dictionary = {}
		for key: int in _live:
			pose[key] = _placed_one(key, middle)
		var there: Dictionary = _meeting(pose)
		if there.is_empty():
			_sweep["low"] = middle
		else:
			_sweep["high"] = middle
			_sweep["hit"] = there
		_sweep["n"] = n + 1
		return false
	var found: Dictionary = (_sweep["hit"] as Dictionary).duplicate()
	found["turns"] = high
	found["clear"] = low
	if float(_sweep["way"]) > 0.0:
		meets = found
		checked.y = high
	else:
		meets_back = found
		checked.x = high
	return _way_done()


## A way swept: back next, unless it came round with nothing meeting; then
## the motor weighed over what was checked; then done.
func _way_done() -> bool:
	var way: float = _sweep["way"]
	if way > 0.0:
		if not (meets.is_empty() and _comes_round(checked.y)):
			_sweep_way(-1.0)
			return false
		periodic = true
		checked.x = -checked.y
	if motor != 0 and not unfixed:
		_sweep = {"phase": "weigh", "n": 0, "way": 1.0, "to": checked.y}
		_sweep_from(0.0)
		return false
	placed(0.0)
	return true


## One step of the motor's weighing over what was checked, with the steps
## [method _sweep_one] takes: true when this way is done.
func _weigh_one() -> bool:
	var way: float = _sweep["way"]
	var at: float = _sweep["at"]
	var to: float = _sweep["to"]
	if (to - at) * way <= LEAST_STEP:
		return true
	var step: float = _sweep["step"]
	var next: float = at + way * step
	if (to - next) * way < 0.0:
		next = to
	var pose: Dictionary = placed(next)
	var was: Dictionary = _sweep["pose"]
	var travel: float = 0.0
	for key: Variant in pose:
		travel = maxf(travel, _moved(int(key), _as_tested(int(key), was.get(key, pose[key])),
			_as_tested(int(key), pose[key])))
	if travel > STEP_LDU and absf(next - at) > LEAST_STEP * 2.0:
		_sweep["step"] = absf(next - at) * 0.5
		return false
	if way > 0.0:
		_weigh_step(at, next, pose)
	else:
		_weigh_back(at, next, pose)
	_sweep["at"] = next
	_sweep["pose"] = pose
	var grow: float = 2.0 if travel <= 0.0 else clampf(STEP_LDU * 0.9 / travel, 0.5, 2.0)
	_sweep["step"] = clampf(absf(next - at) * grow, LEAST_STEP, MOST_STEP)
	return (to - next) * way <= LEAST_STEP


## The last turn where the parts that met were tested clear: the first
## meeting is looked for from there.
func _clear_for(hit: Dictionary, at: float) -> float:
	var clear: float = at
	for key: Variant in [hit["key"], hit["other"]]:
		if _tested.has(key):
			var turn: float = float((_tested[key] as Array)[1])
			clear = minf(clear, turn) if float(_sweep["way"]) > 0.0 else maxf(clear, turn)
	return clear


## Whether turning on for [param span] turns brings every moving body back
## where it was built (each turns a whole number of times), so turning back
## passes the same places.
func _comes_round(span: float) -> bool:
	if grab != null or absf(span - roundf(span)) > 1e-6:
		return false
	for body: Variant in rates:
		var times: float = float(rates[body]) * span
		if absf(times - roundf(times)) > 1e-6:
			return false
	return true


## Bisected between [param clear] (nothing meets) and [param met] (something
## does) to [constant MEET_TO]: the first turn where they meet.
func _first_meeting(clear: float, met: float, hit: Dictionary) -> Dictionary:
	var low: float = clear
	var high: float = met
	for _n: int in 40:
		if absf(high - low) <= MEET_TO:
			break
		var middle: float = (low + high) * 0.5
		var there: Dictionary = _meeting(placed(middle))
		if there.is_empty():
			low = middle
		else:
			high = middle
			hit = there
	var out: Dictionary = hit.duplicate()
	out["turns"] = high
	out["clear"] = low
	return out


## The first moving part that meets another at [param pose] (brick id ->
## Transform3D), by their exact shapes: {key, other, depth}, or empty. Only
## the parts in [param due] (with what they reach) when it is given.
func _meeting(pose: Dictionary, due: Dictionary = {}) -> Dictionary:
	var items: Array = []
	var keys: Array = []
	var turned: Dictionary = {}   ## index -> Exact.Item as it is turned, where that differs
	for key: Variant in pose:
		var shape: Exact.Shape = _shapes.get(int(key))
		if shape == null:
			continue
		var tested: Transform3D = _as_tested(int(key), pose[key])
		if tested != pose[key]:
			turned[items.size()] = Exact.Item.new(shape, pose[key])
		items.append(Exact.Item.new(shape, tested))
		keys.append(int(key))
	var every: bool = due.is_empty()
	for pair: Vector2i in Exact.candidates(items, Exact.TAU):
		var one: int = keys[pair.x]
		var other: int = keys[pair.y]
		if not every and not due.has(one) and not due.has(other):
			continue
		# One body of the gear reading never moves against itself.
		if grab == null and _body.get(one, -1) == _body.get(other, -2):
			continue
		var hit: Dictionary = _judge(one, items[pair.x], turned.get(pair.x, items[pair.x]), other,
			items[pair.y], turned.get(pair.y, items[pair.y]))
		if not hit.is_empty():
			return hit
	for n: int in items.size():
		if not every and not due.has(keys[n]):
			continue
		var item: Exact.Item = items[n]
		var seen: Dictionary = {}
		for cell: Vector3i in Simulation._cells(item):
			for s: int in _grid.get(cell, PackedInt32Array()):
				if seen.has(s):
					continue
				seen[s] = true
				var other: Exact.Item = _standing[s]
				if minf(item.hi.x, other.hi.x) - maxf(item.lo.x, other.lo.x) <= Exact.TAU \
						or minf(item.hi.y, other.hi.y) - maxf(item.lo.y, other.lo.y) <= Exact.TAU \
						or minf(item.hi.z, other.hi.z) - maxf(item.lo.z, other.lo.z) <= Exact.TAU:
					continue
				var key: int = _standing_keys[s]
				if pose.has(key):
					continue
				var hit: Dictionary = _judge(keys[n], item, turned.get(n, item), key, other, other)
				if not hit.is_empty():
					return hit
	return {}


## Whether two parts, the first moving, meet: as they were built they are
## let be, and what they were built into each other by, a joint's own pieces
## on its line, and toothed parts in mesh are forgiven ([method _forgive]).
## Each comes as it is tested ([method _as_tested]) and as it is turned: two
## that have not turned against each other are let be, the rest judged as
## tested.
func _judge(key: int, item: Exact.Item, item_turned: Exact.Item, other: int, other_item: Exact.Item,
		other_turned: Exact.Item) -> Dictionary:
	var rest_one: Transform3D = model.rest.get(key, item_turned.at)
	var rest_other: Transform3D = model.rest.get(other, other_turned.at)
	var now: Transform3D = item_turned.at.affine_inverse() * other_turned.at
	var was: Transform3D = rest_one.affine_inverse() * rest_other
	if now.origin.distance_to(was.origin) < 0.01 \
			and Quaternion(now.basis.orthonormalized() * was.basis.orthonormalized().inverse()).get_angle() < 1e-4:
		return {}
	var low: int = mini(key, other)
	var pair := Vector2i(low, maxi(key, other))
	if not _forgiven.has(pair):
		_forgiven[pair] = _forgive(pair.x, pair.y)
	var but: Variant = _forgiven[pair]
	if but is bool:
		return {}
	var a: Exact.Item = item if key == low else other_item
	var b: Exact.Item = other_item if key == low else item
	var hit: Dictionary = Exact.clash(a, b) if but == null else Exact.clash_but(a, b, but)
	if hit.is_empty():
		return {}
	return {"key": key, "other": other, "depth": float(hit["depth"])}


## What two parts are forgiven when one moves against the other: true for two
## toothed parts in mesh, gears or a pinion and its rack, whose teeth pass
## through each other's drawn shapes as they go round (Grab forgives a pair
## built into each other whole), or that come into mesh as a ring's arc comes
## round (Mechanism.meshes_coming_round); else the pieces each joint between their
## bodies runs through (a pin in its hole, a beam on it), and the pairs of
## pieces built into each other; null for nothing.
func _forgive(a: int, b: int) -> Variant:
	var piece_a: Mechanism.Piece = model.parts[a]
	var piece_b: Mechanism.Piece = model.parts[b]
	var shape_a: Exact.Shape = _shapes[a]
	var shape_b: Exact.Shape = _shapes[b]
	var toothed: bool = Simulation._toothed(piece_a.part) and Simulation._toothed(piece_b.part)
	if toothed:
		# Their coupling asked first: two gears' teeth overlapping as built
		# were most of the time a sweep took to begin (sweepfast).
		for coupling: Mechanism.Coupling in model.couplings:
			if (coupling.one.key == a and coupling.other.key == b) \
					or (coupling.one.key == b and coupling.other.key == a):
				return true
		if model.meshes_coming_round(a, b):
			return true
	var at_rest: Array = Exact.overlaps(Exact.Item.new(shape_a, piece_a.at), Exact.Item.new(shape_b, piece_b.at))
	if toothed and not at_rest.is_empty():
		return true
	var but := Exact.Forgiven.new()
	for hit: Array in at_rest:
		but.pairs[(int(hit[2]) << 20) | int(hit[1])] = true
	var body_a: int = model.body_of(a)
	var body_b: int = model.body_of(b)
	for joint: Mechanism.Joint in model.joints:
		if not ((joint.a == body_a and joint.b == body_b) or (joint.a == body_b and joint.b == body_a)):
			continue
		var on_a: PackedByteArray = Exact.through(shape_a, piece_a.at.affine_inverse() * joint.point,
			(piece_a.at.basis.inverse() * joint.way).normalized(), _on_the_line(a, joint))
		var on_b: PackedByteArray = Exact.through(shape_b, piece_b.at.affine_inverse() * joint.point,
			(piece_b.at.basis.inverse() * joint.way).normalized(), _on_the_line(b, joint))
		but.a_pieces = Simulation._either(but.a_pieces, on_a)
		but.b_pieces = Simulation._either(but.b_pieces, on_b)
	return null if but.is_empty() else but


## How near [param joint]'s line part [param key]'s pieces it runs through
## lie, LDU: [constant ON_THE_LINE], or a motor's hub's radius on the joint
## its output turns on. The hub is drawn with the case and stands still
## there, and what is pinned in its face goes round through it.
func _on_the_line(key: int, joint: Mechanism.Joint) -> float:
	if joint.what != Mechanism.OUTPUT_JOINT or not motors.has(key):
		return ON_THE_LINE
	var piece: Mechanism.Piece = model.parts[key]
	var hub: Array = (MOTORS[motors[key]] as Array)[4]
	if hub.is_empty() or piece.output.is_empty() or not Mechanism._same_line(joint.point, joint.way,
			piece.at * (piece.output["point"] as Vector3), (piece.at.basis * (piece.output["way"] as Vector3)).normalized()):
		return ON_THE_LINE
	return float(hub[1])


static func _toothed(part: String) -> bool:
	return not Mechanism.spec_of(part).is_empty() or not Mechanism.entry_of("racks", part).is_empty()


static func _either(one: PackedByteArray, other: PackedByteArray) -> PackedByteArray:
	if one.is_empty():
		return other
	var out: PackedByteArray = one.duplicate()
	for n: int in mini(out.size(), other.size()):
		out[n] = 1 if out[n] == 1 or other[n] == 1 else 0
	return out


## How high the weight of what moves stands at [param pose]: the sum of each
## moving part's grams times the height of its middle, g·LDU.
func _weight_up(pose: Dictionary) -> float:
	var sum: float = 0.0
	for key: Variant in pose:
		var it: Array = _grams.get(int(key), [])
		if not it.is_empty():
			sum += float(it[0]) * ((pose[key] as Transform3D) * (it[1] as Vector3)).y
	return sum


## The torque the weight asks of the motor over a step, N·cm: how much higher
## it stands for each radian of the driver, by virtual work. Where it first
## asks more than the motor gives, the motor stalls: found between the
## middles of the two steps either side.
func _weigh_step(at: float, next: float, pose: Dictionary) -> void:
	var weight: float = _weight_up(pose)
	var needs: float = (weight - float(_sweep["weight"])) / ((next - at) * TAU) * TORQUE_N_CM
	var middle: float = (at + next) * 0.5
	_sweep["weight"] = weight
	asked.append(Vector2(middle, needs))
	if heaviest.is_empty() or needs > float(heaviest["needs"]):
		heaviest = {"turns": middle, "needs": needs}
	var gives: float = float((MOTORS[motors[motor]] as Array)[1])
	if stall.is_empty() and needs > gives:
		var was: float = float(_sweep["needs"])
		var turns: float = middle
		if not is_nan(was) and needs > was:
			turns = lerpf(float(_sweep["needs_at"]), middle, (gives - was) / (needs - was))
		stall = {"turns": maxf(turns, 0.0), "needs": needs}
	_sweep["needs"] = needs
	_sweep["needs_at"] = middle


## And on the sweep back: what the weight asks to turn it on at each step,
## kept ([member asked_back]), and no stall found, as before (Play turns on).
func _weigh_back(at: float, next: float, pose: Dictionary) -> void:
	var weight: float = _weight_up(pose)
	asked_back.append(Vector2((at + next) * 0.5,
		(weight - float(_sweep["weight"])) / ((next - at) * TAU) * TORQUE_N_CM))
	_sweep["weight"] = weight


## Where it stops, in words: what meets, the range, and the motor.
func stop_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	if moving.is_empty():
		return lines
	var driver_name: String = str(names.get(driver, "the driver"))
	if not meets.is_empty():
		lines.append(("MEETS: at %s of %s's turn, %s meets %s, %s LDU into it. Move one of them, "
			+ "or keep the turn short of it.") % [Simulation.angle(float(meets["turns"])), driver_name,
			_part_said(int(meets["key"])), _part_said(int(meets["other"])),
			Simulation.figure(snappedf(float(meets["depth"]), 0.1))])
	lines.append(range_line())
	if motor != 0:
		lines.append(motor_line())
	if unshaped > 0:
		lines.append("%d part%s with no exact shape %s not checked for meeting." % [unshaped,
			"" if unshaped == 1 else "s", "is" if unshaped == 1 else "are"])
	return lines


## The driver's range: from how far back to how far on it goes, and what
## stops it at each end.
func range_line() -> String:
	var driver_name: String = str(names.get(driver, "the driver"))
	var back: float = stop_back()
	var on: float = stop_on()
	var on_free: bool = on == INF
	var back_free: bool = back == -INF
	if on_free and back_free:
		return "Range: %s turns all the way round either way; nothing meets over %s%s." % [
			driver_name, Simulation.angle(checked.y), " of the cycle" if checked.y <= cycle() + 1e-3 else ""]
	var line: String = "Range of %s: " % driver_name
	if back_free:
		line += "to %s on; back, nothing meets over %s" % [Simulation.angle(on), Simulation.angle(-checked.x)]
	elif on_free:
		line += "to %s back; on, nothing meets over %s" % [Simulation.angle(back), Simulation.angle(checked.y)]
	else:
		line += "%s to %s, %s in all" % [Simulation.angle(back), Simulation.angle(on), Simulation.angle(on - back)]
	var whys := PackedStringArray()
	if not back_free:
		whys.append("back, " + _why_stopped(back, meets_back, loop_reach.x, {}))
	if not on_free:
		whys.append("on, " + _why_stopped(on, meets, loop_reach.y, stall))
	var said: String = "; ".join(whys)
	return "%s. %s." % [line, said.left(1).to_upper() + said.substr(1)]


## Why it stops going on, said: "Arm (#12 3004) meets Stand (#20 32524)".
func stopped_said() -> String:
	return _why_stopped(stop_on(), meets, loop_reach.y, stall)


func _why_stopped(at: float, met: Dictionary, reach: float, stalled: Dictionary) -> String:
	if not stalled.is_empty() and at == float(stalled["turns"]):
		return "its motor stalls"
	if not met.is_empty() and at == float(met["turns"]):
		return "%s meets %s" % [_part_said(int(met["key"])), _part_said(int(met["other"]))]
	if at == reach:
		return "the loop it closes goes no further"
	return "it stops"


## What the motor is asked: where it stalls, or at its heaviest and how fast
## it then goes, by the weight of what moves alone (no friction).
func motor_line() -> String:
	var it: Array = MOTORS[motors[motor]]
	var said: String = "%s (#%d %s)" % [it[0], motor, _part(motor)]
	var gives: float = float(it[1])
	var volts: String = Simulation.figure(float(it[3]))
	# A case on its own output alone goes round with what it turns, so no
	# weight is lifted against it and nothing here weighs what it would be
	# asked: hung so, the SPIKE rig said it STALLS at 26.1° (smalls6).
	if unfixed:
		return ("NOT FIXED: the %s is on nothing the base holds still, so it goes round with what "
			+ "it turns and lifts nothing: what it would be asked, and whether it stalls, is not "
			+ "known. Fix its body to the frame (on the base's studs, or pinned through its holes "
			+ "to a beam of the base), then simulate again.") % said
	if not stall.is_empty():
		return ("STALLS: the %s at %s of its turn: the weight it lifts asks more than the %s N·cm "
			+ "it gives at %s V, %s at most (by the parts' weight, without friction). Gear it "
			+ "down, or lighten what it lifts.") % [said, Simulation.angle(float(stall["turns"])),
			Simulation.figure(gives), volts, Simulation.figure(snappedf(float(heaviest.get("needs",
				stall["needs"])), 0.1))]
	# Less than a tenth of a N·cm is said as nothing: a beam on a hub,
	# balanced on it, was "asked 0 of its 18 N·cm".
	if heaviest.is_empty() or snappedf(float(heaviest["needs"]), 0.1) <= 0.0:
		return "The %s turns it with nothing to lift: %s rpm, its speed with no load at %s V." % [said,
			Simulation.figure(float(it[2])), volts]
	var needs: float = float(heaviest["needs"])
	return ("The %s turns it: at its heaviest, at %s, it is asked %s of the %s N·cm it gives at "
		+ "%s V and slows from %s to %s rpm (by the parts' weight, without friction).") % [said,
		Simulation.angle(float(heaviest["turns"])), Simulation.figure(snappedf(needs, 0.1)),
		Simulation.figure(gives), volts, Simulation.figure(float(it[2])),
		Simulation.figure(roundf(float(it[2]) * (1.0 - needs / gives)))]


## A part said with its body's name: "Arm (#12 3004)".
func _part_said(key: int) -> String:
	return "%s (#%d %s)" % [names.get(model.body_of(key), "?"), key, _part(key)]


## A turn of the driver in degrees, to a tenth: "140.5°", "-80.4°"; a turn
## or more, "2.75 turns".
static func angle(turns: float) -> String:
	if absf(turns) >= 1.0 - 1e-6:
		var said: String = Simulation.figure(snappedf(turns, 0.01))
		return "%s turn%s" % [said, "" if said in ["1", "-1"] else "s"]
	return "%s°" % Simulation.figure(snappedf(turns * 360.0, 0.1))


# -- what it found, said ------------------------------------------------------------


## Each turning body's line: its turns per driver turn and, with a
## reference, its period in the reference's turns against the real one.
## [param targets] are periods asked for by name (name -> period in the
## reference's turns). Up to [param most] lines.
func rate_lines(reference: int = -1, targets: Dictionary = {}, most: int = 12) -> PackedStringArray:
	var lines := PackedStringArray()
	var driver_name: String = str(names.get(driver, "the driver"))
	for body: int in listed(targets).slice(0, most):
		var rate: float = float(rates[body])
		var way: String = ""
		if parallel(body, driver):
			way = ", the same way" if rate * axis_of(body).dot(axis_of(driver)) > 0.0 \
				else ", the other way"
		var said: String = figure(absf(rate))
		var line: String = "%s: %s turn%s for each turn of %s%s" % [names[body], said,
			"" if said == "1" else "s", driver_name, way]
		if reference >= 0 and body != reference:
			var period: float = period_in(body, reference)
			if not is_nan(period):
				line = "%s: %s %s%s" % [names[body], figure(absf(period)), unit_of(reference),
					" (going round the other way)" if period < 0.0 else ""]
				var real: float = real_period(body, reference)
				var asked: Variant = _target_for(body, targets)
				if asked != null:
					real = float(asked)
				if not is_nan(real) and real > 0.0:
					line += "; %s %s, %+.1f%%" % ["real" if asked == null else "asked for",
						figure(real), (absf(period) / real - 1.0) * 100.0]
				line += " (%s a turn of %s)" % [figure(absf(rate)), driver_name]
		elif reference >= 0 and body == reference:
			line += " (the reference)"
		lines.append(line)
	if turning.size() > most:
		lines.append("and %d more that turn" % (turning.size() - most))
	for body: int in travels:
		lines.append(_travel_line(body, driver_name))
	return lines


## How a loop moves [param body] for each turn of the driver, said: "Tube:
## slides 1.1 studs along its line for each turn of the wheel", "the rod
## rocks 14° either way".
func _travel_line(body: int, driver_name: String) -> String:
	var said: Dictionary = travels[body]
	var how := PackedStringArray()
	if said.has("slide"):
		how.append("slides %s studs along its line for each turn of %s" % [
			Balance.studs(absf(float(said["slide"])) / BrickLattice.STUD), driver_name])
	if said.has("stroke"):
		how.append("goes %s studs back and forth for each turn of %s" % [
			Balance.studs(float(said["stroke"]) / BrickLattice.STUD), driver_name])
	if said.has("rock"):
		how.append("rocks %d° either way as %s turns" % [roundi(float(said["rock"])), driver_name])
	return "%s: %s" % [names.get(body, "?"), ", and ".join(how)]


## Whether driving it moves anything: a body that turns, or one a loop
## slides or rocks.
func moves_anything() -> bool:
	return not turning.is_empty() or not travels.is_empty()


## The turning bodies in the order they are said: those named after a
## planet or asked for by [param targets] first, then those a sub-assembly
## names, then the rest, each fastest first. An orrery's gear axles turn
## faster than its outer planets, and its readout of sixteen stopped at
## Mars with "and 25 more that turn".
func listed(targets: Dictionary = {}) -> Array:
	var out: Array = []
	for rank: int in 3:
		for body: int in turning:
			var name: String = str(names.get(body, ""))
			var said: int = 2
			if not planet_in(name).is_empty() or _target_for(body, targets) != null:
				said = 0
			elif not name.begins_with("the ") and not name.begins_with("#"):
				said = 1
			if said == rank:
				out.append(body)
	return out


func _target_for(body: int, targets: Dictionary) -> Variant:
	var name: String = str(names.get(body, "")).to_lower()
	for asked: Variant in targets:
		var word: String = str(asked).to_lower()
		if name == word or name.begins_with(word) or planet_in(name) == word:
			return float(targets[asked])
	return null


## What is wrong with it, in words a session acts on: locked (the meshes
## that fight, by part), free bodies, gears that float, holes not read.
func trouble_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	if not str(solved.get("lock", "")).is_empty():
		lines.append("HELD: %s." % str(solved["lock"]))
	if bool(solved.get("locked", false)):
		var fights := PackedStringArray()
		for pair: Array in solved.get("meshes", []):
			fights.append("#%d %s with #%d %s" % [int(pair[0]), _part(int(pair[0])), int(pair[1]),
				_part(int(pair[1]))])
		lines.append(("LOCKED: it cannot turn — the meshes ask for two different speeds at once. "
			+ "The ones that fight: %s. Take one of those gears off, or move it a stud so it "
			+ "no longer meshes.") % (", ".join(fights) if not fights.is_empty()
				else "none alone; several together"))
	var free: Array = solved.get("free", [])
	if not free.is_empty():
		var said := PackedStringArray()
		for body: int in free.slice(0, 6):
			said.append(named_with_parts(body, 2))
		lines.append(("Free (nothing decides how fast it turns, so it goes round with what "
			+ "carries it): %s%s. Mesh it with a gear that turns, or key it to an axle that "
			+ "does.") % ["; ".join(said), "; and %d more" % (free.size() - 6) if free.size() > 6
				else ""])
	var lost: Array = model.floating_gears()
	if not lost.is_empty():
		var said := PackedStringArray()
		for body: int in lost.slice(0, 6):
			said.append(named_with_parts(body, 2))
		lines.append(("Floating (on no axle, pin or turntable that reaches the base, so it "
			+ "cannot turn): %s. Put its hole on an axle's line, within the axle's length.")
			% "; ".join(said))
	# A chain's links on its sprockets are carried round by them (Mechanism.chain_runs).
	var chained: Dictionary = {}
	for chain: Mechanism.Chain in model.chains:
		if model.chain_runs(chain):
			for key: int in chain.links:
				chained[model.body_of(key)] = true
	var others: int = model.floating.filter(func(body: int) -> bool: return not chained.has(body)).size() \
		- lost.size()
	if others > 0:
		lines.append(Language.count(others,
			"%d other part group touches nothing the app reads as holding it (no gear in it).",
			"%d other part groups touch nothing the app reads as holding them (no gear in them).") % others)
	for one: Array in model.unseated.slice(0, 3):
		lines.append("#%d %s" % [int(one[0]), str(one[1])])
	var off: Array[Mechanism.Coupling] = model.off_spacing()
	if not off.is_empty():
		var said := PackedStringArray()
		for coupling: Mechanism.Coupling in off.slice(0, 6):
			said.append("#%d %s with #%d %s, %s" % [coupling.one.key, _part(coupling.one.key),
				coupling.other.key, _part(coupling.other.key), coupling.off_said()])
		lines.append(("Off their spacing (they mesh, and turn at their teeth's ratio, but real "
			+ "ones that far out run loose or bind): %s%s.") % ["; ".join(said),
				"; and %d more" % (off.size() - 6) if off.size() > 6 else ""])
	return lines


func _part(key: int) -> String:
	var piece: Mechanism.Piece = model.parts.get(key)
	return piece.part if piece != null else "?"


## Each moving part's tint, by how fast its body turns against the driver:
## blue slow, orange fast, on a scale of how many times over; the meshes
## that lock it and the two parts that meet first red, free bodies amber,
## floating gears violet. Brick id -> Color.
func tints() -> Dictionary:
	var out: Dictionary = {}
	var fastest: float = 0.0
	var slowest: float = INF
	for body: int in turning:
		fastest = maxf(fastest, absf(float(rates[body])))
		slowest = minf(slowest, absf(float(rates[body])))
	for body: int in turning:
		var share: float = 1.0
		if fastest > slowest * 1.0001:
			share = (log(absf(float(rates[body]))) - log(slowest)) / (log(fastest) - log(slowest))
		var colour: Color = SLOW.lerp(FAST, clampf(share, 0.0, 1.0))
		for key: int in keys_of.get(body, []):
			out[key] = colour
	if driver >= 0:
		for key: int in keys_of.get(driver, []):
			out[key] = DRIVER
	for body: int in solved.get("free", []):
		for key: int in keys_of.get(body, []):
			out[key] = FREE
	for body: int in model.floating_gears():
		for key: int in keys_of.get(body, []):
			out[key] = FLOATING
	for pair: Array in solved.get("meshes", []):
		out[int(pair[0])] = LOCKED
		out[int(pair[1])] = LOCKED
	for key: int in meeting_pair():
		out[key] = LOCKED
	return out


const SLOW := Color(0.25, 0.55, 1.0)
const FAST := Color(1.0, 0.5, 0.1)
const DRIVER := Color(1.0, 1.0, 1.0)
const FREE := Color(1.0, 0.78, 0.2)
const FLOATING := Color(0.7, 0.35, 1.0)
const LOCKED := Color(1.0, 0.12, 0.12)
