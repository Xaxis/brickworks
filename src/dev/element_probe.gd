## A made part, used the way a designer uses one.
##
##   godot --headless --path . --script src/dev/element_probe.gd
##
## The three the owner asked for — a 2 x 7 brick, a 1 x 5 plate and a
## 3 x 3 x 2/3 slope — made through the dialog's own controls, and a 2 x 7
## made again by resizing 3001. Then each is:
##
##   in the library and the parts bin, under Custom
##   placed by hand on a baseplate, through the ray the mouse casts
##   clutched by a standard 2 x 4 below it — that brick's studs reach into
##   it, at the made part's own sockets — and clutching one above it
##   exactly as big as it says: a neighbour touching any side is fine and
##   one lattice cell closer is refused; on a slope, the space over the
##   face is free and under it is not
##   checked by the same design checker the assistant is, which finds
##   nothing floating, nothing loose and nothing overlapping
##   in the parts list, marked as a custom element
##   saved, and opened again into a library that has never seen it: the
##   model file carries the part, and the part comes back with it
##
## And the families that came after, made the same way: a 1 x 4 brick with
## studs on its side, a bracket, a 3 x 3 curved slope and a 1 x 2 Technic
## brick. The curved slope and the Technic brick are stacked and checked as
## the first three are. Then each is used the way only it can be, and the
## checker is asked about it: a 1 x 4 plate on the brick's side studs, a
## 1 x 2 plate on the bracket's upright, a Technic pin through the hole —
## each held, and each refused one stud away (or, for the pin, turned
## across the hole).
##
## And a part that exists, changed rather than redrawn: 98283, the 1 x 2
## brick with embossed bricks, made four long through the same dialog. It
## has 15533's studs and tubes — the 1 x 4 LEGO made — is stacked and
## checked as the others are, and travels in the saved file with the
## connectors it states for itself. 3062b made three long is refused, and
## the dialog says why. And 3003, a plain 2 x 2 brick, changed as itself
## with "Change it" and a corner cut out of it: three studs, a corner brick,
## stacked and carried like the rest.
##
## And three families that copy a part LEGO makes (APP_UX6 #15): a 1 x 1
## plate with a vertical clip (60897) and with a horizontal one (61252), a
## bar 3 studs long (87994), and a 2 x 4 wedge plate left and right (41770a,
## 41769a). Each is held to the part it copies as the catalogue has it:
## its bounds to 0.01 LDU, its connectors the same in number, kind and
## place. Then the made bar is aimed into 3062b's hollow stud and the made
## clip at the made bar, as the pointer aims, and each goes on, joined; the
## wedge plates are stacked and clutched, with the space their cut leaves
## free; and each is made again in one make_part call, the same part.
##
## And what APP_UX7 #16 asked of them: a made part seated on a stud as the
## part it copies is (ElementMaker.seat_of). The level clip plate aimed at
## a 2 x 4's middle studs in each of four turns goes where 61252 goes, and
## aimed at the front row with its clip turned in over the brick, its plate
## rests on the stud, 0.00 LDU up, where before it stood on its clip's ring
## 1.448 LDU up. And the wedge plate with its far corner cut flat: 54383,
## copied to its bounds and connectors, the cut corner and the two tubes
## the cut's wall comes near all, stacked and clutched; and 54383, which
## LDraw names only "Wing  3 x  6 Right", started from as itself.
##
## Made parts go to user://custom_parts_probe/, never the person's own.
extends SceneTree

var _failures: int = 0
var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _assistant: Assistant
var _base: int = 0

const PROBE_DIR := "user://custom_parts_probe/"

## What APP_UX6 #15 copies: [family, the dialog's fields, the title it
## makes, the LDraw part it copies].
const COPIES: Array = [
	["clip", {"across": 1, "deep": 1, "way": "vertical"},
		"Plate  1 x  1 with Clip Vertical (Thick C-Clip)", "60897"],
	["clip", {"across": 1, "deep": 1, "way": "horizontal"},
		"Plate  1 x  1 with Clip Horizontal (Thick C-Clip)", "61252"],
	["bar", {"across": 3}, "Bar  3L", "87994"],
	["wedge", {"across": 2, "deep": 4, "way": "left"}, "Wing  2 x  4 Left", "41770a"],
	["wedge", {"across": 2, "deep": 4, "way": "right"}, "Wing  2 x  4 Right", "41769a"],
	["wedge", {"across": 3, "deep": 6, "way": "right", "chamfer": true},
		"Wing  3 x  6 Right with Chamfer", "54383"],
]


