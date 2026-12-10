## Several parts held at once, as one thing.
##
## What Copy keeps, what Paste and Duplicate put in your hand, and what
## lifting a selection picks up. Before this a selection could be painted,
## nudged a stud at a time and deleted, and nothing else: there was no way
## to repeat a window, move a wall with the pointer, or turn anything once
## it was down. Every rival has all three, and a house is mostly the same
## few constructions over again.
##
## The parts are kept in a frame of their own whose origin is a stud
## centre or a stud corner, at the bottom of the group. That one choice is
## what keeps the whole thing on the studs: any whole number of studs along
## the ground and any quarter turn about either kind of point carries every
## stud of every part to another stud, so the group can go anywhere and
## turn any way without a single part ending a fraction off. A point
## halfway along a stud's edge would not: turned, the studs land between.
##
## It is put down the way one part is. The pointer names a stud, the group
## drops onto whatever is highest under any of its parts, and a side face
## pushes it out until its near edge touches the face rather than sinking
## into it.
class_name Carry
extends Node3D

const GHOST_SHADER := preload("res://src/render/ghost.gdshader")

## What Copy took, kept for as long as the app is open: a model opened
## after copying can still be pasted into, which is how a piece is moved
## from one model to another.
static var clipboard: Array = []
## The lights and views of each sub-model the clipboard's parts are in
## (BrickWorld.section_lines, by definition), as Copy found them: a paste
## puts them back where the model it lands in has none (Assemblies.lines_held).
static var clipboard_lines: Dictionary = {}
## And where the frame those are in stands for each copy copied, by its path
## (BrickWorld.section_frames), so a paste puts them where the copy it puts
## down stands (Assemblies.frames_held).
static var clipboard_frames: Dictionary = {}
## And what the copies copied whole hold that is not on the baseplate (parts
## on their way, parts the catalogue lacks: ModelStore._held_carried), each
## where it stands, so the copy a paste puts down holds them too.
static var clipboard_held: Array = []

var library: PartLibrary

## The parts held, each {part, color, at, group, pivot} with ``at`` in the
## carry's own frame (see the class note) and ``pivot`` where that frame
## was in the world when they were gathered.
var items: Array = []
## Quarter turns about the vertical, as R gives them.
var turns: int = 0
## Whether the parts came off the model (a move, which Escape undoes) or
## are a copy (which Escape simply puts away).
var lifted: bool = false
## Whose hand they are in: "" the person's, or the session whose call took
## them up (Builder.acting as they were held, AppTools._open_into). A call
## puts away only what it took up itself as it ends (Main.after_session_call).
## Taken from the hand by whatever was new in it since the call began, a paste
## the person held while a design was checked went with the call's end
## (tfqrev2 R4): the hand is the person's.
var by: String = ""
## Called when parts that came off the model are let go of without being put
## down ([method drop], or a copy taken up over them): Builder puts them back
## where they stood, still the model's (Builder._take_into_hand).
var let_go: Callable = Callable()
## Whether another copy stays in hand after one is put down: a clone and a
## duplicate (Ctrl-D) go on being put, as Studio's Clone does, until Esc or
## a right click, as a part from the bin always has; a paste and a move go
## once. Five window bays took ten clicks (docs/APP_UX.md, A6).
var repeats: bool = false
## What a paste carries of its sub-models' lights and views (clipboard_lines):
## put down, its step takes them (Builder._put_carried). Nothing else held
## carries any.
var lines: Dictionary = {}
## And the frame each is in (clipboard_frames).
var frames: Dictionary = {}
## And what its copies hold that is not on the baseplate (clipboard_held).
var held: Array = []
## A model brought into this one whole (ModelStore.held_from): its parts go
## down under the names they were read with, each in the step its author
## gave it, and each copy of a sub-model in it, by its path in hand, on in
## the step [member brought_units] says (the whole's after the model's
## last: Builder._bring_steps). [member brought_data] is what else it
## brings: its own copy's path ("root"), its steps' looks and its sections'
## file names (Builder._brought_down), and whether the model it goes into is
## someone else's file with no steps ("host_flat", Builder._bring_steps).
var brought: bool = false
var brought_units: Dictionary = {}
var brought_data: Dictionary = {}

var _ghost: Node3D
## The ghost's one material: its "valid" says whether the group fits.
var _materials: Array[ShaderMaterial] = []
## Collision cover of every item at turn n, framed at _reference: an array
## per turn of [part boxes per item], filled on first use.
var _covers: Dictionary = {}
var _frame: Transform3D = Transform3D.IDENTITY
var _valid: bool = false
var _aimed: bool = false
## Whether the one part carried was last aimed on by the joint it was picked
## up by (Builder.seat_carried): its frame is then any turn, not quarters
## about up, and its cover is its own where it goes.
var _posed: bool = false

## Where the cover is worked out from: a point of the same kind as the
## pivot (a stud centre or corner), on cell 0. Any other place the group
## can go is this one moved by whole cells.
var _reference := Vector3(10.0, 0.0, 10.0)


func _ready() -> void:
	_ghost = Node3D.new()
	_ghost.visible = false
	add_child(_ghost)


## The ghost drawn once while nothing is held, [param mesh] at no size at
## [param at], as its parts are drawn (one MultiMesh a surface, the ghost's
## material), so its programs are built before the first grab or paste needs
## them (LookWarm). Let go of after the frame unless something was taken up
## meanwhile, which builds a ghost of its own.
func warm(mesh: Mesh, at: Vector3) -> void:
	if mesh == null or not items.is_empty() or _ghost.visible:
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = 1
	multimesh.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.001), at))
	# The ghost's material, made as the first ghost makes it (no parts: the
	# ghost stays empty and hidden).
	if _materials.is_empty():
		_build_ghost()
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = multimesh
	drawn.material_override = _materials[0]
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drawn.custom_aabb = AABB(at - Vector3.ONE, Vector3.ONE * 2.0)
	var warming := Node3D.new()
	warming.add_child(drawn)
	add_child(warming)
	await RenderingServer.frame_post_draw
	warming.queue_free()


# -- what is held -----------------------------------------------------------


## The parts of these bricks, in a frame of their own, ready to hold, and
## the line each was read from. [param lifting]: each with its id, as
## "brick", for a lift, which puts down the parts themselves, moved
## (Builder._put_carried).
##
## [param as_built]: each where it stands in the model as built
## (BrickWorld.home_of), for a copy that leaves the model: Copy, which
## another tab, another program and a paste later take, and a sub-assembly
## kept on a shelf. Taken where they stood, a Copy of 10179-1 with Upper
## part out carried its 183 parts pulled away as the model's own shape
## (sectreview F2). A lift and a duplicate beside take each where it is
## shown, as they go down beside what the person sees.
static func gather(world: BrickWorld, from: PartLibrary,
		ids: Array, lifting: bool = false, as_built: bool = false) -> Array:
	var placed: Array = []
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = world.get_brick(brick_id)
		if brick != null and from.mesh_for(brick.part_id) != null:
			var item: Dictionary = {"part": brick.part_id, "color": brick.color_code,
				"at": world.home_of(brick) if as_built else brick.transform,
				"group": brick.group, "unit": brick.unit,
				"step": brick.step, "origin": brick.origin}
			if lifting:
				item["brick"] = brick_id
			placed.append(item)
	return framed(placed, from)


