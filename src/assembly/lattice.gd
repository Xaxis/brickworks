## The lattice every brick sits on, and what is already on it.
##
## Everything here is integer. A position is a whole number of 2 LDU cells,
## a part's collision cover is a list of integer boxes, and an overlap test
## is integer comparison. There is no tolerance anywhere, so the same two
## bricks give the same answer every time and a model saved today loads
## identically tomorrow.
##
## 2 LDU is the coarsest cell that divides everything the system uses — the
## 20 LDU stud pitch, the 10 LDU half-pitch a jumper plate introduces, the
## 24 LDU brick and the 8 LDU plate. It has to survive a quarter turn,
## because a brick laid on its side is 24 LDU wide and 24 is not a multiple
## of 20; studs-not-on-top is half of how modern sets are built.
##
## Occupancy is kept as a sparse hash rather than a dense array. A model is
## mostly air — even a solid-looking build is a shell — and a dense grid
## big enough for a large layout would be hundreds of megabytes of nothing.
class_name BrickLattice
extends RefCounted

## LDU per cell. Must match tools/ldraw/occupancy.py.
const CELL := 2.0

const STUD := 20.0    ## LDU between stud centres
const PLATE := 8.0    ## LDU per plate
const BRICK := 24.0   ## LDU per brick, three plates

## How far past a whole unit a part may measure and still belong in it.
##
## Curved geometry overshoots its nominal box by a hair: a 2 x 2 round
## brick measures 40.001 LDU across where a square one measures 40.000.
## Rounded up, that is a part two studs wide described as three — which
## is how every round column, pillar and lamp in a model came to be
## listed with a stud of air around it. A design reading that leaves the
## gap.
##
## 0.4 LDU is the clearance LEGO designs to, 0.2 either side, so anything
## within it is the same stud. tools/ldraw/occupancy.py has guarded the
## same arithmetic since it was written; this side had not.
const CLEARANCE := 0.4

const CELLS_PER_STUD := 10    # 20 / 2
const CELLS_PER_PLATE := 4    # 8 / 2

## Cell -> brick id. One entry per occupied cell.
## brick id -> its world boxes, six ints each, high corner exclusive.
var _boxes: Dictionary = {}
## bucket -> the bricks with a box in it, so a query tests a handful.
var _bucket: Dictionary = {}
## The same, flattened to x and z, for "what is the top of this column".
var _column_bucket: Dictionary = {}
## Column bucket -> the highest top of the bounds of the bricks in it
## ([method _column_top_at]): what a group in hand can rest on or meet there
## at most, so a column it cannot reach is passed over whole (Carry). Raised
## as a brick comes in, and dropped as one goes or moves, to be worked out
## again from the column's bricks when next asked.
var _column_top: Dictionary = {}
## brick id -> one box around all of its boxes, tested first so two
## bricks that are merely in the same bucket cost six comparisons.
var _bounds: Dictionary = {}
## brick id -> its boxes laid out by the rows of cells (y, z) they cover
## ([method _rows_of]), for a brick of more than [constant ROWS_FROM] boxes:
## what a box meets of it is the few boxes on the rows that box covers, not
## every box of it. A turned part's cover is a box a row, and 42112's
## mixer drum, a part its file carries, turned on its truck, is 23,309.
var _rows: Dictionary = {}
## Boxes from which a brick is laid out by rows.
const ROWS_FROM := 24
## Bricks the pointer passes through: hidden ones, so the inside of a
## model can be reached with its roof hidden. They still take up their
## room — nothing can be put down inside a hidden brick.
var unseen: Dictionary = {}
## Bricks the pointer passes through because the eye does: x-ray's ghosts
## (SeeInside). Kept apart from unseen, which everything else reads as
## hidden by hand.
## Set whole, as SeeInside does, so the revision moves with it.
var see_through: Dictionary = {}:
	set(value):
		see_through = value
		revision += 1
## Bricks the pointer passes through because the timeline has not put them
## on yet (StepsBar): drawn nowhere, they took the click, and a part on
## the step showing could not be picked from under the step after it.
## Set whole, so the revision moves with it.
var ahead: Dictionary = {}:
	set(value):
		ahead = value
		revision += 1
## The cut-away (SeeInside): a ray passes through every cell on the side of
## this plane its normal points to, as the eye does. Off while the normal is
## zero.
var cut: Plane = Plane():
	set(value):
		cut = value
		revision += 1
## ...or the box, sphere or cylinder it cuts by instead (CutShape): a ray
## passes through every cell inside it. None while null.
var cut_shape: CutShape = null:
	set(value):
		cut_shape = value
		revision += 1
## The covers of parts in hand (Builder's hand: a part lifted by X, a figure,
## a selection carried), id -> [boxes, bound, rows], as [method cover_of]
## gives them: out of the lattice, so a ray passes through where they stood
## and the hand fits its own parts there ([member hand_free]), and still in
## the way of anything else put there ([method collides_boxes], [method
## collides_moved], [method blockers_boxes]). The parts stand there in the
## model's file until they are put down, and go back there on Escape: up to
## handkeep2 a paste put down where a lifted figure stood went inside it
## once the figure was put back, and both were saved (figreview3 F3).
var _hand_cells: Dictionary = {}
## While the hand fits its own parts (Builder.update_preview, typed_hand):
## the cells they stood in are free to them, and to nothing else.
var hand_free: bool = false
## Where the parts of a section broken out go back to (Sections.break_out,
## BrickWorld.broken_out), kept for them while they are away, as a place a
## part stands in is kept. Put back moves each part by its section's offset
## into cells nothing else may be in, and until sectgap every placement could
## fill them: a part put where Base goes was written into the file beside
## Base's own, two in one place, and Put back was refused "something was
## built where Base goes" (sectrev2's fill, sectfix). [method collides_boxes],
## [method collides_moved] and [method kept_met] answer for those cells;
## [method blockers_boxes], [method near_bounds] and a ray do not, for what a
## part is joined to or stands on is where the parts stand now (a lift's
## riders, Select connected, a pose).
##
## Read on the window's thread at each question from this Callable
## (Builder.kept_now): the reserve, [part -> the key of its section out, part
## -> that section's offset in LDU, each section's offset once, section ->
## [the cells it goes back by, what it met as built]], or [] with none out.
## So a break out, a put back, their undo and redo, a regroup, another model
## and New tell the lattice nothing: the world's record is the one kept.
##
## One rule for every part, by its own membership ([method kept_met]), whether
## its section is entered or not: a part of no section out keeps out of every
## home; a part of section S (moved, or put down into it) builds in S's home
## as anywhere, for S's parts keep their places to each other going back, and
## must have room where it goes back to, S's offset back: above the ground,
## clear of every other home and of every part standing there. A member moved
## alone takes its home with it (BrickWorld.home_for), as one moved entered
## does: refused only when that new home is taken. Up to sectgap4 the rule
## held for the section entered alone, and a member moved while its section
## was out but not entered went back into Beside (sgrev2 F2).
##
## Every room test asks it through [method kept_met] (or [method
## collides_boxes] and [method collides_moved], which do), on any thread: off
## the window's thread, and on a copy ([method copy_begun]), what is asked is
## the snapshot [method kept_now] took last on the window's thread. A worker
## that tests rooms takes it as it starts (GrabDrag._worked and
## _verify_off_thread, the copies as they are made). A check's own lattice of
## the model as it will be is given it keyed by its own numbers ([method
## keep_reserve]), so it asks of every part as it will stand: until sectgap5
## the assistant asked a copy of the out parts alone, and a member moved half
## into Beside went through (sgrev2 F1).
var kept_from: Callable = Callable()
## The reserve as [method kept_now] last took it on the window's thread, or as
## a copy was given it: what a worker asks. Replaced whole, never written into
## (its Dictionaries are the world's, made new when they change), and read
## and replaced under [member _kept_lock]: a Variant copied on one thread while
## another assigns it can be freed half way (gdscript-static-tables-threads).
var _kept: Array = []
var _kept_lock := Mutex.new()
## Goes up with every brick put in or taken out, and when x-ray or the cut
## changes what a ray passes through, so an answer kept from before can
## tell it still holds (EditVerbs.brick_at). Hiding by hand clears that
## answer itself (EditVerbs.apply_hidden).
var revision: int = 0
## Round every box ever put in since the last clear, in cells, low corner
## and high (exclusive): where a ray can meet anything at all. Not made
## smaller as bricks go, so it may be roomier than what stands.
var _extent: PackedInt32Array = PackedInt32Array()


static func _bound_of(packed: PackedInt32Array) -> PackedInt32Array:
	if packed.is_empty():
		return packed
	var out := PackedInt32Array([packed[0], packed[1], packed[2],
		packed[3], packed[4], packed[5]])
	var n: int = 6
	while n < packed.size():
		out[0] = mini(out[0], packed[n])
		out[1] = mini(out[1], packed[n + 1])
		out[2] = mini(out[2], packed[n + 2])
		out[3] = maxi(out[3], packed[n + 3])
		out[4] = maxi(out[4], packed[n + 4])
		out[5] = maxi(out[5], packed[n + 5])
		n += 6
	return out
## Brick id -> PackedVector3Array of the cells it holds, for removal.
## Column (x, z) -> { y: how many cells are filled at that height }.
## Kept alongside the cell hash so "what is the surface here" is a lookup
## rather than a walk down four thousand empty cells.


## Which cell a point is in.
##
## Cell i is the half-open span [i * CELL, (i + 1) * CELL), which is
## what [method cells_for] and the occupancy hash both assume — so the
## answer is the floor, not the nearest.
##
## It was the nearest, which is a different question with the same
## shape: a point at 25 LDU is in cell 12, spanning 24 to 26, and
## rounding said 13. Everything that converts a cell-aligned position
## agrees either way, which is why this held for so long; what it got
## wrong is every point in between — where a ray struck, and where the
## tip of a stud lands.
static func to_cell(position: Vector3) -> Vector3i:
	return Vector3i(
		int(floor(position.x / CELL)),
		int(floor(position.y / CELL)),
		int(floor(position.z / CELL)))


## How far short of a cell's low corner a point meant to be on it may be,
## in LDU. LDraw writes a position to three decimals, so a part drawn on the
## grid can come a thousandth short of it: 6542's container panels stand at
## x 9.999, read as the cell below and named 2 LDU off their studs, and the
## checker refused them there. Two cells' worth of float error is far less.
const ON_GRID := 0.01


## The cell whose low corner a point meant to be on the grid is: [method
## to_cell] of the point, to within [constant ON_GRID] of the next corner up.
## For a part's origin when a placement is named by it, never for where a
## stud's tip or a ray lands, which is anywhere in a cell.
static func grid_cell(position: Vector3) -> Vector3i:
	return to_cell(position + Vector3.ONE * ON_GRID)


static func to_ldu(cell: Vector3i) -> Vector3:
	return Vector3(cell.x * CELL, cell.y * CELL, cell.z * CELL)


## The cells a part's collision cover occupies at a given placement.
##
## ``basis`` must be one of the 24 axis-aligned orientations; anything else
## would put a box's corners between cells and there would be no honest
## integer answer. [method snap_basis] gives the nearest legal one.
## How many cells a bucket spans on a side, for the coarse index that
## says which bricks are worth testing. Two studs: a 2x4 brick lands in
## about two of them, and a bucket in a dense model holds half a dozen
## bricks, so a query compares a handful of boxes rather than the model.
const BUCKET := 20


## The same spans as [method cells_for], kept as boxes instead of being
## expanded into every cell inside them.
##
## Six ints per box — low corner then high corner, the high exclusive —
## because that is what the cells were describing all along. cells_for
## works the world-space box out and then throws it away, and for a 2x4
## brick that turns one box into nine thousand six hundred cells. A
## model of eight thousand of them filled nine gigabytes, which is more
## than a browser will give the whole app, so the size of a model was
## capped by how its collision was stored rather than by anything about
## LEGO.
static func boxes_for(
	boxes: Array[AABB], origin_cell: Vector3i, basis: Basis
) -> PackedInt32Array:
	var out := PackedInt32Array()
	for box: AABB in boxes:
		var lo := Vector3(box.position)
		var hi := lo + Vector3(box.size)
		var a: Vector3 = basis * lo
		var b: Vector3 = basis * hi
		out.append(origin_cell.x + int(round(minf(a.x, b.x))))
		out.append(origin_cell.y + int(round(minf(a.y, b.y))))
		out.append(origin_cell.z + int(round(minf(a.z, b.z))))
		out.append(origin_cell.x + int(round(maxf(a.x, b.x))))
		out.append(origin_cell.y + int(round(maxf(a.y, b.y))))
		out.append(origin_cell.z + int(round(maxf(a.z, b.z))))
	return out


## The cells of a part that is not square to the grid, as boxes.
##
## A turned part has no box image, so its cells are the ones [method
## cells_for_turned] keeps, run-length merged along x as [method compress]
## merges them. A 2x4 turned thirty degrees comes back as a few hundred runs
## instead of nine thousand six hundred cells, which is worth having even
## though sections are the only thing that turns.
##
## Worked out a line of cells along x at a time, as runs, not cell by cell
## and then merged: the same boxes in the same order (turned_probe). Cell by
## cell, a gear 40's cover of 300 boxes took 60 ms, nearly all of keeping a
## flywheel that had coasted to a stop.
static func boxes_for_turned(
	boxes: Array[AABB], origin_cell: Vector3i, basis: Basis
) -> PackedInt32Array:
	# Each box's reach in cells, and where the lot begins: the order
	# compress meets the lines in is kept as one number a line.
	var reach: Array = []
	var least := Vector3i(1 << 30, 1 << 30, 1 << 30)
	var most := Vector3i(-(1 << 30), -(1 << 30), -(1 << 30))
	for box: AABB in boxes:
		var lo := Vector3(box.position)
		var hi := lo + Vector3(box.size)
		var low := Vector3(INF, INF, INF)
		var high := Vector3(-INF, -INF, -INF)
		for n: int in 8:
			var corner: Vector3 = basis * Vector3(
				hi.x if n & 1 else lo.x,
				hi.y if n & 2 else lo.y,
				hi.z if n & 4 else lo.z)
			low = low.min(corner)
			high = high.max(corner)
		reach.append([lo, hi, low, high])
		least = least.min(Vector3i(floori(low.x), floori(low.y), floori(low.z)))
		most = most.max(Vector3i(ceili(high.x), ceili(high.y), ceili(high.z)))
	if reach.is_empty():
		return PackedInt32Array()
	# Each line (y, z) of the part's reach -> its first run (-1: none), and
	# each run's first and last x and the next on its line; and each line
	# once, as compress first meets it: cells_for_turned goes box by box,
	# then x, y and z, so a line is first met in the first box that touches
	# it, at that box's first x on it.
	var deep: int = most.z - least.z
	var heads := PackedInt32Array()
	heads.resize((most.y - least.y) * deep)
	heads.fill(-1)
	var firsts := PackedInt32Array()
	var lasts := PackedInt32Array()
	var nexts := PackedInt32Array()
	var order := PackedInt64Array()
	var slabs: Array = _slabs_of(basis)
	for b: int in reach.size():
		_runs_of_box(reach[b], basis, slabs, b, least, deep, heads, firsts, lasts, nexts, order)
	order.sort()
	var merged: Dictionary = {}
	for rank: int in order:
		var y: int = ((rank >> 13) & 8191) + least.y
		var z: int = (rank & 8191) + least.z
		var run: int = heads[(y - least.y) * deep + z - least.z]
		if nexts[run] < 0:
			_note_run(merged, firsts[run] + origin_cell.x, lasts[run] + 1 + origin_cell.x,
				z + origin_cell.z, y + origin_cell.y)
			continue
		# Several boxes' runs on one line: in order, joined where they
		# overlap or meet, as compress joins cells one apart.
		var keyed := PackedInt32Array()
		while run >= 0:
			keyed.append(((firsts[run] - least.x) << 13) | (lasts[run] - least.x))
			run = nexts[run]
		keyed.sort()
		var from: int = (keyed[0] >> 13) + least.x
		var last: int = (keyed[0] & 8191) + least.x
		for n: int in range(1, keyed.size()):
			var next_from: int = (keyed[n] >> 13) + least.x
			var next_last: int = (keyed[n] & 8191) + least.x
			if next_from <= last + 1:
				last = maxi(last, next_last)
				continue
			_note_run(merged, from + origin_cell.x, last + 1 + origin_cell.x, z + origin_cell.z,
				y + origin_cell.y)
			from = next_from
			last = next_last
		_note_run(merged, from + origin_cell.x, last + 1 + origin_cell.x, z + origin_cell.z,
			y + origin_cell.y)
	return _boxes_of_runs(merged)


## [method boxes_for_turned] of a part's [param boxes] at the origin's cell,
## kept by the part ([param part], its mesh's instance id) and the turn
## exactly, for any thread: a turned cover depends on where the part stands
## only by whole cells, so it is worked out once and moved ([method
## moved_by], the same boxes in the same order). The weighing after every
## change worked each turned part's out again, 22 of them 36 ms on 10218-1
## (perfmap); Builder keeps its own (Builder.boxes_for).
static func turned_boxes(part: int, boxes: Array[AABB], basis: Basis) -> PackedInt32Array:
	var key: Array = [part, basis]
	_turned_lock.lock()
	var known: Variant = _turned.get(key)
	_turned_lock.unlock()
	if known != null:
		return known
	# Worked out outside the lock, so threads asking for others go on.
	var made: PackedInt32Array = boxes_for_turned(boxes, Vector3i.ZERO, basis)
	_turned_lock.lock()
	_turned[key] = made
	_turned_lock.unlock()
	return made


static var _turned: Dictionary = {}
static var _turned_lock := Mutex.new()


## Within this many of touching, a cell is asked by [method _touches_with]
## rather than read off its line's slabs: far above single precision's
## rounding at a part's size.
const RUN_UNSURE := 0.01


## The fifteen axes [method _separating] tests a turned box by, each once
## (a turn about one line gives some several times), for [method
## _runs_of_box]: [along x: [axis, its reach for a cell, its share of each
## of the box's half widths, how far the axes taken as it lean from it] each,
## the same across x (the axis has no x)]. They depend on the turn alone.
static func _slabs_of(basis: Basis) -> Array:
	var axes: Array[Vector3] = [
		Vector3.RIGHT, Vector3.UP, Vector3.BACK,
		basis[0].normalized(), basis[1].normalized(),
		basis[2].normalized()]
	for n: int in 3:
		for m: int in 3:
			var cross: Vector3 = axes[n].cross(axes[3 + m])
			if cross.length_squared() > 0.000001:
				axes.append(cross.normalized())
	var along: Array = []
	var across: Array = []
	var kept: Array = []
	for axis: Vector3 in axes:
		# Its lean from one kept, by the cross of the two in double precision:
		# a twin worked out another way is a rounding off it, and a turn of a
		# few hundredths of a degree is not; how far a twin leans is allowed
		# for where its slab is read ([method _runs_of_box]).
		var twin: Array = []
		for slab: Array in kept:
			var other: Vector3 = slab[0]
			var cx: float = float(axis.y) * float(other.z) - float(axis.z) * float(other.y)
			var cy: float = float(axis.z) * float(other.x) - float(axis.x) * float(other.z)
			var cz: float = float(axis.x) * float(other.y) - float(axis.y) * float(other.x)
			var lean: float = sqrt(cx * cx + cy * cy + cz * cz)
			if lean < 0.0015:
				twin = slab
				twin[3] = maxf(float(twin[3]), lean)
				break
		if not twin.is_empty():
			continue
		var slab: Array = [axis, 0.5 * (absf(axis.x) + absf(axis.y) + absf(axis.z)),
			Vector3(absf(axis.dot(axes[3])), absf(axis.dot(axes[4])), absf(axis.dot(axes[5]))), 0.0]
		kept.append(slab)
		if absf(axis.x) < 0.000001:
			across.append(slab)
		else:
			along.append(slab)
	return [along, across]