func _initialize() -> void:
	_forget_kept()
	CustomParts.dir = PROBE_DIR
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	_world = BrickWorld.new()
	_world.library = _library
	get_root().add_child(_world)
	_builder = Builder.new()
	_builder.world = _world
	_builder.library = _library
	get_root().add_child(_builder)
	_store = ModelStore.new()
	_store.world = _world
	_store.library = _library
	_store.builder = _builder
	_store.keeps = false
	_assistant = Assistant.new()
	_assistant.library = _library
	_assistant.world = _world
	_assistant.builder = _builder
	get_root().add_child(_assistant)
	var dialog := ElementDialog.new()
	dialog.library = _library
	get_root().add_child(dialog)
	await process_frame

	print("\nmade through the dialog, as a person would")
	var brick: String = await _make(dialog, "brick", {"across": 7, "deep": 2, "plates": 3},
		"Brick  2 x  7")
	var plate: String = await _make(dialog, "brick", {"across": 5, "deep": 1, "plates": 1},
		"Plate  1 x  5")
	var slope: String = await _make(dialog, "slope",
		{"across": 3, "deep": 3, "run": 2, "plates": 2}, "Slope Brick 17  3 x  3 x   2/3")
	_resized(dialog)
	if brick.is_empty() or plate.is_empty() or slope.is_empty():
		_finish()
		return

	print("\nthe families after the first four, the same way")
	var sided: String = await _make(dialog, "brick",
		{"across": 4, "deep": 1, "plates": 3, "sides": "f"}, "Brick  1 x  4 with Studs on 1 Side")
	var bracket: String = await _make(dialog, "bracket",
		{"across": 2, "deep": 1, "rise": 1, "way": "down"}, "Bracket  1 x  2 -  1 x  2 Down")
	var curved: String = await _make(dialog, "curved",
		{"across": 3, "deep": 3, "plates": 3, "run": 2}, "Slope Brick Curved  3 x  3")
	var technic: String = await _make(dialog, "technic", {"across": 2},
		"Technic Brick  1 x  2 with Hole")
	var later: Array = [sided, bracket, curved, technic]
	if later.has(""):
		_finish()
		return

	print("\na part that exists, changed from its own geometry")
	var changed: String = await _change(dialog)
	if changed.is_empty():
		_finish()
		return
	later.append(changed)
	var corner: String = await _cut_corner(dialog)
	if corner.is_empty():
		_finish()
		return
	later.append(corner)

	print("\nin the library and the parts bin")
	_in_the_bin([brick, plate, slope] + later)

	_base = _lay_baseplate()
	print("\nthe 2 x 7 brick, on a 2 x 4 on the baseplate, under a 2 x 4")
	_stack(brick, Vector3(0, 0, 0))
	print("\nthe 1 x 5 plate")
	_stack(plate, Vector3(200, 0, 0))
	print("\nthe 3 x 3 x 2/3 slope")
	_stack(slope, Vector3(-200, 0, 0))
	_slope_face(slope)
	print("\nthe 1 x 4 brick with studs on its side")
	_stack(sided, Vector3(200, 0, 160))
	print("\nthe 3 x 3 curved slope")
	_stack(curved, Vector3(-200, 0, 160))
	_curve_face(curved)
	print("\nthe 1 x 2 Technic brick")
	_stack(technic, Vector3(0, 0, 160))
	print("\n98283 made four long")
	_stack(changed, Vector3(0, 0, -160))
	print("\n3003 with a corner cut out")
	_stack(corner, Vector3(200, 0, -160))

	print("\na clip, a bar and a wedge plate, made like the parts they copy")
	var copies: Array[String] = await _copies(dialog)
	if copies.size() != COPIES.size():
		_finish()
		return
	var clip: String = copies[0]
	var level_clip: String = copies[1]
	var bar: String = copies[2]
	print("\nthe made bar in 3062b's hollow stud, the made clip on it, by hand")
	_clip_on_bar(clip, bar, Vector3(200, 0, -280))
	print("\nthe level clip plate on a 2 x 4, its clip out over the edge")
	_on_edge(level_clip, Vector3(200, 0, 280))
	print("\nthe 2 x 4 wedge plates, left and right")
	_stack(copies[3], Vector3(-200, 0, -280), false)
	_wedge_cut(copies[3])
	_stack(copies[4], Vector3(0, 0, -280), false)
	_wedge_cut(copies[4])
	print("\nthe 3 x 6 wedge plate, its far corner cut flat as 54383's")
	_stack(copies[5], Vector3(-200, 0, 280), false)
	_wedge_cut(copies[5])
	_started_as_itself(dialog)
	print("\nthe level clip plate seated on a stud as 61252 is")
	_seated(level_clip, Vector3(0, 0, 280))
	print("\neach made again in one make_part call")
	await _by_mcp(copies)

	print("\nwhat the assistant's checker makes of all of it")
	# The eight stacks, the clip on its bar in its brick, the level clip
	# on its 2 x 4, the three wedge stacks and the level clip seated.
	_checker(14)

	print("\neach family used the way only it can be")
	_used(sided, bracket, technic)

	var all: Array = [brick, plate, slope, sided, curved, technic, changed, corner] + copies
	print("\nin the parts list")
	_parts_list(all)

	print("\nsaved, and opened where the parts were never made")
	await _round_trip(all)
	_finish()


func _finish() -> void:
	_forget_kept()
	print("")
	if _failures == 0:
		print("a made part is placed, clutched, checked, listed and saved like any other")
	else:
		print("%d check%s failed" % [_failures, "" if _failures == 1 else "s"])
	quit(1 if _failures > 0 else 0)


func _ok(passed: bool, said: String) -> void:
	print("  %s  %s" % ["ok  " if passed else "FAIL", said])
	if not passed:
		_failures += 1


func _forget_kept() -> void:
	if not DirAccess.dir_exists_absolute(PROBE_DIR):
		return
	for name: String in DirAccess.get_files_at(PROBE_DIR):
		DirAccess.remove_absolute(PROBE_DIR + name)
	DirAccess.remove_absolute(PROBE_DIR)


## Set the dialog's controls, press Add, and take the part it made.
func _make(dialog: ElementDialog, family: String, fields: Dictionary,
		title: String) -> String:
	dialog.open()
	dialog.set_field("family", family)
	for field: String in fields:
		dialog.set_field(field, fields[field])
	var built: PartForge.Result = dialog.built()
	_ok(built != null and built.problem.is_empty(),
		"%s: the preview built (%s)" % [title.strip_edges(), "" if built == null
			else ElementDialog.describe(dialog.spec(), built)])
	var made: Array = []
	dialog.made.connect(func(id: String) -> void: made.append(id), CONNECT_ONE_SHOT)
	dialog.press_add()
	await process_frame
	var id: String = made[0] if not made.is_empty() else ""
	var info: PartLibrary.PartInfo = _library.parts.get(id)
	_ok(info != null and info.name == title,
		"Add made %s, \"%s\"" % [id, info.name if info != null else "nothing"])
	_ok(FileAccess.file_exists(PROBE_DIR + id + ".dat"), "and kept it as %s.dat" % id)
	return id if info != null else ""


## The resize path: start from 3001, make it seven long.
func _resized(dialog: ElementDialog) -> void:
	dialog.open()
	_ok(dialog.start_from("3001"), "3001 can be started from")
	var from: ElementMaker.Spec = dialog.spec()
	_ok(from.family == "brick" and from.across == 4 and from.deep == 2
		and from.plates == 3, "...and reads as a brick 4 x 2, 3 plates")
	dialog.set_field("across", 7)
	var made: Array = []
	dialog.made.connect(func(id: String) -> void: made.append(id), CONNECT_ONE_SHOT)
	dialog.press_add()
	var id: String = made[0] if not made.is_empty() else ""
	var source: String = _library.custom_source(id)
	_ok(source.contains("0 // Resized from 3001.dat"),
		"resized to 7 long it is %s, and says it came from 3001" % id)
	# A printed part is not one of the families: it is not redrawn as a
	# plain brick, which would lose its print, but changed as itself.
	_ok(dialog.start_from("3001p01") and dialog.edit() != null
			and dialog.edit().from == "3001p01",
		"a printed part is not redrawn as a plain one: it is changed as itself, print and all")
	dialog.set_field("family", "brick")


