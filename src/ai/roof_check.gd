## Roofs that physically work: the two tests check_design asks of the two
## halves of a pitched roof (owner, 12-07: "the roofs don't physically work nor
## sit flat on the sets"; bench/results/roofaudit-2026-12-07/FINDINGS.txt).
##
## - ridge: two leaning sections whose tops face each other within RIDGE_NEAR
##   meet, their nearest parts no more than RIDGE_GAP apart (a clip on its bar,
##   a hinge's halves), or a part covers the gap at the top, within RIDGE_GAP of
##   both (a ridge cap). Five listed builds stood their halves 25-39 LDU apart:
##   a slit of open air along the whole ridge, which no test of joins sees,
##   since each half hangs on its eave hinges and is held.
## - rests on: each half of a ridge, held only along its joint line, has
##   something within REST_GAP of a part in the far half of its length from
##   that line: the gable, the other half, a cap. A panel on one friction hinge
##   with its far edge in the air swings when it is pressed.
## - as roof_audit asks too (roofdesign, 12-07: the designer refused what the
##   audit fails, so a new design's roof comes out right with no repair): a
##   ridge is two halves each the other's nearest facing half, and they do not
##   run through each other (COLLIDE); a gambrel's steeper lower half meets the
##   flatter half over it at the break as a ridge's halves meet, and rests;
##   and an opening a roof pattern left has something rising through it, or
##   it is a hole open to the sky ([method holes]).
##
## src/dev/roof_audit.gd measures the same of a model file, with no sections
## to say which parts are a half. Pure: items are Exact.Items (or null).
class_name RoofCheck
extends RefCounted

## How far two halves may run into each other at the ridge, LDU: the lattice's
## cell, as roof_audit's COLLIDE.
const COLLIDE := 2.0

## How far apart two halves may stop at the ridge, LDU: the lattice's cell.
const RIDGE_GAP := 2.0
## Two halves' tops this near are a ridge, LDU: four studs.
const RIDGE_NEAR := 80.0
## How near something must be under a half's far half for it to rest, LDU:
## half a plate.
const REST_GAP := 4.0


