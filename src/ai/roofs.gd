## A pitched roof said once, laid as a builder lays one that stands (owner,
## 12-07: the AI-built sets' roofs "don't physically work nor sit flat";
## bench/results/roofbuild-2026-12-07/FINDINGS.txt). Five listed builds hung
## each half on its eave hinges a half-span long, so tipped to its pitch it
## stopped 25-39 LDU short of the other, a slit of air along the ridge, and
## held only along its eave its top rested on nothing. Said by hand, every
## design got that arithmetic wrong; here it is worked on the app's own hinge.
##
##   {"pattern": "roof", "at": {"x": 0, "y": 12, "z": 0}, "span": 8,
##    "eaves": 10, "pitch": 45, "overhang": 1, "color": 320,
##    "gable_color": 15, "cap": 308, "ridge": "z"}
##
##   at        the outer corner of the eave walls' tops: x and z in studs, y the
##             plates up to their top, where the hinges stand
##   span      studs across from eave wall to eave wall, both walls in it
##   eaves     studs along the ridge from gable wall to gable wall, both in it
##   ridge     "z" (the default) or "x": the way the ridge runs
##   pitch     degrees, 20 to 60 (45 when not said): laid at the nearest angle at
##             which the halves meet, and said back
##   overhang  studs the halves reach past the eave walls (1), and past the
##             gables a stud when it is one or more
##   color     the tiles; under_color the plates under them; cap the ridge
##             row's; gable_color the gables'; hinge_color the hinges'
##
## What it lays, and why:
##   halves  plate strips up the slope tied by rows of tiles along the ridge in
##           a bond, on 1 x 2 tilting hinges (3937 on the wall, 3938 under the
##           half) along the eave clear of the gables, three or four studs
##           apart. A half tipped by its pitch reaches only its length x
##           cos(pitch) across, less its hinge's pin offset: each half's frame
##           is the app's own (Section.placed, Hinges.fit), not numbers kept here.
##   ridge   the near half (left, or back) laps over the far half's top edge,
##           its underside [constant LAP] LDU over that edge's corners, and
##           runs a stud on past it: the ridge is closed, and each half rests
##           on the other at its top. Whole studs fix where the far half's top
##           edge is, so the pitch is solved for each length of the far half
##           and the one nearest the pitch asked is laid. The near half's top
##           row of tiles is the ridge's cap.
##   gables  courses of plates a stud thick on the two gable walls' tops, each
##           as wide as keeps under both halves, so each half lies on its
##           steps' corners along its length as well.
##
## What comes back is the design itself, sections and bricks, for the reader to
## take as a session's own: nothing here is checked, the check is.
class_name Roofs
extends RefCounted

const STUD := 20.0
const PLATE := 8.0
## How far under the lapping half the far half's top edge stands, LDU.
const LAP := 0.5
## How far past the far half's top edge the lapping half runs, LDU.
const PAST := 10.0
## How far a gable's step keeps under a half, LDU.
const UNDER := 0.25
## A stud's height over its part, LDU, and how far its round reaches in from
## the cell's edge.
const STUD_TALL := 4.0
const STUD_IN := 4.0
## How deep a hinge's top half hangs under a half, LDU (3938, two plates).
const HINGE_DEEP := 16.0
## The pitches a roof is laid at, degrees: under 20 its tiles read flat, over
## 60 a tilting hinge's top stands near its stop.
const LEAST := 20.0
const MOST := 60.0

## Runs a stud wide and two wide, by length in studs, long side along x.
const PLATES: Dictionary = {1: "3024", 2: "3023b", 3: "3623", 4: "3710", 6: "3666", 8: "3460",
	10: "4477", 12: "60479"}
const WIDE: Dictionary = {2: "3022", 3: "3021", 4: "3020", 6: "3795", 8: "3034", 10: "3832", 12: "2445"}
const TILES: Dictionary = {1: "3070b", 2: "3069b", 3: "63864", 4: "2431", 6: "6636", 8: "4162"}