## Parts given where they stand in the model ({part, color, at, ...}, ``at``
## in the world), each put in a frame of their own about their pivot
## ([method pivot_of]), with the pivot kept as ``pivot``, and where it stood
## when it was first gathered as ``was`` (what [method moved] measures
## from, however it is turned, typed or framed again since).
static func framed(placed: Array, from: PartLibrary) -> Array:
	if placed.is_empty():
		return []
	var box := AABB()
	var first: bool = true
	for item: Dictionary in placed:
		var part: Lbm.PartMesh = from.mesh_for(str(item["part"]))
		if part == null:
			continue
		var here: AABB = ((item["at"] as Transform3D) * part.bounds).abs()
		box = here if first else box.merge(here)
		first = false
	var pivot: Vector3 = _pivot_in(box)
	var out: Array = []
	for item: Dictionary in placed:
		var at: Transform3D = item["at"]
		var mine: Dictionary = item.duplicate()
		mine["at"] = Transform3D(at.basis, at.origin - pivot)
		mine["pivot"] = pivot
		if not mine.get("was") is Transform3D:
			mine["was"] = at
		out.append(mine)
	return out


## The point nearest the middle of these bricks that they can turn about
## and stay on the studs, at their bottom.
##
## Stud centres are at odd multiples of 10 LDU across the ground (see
## BrickLattice.snap_to_studs) and stud corners at multiples of 20; either
## serves, and the nearer is taken, so a 2 x 4 turns about its own middle.
## The bottom is kept to a whole cell so that moving the frame by whole
## cells moves every cover exactly.
static func pivot_of(bricks: Array, from: PartLibrary) -> Vector3:
	var box := AABB()
	var first: bool = true
	for brick: BrickWorld.Brick in bricks:
		var part: Lbm.PartMesh = from.mesh_for(brick.part_id)
		if part == null:
			continue
		var here: AABB = (brick.transform * part.bounds).abs()
		box = here if first else box.merge(here)
		first = false
	return _pivot_in(box)


static func _pivot_in(box: AABB) -> Vector3:
	var middle: Vector3 = box.get_center()
	var flat := Vector2(middle.x, middle.z)
	var centre := Vector2(_on_phase(middle.x, 10.0), _on_phase(middle.z, 10.0))
	var corner := Vector2(_on_phase(middle.x, 0.0), _on_phase(middle.z, 0.0))
	var best: Vector2 = centre if flat.distance_to(centre) < flat.distance_to(corner) - 0.01 \
		else corner
	return Vector3(best.x, round(box.position.y / BrickLattice.CELL) * BrickLattice.CELL, best.y)


## The nearest of the points a whole number of studs from ``phase``.
static func _on_phase(value: float, phase: float) -> float:
	return round((value - phase) / BrickLattice.STUD) * BrickLattice.STUD + phase


## Whether a pivot is a stud centre (10) or a stud corner (0).
static func phase_of(pivot: Vector3) -> float:
	return 0.0 if is_zero_approx(fposmod(pivot.x, BrickLattice.STUD)) else 10.0


## Take these parts in hand.
func hold(parts: Array, came_off_the_model: bool) -> void:
	# A copy (a paste, a duplicate, a model put in whole) taken in hand: what
	# is lifted off the model goes back where it stood first, a figure or a
	# part lifted by X as a selection carried (Builder's let_go).
	if not came_off_the_model and let_go.is_valid():
		let_go.call()
	items = parts.duplicate(true)
	turns = 0
	lifted = came_off_the_model
	by = Builder.acting
	lines = {}
	frames = {}
	held = []
	brought = false
	brought_units = {}
	brought_data = {}
	_pinned = false
	_posed = false
	_base = []
	var phase: float = phase_of(items[0].get("pivot", Vector3(10, 0, 10))) \
		if not items.is_empty() else 10.0
	_reference = Vector3(phase, 0.0, phase)
	_covers.clear()
	_aimed = false
	_valid = false
	_build_ghost()


## Let go of whatever is held, without putting it anywhere: parts lifted off
## the model go back where they stood ([member let_go]).
func drop() -> void:
	if lifted and let_go.is_valid():
		let_go.call()
	items = []
	lifted = false
	by = ""
	repeats = false
	lines = {}
	frames = {}
	held = []
	brought = false
	brought_units = {}
	brought_data = {}
	_pinned = false
	_posed = false
	_base = []
	_covers.clear()
	_aimed = false
	_valid = false
	if _ghost != null:
		_ghost.visible = false
		for child: Node in _ghost.get_children():
			_ghost.remove_child(child)
			child.free()


func is_holding() -> bool:
	return not items.is_empty()


func turn(by: int) -> void:
	turns = posmod(turns + by, 4)
	if _ghost != null:
		_ghost.transform = _frame_at(_frame.origin)


func count() -> int:
	return items.size()


## The parts in hand turned by [param turn] about where they turn round
## (R's quarters with it), and framed again from where that leaves them,
## so the group still stands on a stud point at its bottom: what had no
## room to turn on the model comes into hand turned (EditVerbs.turn_by).
func reshape(turn: Basis) -> void:
	var pivot: Vector3 = items[0].get("pivot", Vector3.ZERO) if not items.is_empty() \
		else Vector3.ZERO
	# The turn made square, not each part (show_moved).
	var about := Transform3D((turn * Basis(Vector3.UP, turns * PI * 0.5)).orthonormalized(), pivot)
	var placed: Array = []
	for item: Dictionary in items:
		var mine: Dictionary = item.duplicate()
		mine["at"] = about * (item["at"] as Transform3D)
		placed.append(mine)
	var keep: bool = repeats
	hold(framed(placed, library), lifted)
	repeats = keep


# -- typed: held where it is, moved by a number --------------------------------


## While a number is typed (TypedEntry) the group stays where its ghost was
## when the typing began, whatever the pointer does: its frame is kept, and
## the parts are moved inside it by what is typed. These are the parts as
## they were then.
var _pinned: bool = false
var _base: Array = []


## Keep the group where its ghost stands now. False when it stands nowhere.
func pin() -> bool:
	if not is_aimed():
		return false
	_pinned = true
	_base = items.duplicate(true)
	return true


func is_pinned() -> bool:
	return _pinned


## The parts as held before anything was typed: what goes back in hand for
## the next copy.
func base_items() -> Array:
	return _base if _pinned else items


## What is in hand is a model brought in whole ([param held], ModelStore
## .held_from's): put down, it goes in as read ([member brought]), with its
## sub-models' own lines and their frames, and what it holds that is not
## shown.
func bring(held: Dictionary) -> void:
	brought = true
	brought_units = held["units"]
	brought_data = {"root": held["root"], "looks": held["looks"], "files": held["files"],
		"host_flat": bool(held.get("host_flat", false)),
		"steps_saved": bool(held.get("steps_saved", false))}
	lines = held["lines"]
	frames = held["frames"]
	self.held = held["held"]


## Stop keeping it: the ghost follows the pointer again, the parts as they
## were before the typing.
func unpin() -> void:
	if not _pinned:
		return
	_pinned = false
	items = _base
	_base = []
	_covers.clear()
	_build_ghost()
	_aimed = false
	_valid = false


## The group, kept where it was pinned, moved in the world by [param by]
## (turned about any point, moved any amount, to the thousandth of an LDU):
## shown there, and whether it may go down there. Its covers are worked out
## for the parts where they now are, and moved by whole cells to the frame
## as an aimed group's are, so a part off the lattice is as exact here.
func show_moved(by: Transform3D, lattice: BrickLattice, builder: Builder) -> bool:
	if not _pinned:
		return false
	var inside: Transform3D = _frame.affine_inverse() * by * _frame
	# The move made square, not each part: a part keeps the turn its file
	# gave it, rounded as the file has it (10030's 0.951/0.308). Squared,
	# every part of a copy moved by a number moved by a different turn, the
	# copy's line could not say it, and each of its parts' lines was
	# rewritten in every copy of its sub-model (exactsave).
	var move := Transform3D(inside.basis.orthonormalized(), inside.origin)
	items = []
	for item: Dictionary in _base:
		var mine: Dictionary = item.duplicate()
		var at: Transform3D = move * (item["at"] as Transform3D)
		mine["at"] = Builder._tidy(at, BrickLattice.is_square_to_grid(at.basis))
		items.append(mine)
	_covers.clear()
	_build_ghost()
	_stand(lattice, builder)
	return _valid


