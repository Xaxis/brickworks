## What the ghost shows is where the part goes: awkward parts aimed by the
## pointer and clicked, each put-down compared with its ghost exactly.
##
##   MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 1400x900x24" godot --path . \
##     --resolution 1400x900 --script src/dev/placing_probe.gd
##
## Every click is sent as a browser sends one: the move to the fraction of a
## pixel, the press and the release in whole pixels, cut down. A click aims
## before it puts, and aimed there it once put the plane's clip plates a
## stud forward and 2 LDU up from their ghosts (Main._true_point). Then a
## clip plate, a bar in its clip, a hinge, slopes, a Technic pin, and
## 8841-1's Technic plates swung on their pins onto an axle at 66.4
## degrees, off every one of the 24 turns (Builder._closings). And a door
## held over its frame, which walk180 found stood beside it or on its studs:
## shut in it on its hinge, and a shutter on its window. And 8841-1's
## axle pushed through its brick's hole by the pointer to 1 LDU past the far
## face, and a round plate flush on a light clip's ring. And (handbuild_probe's
## until reds18, re-homed in reds19) a 1 x 1 plate aimed from a low view at an
## overhang's underside hangs under it and goes there, never under the ground
## from the view under the floor; and a 1 x 2 plate turned on its side, aimed
## at a brick's side stud, has a socket on it, fits flat against the face and
## goes there. And (reds20, handbuild's) every upright part of the CAD task's
## three sets (5762-1's plane, 8643-1, 8841-1's balance) put across the stud
## grid by the sockets' rule against where its file has it: more by it than
## by the box alone, and worse for none. Pictures in shots/placing/, the rows
## in shots/placing/placing.json.
extends SceneTree

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _camera: CadCamera
var _library: PartLibrary
var _store: ModelStore
var _rows: Array = []


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 120:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_camera = _main.get("_camera")
	_library = _main.get("_library")
	_store = _main.get("_store")
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.substr(5)
	if only.is_empty() or only == "tile":
		await _from_its_tile()
	if only.is_empty() or only == "edge":
		await _edge()
	if only.is_empty() or only == "parts":
		await _awkward()
	if only.is_empty() or only == "balance":
		await _balance()
	if only.is_empty() or only == "wheels":
		await _wheels()
	if only.is_empty() or only == "wholeset":
		await _whole_sets()
	if only.is_empty() or only == "doors":
		await _doors()
	if only.is_empty() or only == "axle":
		await _axle_through()
	if only.is_empty() or only == "ring":
		await _round_on_ring()
	if only.is_empty() or only == "under":
		await _under_an_overhang()
	if only.is_empty() or only == "side":
		await _onto_a_side_stud()
	var path: String = ProjectSettings.globalize_path("res://shots/placing/placing.json")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(_rows, " "))
	file.close()
	print("")
	print("placing: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


# -- from its tile ----------------------------------------------------------------


## A part taken by a click on its tile, then the pointer moved onto the
## model in one move and in two: the ghost under the pointer, where a click
## there puts it. In the browser the ghost stayed where the first of two
## moves had aimed it (2026-10-16).
func _from_its_tile() -> void:
	print("  a part taken by its tile, the pointer moved onto the model")
	_main.call("clear_model")
	_camera.frame(AABB(Vector3(-100, 0, -100), Vector3(200, 40, 200)))
	await _frames(30)
	var bin: PartsBin = _main.get("_bin")
	# Under the studio's frame the parts are the parts browser's (partsdock):
	# its search and its first tile, as a person finds them.
	var dock: Control = _main.call("parts_dock") if _main.get("_frame") != null else null
	for steps: int in [1, 2]:
		for number: String in ["3022", "3023"]:
			var field: Control = dock.call("controls_by_name")["parts_search"] if dock != null else bin._search
			await _click(field.get_global_rect().get_center())
			await _key(KEY_A, true)
			await _type(number)
			await create_timer(0.4).timeout
			await _frames(4)
			var first: Control = null
			if dock != null:
				# Its tile, or its family's where the browser folds a part's
				# variants under one (3023 under 3023b).
				for _n: int in 120:
					for cell: Variant in dock.call("grid").call("visible_cells"):
						if cell.info != null and (cell.info.id == number
								or (first == null and str(cell.info.id).begins_with(number))):
							first = cell
					if first != null:
						break
					await process_frame
			elif bin._grid.get_child_count() > 0:
				first = bin._grid.get_child(0) as Control
			if first == null:
				_check("the search lists %s" % number, false)
				continue
			var tile: Vector2 = first.get_global_rect().get_center()
			var taken: String = str(first.get("info").id) if dock != null else number
			await _click(tile)
			for _n: int in 600:
				if _library.mesh_for(taken) != null:
					break
				await process_frame
			await _frames(30)
			var target: Vector2 = _screen(Vector3(20, 0, 20))
			for n: int in steps:
				var event := InputEventMouseMotion.new()
				event.position = _as_event(tile.lerp(target, float(n + 1) / steps))
				event.global_position = event.position
				Input.parse_input_event(event)
			await _frames(6)
			var ghost: Variant = _builder.ghost_place()
			var under: Vector3 = _builder.ghost_transform().origin
			var ok: bool = ghost != null \
				and _camera.unproject_position(under).distance_to(target) < 60.0
			_check("%s from its tile, %d move%s onto the model: its ghost under the pointer (%s, at %s on screen, the pointer at %s)"
				% [number, steps, "" if steps == 1 else "s", ghost,
					_camera.unproject_position(under).round() if ghost != null else "-",
					target.round()], ok)


# -- across an edge -------------------------------------------------------------


## The smallest case of the browser's: one clip plate over the front edge
## of a 2 x 2 plate, the pointer stepped across it a third of a pixel at a
## time. In the browser before the fix, 16 of 35 clicks put it somewhere
## other than its ghost.
func _edge() -> void:
	print("  a clip plate stepped across a plate's edge, a third of a pixel at a time")
	_main.call("clear_model")
	_put_ldr("3022", 15, [0, -8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_camera.frame(AABB(Vector3(-60, 0, -60), Vector3(120, 40, 120)))
	await _frames(40)
	await _hold("4081b")
	await _frames(4)
	var a: Vector2 = _screen(Vector3(0, 8, -20))
	var b: Vector2 = _screen(Vector3(0, 8, 20))
	var edge: Vector2 = a if a.y > b.y else b
	var tried: int = 0
	var differ: Array = []
	var d: float = -6.0
	while d <= 6.0:
		var row: Dictionary = await _aim_and_put(edge + Vector2(0.41, d), true)
		if row.get("put") != null:
			tried += 1
			if not bool(row["same"]):
				differ.append("%s: ghost %s, put %s" % [row["at"], row["ghost"], row["put"]])
		d += 0.35
	_rows.append({"case": "edge", "tried": tried, "differ": differ.size()})
	_check("each of %d clicks across the edge put the clip plate where its ghost stood (%d elsewhere%s)"
		% [tried, differ.size(), (": " + differ[0]) if not differ.is_empty() else ""],
		tried >= 10 and differ.is_empty())


# -- awkward parts ----------------------------------------------------------------


func _awkward() -> void:
	print("  awkward parts, each by its ghost")
	# The plane's step 4: two clip plates, each turned a quarter, the clip
	# over the edge of the plate under it.
	_main.call("clear_model")
	_put_ldr("3034", 7, [0, -8, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0])
	_put_ldr("3022", 15, [0, -16, -60, 0, 0, 1, 0, 1, 0, -1, 0, 0])
	_camera.frame(AABB(Vector3(-100, 0, -100), Vector3(200, 40, 200)))
	await _frames(40)
	await _hold("4081b")
	var clip: int = 0
	for want: Array in [[-10, -24, -50, 0, 0, 1, 0, 1, 0, -1, 0, 0],
			[10, -24, -50, 0, 0, -1, 0, 1, 0, 1, 0, 0]]:
		var at: Transform3D = _ldr(want)
		await _turn_to(at.basis)
		var made: int = await _one("4081b clip plate", _screen(at.origin - Vector3(0, 8, 0)), at)
		if clip == 0:
			clip = made
	# A bar in that clip, by the clip.
	if clip != 0:
		await _hold("87994")
		await _frames(4)
		var bore: JointSnap.End = _site_of(clip, "bore")
		if bore != null:
			await _one("87994 bar in the clip", _screen(bore.middle()), null, true)
		else:
			_check("the clip plate has a clip to aim at", false)
	await _shot("clip_and_bar")

	# A hinge, its top on its base; slopes; a Technic pin in a hole.
	_main.call("clear_model")
	_put_ldr("3020", 7, [0, -8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_put_ldr("3020", 7, [0, -8, 40, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_camera.frame(AABB(Vector3(-60, 0, -80), Vector3(120, 60, 120)))
	await _frames(40)
	await _hold("3937")
	await _turn_to(Basis.IDENTITY)
	var base: int = await _one("3937 hinge base", _screen(Vector3(-30, 8, 0)))
	if base != 0:
		await _hold("3938")
		await _one("3938 hinge top on its base", _screen(_top_of(base)))
	await _hold("3040b")
	await _one("3040b slope", _screen(Vector3(20, 8, 0)))
	await _hold("3039")
	await _turn_to(BrickLattice.basis_for("up", 1))
	await _one("3039 slope, turned", _screen(Vector3(0, 8, -40)))
	await _hold("3700")
	await _turn_to(Basis.IDENTITY)
	var beam: int = await _one("3700 Technic brick", _screen(Vector3(30, 8, -40)))
	if beam != 0:
		await _hold("3673")
		var hole: JointSnap.End = _site_of(beam, "pin_hole")
		if hole != null:
			await _one("3673 Technic pin in its hole", _screen(hole.at), null, true)
		else:
			_check("the Technic brick has a hole to aim at", false)
	await _shot("hinge_slopes_pin")

	# A corner plate round what stands in its missing corner: 8643-1's step 2
	# lays two 2420s on its 4 x 4 plate, their missing corners round the arm
	# of a wheel holder (6157) beside it. By its box a 2420 stood on the arm,
	# a plate up; by its cover it lies on the plate (Builder._sinks_by).
	_main.call("clear_model")
	_put_ldr("3031", 8, [0, -8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_put_ldr("6157", 0, [0, -16, -60, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_camera.frame(AABB(Vector3(-60, 0, -60), Vector3(120, 40, 160)))
	await _frames(40)
	await _hold("2420")
	var corner: Lbm.PartMesh = _library.mesh_for("2420")
	for want: Array in [[-10, -16, -30, -1, 0, 0, 0, 1, 0, 0, 0, -1],
			[10, -16, -30, 0, 0, 1, 0, 1, 0, -1, 0, 0]]:
		var at: Transform3D = _ldr(want)
		await _turn_to(at.basis)
		# At its corner stud, the plate's own origin, on the plate under it.
		var foot: Vector3 = at.origin + Vector3(0, (at * corner.bounds).abs().position.y
			- at.origin.y, 0)
		await _one("2420 corner plate round the wheel holder's arm", _screen(foot), at)
	await _shot("corner_plate")

	# ...but only where it is held by its sockets. 5762-1's 4488 on its
	# wing, both as the set has them: its sockets are under its pin block,
	# and the block is past the wing's straight edge (the block 44 to 56 LDU
	# along, the wing's drawn bounds to 40), so nothing holds it there. At
	# the file's height its plate stands a plate over the wing and touches
	# nothing; until bigghost (2026-11-28) the box kept it so, and an
	# inverted slope stood in the air the same way. It rests by its plate on
	# the wing's studs, the block hanging past the edge, as on a real wing.
	_main.call("clear_model")
	_put_ldr("54384", 15, [80, -16, -10, 0, 0, -1, 0, 1, 0, 1, 0, 0])
	_camera.frame(AABB(Vector3(0, 0, -60), Vector3(160, 50, 140)))
	await _frames(40)
	await _hold("4488")
	var nacelle: Transform3D = _ldr([80, -24, -40, 0, 0, 1, 0, 1, 0, -1, 0, 0])
	await _turn_to(nacelle.basis)
	# Aimed on the wing under its plate, near the edge: a 2 x 2 goes where
	# the stud corner nearest the pointer is, and the middle of the plate's
	# half on the wing is as near the corner a stud back. Over the edge the
	# pointer is on nothing.
	var on_wing: Vector2 = Vector2.ZERO
	for across: float in [-4.0, -6.0, -2.0, -8.0]:
		on_wing = _screen(nacelle * Vector3(across, -8, 0))
		await _move(on_wing)
		if _builder.ghost_place() != null and Vector2(_builder.ghost_transform().origin.x,
				_builder.ghost_transform().origin.z).distance_to(Vector2(nacelle.origin.x,
				nacelle.origin.z)) < 0.5:
			break
	var put: int = await _one("4488 on the wing by its plate, its pin block past the edge, never a plate over it",
		on_wing, nacelle)
	if put != 0:
		var wing: int = _world.bricks()[0].id
		var boxes: PackedInt32Array = _builder.lattice.boxes_of(put)
		var over: int = _builder.lattice.rise_onto(boxes, Builder.GROUND_CELL, 0, 0, {put: true})
		var into: PackedInt64Array = _builder.lattice.blockers_boxes(boxes, put)
		_check("...its plate on the wing and into nothing (%d cells to rise onto what is under it, %d parts in it)" % [
			over, into.size()], over == 0 and not into.has(wing))
	await _shot("on_its_sockets")

	# Below the ground, held by the model: a bracket on the edge of the plate
	# the model is built up from, its arm hanging 4 LDU past the plate's
	# underside, as 8643-1's front bracket (2436a) hangs. Its ghost stood on
	# its arm, a plate up; it goes where it is aimed, through the floor, and
	# nothing else moves (Builder._held_below_ground, place): until walk239
	# the model rose to stand on it, and a gear by the floor lifted a build
	# off the baseplate.
	_main.call("clear_model")
	var plate: int = _put_ldr("3031", 8, [0, -8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_camera.frame(AABB(Vector3(-60, -10, -60), Vector3(120, 50, 140)))
	await _frames(40)
	await _hold("2436a")
	await _turn_to(Basis.IDENTITY)
	var hung: Transform3D = _ldr([0, -16, -30, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	var aim: Vector2 = _screen(hung.origin - Vector3(0, 8, 0))
	await _move(aim + Vector2(0, 1))
	await _move(aim)
	var shown: Transform3D = _builder.ghost_transform()
	_check("2436a bracket: its ghost hangs below the ground where the set has it (%s, %s)" % [
		_ldr_of(shown), "may go" if _builder.can_place() else "red"],
		_builder.ghost_place() != null and _builder.can_place()
		and _near(shown, hung, 0.05, 0.002))
	var before: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		before[brick.id] = true
	await _click_whole(aim)
	var bracket: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if not before.has(brick.id):
			bracket = brick.id
	_check("...and a click puts it down", bracket != 0)
	if bracket != 0:
		var base_at: Vector3 = _world.get_brick(plate).transform.origin
		var bracket_at: Vector3 = _world.get_brick(bracket).transform.origin
		_check("...where its ghost was, the plate staying where it stands (plate at %s, bracket at %s)" % [
			base_at, bracket_at], base_at.is_equal_approx(Vector3(0, 8, 0))
			and bracket_at.is_equal_approx(hung.origin))
		await _key(KEY_ESCAPE)
		await _key(KEY_Z, true)
		_check("one undo takes the bracket off, the plate where it was (plate at %s, %d parts)" % [
			_world.get_brick(plate).transform.origin, _world.brick_count()],
			_world.get_brick(plate).transform.origin.is_equal_approx(Vector3(0, 8, 0))
			and _world.get_brick(bracket) == null)
	await _shot("below_the_ground")
	_tally_by_sockets()


## Where across the stud grid each upright part of the CAD task's three sets
## goes, by the rule the ghost uses, against where its file has it: the
## sockets' rule (Builder._socket_phase) must agree wherever the box's did,
## and more (handbuild_probe's until reds18, re-homed in reds20). A first
## version took a wedge plate's off-grid sockets at their word and put 51739
## 2 LDU off its studs (the build flow, 2026-10-16).
func _tally_by_sockets() -> void:
	var by_box: int = 0
	var by_rule: int = 0
	var parts: int = 0
	var worse := PackedStringArray()
	for name: String in ["5762-1_Plane.mpd", "8643-1_Combination-with-8644.mpd", "8841-1_Balance.mpd"]:
		var text: String = FileAccess.get_file_as_string("res://vendor/omr/files/" + name)
		for line: String in text.split("\n"):
			var w: PackedStringArray = line.strip_edges().split(" ", false)
			if w.size() < 15 or w[0] != "1":
				continue
			var id: String = " ".join(w.slice(14)).to_lower().trim_suffix(".dat")
			var mesh: Lbm.PartMesh = _library.mesh_for(_library.resolve(id))
			if mesh == null:
				continue
			var at: Transform3D = _ldr(Array(w.slice(2, 14))) * _library.moved_by(id)
			if absf((at.basis * Vector3.UP).y) < 0.99 or not BrickLattice.is_square_to_grid(at.basis):
				continue
			parts += 1
			var box: AABB = _builder._rotated_bounds(mesh, at.basis)
			var footprint := Vector2i(int(round(box.size.x / 20.0)), int(round(box.size.z / 20.0)))
			var boxed: Vector3 = BrickLattice.snap_to_studs(at.origin, footprint)
			var phase: Variant = _builder._socket_phase(_builder._takes_studs(_library.resolve(id), mesh),
				at.basis, footprint)
			var ruled: Vector3 = boxed if phase == null else Vector3(
				round((at.origin.x - (phase as Vector2).x) / 20.0) * 20.0 + (phase as Vector2).x, at.origin.y,
				round((at.origin.z - (phase as Vector2).y) / 20.0) * 20.0 + (phase as Vector2).y)
			var box_ok: bool = absf(boxed.x - at.origin.x) < 0.6 and absf(boxed.z - at.origin.z) < 0.6
			var rule_ok: bool = absf(ruled.x - at.origin.x) < 0.6 and absf(ruled.z - at.origin.z) < 0.6
			by_box += 1 if box_ok else 0
			by_rule += 1 if rule_ok else 0
			if box_ok and not rule_ok:
				worse.append(id)
	_check("across the stud grid as the CAD task's three sets have them: %d of %d upright parts by " % [by_rule,
		parts] + "the sockets' rule, %d by the box alone; worse for none (%s)" % [by_box, ", ".join(worse)],
		parts > 100 and worse.is_empty() and by_rule > by_box)


## 8841-1 Balance's step 4: two Technic plates (4262) hang from an axle in
## the end of a Technic brick, their lower holes on two pins. Each is off
## the 24 turns (cos 0.4: 66.4 degrees) and off the whole LDU. The axle
## and the pins are put as the file has them; each plate is aimed at its
## pin, and swung onto the axle where it also joins (Builder._closings),
## T for the other way on when the first is not the file's.
func _balance() -> void:
	print("  8841-1's Technic plates, swung on their pins onto the axle")
	_main.call("clear_model")
	_put_ldr("3895", 4, [-140, -288, 30, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_put_ldr("3705", 0, [-240, -278, 30, 0, 0, -1, 0, 1, 0, 1, 0, 0])
	var pins: Array = [
		_put_ldr("4459", 0, [-280, -186.35, 20, 0, 1, 0, 0, 0, 1, 1, 0, 0]),
		_put_ldr("4459", 0, [-200, -186.35, 40, 0, 1, 0, 0, 0, 1, 1, 0, 0])]
	_camera.frame(AABB(Vector3(-320, 150, -80), Vector3(200, 160, 120)))
	await _frames(40)
	await _hold("4262")
	await _turn_to(Basis.IDENTITY)
	var plates: Array = [
		[-259.9985, -232.1751, 10, -0.4, 0, 0.9165, 0.9165, 0, 0.4, 0, 1, 0],
		[-220.0015, -232.1751, 50, 0.4, 0, -0.9165, 0.9165, 0, 0.4, 0, -1, 0]]
	for n: int in plates.size():
		var want: Transform3D = _ldr(plates[n])
		var pin: JointSnap.End = _nearest_site(pins[n], want)
		if pin == null:
			var kinds: Array = JointSnap.sites_in(_world, _library) \
				.filter(func(s: JointSnap.End) -> bool: return s.brick == int(pins[n])) \
				.map(func(s: JointSnap.End) -> String: return s.kind)
			_check("the pin has an end to aim at (brick %d: %s; the plate's ends %d)" % [pins[n],
				kinds, JointSnap.ends_of(_library.mesh_for(_builder.held_part)).size()], false)
			continue
		var point: Vector2 = _screen(pin.aimed(Vector3.ZERO, Vector3.FORWARD))
		await _move(point + Vector2(0, 1))
		await _move(point)
		var presses: int = 0
		while not _near(_builder.ghost_transform(), want, 0.05, 0.002) and presses < 12:
			await _key(KEY_T)
			presses += 1
			await _move(point + Vector2(0, 1))
			await _move(point)
		var ghost: Transform3D = _builder.ghost_transform()
		_check("4262 #%d: its ghost on the pin stands where the file has it, swung onto the axle (%s, wanted %s; %d T; %s)"
			% [n + 1, _ldr_of(ghost), _ldr_of(want), presses,
				"may go" if _builder.can_place() else "red"],
			_builder.ghost_place() != null and _near(ghost, want, 0.05, 0.002)
			and _builder.can_place())
		await _one("4262 Technic plate #%d, swung onto the axle" % (n + 1), point, want, true)
	await _shot("balance")


## 8643-1's wheels: a 6157's wheel pins with a rim on each (51719, as the
## file has them, the left one turned the other way), and a tyre (50951)
## aimed at each rim's middle: its ghost round the rim, centred and square,
## T for the other way round, where the file has it. And a wheel that comes
## with its tyre on (4624c01) aimed at a wheel pin of another 6157, and at
## the end of an axle in a Technic brick's hole (3482c01, whose hub takes
## an axle).
func _wheels() -> void:
	print("  8643-1's tyres on their rims, and wheels with tyres on pins and axles")
	_main.call("clear_model")
	_put_ldr("6157", 0, [0, -48, 160, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_put_ldr("51719", 0, [-40, -43, 160, 0, 0, 1, 0, 1, 0, -1, 0, 0])
	_put_ldr("51719", 0, [40, -43, 160, 0, 0, -1, 0, 1, 0, 1, 0, 0])
	var holder: int = _put_ldr("6157", 0, [0, -48, 80, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_put_ldr("3700", 4, [0, -64, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	var axle: int = _put_ldr("3705", 0, [0, -54, -30, 0, 0, 1, 0, 1, 0, -1, 0, 0])
	_camera.frame(AABB(Vector3(-70, 20, -180), Vector3(140, 50, 260)))
	await _frames(40)
	await _hold("50951")
	await _turn_to(Basis.IDENTITY)
	for want: Array in [[-40, -43, 160, 0, 0, -1, 0, 1, 0, 1, 0, 0],
			[40, -43, 160, 0, 0, -1, 0, 1, 0, 1, 0, 0]]:
		var at: Transform3D = _ldr(want)
		var rim: JointSnap.End = null
		for site: JointSnap.End in JointSnap.sites_in(_world, _library):
			if site.kind == "rim" and site.at.distance_to(at.origin) < 1.0:
				rim = site
		if rim == null:
			_check("the rim at %s has a rim to aim a tyre at" % _ldr_of(at), false)
			continue
		var point: Vector2 = _screen(rim.aimed(Vector3.ZERO, Vector3.FORWARD))
		await _move(point + Vector2(0, 1))
		await _move(point)
		# R about the rim (45 degrees a press), T over to its other way round.
		var presses: int = 0
		while not _near(_builder.ghost_transform(), at, 0.05, 0.002) and presses < 18:
			await _key(KEY_T if presses % 9 == 8 else KEY_R)
			presses += 1
			await _move(point + Vector2(0, 1))
			await _move(point)
		var said: String = _builder.joint_words()
		_check("50951 tyre: its ghost round the rim, centred and square, where the file has it (%s, wanted %s; %d keys; on %s; %s)"
			% [_ldr_of(_builder.ghost_transform()), _ldr_of(at), presses, said,
				"may go" if _builder.can_place() else "red"],
			_builder.ghost_place() != null and _near(_builder.ghost_transform(), at, 0.05, 0.002)
			and _builder.can_place() and said.begins_with("the rim of"))
		await _one("50951 tyre round its rim", point, at, true)
	# A wheel with its tyre on, onto a wheel pin.
	await _hold("4624c01")
	await _turn_to(Basis.IDENTITY)
	var pin: JointSnap.End = null
	for site: JointSnap.End in JointSnap.sites_in(_world, _library):
		if site.brick == holder and site.kind == "shaft" and site.at.x < -30.0 \
				and (pin == null or site.reach > pin.reach):
			pin = site
	if pin == null:
		_check("the 6157 has a wheel pin to aim a wheel at", false)
	else:
		await _one("4624c01 wheel with its tyre, on a wheel pin", _screen(pin.aimed(
			_camera.global_position, (pin.middle() - _camera.global_position).normalized())),
			null, true)
	# ...and onto an axle, by its hub's axle hole.
	await _hold("3482c01")
	await _turn_to(Basis.IDENTITY)
	# Its end out of the brick, not the one at the brick's far face.
	var tip: JointSnap.End = null
	for site: JointSnap.End in JointSnap.sites_in(_world, _library):
		if site.brick == axle and site.kind == "axle" \
				and (tip == null or site.at.z > tip.at.z):
			tip = site
	if tip == null:
		_check("the axle has an end to aim a wheel at", false)
	else:
		await _one("3482c01 wheel with its tyre, on an axle", _screen(tip.aimed(
			Vector3.ZERO, Vector3.FORWARD)), null, true)
	await _shot("wheels")

	# 31037-1's tyre (56891) round its rim (55982), as the set has them. Its
	# lugs are shells that run into its inner ring, and up two columns of
	# cells its hole was solid from one sidewall to the other: no bore of it
	# was bare, so it had no tyre end and its ghost never went round a rim
	# (occupancy.clear_bores).
	_main.call("clear_model")
	var hub_at: Transform3D = _ldr([0, -60, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_put_ldr("55982", 71, [0, -60, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_camera.frame(AABB(Vector3(-60, 0, -60), Vector3(120, 120, 120)))
	await _frames(40)
	await _hold("56891")
	await _turn_to(Basis.IDENTITY)
	var hub: JointSnap.End = null
	for site: JointSnap.End in JointSnap.sites_in(_world, _library):
		if site.kind == "rim" and site.at.distance_to(hub_at.origin) < 1.0:
			hub = site
	if hub == null:
		_check("55982 has a rim to aim a tyre at", false)
	else:
		var aim: Vector2 = _screen(hub.aimed(Vector3.ZERO, Vector3.FORWARD))
		await _move(aim + Vector2(0, 1))
		await _move(aim)
		var presses: int = 0
		while not _near(_builder.ghost_transform(), hub_at, 0.05, 0.002) and presses < 18:
			await _key(KEY_T if presses % 9 == 8 else KEY_R)
			presses += 1
			await _move(aim + Vector2(0, 1))
			await _move(aim)
		var said: String = _builder.joint_words()
		_check("56891 tyre: its ghost round the rim, where the set has it (%s, wanted %s; %d keys; on %s; %s)"
			% [_ldr_of(_builder.ghost_transform()), _ldr_of(hub_at), presses, said,
				"may go" if _builder.can_place() else "red"],
			_builder.ghost_place() != null and _near(_builder.ghost_transform(), hub_at, 0.05, 0.002)
			and _builder.can_place() and said.begins_with("the rim of"))
		await _one("56891 tyre round its rim", aim, hub_at, true)
	await _shot("tyre_on_rim")


# -- one part -----------------------------------------------------------------------


## Aim at [param at], see the ghost, click as a browser clicks, and check
## the part went where the ghost stood (and, given [param want], where the
## file has it). The new brick's id, or 0.
## What stopped the three sets of docs/CADTASK.md being built whole, each by
## its ghost where the set's file has it (wholeset2-2026-10-18).
func _whole_sets() -> void:
	print("  what stopped a whole set, each by its ghost")
	# 5762-1's tail fin on three jumper plates' middle studs, half a stud off
	# every other stud, and the slope on its own stud (Builder.
	# _on_studs_off_the_grid). By the grid it stood half a stud aside.
	_main.call("clear_model")
	_put_ldr("3020", 25, [0, -24, 110, 0, 0, -1, 0, 1, 0, 1, 0, 0])
	for z: int in [90, 110, 130]:
		_put_ldr("3794a", 25, [0, -32, z, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_camera.frame(AABB(Vector3(-60, 0, -170), Vector3(120, 80, 120)))
	await _frames(40)
	await _hold("4286")
	await _turn_to(Basis.IDENTITY)
	var fin: Transform3D = _ldr([0, -56, 130, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	var jumper: Vector3 = _ldr([0, -32, 110, 1, 0, 0, 0, 1, 0, 0, 0, 1]).origin
	var put_fin: int = await _one("4286 on three jumpers' middle studs", _screen(jumper + Vector3(4, 0, 0)), fin)
	if put_fin != 0:
		await _hold("50746")
		await _turn_to(Basis.IDENTITY)
		await _one("50746 on the fin's stud", _screen(_top_of(put_fin)), fin)
	await _shot("jumper_fin")

	# 8643-1's cab roof, a curved slope whose flared sides make it 58.5 LDU
	# across, on the two 1 x 4 bricks of the cab: by its box and the sockets
	# laid on it it stood half a stud aside (Builder._on_its_own_grid).
	_main.call("clear_model")
	_put_ldr("3010", 0, [-10, -48, 80, 0, 0, -1, 0, 1, 0, 1, 0, 0])
	_put_ldr("3010", 0, [10, -48, 80, 0, 0, -1, 0, 1, 0, 1, 0, 0])
	_camera.frame(AABB(Vector3(-60, 0, -160), Vector3(120, 80, 160)))
	await _frames(40)
	await _hold("50948")
	await _turn_to(Basis.IDENTITY)
	var roof: Transform3D = _ldr([0, -56, 110, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	await _one("50948 cab roof on two 1 x 4 bricks", _screen(Vector3(-6, 48, roof.origin.z)), roof)
	await _shot("cab_roof")

	# 8841-1's top beam: a 1 x 12 Technic brick beside the 1 x 2 at its
	# middle, under the end of the 1 x 4 over them, aimed at the 1 x 2's
	# side. Its middle in the cell beside the face it stood half in the 1 x 2;
	# then up on the 1 x 4 over its end (Builder._out_from_face, _settle).
	_main.call("clear_model")
	_put_ldr("3701", 4, [0, -128, 10, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_put_ldr("3700", 1, [0, -104, 10, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_camera.frame(AABB(Vector3(-280, 40, -40), Vector3(320, 120, 80)))
	_camera.look_from(Vector3(-0.8, 0.25, 0.55).normalized())
	await _frames(60)
	await _hold("3895")
	await _turn_to(Basis.IDENTITY)
	var beam: Transform3D = _ldr([-140, -104, 10, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	await _one("3895 beside the 1 x 2, under the 1 x 4's end", _screen(Vector3(-19.5, 84, -10)), beam)
	await _shot("beam_beside")

	# 8841-1's belt wheel halfway along its axle, aimed at the axle there: a
	# hole went on an axle only flush with its tip (JointSnap.ways, End.back).
	_main.call("clear_model")
	var axle: int = _put_ldr("3706", 0, [0, -102, 1, 0, 0, -1, 0, 1, 0, 1, 0, 0])
	_camera.frame(AABB(Vector3(-60, 60, -80), Vector3(120, 80, 160)))
	_camera.look_from(Vector3(0.9, 0.3, 0.2).normalized())
	await _frames(60)
	await _hold("4185")
	var wheel: Transform3D = _ldr([0, -102, 10, 0, -1, 0, -1, 0, 0, 0, 0, -1])
	var row: Dictionary = await _aim_and_put(_screen(wheel.origin + Vector3(0, 6, 0)), false)
	var made: BrickWorld.Brick = _world.get_brick(int(row.get("id", 0))) if row.get("put") != null else null
	_check("4185 belt wheel halfway along its axle: put on the axle where it was aimed (ghost %s, wanted %s)"
		% [row.get("ghost"), _ldr_of(wheel)], made != null and bool(row.get("on_joint", false))
		and made.transform.origin.distance_to(wheel.origin) < 0.05 and axle != 0)
	await _shot("wheel_on_axle")


## 8841-1's axle (3706) through its column's 1 x 4 and 1 x 16 Technic
## bricks, its tip 1 LDU past the 1 x 16's far face. A tip stopped at the far
## face wherever it was aimed, and the LDU was typed (docs/CADTASK.md
## section 11). Aimed where the tip comes out, it goes on through to there
## (JointSnap._pushed); aimed at the hole, it still stops flush with the far
## face. And on along its line by the pointer, a whole LDU at a time.
func _axle_through() -> void:
	print("  8841-1's axle, its tip pushed through past the hole by the pointer")
	_main.call("clear_model")
	_put_ldr("3701", 4, [0, -312, 30, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	var column: int = _put_ldr("3703", 1, [10, -162, 50, 0, -1, 0, 1, 0, 0, 0, 0, 1])
	_camera.frame(AABB(Vector3(-60, 260, -100), Vector3(120, 80, 140)))
	_camera.look_from(Vector3(0.5, 0.4, -0.77).normalized())
	await _frames(60)
	await _hold("3706")
	var want: Transform3D = _ldr([0, -302, 1, 0, 0, -1, 0, 1, 0, 1, 0, 0])
	var hole: JointSnap.End = _nearest_site(column, want)
	# The tip that comes out past the 1 x 16, where the file has it.
	var tip: Vector3 = Vector3.INF
	for end: JointSnap.End in JointSnap.ends_of(_library.mesh_for("3706")):
		var at: Vector3 = want * end.at
		if hole != null and at.distance_to(hole.at) < tip.distance_to(hole.at):
			tip = at
	if hole == null or hole.kind != "axle_hole" and hole.kind != "pin_hole":
		_check("the 1 x 16 has a hole to aim the axle at (%s)" % [hole.kind if hole else "none"], false)
		return
	# Aimed at the hole: through, its tip flush with the far face, 1 LDU
	# short of the file.
	var middle: Vector2 = _screen(hole.at)
	await _move(middle + Vector2(0, 1))
	await _move(middle)
	var flush: Transform3D = _builder.ghost_transform()
	_check("3706 aimed at the 1 x 16's hole: through it, flush with its far face, 1 LDU short of the file (ghost %s, the file %s)"
		% [_ldr_of(flush), _ldr_of(want)], _builder.is_on_joint() and _builder.can_place()
		and _axle_at(flush, want.origin - (tip - want.origin).normalized()))
	# Aimed where the file has its tip: pushed on through to there.
	var out: Vector2 = _screen(tip)
	await _move(out + Vector2(0, 1))
	await _move(out)
	var pushed: Transform3D = _builder.ghost_transform()
	_check("3706 aimed 1 LDU past the 1 x 16's far face: its tip pushed through to there, where the file has it (ghost %s)"
		% _ldr_of(pushed), _builder.is_on_joint() and _builder.can_place() and _axle_at(pushed, want.origin))
	# And on, an LDU a step, as the pointer goes along the axle's line.
	var steps: Array = []
	for ldu: float in [2.0, 4.0]:
		var further: Vector3 = tip + (tip - want.origin).normalized() * (ldu - 1.0)
		await _move(_screen(further))
		steps.append(snappedf(_builder.ghost_transform().origin.distance_to(flush.origin), 0.01))
	_check("3706 slid on along its line by the pointer, an LDU at a time: %s LDU past flush, wanted [2, 4]"
		% [steps], steps == [2.0, 4.0])
	var row: Dictionary = await _aim_and_put(out, false)
	var made: BrickWorld.Brick = _world.get_brick(int(row.get("id", 0))) if row.get("put") != null else null
	_check("3706 put down where its ghost stood, as the file has it (put %s)" % row.get("put"),
		made != null and _axle_at(made.transform, want.origin))
	await _shot("axle_through")


## Whether an axle at [param at] has its middle at [param middle], to 0.05
## LDU: an axle is the same end for end.
func _axle_at(at: Transform3D, middle: Vector3) -> bool:
	return at.origin.distance_to(middle) < 0.05


## A 1 x 1 round plate (6141) on its side on a light clip's ring (4081b), as
## 10159-1 has one: flush on the ring's face, its stud on the far side. The
## plane (5762-1) has its four 1 LDU proud of the ring and of each other, and
## each took a typed rest (docs/CADTASK.md section 11); 314 of the 325 such
## seats in the OMR's files are flush, 10 are 1 LDU proud, and 224 of 228
## round plates on another's stud on its side are flush. The seat stays
## flush; this holds it there.
func _round_on_ring() -> void:
	print("  a 1 x 1 round plate on its side on a light clip's ring, flush")
	_main.call("clear_model")
	_put_ldr("4081b", 15, [-30, -208, 30, 0, 0, -1, 0, 1, 0, 1, 0, 0])
	var want: Transform3D = _ldr([-10, -206, 18, 0, 0, 1, 1, 0, 0, 0, 1, 0])
	_camera.frame(AABB(Vector3(-50, 180, -60), Vector3(60, 50, 60)))
	_camera.look_from(Vector3(0.5, 0.45, 0.75).normalized())
	await _frames(60)
	await _hold("6141")
	_builder.held_face = BrickLattice.face_of(want.basis)
	_builder.held_rotation = BrickLattice.turns_about(want.basis, _builder.held_face)
	# At the ring's face: the plate's underside a stud's height out along
	# its own down, as a person points at the ring.
	var bounds: AABB = _library.mesh_for("6141").bounds
	var up: Vector3 = (want.basis * Vector3.UP).normalized()
	var under: Vector3 = want * Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	var point: Vector2 = _screen(under - up * 4.0)
	await _move(point + Vector2(0, 1))
	await _move(point)
	var ghost: Transform3D = _builder.ghost_transform()
	_check("6141 on the ring's face: flush, as 10159-1 has it (ghost %s, the file %s)"
		% [_ldr_of(ghost), _ldr_of(want)], _builder.has_preview() and _builder.can_place()
		and ghost.origin.distance_to(want.origin) < 0.05)
	await _shot("round_on_ring")


## walk180 (2026-10-23) held a door over a 1 x 4 x 6 frame and it stood
## beside the frame or on its studs wherever it pointed. Held over the
## opening, the barred door's ghost hangs shut on the frame's left hinge,
## where 71006-1 has its doors; over the right post, the smooth door on the
## right one, turned half round; a shutter over its window's side, where
## 6285-1 has it. Each put down where its ghost stood (JointSnap.hinges_of).
func _doors() -> void:
	print("  doors into their frames, a shutter onto its window")
	_main.call("clear_model")
	_put_ldr("60596", 15, [-60, -144, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_put_ldr("60596", 15, [60, -144, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_camera.frame(AABB(Vector3(-110, 0, -40), Vector3(220, 150, 80)))
	await _frames(40)
	for case: Array in [
			["60621", "60621 barred door over the left frame's opening", Vector3(-70, 72, 10),
				[-92, -144, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1], "door_ghost_left"],
			["60616b", "60616b smooth door over the right frame's right post", Vector3(96, 72, 10),
				[92, -144, 5, -1, 0, 0, 0, 1, 0, 0, 0, -1], "door_ghost_right"]]:
		await _hold(case[0])
		await _turn_to(Basis.IDENTITY)
		var want: Transform3D = _ldr(case[3])
		var point: Vector2 = _screen(case[2])
		await _move(point + Vector2(0, 1))
		await _move(point)
		_check("%s: its ghost hangs shut on the frame's hinge (%s, wanted %s; on %s; %s)" % [
			case[1], _ldr_of(_builder.ghost_transform()), _ldr_of(want), _builder.joint_words(),
			"may go" if _builder.can_place() else "red"], _builder.ghost_place() != null
			and _near(_builder.ghost_transform(), want, 0.05, 0.002) and _builder.can_place()
			and _builder.joint_words().begins_with("the hinge of"))
		await _shot(case[4])
		await _one(case[1], point, want, true)
	await _key(KEY_ESCAPE)
	await _shot("doors_put")

	_main.call("clear_model")
	_put_ldr("3853", 15, [0, -72, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1])
	_camera.frame(AABB(Vector3(-90, 0, -40), Vector3(180, 80, 80)))
	await _frames(40)
	await _hold("3856")
	await _turn_to(Basis.IDENTITY)
	var shutter: Transform3D = _ldr([-40, -72, -12, 0, 0, -1, 0, 1, 0, 1, 0, 0])
	var side: Vector2 = _screen(Vector3(-38, 36, 10))
	await _move(side + Vector2(0, 1))
	await _move(side)
	_check("3856 shutter over its window's left side: its ghost on the window's hinge, shut across it (%s, wanted %s; on %s)"
		% [_ldr_of(_builder.ghost_transform()), _ldr_of(shutter), _builder.joint_words()],
		_builder.ghost_place() != null and _near(_builder.ghost_transform(), shutter, 0.05, 0.002)
		and _builder.can_place())
	await _shot("shutter_ghost")
	await _one("3856 shutter on its window", side, shutter, true)


# -- under an overhang, onto a side stud -------------------------------------------


## A 1 x 1 plate aimed at a 2 x 8 plate's underside where it overhangs a
## brick, from a view low enough to see under it: it hangs under it, its top
## on the underside, and a click puts it there. Then from below the floor (6,
## From below), aimed up at the ground away from the model: never hung under
## the ground.
func _under_an_overhang() -> void:
	print("")
	print("  under an overhang")
	_main.call("clear_model")
	_put_at("3001", 4, Vector3(0, 24, 20))
	_put_at("3034", 1, Vector3(0, 32, 20))
	await _frames(3)
	await _hold("3024")
	await _turn_to(Basis.IDENTITY)
	# Close to the overhang, the eye 9 up and looking up at it: under the
	# plate's underside (24), over the floor the camera keeps above
	# (CadCamera.floor_at), so the underside is a band of the screen, not an
	# edge. The pointer in its middle, in under the plate's front edge.
	_camera.frame(AABB(Vector3(40, 0, 0), Vector3(60, 40, 60)), 1.0)
	await _look_level(Vector3(0.25, 0.0, 1.0), 9.0)
	var aim: Vector2 = _screen(Vector3(70, 24, 20))
	await _move(aim + Vector2(0, 1))
	await _move(aim)
	var aimed: bool = _builder.ghost_place() != null
	var at: Vector3 = _builder.ghost_transform().origin
	_check("aimed at the overhang's underside, the part hangs under it (top at %.1f, may go: %s)"
		% [at.y, _builder.can_place()], aimed and is_equal_approx(at.y, 24.0) and _builder.can_place())
	await _shot("under_overhang")
	var row: Dictionary = await _aim_and_put(aim, false)
	var made: BrickWorld.Brick = _world.get_brick(int(row.get("id", 0))) if row.get("put") != null else null
	_check("...and a click puts it there (%s)" % row.get("put"), made != null and bool(row.get("same", false))
		and is_equal_approx(made.transform.origin.y, 24.0))
	# From below the floor, at open ground.
	await _key(KEY_6)
	await create_timer(1.5).timeout
	await _frames(10)
	var below: Vector2 = _screen(Vector3(200, 0, 200))
	await _move(below + Vector2(0, 1))
	await _move(below)
	var ghost: Variant = _builder.ghost_place()
	var bottom: float = (_builder.ghost_transform() * _library.mesh_for("3024").bounds).position.y
	_check("from below the floor it never hangs under the ground (a ghost: %s, its foot at %.1f)"
		% [ghost != null, bottom], ghost == null or not _builder.can_place() or bottom >= -0.01)
	await _key(KEY_ESCAPE)
	await _key(KEY_0)
	await _frames(10)


## A 1 x 2 plate turned in hand (T and R) until its studs face out from a
## brick's side stud, aimed at that stud: a socket of it on the stud, room
## for it, flat against the face, and a click puts it there.
func _onto_a_side_stud() -> void:
	print("")
	print("  a plate onto a side stud")
	_main.call("clear_model")
	var brick_id: int = _put_at("87087", 15, Vector3(10, 24, 10))
	await _frames(3)
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	var mesh: Lbm.PartMesh = _library.mesh_for("87087")
	var stud: Variant = null
	var out := Vector3.ZERO
	for connector: Lbm.Connector in mesh.connectors:
		var axis: Vector3 = (brick.transform.basis * connector.axis).normalized()
		if connector.kind == "stud" and absf(axis.y) < 0.1:
			stud = brick.transform * connector.position
			out = axis
	_check("the brick with a stud on its side has one (%s, facing %s)" % [str(stud), out], stud != null)
	if stud == null:
		return
	await _hold("3023")
	# Looked at from the side the stud faces, level with it, as a person
	# turns the view to reach a side stud.
	_camera.frame(AABB(Vector3(-40, 0, -40), Vector3(100, 60, 100)), 1.0)
	await _look_level(out + Vector3(out.z, 0.0, -out.x) * 0.25, (stud as Vector3).y + 2.0)
	var aim: Vector2 = _screen(stud as Vector3 + out * 3.0)
	# Turned as a person turns it, R between rounds of T, till its studs face
	# out from the side stud and it fits there.
	var fits: bool = false
	var keys: int = 0
	for _r: int in 4:
		for _t: int in 4:
			var facing: Vector3 = BrickLattice.basis_for(_builder.held_face, _builder.held_rotation) * Vector3.UP
			if facing.dot(out) > 0.99:
				await _move(aim + Vector2(0, 1))
				await _move(aim)
				if _builder.ghost_place() != null and _builder.can_place():
					fits = true
					break
			await _key(KEY_T)
			keys += 1
		if fits:
			break
		await _key(KEY_R)
		keys += 1
	var placed: Transform3D = _builder.ghost_transform()
	var plate: Lbm.PartMesh = _library.mesh_for("3023")
	var on_stud: bool = false
	for socket: Vector2 in plate.sockets:
		var under: Vector3 = placed * Vector3(socket.x, plate.bounds.position.y, socket.y)
		var off: Vector3 = under - (stud as Vector3)
		off -= out * off.dot(out)
		if off.length() < 0.5:
			on_stud = true
	_check("a plate turned on its side (%d keys), aimed at the side stud, fits there" % keys, fits)
	_check("...with a socket on the stud", on_stud)
	_check("...flat against the face (%.1f LDU off it)" % absf((placed * Vector3(0, plate.bounds.position.y, 0)
		- (stud as Vector3)).dot(out)), absf((placed * Vector3(0, plate.bounds.position.y, 0)
		- (stud as Vector3)).dot(out)) < 4.5)
	await _shot("side_stud")
	var row: Dictionary = await _aim_and_put(aim, false) if fits else {}
	_check("...and a click puts it there, where its ghost stood (%s)" % row.get("put"),
		row.get("put") != null and bool(row.get("same", false)))
	await _key(KEY_ESCAPE)


## The view turned to look from [param way]'s side (level across the floor),
## tipped just so far that the eye stands [param height] over the floor, at
## the distance and on the focus the last framing gave.
func _look_level(way: Vector3, height: float) -> void:
	await _frames(2)
	var focus: Vector3 = _camera.get("_target_focus")
	var far: float = float(_camera.get("_target_distance"))
	var rise: float = clampf((height - focus.y) / maxf(far, 1.0), -0.99, 0.99)
	var flat: Vector3 = Vector3(way.x, 0.0, way.z).normalized() * sqrt(1.0 - rise * rise)
	_camera.look_from(flat + Vector3(0.0, rise, 0.0))
	await create_timer(1.5).timeout
	await _frames(10)
	print("    the eye at %s, looking at %s" % [_camera.global_transform.origin, focus])


func _put_at(part: String, colour: int, at: Vector3) -> int:
	var where := Transform3D(Basis.IDENTITY, at)
	var brick_id: int = _world.add_brick(part, colour, where)
	_builder.register(brick_id, part, where)
	return brick_id


func _one(name: String, at: Vector2, want: Variant = null, joint: bool = false) -> int:
	await _move(at + Vector2(0, 1))
	var row: Dictionary = await _aim_and_put(at, false)
	row["case"] = name
	if want != null:
		row["want"] = _ldr_of(want)
	_rows.append(row)
	if row.get("put") == null:
		_check("%s: a ghost that may go where it was aimed (%s)" % [name,
			"red" if row.get("ghost") != null else "no ghost"], false)
		return 0
	var ok: bool = bool(row["same"])
	if joint:
		ok = ok and bool(row["on_joint"])
	if want != null:
		ok = ok and _near(_world.get_brick(int(row["id"])).transform, want, 0.05, 0.002)
	_check("%s: put down where its ghost stood%s%s (ghost %s, put %s)" % [name,
		", on its joint" if joint else "", ", as the file has it" if want != null else "",
		row["ghost"], row["put"]], ok)
	return int(row["id"])


## The pointer moved to [param at] to the fraction of a pixel; the ghost
## read; the press and release sent in whole pixels, cut down, as a browser
## sends them. Undone after when [param undo].
func _aim_and_put(at: Vector2, undo: bool) -> Dictionary:
	await _move(at)
	var row: Dictionary = {"at": "%.2f,%.2f" % [at.x, at.y]}
	if _builder.ghost_place() == null or not _builder.can_place():
		row["ghost"] = _ldr_of(_builder.ghost_transform()) if _builder.ghost_place() != null else null
		row["put"] = null
		return row
	var shown: Transform3D = _builder.ghost_transform()
	row["ghost"] = _ldr_of(shown)
	row["on_joint"] = _builder.is_on_joint()
	var before: Dictionary = {}
	for brick: BrickWorld.Brick in _world.bricks():
		before[brick.id] = true
	await _click_whole(at)
	var made: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if not before.has(brick.id):
			made = brick
	if made == null:
		row["put"] = null
		return row
	row["id"] = made.id
	row["put"] = _ldr_of(made.transform)
	row["same"] = _near(made.transform, shown, 0.01, 0.0005)
	if undo:
		await _key(KEY_Z, true)
	return row


static func _near(a: Transform3D, b: Transform3D, place: float, turn: float) -> bool:
	if a.origin.distance_to(b.origin) > place:
		return false
	for n: int in 3:
		if (a.basis[n] - b.basis[n]).length() > turn:
			return false
	return true


# -- helpers --------------------------------------------------------------------------


func _hold(part: String) -> void:
	_main.call("_on_part_chosen", part)
	# Its shape is read when it is first taken.
	for _n: int in 600:
		if _library.mesh_for(part) != null:
			break
		await process_frame


## Turned to [param basis] by T and R, as a person turns a part in hand.
func _turn_to(basis: Basis) -> void:
	for _n: int in 6:
		if _builder.held_face == "up":
			break
		await _key(KEY_T)
	for _n: int in 4:
		if BrickLattice.basis_for(_builder.held_face, _builder.held_rotation) \
				.is_equal_approx(basis):
			break
		await _key(KEY_R)


func _site_of(brick_id: int, kind: String) -> JointSnap.End:
	for site: JointSnap.End in JointSnap.sites_in(_world, _library):
		if site.brick == brick_id and site.kind == kind:
			return site
	return null


## The end of [param brick_id] nearest any end of the part in hand placed
## at [param want]: the pin a plate's hole goes on.
func _nearest_site(brick_id: int, want: Transform3D) -> JointSnap.End:
	var mine: Array = JointSnap.ends_of(_library.mesh_for(_builder.held_part))
	var best: JointSnap.End = null
	var best_d: float = INF
	for site: JointSnap.End in JointSnap.sites_in(_world, _library):
		if site.brick != brick_id:
			continue
		for end: JointSnap.End in mine:
			var d: float = (want * end.at).distance_to(site.aimed(Vector3.ZERO, Vector3.FORWARD))
			if d < best_d:
				best_d = d
				best = site
	return best


func _top_of(brick_id: int) -> Vector3:
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	var box: AABB = brick.transform * _library.mesh_for(brick.part_id).bounds
	return Vector3(box.get_center().x, box.end.y, box.get_center().z)


func _ldr(v: Array) -> Transform3D:
	var packed := PackedFloat64Array()
	for x: Variant in v:
		packed.append(float(x))
	return LdrModel.to_transform(packed)


## A pose as an LDraw line has it: x y z, then the matrix by rows, rounded.
func _ldr_of(at: Transform3D) -> String:
	var numbers: PackedFloat64Array = LdrModel.from_transform(at)
	var words: PackedStringArray = []
	for n: int in numbers.size():
		words.append(String.num(numbers[n], 3 if n < 3 else 4))
	return " ".join(words)


func _put_ldr(part: String, colour: int, v: Array) -> int:
	var where: Transform3D = _ldr(v)
	var brick_id: int = _world.add_brick(part, colour, where)
	_builder.register(brick_id, part, where)
	return brick_id


func _screen(point: Vector3) -> Vector2:
	return _camera.unproject_position(point)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


## A move, to the fraction of a pixel, as a browser's pointermove is.
func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	Input.parse_input_event(event)
	await _frames(3)


func _click(at: Vector2) -> void:
	await _move(at)
	await _click_whole(at)


func _type(text: String) -> void:
	for n: int in text.length():
		var c: String = text[n]
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = OS.find_keycode_from_string(c.to_upper())
			event.unicode = c.unicode_at(0)
			event.pressed = down
			Input.parse_input_event(event)
			await process_frame
	await _frames(3)


## A press and a release in whole pixels, cut down, as a browser's
## mousedown and mouseup are: no move between.
func _click_whole(at: Vector2) -> void:
	var whole: Vector2 = _as_event(at).floor()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = whole
		event.global_position = whole
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(3)


func _key(code: Key, command: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		Input.parse_input_event(event)
		await process_frame
	await _frames(3)


func _shot(name: String) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path("res://shots/placing/%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)
	print("    picture: shots/placing/%s.png" % name)