func _in_the_bin(ids: Array) -> void:
	var bin := PartsBin.new()
	bin.library = _library
	get_root().add_child(bin)
	bin.populate()
	var listed: Array[PartLibrary.PartInfo] = bin._find("", "Custom")
	var found: PackedStringArray = PackedStringArray()
	for info: PartLibrary.PartInfo in listed:
		found.append(info.id)
	for id: String in ids:
		_ok(found.has(id), "%s is in the bin's Custom category" % id)
	# The button is the parts browser's, what a person meets (PartsDock): its
	# kinds led by the person's own, Custom a chip of its own on the strip.
	# The bare bin makes its buttons only as it comes into sight now, so
	# asking it read an empty list (on pre261 too).
	var dock := PartsDock.new()
	dock.library = _library
	get_root().add_child(dock)
	dock.size = Vector2(320, 900)
	dock._on_catalogue()
	var kinds: Array[String] = dock._kinds
	_ok(kinds.find("Custom") == 0 and dock._kind_chips.has("Custom"),
		"Custom has its own button, first of the parts browser's kinds (%s)" % ", ".join(kinds.slice(0, 4)))
	dock.queue_free()
	var searched: Array[PartLibrary.PartInfo] = bin._find("brick 2 x 7", "All")
	_ok(not searched.is_empty() and searched[0].custom,
		"searching \"brick 2 x 7\" leads with the made one: %s" % [
			searched[0].id if not searched.is_empty() else "nothing"])
	bin.queue_free()


func _lay_baseplate() -> int:
	var at := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var id: int = _world.add_brick("3811", 2, at)
	_builder.register(id, "3811", at)
	_store.scenery[id] = true
	_assistant.scenery[id] = true
	return id


## Put [param part_id] on a 2 x 4 on the baseplate and a 2 x 4 on it,
## each by the ray the mouse casts, and check the clutch both ways; and,
## when [param exact], that it is as big as it says on every side (a wedge
## plate is not: its cut is inside its bounds, and [method _wedge_cut]
## checks that instead).
func _stack(part_id: String, near: Vector3, exact: bool = true) -> void:
	var below: int = _hand("3001", near)
	var made: int = _hand(part_id, near)
	# Over its studs, which on a slope are the flat rows at the back and
	# not the middle of it.
	var above: int = _hand("3001", _studs_middle(made)) if made != 0 else 0
	if below == 0 or made == 0 or above == 0:
		_ok(false, "the three could be placed by hand (%d, %d, %d)" % [below, made, above])
		return
	var under: BrickWorld.Brick = _world.get_brick(below)
	var it: BrickWorld.Brick = _world.get_brick(made)
	var over: BrickWorld.Brick = _world.get_brick(above)
	# Each rests on what is under it: its underside on the top of the one
	# below, to the LDU.
	var mesh: Lbm.PartMesh = _library.mesh_for(part_id)
	var base_of_it: float = it.transform.origin.y + mesh.bounds.position.y
	var top_of_under: float = under.transform.origin.y
	_ok(is_equal_approx(base_of_it, top_of_under),
		"placed by hand, it rests on the 2 x 4 at y = %.0f LDU" % base_of_it)
	var reach_up: Dictionary = _studs_into(under)
	_ok(int(reach_up.get(made, 0)) >= 2,
		"the 2 x 4 below clutches it: %d of its studs reach inside" % int(reach_up.get(made, 0)))
	_ok(_on_sockets(under, it, mesh),
		"...each at one of %s's sockets, the places a stud goes in" % part_id)
	var reach_over: Dictionary = _studs_into(it)
	_ok(int(reach_over.get(above, 0)) >= 2,
		"it clutches the 2 x 4 above: %d of its studs reach inside" % int(reach_over.get(above, 0)))
	print("        (2 x 4 below at %s, %s at %s, 2 x 4 above at %s)" % [
		under.transform.origin, part_id, it.transform.origin, over.transform.origin])
	if exact:
		_exact(it, mesh)


## Where a placed brick's studs are, on average, in the world: those on
## its top, not on its sides.
func _studs_middle(brick_id: int) -> Vector3:
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
	var sum := Vector3.ZERO
	var count: int = 0
	for c: Lbm.Connector in mesh.connectors:
		if c.kind == "stud" and c.axis.y > 0.99:
			sum += brick.transform * c.position
			count += 1
	return Vector3(sum.x / count, 0.0, sum.z / count) if count > 0 else brick.transform.origin


## Place a part with the mouse's ray straight down at [param near].
func _hand(part_id: String, near: Vector3) -> int:
	_builder.held_part = part_id
	_builder.held_rotation = 0
	_builder.held_face = "up"
	_builder.update_preview(near + Vector3(0.3, 2000, 0.3), Vector3.DOWN)
	return _builder.place()


## Where the ghost of [param part_id] stands aimed straight down at [param
## near], or null where it may not go there.
func _ghost_of(part_id: String, near: Vector3, turn: int = 0) -> Variant:
	_builder.held_part = part_id
	_builder.held_rotation = turn
	_builder.held_face = "up"
	_builder.update_preview(near + Vector3(0.3, 2000, 0.3), Vector3.DOWN)
	return _builder.ghost_transform() if _builder.can_place() else null


## Brick id -> how many of [param brick]'s studs reach into it: the
## sample the app's own clutch test takes, five LDU past each tip.
func _studs_into(brick: BrickWorld.Brick) -> Dictionary:
	var counts: Dictionary = {}
	var mesh: Lbm.PartMesh = _library.mesh_for(brick.part_id)
	for c: Lbm.Connector in mesh.connectors:
		if c.kind != "stud" or c.gender != "male":
			continue
		var tip: Vector3 = brick.transform * (c.position + c.axis.normalized() * 5.0)
		var owner: int = _builder.lattice.brick_at(BrickLattice.to_cell(tip))
		if owner != 0 and owner != brick.id:
			counts[owner] = int(counts.get(owner, 0)) + 1
	return counts


## Whether every stud of [param lower] that reaches into [param upper]
## stands where [param upper] has a socket.
func _on_sockets(lower: BrickWorld.Brick, upper: BrickWorld.Brick,
		mesh: Lbm.PartMesh) -> bool:
	var sockets: Array[Vector2] = []
	for s: Vector2 in mesh.sockets:
		var at: Vector3 = upper.transform * Vector3(s.x, 0.0, s.y)
		sockets.append(Vector2(at.x, at.z))
	var lower_mesh: Lbm.PartMesh = _library.mesh_for(lower.part_id)
	var checked: int = 0
	for c: Lbm.Connector in lower_mesh.connectors:
		if c.kind != "stud":
			continue
		var tip: Vector3 = lower.transform * (c.position + c.axis * 5.0)
		if _builder.lattice.brick_at(BrickLattice.to_cell(tip)) != upper.id:
			continue
		checked += 1
		var hit: bool = false
		for s: Vector2 in sockets:
			if s.distance_to(Vector2(tip.x, tip.z)) < 0.01:
				hit = true
		if not hit:
			return false
	return checked > 0