## Put the group back where it was lifted from, its ghost there: where a
## selection turned on the model is taken into hand to type its turn.
func stand_where_lifted(lattice: BrickLattice, builder: Builder) -> void:
	if items.is_empty():
		return
	turns = 0
	_frame = _frame_at(items[0].get("pivot", _reference))
	_stand(lattice, builder)


## Whether the group would fit with its frame moved by [param by] (LDU, the
## frame unturned), on or over the floor and in nothing: asked of the
## lattice alone, no ghost drawn, so a copy put down beside what it copies
## can be tried at many places in a frame (Builder.put_copy_beside).
func fits_moved(by: Vector3, lattice: BrickLattice, builder: Builder) -> bool:
	var covers: Array = _covers_for(builder)
	var whole: PackedInt32Array = covers[1]
	var origin: Vector3 = _frame.origin + by
	var shift := Vector3i(
		roundi((origin.x - _reference.x) / BrickLattice.CELL),
		roundi(origin.y / BrickLattice.CELL),
		roundi((origin.z - _reference.z) / BrickLattice.CELL))
	return not whole.is_empty() and _lowest(whole) + shift.y >= Builder.GROUND_CELL \
		and not _meets_model(lattice, whole, covers, shift, builder)


## The frame moved by [param by] and the ghost shown there: where
## [method placements] then puts it.
func stand_moved(by: Vector3, lattice: BrickLattice, builder: Builder) -> void:
	_frame.origin += by
	_stand(lattice, builder)


## Whether the group's cover [param whole] moved [param shift] cells meets
## anything on the model. Parts lifted off it are the hand's, and the cells
## they stood in are theirs to go back into; a copy's are not, and the cells
## of whatever is in hand stay in its way (BrickLattice.hand_free).
##
## Where a section out goes back to is asked as the parts carried go
## (BrickLattice.kept_met): lifted, each by its own membership of a section
## out, entered or not, the whole asked once for each section among them; a
## copy, a paste or a model
## put in whole goes into the sub-assembly being edited where Builder puts it
## there (_put_carried: brought whole, or each copy named into it by
## copy_group), and else is a sub-assembly of its own.
##
## [param world]: whether the parts standing on the model are asked too; not
## where the group was dropped onto the highest of them under it (_aim).
func _meets_model(lattice: BrickLattice, whole: PackedInt32Array, covers: Array,
		shift: Vector3i, builder: Builder, world: bool = true) -> bool:
	# The sections out what is carried goes back with, each asked once: lifted,
	# each part its own; else the one the sub-assembly being edited is in.
	var joins: Array = [""]
	if lifted:
		if lattice.kept_now().size() >= 4:
			var ids: Array = []
			for item: Dictionary in items:
				ids.append(int(item.get("brick", 0)))
			joins = lattice.sections_of(ids)
	elif brought or builder.copy_group.is_valid():
		joins = [builder.joins_section(builder.place_group)]
	var was_free: bool = lattice.hand_free
	lattice.hand_free = lifted
	var meets: bool = false
	for section: String in joins:
		if lattice.collides_moved(whole, covers[3], covers[4], shift, section, world):
			meets = true
			break
	lattice.hand_free = was_free
	return meets


## Whether the group fits where its frame is now, and its ghost shown there.
func _stand(lattice: BrickLattice, builder: Builder) -> void:
	var covers: Array = _covers_for(builder)
	var whole: PackedInt32Array = covers[1]
	var shift := Vector3i(
		roundi((_frame.origin.x - _reference.x) / BrickLattice.CELL),
		roundi(_frame.origin.y / BrickLattice.CELL),
		roundi((_frame.origin.z - _reference.z) / BrickLattice.CELL))
	_valid = not whole.is_empty() and _lowest(whole) + shift.y >= Builder.GROUND_CELL \
		and not _meets_model(lattice, whole, covers, shift, builder)
	_aimed = true
	_show_at(_frame, _valid)