## The runs along x of the cells one turned box touches, as [method
## cells_for_turned] keeps them: [param box] is [the box's low and high
## corners, the turned box's low and high], [param b] its place among the
## part's boxes, [param slabs] the turn's ([method _slabs_of]). Each line
## (y, z) touched gets a run, its first and last x in [param firsts] and
## [param lasts], put at the head of the line's in [param heads] ([param
## deep] lines a row from [param least]), the one it was in front of in
## [param nexts]; and, the first time, the line's place in compress's order
## in [param order]. On a line the cells a box grown by a cell touches are
## one run (it is convex), read off the slabs; a cell within [constant
## RUN_UNSURE] of touching is asked exactly, as cells_for_turned asks it
## ([method _touches_with]). A slab across x says which lines of a row it
## lets through, and one square to x, which cells of every line.
static func _runs_of_box(box: Array, basis: Basis, slabs: Array, b: int, least: Vector3i, deep: int,
		heads: PackedInt32Array, firsts: PackedInt32Array, lasts: PackedInt32Array,
		nexts: PackedInt32Array, order: PackedInt64Array) -> void:
	var lo: Vector3 = box[0]
	var hi: Vector3 = box[1]
	var low: Vector3 = box[2]
	var high: Vector3 = box[3]
	var half: Vector3 = (hi - lo) * 0.5
	var middle: Vector3 = basis * ((lo + hi) * 0.5)
	# Along x: a cell's middle x is within reach of q = where the slab's
	# middle is, read along x, q = base - py * per_y - pz * per_z; the reach
	# less (sure) and more (may) RUN_UNSURE. A slab square to x is the same
	# on every line: where every line begins.
	var base := PackedFloat64Array()
	var per_y := PackedFloat64Array()
	var per_z := PackedFloat64Array()
	var sure := PackedFloat64Array()
	var may := PackedFloat64Array()
	var may_x0: float = -INF
	var may_x1: float = INF
	var sure_x0: float = -INF
	var sure_x1: float = INF
	# A twin taken as a slab's axis ([method _slabs_of]) leaning from it
	# moves where it is read, at a cell of the box's reach, by at most this
	# for each unit of lean: by the cell's way from the middle, and by the
	# reaches, each a sum over the axis's parts.
	var leaning: float = 3.0 * (absf(half.x) + absf(half.y) + absf(half.z)) + 2.0
	for slab: Array in slabs[0]:
		var axis: Vector3 = slab[0]
		var r: float = float(slab[1]) + half.dot(slab[2])
		var unsure: float = RUN_UNSURE + float(slab[3]) * leaning * 1.1
		var inv: float = 1.0 / axis.x
		var q: float = middle.dot(axis) * inv
		if axis.y == 0.0 and axis.z == 0.0:
			may_x0 = maxf(may_x0, q - (r + unsure) * absf(inv))
			may_x1 = minf(may_x1, q + (r + unsure) * absf(inv))
			sure_x0 = maxf(sure_x0, q - (r - unsure) * absf(inv))
			sure_x1 = minf(sure_x1, q + (r - unsure) * absf(inv))
			continue
		base.append(q)
		per_y.append(axis.y * inv)
		per_z.append(axis.z * inv)
		sure.append((r - unsure) * absf(inv))
		may.append((r + unsure) * absf(inv))
	# Across x: |middle . axis - py * y - pz * z| within reach.
	var across := PackedFloat64Array()
	var across_y := PackedFloat64Array()
	var across_z := PackedFloat64Array()
	var across_r := PackedFloat64Array()
	var across_u := PackedFloat64Array()
	for slab: Array in slabs[1]:
		var axis: Vector3 = slab[0]
		across.append(middle.dot(axis))
		across_y.append(axis.y)
		across_z.append(axis.z)
		across_r.append(float(slab[1]) + half.dot(slab[2]))
		across_u.append(RUN_UNSURE + float(slab[3]) * leaning * 1.1)
	# The box's own axes and reaches, as cells_for_turned has them, for the
	# cells asked exactly: worked out when the first is.
	var axes: Array[Vector3] = []
	var reaches := PackedFloat64Array()
	var along: int = base.size()
	var row := PackedFloat64Array()
	row.resize(along)
	var x_from: int = floori(low.x)
	var x_to: int = ceili(high.x) - 1
	var z_low: int = floori(low.z)
	var z_high: int = ceili(high.z) - 1
	for y: int in range(floori(low.y), ceili(high.y)):
		var py: float = float(y) + 0.5
		# The lines of the row each slab across x lets through, by their
		# middle's z: may, and sure.
		var may_z0: float = -INF
		var may_z1: float = INF
		var sure_z0: float = -INF
		var sure_z1: float = INF
		var none: bool = false
		for n: int in across.size():
			var k: float = across[n] - py * across_y[n]
			var r: float = across_r[n]
			var u: float = across_u[n]
			var dz: float = across_z[n]
			if absf(dz) < 0.000001:
				if absf(k) > r + u:
					none = true
					break
				if absf(k) > r - u:
					sure_z0 = INF
				continue
			var a: float = (k - r - u) / dz
			var c: float = (k + r + u) / dz
			may_z0 = maxf(may_z0, minf(a, c))
			may_z1 = minf(may_z1, maxf(a, c))
			a = (k - r + u) / dz
			c = (k + r - u) / dz
			sure_z0 = maxf(sure_z0, minf(a, c))
			sure_z1 = minf(sure_z1, maxf(a, c))
		if none or may_z0 > may_z1:
			continue
		for n: int in along:
			row[n] = base[n] - py * per_y[n]
		var line: int = (y - least.y) * deep - least.z
		for z: int in range(maxi(z_low, ceili(may_z0 - 0.5)), mini(z_high, floori(may_z1 - 0.5)) + 1):
			var pz: float = float(z) + 0.5
			var may0: float = may_x0
			var may1: float = may_x1
			var sure0: float = sure_x0
			var sure1: float = sure_x1
			for n: int in along:
				var q: float = row[n] - pz * per_z[n]
				may0 = maxf(may0, q - may[n])
				may1 = minf(may1, q + may[n])
				sure0 = maxf(sure0, q - sure[n])
				sure1 = minf(sure1, q + sure[n])
			if may0 > may1:
				continue
			if pz < sure_z0 or pz > sure_z1:
				sure0 = INF
			var first: int = clampi(ceili(may0 - 0.5), x_from, x_to + 1)
			var last: int = clampi(floori(may1 - 0.5), x_from - 1, x_to)
			while first <= last and not (float(first) + 0.5 >= sure0 and float(first) + 0.5 <= sure1):
				if axes.is_empty():
					var test: Array = _separating(basis, half)
					axes = test[0]
					reaches = test[1]
				if _touches_with(middle, axes, reaches, Vector3(float(first) + 0.5, py, pz)):
					break
				first += 1
			while last >= first and not (float(last) + 0.5 >= sure0 and float(last) + 0.5 <= sure1):
				if axes.is_empty():
					var test: Array = _separating(basis, half)
					axes = test[0]
					reaches = test[1]
				if _touches_with(middle, axes, reaches, Vector3(float(last) + 0.5, py, pz)):
					break
				last -= 1
			if last < first:
				continue
			var head: int = heads[line + z]
			if head < 0:
				order.append((b << 39) | ((first - least.x) << 26) | ((y - least.y) << 13)
					| (z - least.z))
			heads[line + z] = firsts.size()
			firsts.append(first)
			lasts.append(last)
			nexts.append(head)


## A turned part's cover asked only where something is ([class TurnedCover]):
## [param boxes] turned by [param basis] about [param origin_cell], as
## [method boxes_for_turned] has them, not worked out.
static func turned_cover(boxes: Array[AABB], origin_cell: Vector3i, basis: Basis) -> TurnedCover:
	return TurnedCover.new(boxes, origin_cell, basis)


## The cells [method cells_for_turned] gives a turned part, asked where
## another part's boxes are rather than worked out whole. A turned cover is
## worked out cell by cell; for a Technic panel of 611 boxes that took
## 2.8 s, and a part dragged on a loop is at a new turn every frame, so
## 42081-1's arm held one frame that long each time its panel was asked.
## Whether a box of the part touches a box of the other's is the
## separating axis test of the two (a cell touches the turned box exactly
## when that test says so of the cell, and the other's box is its cells);
## where the two are within [constant UNSURE] of touching the cells there
## are asked as [method cells_for_turned] asks them, so a cell that only
## just touches is decided the way it always was.
class TurnedCover extends RefCounted:
	## Cells either side of touching where the boxes' test is not trusted
	## to say which, and the cells are asked: far above single precision's
	## rounding at a model's size.
	const UNSURE := 0.01
	var boxes: Array[AABB] = []
	var basis: Basis
	var cell: Vector3i
	## Each box's reach, in cells about [member cell], a little wider than
	## the cells it can touch: low then high corner, the high exclusive.
	var loose := PackedInt32Array()
	## The bound of [member loose].
	var bound := PackedInt32Array()
	## Box index -> [the cells it is scanned in (as loose), middle, axes,
	## reaches, the box's own share of each reach], as cells_for_turned
	## works them out; worked out when the box is first asked.
	var _exact: Dictionary = {}

	func _init(from: Array[AABB], origin_cell: Vector3i, turn: Basis) -> void:
		boxes = from
		basis = turn
		cell = origin_cell
		var ax := Vector3(absf(turn.x.x), absf(turn.x.y), absf(turn.x.z))
		var ay := Vector3(absf(turn.y.x), absf(turn.y.y), absf(turn.y.z))
		var az := Vector3(absf(turn.z.x), absf(turn.z.y), absf(turn.z.z))
		loose.resize(boxes.size() * 6)
		var n: int = 0
		for box: AABB in boxes:
			var lo := Vector3(box.position)
			var hi := lo + Vector3(box.size)
			var middle: Vector3 = turn * ((lo + hi) * 0.5)
			var h: Vector3 = (hi - lo) * 0.5
			var e: Vector3 = (ax * absf(h.x) + ay * absf(h.y) + az * absf(h.z)) + Vector3.ONE * UNSURE
			loose[n] = floori(middle.x - e.x)
			loose[n + 1] = floori(middle.y - e.y)
			loose[n + 2] = floori(middle.z - e.z)
			loose[n + 3] = ceili(middle.x + e.x)
			loose[n + 4] = ceili(middle.y + e.y)
			loose[n + 5] = ceili(middle.z + e.z)
			n += 6
		bound = BrickLattice._bound_of(loose)

	## [member loose] where the part stands.
	func loose_at() -> PackedInt32Array:
		return BrickLattice.moved_by(loose, cell)

	## Whether any cell of the cover is in one of [param theirs] (boxes as
	## the lattice keeps them, where they stand).
	func meets(theirs: PackedInt32Array) -> bool:
		if theirs.is_empty() or boxes.is_empty():
			return false
		var tb: PackedInt32Array = BrickLattice._bound_of(theirs)
		var x0: int = tb[0] - cell.x
		var y0: int = tb[1] - cell.y
		var z0: int = tb[2] - cell.z
		var x1: int = tb[3] - cell.x
		var y1: int = tb[4] - cell.y
		var z1: int = tb[5] - cell.z
		if not (bound[0] < x1 and x0 < bound[3] and bound[1] < y1 and y0 < bound[4]
				and bound[2] < z1 and z0 < bound[5]):
			return false
		for i: int in boxes.size():
			var o: int = i * 6
			if not (loose[o] < x1 and x0 < loose[o + 3] and loose[o + 1] < y1 and y0 < loose[o + 4]
					and loose[o + 2] < z1 and z0 < loose[o + 5]):
				continue
			var exact: Array = _exact_of(i)
			var scan: PackedInt32Array = exact[0]
			if not (scan[0] < x1 and x0 < scan[3] and scan[1] < y1 and y0 < scan[4]
					and scan[2] < z1 and z0 < scan[5]):
				continue
			var j: int = 0
			while j < theirs.size():
				var b0 := Vector3i(theirs[j] - cell.x, theirs[j + 1] - cell.y, theirs[j + 2] - cell.z)
				var b1 := Vector3i(theirs[j + 3] - cell.x, theirs[j + 4] - cell.y, theirs[j + 5] - cell.z)
				j += 6
				# Their box has a cell where this box is scanned.
				if not (scan[0] < b1.x and b0.x < scan[3] and scan[1] < b1.y and b0.y < scan[4]
						and scan[2] < b1.z and b0.z < scan[5]):
					continue
				var depth: float = _depth(exact, b0, b1)
				if depth > UNSURE:
					return true
				if depth >= -UNSURE and _cells_meet(exact, b0, b1):
					return true
		return false

	## How far box [param exact] and the box of cells [param b0] to
	## [param b1] are into each other along the fifteen lines that separate
	## them (below nought, apart), in cells.
	func _depth(exact: Array, b0: Vector3i, b1: Vector3i) -> float:
		var middle: Vector3 = exact[1]
		var axes: Array[Vector3] = exact[2]
		var own: PackedFloat64Array = exact[4]
		var centre := Vector3(b0 + b1) * 0.5
		var half := Vector3(b1 - b0) * 0.5
		var apart: Vector3 = middle - centre
		var least: float = INF
		for n: int in axes.size():
			var axis: Vector3 = axes[n]
			var reach: float = own[n] + half.x * absf(axis.x) + half.y * absf(axis.y) + half.z * absf(axis.z)
			least = minf(least, reach - absf(apart.dot(axis)))
		return least

	## Whether a cell of box [param exact] is in the box of cells [param b0]
	## to [param b1], each line of cells asked as cells_for_turned asks it.
	func _cells_meet(exact: Array, b0: Vector3i, b1: Vector3i) -> bool:
		var scan: PackedInt32Array = exact[0]
		var middle: Vector3 = exact[1]
		var axes: Array[Vector3] = exact[2]
		var reaches: PackedFloat64Array = exact[3]
		var z_from: int = scan[2]
		var z_to: int = scan[5] - 1
		for x: int in range(maxi(scan[0], b0.x), mini(scan[3], b1.x)):
			for y: int in range(maxi(scan[1], b0.y), mini(scan[4], b1.y)):
				var run: Vector2i = BrickLattice._line_run(middle, axes, reaches, x, y, z_from, z_to)
				if run.x <= run.y and run.x < b1.z and b0.z <= run.y:
					return true
		return false

	func _exact_of(i: int) -> Array:
		if _exact.has(i):
			return _exact[i]
		var box: AABB = boxes[i]
		var lo := Vector3(box.position)
		var hi := lo + Vector3(box.size)
		var low := Vector3(INF, INF, INF)
		var high := Vector3(-INF, -INF, -INF)
		for n: int in 8:
			var corner: Vector3 = basis * Vector3(
				hi.x if n & 1 else lo.x,
				hi.y if n & 2 else lo.y,
				hi.z if n & 4 else lo.z)
			low = low.min(corner)
			high = high.max(corner)
		var half: Vector3 = (hi - lo) * 0.5
		var middle: Vector3 = basis * ((lo + hi) * 0.5)
		var test: Array = BrickLattice._separating(basis, half)
		var axes: Array[Vector3] = test[0]
		var reaches: PackedFloat64Array = test[1]
		var own := PackedFloat64Array()
		for n: int in axes.size():
			var axis: Vector3 = axes[n]
			own.append(reaches[n] - 0.5 * (absf(axis.x) + absf(axis.y) + absf(axis.z)))
		var scan := PackedInt32Array([floori(low.x), floori(low.y), floori(low.z),
			ceili(high.x), ceili(high.y), ceili(high.z)])
		var out: Array = [scan, middle, axes, reaches, own]
		_exact[i] = out
		return out


## Whether a point is off the lattice: not on a cell corner on some axis,
## beyond float dust.
static func is_off_lattice(point: Vector3) -> bool:
	for axis: int in 3:
		var past: float = fposmod(point[axis], CELL)
		if past > 0.01 and past < CELL - 0.01:
			return true
	return false


## A cover cut back to the part it covers.
##
## A part's boxes are counted from the cell its origin is in. On the
## lattice that is exact; off it — a minifigure's parts, and whatever a
## figure stands on — it moves the cover down and back by up to a cell
## from the part: a flipper with its sole on a plate and its origin 3 LDU
## above it was reckoned from 2 LDU, and read as a cell into the plate,
## so a figure on flippers had to stand a LDU above it. So a square
## part's cover off the lattice is kept inside the part's own box, placed
## where it is and rounded out to whole cells. That only ever takes away
## cells the part is not in. (A turned part's cover is rounded out all
## round on purpose — a tipped section finds what it leans on by it —
## and is left alone.)
static func within(packed: PackedInt32Array, bounds: AABB, at: Transform3D) -> PackedInt32Array:
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for n: int in 8:
		var corner: Vector3 = at * (bounds.position + bounds.size * Vector3(
			n & 1, (n >> 1) & 1, (n >> 2) & 1))
		lo = lo.min(corner)
		hi = hi.max(corner)
	var from := Vector3i(int(floor((lo.x + 0.01) / CELL)), int(floor((lo.y + 0.01) / CELL)),
		int(floor((lo.z + 0.01) / CELL)))
	var to := Vector3i(int(ceil((hi.x - 0.01) / CELL)), int(ceil((hi.y - 0.01) / CELL)),
		int(ceil((hi.z - 0.01) / CELL)))
	var out := PackedInt32Array()
	var n: int = 0
	while n + 5 < packed.size():
		var a := Vector3i(maxi(packed[n], from.x), maxi(packed[n + 1], from.y),
			maxi(packed[n + 2], from.z))
		var b := Vector3i(mini(packed[n + 3], to.x), mini(packed[n + 4], to.y),
			mini(packed[n + 5], to.z))
		if a.x < b.x and a.y < b.y and a.z < b.z:
			out.append_array([a.x, a.y, a.z, b.x, b.y, b.z])
		n += 6
	return out


## Loose cells merged into runs along x.
static func compress(cells: Array[Vector3i]) -> PackedInt32Array:
	var out := PackedInt32Array()
	if cells.is_empty():
		return out
	var rows: Dictionary = {}       ## Vector2i(y, z) -> the x of each cell
	for cell: Vector3i in cells:
		var key := Vector2i(cell.y, cell.z)
		# Read out, appended to, put back. A PackedInt32Array is a value
		# in GDScript, so appending to what a Dictionary hands you
		# appends to a copy and the lattice comes back empty — which
		# reads as every collision and every support quietly vanishing.
		var xs: PackedInt32Array = rows.get(key, PackedInt32Array())
		xs.append(cell.x)
		rows[key] = xs
	## "x from, x to, z" -> the y it was found at, so layers that are the
	## same shape become one box instead of one box each.
	##
	## This matters only for turned parts, and it is the difference
	## between a usable number of boxes and an unusable one. A 2x4
	## turned about y has twelve identical layers: merged, forty boxes;
	## unmerged, four hundred and eighty, and comparing two of those is
	## a quarter of a million integer tests. The section probe stopped
	## finishing.
	var runs: Dictionary = {}
	for key: Vector2i in rows:
		var xs: PackedInt32Array = rows[key]
		xs.sort()
		var run_from: int = xs[0]
		var last: int = xs[0]
		for n: int in range(1, xs.size()):
			if xs[n] == last or xs[n] == last + 1:
				last = xs[n]
				continue
			_note_run(runs, run_from, last + 1, key.y, key.x)
			run_from = xs[n]
			last = xs[n]
		_note_run(runs, run_from, last + 1, key.y, key.x)

	return _boxes_of_runs(runs)