## Touching on every side is allowed; a cell closer is not.
func _exact(it: BrickWorld.Brick, mesh: Lbm.PartMesh) -> void:
	# The plastic's extent, which is its cover's: the bounds also hold
	# studs on a side, and a plate may stand against the face between
	# them, as it may on the top.
	var box := AABB()
	for cells: AABB in mesh.boxes:
		var ldu := AABB(cells.position * mesh.cell_ldu, cells.size * mesh.cell_ldu)
		box = ldu if box.size == Vector3.ZERO else box.merge(ldu)
	# A 1 x 1 plate, so it stands level with the part's bottom and clear of
	# the 2 x 4s above and below, which overhang a part narrower than they
	# are.
	var probe: Lbm.PartMesh = _library.mesh_for("3024")
	var refused: int = 0
	var allowed: int = 0
	var wrong := PackedStringArray()
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		# Against this side, halfway along it.
		var reach: float = (box.size.x if side.x != 0.0 else box.size.z) * 0.5 + 10.0
		var centre: Vector3 = it.transform.origin + Vector3(
			box.get_center().x, 0.0, box.get_center().z)
		var touching := Transform3D(Basis.IDENTITY, Vector3(
			snappedf(centre.x + side.x * reach, 2.0), it.transform.origin.y + box.position.y + 8.0,
			snappedf(centre.z + side.z * reach, 2.0)))
		var closer := Transform3D(Basis.IDENTITY, touching.origin - side * BrickLattice.CELL)
		if not _builder.lattice.collides_boxes(_builder.boxes_for(probe, touching)):
			allowed += 1
		else:
			wrong.append("touching %s is refused" % side)
		if _builder.lattice.collides_boxes(_builder.boxes_for(probe, closer)):
			refused += 1
		else:
			wrong.append("a cell into %s is allowed" % side)
	_ok(allowed == 4 and refused == 4,
		"a 1 x 1 plate touching each of its four sides fits (%d of 4); a cell closer, it is refused (%d of 4)%s"
		% [allowed, refused, "" if wrong.is_empty() else " — " + ", ".join(wrong)])


## A slope's collision is the slope: over the face is free, under it is not.
func _slope_face(slope: String) -> void:
	var it: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == slope:
			it = brick
	if it == null:
		return
	var spec := ElementMaker.from_words("family=slope across=3 deep=3 plates=2 run=2")
	var h: float = spec.plates * ElementMaker.PLATE
	# In the part's own LDraw terms: the face falls from y = 0 at z = edge
	# to y = h - 4 at the front; the app has z the other way.
	var front: float = -spec.deep * 10.0
	var edge: float = front + spec.run * 20.0
	var free_over: int = 0
	var solid_under: int = 0
	for step: int in 4:
		var z: float = front + 5.0 + step * 9.0
		var face_y: float = (h - 4.0) * (edge - z) / (edge - front)
		for offset: float in [-3.0, 3.0]:
			var ldraw := Vector3(5.0, face_y + offset, z)
			var app: Vector3 = it.transform * Vector3(ldraw.x, -ldraw.y, -ldraw.z)
			var owner: int = _builder.lattice.brick_at(BrickLattice.to_cell(app))
			if offset < 0.0 and owner != it.id:
				free_over += 1
			if offset > 0.0 and owner == it.id:
				solid_under += 1
	_ok(free_over == 4 and solid_under == 4,
		"3 LDU over the face is free (%d of 4) and 3 under it is the slope (%d of 4)"
		% [free_over, solid_under])


func _checker(pieces: int) -> void:
	var model: Assistant.Model = _assistant._model_from_world()
	var report: Dictionary = _assistant._check(model, true)
	var said: String = str(report.get("feedback", ""))
	_ok(bool(report.get("ok", false)), "the design passes")
	for complaint: String in ["floating", "nothing holding", "overlap", "no stud anywhere",
			"no stud can reach", "collide"]:
		_ok(not said.to_lower().contains(complaint), "it says nothing about \"%s\"" % complaint)
	# A piece per stack on the baseplate: each made part is joined to the
	# 2 x 4 under it and the one over it, the clip to the bar and the bar to
	# its brick, or a stack would come apart into more.
	_ok(said.contains("in %d pieces" % pieces),
		"it finds %d pieces, one per stack: each made part joins what is under and over it"
		% pieces)
	if not said.is_empty():
		print("        (it said: %s)" % said.left(400).replace("\n", " / "))


## 98283 changed through the dialog: started from by number, made four
## long, added. Returns its id, or "" if it was not made.
func _change(dialog: ElementDialog) -> String:
	dialog.open()
	_ok(dialog.start_from("98283") and dialog.edit() != null,
		"98283, not one of the families, is started from as itself: \"%s\""
			% _library.parts["98283"].name)
	dialog.set_field("across", 4)
	var built: PartForge.Result = dialog.built()
	var said: String = dialog.get("_about").text
	_ok(built != null and built.problem.is_empty() and said.contains("is 98283's own"),
		"made four long, the preview built: %s" % said)
	var made: Array = []
	dialog.made.connect(func(id: String) -> void: made.append(id), CONNECT_ONE_SHOT)
	dialog.press_add()
	await process_frame
	var id: String = made[0] if not made.is_empty() else ""
	var info: PartLibrary.PartInfo = _library.parts.get(id)
	_ok(info != null and info.name == "Brick  1 x  2 with Embossed Bricks (4 Long)",
		"Add made %s, \"%s\"" % [id, info.name if info != null else "nothing"])
	_ok(FileAccess.file_exists(PROBE_DIR + id + ".dat")
		and _library.custom_source(id).contains("0 !BRICKWORKS CONNECTOR"),
		"and kept it, its connectors stated in the file")
	if info == null:
		return ""
	# The 1 x 4 LEGO made, 15533: the same studs and tubes in the same places.
	var ours: PackedStringArray = _plan(_library.mesh_for(id))
	var theirs: PackedStringArray = _plan(_library.mesh_for("15533"))
	_ok(not theirs.is_empty() and ours == theirs,
		"it has 15533's %d studs and tubes, each where 15533 has it" % theirs.size())
	# And what cannot be done is said, not made.
	dialog.open()
	dialog.start_from("3062b")
	dialog.set_field("across", 3)
	var refusal: String = dialog.get("_about").text
	var add: Button = dialog.get("_add")
	_ok(dialog.built() == null and add.disabled and refusal.contains("no 20 LDU slice"),
		"3062b made three long is refused, and says why: %s" % refusal)
	dialog.set_field("family", "brick")
	return id