## The box round the parts as they stood when pinned, moved in the world
## by [param by].
func bounds_moved(by: Transform3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for item: Dictionary in base_items():
		var part: Lbm.PartMesh = library.mesh_for(str(item["part"]))
		if part == null:
			continue
		var here: AABB = ((by * _frame * (item["at"] as Transform3D)) * part.bounds).abs()
		box = here if first else box.merge(here)
		first = false
	return box


## Where the group turns round in the world: its frame's origin.
func pivot() -> Vector3:
	return _frame.origin


# -- aiming -----------------------------------------------------------------


## Where the group would go for a ray from the camera, and whether it can.
## Returns the brick under the pointer, as the builder's own aim does.
func aim(lattice: BrickLattice, builder: Builder, origin: Vector3,
		direction: Vector3) -> int:
	if items.is_empty():
		return 0
	# Asked again with nothing changed (the pointer still, a frame after a
	# paste aimed it): as it was. Each look at a group as big as Orthanc
	# is a quarter of a second.
	var asked: Array = [origin, direction, turns, lattice.revision, builder.snap_across,
		_pinned, builder.grip_stamp()]
	if asked == _last_asked and _aimed:
		return _last_hit
	_last_asked = asked
	_last_hit = _aim(lattice, builder, origin, direction)
	return _last_hit


## What [method aim] was last asked, and what it said.
var _last_asked: Array = []
var _last_hit: int = 0


func _aim(lattice: BrickLattice, builder: Builder, origin: Vector3,
		direction: Vector3) -> int:
	var lap: int = Time.get_ticks_usec()
	var hit: BrickLattice.Hit = lattice.raycast(origin, direction)
	FrameLaps.add(&"hand.ray", lap)
	# Kept where it is while a number is typed.
	if _pinned:
		return hit.brick_id
	# One part dragged off the model alone: on by the joint it was picked up
	# by, where something it points at takes that joint (grabseat).
	_posed = false
	var seat: Variant = builder.seat_carried(str(items[0]["part"]), origin, direction, hit) \
		if lifted and items.size() == 1 else null
	if seat != null:
		_posed = true
		_frame = (seat[0] as Transform3D) * (items[0]["at"] as Transform3D).affine_inverse()
		_valid = bool(seat[1])
		_aimed = true
		_show_at(_frame, _valid)
		return int(seat[2])
	var target: Vector3
	if hit.is_valid():
		target = BrickLattice.to_ldu(hit.adjacent())
	else:
		var ground := Plane(Vector3.UP, Builder.GROUND_CELL * BrickLattice.CELL)
		var landing: Variant = ground.intersects_ray(origin, direction)
		if landing == null:
			_ghost.visible = false
			_aimed = false
			_valid = false
			return 0
		target = landing
	var covers: Array = _covers_for(builder)
	var whole: PackedInt32Array = covers[1]
	if whole.is_empty():
		# Nothing with a shape yet: parts still on their way over the
		# network have no cover to stand on anything with.
		_ghost.visible = false
		_aimed = false
		_valid = false
		return hit.brick_id
	var at := Vector3(_on_phase(target.x, _reference.x), 0.0,
		_on_phase(target.z, _reference.z))
	# A finer snap than a stud, from the toolbar: whole steps from where
	# it was, rather than whole studs.
	if builder.snap_across < BrickLattice.STUD - 0.01:
		var step: float = builder.snap_across
		at = Vector3(_reference.x + snappedf(target.x - _reference.x, step), 0.0,
			_reference.z + snappedf(target.z - _reference.z, step))

	# Against a wall, out from it until the near edge meets the face.
	# Centred on the cell beside the face, a group wider than a stud
	# would be half inside the wall and refused for it.
	if hit.is_valid() and hit.normal.y == 0:
		at = _out_from(at, covers[3], hit)

	var shift := Vector3i(
		roundi((at.x - _reference.x) / BrickLattice.CELL), 0,
		roundi((at.z - _reference.z) / BrickLattice.CELL))
	# Down onto whatever is highest under any of its parts: asked of its
	# footing, which rests as the whole does.
	lap = Time.get_ticks_usec()
	var rise: int = _rise(lattice, covers, shift.x, shift.z)
	FrameLaps.add(&"hand.rise", lap)
	# A side face keeps the height it implies, as a single part does, to
	# the plate: a whole group two LDU off every course reads as a fault.
	# Not in Simple, where it rests on what is under it (Builder.stands_only).
	if hit.is_valid() and hit.normal.y == 0 and not builder.stands_only:
		var level: int = BrickLattice._floor_div(hit.adjacent().y,
			BrickLattice.CELLS_PER_PLATE) * BrickLattice.CELLS_PER_PLATE
		rise = maxi(rise, level - int(covers[7]))
	# Never down a stud past its foot, where a cover under it stops short of
	# its top (a cone's): asked of the parts it rests on, whole cells up.
	var trial: Transform3D = _frame_at(Vector3(at.x, rise * BrickLattice.CELL, at.z))
	lap = Time.get_ticks_usec()
	var lift: float = builder.held_lift(covers[8], trial, items)
	FrameLaps.add(&"hand.lift", lap)
	if lift > 0.0:
		rise += ceili((lift - 0.01) / BrickLattice.CELL)
	shift.y = rise

	_frame = _frame_at(Vector3(at.x, rise * BrickLattice.CELL, at.z))
	# Dropped from above onto the highest thing under every one of its
	# columns (the rise), the group meets nothing standing on the model: every
	# box of the model under a column of it is at or under the bottom of the
	# lowest of its boxes there. Only the hand's own parts and the places
	# sections out go back to are left to ask, unless a box of it is empty
	# along an axis, which the footing's columns do not answer for.
	lap = Time.get_ticks_usec()
	_valid = not _meets_model(lattice, whole, covers, shift, builder, covers[6] == null)
	FrameLaps.add(&"hand.room", lap)
	_aimed = true
	_show_at(_frame, _valid)
	return hit.brick_id


## The ghost shown at [param frame], fitting or red, told only what changed:
## a value written again unchanged draws a frame (IdleDraw), and a move of
## the pointer within a stud leaves the group where it was. In software each
## frame drawn was the whole model's (bigdrag).
func _show_at(frame: Transform3D, valid: bool) -> void:
	if _ghost.transform != frame:
		_ghost.transform = frame
	if not _ghost.visible:
		_ghost.visible = true
	_set_valid(valid)


## The ghost's materials told whether it fits, when that changed.
func _set_valid(valid: bool) -> void:
	if valid == _drawn_valid:
		return
	_drawn_valid = valid
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("valid", valid)


## What the ghost's materials were last told ([method _set_valid]): null until
## they are, as a ghost built afresh tells them itself.
var _drawn_valid: Variant = null


## Pushed out of the face it was aimed at by whole studs, far enough that
## nothing of it is on the wall's side of the face: read off the bound of
## its boxes, [param bound].
func _out_from(at: Vector3, bound: PackedInt32Array,
		hit: BrickLattice.Hit) -> Vector3:
	var axis: int = 0 if hit.normal.x != 0 else 2
	var way: int = hit.normal.x if axis == 0 else hit.normal.z
	# The face, in cells: the near side of the cell beside it.
	var face: int = hit.adjacent()[axis] if way > 0 else hit.adjacent()[axis] + 1
	var offset: int = roundi((at[axis] - _reference[axis]) / BrickLattice.CELL)
	var lo: int = bound[axis] + offset
	var hi: int = bound[axis + 3] + offset
	var past: int = (face - lo) if way > 0 else (hi - face)
	if past <= 0:
		return at
	var studs: int = ceili(float(past) / BrickLattice.CELLS_PER_STUD)
	var out: Vector3 = at
	out[axis] += way * studs * BrickLattice.STUD
	return out


## How far, in cells, the footing in [param covers] ([method _covers_for])
## moved [param by_x], [param by_z] rises to rest on what is under it
## (BrickLattice.rise_onto), asked of it as laid out in hand where it can be.
static func _rise(lattice: BrickLattice, covers: Array, by_x: int, by_z: int) -> int:
	if covers[6] != null:
		return lattice.rise_footing(covers[6], Builder.GROUND_CELL, by_x, by_z)
	return lattice.rise_onto(covers[2], Builder.GROUND_CELL, by_x, by_z)


static func _lowest(packed: PackedInt32Array) -> int:
	var lo: int = 1 << 30
	var n: int = 0
	while n < packed.size():
		lo = mini(lo, packed[n + 1])
		n += 6
	return lo


func _frame_at(origin: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turns * PI * 0.5), origin)


## For the current turn, at _reference, worked out once per turn: [each
## item's cover, all of them together, their footing (the lowest box over
## each run of columns, which rests where all of them do: what
## BrickLattice.rise_onto reads of them), their bound, whether none of them
## is empty along an axis, the items the footing is of, the footing laid out
## by its columns (BrickLattice.Footing; null where a box is empty along an
## axis), the lowest cell, and the holes of the items the footing is of
## (Builder.held_holes)]. The bound and the two after it are what every aim
## asked of all the boxes again, a quarter of a second a move for all of
## Orthanc in hand (bigmodels, 2026-10-30).
func _covers_for(builder: Builder) -> Array:
	if _covers.has(turns):
		return _covers[turns]
	var frame: Transform3D = _frame_at(_reference)
	var each: Array = []
	var whole := PackedInt32Array()
	var owner := PackedInt32Array()     ## each box's item
	for k: int in items.size():
		var item: Dictionary = items[k]
		var packed: PackedInt32Array = builder.boxes_for(
			library.mesh_for(str(item["part"])), frame * (item["at"] as Transform3D))
		each.append(packed)
		whole.append_array(packed)
		for _box: int in packed.size() / 6:
			owner.append(k)
	var lowest: Dictionary = {}
	var lowest_of: Dictionary = {}      ## key -> the item whose box it is
	var n: int = 0
	while n < whole.size():
		var key := Vector4i(whole[n], whole[n + 2], whole[n + 3], whole[n + 5])
		if whole[n + 1] < int(lowest.get(key, 1 << 30)):
			lowest[key] = whole[n + 1]
			lowest_of[key] = owner[n / 6]
		n += 6
	var footing := PackedInt32Array()
	footing.resize(lowest.size() * 6)
	n = 0
	for key: Vector4i in lowest:
		var bottom: int = lowest[key]
		footing[n] = key.x
		footing[n + 1] = bottom
		footing[n + 2] = key.y
		footing[n + 3] = key.z
		footing[n + 4] = bottom + 1
		footing[n + 5] = key.w
		n += 6
	var under: Dictionary = {}
	for key: Vector4i in lowest_of:
		under[lowest_of[key]] = true
	var resting := PackedInt32Array(under.keys())
	var plain: bool = BrickLattice._plain(whole)
	# Laid out once in hand, what every move asks (perfdrag): the footing by
	# its columns, the holes the parts it is of take studs by, and the lowest
	# cell. Each move asked all of them of the model again, 34 to 68 ms a
	# move with a sub-assembly of 362 to 963 parts in hand (perfmap).
	var laid: BrickLattice.Footing = BrickLattice.Footing.new(footing) if plain else null
	if laid != null:
		# The four ways a move snapped to the studs (whole studs from
		# _reference, ten cells) falls across the column buckets, worked out
		# now, not on the move that first meets each.
		for px: int in [0, BrickLattice.CELLS_PER_STUD]:
			for pz: int in [0, BrickLattice.CELLS_PER_STUD]:
				laid.reached(px, pz)
	var all: Array = [each, whole, footing, BrickLattice._bound_of(whole), plain, resting,
		laid, _lowest(whole), builder.held_holes(items, resting, frame)]
	_covers[turns] = all
	return all