## [method compress]'s runs along x, "x from, x to, z" -> the y of each, as
## boxes: the runs at the same x and z on rows next to each other, one box.
static func _boxes_of_runs(runs: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for key: Vector3i in runs:
		var ys: PackedInt32Array = runs[key]
		ys.sort()
		var from_y: int = ys[0]
		var last_y: int = ys[0]
		for n: int in range(1, ys.size()):
			if ys[n] == last_y or ys[n] == last_y + 1:
				last_y = ys[n]
				continue
			out.append_array(PackedInt32Array([
				key.x, from_y, key.z, key.y, last_y + 1, key.z + 1]))
			from_y = ys[n]
			last_y = ys[n]
		out.append_array(PackedInt32Array([
			key.x, from_y, key.z, key.y, last_y + 1, key.z + 1]))
	return out


static func _note_run(runs: Dictionary, from_x: int, to_x: int,
		z: int, y: int) -> void:
	var key := Vector3i(from_x, to_x, z)
	var ys: PackedInt32Array = runs.get(key, PackedInt32Array())
	ys.append(y)
	runs[key] = ys


## The cells inside a set of boxes.
##
## For anything that still wants cells. Going this way round matters for
## a turned part: working its cover out tests every candidate cell
## against the turned box, and doing that once for the boxes and again
## for the cells runs the expensive half twice. The boxes already know
## the answer.
## The boxes a brick occupies here, or nothing if it is not here.
func boxes_of(brick_id: int) -> PackedInt32Array:
	return _boxes.get(brick_id, PackedInt32Array())


## The same boxes, moved by whole cells.
##
## For asking what sits on top of something: a brick's boxes lifted one
## cell is exactly the space its studs would reach into, and whatever
## overlaps that is resting on it.
static func moved_by(packed: PackedInt32Array, by: Vector3i) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(packed.size())
	var n: int = 0
	while n < packed.size():
		out[n] = packed[n] + by.x
		out[n + 1] = packed[n + 1] + by.y
		out[n + 2] = packed[n + 2] + by.z
		out[n + 3] = packed[n + 3] + by.x
		out[n + 4] = packed[n + 4] + by.y
		out[n + 5] = packed[n + 5] + by.z
		n += 6
	return out


## How many cells two sets of boxes have in common.
##
## The number a joint's strength is measured in, and the reason it is
## here: counting it by walking cells is nine thousand six hundred
## lattice lookups per brick, which is thirty-seven milliseconds a brick
## and six minutes for a ten thousand brick model. The overlap of two
## boxes is a box, so the count is a product of three subtractions.
static func shared_cells(a: PackedInt32Array, b: PackedInt32Array) -> int:
	var total: int = 0
	var i: int = 0
	while i < a.size():
		var j: int = 0
		while j < b.size():
			var wide: int = mini(a[i + 3], b[j + 3]) - maxi(a[i], b[j])
			if wide > 0:
				var high: int = mini(a[i + 4], b[j + 4]) - maxi(a[i + 1], b[j + 1])
				if high > 0:
					var deep: int = mini(a[i + 5], b[j + 5]) \
						- maxi(a[i + 2], b[j + 2])
					if deep > 0:
						total += wide * high * deep
			j += 6
		i += 6
	return total


## The cells [param b] shares with [param a] lifted one cell, with [param a]
## as it stands, and with [param b] lifted onto [param a], as Vector3i(lifted,
## standing, lifted the other way): what rests on each part and what the two
## already share (Stability.contacts). Counted in one pass, since the three
## differ only in y: a pair of boxes that meets across x and z is found once
## for all of them, and a pair of parts is compared once, not once each way.
##
## [param slices_a] is [method slices_of] [param a], or [] to compare its
## boxes one by one, and [param slices_b] the same of [param b]. A turned
## part's cover is a slice a cell deep for every z it spans ([method
## compress]): forty boxes for a turned 2 x 4, eight hundred for a big
## turned plate. Compared box against box, two of those are tens of
## thousands of tests, and on Orthanc (8,785 parts, 5,345 of them turned)
## the contact graph was 10.4 s of an 11 s weighing (2026-10-11). Sliced,
## each box of one meets only the other's slices at its own z; both sliced,
## the two meet z by z where their bounds and the slices' spans do. And a
## box of one that does not reach the other's bound meets none of it. The
## Cat D11's 125,000 pairs, most of them two of its motors' cable segments
## turned along the cable, were 15.4 s of a 48 s Stress with only [param a]
## sliced, every box of [param b] asked, and each pair counted each way.
static func shared_lifted(a: PackedInt32Array, slices_a: Array,
		b: PackedInt32Array, slices_b: Array = []) -> Vector3i:
	if a.is_empty() or b.is_empty():
		return Vector3i.ZERO
	# A few boxes against a few: every pair is fewer steps than the bounds.
	if slices_a.is_empty() and slices_b.is_empty() and a.size() * b.size() <= FEW_PAIRS * 36:
		return _meet_every(a, b)
	var bound_a: PackedInt32Array = slices_a[2] if not slices_a.is_empty() else _bound_of(a)
	var bound_b: PackedInt32Array = slices_b[2] if not slices_b.is_empty() else _bound_of(b)
	if not _may_meet(bound_a, 0, bound_b, 0):
		return Vector3i.ZERO
	if slices_a.is_empty() and slices_b.is_empty():
		return _meet_all(a, _reaching(a, _every(a), bound_b), b, _reaching(b, _every(b), bound_a))
	if slices_b.is_empty():
		return _across(b, _every(b), false, a, slices_a, bound_a,
			_reaching(a, slices_a[1], bound_b))
	if slices_a.is_empty():
		return _across(a, _every(a), true, b, slices_b, bound_b,
			_reaching(b, slices_b[1], bound_a))
	# Slice against slice at each z both have, then what is deeper than a
	# slice against the rest: each pair of boxes once.
	var a_rows: Array = slices_a[0]
	var b_rows: Array = slices_b[0]
	var a_spans: PackedInt32Array = slices_a[3]
	var b_spans: PackedInt32Array = slices_b[3]
	var out := Vector3i.ZERO
	for z: int in range(maxi(bound_a[2], bound_b[2]), mini(bound_a[5], bound_b[5])):
		var at_a: int = z - bound_a[2]
		var at_b: int = z - bound_b[2]
		# Two parts' slices at a z, side by side, not touching: the bounds
		# of their turned covers meet far more often than the covers do.
		var i: int = at_a * 4
		var j: int = at_b * 4
		if a_spans[i] < b_spans[j + 2] and b_spans[j] < a_spans[i + 2] \
				and b_spans[j + 1] <= a_spans[i + 3] and a_spans[i + 1] <= b_spans[j + 3]:
			out += _meet_all(a, a_rows[at_a], b, b_rows[at_b])
	var a_deeper: PackedInt32Array = _reaching(a, slices_a[1], bound_b)
	var b_deeper: PackedInt32Array = _reaching(b, slices_b[1], bound_a)
	if not a_deeper.is_empty():
		out += _across(a, a_deeper, true, b, slices_b, bound_b, b_deeper)
	if not b_deeper.is_empty():
		out += _across(b, b_deeper, false, a, slices_a, bound_a, PackedInt32Array())
	return out


## Whether two boxes ([param one] at offset [param i], [param other] at [param
## j]) can share a cell, either lifted onto the other or as they stand: across
## x and z, and in y each from no higher than the other's top.
static func _may_meet(one: PackedInt32Array, i: int, other: PackedInt32Array, j: int) -> bool:
	return one[i] < other[j + 3] and other[j] < one[i + 3] \
		and one[i + 2] < other[j + 5] and other[j + 2] < one[i + 5] \
		and other[j + 1] <= one[i + 4] and one[i + 1] <= other[j + 4]


## The offsets of every box in [param packed].
static func _every(packed: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(packed.size() / 6)
	for n: int in out.size():
		out[n] = n * 6
	return out


## Of [param offsets] into [param packed], those of boxes that reach [param
## bound], the other part's, as _may_meet has it.
static func _reaching(packed: PackedInt32Array, offsets: PackedInt32Array,
		bound: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i: int in offsets:
		if _may_meet(packed, i, bound, 0):
			out.append(i)
	return out


## What boxes [param mine] of [param a] and [param theirs] of [param b]
## share, as [method shared_lifted] counts it.
static func _meet_all(a: PackedInt32Array, mine: PackedInt32Array,
		b: PackedInt32Array, theirs: PackedInt32Array) -> Vector3i:
	var lifted: int = 0
	var standing: int = 0
	var other: int = 0
	for j: int in theirs:
		for i: int in mine:
			var wide: int = mini(a[i + 3], b[j + 3]) - maxi(a[i], b[j])
			# Apart in y every way: each from above the other's top.
			if wide > 0 and b[j + 1] <= a[i + 4] and a[i + 1] <= b[j + 4]:
				var deep: int = mini(a[i + 5], b[j + 5]) - maxi(a[i + 2], b[j + 2])
				if deep > 0:
					lifted += wide * deep * maxi(0,
						mini(a[i + 4] + 1, b[j + 4]) - maxi(a[i + 1] + 1, b[j + 1]))
					standing += wide * deep * maxi(0,
						mini(a[i + 4], b[j + 4]) - maxi(a[i + 1], b[j + 1]))
					other += wide * deep * maxi(0,
						mini(b[j + 4] + 1, a[i + 4]) - maxi(b[j + 1] + 1, a[i + 1]))
	return Vector3i(lifted, standing, other)


## Pairs of boxes up to which [method shared_lifted] compares every one.
const FEW_PAIRS := 16


## [method _meet_all] of every box of each.
static func _meet_every(a: PackedInt32Array, b: PackedInt32Array) -> Vector3i:
	var lifted: int = 0
	var standing: int = 0
	var other: int = 0
	var j: int = 0
	while j < b.size():
		var i: int = 0
		while i < a.size():
			var wide: int = mini(a[i + 3], b[j + 3]) - maxi(a[i], b[j])
			if wide > 0 and b[j + 1] <= a[i + 4] and a[i + 1] <= b[j + 4]:
				var deep: int = mini(a[i + 5], b[j + 5]) - maxi(a[i + 2], b[j + 2])
				if deep > 0:
					lifted += wide * deep * maxi(0,
						mini(a[i + 4] + 1, b[j + 4]) - maxi(a[i + 1] + 1, b[j + 1]))
					standing += wide * deep * maxi(0,
						mini(a[i + 4], b[j + 4]) - maxi(a[i + 1], b[j + 1]))
					other += wide * deep * maxi(0,
						mini(b[j + 4] + 1, a[i + 4]) - maxi(b[j + 1] + 1, a[i + 1]))
			i += 6
		j += 6
	return Vector3i(lifted, standing, other)


## [param offsets] of [param outer]'s boxes against [param inner]'s slices
## ([param slices], its bound [param bound]) at each z they span, and
## against [param deep_ones], those of its deeper boxes to compare; [param
## outer_is_a]: whether [param outer] is [method shared_lifted]'s a.
static func _across(outer: PackedInt32Array, offsets: PackedInt32Array, outer_is_a: bool,
		inner: PackedInt32Array, slices: Array, bound: PackedInt32Array,
		deep_ones: PackedInt32Array) -> Vector3i:
	var rows: Array = slices[0]
	var spans: PackedInt32Array = slices[3]
	var out := Vector3i.ZERO
	var one := PackedInt32Array([0])
	for j: int in offsets:
		if not _may_meet(outer, j, bound, 0):
			continue
		one[0] = j
		for z: int in range(maxi(outer[j + 2], bound[2]), mini(outer[j + 5], bound[5])):
			var at: int = (z - bound[2]) * 4
			if outer[j] >= spans[at + 2] or spans[at] >= outer[j + 3] \
					or spans[at + 1] > outer[j + 4] or outer[j + 1] > spans[at + 3]:
				continue
			out += _meet_all(outer, one, inner, rows[z - bound[2]]) if outer_is_a \
				else _meet_all(inner, rows[z - bound[2]], outer, one)
		if not deep_ones.is_empty():
			out += _meet_all(outer, one, inner, deep_ones) if outer_is_a \
				else _meet_all(inner, deep_ones, outer, one)
	return out


## Boxes a cell deep, by the z they are at, and the deeper ones apart:
## [Array, by z from the bound's lowest, of the offsets into [param packed]
## of the boxes a cell deep there; PackedInt32Array of the other offsets;
## their bound (_bound_of); PackedInt32Array, four a z, of where that z's
## slice spans in x and y, low x, low y, high x, high y, and nothing (low
## past high) where there is none]. For [method shared_lifted]: indexed by
## z, not looked up in a Dictionary, as it is asked every z two parts share.
static func slices_of(packed: PackedInt32Array) -> Array:
	var bound: PackedInt32Array = _bound_of(packed)
	var depth: int = bound[5] - bound[2] if not bound.is_empty() else 0
	var rows: Array = []
	rows.resize(depth)
	for k: int in depth:
		rows[k] = PackedInt32Array()
	var spans := PackedInt32Array()
	spans.resize(depth * 4)
	for k: int in depth:
		spans[k * 4] = 0x7FFFFFFF
		spans[k * 4 + 1] = 0x7FFFFFFF
		spans[k * 4 + 2] = -0x7FFFFFFF
		spans[k * 4 + 3] = -0x7FFFFFFF
	var deep := PackedInt32Array()
	var n: int = 0
	while n < packed.size():
		if packed[n + 5] - packed[n + 2] == 1:
			var k: int = packed[n + 2] - bound[2]
			var at: PackedInt32Array = rows[k]
			at.append(n)
			rows[k] = at
			spans[k * 4] = mini(spans[k * 4], packed[n])
			spans[k * 4 + 1] = mini(spans[k * 4 + 1], packed[n + 1])
			spans[k * 4 + 2] = maxi(spans[k * 4 + 2], packed[n + 3])
			spans[k * 4 + 3] = maxi(spans[k * 4 + 3], packed[n + 4])
		else:
			deep.append(n)
		n += 6
	return [rows, deep, bound, spans]


## The lowest and highest cell a set of boxes covers, as [low, high].
##
## The same two corners walking every cell would find, in six reads per
## box instead of nine thousand six hundred per brick. A box already is
## its corners; expanding it to cells to find them back was most of what
## checking a large model cost.
static func corners_in(packed: PackedInt32Array) -> Array:
	if packed.is_empty():
		return []
	var lo := Vector3i(packed[0], packed[1], packed[2])
	var hi := Vector3i(packed[3] - 1, packed[4] - 1, packed[5] - 1)
	var n: int = 6
	while n < packed.size():
		lo = Vector3i(mini(lo.x, packed[n]), mini(lo.y, packed[n + 1]),
			mini(lo.z, packed[n + 2]))
		hi = Vector3i(maxi(hi.x, packed[n + 3] - 1),
			maxi(hi.y, packed[n + 4] - 1), maxi(hi.z, packed[n + 5] - 1))
		n += 6
	return [lo, hi]


## How many cells boxes cover, counted as [method cells_in] would count
## them, a box at a time and overlaps twice.
static func volume_of(packed: PackedInt32Array) -> int:
	var total: int = 0
	for n: int in range(0, packed.size(), 6):
		total += (packed[n + 3] - packed[n]) * (packed[n + 4] - packed[n + 1]) \
			* (packed[n + 5] - packed[n + 2])
	return total


static func cells_in(packed: PackedInt32Array) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var n: int = 0
	while n < packed.size():
		for x: int in range(packed[n], packed[n + 3]):
			for y: int in range(packed[n + 1], packed[n + 4]):
				for z: int in range(packed[n + 2], packed[n + 5]):
					out.append(Vector3i(x, y, z))
		n += 6
	return out


static func cells_for(
	boxes: Array[AABB], origin_cell: Vector3i, basis: Basis
) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for box: AABB in boxes:
		# Rotate the box's two opposite corners and take the span between
		# them: for an axis-aligned rotation the image of a box is a box.
		var lo := Vector3(box.position)
		var hi := lo + Vector3(box.size)
		var a: Vector3 = basis * lo
		var b: Vector3 = basis * hi
		var from := Vector3i(
			int(round(minf(a.x, b.x))),
			int(round(minf(a.y, b.y))),
			int(round(minf(a.z, b.z))))
		var to := Vector3i(
			int(round(maxf(a.x, b.x))),
			int(round(maxf(a.y, b.y))),
			int(round(maxf(a.z, b.z))))
		for x: int in range(from.x, to.x):
			for y: int in range(from.y, to.y):
				for z: int in range(from.z, to.z):
					out.append(origin_cell + Vector3i(x, y, z))
	return out


## The six cells that share a face with a cell. Touching, rather than
## merely being near: two cells that meet only at an edge or a corner
## are two bricks passing, not two bricks joined.
const NEIGHBOURS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]


## The twenty-six cells around a cell — faces, edges and corners.
##
## Touching, for something that is not square to the grid. Two cells
## that meet only at an edge are two bricks passing when both are on
## the grid, but a turned assembly meets a flat wall at a line or a
## corner and never squarely, so face-adjacency alone says a pylon
## resting against a hull is not touching it.
const AROUND: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0),
	Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	Vector3i(1, 1, 0), Vector3i(1, -1, 0), Vector3i(-1, 1, 0),
	Vector3i(-1, -1, 0), Vector3i(1, 0, 1), Vector3i(1, 0, -1),
	Vector3i(-1, 0, 1), Vector3i(-1, 0, -1), Vector3i(0, 1, 1),
	Vector3i(0, 1, -1), Vector3i(0, -1, 1), Vector3i(0, -1, -1),
	Vector3i(1, 1, 1), Vector3i(1, 1, -1), Vector3i(1, -1, 1),
	Vector3i(1, -1, -1), Vector3i(-1, 1, 1), Vector3i(-1, 1, -1),
	Vector3i(-1, -1, 1), Vector3i(-1, -1, -1),
]


## Whether an orientation is one of the twenty-four [method cells_for]
## can answer for exactly.
static func is_square_to_grid(basis: Basis) -> bool:
	return basis.is_equal_approx(snap_basis(basis))