## The roof [param pattern] says, as {"sections", "bricks", "said"}, or {} with
## why in [param trouble]. [param fit] is func(section dict) -> Assistant.Section
## with its hinge fitted, or null. [param named] names it when it says no name.
static func lay(pattern: Dictionary, fit: Callable, trouble: Array, named: String) -> Dictionary:
	var name: String = str(pattern.get("name", named)).strip_edges()
	if name.is_empty():
		name = named
	var at: Variant = pattern.get("at", {})
	if not at is Dictionary:
		trouble.append("roof '%s': at is {x, y, z}, the outer corner of the eave walls' tops" % name)
		return {}
	var ax: int = roundi(float((at as Dictionary).get("x", 0)))
	var ay: int = roundi(float((at as Dictionary).get("y", 0)))
	var az: int = roundi(float((at as Dictionary).get("z", 0)))
	var span: int = roundi(float(pattern.get("span", pattern.get("across", 0))))
	var eaves: int = roundi(float(pattern.get("eaves", pattern.get("length", 0))))
	if span < 4 or span > 32:
		trouble.append("roof '%s': span is the studs across from eave wall to eave wall, both in it, 4 to 32 (said %s)"
			% [name, str(pattern.get("span", ""))])
		return {}
	if eaves < 4 or eaves > 48:
		trouble.append("roof '%s': eaves is the studs along the ridge from gable wall to gable wall, both in it, 4 to 48 (said %s)"
			% [name, str(pattern.get("eaves", ""))])
		return {}
	var asked: float = float(pattern.get("pitch", 45.0))
	if asked < LEAST - 5.0 or asked > MOST + 5.0:
		trouble.append("roof '%s': pitch is degrees from level, %d to %d (said %s)" % [name, int(LEAST), int(MOST),
			str(pattern.get("pitch"))])
		return {}
	asked = clampf(asked, LEAST, MOST)
	var over: int = clampi(roundi(float(pattern.get("overhang", 1))), 0, 3)
	var gable_over: int = clampi(roundi(float(pattern.get("gable_overhang", mini(over, 1)))), 0, 3)
	var along_x: bool = str(pattern.get("ridge", "z")).strip_edges().to_lower() == "x"
	var tiles: int = int(pattern.get("color", 320))
	var under: int = int(pattern.get("under_color", tiles))
	var cap: int = int(pattern.get("cap", pattern.get("cap_color", tiles)))
	var gable: int = int(pattern.get("gable_color", 15))
	var hinge: int = int(pattern.get("hinge_color", 72))

	# The two halves' sections, as a design says them, fitted on the app's hinge.
	var names: Array = [name + (" back" if along_x else " left"), name + (" front" if along_x else " right")]
	var raws: Array = []
	for side: int in 2:
		var raw: Dictionary = {"name": names[side], "y": ay, "hinge": "tilting", "hinge_color": hinge}
		var sign: float = 1.0 if side == 0 else -1.0
		if along_x:
			raw["x"] = ax + 1
			raw["z"] = az if side == 0 else az + span - 1
			raw["pitch"] = sign * asked
		else:
			raw["x"] = ax if side == 0 else ax + span - 1
			raw["z"] = az + 1
			raw["roll"] = sign * asked
		raws.append(raw)
	var halves: Array = []
	for raw: Dictionary in raws:
		var fitted: Variant = fit.call(raw)
		if fitted == null:
			trouble.append("roof '%s': its halves' tilting hinge (3937/3938) could not be laid" % name)
			return {}
		halves.append(fitted)
	# The half that laps the other: the left (or back), or the other with "lap":
	# "right" (or "front"), so it runs on past the ridge away from what stands
	# beside the house (a lean-to's roof under the other side).
	var lapper: int = 1 if str(pattern.get("lap", "")).strip_edges().to_lower() in ["right", "front"] else 0
	var near: Assistant.Section = halves[lapper]
	var far: Assistant.Section = halves[1 - lapper]
	var sign: float = 1.0 if lapper == 0 else -1.0
	var far_left: bool = lapper == 1

	# The far half's length and the pitch at which its top edge meets the near
	# half's underside, nearest the pitch asked.
	var guess: int = roundi((span * 0.5 + over) / cos(deg_to_rad(asked)))
	var best: Array = []    ## [pitch, far's length]
	for length: int in range(maxi(2, guess - 4), guess + 5):
		var pitch: float = _meeting(near, far, along_x, length, over, asked, sign, far_left)
		if is_nan(pitch):
			continue
		if best.is_empty() or absf(pitch - asked) < absf(float(best[0]) - asked):
			best = [pitch, length]
	if best.is_empty():
		trouble.append("roof '%s': no length of half meets the other at the ridge between %d and %d degrees"
			% [name, int(LEAST), int(MOST)])
		return {}
	var pitch: float = best[0]
	var far_long: int = best[1]
	_tip(near, far, along_x, sign * pitch)
	# The near half runs PAST on beyond the far half's top edge.
	var edge: Vector3 = _local(near, _corner(far, along_x, _top_end(far_long, over, far_left), 2.0, 0.0))
	var reach: float = _up(edge, along_x) * sign
	var near_long: int = ceili((reach + PAST) / STUD + over + (0.0 if lapper == 0 else 1.0) - 0.001)
	var lengths: Array = [near_long, far_long] if lapper == 0 else [far_long, near_long]
	for raw: Dictionary in raws:
		if along_x:
			raw["pitch"] = snappedf(pitch * (1.0 if raw == raws[0] else -1.0), 0.001)
		else:
			raw["roll"] = snappedf(pitch * (1.0 if raw == raws[0] else -1.0), 0.001)

	var bricks: Array = []
	var w0: int = -1 - gable_over
	var w1: int = eaves - 1 + gable_over
	# The halves: strips up the slope, rows of tiles along the ridge.
	for side: int in 2:
		var long: int = lengths[side]
		var low: int = -over if side == 0 else 1 + over - long
		# The lapping half's row at the ridge is the cap: the left's last, the right's first.
		var cap_row: int = -1 if side != lapper else ((long - 1) if side == 0 else 0)
		_panel(bricks, names[side], along_x, low, long, w0, w1, under, tiles, cap_row, cap)
	# The hinges along the eave past the first, clear of the gables' rows.
	var offsets: Array = []
	var last: int = eaves - 4
	if last >= 2:
		var count: int = 1 + ceili(last / 4.0)
		for n: int in range(1, count):
			offsets.append(roundi(last * n / float(count - 1)))
	for side: int in 2:
		var section: Assistant.Section = halves[side]
		for along: int in offsets:
			var on := Vector3(along, 0, 0) if along_x else Vector3(0, 0, along)
			bricks.append({"part": Hinges.KINDS[Hinges.TILTING][0], "color": hinge,
				"x": section.x + on.x, "y": section.y, "z": section.z + on.z, "rot": section.base_rot})
			bricks.append({"part": Hinges.KINDS[Hinges.TILTING][1], "color": hinge,
				"x": section.top_at.x + on.x, "y": section.top_at.y, "z": section.top_at.z + on.z,
				"rot": section.top_rot, "section": section.name})
	# The gables, cut to the pitch under both halves; none where the house has
	# its own ("gables": false, a roof laid again on gables already built).
	var spans: Array = [[-over, int(lengths[0]) - over], [1 + over - int(lengths[1]), 1 + over]]
	var courses: int = 0
	for row: int in ([0, eaves - 1] if pattern.get("gables", true) != false else []):
		var heights: Array = []
		for c: int in range(1, span - 1):
			heights.append(_step(halves, spans, along_x, ax, ay, az, c, row, w0, w1))
		courses = maxi(courses, heights.max())
		_gable(bricks, heights, along_x, ax, ay, az, row, gable)
	var said: String = ("roof '%s': halves %d and %d studs up the slope at %s degrees (asked %s), "
		% [name, lengths[0], lengths[1], Hinges._num(snappedf(pitch, 0.1)), Hinges._num(snappedf(asked, 0.1))]
		+ "the %s lapping the %s's top edge and resting on it, its top row the cap; %d hinges a side; "
		% [names[lapper].trim_prefix(name + " "), names[1 - lapper].trim_prefix(name + " "), offsets.size() + 1]
		+ "gables %d plates high in steps under both halves; %d parts. Its halves are sections '%s' and '%s'"
		% [courses, bricks.size() + 4, names[0], names[1]])
	return {"sections": raws, "bricks": bricks, "said": said, "pitch": pitch, "lengths": lengths}