func is_aimed() -> bool:
	return _aimed and _ghost != null and _ghost.visible


## Whether the one part carried is aimed on by the joint it was picked up by:
## R turns it about that joint, not about up (Builder.rotate_held).
func is_posed() -> bool:
	return _posed and _aimed


func can_place() -> bool:
	return is_aimed() and _valid


## The ghost red where another copy of the sub-assembly being edited has no
## room for what it would lay (Builder._ask_copies), though nothing here is in
## its way; drawn as it fits again where [param red] is false.
func copies_red(red: bool) -> void:
	_set_valid(_valid and not red)


func hide_ghost() -> void:
	_aimed = false
	_valid = false
	if _ghost != null:
		_ghost.visible = false


## Where each part goes if put down now: [{part, color, at, group, unit,
## step, origin}] in the world, and the cover each occupies. The copy a part was in
## goes with it: without it a part moved in a sub-model's second copy went
## into its first, and one duplicated inside a copy within another into a
## new copy of the outermost (keeptext2).
## How the parts held are moved from where they were gathered to where
## [method placements] puts them now: where the first is put against where
## it stood when gathered (``was``), the group moved as one. What a paste's
## and a move's sub-model lines are carried by (Assemblies.lines_pasted,
## frames_carried). Up to 2026-11-11 it was the carry's frame after the pivot
## alone, and missed what a typed move or a turn did to the parts inside it:
## a moved copy's light stayed where it had been (lights_probe, pcfix).
func moved() -> Transform3D:
	if items.is_empty():
		return Transform3D.IDENTITY
	var first: Dictionary = items[0]
	if first.get("was") is Transform3D:
		return _frame * (first["at"] as Transform3D) * (first["was"] as Transform3D).affine_inverse()
	var pivot: Vector3 = first["pivot"] if first.get("pivot") is Vector3 else Vector3.ZERO
	return _frame * Transform3D(Basis.IDENTITY, -pivot)


## Whether the group, where it was last aimed, stands on the ground: its
## lowest cell on the floor's, on no part (AppTools._into_spot). Its parts'
## drawn bottoms say less: a tyre's is a little over the floor it stands on.
func stands_on_ground(builder: Builder) -> bool:
	var covers: Array = _covers_for(builder)
	var whole: PackedInt32Array = covers[1]
	if _posed:
		whole = (placements(builder)[0] as Dictionary)["boxes"]
		return _aimed and not whole.is_empty() and _lowest(whole) == Builder.GROUND_CELL
	return _aimed and not whole.is_empty() \
		and int(covers[7]) + roundi(_frame.origin.y / BrickLattice.CELL) == Builder.GROUND_CELL


## Whether the group as aimed stands on what is under it: its footing no
## higher over the highest surface under it (BrickLattice.rise_onto, the
## cells it stood in free to it) than a stud's stop lifts it, [constant
## RESTS_SLACK] cells. Posed on a joint, held there. What Simple offers a
## dragged brick on (SimpleLayer._offered): a group put beside a side face at
## its height stood a plate or more in the air.
func rests(builder: Builder) -> bool:
	if not _aimed or _posed:
		return true
	var covers: Array = _covers_for(builder)
	var lattice: BrickLattice = builder.lattice
	var was_free: bool = lattice.hand_free
	lattice.hand_free = true
	var rest: int = _rise(lattice, covers,
		roundi((_frame.origin.x - _reference.x) / BrickLattice.CELL),
		roundi((_frame.origin.z - _reference.z) / BrickLattice.CELL))
	lattice.hand_free = was_free
	return roundi(_frame.origin.y / BrickLattice.CELL) <= rest + RESTS_SLACK


## Cells a group may stand over the surface under it and still rest: a
## cone's or a dome's stud stop lifts what goes on it 4 or 6 LDU
## (Builder.stud_feet_lift); a plate in the air is 4 cells.
const RESTS_SLACK := 3


func placements(builder: Builder) -> Array:
	var covers: Array = _covers_for(builder)
	var shift := Vector3i(
		roundi((_frame.origin.x - _reference.x) / BrickLattice.CELL),
		roundi(_frame.origin.y / BrickLattice.CELL),
		roundi((_frame.origin.z - _reference.z) / BrickLattice.CELL))
	var out: Array = []
	for n: int in items.size():
		var item: Dictionary = items[n]
		out.append({
			"part": item["part"], "color": item["color"],
			"group": item.get("group", ""),
			"unit": item.get("unit", ""),
			"step": item.get("step", -1),
			"origin": item.get("origin", ""),
			"brick": int(item.get("brick", 0)),
			"at": _frame * (item["at"] as Transform3D),
			"boxes": builder.boxes_for(library.mesh_for(str(item["part"])),
				_frame * (item["at"] as Transform3D)) if _posed
				else BrickLattice.moved_by(covers[0][n], shift),
		})
	return out


# -- the ghost --------------------------------------------------------------


## The group drawn as instances, a MultiMesh for each surface of each part
## and every part's colour its instance's, in the carry's own frame:
## turning it is a change of transform, not a rebuild.
##
## A node per part was the obvious way, and a whole floor of a building
## duplicated is several hundred draw calls following the pointer. One
## mesh made of every part's triangles was the next, and copying them
## (SurfaceTool.append_from, which reads each part's arrays back off the
## graphics card) held the window 4.3 s for a paste of all of Orthanc
## (bigmodels, 2026-10-30). The model itself is drawn as instances
## (BrickWorld), with a draw call for each part's surface, not each part.
func _build_ghost() -> void:
	for child: Node in _ghost.get_children():
		_ghost.remove_child(child)
		child.free()
	if _materials.is_empty():
		var material := ShaderMaterial.new()
		material.shader = GHOST_SHADER
		material.set_shader_parameter("instanced", true)
		material.set_shader_parameter("linearise", BrickWorld._linearise_colors())
		_materials.append(material)
	_materials[0].set_shader_parameter("valid", true)
	_drawn_valid = true
	# Surface mesh -> [mesh, where each instance is, its colour].
	var batches: Dictionary = {}
	var box := AABB()
	var first: bool = true
	for item: Dictionary in items:
		var part: Lbm.PartMesh = library.mesh_for(str(item["part"]))
		if part == null:
			continue
		var at: Transform3D = item["at"]
		var here: AABB = (at * part.bounds).abs()
		box = here if first else box.merge(here)
		first = false
		for s: int in part.surface_count():
			var code: int = part.surface_colors[s] if s < part.surface_colors.size() \
				else Lbm.COLOR_INHERIT
			if code == Lbm.COLOR_INHERIT:
				code = int(item["color"])
			var colour: PartLibrary.BrickColor = library.color(code)
			var mesh: ArrayMesh = part.surfaces[s]
			var batch: Array = batches.get(mesh, [])
			if batch.is_empty():
				batch = [mesh, [], []]
				batches[mesh] = batch
			(batch[1] as Array).append(at)
			(batch[2] as Array).append(colour.shown if colour != null else Color.WHITE)
	for batch: Array in batches.values():
		var places: Array = batch[1]
		var colours: Array = batch[2]
		# Laid out as MultiMesh.buffer is: a transform's three rows, a colour.
		var floats := PackedFloat32Array()
		floats.resize(places.size() * 16)
		for n: int in places.size():
			var at: Transform3D = places[n]
			var b: Basis = at.basis
			var shown: Color = colours[n]
			var o: int = n * 16
			floats[o] = b.x.x
			floats[o + 1] = b.y.x
			floats[o + 2] = b.z.x
			floats[o + 3] = at.origin.x
			floats[o + 4] = b.x.y
			floats[o + 5] = b.y.y
			floats[o + 6] = b.z.y
			floats[o + 7] = at.origin.y
			floats[o + 8] = b.x.z
			floats[o + 9] = b.y.z
			floats[o + 10] = b.z.z
			floats[o + 11] = at.origin.z
			floats[o + 12] = shown.r
			floats[o + 13] = shown.g
			floats[o + 14] = shown.b
			floats[o + 15] = 1.0
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = batch[0]
		multimesh.instance_count = places.size()
		multimesh.buffer = floats
		var drawn := MultiMeshInstance3D.new()
		drawn.multimesh = multimesh
		drawn.material_override = _materials[0]
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The hand's layer: a drag on a slow device draws it alone each frame,
		# over a picture of the model without it (HandFreeze).
		drawn.layers = HandFreeze.HAND_LAYER
		# A part's surface carries its own box (Lbm), which the MultiMesh
		# would measure from: the group's, so it is not culled away.
		drawn.custom_aabb = box
		_ghost.add_child(drawn)
	_ghost.visible = false


