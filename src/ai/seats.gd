## Whether each part sits on the studs it is on, as a hand feels it: one test
## for the strict audit (src/dev/roof_audit.gd) and the designer's own check
## (Assistant._check, check_design and submit_design).
##
## BrickNet joins a stud and a hole 3 LDU apart and 18 degrees off one another
## (Exact.POS_THR, AXIS_THR), so a part standing 1.5 LDU over the studs under
## it counts as held there. The audit measured each seat along the stud's line
## and across it and failed such a part ("hover"); the designer's check never
## did, and designtested's canal house (12-07) put a 4L bar 1.5 LDU over a
## bicycle's studs that check_design passed and the audit failed (apphunt3).
## Both now ask this, with the same exceptions:
##
## - a hole with another part between it and the stud is on that part, not
##   this stud (a skier's boots on skis over a plate's studs);
## - a hole whose stud's tip does not reach it is open over the stud, not on
##   it (an inverted slope hung from the plate over it);
## - a part every seat of which is lifted alike by at most a lattice cell,
##   flat and on its studs' middles, with something in the way of pressing it
##   home, is seated as a hand presses it (a thick C-clip on its plate).
##
## Pure: items are Exact.Items (or null), indexed as the caller has them.
class_name Seats
extends RefCounted

## How far a stud may stand from its hole, along its line or across it, and be
## seated, in LDU. An LDraw file puts a seated part exactly: the official sets'
## seats measure 0.0 (roof_audit --selftest prints their largest).
const SEAT := 1.0
## How nearly a stud and its hole must point the same way to be flat: cos 2.6
## degrees. BrickNet's 0.95 is 18 degrees.
const FLAT := 0.999
## How far along its line a hole is looked for over a stud it misses, LDU: a
## plate and a half.
const NEAR_ALONG := 12.0
## ...and across it.
const NEAR_ACROSS := 3.0
## How tall a stud stands over its part, LDU: a hole further over a stud's
## foot than this and [constant SEAT] does not reach it.
const STUD_TALL := 4.0
## How far the app's 2 LDU lattice may set a part over its seat to keep it out
## of what is under it, LDU: one cell.
const LIFT := 2.0
## How far two parts may run into each other and be forgiven, LDU: the
## lattice's cell (roof_audit's COLLIDE).
const COLLIDE := 2.0


## BrickNet's joins of [param items], each stud's seat measured:
## {"joins": [[a, b], ...] every join that holds (a seated stud, a hinge, an
## axle, a ball, a fixed joint), "flawed": {hole's part: [[stud's part, seat],
## ...]} the seats that do not, "on_studs": {part: true} the parts whose holes
## BrickNet puts on some stud, "seats": [how far along, LDU, ...]}.
static func read(items: Array) -> Dictionary:
	var joins: Array = []
	var flawed: Dictionary = {}
	var on_studs: Dictionary = {}
	var seats: Array = []
	for edge: Array in Exact.connections(items):
		var a: int = edge[0]
		var b: int = edge[2]
		var ia: Exact.Item = items[a]
		var ib: Exact.Item = items[b]
		var ka: int = ia.shape.kind[int(edge[1])]
		var kb: int = ib.shape.kind[int(edge[3])]
		var ca: Array = ia.connector(int(edge[1]))
		var cb: Array = ib.connector(int(edge[3]))
		if ka == Exact.STUD or kb == Exact.STUD:
			var stud_i: int = a if ka == Exact.STUD else b
			var hole_i: int = b if ka == Exact.STUD else a
			var stud: Array = ca if ka == Exact.STUD else cb
			var hole: Array = cb if ka == Exact.STUD else ca
			var seat: Dictionary = measure(stud, hole)
			# A third part between the stud's foot and the hole's mouth: the
			# hole is on that part, not on this stud, however near BrickNet's
			# reach puts them. A skier's boots stand 3 LDU over the plate's
			# studs on the skis between them (qT7YMGiaAy), and the boots' holes
			# were read as hovering 3 LDU on the plate.
			if float(seat["along"]) > SEAT and between(items, hole_i, stud_i, stud[1], hole[1]):
				continue
			seats.append(absf(float(seat["along"])))
			on_studs[hole_i] = true
			if seated(seat):
				joins.append([a, b])
			else:
				if not flawed.has(hole_i):
					flawed[hole_i] = []
				(flawed[hole_i] as Array).append([stud_i, seat])
		else:
			# A hinge, an axle, a ball, a fixed joint: BrickNet's own reach, as
			# its labels sit (a shutter's hinge is labelled 2 LDU off its
			# window's in the official sets).
			joins.append([a, b])
	return {"joins": joins, "flawed": flawed, "on_studs": on_studs, "seats": seats}