## The pitch nearest [param asked] at which the far half, [param length] studs
## up its slope, has its top edge [constant LAP] LDU under the near half, or NAN.
## [param sign] is the near half's lean (1 the left or back, -1 the other);
## [param far_left] whether the far half is the left (or back).
static func _meeting(near: Assistant.Section, far: Assistant.Section, along_x: bool, length: int, over: int,
		asked: float, sign: float = 1.0, far_left: bool = false) -> float:
	var found: Array = []
	var was: float = NAN
	var step: float = 0.5
	var pitch: float = LEAST
	while pitch <= MOST + 0.001:
		var now: float = _lap(near, far, along_x, length, over, pitch, sign, far_left)
		if not is_nan(was) and signf(now) != signf(was):
			var lo: float = pitch - step
			var hi: float = pitch
			var at_lo: float = was
			for _n: int in 30:
				var mid: float = (lo + hi) * 0.5
				var there: float = _lap(near, far, along_x, length, over, mid, sign, far_left)
				if signf(there) == signf(at_lo):
					lo = mid
					at_lo = there
				else:
					hi = mid
			found.append((lo + hi) * 0.5)
		was = now
		pitch += step
	# Only where the far half's edge is under the near half's own length, past
	# its hinge: the plane runs on where the half does not.
	var best: float = NAN
	var end: float = _top_end(length, over, far_left)
	for root: float in found:
		_tip(near, far, along_x, sign * root)
		var up: float = _up(_local(near, _corner(far, along_x, end, 2.0, 0.0)), along_x) * sign
		if up < 2.0 * STUD or up > float(length + 2 * over + 4) * STUD:
			continue
		if is_nan(best) or absf(root - asked) < absf(best - asked):
			best = root
	return best