## 3003 changed as itself and a corner cut out of it, through the dialog.
func _cut_corner(dialog: ElementDialog) -> String:
	dialog.open()
	_ok(dialog.change_part("3003") and dialog.edit() != null,
		"3003, a plain brick, is changed as itself with Change it, not redrawn")
	# The corner on the right at the back: across 1 to 2, deep 0 to 1, all
	# three plates — where LEGO's corner brick, 2357, has no stud.
	dialog.set_field("cut", [1, 0, 2, 1, 0, 3])
	var built: PartForge.Result = dialog.built()
	var studs: int = 0
	if built != null:
		for c: Array in built.connectors:
			if c[0] == "stud":
				studs += 1
	_ok(built != null and built.problem.is_empty() and studs == 3,
		"a corner cut out of it, the preview has 3 studs: %s" % dialog.get("_about").text)
	var made: Array = []
	dialog.made.connect(func(id: String) -> void: made.append(id), CONNECT_ONE_SHOT)
	dialog.press_add()
	await process_frame
	var id: String = made[0] if not made.is_empty() else ""
	var info: PartLibrary.PartInfo = _library.parts.get(id)
	_ok(info != null and info.name == "Brick  2 x  2 (with Cut-Out)",
		"Add made %s, \"%s\"" % [id, info.name if info != null else "nothing"])
	dialog.set_field("family", "brick")
	return id if info != null else ""


## Each of [constant COPIES] made through the dialog and held to the part
## it copies. Returns their ids, or fewer when one was not made.
func _copies(dialog: ElementDialog) -> Array[String]:
	var ids: Array[String] = []
	for copy: Array in COPIES:
		var id: String = await _make(dialog, copy[0], copy[1], copy[2])
		if id.is_empty():
			return ids
		_like(id, copy[3])
		ids.append(id)
	return ids


## [param id] against [param real] as the catalogue has it: the bounds, and
## every connector's kind, place and direction.
func _like(id: String, real: String) -> void:
	var ours: Lbm.PartMesh = _library.mesh_for(id)
	var theirs: Lbm.PartMesh = _library.mesh_for(real)
	if ours == null or theirs == null:
		_ok(false, "%s and %s both have meshes" % [id, real])
		return
	var off: float = 0.0
	for n: int in 3:
		off = maxf(off, absf(ours.bounds.position[n] - theirs.bounds.position[n]))
		off = maxf(off, absf(ours.bounds.end[n] - theirs.bounds.end[n]))
	_ok(off <= 0.01, "%s's bounds are %s's to %.4f LDU: %s to %s" % [id, real, off,
		theirs.bounds.position, theirs.bounds.end])
	var kinds: Array = [_kinds(ours), _kinds(theirs)]
	_ok(kinds[0] == kinds[1], "...its connectors %s's in number and kind: %s" % [real,
		kinds[1] if kinds[0] == kinds[1] else "%s, not %s" % kinds])
	var places: Array = [_places(ours), _places(theirs)]
	_ok(places[0] == places[1], "...each where %s has it and facing as it does%s" % [real,
		"" if places[0] == places[1] else ": %s, not %s" % places])


static func _kinds(mesh: Lbm.PartMesh) -> String:
	var counts: Dictionary = {}
	for c: Lbm.Connector in mesh.connectors:
		counts[c.kind] = int(counts.get(c.kind, 0)) + 1
	var out := PackedStringArray()
	for kind: String in counts:
		out.append("%d %s" % [counts[kind], kind])
	out.sort()
	return ", ".join(out)


## Each connector as words: its kind, where it is to a tenth of an LDU,
## which way it faces, and a round's length and radius. (Snapped, then plus
## 0.0, so a -0.0 reads as 0.0.)
static func _places(mesh: Lbm.PartMesh) -> PackedStringArray:
	var out := PackedStringArray()
	for c: Lbm.Connector in mesh.connectors:
		var at: Vector3 = c.position.snapped(Vector3.ONE * 0.1)
		var to: Vector3 = c.axis.snapped(Vector3.ONE * 0.01)
		out.append("%s (%.1f, %.1f, %.1f) to (%.2f, %.2f, %.2f) %.1f x %.1f" % [c.kind,
			at.x + 0.0, at.y + 0.0, at.z + 0.0, to.x + 0.0, to.y + 0.0, to.z + 0.0,
			snappedf(c.length, 0.1) + 0.0, snappedf(c.radius, 0.1) + 0.0])
	out.sort()
	return out


## 3062b put on the baseplate by hand; the made bar aimed at its hollow
## stud, as the pointer aims, and clicked; the made clip aimed at the
## middle of the bar and clicked. Each goes on its joint and is joined.
func _clip_on_bar(clip: String, bar: String, near: Vector3) -> void:
	var brick: int = _hand("3062b", near)
	if brick == 0:
		_ok(false, "3062b goes on the baseplate")
		return
	var top: Vector3 = _world.get_brick(brick).transform.origin
	_aim(bar, top, top + Vector3(30, 276, 120))
	_ok(_builder.is_on_joint() and _builder.can_place(),
		"%s aimed at 3062b's hollow stud stands in it" % bar)
	var stood: int = _builder.place()
	_ok(stood != 0 and _joined(stood).has(brick), "...and a click puts it in, joined to the brick")
	if stood == 0:
		return
	var along: AABB = _world.get_brick(stood).transform * _library.mesh_for(bar).bounds
	var middle: Vector3 = along.get_center()
	_aim(clip, middle, middle + Vector3(40, 80, 240))
	_ok(_builder.is_on_joint() and _builder.can_place(),
		"%s aimed at the bar goes on it, %.0f LDU up" % [clip, middle.y])
	var clipped: int = _builder.place()
	_ok(clipped != 0 and _joined(clipped).has(stood),
		"...and a click puts it on, joined to the bar: the made clip grips the made bar")