# -- the clipboard as LDraw -------------------------------------------------


## The held parts as LDraw lines, one "1" line each and nothing else: what
## the bin and a session keep as a sub-assembly, and what they and the edit
## tools read back. Written where they were in the model, so a paste into
## another tool puts them where they came from.
##
## A part made here is never more than its line in them. Its own text (its
## triangles: half a megabyte for a part from a 3D file) is a table of its
## own beside them ([method made_text]), put into a file's text by one
## writer only, LdrModel.carried_text, where the text leaves for a file or
## another program ([method as_file]), and lifted out by one reader only,
## LdrModel.parse with CustomParts.take_into, where text comes in. moulds2
## put the parts' text after these lines, and every reader of them read the
## triangles' own "1" lines as parts: a session's palette tool waited on
## "stud" and "stud4" and put down 0 of 3, and a kept sub-assembly of eight
## made parts passed the paste reader's cap and was never put down again
## (mouldreview2).
static func as_ldraw(parts: Array) -> String:
	var lines := PackedStringArray()
	for item: Dictionary in parts:
		var pivot: Vector3 = item.get("pivot", Vector3.ZERO)
		var at: Transform3D = item["at"]
		var colour: int = int(item["color"])
		lines.append("1 %s %s %s.dat" % [
			("0x%07X" % colour) if LdrModel.is_direct_colour(colour) else str(colour),
			LdrModel._line_numbers(Transform3D(at.basis, at.origin + pivot)),
			str(item["part"])])
	return "\n".join(lines) + "\n"


## The table of the parts made here (or carried in by a file) that [param
## parts] place, as the FILE and !DATA sections a model's file carries them
## in (LdrModel.carried_text of CustomParts.sources_for): "" when they place
## none. Kept beside a sub-assembly's lines, never in them.
static func made_text(parts: Array, library: PartLibrary) -> String:
	if library == null:
		return ""
	var used: Dictionary = {}
	for item: Dictionary in parts:
		used[str(item["part"])] = true
	var files: Dictionary = CustomParts.sources_for(library, used.keys())
	return LdrModel.carried_text(files) if not files.is_empty() else ""


## The held parts as a file another program or window reads (the system
## clipboard): their lines, and the parts made here they place carried after
## them as a model's file carries them, so a paste into LDCad, another
## window or another computer has them. The lines first, in a section of
## their own, which every reader takes as the model.
static func as_file(parts: Array, library: PartLibrary) -> String:
	var text: String = as_ldraw(parts)
	var made: String = made_text(parts, library)
	if made.is_empty():
		return text
	return "0 FILE copied.ldr\n" + text + "0 NOFILE\n" + made


## The most characters the lines a paste or a sub-assembly places may run to:
## about fifty thousand parts. Text that places more is not read (a page of
## anything copied by mistake). What a file carries for its parts after them
## does not count: eight made parts are four million characters of their own
## (mouldreview2).
const MOST_PLACING := 4_000_000
## The most a paste's whole text may be, its carried parts with it: as much as
## a 3D file brought in (MeshFile.MAX_BYTES).
const MOST_PASTED := 96 * 1024 * 1024


## Whether [param text] is more than a paste reads ([constant MOST_PASTED],
## [constant MOST_PLACING]): said to the person, never let fall silently.
static func too_much(text: String) -> bool:
	return text.length() > MOST_PASTED or placing_length(text) > MOST_PLACING


## How long the lines of [param text] that place parts are, as PartShelf
## .too_big measures a sub-assembly's: all of it, or where it is in sections,
## the lines of its model, and the lines that place a part (type 1) of each
## sub-model after it, their FILE and NOFILE lines not counted, up to the
## first section that declares a part or the first !DATA (what it carries for
## its parts counts toward MOST_PASTED alone). A section with no part header
## is a sub-model by LDraw's rule, and its shape's lines place nothing.
## Up to moulds4 only the first section was counted, and its FILE line with
## it: a paste placing 250,000 parts through one sub-model was read whole
## (12 s), and a copy of lines kept at exactly the cap was refused by a paste
## (mouldreview3, lows 2 and 3).
## A line that places a part (type 1), as [method placing_length] counts a
## sub-model's. Made at class load, as a worker may read it.
static var _placing_line: RegEx = RegEx.create_from_string("(?m)^[ \\t]*1[ \\t][^\\n]*")


static func placing_length(text: String) -> int:
	var first: int = 0
	while first < text.length() and text[first] in " \t\r\n":
		first += 1
	if not text.substr(first, 7).to_upper().begins_with("0 FILE"):
		return text.length()
	var count: int = 0
	var model: bool = true
	# Where each mark is next, so the text is read once for each however many
	# sections it has (-1: none after).
	var next: Dictionary = {}
	# The line end of a FILE or NOFILE line: the lines after it are counted
	# to the next such line.
	var at: int = text.find("\n", first)
	while at >= 0:
		var ends: int = -1
		for mark: String in ["\n0 FILE ", "\n0 NOFILE", "\n0 !DATA "]:
			var found: int = int(next.get(mark, -2))
			if found == -2 or (found >= 0 and found < at):
				found = text.findn(mark, at)
				next[mark] = found
			if found >= 0 and (ends < 0 or found < ends):
				ends = found
		if model:
			count += (ends if ends >= 0 else text.length() - 1) - at
		else:
			var placing: RegExMatch = _placing_line.search(text, at, ends if ends >= 0 else -1)
			while placing != null and count <= MOST_PLACING:
				count += placing.get_end() - placing.get_start() + 1
				placing = _placing_line.search(text, placing.get_end(), ends if ends >= 0 else -1)
		if ends < 0:
			return count
		model = false
		var line_end: int = text.find("\n", ends + 1)
		var word: String = LdrModel.section_word(text.substr(ends + 1,
			(line_end if line_end >= 0 else text.length()) - ends - 1))
		if word == "!DATA" or word == "FILE" and line_end >= 0 \
				and LdrModel.declares_part(text.substr(line_end + 1, 4000).split("\n")):
			return count
		at = line_end
	return count