## The faults of [param halves], each [kind, words]. A half is {"name", "members"
## (indices into [param items]), "up" (its up in the world), "pin" (a point on
## its joint line), "line" (the line's way)}.
static func faults(halves: Array, items: Array) -> Array:
	var out: Array = []
	var leaning: Array = halves.filter(func(half: Dictionary) -> bool:
		var up: Vector3 = half["up"]
		return up.y >= 0.2 and up.y <= 0.985 and not (half["members"] as Array).is_empty())
	var in_ridge: Dictionary = {}
	var facing: Array = []    ## [x, y, nearest pair]
	var least: Dictionary = {}    ## x -> the nearest any half facing it comes
	for x: int in leaning.size():
		for y: int in range(x + 1, leaning.size()):
			var one: Dictionary = leaning[x]
			var other: Dictionary = leaning[y]
			var flat_a := Vector2((one["up"] as Vector3).x, (one["up"] as Vector3).z).normalized()
			var flat_b := Vector2((other["up"] as Vector3).x, (other["up"] as Vector3).z).normalized()
			# Leaning opposite ways, each on the side the other rises to: a
			# ridge, not a valley or two roofs back to back.
			if flat_a.dot(flat_b) > -0.95:
				continue
			var from_a: Vector3 = middle(items, other["members"]) - middle(items, one["members"])
			if Vector2(from_a.x, from_a.z).dot(flat_a) > 0.0:
				continue
			var nearest: Array = nearest_pair(items, tops(items, one["members"]), tops(items, other["members"]))
			if nearest.is_empty() or float(nearest[2]) > RIDGE_NEAR:
				continue
			facing.append([x, y, nearest])
			for k: int in [x, y]:
				least[k] = minf(float(least.get(k, INF)), float(nearest[2]))
	for pair: Array in facing:
		var x: int = pair[0]
		var y: int = pair[1]
		var nearest: Array = pair[2]
		var one: Dictionary = leaning[x]
		var other: Dictionary = leaning[y]
		var gap: float = nearest[2]
		# A ridge is two halves each the other's nearest facing half: a
		# gambrel's steep lower half faces the upper half across the ridge
		# too, which meets its own other half first (its break is below).
		if gap > float(least[x]) + 0.001 or gap > float(least[y]) + 0.001:
			continue
		in_ridge[x] = true
		in_ridge[y] = true
		var clash: Dictionary = Exact.clash(items[int(nearest[0])], items[int(nearest[1])])
		if float(clash.get("depth", 0.0)) > COLLIDE:
			out.append(["roof ridge", ("sections '%s' and '%s' are the two halves of a roof, and they run %s LDU "
				% [one["name"], other["name"], str(snappedf(float(clash["depth"]), 0.1))])
				+ "into each other at the ridge: no real roof closes so. Shorten the one that runs on past the "
				+ "other, or lower its pitch, so its underside clears the other's top edge; a {\"pattern\": "
				+ "\"roof\"} laps them for you."])
			continue
		if gap <= RIDGE_GAP or capped(items, int(nearest[0]), int(nearest[1]), one["members"] + other["members"]):
			continue
		out.append(["roof ridge", ("sections '%s' and '%s' are the two halves of a roof, and their tops stop "
				% [one["name"], other["name"]]) + ("%s LDU apart at the ridge with nothing over the gap: a slit of "
				% str(snappedf(gap, 0.1))) + "open air along the whole ridge. A half tipped by its pitch reaches "
				+ "only its length x cos(pitch) across, so make each half (half the span + the overhang) / "
				+ "cos(pitch) studs long up the slope, less its hinge's offset, so the tops meet within 2 LDU; "
				+ "or join them at the ridge: a plate with a bar on its end (60478) on one half's top edge and a "
				+ "plate with a clip on its end (63868) on the other's, or the second half a section within the "
				+ "first, hinge \"clip\", at its top edge; or cap the gap with a ridge row joined to both. "
				+ "Simplest: say the roof as {\"pattern\": \"roof\"} (span, eaves, pitch), which lays both "
				+ "halves cut to meet, lapped at the ridge, and the gables under them."])
	# A gambrel's breaks: a half no ridge pairs, leaning the same way as a
	# paired half over it and steeper, its top within RIDGE_NEAR of it.
	for x: int in leaning.size():
		if in_ridge.has(x):
			continue
		var low: Dictionary = leaning[x]
		var up: Vector3 = low["up"]
		var flat := Vector2(up.x, up.z).normalized()
		var best: Array = []
		var over: int = -1
		for y: int in in_ridge:
			var high: Dictionary = leaning[y]
			var above: Vector3 = high["up"]
			if Vector2(above.x, above.z).normalized().dot(flat) < 0.95 or above.y <= up.y:
				continue
			if middle(items, high["members"]).y <= middle(items, low["members"]).y:
				continue
			var nearest: Array = nearest_pair(items, tops(items, low["members"]), high["members"])
			if not nearest.is_empty() and float(nearest[2]) <= RIDGE_NEAR \
					and (best.is_empty() or float(nearest[2]) < float(best[2])):
				best = nearest
				over = y
		if best.is_empty():
			continue
		in_ridge[x] = true
		var clash: Dictionary = Exact.clash(items[int(best[0])], items[int(best[1])])
		if float(clash.get("depth", 0.0)) > COLLIDE:
			out.append(["roof break", ("section '%s' is a gambrel's lower half under '%s', and they run %s LDU into "
				% [low["name"], leaning[over]["name"], str(snappedf(float(clash["depth"]), 0.1))])
				+ "each other at the break. Make the lower half a stud shorter or steeper, so its top edge stands "
				+ "under the upper half's eave and meets it there."])
		elif float(best[2]) > RIDGE_GAP:
			out.append(["roof break", ("section '%s' is a gambrel's lower half under '%s', and they stand %s LDU "
				% [low["name"], leaning[over]["name"], str(snappedf(float(best[2]), 0.1))])
				+ "apart at the break: a slit of open air along the whole roof. Make the lower half as long and "
				+ "as steep as puts its top edge within 2 LDU under the upper half's eave (length x cos(pitch) "
				+ "across, less its hinge's offset)."])
	for x: int in in_ridge:
		var half: Dictionary = leaning[x]
		if not rests(items, half):
			out.append(["roof resting", ("section '%s' hangs on its hinge with nothing under the far half of "
				% half["name"]) + "its length, from its hinge line to the ridge: held along one line, it swings "
				+ "when it is pressed, and does not sit on the house. Build the gable up under it, cut to the "
				+ "pitch (slopes of its angle, or steps whose corners meet its underside), so it lies on the "
				+ "gable along its length; or join its top edge to the other half at the ridge. A "
				+ "{\"pattern\": \"roof\"} lays the gables cut to the pitch under its halves for you."])
	return out