## The cells a part fills when it is NOT square to the grid.
##
## [method cells_for] spans two rotated corners, which is the rotated
## box only for the twenty-four orientations it documents as its
## precondition. Anything else spans a diagonal, so the caller used to
## square the basis up first and a brick turned thirty degrees reserved
## exactly the cells of a brick turned none: nearly a stud of real
## plastic outside its own reservation, and empty air inside it. Overlap,
## floating and connectedness were all then answering about a shape that
## was not there — which is worse than refusing to answer, because it
## reads as a verdict.
##
## This walks the cells the turned box could reach and keeps the ones it
## actually touches. The test is the cell's centre against the box grown
## by the cell's own reach along each of the box's axes, which is the
## standard separating-axis test with the box's three axes: it can say
## yes to a cell the box only nearly touches, and never no to one it
## does. Over-reserving is the safe direction — it refuses a placement
## that would have fitted, rather than passing one that does not.
static func cells_for_turned(
	boxes: Array[AABB], origin_cell: Vector3i, basis: Basis
) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var taken: Dictionary = {}

	for box: AABB in boxes:
		var lo := Vector3(box.position)
		var hi := lo + Vector3(box.size)
		var low := Vector3(INF, INF, INF)
		var high := Vector3(-INF, -INF, -INF)
		for n: int in 8:
			var corner: Vector3 = basis * Vector3(
				hi.x if n & 1 else lo.x,
				hi.y if n & 2 else lo.y,
				hi.z if n & 4 else lo.z)
			low = low.min(corner)
			high = high.max(corner)

		# The turned box, as a centre, three axes and three half-widths,
		# and the fifteen separating axes with how far apart along each a
		# cell and the box can be and still touch — worked out once per
		# box. They were worked out again for every cell, which on a turned
		# 2 x 4 is twenty thousand times: an Orthanc of a thousand angled
		# bricks took three minutes to place, on the one thread the app
		# answers on, so every look the design asked for timed out.
		var half: Vector3 = (hi - lo) * 0.5
		var middle: Vector3 = basis * ((lo + hi) * 0.5)
		var test: Array = _separating(basis, half)
		var axes: Array[Vector3] = test[0]
		var reaches: PackedFloat64Array = test[1]

		var z_from: int = floori(low.z)
		var z_to: int = ceili(high.z) - 1
		for x: int in range(floori(low.x), ceili(high.x)):
			for y: int in range(floori(low.y), ceili(high.y)):
				var run: Vector2i = _line_run(middle, axes, reaches, x, y, z_from, z_to)
				for z: int in range(run.x, run.y + 1):
					var cell: Vector3i = origin_cell + Vector3i(x, y, z)
					if taken.has(cell):
						continue
					taken[cell] = true
					out.append(cell)
	return out


## The run of cells a turned box touches along the line of cells at
## [param x], [param y], within [param z_from] to [param z_to]: Vector2i(first,
## last), last below first for none. Along a line of cells the ones that
## touch are one run: the box grown by a cell is convex. So the run's ends,
## from the fifteen slabs ([method _separating]), settled by the exact test,
## so a cell that only just touches is decided the way it always was.
static func _line_run(middle: Vector3, axes: Array[Vector3], reaches: PackedFloat64Array,
		x: int, y: int, z_from: int, z_to: int) -> Vector2i:
	var px: float = float(x) + 0.5
	var py: float = float(y) + 0.5
	var t0: float = -INF
	var t1: float = INF
	for n: int in axes.size():
		var axis: Vector3 = axes[n]
		var k: float = middle.dot(axis) - px * axis.x - py * axis.y
		var r: float = reaches[n]
		if absf(axis.z) < 0.000001:
			# The same for every cell of the line. Within RUN_UNSURE of
			# touching the exact test says, as boxes_for_turned leaves it
			# to: k rounds otherwise than the test's own sum, and with
			# u9109 turned a few hundredths of a degree a cell 2e-7 inside
			# was out by k and in by the test (turned_probe).
			if absf(k) > r + RUN_UNSURE:
				return Vector2i(0, -1)
			continue
		var a: float = (k - r) / axis.z
		var b: float = (k + r) / axis.z
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
		if t0 > t1 + 1.0:
			return Vector2i(0, -1)
	var first: int = clampi(ceili(t0 - 0.5), z_from, z_to + 1)
	var last: int = clampi(floori(t1 - 0.5), z_from - 1, z_to)
	while first - 1 >= z_from and _touches_with(middle, axes,
			reaches, Vector3(px, py, float(first - 1) + 0.5)):
		first -= 1
	while first <= z_to and not _touches_with(middle, axes,
			reaches, Vector3(px, py, float(first) + 0.5)):
		first += 1
	while last + 1 <= z_to and _touches_with(middle, axes,
			reaches, Vector3(px, py, float(last + 1) + 0.5)):
		last += 1
	while last >= first and not _touches_with(middle, axes,
			reaches, Vector3(px, py, float(last) + 0.5)):
		last -= 1
	return Vector2i(first, last)


## The fifteen separating axes for a turned box and a unit cell, and for
## each the farthest apart along it they can be and still touch: the
## same axes and reaches [method _touches] works out, once.
static func _separating(basis: Basis, half: Vector3) -> Array:
	var axes: Array[Vector3] = [
		Vector3.RIGHT, Vector3.UP, Vector3.BACK,
		basis[0].normalized(), basis[1].normalized(),
		basis[2].normalized()]
	for n: int in 3:
		for m: int in 3:
			var cross: Vector3 = axes[n].cross(axes[3 + m])
			if cross.length_squared() > 0.000001:
				axes.append(cross.normalized())
	var widths := PackedFloat32Array([half.x, half.y, half.z])
	var reaches := PackedFloat64Array()
	for axis: Vector3 in axes:
		var cell_reach: float = 0.5 * (absf(axis.x) + absf(axis.y)
			+ absf(axis.z))
		var box_reach: float = 0.0
		for n: int in 3:
			box_reach += widths[n] * absf(axis.dot(basis[n].normalized()))
		reaches.append(cell_reach + box_reach)
	return [axes, reaches]


## [method _touches], with its axes and reaches worked out already.
static func _touches_with(middle: Vector3, axes: Array[Vector3],
		reaches: PackedFloat64Array, at: Vector3) -> bool:
	var apart: Vector3 = middle - at
	for n: int in axes.size():
		if absf(apart.dot(axes[n])) > reaches[n]:
			return false
	return true


## Whether a unit cell centred at [param at] is touched by the turned
## box given by its centre, its three axes and its three half-widths.
##
## The fifteen axes of a separating-axis test: the cell's three, the
## box's three, and the nine cross products. Anything less is an
## over-estimate, and the over-estimate is expensive here — measuring a
## turned part by a box grown along its own axes swells it by nearly a
## whole cell on every side, so a three-plate blade at an angle
## collided with everything it merely passed near. A design that had
## worked out a fifty-degree rake for its pylons hit exactly that,
## spent its remaining turns opening tenth-of-a-plate clearances by
## hand, and finished with nothing built.
static func _touches(middle: Vector3, basis: Basis, half: Vector3,
		at: Vector3) -> bool:
	var apart: Vector3 = middle - at
	var axes: Array[Vector3] = [
		Vector3.RIGHT, Vector3.UP, Vector3.BACK,
		basis[0].normalized(), basis[1].normalized(),
		basis[2].normalized()]
	for n: int in 3:
		for m: int in 3:
			var cross: Vector3 = axes[n].cross(axes[3 + m])
			if cross.length_squared() > 0.000001:
				axes.append(cross.normalized())

	var widths := PackedFloat32Array([half.x, half.y, half.z])
	for axis: Vector3 in axes:
		# Half the cell, projected: a unit cube reaches this far along
		# any direction.
		var cell_reach: float = 0.5 * (absf(axis.x) + absf(axis.y)
			+ absf(axis.z))
		var box_reach: float = 0.0
		for n: int in 3:
			box_reach += widths[n] * absf(axis.dot(basis[n].normalized()))
		if absf(apart.dot(axis)) > cell_reach + box_reach:
			return false
	return true


## Would a part placed here overlap anything already placed?
##
## ``ignore`` lets a brick being dragged not collide with itself.
func collides(cells: Array[Vector3i], ignore: int = 0) -> bool:
	return collides_boxes(compress(cells), ignore)


## Which bricks a placement would run into. Useful for telling someone why.
func blockers(cells: Array[Vector3i], ignore: int = 0) -> PackedInt64Array:
	return blockers_boxes(compress(cells), ignore)


## Whether to keep the column index that [method surface_under] reads.
##
## Keeping it is two thirds of what it costs to occupy a brick — 2.5
## seconds of the 3.8 it takes to place four hundred of them, and a third
## of the time it takes to check a design. Exactly one caller ever asks
## for it: the builder, working out where a brick would land under the
## pointer. The scratch lattices a design is checked against never do, so
## they turn it off and do not pay for it.
var keeps_columns: bool = true


## Put a brick in, as boxes.
func occupy_boxes(brick_id: int, packed: PackedInt32Array) -> void:
	revision += 1
	_hand_cells.erase(brick_id)
	_boxes[brick_id] = packed
	_bounds[brick_id] = _bound_of(packed)
	_reach_round(_bounds[brick_id])
	var rows: Array = _rows_of(packed, _bounds[brick_id]) \
		if packed.size() > ROWS_FROM * 6 else []
	if rows.is_empty():
		_rows.erase(brick_id)
	else:
		_rows[brick_id] = rows
	_into_buckets(brick_id, _bounds[brick_id])


## [param packed] as [method occupy_moved] takes a cover: [the boxes, their
## bound, their rows], worked out as [method occupy_boxes] works them out.
## Safe off the main thread: a big section's covers are worked out on a
## worker before it is kept (GrabDrag), and the bound and rows of 132 turned
## parts, 60,000 boxes, were 58 ms of the frame that kept them.
static func cover_for(packed: PackedInt32Array) -> Array:
	var bound: PackedInt32Array = _bound_of(packed)
	return [packed, bound, _rows_of(packed, bound) if packed.size() > ROWS_FROM * 6 else []]


## A brick's cover as the lattice holds it, [its boxes, their bound, its
## rows], to be put back by [method occupy_moved] once it has been let go
## of: what a move of a selection takes out before it asks where the
## selection may go.
func cover_of(brick_id: int) -> Array:
	return [_boxes.get(brick_id, PackedInt32Array()), _bounds.get(brick_id, PackedInt32Array()),
		_rows.get(brick_id, [])]


## [param cover] ([method cover_of]) moved [param by] whole cells, as
## [method occupy_moved] would put it in: a step's, whose part the model
## carried that far (Builder.move_history).
static func cover_moved(cover: Array, by: Vector3i) -> Array:
	if by == Vector3i.ZERO or cover.size() < 3:
		return cover
	var bound: PackedInt32Array = cover[1]
	var rows: Array = cover[2]
	return [moved_by(cover[0], by), moved_by(bound, by) if bound.size() >= 6 else bound,
		rows if rows.is_empty() else [int(rows[0]) + by.y, int(rows[1]) + by.z, rows[2], rows[3],
			rows[4], rows[5], rows[6]]]


## Put a brick in by a cover it had ([method cover_of]), moved [param by]
## whole cells: a part moved without turning covers the same cells, moved.
## Its boxes are moved, and its bound and rows (laid out relative to their
## low corner) carried over, rather than worked out again from the part:
## for a Technic part, a cover of hundreds of boxes, that was most of a
## millisecond, and a move of a selection of thousands of them, its undo
## and its redo did it for each part.
func occupy_moved(brick_id: int, cover: Array, by: Vector3i) -> void:
	var packed: PackedInt32Array = cover[0]
	if by != Vector3i.ZERO:
		packed = moved_by(packed, by)
	revision += 1
	_hand_cells.erase(brick_id)
	_boxes[brick_id] = packed
	var bound: PackedInt32Array = cover[1]
	if bound.size() < 6:
		bound = _bound_of(packed)
	elif by != Vector3i.ZERO:
		bound = moved_by(bound, by)
	_bounds[brick_id] = bound
	_reach_round(bound)
	var rows: Array = cover[2]
	if rows.is_empty():
		_rows.erase(brick_id)
	else:
		_rows[brick_id] = [int(rows[0]) + by.y, int(rows[1]) + by.z, rows[2], rows[3], rows[4],
			rows[5], rows[6]]
	_into_buckets(brick_id, bound)


## Move a brick that is in by whole cells, as [method occupy_moved] puts
## one in: its boxes moved, its bound and rows carried over, and only the
## buckets it leaves and the ones it comes into changed. A stud's move
## leaves most of a part's buckets as they were, and an undo of a move of
## thousands of parts let go of every one and took it again.
func shift(brick_id: int, by: Vector3i) -> void:
	var packed: PackedInt32Array = _boxes.get(brick_id, PackedInt32Array())
	var bound: PackedInt32Array = _bounds.get(brick_id, PackedInt32Array())
	if packed.is_empty() or bound.size() < 6:
		var cover: Array = cover_of(brick_id)
		release(brick_id)
		occupy_moved(brick_id, cover, by)
		return
	if by == Vector3i.ZERO:
		return
	revision += 1
	var moved: PackedInt32Array = moved_by(bound, by)
	_rebucket(brick_id, bound, moved)
	# Its top moves with it in the columns it stays in too.
	_drop_tops(moved)
	_boxes[brick_id] = moved_by(packed, by)
	_bounds[brick_id] = moved
	_reach_round(moved)
	var rows: Array = _rows.get(brick_id, [])
	if not rows.is_empty():
		_rows[brick_id] = [int(rows[0]) + by.y, int(rows[1]) + by.z, rows[2], rows[3], rows[4],
			rows[5], rows[6]]


## [param brick_id] out of the buckets and columns bound [param was] reaches
## and [param now] does not, and into those [param now] reaches and [param
## was] did not.
func _rebucket(brick_id: int, was: PackedInt32Array, now: PackedInt32Array) -> void:
	var a: Array = _bucket_span(was)
	var b: Array = _bucket_span(now)
	for side: int in 2:
		var from: Array = a if side == 0 else b
		var other: Array = b if side == 0 else a
		for bx: int in range(from[0], from[3] + 1):
			var x_in: bool = bx >= other[0] and bx <= other[3]
			for bz: int in range(from[2], from[5] + 1):
				var z_in: bool = x_in and bz >= other[2] and bz <= other[5]
				for by: int in range(from[1], from[4] + 1):
					if z_in and by >= other[1] and by <= other[4]:
						continue
					var key := Vector3i(bx, by, bz)
					if side == 0:
						_take_out(_bucket, key, brick_id)
					else:
						var here: PackedInt64Array = _bucket.get(key, PackedInt64Array())
						_bucket.erase(key)
						here.append(brick_id)
						_bucket[key] = here
				if z_in:
					continue
				var flat := Vector2i(bx, bz)
				_column_top.erase(flat)
				if side == 0:
					_take_out(_column_bucket, flat, brick_id)
				else:
					var column: PackedInt64Array = _column_bucket.get(flat, PackedInt64Array())
					_column_bucket.erase(flat)
					column.append(brick_id)
					_column_bucket[flat] = column


## The buckets a bound reaches, low and high on each axis, both inclusive.
static func _bucket_span(bound: PackedInt32Array) -> Array:
	return [_floor_div(bound[0], BUCKET), _floor_div(bound[1], BUCKET),
		_floor_div(bound[2], BUCKET), _floor_div(bound[3] - 1, BUCKET),
		_floor_div(bound[4] - 1, BUCKET), _floor_div(bound[5] - 1, BUCKET)]


## [param brick_id] into every bucket its bound reaches, and every column.
##
## By the bound, not box by box: a bucket holds every brick that might have
## a box in it, and whoever reads one tests the boxes. Found box by box, a
## Technic part's cover of hundreds of boxes was hundreds of bucket keys
## worked out and merged, at every put in and every let go: on a 4,139-part
## set (305,648 boxes) two and a half seconds for the lot.
func _into_buckets(brick_id: int, bound: PackedInt32Array) -> void:
	if bound.size() < 6:
		return
	for bx: int in range(_floor_div(bound[0], BUCKET), _floor_div(bound[3] - 1, BUCKET) + 1):
		for bz: int in range(_floor_div(bound[2], BUCKET), _floor_div(bound[5] - 1, BUCKET) + 1):
			for by: int in range(_floor_div(bound[1], BUCKET), _floor_div(bound[4] - 1, BUCKET) + 1):
				var key := Vector3i(bx, by, bz)
				var here: PackedInt64Array = _bucket.get(key, PackedInt64Array())
				# Out of the dictionary while it grows, so it grows in place
				# rather than being copied whole first (_take_out).
				_bucket.erase(key)
				here.append(brick_id)
				_bucket[key] = here
			var flat := Vector2i(bx, bz)
			var column: PackedInt64Array = _column_bucket.get(flat, PackedInt64Array())
			_column_bucket.erase(flat)
			column.append(brick_id)
			_column_bucket[flat] = column
			var top: Variant = _column_top.get(flat)
			if top != null and bound[4] > int(top):
				_column_top[flat] = bound[4]


## [param brick_id] out of every bucket and column its bound reaches.
func _out_of_buckets(brick_id: int, bound: PackedInt32Array) -> void:
	if bound.size() < 6:
		return
	for bx: int in range(_floor_div(bound[0], BUCKET), _floor_div(bound[3] - 1, BUCKET) + 1):
		for bz: int in range(_floor_div(bound[2], BUCKET), _floor_div(bound[5] - 1, BUCKET) + 1):
			for by: int in range(_floor_div(bound[1], BUCKET), _floor_div(bound[4] - 1, BUCKET) + 1):
				_take_out(_bucket, Vector3i(bx, by, bz), brick_id)
			_take_out(_column_bucket, Vector2i(bx, bz), brick_id)
			_column_top.erase(Vector2i(bx, bz))


## The columns [param bound] reaches, their tops to be worked out again.
func _drop_tops(bound: PackedInt32Array) -> void:
	for bx: int in range(_floor_div(bound[0], BUCKET), _floor_div(bound[3] - 1, BUCKET) + 1):
		for bz: int in range(_floor_div(bound[2], BUCKET), _floor_div(bound[5] - 1, BUCKET) + 1):
			_column_top.erase(Vector2i(bx, bz))


## The highest top of the bounds of the bricks in column bucket [param
## column] ([member _column_top]), or a long way down for none: nothing
## there reaches higher, so nothing over it is near anything there.
func _column_top_at(column: Vector2i) -> int:
	var known: Variant = _column_top.get(column)
	if known != null:
		return known
	var top: int = -(1 << 29)
	var here: Variant = _column_bucket.get(column)
	if here != null:
		for brick_id: int in here:
			var bound: PackedInt32Array = _bounds.get(brick_id, PackedInt32Array())
			top = maxi(top, bound[4] if bound.size() == 6 else 1 << 29)
	_column_top[column] = top
	return top


## Each column bucket's bricks, the highest top first (a brick with no bound
## first of all), worked out once a [member revision] ([method rise_footing]):
## a drag over a tower's columns read every brick of each at every move, 8 to
## 21 ms of a move on Orthanc (bigdrag).
var _by_top: Dictionary = {}
var _by_top_revision: int = -1


func _column_by_top(column: Vector2i) -> PackedInt64Array:
	if _by_top_revision != revision:
		_by_top.clear()
		_by_top_revision = revision
	var known: Variant = _by_top.get(column)
	if known != null:
		return known
	var out := PackedInt64Array()
	var here: Variant = _column_bucket.get(column)
	if here != null:
		var ids: PackedInt64Array = here
		# Sorted natively: each key the depth under the highest top, over its
		# place in the column.
		var keys := PackedInt64Array()
		keys.resize(ids.size())
		for n: int in ids.size():
			var bound: PackedInt32Array = _bounds.get(ids[n], PackedInt32Array())
			var top: int = bound[4] if bound.size() == 6 else 1 << 29
			keys[n] = (((1 << 30) - top) << 24) | n
		keys.sort()
		out.resize(ids.size())
		for n: int in keys.size():
			out[n] = ids[keys[n] & ((1 << 24) - 1)]
	_by_top[column] = out
	return out