## A kept sub-assembly's lines (a PartShelf entry), with its made parts
## ([method made_text], kept beside them) taken into [param library] first:
## those the library has not got are built, and one it has is never drawn
## otherwise by them (CustomParts.take_into's [param redefine]). One it has
## as other text (kept on another computer, or by an older app that named
## two parts alike) comes in under a name of its own, and the lines given
## back name it so (CustomParts.own_names).
static func kept_lines(entry: Dictionary, library: PartLibrary) -> String:
	var ldraw: String = str(entry.get("ldraw", ""))
	var made: String = str(entry.get("made", ""))
	if made.strip_edges().is_empty() or library == null:
		return ldraw
	var lines: PackedStringArray = ldraw.trim_suffix("\n").split("\n")
	var whole: String = "0 FILE kept.ldr\n" + "\n".join(lines) + "\n0 NOFILE\n" + made
	var model: LdrModel = LdrModel.parse(whole, "kept")
	if model == null or model.embedded_parts.is_empty():
		return ldraw
	var owned: Dictionary = CustomParts.own_names(library, whole, model, "kept")
	CustomParts.take_into([], library, owned["model"], null, false)
	if str(owned["text"]) == whole:
		return ldraw
	return "\n".join(str(owned["text"]).split("\n").slice(1, 1 + lines.size())) + "\n"


## A kept sub-assembly's parts (a PartShelf entry): its made parts taken
## first and its lines read ([method kept_lines], [method from_ldraw]).
static func from_kept(entry: Dictionary, library: PartLibrary) -> Array:
	return from_ldraw(kept_lines(entry, library), library)


## Parts read back from LDraw text, if it is any: what another tool or window
## put on the clipboard, or a kept sub-assembly's lines. Empty when the text
## holds no part lines this library has. The parts it carries (a copy from a
## window that made them: [method as_file]) are lifted out and taken into the
## library as an open of a model file takes them, except that a part the
## library has is never drawn otherwise by a paste: what is open here is
## drawn as it was (mouldreview2: a pasted copy of my part by another's text
## replaced mine in the window).
static func from_ldraw(text: String, from: PartLibrary) -> Array:
	if not text.contains("1 ") or too_much(text):
		return []
	var model: LdrModel = _take_made(text, from)["model"]
	if model == null:
		return []
	var placed: Array = []
	for placement: LdrModel.Placement in model.flatten(from.parts):
		if from.parts.has(placement.part_id):
			placed.append(placement)
	var out: Array = []
	for placement: LdrModel.Placement in placed:
		out.append({"part": placement.part_id, "color": placement.color_code,
			"at": placement.transform, "group": placement.group})
	return framed(out, from)


## [param text] read as LDraw, the parts it carries (a copy from a window that
## made them: [method as_file]) taken into [param from] as an open of a model
## file takes them, except that a part the library has is never drawn
## otherwise: {"model": the text read, or null, "names": each carried part's
## name there -> its name here, where another's part of a name the library
## has for other text comes in under one of its own (CustomParts.own_names)}.
static func _take_made(text: String, from: PartLibrary) -> Dictionary:
	var model: LdrModel = LdrModel.parse(text, "clipboard")
	if model == null or model.embedded_parts.is_empty():
		return {"model": model, "names": {}}
	var owned: Dictionary = CustomParts.own_names(from, text, model, "clipboard")
	CustomParts.take_into([], from, owned["model"], null, false)
	return {"model": owned["model"], "names": owned["names"]}


# -- the clipboard for this site's other tabs ----------------------------------


## The first line of the copy kept for this site's other browser tabs (EditVerbs
## ._share_copy): the mark, whose copy it is (an account id, "-" for nobody),
## which copy (a stamp each copy is given), and, as JSON (JSON.from_native)
## deflated into base64 after its length in bytes ("<bytes>:<base64>"), all a
## paste in the tab that copied holds that LDraw has no words for: each part's
## sub-assembly, group, step and frame, the lights and views of its
## sub-models, and what its copies hold that is not on the baseplate (parts the
## app can't show). The copy's LDraw follows ([method as_file], its made parts
## with it). An LDraw meta line, so a reader of LDraw passes over it.
##
## Up to appfix the tabs kept the LDraw alone, and a paste in another tab
## flattened every sub-assembly into loose parts and lost the parts the app
## can't show inside a copied sub-model (pastereview F3). The JSON as it is
## took 2.4 million characters for all of 10030-1, near half of the 5.2
## million a browser keeps for a site: a copy of 6,600 parts would not have
## reached another tab at all.
const WHOLE_MARK := "0 !BRICKWORKS CLIPBOARD "
## The most bytes the JSON of another tab's copy may unpack to: past it, the
## text is no copy.
const WHOLE_MOST := 64 * 1024 * 1024


## The clipboard whole as one text for another tab ([constant WHOLE_MARK]):
## made by [param account], told apart from every other copy by [param stamp].
static func whole_text(account: String, stamp: String, library: PartLibrary) -> String:
	var whole: Dictionary = {"items": clipboard, "lines": clipboard_lines,
		"frames": clipboard_frames, "held": clipboard_held}
	var json: PackedByteArray = JSON.stringify(JSON.from_native(whole), "", false, true).to_utf8_buffer()
	return "%s%s %s %d:%s\n%s" % [WHOLE_MARK, account if not account.is_empty() else "-", stamp,
		json.size(), Marshalls.raw_to_base64(json.compress(FileAccess.COMPRESSION_DEFLATE)),
		as_file(clipboard, library)]


## Whose copy [param text] is ([method whole_text]): an account id, "" for
## nobody's, or null when it is not one.
static func whole_account(text: String) -> Variant:
	if not text.begins_with(WHOLE_MARK):
		return null
	var account: String = text.substr(WHOLE_MARK.length(), 200).get_slice(" ", 0)
	return "" if account == "-" else account


## The clipboard another tab kept ([method whole_text]), when [param account]
## made it: {stamp, items, lines, frames, held}, as that tab's own clipboard
## was when it copied, its made parts taken into [param library] first (as
## [method from_ldraw] takes them), each part under its name here. {} for
## text that is not one, or someone else's copy.
static func from_whole(text: String, account: String, library: PartLibrary) -> Dictionary:
	var whose: Variant = whole_account(text)
	if whose == null or str(whose) != account:
		return {}
	var first: int = text.find("\n")
	if first < 0:
		return {}
	var head: PackedStringArray = text.substr(WHOLE_MARK.length(), first - WHOLE_MARK.length()) \
		.split(" ", true, 2)
	if head.size() < 3:
		return {}
	var packed: PackedStringArray = head[2].split(":", true, 1)
	var size: int = packed[0].to_int() if packed.size() == 2 and packed[0].is_valid_int() else 0
	if size <= 0 or size > WHOLE_MOST:
		return {}
	var json: PackedByteArray = Marshalls.base64_to_raw(packed[1]).decompress(size,
		FileAccess.COMPRESSION_DEFLATE)
	if json.size() != size:
		return {}
	var parsed: Variant = JSON.parse_string(json.get_string_from_utf8())
	var whole: Variant = JSON.to_native(parsed, false) if parsed is Dictionary else null
	if not _whole_ok(whole):
		return {}
	var items: Array = whole["items"]
	var held: Array = whole["held"]
	# Their made parts, here under their names here: as_file carries them in
	# sections after the lines, and plain lines carry none.
	var ldraw: String = text.substr(first + 1)
	var names: Dictionary = _take_made(ldraw, library)["names"] if ldraw.begins_with("0 FILE ") else {}
	for one: Dictionary in items + held:
		if names.has(str(one["part"])):
			one["part"] = names[str(one["part"])]
	return {"stamp": head[1], "items": items, "lines": whole["lines"],
		"frames": whole["frames"], "held": held}


## Whether [param whole] read back is a clipboard: parts each with a part, a
## colour and a place, sub-models' lines and frames by name, held parts each
## with a path, a part, a colour and a place.
static func _whole_ok(whole: Variant) -> bool:
	if not whole is Dictionary:
		return false
	var items: Variant = whole.get("items")
	if not items is Array or (items as Array).is_empty() or not whole.get("lines") is Dictionary \
			or not whole.get("frames") is Dictionary or not whole.get("held") is Array:
		return false
	for one: Variant in items:
		if not one is Dictionary or not one.get("part") is String or not one.get("color") is int \
				or not one.get("at") is Transform3D:
			return false
	for one: Variant in whole["held"]:
		if not one is Dictionary or not one.get("path") is String or not one.get("part") is String \
				or not one.get("color") is int or not one.get("at") is Transform3D:
			return false
	for def: Variant in whole["lines"]:
		if not def is String or not whole["lines"][def] is PackedStringArray:
			return false
	return true