## The parts of [param items] standing off the studs they are on, each with
## its worst seat: {part: [stud's part, seat]}. Of the parts BrickNet puts on
## studs and those in [param roofs] (slopes and parts turned off the grid:
## [method roof_part]), whose misses beyond BrickNet's reach count too; a part
## on no stud and no roof's is held some other way, or floats, which is said
## as floating. As the audit judges them ([method read], [method near_misses],
## [method open_seats], [method press_home]): [method kind] says which way.
static func off_studs(items: Array, roofs: Dictionary = {}) -> Dictionary:
	var found: Dictionary = read(items)
	var flawed: Dictionary = found["flawed"]
	var on_studs: Dictionary = found["on_studs"]
	near_misses(items, flawed, on_studs)
	open_seats(flawed)
	press_home(items, flawed)
	var out: Dictionary = {}
	for i: int in flawed:
		if on_studs.has(i) or roofs.has(i):
			out[i] = worst(flawed[i])
	return out


## A stud and the hole on it, measured: along (+ hovering, - sunk), across,
## and the angle between their ways; the stud's way, which a hole goes down.
static func measure(stud: Array, hole: Array) -> Dictionary:
	var way: Vector3 = stud[2]
	var gap: Vector3 = (hole[1] as Vector3) - (stud[1] as Vector3)
	var along: float = gap.dot(way)
	var across: float = (gap - way * along).length()
	var dot: float = clampf(way.dot(hole[2]), -1.0, 1.0)
	return {"along": along, "across": across, "dot": dot, "degrees": rad_to_deg(acos(dot)), "way": way}


## The seats of [param flawed] whose stud's tip stops short of the hole by
## more than [constant SEAT]: taken out of it and given back by part. Such a
## hole is open over the stud, not on it. An inverted slope hung from the
## plate over it has its one hole over the brick a plate below (the fox's
## chin, the dragon's 13547s: "hovers 8 LDU"), and a slope over a step has its
## front hole over the lower course: neither stands on those studs nor says
## it does. A part held by nothing else is floating, and said so.
static func open_seats(flawed: Dictionary) -> Dictionary:
	var open: Dictionary = {}
	for i: int in flawed.keys():
		var kept: Array = []
		for one: Array in flawed[i]:
			if float((one[1] as Dictionary)["along"]) > STUD_TALL + SEAT:
				if not open.has(i):
					open[i] = []
				(open[i] as Array).append(one)
			else:
				kept.append(one)
		if kept.is_empty():
			flawed.erase(i)
		else:
			flawed[i] = kept
	return open


## Parts the file sets a lattice cell over their studs because, pressed home,
## a part of them would reach into another by no more than the audit forgives
## anywhere ([constant COLLIDE]): seated, as a hand presses them, taken out of
## [param flawed] and returned as the joins they make, [[part, stud's part],
## ...]. The app places on a 2 LDU lattice. A thick C-clip reaches 1.45 LDU
## under its plate's bottom (11476, 63868, 60470b, 61252: their shapes go to
## -9.45 under a plate 8 deep), so one on a plate whose top runs under the
## clip is set a cell high (the castle's 11476); and a clip round another
## part's bar or handle, the canopy's (Dock Loader Mech), the windscreen's
## (Survey Ship), the fish's (the lakeside campsite), holds its plate where the
## bar is, a cell over the studs. Each was read as hovering 2 LDU over studs
## that hold it. Only when every seat of the part is lifted alike, flat and on
## its studs' middles, by at most [constant LIFT], and something is in the way
## at the seat: a part a cell over its studs with nothing in its way hovers
## (the castle's 63868, whose end clip holds nothing and stands past the plate).
static func press_home(items: Array, flawed: Dictionary) -> Array:
	var joins: Array = []
	for i: int in flawed.keys():
		var lift: float = -1.0
		var way := Vector3.ZERO
		var alike: bool = true
		for one: Array in flawed[i]:
			var seat: Dictionary = one[1]
			var along: float = float(seat["along"])
			if float(seat["dot"]) < FLAT or float(seat["across"]) > SEAT or along <= SEAT \
					or along > LIFT + 0.01 or (lift >= 0.0 and absf(along - lift) > 0.1):
				alike = false
				break
			if lift < 0.0:
				lift = along
				way = seat["way"]
		if not alike or items[i] == null:
			continue
		var item: Exact.Item = items[i]
		var home := Exact.Item.new(item.shape, Transform3D(item.at.basis, item.at.origin - way * lift))
		var deepest: float = 0.0
		for j: int in items.size():
			var other: Exact.Item = items[j]
			if j == i or other == null or RoofCheck.box_gap(home, other) > 0.0:
				continue
			deepest = maxf(deepest, float(Exact.clash(home, other).get("depth", 0.0)))
		if deepest <= 0.25 or deepest > COLLIDE:
			continue
		for one: Array in flawed[i]:
			joins.append([i, int(one[0])])
		flawed.erase(i)
	return joins