## The level clip plate on a 2 x 4's front row, by hand, its clip out over
## the edge: where 61252 itself goes aimed there, on its stud, at its socket.
func _on_edge(clip: String, near: Vector3) -> void:
	var below: int = _hand("3001", near)
	# The 2 x 4's front stud row, which is +z here: the clip faces +z.
	var aim: Vector3 = near + Vector3(10, 0, 10)
	var real: Variant = _ghost_of("61252", aim)
	var mine: Variant = _ghost_of(clip, aim)
	_ok(real != null and mine != null and (mine as Transform3D).is_equal_approx(real),
		"%s aimed at the 2 x 4's front row, its clip out over the edge, goes where 61252 goes (%s, %s)"
		% [clip, (mine as Transform3D).origin if mine != null else "refused",
			(real as Transform3D).origin if real != null else "refused"])
	var made: int = _hand(clip, aim)
	if below == 0 or made == 0:
		_ok(false, "the 2 x 4 and %s could be placed by hand (%d, %d)" % [clip, below, made])
		return
	var under: BrickWorld.Brick = _world.get_brick(below)
	var it: BrickWorld.Brick = _world.get_brick(made)
	var mesh: Lbm.PartMesh = _library.mesh_for(clip)
	var reach: Dictionary = _studs_into(under)
	_ok(int(reach.get(made, 0)) == 1 and _on_sockets(under, it, mesh),
		"%s sits on one of the 2 x 4's studs, at its socket, at %s" % [clip, it.transform.origin])


## The level clip plate on a 2 x 4, aimed as a person aims it: at each of
## the 2 x 4's four middle studs in each of four turns, it goes where 61252
## goes; and aimed at the front row with its clip turned in, over the
## brick, its plate rests on a stud, 0.00 LDU up (pre261: 1.448, on its
## clip's ring), where 61252's goes — the back row, its clip out over the
## back edge. Placed so, it sits on one stud, at its socket.
func _seated(clip: String, near: Vector3) -> void:
	var below: int = _hand("3001", near)
	if below == 0:
		_ok(false, "a 2 x 4 goes on the baseplate at %s" % near)
		return
	var foot: float = _world.get_brick(below).transform.origin.y
	var same: int = 0
	var differ := PackedStringArray()
	for aim: Vector3 in [Vector3(10, 0, 10), Vector3(10, 0, -10), Vector3(-10, 0, 10),
			Vector3(-10, 0, -10)]:
		for turn: int in 4:
			var real: Variant = _ghost_of("61252", near + aim, turn)
			var mine: Variant = _ghost_of(clip, near + aim, turn)
			if real != null and mine != null and (mine as Transform3D).is_equal_approx(real):
				same += 1
			else:
				differ.append("%s turned %d: %s, not %s" % [aim, turn,
					(mine as Transform3D).origin if mine != null else "refused",
					(real as Transform3D).origin if real != null else "refused"])
	_ok(same == 16, "aimed at the 2 x 4's four middle studs, turned each of four ways, %s goes where 61252 goes (%d of 16)%s"
		% [clip, same, "" if differ.is_empty() else ": " + "; ".join(differ)])
	var aim: Vector3 = near + Vector3(10, 0, 10)
	var real_in: Variant = _ghost_of("61252", aim, 2)
	var mine_in: Variant = _ghost_of(clip, aim, 2)
	var up: float = INF
	if mine_in != null:
		up = (mine_in as Transform3D).origin.y - ElementMaker.PLATE - foot
	_ok(mine_in != null and real_in != null and absf(up) < 0.005
		and (mine_in as Transform3D).is_equal_approx(real_in),
		"aimed at the front row, its clip turned in over the brick, its plate rests on the stud %.2f LDU up, where 61252's does (%s, %s)"
		% [up, (mine_in as Transform3D).origin if mine_in != null else "refused",
			(real_in as Transform3D).origin if real_in != null else "refused"])
	var made: int = _builder.place() if mine_in != null else 0
	if made == 0:
		_ok(false, "and a click puts it there")
		return
	var under: BrickWorld.Brick = _world.get_brick(below)
	var it: BrickWorld.Brick = _world.get_brick(made)
	var reach: Dictionary = _studs_into(under)
	_ok(int(reach.get(made, 0)) == 1 and _on_sockets(under, it, _library.mesh_for(clip))
		and is_equal_approx(it.transform.origin.y - ElementMaker.PLATE, foot),
		"...and a click puts it there: on one of the 2 x 4's studs, at its socket, its plate on the 2 x 4's top (%s)"
		% it.transform.origin)


## 54383 started from in the dialog. LDraw names it "Wing  3 x  6 Right",
## no more; its width, 59 LDU, is a chamfered 3 x 6's (60 less the 1 LDU
## its corner cut takes), so it starts as the wedge plate it is, its corner
## cut flat, the checkbox ticked. And 3544, "Wing  3 x  8 Left", cut 4 LDU
## along (59 LDU wide, where the maker's 3 x 8 would be 59.25), is not the
## maker's and is changed as itself.
func _started_as_itself(dialog: ElementDialog) -> void:
	dialog.open()
	var started: bool = dialog.start_from("54383")
	var spec: ElementMaker.Spec = dialog.spec()
	var box: CheckBox = dialog.get("_chamfer")
	_ok(started and dialog.edit() == null and spec.family == "wedge" and spec.across == 3
		and spec.deep == 6 and spec.way == "right" and spec.get("chamfer") == true and box != null
		and box.visible and box.button_pressed and dialog.get("_about").text.contains("far corner is cut flat"),
		"54383, named only \"Wing  3 x  6 Right\", starts as the wedge plate it is, its far corner cut flat and the box ticked: %s"
		% dialog.get("_about").text)
	dialog.open()
	dialog.start_from("3544")
	_ok(dialog.edit() != null, "3544, \"%s\", cut 4 LDU along, is changed as itself"
		% _library.parts["3544"].name)
	dialog.set_field("family", "brick")