# -- what rests on it ---------------------------------------------------------


## How many parts a look for what rests on a dragged part asks about before it
## stops: what it has not finished with stays where it is.
const RIDERS_MOST := 1500


## The parts resting on [param moving] and held by nothing else: what a part
## dragged in the view carries with it (Brickyard's drag; docs/APP_UX7.md,
## carryrest). A drag moved the part alone and left the bricks on it hanging
## in the air, a wall's whole upper courses floating where the brick under
## them had been.
##
## A part rests on it when its underside sits on the top of one of [param
## moving]. It comes with them, and so does all it is joined to (studs above
## and below, and a side's studs, as Select by, Everything connected reads
## them: SelectBy._joined_to) leaving [param moving] out, however far, unless
## any of that reaches a part that stays: one reaching lower than the top of
## [param moving] (held from below, not from above), the scenery, a locked or
## a hidden part. So the bricks stacked on a 2 x 4 come with it, a
## plate across it and a brick beside it keeps the plate and all on it where
## they are, and what the 2 x 4 itself sits on never comes. A sub-assembly
## comes whole or not at all ([param takes]: Builder.takes, empty for a locked
## part).
##
## Returns {"riders": the ids, "cut": true when the look stopped at
## [constant RIDERS_MOST] parts with some of it unread}.
static func riders(world: BrickWorld, lattice: BrickLattice, moving: Array,
		scenery: Dictionary, takes: Callable, locked: Dictionary) -> Dictionary:
	var held: Dictionary = {}
	# How low a part resting on them may reach: the lowest of their tops, less
	# a stud's height, which a part on its studs reaches down round them. A
	# pin or an axle through one of them reaches lower and is no part on it.
	var level: int = 1 << 30
	for brick_id: Variant in moving:
		if world.get_brick(int(brick_id)) != null:
			held[int(brick_id)] = true
			var bound: PackedInt32Array = lattice._bounds.get(int(brick_id), PackedInt32Array())
			if not bound.is_empty():
				level = mini(level, bound[4] - STUD_CELLS)
	# Each part looked at -> whether it stays (true) or comes (false).
	var stays: Dictionary = {}
	var out: Array = []
	var asked: Array = [0]
	for brick_id: int in held:
		for other: int in lattice.blockers_boxes(_slab(lattice.boxes_of(brick_id), true),
				brick_id, held):
			if stays.has(other):
				continue
			out.append_array(_resting(world, lattice, other, held, level, scenery, takes,
				locked, stays, asked))
	out.sort()
	return {"riders": out, "cut": asked[0] > RIDERS_MOST}


## A stud's height in cells (4 LDU).
const STUD_CELLS := 2


## Everything joined to [param from] but [param held], if none of it stays
## ([method riders]); empty if any does. Each part read is noted in [param
## stays], so the next look from another part on top reads no part twice.
##
## Read by what is above and below each part first, the lowest first, and
## only once that finds nothing that stays, by what is beside each: a side's
## look is two of every three a part costs (SelectBy._joined_to), and most
## looks end at the first part reaching too low. From one part of the
## Millennium Falcon (10179) the first look took 3.1 s, every joint asked of
## every part, down to the ground through its hull and legs.
static func _resting(world: BrickWorld, lattice: BrickLattice, from: int, held: Dictionary,
		level: int, scenery: Dictionary, takes: Callable, locked: Dictionary,
		stays: Dictionary, asked: Array) -> Array:
	var found: Dictionary = {}
	var queue: Array = [from]
	var staying: bool = false
	# Parts whose sub-assembly is asked for already, and whose sides are.
	var units: Dictionary = {}
	var sides: Dictionary = {}
	var select_by: GDScript = null
	var lowest_last: Callable = func(a: int, b: int) -> bool:
		return _bottom(lattice, a) > _bottom(lattice, b)
	while not staying:
		while not queue.is_empty() and not staying:
			var here: int = queue.pop_back()
			if found.has(here) or held.has(here):
				continue
			if stays.has(here):
				# Read already by another look: one that stays, as this would.
				staying = bool(stays[here])
				continue
			found[here] = true
			asked[0] += 1
			if asked[0] > RIDERS_MOST or _stays_put(world, lattice, here, level, scenery,
					locked):
				staying = true
				break
			# A sub-assembly is one thing: the rest of it with it, all of it
			# looked at before any is gone into.
			if not units.has(here):
				var whole: PackedInt64Array = takes.call(here) if takes.is_valid() \
					else PackedInt64Array([here])
				staying = whole.is_empty()
				for other: int in whole:
					units[other] = true
					if held.has(other) or found.has(other):
						continue
					if _stays_put(world, lattice, other, level, scenery, locked):
						staying = true
						break
					queue.append(other)
				if staying:
					break
			# What it is joined to above and below, the lowest asked first.
			var boxes: PackedInt32Array = lattice.boxes_of(here)
			var next: Array = Array(lattice.blockers_boxes(
				_slab(boxes, false) + _slab(boxes, true), here, held))
			next.sort_custom(lowest_last)
			for other: int in next:
				if not found.has(other):
					queue.append(other)
		if staying:
			break
		# Nothing that stays above or below: then what is joined at the sides,
		# as Select by reads them. Reached through Later: Carry is compiled
		# with the first screen, and SelectBy is not (tests/test_later.py).
		if select_by == null:
			select_by = Later.script(&"SelectBy")
		for brick_id: int in found:
			if sides.has(brick_id):
				continue
			sides[brick_id] = true
			for other: int in select_by._joined_to(world, lattice, brick_id, [], held):
				if not found.has(other):
					queue.append(other)
		if queue.is_empty():
			break
	for brick_id: int in found:
		stays[brick_id] = staying
	if staying:
		return []
	return found.keys()


## The lowest cell a part reaches.
static func _bottom(lattice: BrickLattice, brick_id: int) -> int:
	var bound: PackedInt32Array = lattice._bounds.get(brick_id, PackedInt32Array())
	return bound[1] if not bound.is_empty() else -(1 << 30)


## Whether a part stays where it is whatever is dragged: it reaches lower than
## [param level] (what the dragged part stands on does, and what is beside it),
## it stands on the ground, it is the scenery, or it is locked or hidden.
static func _stays_put(world: BrickWorld, lattice: BrickLattice, brick_id: int,
		level: int, scenery: Dictionary, locked: Dictionary) -> bool:
	if scenery.has(brick_id) or locked.has(brick_id) or lattice.unseen.has(brick_id):
		return true
	var brick: BrickWorld.Brick = world.get_brick(brick_id)
	if brick == null or brick.hidden:
		return true
	var bottom: int = _bottom(lattice, brick_id)
	return bottom < level or bottom <= Builder.GROUND_CELL


## The one-cell slab on top of each box ([param up]), or under it, inset a
## cell round its edges where there is room, as SelectBy._shell's are: two
## parts meeting only at an edge are not one on the other.
static func _slab(boxes: PackedInt32Array, up: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(boxes.size())
	var n: int = 0
	while n < boxes.size():
		for k: int in [0, 2]:
			var low: int = boxes[n + k]
			var high: int = boxes[n + k + 3]
			if high - low > 2:
				low += 1
				high -= 1
			out[n + k] = low
			out[n + k + 3] = high
		out[n + 1] = boxes[n + 4] if up else boxes[n + 1] - 1
		out[n + 4] = out[n + 1] + 1
		n += 6
	return out