## The openings of [param openings] (each {roof, x, z, w, d, low, high}: a roof
## pattern's, the studs left out and the LDU heights its roof spans there)
## that nothing rises through, each [kind, words]: at the middle of each of
## its studs, at a quarter, half and three quarters of the roof's height
## there, some part not of a roof's half ([param roofing], item -> true) must
## stand. A post too thin or a chimney stopped under the roof leaves sky.
static func holes(openings: Array, items: Array, roofing: Dictionary) -> Array:
	var out: Array = []
	for opening: Dictionary in openings:
		var low: float = float(opening.get("low", INF))
		var high: float = float(opening.get("high", -INF))
		if not is_finite(low) or not is_finite(high) or high <= low:
			continue
		var open: Array = []
		for i: int in int(opening["w"]):
			for j: int in int(opening["d"]):
				var x: float = (float(opening["x"]) + i + 0.5) * 20.0
				var z: float = (float(opening["z"]) + j + 0.5) * 20.0
				for f: float in [0.25, 0.5, 0.75]:
					var p := Vector3(x, lerpf(low, high, f), z)
					var filled: bool = false
					for k: int in items.size():
						var item: Exact.Item = items[k]
						if item == null or roofing.has(k):
							continue
						if p.x >= item.lo.x - 1.0 and p.x <= item.hi.x + 1.0 and p.y >= item.lo.y - 1.0 \
								and p.y <= item.hi.y + 1.0 and p.z >= item.lo.z - 1.0 and p.z <= item.hi.z + 1.0:
							filled = true
							break
					if not filled:
						open.append("%d, %d" % [int(opening["x"]) + i, int(opening["z"]) + j])
						break
		if open.is_empty():
			# Filled, and cut to fit: no more than half a stud of sky round the
			# column on any side, seen from above (Roofs._air). The chalet's 2 x 2
			# chimney stood in a slot five studs long (designtested, 12-07).
			var air: float = float(opening.get("air", 0.0))
			if air > Roofs.AIR:
				var fits: Array = opening.get("fits", [])
				var across: String = str(opening.get("across", "x"))
				out.append(["roof gap", ("roof '%s' has an opening at x %d, z %d whose hole leaves %s LDU of sky "
					% [str(opening.get("roof", "roof")), int(opening["x"]), int(opening["z"]),
						Hinges._num(snappedf(air, 0.1))]
					+ "%s the column, more than half a stud: the roof's studs run up the slope, the column's "
						% str(opening.get("air_side", "beside"))
					+ "straight up, and here they fall out of step. "
					+ ("Stand the column and its opening at %s %s instead (the hole fits it there within half a "
						% [across, " or ".join(PackedStringArray(fits.map(func(v: Variant) -> String:
							return str(int(v)))))] + "stud), and check again." if not fits.is_empty()
						else "Move the column and its opening a stud or two across the slope, or change the "
						+ "pitch, and check again."))])
			continue
		out.append(["roof hole", ("roof '%s' has an opening at x %d, z %d (%d x %d studs) with nothing rising "
			% [str(opening.get("roof", "roof")), int(opening["x"]), int(opening["z"]), int(opening["w"]),
				int(opening["d"])]) + ("through it at stud %s: a hole open to the sky. Stand its column there, "
			% " and ".join(PackedStringArray(open.slice(0, 3)))) + "a chimney of bricks as wide as the opening "
			+ "from the floor or a beam under it up past the roof, or take the opening out of the roof."])
	return out


## Whether something not of [param half] comes within REST_GAP of the far half
## of its length from its joint line: measured at the corners out there, the
## half's against the other part's faces and the other's against the half's,
## so one plate the whole length of the half, touching its hinge at its foot,
## is not held up by that.
static func rests(items: Array, half: Dictionary) -> bool:
	var members: Array = half["members"]
	var line: Vector3 = (half["line"] as Vector3).normalized()
	var way: Vector3 = (half["up"] as Vector3).cross(line).normalized()
	var pin: Vector3 = half["pin"]
	if way == Vector3.ZERO:
		return true
	var sum: float = 0.0
	for i: int in members:
		sum += ((items[i] as Exact.Item).at.origin - pin).dot(way)
	if sum < 0.0:
		way = -way
	var most: float = -INF
	for i: int in members:
		var item: Exact.Item = items[i]
		for piece: Exact.Piece in item.shape.pieces:
			for v: Vector3 in piece.verts:
				most = maxf(most, (item.at * v - pin).dot(way))
	var from: float = most * 0.5
	var mine: Dictionary = {}
	for i: int in members:
		mine[i] = true
	for i: int in members:
		var part: Exact.Item = items[i]
		for j: int in items.size():
			var other: Exact.Item = items[j]
			if other == null or mine.has(j) or box_gap(part, other) > REST_GAP:
				continue
			if _near_past(part, other, pin, way, from) or _near_past(other, part, pin, way, from):
				return true
	return false