## For each part with a hole or tube that takes a stud on its face, the
## nearest stud of another part along that hole's line, within NEAR_ALONG and
## NEAR_ACROSS, pointing nearly the same way, and further off than BrickNet
## joins (POS_THR): a slope hovering 4 LDU over its studs. Into [param flawed].
static func near_misses(items: Array, flawed: Dictionary, on_studs: Dictionary) -> void:
	var holes: Dictionary = {}   ## item -> [connector entries]
	for i: int in items.size():
		var item: Exact.Item = items[i]
		if item == null or on_studs.has(i):
			continue
		for one: Array in item.world():
			if Exact.takes_on_top(item.shape, int(one[0])):
				if not holes.has(i):
					holes[i] = []
				(holes[i] as Array).append(one)
	if holes.is_empty():
		return
	var only := PackedInt32Array()
	for i: int in items.size():
		if items[i] != null:
			only.append(i)
	for pair: Vector2i in Exact.candidates(items, -NEAR_ALONG, Callable(), only):
		for way: Array in [[pair.x, pair.y], [pair.y, pair.x]]:
			var h: int = way[0]
			var s: int = way[1]
			if not holes.has(h):
				continue
			var stud_item: Exact.Item = items[s]
			for hole: Array in holes[h]:
				var at: Vector3 = hole[1]
				var reach := Vector3.ONE * (NEAR_ALONG + 1.0)
				for k: int in Exact.studs_in(stud_item, at - reach, at + reach):
					var stud: Array = stud_item.connector(k)
					var seat: Dictionary = measure(stud, hole)
					if float(seat["dot"]) < Exact.AXIS_THR or float(seat["across"]) > NEAR_ACROSS:
						continue
					if absf(float(seat["along"])) > NEAR_ALONG:
						continue
					# Already measured by BrickNet's own pairing.
					if (at - (stud[1] as Vector3)).length() <= Exact.POS_THR:
						continue
					# Nothing between: a part over a plate over the stud is on
					# the plate, not hovering over the stud.
					if float(seat["along"]) > 0.0 and between(items, h, s, stud[1], at):
						continue
					if not flawed.has(h):
						flawed[h] = []
					(flawed[h] as Array).append([s, seat])


## Whether another part's shape stands between stud [param s]'s foot and hole
## [param h]'s mouth: asked at the stud's tip and halfway.
static func between(items: Array, h: int, s: int, foot: Vector3, mouth: Vector3) -> bool:
	for t: float in [0.35, 0.5, 0.75]:
		var point: Vector3 = foot.lerp(mouth, t)
		for i: int in items.size():
			if i == h or i == s:
				continue
			var item: Exact.Item = items[i]
			if item == null or point.x < item.lo.x or point.x > item.hi.x or point.y < item.lo.y \
					or point.y > item.hi.y or point.z < item.lo.z or point.z > item.hi.z:
				continue
			if Exact.in_shape(item.shape, item.at.affine_inverse() * point):
				return true
	return false


static func seated(seat: Dictionary) -> bool:
	return absf(float(seat["along"])) <= SEAT and float(seat["across"]) <= SEAT and float(seat["dot"]) >= FLAT


## Which way a seat is off: "not flat", "hover", "sunk" or "off stud".
static func kind(seat: Dictionary) -> String:
	if float(seat["dot"]) < FLAT:
		return "not flat"
	if float(seat["along"]) > SEAT:
		return "hover"
	if float(seat["along"]) < -SEAT:
		return "sunk"
	return "off stud"


static func said(seat: Dictionary) -> String:
	match kind(seat):
		"not flat":
			return "lies %s degrees off the studs it is on" % _n(float(seat["degrees"]))
		"hover":
			return "hovers %s LDU over the studs it is on" % _n(float(seat["along"]))
		"sunk":
			return "is sunk %s LDU onto the studs it is on" % _n(-float(seat["along"]))
	return "stands %s LDU off the middle of its studs" % _n(float(seat["across"]))


static func badness(seat: Dictionary) -> float:
	return absf(float(seat["along"])) + float(seat["across"]) + float(seat["degrees"])


## Of one part's seats ([stud's part, seat] each), the one furthest off.
static func worst(seats: Array) -> Array:
	var out: Array = []
	for one: Array in seats:
		if out.is_empty() or badness(one[1]) > badness(out[1]):
			out = one
	return out


## A minifigure's part: its pegs join by what BrickNet does not label, so it
## is held by what it touches, and is no roof's.
static func figure_part(library: PartLibrary, part_id: String) -> bool:
	var info: PartLibrary.PartInfo = library.parts.get(library.resolve(part_id))
	return info != null and (info.category.contains("Minifig") or info.name.contains("Minifig"))


## A slope by its name or category.
static func slope_part(library: PartLibrary, part_id: String) -> bool:
	var info: PartLibrary.PartInfo = library.parts.get(library.resolve(part_id))
	return info != null and (info.category.begins_with("Slope") or info.name.begins_with("Slope")
		or info.name.begins_with("Roof"))


## Whether [param item] (of [param part_id]) is a roof's part, whose misses
## beyond BrickNet's reach are its seats too: a slope or a part turned off the
## grid (a hinged roof's panel), not a figure's.
static func roof_part(library: PartLibrary, part_id: String, item: Exact.Item) -> bool:
	return item != null and not figure_part(library, part_id) \
		and (slope_part(library, part_id) or not Exact.square(item.at.basis))


static func _n(value: float) -> String:
	return str(snappedf(value, 0.1))