## A wedge plate's cut is its edge: 6 LDU out from the middle of the cut is
## free, and 6 LDU in is the plate, at half its height. The cut as 41770a
## has it, in LDraw's axes: from the tip, one stud wide at the back (-Z) on
## the straight side, to the far front corner; a right one mirrored.
func _wedge_cut(wedge: String) -> void:
	var it: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == wedge:
			it = brick
	if it == null:
		return
	var spec: ElementMaker.Spec = ElementMaker.parse_spec(_library.custom_source(wedge))
	var hand: float = -1.0 if spec.way == "right" else 1.0
	var half := Vector2(spec.across * 10.0, spec.deep * 10.0)
	var tip := Vector2((-half.x + 20.0) * hand, -half.y)
	var corner := Vector2(half.x * hand, half.y)
	var mid: Vector2 = (tip + corner) * 0.5
	var along: Vector2 = (corner - tip).normalized()
	# Out of the plate: away from the straight side.
	var normal := Vector2(along.y, -along.x) if hand > 0.0 else Vector2(-along.y, along.x)
	var owners: Array = []
	for step: float in [6.0, -6.0]:
		var ldraw := Vector3(mid.x + normal.x * step, 4.0, mid.y + normal.y * step)
		var app: Vector3 = it.transform * Vector3(ldraw.x, -ldraw.y, -ldraw.z)
		owners.append(_builder.lattice.brick_at(BrickLattice.to_cell(app)))
	_ok(owners[0] != it.id and owners[1] == it.id,
		"%s's cut is its edge: 6 LDU out is free, 6 LDU in is the plate" % wedge)


## Each copy made again by make_part, as an MCP session calls it: one call,
## the same part.
func _by_mcp(ids: Array[String]) -> void:
	for n: int in COPIES.size():
		var copy: Array = COPIES[n]
		var args: Dictionary = {"family": copy[0]}
		args.merge(copy[1])
		var said: String = str(await _assistant.use_tool("make_part", args))
		_ok(said.begins_with("Made part \"%s\"" % ids[n]),
			"make_part %s makes %s in one call: %s" % [JSON.stringify(args), ids[n],
				said.left(200)])


## Hold a part and aim the pointer's line from [param from] at [param point].
func _aim(part: String, point: Vector3, from: Vector3) -> void:
	_builder.held_part = part
	_builder.held_color = 0
	_builder.held_face = "up"
	_builder.held_rotation = 0
	_builder.update_preview(from, (point - from).normalized())


## The bricks [param brick_id] is joined to by a pin, an axle or a round.
func _joined(brick_id: int) -> Array:
	var entries: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		entries.append([brick.id, brick.transform, _library.mesh_for(brick.part_id)])
	var held: Dictionary = (Joints.both_ways(entries).get(brick_id, {}) as Dictionary).duplicate()
	held.merge(Joints.rounds(entries).get(brick_id, {}))
	return held.keys()


## A part's studs and tubes as words: kind and where, to a tenth.
static func _plan(mesh: Lbm.PartMesh) -> PackedStringArray:
	var out := PackedStringArray()
	if mesh == null:
		return out
	for c: Lbm.Connector in mesh.connectors:
		if c.kind == "stud" or c.kind == "tube":
			out.append("%s (%.1f, %.1f, %.1f)" % [c.kind, c.position.x, c.position.y,
				c.position.z])
	out.sort()
	return out


## A curved slope's collision is the curve: over the face is free, under
## it is the part, all the way down it.
func _curve_face(curved: String) -> void:
	var it: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == curved:
			it = brick
	if it == null:
		return
	var spec: ElementMaker.Spec = ElementMaker.parse_spec(_library.custom_source(curved))
	var front: float = -spec.deep * 10.0
	var edge: float = front + spec.run * 20.0
	var free_over: int = 0
	var solid_under: int = 0
	var tried: int = 0
	for step: int in 6:
		var z: float = front + 4.0 + step * (edge - front - 6.0) / 5.0
		var face_y: float = ElementMaker.curve_at(spec, z)
		tried += 1
		for offset: float in [-3.0, 3.0]:
			var ldraw := Vector3(5.0, face_y + offset, z)
			var app: Vector3 = it.transform * Vector3(ldraw.x, -ldraw.y, -ldraw.z)
			var owner: int = _builder.lattice.brick_at(BrickLattice.to_cell(app))
			if offset < 0.0 and owner != it.id:
				free_over += 1
			if offset > 0.0 and owner == it.id:
				solid_under += 1
	_ok(free_over == tried and solid_under == tried,
		"3 LDU over the curve is free (%d of %d) and 3 under it is the slope (%d of %d)"
		% [free_over, tried, solid_under, tried])


## The checker on a design of parts in studs and plates, the way the
## assistant writes one, alone on the baseplate.
func _judge(what: String, want_ok: bool, bricks: Array) -> void:
	var model := Assistant.Model.new()
	for raw: Variant in bricks:
		model.placements.append(Assistant.Placement.from_dict(raw))
	var verdict: Dictionary = _assistant._check(model, true)
	var got: bool = bool(verdict["ok"])
	_ok(got == want_ok, "%s — %s%s" % [what, verdict["summary"], "" if got == want_ok
		else ": " + str(verdict["feedback"]).left(300).replace("\n", " / ")])