## How far the far half's top edge stands over the near half's underside, less
## [constant LAP]: at its highest corner, top or bottom of its end. Below zero
## the edge is under the near half by more than LAP.
static func _lap(near: Assistant.Section, far: Assistant.Section, along_x: bool, length: int, over: int,
		pitch: float, sign: float = 1.0, far_left: bool = false) -> float:
	_tip(near, far, along_x, sign * pitch)
	var end: float = _top_end(length, over, far_left)
	var most: float = -INF
	for plates: float in [0.0, 2.0]:
		most = maxf(most, _local(near, _corner(far, along_x, end, plates, 0.0)).y)
	return most + LAP


## Both halves tipped by [param pitch], the near one up to its far side: a
## negative pitch when the near half is the right (or front).
static func _tip(near: Assistant.Section, far: Assistant.Section, along_x: bool, pitch: float) -> void:
	if along_x:
		near.pitch = pitch
		far.pitch = -pitch
	else:
		near.roll = pitch
		far.roll = -pitch


## Where a half's top end is in its own frame, studs along its slope axis: the
## left (or back) half's runs up +, the other's up -.
static func _top_end(length: int, over: int, left_side: bool) -> float:
	return float(length - over) if left_side else float(1 + over - length)


## A point of a half, in the world: [param up] studs along its slope axis,
## [param plates] up off its underside, [param along] studs along its ridge.
static func _corner(half: Assistant.Section, along_x: bool, up: float, plates: float, along: float) -> Vector3:
	var local := Vector3(along * STUD, plates * PLATE, up * STUD) if along_x \
		else Vector3(up * STUD, plates * PLATE, along * STUD)
	return half.placed() * local


## A world point in a half's own frame, LDU.
static func _local(half: Assistant.Section, world: Vector3) -> Vector3:
	return half.placed().affine_inverse() * world


## How far up a half's slope axis a point in its frame is, LDU.
static func _up(local: Vector3, along_x: bool) -> float:
	return local.z if along_x else local.x


## How many plates a gable's column [param c] studs in from the eave wall's
## outer face, on the gable row [param row], can rise and stay under both
## halves: its top's corners and its studs' tops [constant UNDER] under each
## half's underside, or under its hinges' tops near its eave.
static func _step(halves: Array, spans: Array, along_x: bool, ax: int, ay: int, az: int, c: int, row: int,
		w0: int, w1: int) -> int:
	var best: int = 0
	for plates: int in range(1, 80):
		var top: float = (ay + plates) * PLATE
		var points: Array = []
		for a: float in [0.0, STUD]:
			for b: float in [0.0, STUD]:
				points.append([a, top, b])
		for a: float in [STUD_IN, STUD - STUD_IN]:
			for b: float in [STUD_IN, STUD - STUD_IN]:
				points.append([a, top + STUD_TALL, b])
		var clear: bool = true
		for p: Array in points:
			# Across the roof is x and along it z, or the other way round.
			var world := Vector3((ax + row) * STUD + float(p[2]), float(p[1]), (az + c) * STUD + float(p[0])) \
				if along_x else Vector3((ax + c) * STUD + float(p[0]), float(p[1]), (az + row) * STUD + float(p[2]))
			for side: int in 2:
				var mine: Vector3 = _local(halves[side], world)
				var up: float = _up(mine, along_x)
				var lengthwise: float = mine.x if along_x else mine.z
				var reach: Array = spans[side]
				if up < float(reach[0]) * STUD - 1.0 or up > float(reach[1]) * STUD + 1.0 \
						or lengthwise < w0 * STUD - 1.0 or lengthwise > w1 * STUD + 1.0:
					continue
				var limit: float = -HINGE_DEEP if up > -1.0 and up < STUD + 1.0 else 0.0
				if mine.y > limit - UNDER:
					clear = false
					break
			if not clear:
				break
		if not clear:
			break
		best = plates
	return best