## Whether anything's bound reaches up into [param box] from the columns
## under it: false where every column bucket its x and z reach tops out at
## or under its bottom, so that [method near_bounds] would find nothing.
func reaches_into(box: PackedInt32Array) -> bool:
	for bx: int in range(_floor_div(box[0], BUCKET), _floor_div(box[3] - 1, BUCKET) + 1):
		for bz: int in range(_floor_div(box[2], BUCKET), _floor_div(box[5] - 1, BUCKET) + 1):
			if _column_top_at(Vector2i(bx, bz)) > box[1]:
				return true
	return false


## Which bricks these boxes would run into.
## [param skip] names bricks whose answer the caller already knows, and
## is consulted before the boxes are compared rather than after. A
## section asking what it runs into does not care about its own bricks,
## and comparing a turned brick with forty boxes against forty
## section-mates is sixty-four thousand tests to discard the lot.
func blockers_boxes(packed: PackedInt32Array, ignore: int = 0,
		skip: Dictionary = {}) -> PackedInt64Array:
	var found := PackedInt64Array()
	if packed.is_empty():
		return found
	var mine: PackedInt32Array = _bound_of(packed)
	var plain: bool = _plain(packed)
	# The buckets of the bound read in the order _near reads them, and what
	# is skipped never noted: everything a look for what is joined to a
	# part has found already was gathered whole first, a quarter of the look
	# from one part of Orthanc (bigmodels).
	var asked: Dictionary = {ignore: true}
	for bx: int in range(_floor_div(mine[0], BUCKET), _floor_div(mine[3] - 1, BUCKET) + 1):
		for by: int in range(_floor_div(mine[1], BUCKET), _floor_div(mine[4] - 1, BUCKET) + 1):
			for bz: int in range(_floor_div(mine[2], BUCKET), _floor_div(mine[5] - 1, BUCKET) + 1):
				var here: Variant = _bucket.get(Vector3i(bx, by, bz))
				if here == null:
					continue
				for other: int in here:
					if asked.has(other) or skip.has(other):
						continue
					asked[other] = true
					var bound: PackedInt32Array = _bounds.get(other, PackedInt32Array())
					if _overlaps_pairwise(mine, bound) \
							and _meets(packed, mine, plain, other, bound):
						found.append(other)
	found.append_array(_hand_met(packed, mine, plain, ignore, skip, false))
	return found


## The parts of sections out whose homes these boxes meet ([member
## kept_from]), but [param ignore] and those in [param skip], or where they go
## back to: what every room test asks besides what stands there ([method
## blockers_boxes]), and forgives none of. A stud in its tube or a pin in its
## hole is forgiven a part standing there, never a place kept: Put back meets
## nothing but what its parts met as built.
##
## The one gate, by membership, entered or not. The boxes go back with section
## S when they are a part of S's ([param ignore], the part moved: [method
## section_of]) or the act making them puts them in S ([param joins], the
## section a part not made yet goes into: Builder.joins_section). Those build
## in S's home as anywhere (S's parts keep their places to each other going
## back), and are asked instead where they go back to ([method _going_back]):
## above the ground, clear of every other home and of every part standing
## there. Boxes of no section ("") keep out of every home. The boxes a section
## moves to as it goes out or back (Sections._move) are no part's: [param
## joins] "". Any thread ([method kept_now]).
func kept_met(packed: PackedInt32Array, ignore: int = 0, skip: Dictionary = {},
		joins: String = "") -> PackedInt64Array:
	if packed.is_empty():
		return PackedInt64Array()
	return _kept_met(packed, _bound_of(packed), _plain(packed), ignore, skip, false, joins)


## What [method kept_met] finds where a part going back with its section
## would go back below the ground: no part. Put back is refused there
## (Sections._move), as a part standing there would refuse it.
const BELOW_GROUND := -1


## The section out the part [param brick_id] goes back with when it is put
## back ([member kept_from]), or "": none, or none out.
func section_of(brick_id: int) -> String:
	var now: Array = kept_now()
	if now.size() < 4:
		return ""
	return str((now[0] as Dictionary).get(brick_id, ""))


## The sections out the parts [param ids] go back with ([method section_of]),
## each once, "" among them for a part of none: what parts lifted together are
## asked as (Carry), the reserve read once for them all.
func sections_of(ids: Array) -> Array:
	var now: Array = kept_now()
	if now.size() < 4:
		return [""]
	var whose: Dictionary = now[0]
	var found: Array = []
	for brick_id: int in ids:
		var section: String = str(whose.get(brick_id, ""))
		if not found.has(section):
			found.append(section)
	return found if not found.is_empty() else [""]


## The reserve ([member kept_from]): on the window's thread read from it, and
## kept for a worker ([member _kept]); on any other, and on a copy, the one
## kept. [] with none out.
func kept_now() -> Array:
	if kept_from.is_valid() and OS.get_thread_caller_id() == OS.get_main_thread_id():
		var now: Array = kept_from.call()
		if not _same_reserve(now, _kept):
			_kept_lock.lock()
			_kept = now
			_kept_lock.unlock()
		return now
	_kept_lock.lock()
	var held: Array = _kept
	_kept_lock.unlock()
	return held


## The reserve taken now, on the window's thread, for a worker about to test
## rooms on this lattice: what [method kept_now] gives it until the window's
## thread asks again. A break out followed at once by a session's move asked
## nothing on the window's thread in between, and the move's worker found
## the reserve as it was before the break out.
func keep_for_worker() -> void:
	kept_now()


## This lattice's own reserve: [param now] ([method kept_now]'s, taken on the
## window's thread) with each part named by its key here, [param key_of] (its
## number in the world -> its key). What a check that builds a lattice of the
## model as it will be asks (Assistant._check): every part there as it will
## stand, the homes of the parts out found from where they will be, and what
## stands where a part goes back to found among all of them. A part not in
## [param key_of] is nowhere here, and left out. Up to sectgap5 the check
## asked a copy of the parts out alone (reserve_copy), and nothing stood
## where a member moved by edit_model went back to: half into Beside, it went
## through (sgrev2 F1).
func keep_reserve(now: Array, key_of: Dictionary) -> void:
	var made: Array = []
	if now.size() >= 4:
		var whose: Dictionary = {}
		var offsets: Dictionary = {}
		for brick_id: int in (now[0] as Dictionary):
			if key_of.has(brick_id):
				whose[key_of[brick_id]] = now[0][brick_id]
				offsets[key_of[brick_id]] = (now[1] as Dictionary).get(brick_id, Vector3.ZERO)
		var sections: Dictionary = {}
		for section: String in (now[3] as Dictionary):
			var record: Array = now[3][section]
			var touching: Dictionary = {}
			for brick_id: int in (record[1] as Dictionary):
				if key_of.has(brick_id):
					touching[key_of[brick_id]] = true
			sections[section] = [record[0], touching]
		made = [whose, offsets, now[2], sections]
	_kept_lock.lock()
	_kept = made
	_kept_lock.unlock()


## Sections out whose parts this lattice holds where an edit slid each whole
## by one move (section -> true), so that its offset takes the slide
## (Assemblies.out_follow) and its parts go back where they came from: not
## asked where they go back to. Set on a check's own lattice
## (Assistant._check), where every part stands and none is moving.
var sliding: Dictionary = {}