## Whether a corner of [param a] at least [param from] along [param way] from
## [param pin] stands within REST_GAP of [param b]'s shape.
static func _near_past(a: Exact.Item, b: Exact.Item, pin: Vector3, way: Vector3, from: float) -> bool:
	var to_b: Transform3D = b.at.affine_inverse()
	for piece: Exact.Piece in a.shape.pieces:
		for v: Vector3 in piece.verts:
			var world: Vector3 = a.at * v
			if (world - pin).dot(way) < from:
				continue
			var p: Vector3 = to_b * world
			for other: Exact.Piece in b.shape.pieces:
				var past: float = -INF
				for n: int in other.normals.size():
					var d: float = (other.normals[n] as Vector3).dot(p)
					past = maxf(past, maxf(d - other.spans[2 * n + 1], other.spans[2 * n] - d))
				if past <= REST_GAP:
					return true
	return false


## A half's parts at its top: within [constant TOP_BAND] of its highest, so
## its underside's plates there are among them however thick it is. At a
## plate and a half, a snow roof's three plates at 33 degrees left out the
## lapping half's own underside: its cap and blanket were measured 6.8 LDU
## off the other half's edge, which lay 0.5 under that plate, and a roof the
## pattern laid closed was refused four times (roofdesign's chalet, 12-07).
const TOP_BAND := 30.0
static func tops(items: Array, members: Array) -> Array:
	var top: float = -INF
	for i: int in members:
		top = maxf(top, (items[i] as Exact.Item).high().y)
	return members.filter(func(i: int) -> bool: return (items[i] as Exact.Item).high().y >= top - TOP_BAND)


static func middle(items: Array, members: Array) -> Vector3:
	var sum := Vector3.ZERO
	for i: int in members:
		sum += (items[i] as Exact.Item).at.origin
	return sum / float(maxi(members.size(), 1))


## The nearest pair of parts of two groups and how far apart: [a, b, gap],
## asked by their shapes of the few pairs whose boxes come nearest.
static func nearest_pair(items: Array, one: Array, other: Array) -> Array:
	var near: Array = []
	for a: int in one:
		for b: int in other:
			var by_box: float = box_gap(items[a], items[b])
			if by_box <= RIDGE_NEAR:
				near.append([by_box, a, b])
	near.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var best: Array = []
	for pair: Array in near.slice(0, 6):
		var found: float = minf(gap(items[pair[1]], items[pair[2]]), gap(items[pair[2]], items[pair[1]]))
		if best.is_empty() or found < float(best[2]):
			best = [pair[1], pair[2], found]
	return best


## Whether a part of neither half covers the gap between [param a] and
## [param b] at the top: within RIDGE_GAP of both, its top over their middle.
static func capped(items: Array, a: int, b: int, halves: Array) -> bool:
	var ia: Exact.Item = items[a]
	var ib: Exact.Item = items[b]
	var lo: Vector3 = ia.lo.min(ib.lo)
	var hi: Vector3 = ia.hi.max(ib.hi)
	var middle_y: float = (ia.at.origin.y + ib.at.origin.y) * 0.5
	var theirs: Dictionary = {}
	for i: int in halves:
		theirs[i] = true
	for i: int in items.size():
		var item: Exact.Item = items[i]
		if item == null or theirs.has(i):
			continue
		if item.hi.y < middle_y or item.lo.x > hi.x or item.hi.x < lo.x or item.lo.z > hi.z or item.hi.z < lo.z:
			continue
		if box_gap(item, ia) <= RIDGE_GAP and box_gap(item, ib) <= RIDGE_GAP:
			return true
	return false


static func box_gap(a: Exact.Item, b: Exact.Item) -> float:
	var most: float = 0.0
	for k: int in 3:
		most = maxf(most, maxf(a.lo[k] - b.hi[k], b.lo[k] - a.hi[k]))
	return most


## How far [param a]'s nearest corner stands outside [param b]'s shape: each
## corner's distance to each of b's convex pieces is the most it stands past
## any of the piece's faces (exact where a face is nearest, a little short
## across an edge), and the least of those over every corner.
static func gap(a: Exact.Item, b: Exact.Item) -> float:
	var best: float = INF
	var to_b: Transform3D = b.at.affine_inverse() * a.at
	for piece: Exact.Piece in a.shape.pieces:
		for v: Vector3 in piece.verts:
			var p: Vector3 = to_b * v
			for other: Exact.Piece in b.shape.pieces:
				var past: float = -INF
				for n: int in other.normals.size():
					var d: float = (other.normals[n] as Vector3).dot(p)
					past = maxf(past, maxf(d - other.spans[2 * n + 1], other.spans[2 * n] - d))
				best = minf(best, maxf(past, 0.0))
	return best