## A half's parts in [param section]: plate strips running [param long] studs
## up the slope from [param low], two studs wide (one at an odd end) from
## [param w0] to [param w1] along the ridge, seams staggered strip to strip;
## on them rows of tiles along the ridge in a bond, the row [param cap_row] in
## [param cap]'s colour.
static func _panel(bricks: Array, section: String, along_x: bool, low: int, long: int, w0: int, w1: int,
		under: int, tiles: int, cap_row: int, cap: int) -> void:
	var w: int = w0
	var strip: int = 0
	while w < w1:
		var wide: int = 2 if w1 - w >= 2 else 1
		var pieces: Array = _split(long, PLATES.keys() if wide == 1 else [1] + WIDE.keys(), strip % 2 == 1)
		var s: int = low
		for piece: int in pieces:
			var part: String = PLATES[piece] if wide == 1 else (PLATES[2] if piece == 1 else WIDE[piece])
			# Long side up the slope, but a 1 x 2 two wide lies along the ridge.
			var lengthwise: bool = wide == 2 and piece == 1
			bricks.append(_on(section, along_x, part, under, s, 0, w, lengthwise))
			s += piece
		w += wide
		strip += 1
	for r: int in long:
		var pieces: Array = _bond(w1 - w0, r)
		var at: int = w0
		for piece: int in pieces:
			bricks.append(_on(section, along_x, TILES[piece], cap if r == cap_row else tiles, low + r, 1, at, true))
			at += piece


## A part in a half, at [param up] studs up its slope axis, [param plates] up,
## [param along] studs along its ridge; its long side along the ridge when
## [param lengthwise], else up the slope.
static func _on(section: String, along_x: bool, part: String, color: int, up: int, plates: int, along: int,
		lengthwise: bool) -> Dictionary:
	# A part's long side is along x at rot 0.
	var long_on_x: bool = lengthwise == along_x
	var x: int = along if along_x else up
	var z: int = up if along_x else along
	return {"part": part, "color": color, "x": x, "y": plates, "z": z, "rot": 0 if long_on_x else 1,
		"section": section}


## A row of tiles [param length] studs along the ridge, row [param r] up the
## slope: its seams all an odd number of studs along, where no strip's edge is
## (the strips are two wide from the same end), so every tile that crosses an
## edge ties the strips both sides of it, and from row to row two studs apart,
## in a bond. A seam over a strip's edge ties nothing: a 1 x 2 at a strip's end
## under such a row was held by nothing (the probe's roof along x).
static func _bond(length: int, r: int) -> Array:
	if length < 4:
		return _split(length, TILES.keys(), r % 2 == 1)
	var out: Array = [3 if r % 2 == 0 else 1]
	var left: int = length - int(out[0])
	var last: int = left % 2
	left -= last
	while left > 0:
		for size: int in [8, 6, 4, 2]:
			if size <= left:
				out.append(size)
				left -= size
				break
	if last > 0:
		out.append(last)
	return out


## [param length] in lengths from [param sizes], longest first, from its other
## end when [param flip], so seams fall in different places row to row.
static func _split(length: int, sizes: Array, flip: bool) -> Array:
	var sorted: Array = sizes.duplicate()
	sorted.sort()
	sorted.reverse()
	var out: Array = []
	var left: int = length
	while left > 0:
		for size: int in sorted:
			if size <= left:
				out.append(size)
				left -= size
				break
	# Two runs the same length would put every seam in line: the other end's
	# first piece shortened, where it can be.
	if flip and out.size() > 1:
		out.reverse()
	elif flip and out.size() == 1 and length > 2:
		var first: int = 0
		for size: int in sorted:
			if size < length and size >= 2 and sizes.has(length - size):
				first = size
				break
		if first > 0:
			out = [length - first, first]
	return out


## A gable's courses on its wall's top at [param row]: course k a run of plates
## over every column whose step rises past it, laid from alternate ends.
static func _gable(bricks: Array, heights: Array, along_x: bool, ax: int, ay: int, az: int, row: int,
		color: int) -> void:
	var tallest: int = heights.max() if not heights.is_empty() else 0
	for k: int in tallest:
		var c: int = 0
		while c < heights.size():
			if int(heights[c]) <= k:
				c += 1
				continue
			var start: int = c
			while c < heights.size() and int(heights[c]) > k:
				c += 1
			var at: int = start + 1
			for piece: int in _split(c - start, PLATES.keys(), k % 2 == 1):
				if along_x:
					bricks.append({"part": PLATES[piece], "color": color, "x": ax + row, "y": ay + k,
						"z": az + at, "rot": 1})
				else:
					bricks.append({"part": PLATES[piece], "color": color, "x": ax + at, "y": ay + k,
						"z": az + row, "rot": 0})
				at += piece