## A plate on the side studs, a plate on the upright, a pin in the hole —
## held where they should be and not a stud away.
func _used(sided: String, bracket: String, technic: String) -> void:
	# The brick on a 2 x 4, its studs on the side facing +Z in the app
	# (LDraw's -Z), and a 1 x 4 plate laid on them, studs out: from the
	# row 10 LDU under the brick's top, so 3.5 plates up.
	_judge("a 1 x 4 plate on the side studs of %s is held" % sided, true, [
		{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
		{"part": sided, "color": 4, "x": 0, "y": 3, "z": 0, "rot": 0},
		{"part": "3710", "color": 15, "x": 0, "y": 3.5, "z": 1, "face": "+z", "rot": 0},
	])
	_judge("...and the same plate a stud further out is not", false, [
		{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
		{"part": sided, "color": 4, "x": 0, "y": 3, "z": 0, "rot": 0},
		{"part": "3710", "color": 15, "x": 0, "y": 3.5, "z": 2, "face": "+z", "rot": 0},
	])
	# The bracket's plate on the front row of a 2 x 4, its upright
	# hanging in front of the 2 x 4's face to 1.5 plates up; a 1 x 2
	# plate on the upright's studs, 4 LDU (0.2 studs) out from the 2 x 4.
	_judge("a 1 x 2 plate on the upright of %s is held" % bracket, true, [
		{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
		{"part": bracket, "color": 4, "x": 0, "y": 1.5, "z": 1, "rot": 0},
		{"part": "3023", "color": 15, "x": 0, "y": 1.5, "z": 2.2, "face": "+z", "rot": 0},
	])
	_judge("...and the same plate a stud further out is not", false, [
		{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
		{"part": bracket, "color": 4, "x": 0, "y": 1.5, "z": 1, "rot": 0},
		{"part": "3023", "color": 15, "x": 0, "y": 1.5, "z": 3.2, "face": "+z", "rot": 0},
	])
	# Where technic_probe puts a pin through 3700's hole: the made brick
	# has 3700's outside and its hole in the same place.
	_judge("a Technic pin through the hole of %s is held and fits" % technic, true, [
		{"part": technic, "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
		{"part": "3673", "color": 0, "x": 0.6, "y": 0.75, "z": -0.5, "face": "up", "rot": 1},
	])
	_judge("...and the same pin turned across the hole is not", false, [
		{"part": technic, "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
		{"part": "3673", "color": 0, "x": 0.6, "y": 0.75, "z": -0.5, "face": "up", "rot": 0},
	])
	var mesh: Lbm.PartMesh = _library.mesh_for(technic)
	var open: int = 0
	var holes: int = 0
	if mesh != null:
		var cells: Dictionary = {}
		for cell: Vector3i in _builder._cells_for(mesh, Transform3D.IDENTITY):
			cells[cell] = true
		for c: Lbm.Connector in mesh.connectors:
			if c.kind == "pin_hole":
				holes += 1
				if not cells.has(BrickLattice.to_cell(c.position)):
					open += 1
	_ok(holes == 1 and open == 1, "its hole is a hole: %d of %d left open in its cover"
		% [open, holes])


func _parts_list(ids: Array) -> void:
	var stock: Inventory = Inventory.of(_world, _library, _store.scenery)
	for id: String in ids:
		var lot: Inventory.Lot = null
		for each: Inventory.Lot in stock.lots:
			if each.part_id == id:
				lot = each
		_ok(lot != null and lot.custom and lot.name.ends_with("(custom element)")
			and lot.element.is_empty(),
			"%s is listed as \"%s\", with no element number" % [id,
				lot.name if lot != null else "nothing"])
	_ok(stock.to_csv().contains("(custom element)"), "and the CSV says so too")


func _round_trip(ids: Array) -> void:
	var text: String = _store.to_text("made parts", true)
	for id: String in ids:
		_ok(text.contains("0 FILE %s.dat" % id), "the file carries %s.dat" % id)
	_ok(text.contains("0 !LDRAW_ORG Unofficial_Part"),
		"...as the unofficial part it is, header and all")
	var parsed: LdrModel = LdrModel.parse(text, "made.mpd")
	_ok(parsed.embedded_parts.size() == ids.size(),
		"read back, the file has %d parts in it, not sub-models" % parsed.embedded_parts.size())
	# And a sub-model that happens to be called door.dat, as older files
	# call theirs, is still a sub-model: no part header, no part.
	var older: LdrModel = LdrModel.parse("0 FILE house.ldr\n0 House\n"
		+ "1 16 0 0 0 1 0 0 0 1 0 0 0 1 door.dat\n0 NOFILE\n"
		+ "0 FILE door.dat\n0 Door\n1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
		+ "1 4 0 -48 0 1 0 0 0 1 0 0 0 1 3001.dat\n0 NOFILE\n", "house.mpd")
	_ok(older.embedded_parts.is_empty() and older.flatten(_library.parts).size() == 2,
		"a sub-model named door.dat still opens as its two bricks")
	var saved := "user://element_probe.mpd"
	var file: FileAccess = FileAccess.open(saved, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var bricks: int = _world.brick_count() - _store.scenery.size()
	_ok(ModelStore._count_bricks(saved) == bricks,
		"the Open menu counts %d bricks, not the studs inside the parts" % ModelStore._count_bricks(saved))
	_other_reader(ProjectSettings.globalize_path(saved), ids.size())
	DirAccess.remove_absolute(saved)

	# A library that has never seen these parts, and nowhere to find them
	# but the file.
	CustomParts.dir = PROBE_DIR + "elsewhere/"
	var fresh := PartLibrary.new()
	fresh.load_catalogue()
	for id: String in ids:
		_ok(not fresh.parts.has(id), "a fresh library does not have %s" % id)
	var world := BrickWorld.new()
	world.library = fresh
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = fresh
	get_root().add_child(builder)
	var store := ModelStore.new()
	store.world = world
	store.library = fresh
	store.builder = builder
	store.keeps = false
	var opened: Dictionary = store.open_text(text, "made.mpd")
	_ok(int(opened["placed"]) == bricks and int(opened["missing"]) == 0,
		"it opens whole: %d of %d bricks, %d missing" % [int(opened["placed"]), bricks,
			int(opened["missing"])])
	for id: String in ids:
		var info: PartLibrary.PartInfo = fresh.parts.get(id)
		_ok(info != null and info.custom and info.category == "Custom",
			"%s came with it, into the Custom category" % id)
	var same: int = 0
	var moved: int = 0
	for brick: BrickWorld.Brick in world.bricks():
		var match_found: bool = false
		for was: BrickWorld.Brick in _world.bricks():
			if was.part_id == brick.part_id and was.color_code == brick.color_code \
					and was.transform.origin.is_equal_approx(brick.transform.origin) \
					and not _store.scenery.has(was.id):
				match_found = true
		if match_found:
			same += 1
		else:
			moved += 1
	_ok(same == bricks and moved == 0,
		"every brick is back where it was, in its colour (%d of %d)" % [same, bricks])
	var again: String = store.to_text("made parts", true)
	_ok(again.count("0 FILE bw-") == ids.size(),
		"and saved again from there, it still carries all %d" % ids.size())
	await process_frame


## The file read by a reader that is not this app's: tools/ldraw, the
## Python the mesh build uses, which shares no code with LdrModel. Every
## line has to parse strictly, the carried parts have to come out of it,
## and each has to resolve completely against the LDraw library.
func _other_reader(path: String, parts: int) -> void:
	if not DirAccess.dir_exists_absolute("res://vendor/ldraw/parts"):
		print("  --    no vendor/ldraw here, so another reader is not tried")
		return
	var tool: String = ProjectSettings.globalize_path("res://tools/build_custom.py")
	var out: Array = []
	var status: int = OS.execute("python3", [tool, path, "--check"], out, true)
	var said: String = "".join(out).strip_edges()
	var last: String = said.get_slice("\n", said.count("\n"))
	_ok(status == 0 and last.ends_with("%d parts, all complete" % parts),
		"tools/ldraw reads the file strictly and finds the %d parts complete (%s)"
		% [parts, last if status == 0 else said.right(300)])