## Whether reserves [param a] and [param b] ([method kept_now]) are one: the
## world's Dictionaries the same ones (Builder.kept_now keeps them so).
static func _same_reserve(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	if a.size() < 4:
		return a.is_empty()
	return is_same(a[0], b[0]) and is_same(a[1], b[1]) and a[2] == b[2] and is_same(a[3], b[3])


## Whether any section is out whose home is kept ([method kept_now]).
func _kept_any() -> bool:
	return kept_now().size() >= 4


## How far a part of a section out at [param offset] (LDU) goes back, in
## whole cells.
static func _back(offset: Vector3) -> Vector3i:
	return Vector3i(roundi(-offset.x / CELL), roundi(-offset.y / CELL), roundi(-offset.z / CELL))


## [method kept_met], with the bound and [method _plain] of [param packed]
## given; only the first with [param first].
func _kept_met(packed: PackedInt32Array, mine: PackedInt32Array, plain: bool, ignore: int,
		skip: Dictionary, first: bool, joins: String = "") -> PackedInt64Array:
	var now: Array = kept_now()
	if now.size() < 4:
		return PackedInt64Array()
	# The section these boxes go back with: a part's own by its membership,
	# a part not made yet by the word of the act making it.
	var own: String = str((now[0] as Dictionary).get(ignore, "")) if ignore != 0 else joins
	var found: PackedInt64Array = _homes_met(packed, mine, plain, ignore, skip, first, now,
		own, _NONE)
	if not own.is_empty() and (found.is_empty() or not first):
		found.append_array(_going_back(packed, mine, plain, ignore, skip, first, now, own))
	return found


## One Dictionary for "nothing more to leave out" ([method _homes_met]).
const _NONE: Dictionary = {}


## For [method _kept_met] ([param now] its reserve): the parts of sections out
## whose homes [param packed] meets, but those of section [param own] (going
## back with it, or "") and those in [param skip] or [param met].
func _homes_met(packed: PackedInt32Array, mine: PackedInt32Array, plain: bool, ignore: int,
		skip: Dictionary, first: bool, now: Array, own: String, met_as_built: Dictionary) -> PackedInt64Array:
	var found := PackedInt64Array()
	var whose: Dictionary = now[0]
	var offsets: Dictionary = now[1]
	# A part of a section out stands its offset from its home, in the
	# buckets the lattice keeps it in: the boxes asked, moved back the other
	# way, find there the parts whose homes they could meet. Each part of
	# every section out asked in turn, an aim over Base's home with Base out
	# on Orthanc took 17 to 43 ms, against 5 on pre261 (sectrev2 cost).
	for way: Vector3 in now[2]:
		var back: Vector3i = _back(way)
		var there: PackedInt32Array = moved_by(mine, -back)
		for brick_id: int in _near(there):
			if not offsets.has(brick_id) or offsets[brick_id] != way \
					or brick_id == ignore or skip.has(brick_id) or met_as_built.has(brick_id) \
					or (not own.is_empty() and whose.get(brick_id, "") == own):
				continue
			# Not standing: moving, in hand, or taken off. Its home is its own.
			var bound: Variant = _bounds.get(brick_id)
			if bound == null or (bound as PackedInt32Array).size() < 6 \
					or not _overlaps_pairwise(there, bound):
				continue
			var home: PackedInt32Array = moved_by(bound, back)
			var theirs: PackedInt32Array = moved_by(_boxes.get(brick_id, PackedInt32Array()), back)
			var rows: Array = _rows.get(brick_id, [])
			var met: bool
			if plain and not rows.is_empty():
				met = _meets_rows(packed, theirs, home, [int(rows[0]) + back.y,
					int(rows[1]) + back.z, rows[2], rows[3], rows[4], rows[5], rows[6]])
			else:
				met = _overlaps_within(packed, mine, theirs, home)
			if met:
				found.append(brick_id)
				if first:
					return found
	return found


## For [method _kept_met] ([param now] its reserve), of boxes that go back with
## section [param own]: what Put back would meet where they go back to, out,
## by its offset (Sections._move): the ground ([constant BELOW_GROUND]), the
## home of another section out, a part standing there, but its own and those
## it met as built. What a section puts down or moves is its part, and goes
## back with it: put where its home was over the model, Put back was then
## refused for it (sectrev4 N1, a 2 x 4 clicked onto the wall's top studs under
## WallTop lifted went back into the wall). And a part clicked onto the plate
## in a tower's own home went back under the floor (sgrev F3). Asked of the
## section entered alone up to sectgap4: a member moved while its section was
## out and not entered went back into the parts beside it (sgrev2 F2).
func _going_back(packed: PackedInt32Array, mine: PackedInt32Array, plain: bool, ignore: int,
		skip: Dictionary, first: bool, now: Array, own: String) -> PackedInt64Array:
	var found := PackedInt64Array()
	var whose: Dictionary = now[0]
	var record: Array = (now[3] as Dictionary).get(own, [])
	if record.size() < 2:
		return found
	# The whole of it moving at once (every part out of the lattice) goes back
	# where it came from: its offset takes the slide (Assemblies.out_follow),
	# so it goes back nowhere these boxes say. Asked by the offset, Select all
	# and an arrow down, entered, was refused as going below the ground. A
	# turn is no slide, and the offset does not take it: the whole turned
	# goes back by the offset, turned, so where it goes is asked.
	if sliding.has(own) or _all_moving(whose, own) \
			and not (turning and OS.get_thread_caller_id() == OS.get_main_thread_id()):
		return found
	var back: Vector3i = record[0]
	var touching: Dictionary = record[1]
	var home: PackedInt32Array = moved_by(packed, back)
	var bound: PackedInt32Array = moved_by(mine, back)
	if bound.size() >= 6 and bound[1] < Builder.GROUND_CELL:
		found.append(BELOW_GROUND)
		if first:
			return found
	found.append_array(_homes_met(home, bound, plain, ignore, skip, first, now, own, touching))
	if first and not found.is_empty():
		return found
	for other: int in _near(bound):
		if other == ignore or skip.has(other) or touching.has(other) \
				or whose.get(other, "") == own:
			continue
		var theirs: PackedInt32Array = _bounds.get(other, PackedInt32Array())
		if _overlaps_pairwise(bound, theirs) and _meets(home, bound, plain, other, theirs):
			found.append(other)
			if first:
				break
	return found


## Whether every part of section [param free] ([param whose], the reserve's
## part -> section) is out of the lattice, moving or in hand together: on the
## window's thread kept until the lattice changes, as a whole moved asks it
## of each of its parts.
func _all_moving(whose: Dictionary, free: String) -> bool:
	var main: bool = OS.get_thread_caller_id() == OS.get_main_thread_id()
	var held: Array = _whole_moving
	if main and int(held[0]) == revision and is_same(held[1], whose) and held[2] == free:
		return bool(held[3])
	var any: bool = false
	var all: bool = true
	for brick_id: int in whose:
		if whose[brick_id] != free:
			continue
		any = true
		if _bounds.has(brick_id):
			all = false
			break
	if main:
		_whole_moving = [revision, whose, free, any and all]
	return any and all


## [method _all_moving]'s last answer: [revision, the reserve's part ->
## section, the section, the answer].
var _whole_moving: Array = [-1, null, "", false]

## Set on the window's thread while a turn's room is asked (Builder's
## _reposition): a section turned whole goes back turned, so it must have
## room there. Up to sectgap4 its R, T or typed turn was let through, and Put
## back was then refused for a part in the way; up to sectgap5 asked only of
## the section entered (sgrev2 F2d).
var turning: bool = false


## Those of [param among] that [method blockers_boxes] would find for
## [param packed], but [param ignore]: each asked by its own bound, not every
## brick in every bucket the boxes reach. Grab asks which of its few moving
## parts a part they come near overlapped where it stands, and asked of the
## lattice a plate's hundreds of boxes cost a drag frame 0.1 ms each on a
## desktop, a quarter of that frame's room test.
func meeting_of(packed: PackedInt32Array, among: Array, ignore: int = 0) -> PackedInt64Array:
	var found := PackedInt64Array()
	if packed.is_empty():
		return found
	var mine: PackedInt32Array = _bound_of(packed)
	var plain: bool = _plain(packed)
	for other: int in among:
		if other == ignore:
			continue
		var bound: PackedInt32Array = _bounds.get(other, PackedInt32Array())
		if not _overlaps_pairwise(mine, bound):
			continue
		if _meets(packed, mine, plain, other, bound):
			found.append(other)
	return found


## The bricks whose bounds meet the bounds of these boxes: everything
## that could touch them, to be counted by the caller (Stability, which
## counts the cells shared and so needs no second, exact test first).
func near_bounds(packed: PackedInt32Array, ignore: int = 0) -> PackedInt64Array:
	var found := PackedInt64Array()
	var mine: PackedInt32Array = _bound_of(packed)
	for other: int in _near(mine):
		if other != ignore and _overlaps(mine, _bounds.get(other, PackedInt32Array())):
			found.append(other)
	return found


## [method near_bounds] of each of [param boxes] (six ints each) together:
## every brick whose bound meets any of them, each once, gathered from the
## columns under them all at once. A part held over the model asked it hole by
## hole (Builder.held_lift), a box the size of a stud for each, and read the
## same buckets over again for each.
func near_bounds_of(boxes: PackedInt32Array) -> Dictionary:
	var found: Dictionary = {}
	if boxes.is_empty():
		return found
	var all: PackedInt32Array = _bound_of(boxes)
	var asked: Dictionary = {}
	for bx: int in range(_floor_div(all[0], BUCKET), _floor_div(all[3] - 1, BUCKET) + 1):
		for bz: int in range(_floor_div(all[2], BUCKET), _floor_div(all[5] - 1, BUCKET) + 1):
			var here: Variant = _column_bucket.get(Vector2i(bx, bz))
			if here == null:
				continue
			for other: int in here:
				if asked.has(other):
					continue
				asked[other] = true
				var bound: PackedInt32Array = _bounds.get(other, PackedInt32Array())
				if bound.size() < 6 or bound[4] <= all[1] or all[4] <= bound[1]:
					continue
				var n: int = 0
				while n < boxes.size():
					if boxes[n] < bound[3] and bound[0] < boxes[n + 3] \
							and boxes[n + 1] < bound[4] and bound[1] < boxes[n + 4] \
							and boxes[n + 2] < bound[5] and bound[2] < boxes[n + 5]:
						found[other] = true
						break
					n += 6
	return found


## Whether [param packed] meets anything but [param ignore]: a part standing,
## one in hand, or where a section out goes back to, [param joins] as
## [method kept_met] takes it.
func collides_boxes(packed: PackedInt32Array, ignore: int = 0, joins: String = "") -> bool:
	if packed.is_empty():
		return false
	var mine: PackedInt32Array = _bound_of(packed)
	var plain: bool = _plain(packed)
	if not _hand_met(packed, mine, plain, ignore, {}, true).is_empty():
		return true
	if not _kept_met(packed, mine, plain, ignore, {}, true, joins).is_empty():
		return true
	# The buckets of the bound: a bucket holds whatever might reach into it
	# (_into_buckets), and the boxes are what is tested. Each part asked as
	# its bucket is reached, in the order _near lists them, and the first
	# that meets answers: gathered whole first, the ones never asked were
	# most of a replace of all of Orthanc, whose 9,673 refusals each meet
	# the first neighbour or so (bigmodels).
	var asked: Dictionary = {ignore: true}
	for bx: int in range(_floor_div(mine[0], BUCKET), _floor_div(mine[3] - 1, BUCKET) + 1):
		for by: int in range(_floor_div(mine[1], BUCKET), _floor_div(mine[4] - 1, BUCKET) + 1):
			for bz: int in range(_floor_div(mine[2], BUCKET), _floor_div(mine[5] - 1, BUCKET) + 1):
				var here: Variant = _bucket.get(Vector3i(bx, by, bz))
				if here == null:
					continue
				for other: int in here:
					if asked.has(other):
						continue
					asked[other] = true
					var bound: PackedInt32Array = _bounds.get(other, PackedInt32Array())
					if _overlaps_pairwise(mine, bound) \
							and _meets(packed, mine, plain, other, bound):
						return true
	return false


## [method collides_boxes] for [param packed] moved [param by] whole cells,
## with their bound and [method _plain] given: worked out once for boxes
## moved about, as several parts in hand are (Carry), where every move asked
## them of all of Orthanc's 150,000 boxes again. Nothing is moved unless
## something is near where they would be. [param joins]: the section out they
## go back with, or "" ([method kept_met]). [param world]: whether the bricks
## standing here are asked, or only the hand's and the sections' homes (a
## group dropped onto the highest of them under it meets none: Carry._aim).
func collides_moved(packed: PackedInt32Array, bound: PackedInt32Array, plain: bool,
		by: Vector3i, joins: String = "", world: bool = true) -> bool:
	if packed.is_empty():
		return false
	var mine: PackedInt32Array = moved_by(bound, by)
	var near: PackedInt64Array = _near(mine) if world else PackedInt64Array()
	if near.is_empty() and (hand_free or _hand_cells.is_empty()) and not _kept_any():
		return false
	var moved: PackedInt32Array = moved_by(packed, by)
	if not _hand_met(moved, mine, plain, 0, {}, true).is_empty():
		return true
	if not _kept_met(moved, mine, plain, 0, {}, true, joins).is_empty():
		return true
	for other: int in near:
		var theirs: PackedInt32Array = _bounds.get(other, PackedInt32Array())
		if not _overlaps_pairwise(mine, theirs):
			continue
		if _meets(moved, mine, plain, other, theirs):
			return true
	return false


## Whether boxes ([param packed], [param mine] their bound, [param plain]
## none of them empty along an axis) meet brick [param other]'s, whose bound
## is [param bound]: by its rows where it is laid out by them, else as
## [method _overlaps] does.
func _meets(packed: PackedInt32Array, mine: PackedInt32Array, plain: bool, other: int,
		bound: PackedInt32Array) -> bool:
	var theirs: PackedInt32Array = _boxes.get(other, PackedInt32Array())
	var rows: Array = _rows.get(other, [])
	if plain and not rows.is_empty():
		return _meets_rows(packed, theirs, bound, rows)
	return _overlaps_within(packed, mine, theirs, bound)


## Whether none of these boxes is empty along an axis, where pair by pair
## and by rows could answer differently.
static func _plain(packed: PackedInt32Array) -> bool:
	var n: int = 0
	while n < packed.size():
		if packed[n] >= packed[n + 3] or packed[n + 1] >= packed[n + 4] \
				or packed[n + 2] >= packed[n + 5]:
			return false
		n += 6
	return true


## A brick's boxes laid out by the rows of cells (y, z) they cover, inside
## [param bound]: [lowest y, lowest z, rows high, rows deep, the first box on
## each row (-1 for none), the next on the same row of each entry, the box
## (its offset) of each entry]. Empty when a box is empty along an axis.
static func _rows_of(packed: PackedInt32Array, bound: PackedInt32Array) -> Array:
	if not _plain(packed):
		return []
	var lo_y: int = bound[1]
	var lo_z: int = bound[2]
	var high: int = bound[4] - bound[1]
	var deep: int = bound[5] - bound[2]
	var heads := PackedInt32Array()
	heads.resize(high * deep)
	heads.fill(-1)
	var next := PackedInt32Array()
	var whose := PackedInt32Array()
	var j: int = 0
	while j < packed.size():
		for y: int in range(packed[j + 1], packed[j + 4]):
			var row: int = (y - lo_y) * deep - lo_z
			for z: int in range(packed[j + 2], packed[j + 5]):
				next.append(heads[row + z])
				heads[row + z] = whose.size()
				whose.append(j)
		j += 6
	return [lo_y, lo_z, high, deep, heads, next, whose]


## Whether any of [param packed] (none empty along an axis) meets a box of
## [param theirs], laid out by [param rows] inside [param bound]. Each box
## asks the rows it covers there, or, where that is more rows than the
## other has boxes (a baseplate's one box against a small part), every box
## of the other, pair by pair: either answers exactly.
static func _meets_rows(packed: PackedInt32Array, theirs: PackedInt32Array,
		bound: PackedInt32Array, rows: Array) -> bool:
	var lo_y: int = rows[0]
	var lo_z: int = rows[1]
	var hi_y: int = lo_y + int(rows[2])
	var deep: int = rows[3]
	var hi_z: int = lo_z + deep
	var heads: PackedInt32Array = rows[4]
	var next: PackedInt32Array = rows[5]
	var whose: PackedInt32Array = rows[6]
	var boxes: int = theirs.size() / 6
	var i: int = 0
	while i < packed.size():
		var from_x: int = packed[i]
		var to_x: int = packed[i + 3]
		var y0: int = maxi(packed[i + 1], lo_y)
		var y1: int = mini(packed[i + 4], hi_y)
		var z0: int = maxi(packed[i + 2], lo_z)
		var z1: int = mini(packed[i + 5], hi_z)
		if from_x >= bound[3] or to_x <= bound[0] or y0 >= y1 or z0 >= z1:
			i += 6
			continue
		if (y1 - y0) * (z1 - z0) > boxes:
			var j: int = 0
			while j < theirs.size():
				if from_x < theirs[j + 3] and theirs[j] < to_x \
						and packed[i + 1] < theirs[j + 4] and theirs[j + 1] < packed[i + 4] \
						and packed[i + 2] < theirs[j + 5] and theirs[j + 2] < packed[i + 5]:
					return true
				j += 6
			i += 6
			continue
		for y: int in range(y0, y1):
			var row: int = (y - lo_y) * deep - lo_z
			for z: int in range(z0, z1):
				var at: int = heads[row + z]
				while at >= 0:
					var o: int = whose[at]
					if from_x < theirs[o + 3] and theirs[o] < to_x:
						return true
					at = next[at]
		i += 6
	return false


## The bricks sharing a bucket with any of these boxes, in the order they
## are first met. Each bucket is read once: a turned part's cover is
## hundreds of boxes in a handful of buckets, and every box read every brick
## in its bucket again.
func _near(packed: PackedInt32Array) -> PackedInt64Array:
	var seen: Dictionary = {}
	var read: Dictionary = {}
	var n: int = 0
	while n < packed.size():
		for bx: int in range(_floor_div(packed[n], BUCKET),
				_floor_div(packed[n + 3] - 1, BUCKET) + 1):
			# A whole model's bound asked on a fiber (the surface pass's
			# round ones, Edit › Finish the surfaces…), a turn given back.
			Fiber.pause(&"lattice near")
			for by: int in range(_floor_div(packed[n + 1], BUCKET),
					_floor_div(packed[n + 4] - 1, BUCKET) + 1):
				for bz: int in range(_floor_div(packed[n + 2], BUCKET),
						_floor_div(packed[n + 5] - 1, BUCKET) + 1):
					var key := Vector3i(bx, by, bz)
					if read.has(key):
						continue
					read[key] = true
					var here: Variant = _bucket.get(key)
					if here == null:
						continue
					for brick_id: int in here:
						seen[brick_id] = true
		n += 6
	return PackedInt64Array(seen.keys())


## Whether any box of one set meets any box of the other.
##
## Pair by pair it costs the product of the two counts, and a turned part's
## cover is a box a row of cells (compress): two Technic beams turned side
## by side were a hundred thousand tests to say they do not meet, and the
## checks that ask it of every part's neighbours (what it runs into, what
## sits on it, what a section touches, the pieces) took 42112's audit from
## 36 seconds to 16 minutes once its parts were checked where they stand.
## Past [constant PAIRWISE_UP_TO] pairs only the boxes inside where the two
## sets' bounds meet are taken, and one set is laid out by the rows of
## cells (y, z) it covers there, for each box of the other to look up the
## rows it covers: two boxes meet only where both bounds do, and only on a
## row both cover. The same answer as pair by pair, which still answers for
## a set with a box empty along an axis (a sliver's cover rounds to one).
static func _overlaps(a: PackedInt32Array, b: PackedInt32Array) -> bool:
	if a.size() * b.size() <= PAIRWISE_UP_TO * 36:
		return _overlaps_pairwise(a, b)
	return _overlaps_within(a, _bound_of(a), b, _bound_of(b))


## Pairs of boxes past which [method _overlaps] looks by rows.
const PAIRWISE_UP_TO := 48


## [method _overlaps] with each set's bound (_bound_of) given.
static func _overlaps_within(a: PackedInt32Array, bound_a: PackedInt32Array,
		b: PackedInt32Array, bound_b: PackedInt32Array) -> bool:
	if a.is_empty() or b.is_empty():
		return false
	# A few boxes against many: every pair is no more than going through
	# the many once, which looking by rows does anyway.
	if a.size() * b.size() <= PAIRWISE_UP_TO * 36 or a.size() <= 24 or b.size() <= 24:
		return _overlaps_pairwise(a, b)
	# Where the two bounds meet: nothing meets outside it.
	var lo_x: int = maxi(bound_a[0], bound_b[0])
	var lo_y: int = maxi(bound_a[1], bound_b[1])
	var lo_z: int = maxi(bound_a[2], bound_b[2])
	var hi_x: int = mini(bound_a[3], bound_b[3])
	var hi_y: int = mini(bound_a[4], bound_b[4])
	var hi_z: int = mini(bound_a[5], bound_b[5])
	var region := PackedInt32Array([lo_x, lo_y, lo_z, hi_x, hi_y, hi_z])
	# Few of the smaller set's boxes inside it: each box of the other asked
	# of those few as it is reached, the first pair that meets answering.
	# Every box of both gathered first, a part's slabs against a brick on it
	# were half of SelectBy's look from one part of Orthanc (bigmodels).
	if lo_x < hi_x and lo_y < hi_y and lo_z < hi_z:
		var a_many: bool = a.size() >= b.size()
		var few: PackedInt32Array = _inside(b if a_many else a, region)
		if few.size() != 1 and few.size() <= SCAN_UP_TO * 6:
			return _scan(a if a_many else b, few, region, a, b)
	var mine: PackedInt32Array = _inside(a, region)
	var theirs: PackedInt32Array = _inside(b, region)
	# A box empty along an axis: pair by pair, as it always was.
	if mine.size() == 1 or theirs.size() == 1:
		return _overlaps_pairwise(a, b)
	if lo_x >= hi_x or lo_y >= hi_y or lo_z >= hi_z or mine.is_empty() or theirs.is_empty():
		return false
	var rows_mine: int = _rows_in(mine, region)
	var rows_theirs: int = _rows_in(theirs, region)
	# Laid out by rows only where that is cheaper than every pair.
	if (rows_mine + rows_theirs) * 2 >= (mine.size() / 6) * (theirs.size() / 6):
		return _overlaps_pairwise(mine, theirs)
	if rows_mine < rows_theirs:
		var swap: PackedInt32Array = mine
		mine = theirs
		theirs = swap
	# The smaller laid out: the boxes on each row, as lists through [next].
	var deep: int = hi_z - lo_z
	var heads := PackedInt32Array()
	heads.resize((hi_y - lo_y) * deep)
	heads.fill(-1)
	var next := PackedInt32Array()
	var whose := PackedInt32Array()
	var j: int = 0
	while j < theirs.size():
		for y: int in range(maxi(theirs[j + 1], lo_y), mini(theirs[j + 4], hi_y)):
			var row: int = (y - lo_y) * deep - lo_z
			for z: int in range(maxi(theirs[j + 2], lo_z), mini(theirs[j + 5], hi_z)):
				next.append(heads[row + z])
				heads[row + z] = whose.size()
				whose.append(j)
		j += 6
	var i: int = 0
	while i < mine.size():
		var from_x: int = mine[i]
		var to_x: int = mine[i + 3]
		for y: int in range(maxi(mine[i + 1], lo_y), mini(mine[i + 4], hi_y)):
			var row: int = (y - lo_y) * deep - lo_z
			for z: int in range(maxi(mine[i + 2], lo_z), mini(mine[i + 5], hi_z)):
				var at: int = heads[row + z]
				while at >= 0:
					var o: int = whose[at]
					if from_x < theirs[o + 3] and theirs[o] < to_x:
						return true
					at = next[at]
		i += 6
	return false


## Boxes of the smaller set inside the region past which [method
## _overlaps_within] lays them out by rows rather than asks each.
const SCAN_UP_TO := 12


## [method _overlaps_within] where [param few] are the smaller set's boxes
## inside [param region], none empty: each box of [param many] inside it
## asked of each, the first pair that meets answering. A box of [param many]
## empty along an axis answers as [method _overlaps_within] does, [param a]
## against [param b] pair by pair.
static func _scan(many: PackedInt32Array, few: PackedInt32Array, region: PackedInt32Array,
		a: PackedInt32Array, b: PackedInt32Array) -> bool:
	var i: int = 0
	while i < many.size():
		var x0: int = many[i]
		var y0: int = many[i + 1]
		var z0: int = many[i + 2]
		var x1: int = many[i + 3]
		var y1: int = many[i + 4]
		var z1: int = many[i + 5]
		if x0 >= x1 or y0 >= y1 or z0 >= z1:
			return _overlaps_pairwise(a, b)
		if x0 < region[3] and region[0] < x1 and y0 < region[4] and region[1] < y1 \
				and z0 < region[5] and region[2] < z1:
			var j: int = 0
			while j < few.size():
				if x0 < few[j + 3] and few[j] < x1 and y0 < few[j + 4] and few[j + 1] < y1 \
						and z0 < few[j + 5] and few[j + 2] < z1:
					return true
				j += 6
		i += 6
	return false


## The boxes of [param packed] that meet [param region], as they are; one
## number, 0, when a box of it is empty along an axis, whichever box it is.
## (An empty region can pass a box: say nothing of it then.)
static func _inside(packed: PackedInt32Array, region: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var n: int = 0
	while n < packed.size():
		if packed[n] >= packed[n + 3] or packed[n + 1] >= packed[n + 4] \
				or packed[n + 2] >= packed[n + 5]:
			return PackedInt32Array([0])
		if packed[n] < region[3] and region[0] < packed[n + 3] \
				and packed[n + 1] < region[4] and region[1] < packed[n + 4] \
				and packed[n + 2] < region[5] and region[2] < packed[n + 5]:
			out.append_array(packed.slice(n, n + 6))
		n += 6
	return out


## How many rows of cells (y, z) the boxes cover inside [param region],
## counted a box at a time.
static func _rows_in(packed: PackedInt32Array, region: PackedInt32Array) -> int:
	var total: int = 0
	var n: int = 0
	while n < packed.size():
		total += (mini(packed[n + 4], region[4]) - maxi(packed[n + 1], region[1])) \
			* (mini(packed[n + 5], region[5]) - maxi(packed[n + 2], region[2]))
		n += 6
	return total


## [method _overlaps], pair by pair.
static func _overlaps_pairwise(a: PackedInt32Array, b: PackedInt32Array) -> bool:
	var i: int = 0
	while i < a.size():
		var j: int = 0
		while j < b.size():
			if a[i] < b[j + 3] and b[j] < a[i + 3] \
					and a[i + 1] < b[j + 4] and b[j + 1] < a[i + 4] \
					and a[i + 2] < b[j + 5] and b[j + 2] < a[i + 5]:
				return true
			j += 6
		i += 6
	return false


## Floor division that stays correct for negative coordinates, which a
## model below the baseplate has.
static func _floor_div(value: int, by: int) -> int:
	return (value - (by - 1)) / by if value < 0 else value / by


## Put a brick in, as loose cells. Kept for callers that still work in
## cells; they pay to have them merged into runs first.
func occupy(brick_id: int, cells: Array[Vector3i]) -> void:
	occupy_boxes(brick_id, compress(cells))


## [param brick_id] taken into hand: out of the lattice, its cover kept in the
## way of anything but the hand until it is put down or back, which puts it in
## again ([member _hand_cells]). Its cover as it stood, for that.
func take_in_hand(brick_id: int) -> Array:
	var cover: Array = cover_of(brick_id)
	release(brick_id)
	if (cover[1] as PackedInt32Array).size() >= 6:
		_hand_cells[brick_id] = cover
	return cover


## The parts in hand [param packed] (its bound [param mine]) meets, but
## [param ignore] and those in [param skip]; only the first with [param
## first]. None while the hand fits its own ([member hand_free]).
func _hand_met(packed: PackedInt32Array, mine: PackedInt32Array, plain: bool, ignore: int,
		skip: Dictionary, first: bool) -> PackedInt64Array:
	var found := PackedInt64Array()
	if hand_free or _hand_cells.is_empty():
		return found
	for other: int in _hand_cells:
		if other == ignore or skip.has(other):
			continue
		var cover: Array = _hand_cells[other]
		var bound: PackedInt32Array = cover[1]
		if not _overlaps_pairwise(mine, bound):
			continue
		var rows: Array = cover[2]
		var met: bool = _meets_rows(packed, cover[0], bound, rows) if plain and not rows.is_empty() \
			else _overlaps_within(packed, mine, cover[0], bound)
		if met:
			found.append(other)
			if first:
				break
	return found


func release(brick_id: int) -> void:
	revision += 1
	_hand_cells.erase(brick_id)
	_rows.erase(brick_id)
	var packed: PackedInt32Array = _boxes.get(brick_id, PackedInt32Array())
	if packed.is_empty():
		_boxes.erase(brick_id)
		_bounds.erase(brick_id)
		return
	# Not _bounds.get(brick_id, _bound_of(packed)): a default is worked out
	# whether it is wanted or not, and a big section's keep went over every
	# box of 132 parts' old covers for nothing, 20 ms.
	var bound: Variant = _bounds.get(brick_id)
	_out_of_buckets(brick_id, bound if bound != null else _bound_of(packed))
	_boxes.erase(brick_id)
	_bounds.erase(brick_id)


## [param ids] let go of, as [method release] lets go of each in turn, in one
## pass: each bucket and column is taken out of its dictionary and put back
## once for all the parts leaving it, not once a part (perfbulk: a Delete of
## 963 parts let go of them one by one, 10 ms). Every list ends as the turns
## would leave it. Not the order of the dictionaries' keys, which nothing
## reads: bucket_keys orders only the making of a copy.
func release_many(ids: PackedInt64Array) -> void:
	var buckets: Dictionary = {}  ## Vector3i -> [ids leaving it]
	var columns: Dictionary = {}  ## Vector2i -> [ids leaving it]
	for brick_id: int in ids:
		revision += 1
		_hand_cells.erase(brick_id)
		_rows.erase(brick_id)
		var packed: PackedInt32Array = _boxes.get(brick_id, PackedInt32Array())
		if not packed.is_empty():
			var bound: Variant = _bounds.get(brick_id)
			var b: PackedInt32Array = bound if bound != null else _bound_of(packed)
			if b.size() >= 6:
				_note_buckets(buckets, columns, b, brick_id)
		_boxes.erase(brick_id)
		_bounds.erase(brick_id)
	for pair: Array in [[_bucket, buckets], [_column_bucket, columns]]:
		var from: Dictionary = pair[0]
		var going: Dictionary = pair[1]
		for key: Variant in going:
			var here: Variant = from.get(key)
			if here == null:
				continue
			var list: PackedInt64Array = here
			here = null
			# Out of the dictionary while it changes (_take_out).
			from.erase(key)
			for brick_id: int in going[key]:
				var at: int = list.find(brick_id)
				while at >= 0:
					list.remove_at(at)
					at = list.find(brick_id, at)
			if not list.is_empty():
				from[key] = list


## Into [param buckets] and [param columns] (key -> [ids]), [param brick_id]
## under every bucket and column [param bound] reaches, as _into_buckets and
## _out_of_buckets go over them.
static func _note_buckets(buckets: Dictionary, columns: Dictionary, bound: PackedInt32Array,
		brick_id: int) -> void:
	var y_from: int = _floor_div(bound[1], BUCKET)
	var y_to: int = _floor_div(bound[4] - 1, BUCKET)
	for bx: int in range(_floor_div(bound[0], BUCKET), _floor_div(bound[3] - 1, BUCKET) + 1):
		for bz: int in range(_floor_div(bound[2], BUCKET), _floor_div(bound[5] - 1, BUCKET) + 1):
			for by: int in range(y_from, y_to + 1):
				var key := Vector3i(bx, by, bz)
				var list: Variant = buckets.get(key)
				if list == null:
					buckets[key] = [brick_id]
				else:
					(list as Array).append(brick_id)
			var flat := Vector2i(bx, bz)
			var column: Variant = columns.get(flat)
			if column == null:
				columns[flat] = [brick_id]
			else:
				(column as Array).append(brick_id)


## Bricks put in together, each as [method occupy_moved] (with its cover,
## [method cover_of]) or [method occupy_boxes] (a cover of none, its boxes
## given) puts one in, in the order given: [param covers] each [id, cover] or
## [id, boxes]. Each bucket and column taken out and put back once for all
## that come into it, every list as the turns would leave it (release_many).
func occupy_many(covers: Array) -> void:
	var buckets: Dictionary = {}
	var columns: Dictionary = {}
	for one: Array in covers:
		var brick_id: int = one[0]
		var bound: PackedInt32Array
		revision += 1
		_hand_cells.erase(brick_id)
		if one[1] is PackedInt32Array:
			var packed: PackedInt32Array = one[1]
			_boxes[brick_id] = packed
			bound = _bound_of(packed)
			_bounds[brick_id] = bound
			_reach_round(bound)
			var rows: Array = _rows_of(packed, bound) if packed.size() > ROWS_FROM * 6 else []
			if rows.is_empty():
				_rows.erase(brick_id)
			else:
				_rows[brick_id] = rows
		else:
			var cover: Array = one[1]
			var packed: PackedInt32Array = cover[0]
			_boxes[brick_id] = packed
			bound = cover[1]
			if bound.size() < 6:
				bound = _bound_of(packed)
			_bounds[brick_id] = bound
			_reach_round(bound)
			var rows: Array = cover[2]
			if rows.is_empty():
				_rows.erase(brick_id)
			else:
				_rows[brick_id] = [int(rows[0]), int(rows[1]), rows[2], rows[3], rows[4], rows[5],
					rows[6]]
		if bound.size() >= 6:
			_note_buckets(buckets, columns, bound, brick_id)
	for pair: Array in [[_bucket, buckets], [_column_bucket, columns]]:
		var into: Dictionary = pair[0]
		var coming: Dictionary = pair[1]
		for key: Variant in coming:
			var list: PackedInt64Array = into.get(key, PackedInt64Array())
			# Out of the dictionary while it grows (_into_buckets).
			into.erase(key)
			for brick_id: int in coming[key]:
				list.append(brick_id)
			into[key] = list


## [param brick_id] out of one bucket's list, by the engine's own search.
##
## Copied over in a loop here, a column of a tall model held thousands, and
## taking all of Orthanc off (Delete, Cut) cost a minute on one frame: every
## part's release walked its whole column (2026-10-13, command_probe).
static func _take_out(buckets: Dictionary, key: Variant, brick_id: int) -> void:
	var here: Variant = buckets.get(key)
	if here == null:
		return
	var list: PackedInt64Array = here
	here = null
	# Out of the dictionary while it changes, so it changes in place: held
	# by the dictionary too, the list was copied whole before each remove,
	# and a part let go of copied every bucket and column it was in.
	buckets.erase(key)
	var at: int = list.find(brick_id)
	while at >= 0:
		list.remove_at(at)
		at = list.find(brick_id, at)
	if not list.is_empty():
		buckets[key] = list


func brick_at(cell: Vector3i) -> int:
	var here: Variant = _bucket.get(Vector3i(
		_floor_div(cell.x, BUCKET), _floor_div(cell.y, BUCKET),
		_floor_div(cell.z, BUCKET)))
	if here == null:
		return 0
	for brick_id: int in here:
		# Its bound first: a bucket of turned parts is thousands of boxes.
		var bound: PackedInt32Array = _bounds.get(brick_id, PackedInt32Array())
		if bound.is_empty() or cell.x < bound[0] or cell.x >= bound[3] \
				or cell.y < bound[1] or cell.y >= bound[4] \
				or cell.z < bound[2] or cell.z >= bound[5]:
			continue
		if _has_cell(brick_id, cell):
			return brick_id
	return 0


## Every brick but [param ignore] whose cover has [param cell], in [method
## brick_at]'s order. That names the first it comes to, and where two
## covers overlap the cell is in both: a stud's tip in its own part's cover
## as well as the part it holds was read as in nothing
## (Stability.stud_joints).
func bricks_at(cell: Vector3i, ignore: int = 0) -> PackedInt64Array:
	var out := PackedInt64Array()
	var here: Variant = _bucket.get(Vector3i(
		_floor_div(cell.x, BUCKET), _floor_div(cell.y, BUCKET),
		_floor_div(cell.z, BUCKET)))
	if here == null:
		return out
	for brick_id: int in here:
		var bound: PackedInt32Array = _bounds.get(brick_id, PackedInt32Array())
		if brick_id == ignore or bound.is_empty() or cell.x < bound[0] or cell.x >= bound[3] \
				or cell.y < bound[1] or cell.y >= bound[4] \
				or cell.z < bound[2] or cell.z >= bound[5]:
			continue
		if _has_cell(brick_id, cell):
			out.append(brick_id)
	return out


## The first brick but [param own] whose cover has [param cell], 0 for none:
## what a stud's tip is in, as [method brick_at] names it past the stud's own
## part. A turned part's cover keeps every cell its boxes touch, its own
## studs' tips among them, and named first it hid the part on them: a 1 x 1
## tile on a wedge plate's stud, in a ball's strip turned 210 degrees, was
## held by nothing and refused.
func brick_but(cell: Vector3i, own: int) -> int:
	var here: Variant = _bucket.get(Vector3i(
		_floor_div(cell.x, BUCKET), _floor_div(cell.y, BUCKET),
		_floor_div(cell.z, BUCKET)))
	if here == null:
		return 0
	for brick_id: int in here:
		var bound: PackedInt32Array = _bounds.get(brick_id, PackedInt32Array())
		if brick_id == own or bound.is_empty() or cell.x < bound[0] or cell.x >= bound[3] \
				or cell.y < bound[1] or cell.y >= bound[4] \
				or cell.z < bound[2] or cell.z >= bound[5]:
			continue
		if _has_cell(brick_id, cell):
			return brick_id
	return 0


## Whether [param cell], inside [param brick_id]'s bound, is in its boxes.
func _has_cell(brick_id: int, cell: Vector3i) -> bool:
	var packed: PackedInt32Array = _boxes.get(brick_id, PackedInt32Array())
	var rows: Array = _rows.get(brick_id, [])
	if not rows.is_empty():
		# Inside its bound, so on one of its rows: the boxes on it.
		var heads: PackedInt32Array = rows[4]
		var next: PackedInt32Array = rows[5]
		var whose: PackedInt32Array = rows[6]
		var at: int = heads[(cell.y - int(rows[0])) * int(rows[3]) + cell.z - int(rows[1])]
		while at >= 0:
			var o: int = whose[at]
			if cell.x >= packed[o] and cell.x < packed[o + 3]:
				return true
			at = next[at]
		return false
	var n: int = 0
	while n < packed.size():
		if cell.x >= packed[n] and cell.x < packed[n + 3] \
				and cell.y >= packed[n + 1] and cell.y < packed[n + 4] \
				and cell.z >= packed[n + 2] and cell.z < packed[n + 5]:
			return true
		n += 6
	return false


## Is anything standing on these studs? For each stud, [x, z] in studs on
## the grid, on a top face whose first cell above is [param top]: the brick
## in the room that stud takes (its square, from the face to past its tip),
## or nothing. A smooth top keeps to it: a tile where nothing stands, a stud
## where something does (Assistant._studs_where_stood_on); a pass that tiles
## open studs should ask it first. [param ignore] is the part the studs
## belong to.
func standing_on(studs: Array, top: int, ignore: int = 0) -> Dictionary:
	var out: Dictionary = {}
	var tall: int = int(ceil((4.0 + 2.0) / CELL))    ## a stud is 4 LDU
	for raw: Variant in studs:
		var stud: Vector2i = raw
		var found: PackedInt64Array = blockers_boxes(PackedInt32Array([
			stud.x * CELLS_PER_STUD, top, stud.y * CELLS_PER_STUD,
			(stud.x + 1) * CELLS_PER_STUD, top + tall, (stud.y + 1) * CELLS_PER_STUD]),
			ignore)
		if not found.is_empty():
			out[stud] = found[0]
	return out


func occupied_cells() -> int:
	var total: int = 0
	for brick_id: int in _boxes:
		var packed: PackedInt32Array = _boxes[brick_id]
		var n: int = 0
		while n < packed.size():
			total += (packed[n + 3] - packed[n]) \
				* (packed[n + 4] - packed[n + 1]) \
				* (packed[n + 5] - packed[n + 2])
			n += 6
	return total


func clear() -> void:
	revision += 1
	_boxes.clear()
	_bucket.clear()
	_column_bucket.clear()
	_column_top.clear()
	_bounds.clear()
	_rows.clear()
	_extent = PackedInt32Array()
	_hand_cells.clear()
	unseen.clear()
	see_through.clear()
	ahead = {}


## A copy to be read on another thread while this one goes on changing.
## Without the columns, which only placing a brick by hand asks about.
##
## The boxes, bounds and rows are shallow copies: the live lattice puts a
## new array in place of one, never writes into it. The buckets are not
## shallow: the live lattice takes a bucket's list out and writes into it
## where it stands ([method _take_out], [method _into_buckets]), and a
## shallow copy held the same list, which the worker reading it found
## shorter half way through (Stability.contacts on bigmodel_probe's 5,000
## parts, "Index 1 is out of bounds", 2026-10-21). Each list is its own
## here, its contents shared until either side writes.
func copy_for_reading() -> BrickLattice:
	var copy: BrickLattice = copy_begun()
	copy._bucket = _bucket.duplicate(true)
	return copy


## [method copy_for_reading] but for its buckets, which [method
## copy_buckets] copies a slice at a time (BrickWorld.ReadingCopy) by the
## keys [method bucket_keys] gives.
func copy_begun() -> BrickLattice:
	var copy := BrickLattice.new()
	copy.keeps_columns = false
	# Where the sections out go back to, as now: a copy's room tests keep it
	# as this one's do (a Replace planned on a worker, a reading's).
	copy._kept = kept_now()
	copy._boxes = _boxes.duplicate()
	copy._bounds = _bounds.duplicate()
	copy._rows = _rows.duplicate()
	copy._extent = _extent.duplicate()
	return copy


func bucket_keys() -> Array:
	return _bucket.keys()


## Of [param keys] from [param at] on, each bucket's list copied into
## [param copy] as [method copy_for_reading] copies it (its own, not
## shared), until the clock (Time.get_ticks_usec) passes [param until], or
## to the end when it is 0: where it got to.
func copy_buckets(copy: BrickLattice, keys: Array, at: int, until: int) -> int:
	while at < keys.size():
		var key: Variant = keys[at]
		at += 1
		if _bucket.has(key):
			copy._bucket[key] = _bucket[key].duplicate()
		if until > 0 and at % 64 == 0 and Time.get_ticks_usec() > until:
			break
	return at


## [member _extent] grown round a box, low corner and high.
func _reach_round(bound: PackedInt32Array) -> void:
	if bound.size() < 6:
		return
	if _extent.is_empty():
		_extent = bound.duplicate()
		return
	for axis: int in 3:
		_extent[axis] = mini(_extent[axis], bound[axis])
		_extent[axis + 3] = maxi(_extent[axis + 3], bound[axis + 3])


## The height a part would rest at in this column: one cell above the
## highest thing in it, or ``floor_cell`` if the column is empty.
func surface_height(cell_x: int, cell_z: int, floor_cell: int = 0) -> int:
	# Asked of the boxes rather than of a stored column index. The index
	# held one entry per cell per column, which for a 2x4 brick is nine
	# thousand six hundred of them, and that is the other half of why a
	# large model would not fit in memory.
	var here: Variant = _column_bucket.get(Vector2i(
		_floor_div(cell_x, BUCKET), _floor_div(cell_z, BUCKET)))
	if here == null:
		return floor_cell
	var top: int = floor_cell
	for brick_id: int in here:
		var packed: PackedInt32Array = _boxes.get(brick_id, PackedInt32Array())
		var n: int = 0
		while n < packed.size():
			if cell_x >= packed[n] and cell_x < packed[n + 3] \
					and cell_z >= packed[n + 2] and cell_z < packed[n + 5] \
					and packed[n + 4] > top:
				top = packed[n + 4]
			n += 6
	return top


## The highest surface under a rectangle of columns, high corner
## exclusive: [method surface_height] for a whole box at once, and never
## below [param floor_cell]. Where a part in hand rests, asked once for its
## footprint rather than once per column — a 2 x 4 brick is eight hundred
## columns.
func surface_under(lo_x: int, lo_z: int, hi_x: int, hi_z: int,
		floor_cell: int = 0) -> int:
	return floor_cell + rise_onto(PackedInt32Array([lo_x, floor_cell, lo_z, hi_x,
		floor_cell + 1, hi_z]), floor_cell)


## How far, in cells, boxes must rise for each to rest on whatever is under
## its columns, and for none to be below [param floor_cell]: the most of
## each box's highest surface under it less its bottom, and at least the
## floor less the lowest bottom. [param by_x] and [param by_z] move them
## across first. What several parts held together drop onto (Carry.aim).
##
## The parts under them are each asked once, by their bound first, the
## highest first, and no further once none left could lift them more.
## Asked box by box and every part in a column bucket box by box, a copy of
## eight Technic parts over 42082-1's crane rescanned the parts in the
## tower's columns for each of its hundreds of boxes: 320 ms a move, and a
## 2 x 4 brick column by column 600 ms (sweep-2026-10-16).
##
## [param leave_out]: bricks by id that hold nothing up, the floor's
## baseplate when what is asked is what the model holds (Builder._held).
func rise_onto(packed: PackedInt32Array, floor_cell: int, by_x: int = 0,
		by_z: int = 0, leave_out: Dictionary = {}) -> int:
	# Boxes over the same columns rest by the lowest of them.
	var lowest: Dictionary = {}
	var low: int = 1 << 30
	var lo_x: int = 1 << 30
	var lo_z: int = 1 << 30
	var hi_x: int = -(1 << 30)
	var hi_z: int = -(1 << 30)
	var n: int = 0
	while n < packed.size():
		var key := Vector4i(packed[n] + by_x, packed[n + 2] + by_z, packed[n + 3] + by_x,
			packed[n + 5] + by_z)
		var bottom: int = packed[n + 1]
		if bottom < int(lowest.get(key, 1 << 30)):
			lowest[key] = bottom
		low = mini(low, bottom)
		lo_x = mini(lo_x, key.x)
		lo_z = mini(lo_z, key.y)
		hi_x = maxi(hi_x, key.z)
		hi_z = maxi(hi_z, key.w)
		n += 6
	if lowest.is_empty():
		return 0
	var rise: int = floor_cell - low
	# The parts in the columns under them (the buckets each box reaches, not
	# all between them: a copy of two parts at either end of a model is not
	# the model), each once, by the top of their bound, highest first.
	var buckets: Dictionary = {}
	for key: Vector4i in lowest:
		for bx: int in range(_floor_div(key.x, BUCKET), _floor_div(key.z - 1, BUCKET) + 1):
			for bz: int in range(_floor_div(key.y, BUCKET), _floor_div(key.w - 1, BUCKET) + 1):
				buckets[Vector2i(bx, bz)] = true
	var near := PackedInt64Array()
	var ids := PackedInt64Array()
	var seen: Dictionary = {}
	for column: Vector2i in buckets:
		var here: Variant = _column_bucket.get(column)
		if here == null:
			continue
		for brick_id: int in here:
			if seen.has(brick_id) or leave_out.has(brick_id):
				continue
			seen[brick_id] = true
			var bound: PackedInt32Array = _bounds.get(brick_id, PackedInt32Array())
			var top: int = 1 << 29
			if bound.size() == 6:
				if bound[0] >= hi_x or lo_x >= bound[3] or bound[2] >= hi_z \
						or lo_z >= bound[5]:
					continue
				top = bound[4]
			near.append(((top + (1 << 30)) << 31) | ids.size())
			ids.append(brick_id)
	near.sort()
	var under: Array = lowest.keys()
	for k: int in range(near.size() - 1, -1, -1):
		if (near[k] >> 31) - (1 << 30) - low <= rise:
			break
		var theirs: PackedInt32Array = _boxes.get(ids[near[k] & ((1 << 31) - 1)],
			PackedInt32Array())
		var m: int = 0
		while m < theirs.size():
			var top: int = theirs[m + 4]
			if top - low > rise and theirs[m] < hi_x and lo_x < theirs[m + 3] \
					and theirs[m + 2] < hi_z and lo_z < theirs[m + 5]:
				for key: Vector4i in under:
					if top - int(lowest[key]) > rise and theirs[m] < key.z \
							and key.x < theirs[m + 3] and theirs[m + 2] < key.w \
							and key.y < theirs[m + 5]:
						rise = top - int(lowest[key])
			m += 6
	return rise


## A group's footing in hand ([method rise_onto]'s boxes: the lowest box over
## each run of columns, Carry's), laid out once in the group's own frame so
## that where it rests can be asked at every move without going over all of
## it (perfdrag). Asked box by box against every key, a sub-assembly of 963
## parts dragged over 10297-1 took 0.3 to 3.2 s a move (perfmap).
##
## Only for boxes none of which is empty along an axis ([method _plain]):
## those meet exactly where they share a cell, which is what lets a column
## bucket stand for what may meet in it.
class Footing extends RefCounted:
	## Each key: its columns, low corner and high (exclusive), and its bottom,
	## five ints. None lies inside another's columns with a bottom no lower,
	## which could never be what lifts the group.
	var keys := PackedInt32Array()
	## The lowest bottom of all, and the columns they reach, low and high.
	var low: int = 0
	var lo_x: int = 0
	var lo_z: int = 0
	var hi_x: int = 0
	var hi_z: int = 0
	## The keys over each tile of TILE x TILE columns from (tile_x, tile_z),
	## [member deep] tiles to a row: each tile's keys (their offsets in
	## [member keys]), lowest bottom first.
	var tiles: Array = []
	var tile_x: int = 0
	var tile_z: int = 0
	var across: int = 0
	var deep: int = 0
	## The column buckets the keys reach for each way a move by whole cells
	## falls across the buckets (the move modulo BUCKET on x and z):
	## [bucket x, bucket z, the lowest bottom of the keys reaching it] each,
	## for a move of that remainder alone. Worked out the first time asked:
	## a drag snapped to the studs asks one to four of them.
	var _reached: Dictionary = {}

	const TILE := 20

	## The footing [param packed] (boxes, six ints each; their bottoms are what
	## is read of their heights) laid out.
	func _init(packed: PackedInt32Array) -> void:
		var count: int = packed.size() / 6
		if count == 0:
			return
		var all := PackedInt32Array()
		all.resize(count * 5)
		low = 1 << 30
		lo_x = 1 << 30
		lo_z = 1 << 30
		hi_x = -(1 << 30)
		hi_z = -(1 << 30)
		for k: int in count:
			var n: int = k * 6
			all[k * 5] = packed[n]
			all[k * 5 + 1] = packed[n + 2]
			all[k * 5 + 2] = packed[n + 3]
			all[k * 5 + 3] = packed[n + 5]
			all[k * 5 + 4] = packed[n + 1]
			low = mini(low, packed[n + 1])
			lo_x = mini(lo_x, packed[n])
			lo_z = mini(lo_z, packed[n + 2])
			hi_x = maxi(hi_x, packed[n + 3])
			hi_z = maxi(hi_z, packed[n + 5])
		tile_x = BrickLattice._floor_div(lo_x, TILE)
		tile_z = BrickLattice._floor_div(lo_z, TILE)
		across = BrickLattice._floor_div(hi_x - 1, TILE) - tile_x + 1
		deep = BrickLattice._floor_div(hi_z - 1, TILE) - tile_z + 1
		var everyone: Array = _laid_out(all)
		# A key inside another's columns with a bottom no lower is passed by:
		# the other answers for it everywhere. Every key that holds one is
		# over the tile of its low corner.
		var kept := PackedInt32Array()
		for k: int in count:
			var at: int = k * 5
			var tile: PackedInt32Array = everyone[(BrickLattice._floor_div(all[at], TILE) - tile_x) \
				* deep + BrickLattice._floor_div(all[at + 1], TILE) - tile_z]
			var inside: bool = false
			for other: int in tile:
				if all[other + 4] > all[at + 4]:
					break
				if other != at and all[other] <= all[at] and all[other + 1] <= all[at + 1] \
						and all[other + 2] >= all[at + 2] and all[other + 3] >= all[at + 3]:
					inside = true
					break
			if not inside:
				kept.append_array(all.slice(at, at + 5))
		keys = kept
		tiles = _laid_out(keys)

	## [param from]'s keys by the tiles they are over, each tile's lowest
	## bottom first.
	func _laid_out(from: PackedInt32Array) -> Array:
		# Arrays while they fill: a packed array in an Array is a copy once
		# appended to.
		var lists: Array = []
		lists.resize(across * deep)
		for t: int in lists.size():
			lists[t] = []
		var at: int = 0
		while at < from.size():
			for tx: int in range(BrickLattice._floor_div(from[at], TILE),
					BrickLattice._floor_div(from[at + 2] - 1, TILE) + 1):
				for tz: int in range(BrickLattice._floor_div(from[at + 1], TILE),
						BrickLattice._floor_div(from[at + 3] - 1, TILE) + 1):
					(lists[(tx - tile_x) * deep + tz - tile_z] as Array).append(
						((from[at + 4] + (1 << 30)) << 24) | at)
			at += 5
		var out: Array = []
		out.resize(lists.size())
		for t: int in lists.size():
			var list := PackedInt64Array(lists[t])
			list.sort()
			var offsets := PackedInt32Array()
			offsets.resize(list.size())
			for n: int in list.size():
				offsets[n] = list[n] & ((1 << 24) - 1)
			out[t] = offsets
		return out

	func is_empty() -> bool:
		return keys.is_empty()

	## The lowest bottom of a key over any of the columns [param x0] to
	## [param x1], [param z0] to [param z1] (high exclusive, in the group's
	## frame), if it is under [param under]; else [param under].
	func lowest_under(x0: int, z0: int, x1: int, z1: int, under: int) -> int:
		var best: int = under
		# A box no wider than a line meets the keys either side of it: the
		# tile of the column it is on.
		var from_x: int = maxi(BrickLattice._floor_div(x0, TILE), tile_x)
		var to_x: int = mini(BrickLattice._floor_div(maxi(x1 - 1, x0), TILE), tile_x + across - 1)
		var from_z: int = maxi(BrickLattice._floor_div(z0, TILE), tile_z)
		var to_z: int = mini(BrickLattice._floor_div(maxi(z1 - 1, z0), TILE), tile_z + deep - 1)
		for tx: int in range(from_x, to_x + 1):
			var row: int = (tx - tile_x) * deep - tile_z
			for tz: int in range(from_z, to_z + 1):
				for at: int in (tiles[row + tz] as PackedInt32Array):
					if keys[at + 4] >= best:
						break
					if keys[at] < x1 and x0 < keys[at + 2] and keys[at + 1] < z1 \
							and z0 < keys[at + 3]:
						best = keys[at + 4]
						break
		return best

	## [member _reached] for a move whose remainders are [param px], [param pz].
	func reached(px: int, pz: int) -> PackedInt32Array:
		var key := Vector2i(px, pz)
		var known: Variant = _reached.get(key)
		if known != null:
			return known
		# Over a grid of the buckets the extent reaches, not a Dictionary:
		# a sub-assembly of 1,733 parts has thousands of keys.
		var from_x: int = BrickLattice._floor_div(lo_x + px, BUCKET)
		var from_z: int = BrickLattice._floor_div(lo_z + pz, BUCKET)
		var rows: int = BrickLattice._floor_div(hi_z - 1 + pz, BUCKET) - from_z + 1
		var lowest := PackedInt32Array()
		lowest.resize((BrickLattice._floor_div(hi_x - 1 + px, BUCKET) - from_x + 1) * rows)
		lowest.fill(1 << 30)
		var at: int = 0
		while at < keys.size():
			var bottom: int = keys[at + 4]
			var z0: int = BrickLattice._floor_div(keys[at + 1] + pz, BUCKET) - from_z
			var z1: int = BrickLattice._floor_div(keys[at + 3] - 1 + pz, BUCKET) - from_z
			for bx: int in range(BrickLattice._floor_div(keys[at] + px, BUCKET) - from_x,
					BrickLattice._floor_div(keys[at + 2] - 1 + px, BUCKET) - from_x + 1):
				var row: int = bx * rows
				for bz: int in range(z0, z1 + 1):
					if bottom < lowest[row + bz]:
						lowest[row + bz] = bottom
			at += 5
		var out := PackedInt32Array()
		for n: int in lowest.size():
			if lowest[n] < (1 << 30):
				out.append(n / rows + from_x)
				out.append(n % rows + from_z)
				out.append(lowest[n])
		_reached[key] = out
		return out


## [method rise_onto] for a footing laid out in hand ([class Footing]) and
## moved [param by_x], [param by_z]: the same answer, asked of the column
## buckets its keys reach, those whose bricks could lift it most first, and
## no further once none left could lift it more; each box asked of only the
## keys over its own columns.
func rise_footing(footing: Footing, floor_cell: int, by_x: int, by_z: int) -> int:
	if footing.is_empty():
		return 0
	var rise: int = floor_cell - footing.low
	var px: int = posmod(by_x, BUCKET)
	var pz: int = posmod(by_z, BUCKET)
	var qx: int = (by_x - px) / BUCKET
	var qz: int = (by_z - pz) / BUCKET
	var reached: PackedInt32Array = footing.reached(px, pz)
	# Each column bucket by the most anything in it could lift a key over it.
	var order := PackedInt64Array()
	var n: int = 0
	while n < reached.size():
		var most: int = _column_top_at(Vector2i(reached[n] + qx, reached[n + 1] + qz)) \
			- reached[n + 2]
		if most > rise:
			order.append(((most + (1 << 30)) << 24) | (n / 3))
		n += 3
	order.sort()
	var lo_x: int = footing.lo_x + by_x
	var lo_z: int = footing.lo_z + by_z
	var hi_x: int = footing.hi_x + by_x
	var hi_z: int = footing.hi_z + by_z
	var low: int = footing.low
	var seen: Dictionary = {}
	for k: int in range(order.size() - 1, -1, -1):
		if (order[k] >> 24) - (1 << 30) <= rise:
			break
		var i: int = (order[k] & ((1 << 24) - 1)) * 3
		# Highest top first: once one cannot reach over the rise found, none
		# after it can, and the rest of the column is left unread.
		for brick_id: int in _column_by_top(Vector2i(reached[i] + qx, reached[i + 1] + qz)):
			var bound: PackedInt32Array = _bounds.get(brick_id, PackedInt32Array())
			if bound.size() == 6 and bound[4] - low <= rise:
				break
			if seen.has(brick_id):
				continue
			seen[brick_id] = true
			if bound.size() == 6 and (bound[0] >= hi_x or lo_x >= bound[3] or bound[2] >= hi_z
					or lo_z >= bound[5]):
				continue
			var theirs: PackedInt32Array = _boxes.get(brick_id, PackedInt32Array())
			var m: int = 0
			while m < theirs.size():
				var top: int = theirs[m + 4]
				if top - low > rise and theirs[m] < hi_x and lo_x < theirs[m + 3] \
						and theirs[m + 2] < hi_z and lo_z < theirs[m + 5]:
					var bottom: int = footing.lowest_under(theirs[m] - by_x, theirs[m + 2] - by_z,
						theirs[m + 3] - by_x, theirs[m + 5] - by_z, top - rise)
					if top - bottom > rise:
						rise = top - bottom
				m += 6
	return rise


## The six ways a part's studs can point.
##
## Naming them by direction rather than by rotation is deliberate: the
## question a builder asks is "which way do the studs face", and the
## answer is a direction. Which rotation produces it is arithmetic, and
## arithmetic is what nobody should have to do to lay a brick on its
## side.
##
## In the order the builder cycles them, which is a part rolling forward
## about its own left-right axis and then round again.
const FACES: Array[String] = ["up", "+z", "down", "-z", "+x", "-x"]

const FACE_AXIS: Dictionary = {
	"up": Vector3.UP,
	"down": Vector3.DOWN,
	"+x": Vector3.RIGHT,
	"-x": Vector3.LEFT,
	"+z": Vector3.BACK,
	"-z": Vector3.FORWARD,
}


## The orientation a face and a quarter turn come to.
##
## The turn is about the part's own new up rather than the world's, so
## that rot means the same thing whichever way the part is facing: turn
## it on the spot.
static func basis_for(face: String, rot: int) -> Basis:
	var up: Vector3 = FACE_AXIS.get(face, Vector3.UP)
	var tip: Basis
	if up.is_equal_approx(Vector3.UP):
		tip = Basis.IDENTITY
	elif up.is_equal_approx(Vector3.DOWN):
		tip = Basis(Vector3.RIGHT, PI)
	else:
		tip = Basis(Vector3.UP.cross(up).normalized(), PI * 0.5)
	return snap_basis(Basis(up, rot * PI * 0.5) * tip)


## Which way the studs point, read back off an orientation.
static func face_of(basis: Basis) -> String:
	var up: Vector3 = (basis * Vector3.UP).normalized()
	var best: String = "up"
	var best_dot: float = -2.0
	for name: String in FACES:
		var d: float = up.dot(FACE_AXIS[name])
		if d > best_dot:
			best_dot = d
			best = name
	return best


## The turn that, with this face, reproduces this orientation.
##
## Found by trying all four rather than by trigonometry, because the
## four are the only answers there are and trying them cannot disagree
## with the rule that generated them.
static func turns_about(basis: Basis, face: String) -> int:
	var snapped: Basis = snap_basis(basis)
	for rot: int in 4:
		if basis_for(face, rot).is_equal_approx(snapped):
			return rot
	return 0


## The nearest of the 24 axis-aligned orientations.
##
## A brick can only be turned in quarter steps and still meet the lattice,
## so an arbitrary rotation is rounded to one that does. Each column of the
## basis becomes the axis it points most nearly along.
static func snap_basis(basis: Basis) -> Basis:
	var axes: Array[Vector3] = [
		Vector3.RIGHT, Vector3.LEFT, Vector3.UP,
		Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]

	var columns: Array[Vector3] = []
	for n: int in 3:
		var column: Vector3 = basis[n].normalized()
		var best: Vector3 = axes[0]
		var best_dot: float = -2.0
		for axis: Vector3 in axes:
			var d: float = column.dot(axis)
			if d > best_dot:
				best_dot = d
				best = axis
		columns.append(best)

	var snapped := Basis(columns[0], columns[1], columns[2])
	# Rounding each column on its own can land two of them on the same
	# axis, which is not a rotation at all. Fall back rather than hand
	# back something degenerate.
	if absf(snapped.determinant() - 1.0) > 0.01:
		return Basis.IDENTITY
	return snapped


## Snap a position to the stud lattice, keeping the part's own phase.
##
## The phase matters: a brick two studs wide puts its studs at odd
## multiples of 10 LDU and a brick one stud wide puts its stud at zero, so
## rounding to the nearest multiple of 20 is right for one and wrong for
## the other. Passing the part's footprint in studs picks the right one.
static func snap_to_studs(position: Vector3, footprint: Vector2i) -> Vector3:
	# A part's origin is its centre, so where it may sit depends on how
	# wide it is. One stud across is centred ON a stud — an odd multiple
	# of half a pitch. Two across is centred on the line BETWEEN two
	# studs, which is a whole multiple.
	#
	# These were the other way round, which put every brick placed by
	# hand half a stud — four millimetres — out of step with every brick
	# the assistant placed, since the assistant builds its own transform
	# and never comes through here. Two models of the same thing would
	# not stack.
	var phase_x: float = STUD * 0.5 if footprint.x % 2 == 1 else 0.0
	var phase_z: float = STUD * 0.5 if footprint.y % 2 == 1 else 0.0
	return Vector3(
		round((position.x - phase_x) / STUD) * STUD + phase_x,
		position.y,
		round((position.z - phase_z) / STUD) * STUD + phase_z)


## What a ray hit, if anything.
class Hit extends RefCounted:
	var brick_id: int = 0
	var cell: Vector3i          ## the filled cell that was struck
	var normal: Vector3i        ## face it entered through, towards the ray
	var distance: float = 0.0   ## along the ray, in LDU

	func is_valid() -> bool:
		return brick_id != 0

	## The empty cell against that face — where a new part would go.
	func adjacent() -> Vector3i:
		return cell + normal


## Whether a cell is on the far side of the cut, where nothing is drawn.
func _cut_away(cell: Vector3i) -> bool:
	if cut_shape != null:
		return cut_shape.contains((Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL)
	if cut.normal == Vector3.ZERO:
		return false
	return cut.distance_to((Vector3(cell) + Vector3(0.5, 0.5, 0.5)) * CELL) > 0.0


## March a ray through the lattice and return the first brick it meets.
##
## This is also how picking works, and it is the reason the lattice earns
## its keep twice. Bricks are drawn with MultiMesh, which has no per
## instance collision shape, so there is nothing for a physics raycast to
## hit; adding one body per brick would undo the batching that makes a
## hundred thousand of them cheap. Marching the occupancy grid costs
## nothing extra, is exact, and hands back the face that was entered as
## well as the brick — which is precisely what placing the next part needs.
##
## The march is the standard grid traversal: step to whichever axis has the
## nearer boundary, every cell along the line visited once, no cell missed.
func raycast(origin: Vector3, direction: Vector3, max_distance: float = 20000.0) -> Hit:
	var hit := Hit.new()
	var dir: Vector3 = direction.normalized()
	if dir.length_squared() < 0.5:
		return hit
	# Only the stretch of the line through what was ever filled can meet
	# anything: marched from a cell before it, and given up past it. From
	# the eye, the march went cell by cell through the air to the model,
	# and through the air beyond it to its 20,000th cell on a line that
	# missed, every frame the view moved under a still pointer.
	if _extent.is_empty():
		return hit
	var room := AABB(Vector3(_extent[0], _extent[1], _extent[2]) * CELL,
		Vector3(_extent[3] - _extent[0], _extent[4] - _extent[1],
			_extent[5] - _extent[2]) * CELL).grow(CELL * 2.0)
	var span: Vector2 = _through(room, origin, dir)
	if span.x > span.y or span.y < 0.0 or span.x > max_distance:
		return hit
	var skipped: float = maxf(span.x - CELL * 2.0, 0.0)
	max_distance = minf(max_distance, span.y + CELL * 2.0) - skipped
	var met: Hit = _march(origin + dir * skipped, dir, max_distance)
	met.distance += skipped
	return met


## Where a line from [param origin] along [param dir] enters and leaves
## [param box]: (in, out) along it, in out of order when it misses.
static func _through(box: AABB, origin: Vector3, dir: Vector3) -> Vector2:
	var near: float = -INF
	var far: float = INF
	for axis: int in 3:
		var lo: float = box.position[axis]
		var hi: float = box.end[axis]
		if absf(dir[axis]) < 1e-9:
			if origin[axis] < lo or origin[axis] > hi:
				return Vector2(1.0, 0.0)
			continue
		var a: float = (lo - origin[axis]) / dir[axis]
		var b: float = (hi - origin[axis]) / dir[axis]
		near = maxf(near, minf(a, b))
		far = minf(far, maxf(a, b))
	return Vector2(near, far)


func _march(origin: Vector3, dir: Vector3, max_distance: float) -> Hit:
	var hit := Hit.new()
	var cell: Vector3i = to_cell(origin)
	var step := Vector3i(
		1 if dir.x > 0.0 else -1,
		1 if dir.y > 0.0 else -1,
		1 if dir.z > 0.0 else -1)

	# Distance along the ray to the next boundary on each axis, and the
	# distance between successive boundaries. A component of exactly zero
	# never crosses, so its times stay at infinity.
	var t_max := Vector3(INF, INF, INF)
	var t_delta := Vector3(INF, INF, INF)
	for axis: int in 3:
		var d: float = dir[axis]
		if absf(d) < 1e-9:
			continue
		var boundary: float = (cell[axis] + (0.5 if step[axis] > 0 else -0.5)) * CELL
		t_max[axis] = (boundary - origin[axis]) / d
		t_delta[axis] = CELL / absf(d)

	var travelled: float = 0.0
	var entered := Vector3i.ZERO

	# A model is a shell, so most of the march is through air. The cap is
	# generous but finite: an unbounded loop on a ray that never hits
	# anything would hang the frame.
	for _n: int in 20000:
		var owner: int = brick_at(cell)
		if owner != 0 and not unseen.has(owner) and not see_through.has(owner) \
				and not ahead.has(owner) and not _cut_away(cell):
			hit.brick_id = owner
			hit.cell = cell
			hit.normal = entered
			hit.distance = travelled
			return hit

		if t_max.x < t_max.y and t_max.x < t_max.z:
			cell.x += step.x
			travelled = t_max.x
			t_max.x += t_delta.x
			entered = Vector3i(-step.x, 0, 0)
		elif t_max.y < t_max.z:
			cell.y += step.y
			travelled = t_max.y
			t_max.y += t_delta.y
			entered = Vector3i(0, -step.y, 0)
		else:
			cell.z += step.z
			travelled = t_max.z
			t_max.z += t_delta.z
			entered = Vector3i(0, 0, -step.z)

		if travelled > max_distance:
			break

	return hit
