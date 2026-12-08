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
##   trim      a colour for the eave row, the verges (the halves' edges over
##             the gables) and a collar round each opening, the same on both
##             halves (a grey edge round a snow roof)
##   snow      a colour for a blanket over the field: a plate and a tile, so it
##             stands a plate proud of the trim, its edge over the eave a row of
##             curved slopes (as a builder dresses a winter roof)
##   openings  [{x, z, w, d}]: columns rising through the roof (a chimney, a
##             cupola's post), each its corner cell and its studs across x and z
##             as a brick is placed: each half leaves out the cells a column
##             passes through, ringed by the trim, and the column stands on what
##             is under it, not on the roof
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
## A snow blanket's edge: curved slopes two deep up the slope, two wide or one.
const LIP_WIDE := "15068"
const LIP_ONE := "11477"
## How far a column through the roof keeps from the cells round it, LDU.
const CLEAR := 0.5
## The most air a hole may leave round its column on any side, seen from
## above, LDU: half a stud (RoofCheck.holes refuses more).
const AIR := 10.0
## A dressed half's cells.
enum Cell { HOLE, TRIM, COLLAR, LIP, FIELD }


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
	# A colour each; false (or null) is not said, never colour 0, black.
	var snow: int = int(pattern["snow"]) if pattern.get("snow") is float or pattern.get("snow") is int else -1
	var trim: int = int(pattern["trim"]) if pattern.get("trim") is float or pattern.get("trim") is int \
		else (under if snow >= 0 else -1)
	var openings: Array = []
	for raw: Variant in (pattern.get("openings", []) if pattern.get("openings") is Array else []):
		if raw is Dictionary:
			var o: Dictionary = raw
			openings.append({"x": roundi(float(o.get("x", 0))), "z": roundi(float(o.get("z", 0))),
				"w": maxi(1, roundi(float(o.get("w", 2)))), "d": maxi(1, roundi(float(o.get("d", 2))))})
	# How thick a half is, in plates, at its top edge: a plate and a tile, and a
	# blanket's plate more.
	var thick: float = 3.0 if snow >= 0 else 2.0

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
		var pitch: float = _meeting(near, far, along_x, length, over, asked, sign, far_left, thick)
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
	var edge: Vector3 = _local(near, _corner(far, along_x, _top_end(far_long, over, far_left), thick, 0.0))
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
	var holed: int = 0
	var top_holes: Array = []      ## per half laid dressed, its top layer's holes
	var lows: Array = []      ## per half, its first row up the slope
	for side: int in 2:
		lows.append(-over if side == 0 else 1 + over - int(lengths[side]))
	for side: int in 2:
		var long: int = lengths[side]
		var low: int = -over if side == 0 else 1 + over - long
		# The lapping half's row at the ridge is the cap: the left's last, the right's first.
		var cap_row: int = -1 if side != lapper else ((long - 1) if side == 0 else 0)
		if trim < 0 and snow < 0 and openings.is_empty():
			_panel(bricks, names[side], along_x, low, long, w0, w1, under, tiles, cap_row, cap)
			continue
		var cut: Array = _holes(halves[side], along_x, low, long, w0, w1, openings, thick)
		holed += (cut[0] as Dictionary).size()
		top_holes.append(cut[0])
		# The eave's row: the left's (or back's) first, the other's last.
		var eave: int = low if side == 0 else low + long - 1
		_dressed(bricks, names[side], along_x, low, long, w0, w1, eave, 1 if side == 0 else -1, cut[0], under,
			tiles, low + cap_row if cap_row >= 0 else -9999, cap, trim, snow, cut[1])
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
	# The gables, cut to the pitch under both halves and filled to their
	# undersides; none where the house has its own ("gables": false, a roof
	# laid again on gables already built).
	var spans: Array = [[-over, int(lengths[0]) - over], [1 + over - int(lengths[1]), 1 + over]]
	var courses: int = 0
	for row: int in ([0, eaves - 1] if pattern.get("gables", true) != false else []):
		var tops: Array = []
		for c: int in range(1, span - 1):
			tops.append(_topped(halves, spans, along_x, ax, ay, az, c, row, w0, w1))
		for top: Array in tops:
			courses = maxi(courses, int(top[0]))
		_gable(bricks, tops, along_x, ax, ay, az, row, gable)
	# A cupola's seat on the ridge: the cap row left bare over two studs, a
	# hinge on it turned back level, a 2 x 2 plate on that (roofbuild4's barn).
	var saddled: String = ""
	var saddle: Variant = pattern.get("saddle")
	if saddle is Dictionary or saddle is float or saddle is int:
		saddled = _saddle(bricks, raws, saddle if saddle is Dictionary else {"at": saddle}, name, names[lapper],
			lapper, along_x, ax, az, eaves, lengths[lapper], over, cap, snow >= 0, trouble)
		if saddled.is_empty():
			return {}
	var holes_at: Array = []
	for n: int in openings.size():
		var box: Dictionary = _opening_box(halves, along_x, openings[n], thick, lows, lengths)
		# The air the hole leaves round its column, and where a column a stud or
		# more across the slope would leave half a stud or less, for the check.
		var air: Array = _air_round(halves, top_holes, along_x, n, openings[n], thick)
		box["air"] = snappedf(float(air[0]), 0.1)
		box["air_side"] = air[1]
		var fits: Array = []
		if float(air[0]) > AIR:
			for k: int in [1, -1, 2, -2, 3, -3]:
				var moved: Dictionary = (openings[n] as Dictionary).duplicate()
				moved["z" if along_x else "x"] = int(moved["z" if along_x else "x"]) + k
				var cuts: Array = []
				for side: int in 2:
					cuts.append(_cut(halves[side], along_x, lows[side], lengths[side], w0, w1, [moved],
						(thick - 1.0) * PLATE, thick * PLATE))
				if float(_air_round(halves, cuts, along_x, 0, moved, thick)[0]) <= AIR:
					fits.append(int(moved["z" if along_x else "x"]))
				if fits.size() >= 2:
					break
		box["fits"] = fits
		box["across"] = "z" if along_x else "x"
		holes_at.append(box)
	var said: String = ("roof '%s': halves %d and %d studs up the slope at %s degrees (asked %s), "
		% [name, lengths[0], lengths[1], Hinges._num(snappedf(pitch, 0.1)), Hinges._num(snappedf(asked, 0.1))]
		+ "the %s lapping the %s's top edge and resting on it, its top row the cap; %d hinges a side; "
		% [names[lapper].trim_prefix(name + " "), names[1 - lapper].trim_prefix(name + " "), offsets.size() + 1]
		+ "gables %d plates high under both halves, each step topped with a slope or a tile up to the roof; %d parts. Its halves are sections '%s' and '%s'"
		% [courses, bricks.size() + 4 + (1 if not saddled.is_empty() else 0), names[0], names[1]]
		+ ("; openings through it: %d, %d studs of roof left out, ringed by the trim: stand a column (a chimney) in each from what is under it, up past the roof, or check_design refuses the hole"
			% [openings.size(), holed] if not openings.is_empty() else "")
		+ saddled)
	return {"sections": raws, "bricks": bricks, "said": said, "pitch": pitch, "lengths": lengths,
		"openings": holes_at}


## Where opening [param opening] is, for the check that something rises
## through it: {x, z, w, d} as said and the LDU heights its roof spans there,
## the half's surface over the opening's own footprint, plate to tile.
static func _opening_box(halves: Array, along_x: bool, opening: Dictionary, thick: float,
		lows: Array = [], lengths: Array = []) -> Dictionary:
	var low: float = INF
	var high: float = -INF
	for side: int in halves.size():
		var half: Assistant.Section = halves[side]
		var back: Transform3D = half.placed().affine_inverse()
		var at: Transform3D = half.placed()
		for a: float in [float(opening["x"]), float(opening["x"]) + float(opening["w"])]:
			for b: float in [float(opening["z"]), float(opening["z"]) + float(opening["d"])]:
				# Where the half's plane stands over that corner: its local
				# point straight below or above it, along the world's up.
				var p := Vector3(a * STUD, 0.0, b * STUD)
				var local: Vector3 = back * p
				var up_w: Vector3 = back.basis * Vector3.UP
				if absf(up_w.y) < 0.01:
					continue
				var t: float = -local.y / up_w.y
				var on: Vector3 = at * (local + up_w * t)
				var lengthwise: float = (local + up_w * t).x if along_x else (local + up_w * t).z
				var up_slope: float = _up(local + up_w * t, along_x)
				if up_slope < -3.0 * STUD or up_slope > 40.0 * STUD or lengthwise < -4.0 * STUD:
					continue
				# Only over the half itself: the other half's plane, run on past
				# the ridge, stands far over an opening on this side, and the
				# column was asked to rise to it (designtested's chalet case).
				if side < lows.size() and (up_slope < (int(lows[side]) - 1) * STUD
						or up_slope > (int(lows[side]) + int(lengths[side]) + 1) * STUD):
					continue
				low = minf(low, on.y)
				high = maxf(high, on.y + thick * PLATE)
	return {"x": opening["x"], "z": opening["z"], "w": opening["w"], "d": opening["d"], "low": low, "high": high}


## The cupola's seat [param saddle] ({at: studs along the ridge from the
## gable at 0, as the eaves count; color}): the lapping half [param lap]'s
## cap row left bare of tiles over the two studs from there, a tilting hinge
## on them turned back level (section "<name> saddle" within the half), and a
## 2 x 2 plate on it over the ridge, on which a cupola, a bell or a vane is
## built in that section. Said back with where; "" with why in [param trouble].
static func _saddle(bricks: Array, raws: Array, saddle: Dictionary, name: String, lap: String, lapper: int,
		along_x: bool, ax: int, az: int, eaves: int, long: int, over: int, cap: int, snowed: bool,
		trouble: Array) -> String:
	var from: int = roundi(float(saddle.get("at", saddle.get("z", saddle.get("x", (eaves - 2) / 2)))))
	if from < 1 or from > eaves - 3:
		trouble.append("roof '%s': saddle at is the stud along the ridge from the gable (0) where the cupola's two studs begin, 1 to %d (said %s)"
			% [name, eaves - 3, str(saddle.get("at", ""))])
		return ""
	var half: Dictionary = raws[lapper]
	# The cap row: the lapping half's last row up its slope (its first, for the right or front).
	var top: int = (long - 1 - over) if lapper == 0 else (1 + over - long)
	var y: int = 2 if snowed else 1
	var lengths: Dictionary = {}
	for n: int in TILES:
		lengths[TILES[n]] = n
	var kept: Array = []
	var bare: int = 0
	for brick: Dictionary in bricks:
		var part: String = str(brick["part"])
		var row: int = int(brick["z"]) if along_x else int(brick["x"])
		var start: int = int(brick["x"]) if along_x else int(brick["z"])
		var end: int = start + int(lengths.get(part, 0))
		# Only the cap row's tiles along the ridge, not a verge's up the slope.
		if str(brick.get("section", "")) != lap or int(brick["y"]) != y or row != top \
				or not lengths.has(part) or int(brick.get("rot", 0)) != (0 if along_x else 1) \
				or end <= from or start >= from + 2:
			kept.append(brick)
			continue
		# A cap tile over the seat: its studs either side tiled again.
		bare += 1
		for run: Array in [[start, mini(end, from)], [maxi(start, from + 2), end]]:
			var along: int = run[0]
			if int(run[1]) <= along:
				continue
			for piece: int in _split(int(run[1]) - along, TILES.keys(), false):
				kept.append(_on(lap, along_x, TILES[piece], int(brick["color"]), top, y, along, true))
				along += piece
	if bare == 0:
		trouble.append("roof '%s': no cap row on the %s to seat a saddle on at %d" % [name, lap, from])
		return ""
	bricks.assign(kept)
	var seat: String = name + " saddle"
	var color: int = int(saddle.get("color", cap))
	var raw: Dictionary = {"name": seat, "within": lap, "y": y, "hinge": "tilting", "hinge_color": color}
	if along_x:
		raw["x"] = from
		raw["z"] = top
		raw["pitch"] = -float(half["pitch"])
	else:
		raw["x"] = top
		raw["z"] = from
		raw["roll"] = -float(half["roll"])
	raws.append(raw)
	var back: bool = lapper == 1
	bricks.append({"part": str(saddle.get("part", "3022")), "color": color,
		"x": 0 if along_x else (-1 if back else 0), "y": 0, "z": (-1 if back else 0) if along_x else 0,
		"rot": 0, "section": seat})
	return ("; a saddle on the ridge %d-%d studs along: section '%s', a level 2 x 2 plate on a hinge on the cap, "
		% [from, from + 1, seat] + "x %d to %d, z %d to %d in it; build the cupola on its studs (y 1 up) in that section"
		% [-1 if back and not along_x else 0, 0 if back and not along_x else 1,
			-1 if back and along_x else 0, 0 if back and along_x else 1])


## The pitch nearest [param asked] at which the far half, [param length] studs
## up its slope, has its top edge [constant LAP] LDU under the near half, or NAN.
## [param sign] is the near half's lean (1 the left or back, -1 the other);
## [param far_left] whether the far half is the left (or back).
static func _meeting(near: Assistant.Section, far: Assistant.Section, along_x: bool, length: int, over: int,
		asked: float, sign: float = 1.0, far_left: bool = false, thick: float = 2.0) -> float:
	var found: Array = []
	var was: float = NAN
	var step: float = 0.5
	var pitch: float = LEAST
	while pitch <= MOST + 0.001:
		var now: float = _lap(near, far, along_x, length, over, pitch, sign, far_left, thick)
		if not is_nan(was) and signf(now) != signf(was):
			var lo: float = pitch - step
			var hi: float = pitch
			var at_lo: float = was
			for _n: int in 30:
				var mid: float = (lo + hi) * 0.5
				var there: float = _lap(near, far, along_x, length, over, mid, sign, far_left, thick)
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
		var up: float = _up(_local(near, _corner(far, along_x, end, thick, 0.0)), along_x) * sign
		if up < 2.0 * STUD or up > float(length + 2 * over + 4) * STUD:
			continue
		if is_nan(best) or absf(root - asked) < absf(best - asked):
			best = root
	return best


## How far the far half's top edge stands over the near half's underside, less
## [constant LAP]: at its highest corner, top or bottom of its end. Below zero
## the edge is under the near half by more than LAP.
static func _lap(near: Assistant.Section, far: Assistant.Section, along_x: bool, length: int, over: int,
		pitch: float, sign: float = 1.0, far_left: bool = false, thick: float = 2.0) -> float:
	_tip(near, far, along_x, sign * pitch)
	var end: float = _top_end(length, over, far_left)
	var most: float = -INF
	for plates: float in [0.0, thick]:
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
		if not _clear(halves, spans, along_x, ax, az, c, row, w0, w1, points):
			break
		best = plates
	return best


## The cheese slope (54200) a gable's step is topped with: its top's height
## over its foot at its low edge, two-thirds of the way up and at its high
## edge, LDU, the high side its own -z (as [constant LIP_WIDE]'s).
const CHEESE := "54200"
const CHEESE_TOP: Array = [[0.0, 4.0], [16.0, 13.6], [20.0, 16.0]]
const CAP_TILE := "3070b"


## A gable's column [param c] filled to the halves' undersides: [plates of
## the column, the part on its top, its turn], the part a cheese slope rising
## toward the ridge or a tile, whichever stands nearer the roof all across
## the stud, so no stud of the gable shows under the roof. [plates, "", 0]
## where neither fits (under a hinge at the eave).
static func _topped(halves: Array, spans: Array, along_x: bool, ax: int, ay: int, az: int, c: int, row: int,
		w0: int, w1: int) -> Array:
	var best: Array = [_step(halves, spans, along_x, ax, ay, az, c, row, w0, w1), "", 0]
	var filled: float = -INF
	# A tile, then a cheese slope rising each way across the roof: [its
	# points' heights over the step, the high side's way, mean height].
	var tops: Array = [[[[0.0, 8.0], [STUD, 8.0]], 0, 8.0]]
	for way: int in [1, -1]:
		var points: Array = []
		for p: Array in CHEESE_TOP:
			points.append([float(p[0]) if way > 0 else STUD - float(p[0]), float(p[1])])
		tops.append([points, way, 10.0])
	for top: Array in tops:
		var plates: int = -1
		for k: int in range(0, 80):
			var points: Array = []
			for p: Array in top[0]:
				for b: float in [0.0, STUD]:
					points.append([float(p[0]), (ay + k) * PLATE + float(p[1]), b])
			if not _clear(halves, spans, along_x, ax, az, c, row, w0, w1, points):
				break
			plates = k
		if plates < 0:
			continue
		var mean: float = (ay + plates) * PLATE + float(top[2])
		if mean <= filled + 0.01:
			continue
		filled = mean
		var way: int = top[1]
		# The high side up the roof: +across is +x (ridge along z) or +z.
		var turn: int = 0
		if way != 0:
			turn = (3 if way > 0 else 1) if not along_x else (2 if way > 0 else 0)
		best = [plates, CAP_TILE if way == 0 else CHEESE, turn]
	return best


## Whether every point of [param points] ([across in the stud, LDU up, along
## in the stud]) over the gable's column [param c] on row [param row] stands
## [constant UNDER] under each half's underside, or under its hinges' tops
## near its eave.
static func _clear(halves: Array, spans: Array, along_x: bool, ax: int, az: int, c: int, row: int,
		w0: int, w1: int, points: Array) -> bool:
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
				return false
	return true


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


## The cells of a half (Vector2i(up, along) -> which opening) that a column
## rising through the roof passes through, layer by layer: [top, under], the
## top layer's (the tiles, a plate thick, where the eye sees the hole) and the
## layers under it with their studs'. A layer of a cell is cut where its shape,
## seen from above, overlaps the column's by more than [constant CLEAR] (a cell
## only touching its face stays: a part's side against it). Cut through the
## whole roof at once, a column met each layer a plate further down the slope
## than the one over it, and the hole was the column's footprint on the slope
## plus the roof's whole thickness: the chalet's 2 x 2 chimney stood in a slot
## five studs long (designtested, 12-07). Layer by layer each hole is the
## footprint on the slope plus a plate. What lies over an under cell the top
## keeps is the collar ([method _dressed]), a row or two that bridge it. The
## half is laid at its pitch already.
static func _holes(half: Assistant.Section, along_x: bool, low: int, long: int, w0: int, w1: int,
		openings: Array, thick: float) -> Array:
	if openings.is_empty():
		return [{}, {}]
	var top: Dictionary = _cut(half, along_x, low, long, w0, w1, openings, (thick - 1.0) * PLATE, thick * PLATE)
	var under: Dictionary = _cut(half, along_x, low, long, w0, w1, openings, 0.0,
		(thick - 1.0) * PLATE + STUD_TALL)
	# A layer under cut where the top is not stands beside the top's hole, at
	# its low end: what lies on it there is the collar, which bridges it.
	var boxes: Dictionary = _boxes(top)
	for cell: Vector2i in under.keys():
		if not boxes.has(under[cell]):
			top[cell] = under[cell]
	return [top, under]


## The cells of a half whose layer from [param from] to [param to] LDU up its
## thickness, seen from above, overlaps a column of [param openings] by more
## than [constant CLEAR]: Vector2i(up, along) -> which opening.
static func _cut(half: Assistant.Section, along_x: bool, low: int, long: int, w0: int, w1: int,
		openings: Array, from: float, to: float) -> Dictionary:
	var out: Dictionary = {}
	var at: Transform3D = half.placed()
	for s: int in range(low, low + long):
		for w: int in range(w0, w1):
			var lo := Vector3(INF, INF, INF)
			var hi := Vector3(-INF, -INF, -INF)
			for a: float in [s * STUD, (s + 1) * STUD]:
				for b: float in [w * STUD, (w + 1) * STUD]:
					for t: float in [from, to]:
						var p: Vector3 = at * (Vector3(b, t, a) if along_x else Vector3(a, t, b))
						lo = lo.min(p)
						hi = hi.max(p)
			for n: int in openings.size():
				var o: Dictionary = openings[n]
				if hi.x > o["x"] * STUD + CLEAR and lo.x < (o["x"] + o["w"]) * STUD - CLEAR \
						and hi.z > o["z"] * STUD + CLEAR and lo.z < (o["z"] + o["d"]) * STUD - CLEAR:
					out[Vector2i(s, w)] = n
	return out


## Each opening's cells as the Rect2i round them (position, end inclusive):
## opening -> Rect2i, in (up, along).
static func _boxes(holes: Dictionary) -> Dictionary:
	var boxes: Dictionary = {}
	for cell: Vector2i in holes:
		var n: int = holes[cell]
		boxes[n] = (boxes[n] as Rect2i).expand(cell) if boxes.has(n) else Rect2i(cell, Vector2i.ZERO)
	return boxes


## The most air the top layer's holes of both halves ([param tops], per half)
## leave round opening [param n]'s column, as [method _air] says it.
static func _air_round(halves: Array, tops: Array, along_x: bool, n: int, opening: Dictionary,
		thick: float) -> Array:
	var most: Array = [0.0, ""]
	for side: int in mini(halves.size(), tops.size()):
		var one: Array = _air(halves[side], along_x, tops[side], n, opening, thick)
		if float(one[0]) > float(most[0]):
			most = one
	return most


## How much air the top layer's hole leaves round opening [param n]'s column,
## seen from above, LDU: [the most on any side, that side in words]. Up and
## down the slope, from the column's faces where they meet the roof's top to
## the hole's edges there; along the ridge, from its faces to the cells'.
## [0.0, ""] where the half has no hole for it.
static func _air(half: Assistant.Section, along_x: bool, top: Dictionary, n: int, opening: Dictionary,
		thick: float) -> Array:
	var cells: Array = []
	for cell: Vector2i in top:
		if int(top[cell]) == n:
			cells.append(cell)
	if cells.is_empty():
		return [0.0, ""]
	var box: Rect2i = _boxes(top)[n]
	var back: Transform3D = half.placed().affine_inverse()
	var up_w: Vector3 = back.basis * Vector3.UP
	if absf(up_w.y) < 0.01:
		return [0.0, ""]
	var surface: float = thick * PLATE
	var lo: float = INF
	var hi: float = -INF
	var ridge_from: float = INF
	var ridge_to: float = -INF
	for a: float in [float(opening["x"]), float(opening["x"]) + float(opening["w"])]:
		for b: float in [float(opening["z"]), float(opening["z"]) + float(opening["d"])]:
			var local: Vector3 = back * Vector3(a * STUD, 0.0, b * STUD)
			var on: Vector3 = local + up_w * ((surface - local.y) / up_w.y)
			lo = minf(lo, _up(on, along_x))
			hi = maxf(hi, _up(on, along_x))
			var along: float = on.x if along_x else on.z
			ridge_from = minf(ridge_from, along)
			ridge_to = maxf(ridge_to, along)
	# Along the slope a stud of the roof is cos(pitch) of one from above.
	var slope_axis: Vector3 = Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var dir: Vector3 = half.placed().basis.orthonormalized() * slope_axis
	var flat: float = Vector2(dir.x, dir.z).length()
	var first_low: bool = dir.y > 0.0     # the hole's first row is its lowest
	var first: float = (lo - box.position.x * STUD) * flat
	var last: float = ((box.end.x + 1) * STUD - hi) * flat
	var ridge_lo: float = ridge_from - box.position.y * STUD
	var ridge_hi: float = (box.end.y + 1) * STUD - ridge_to
	var sides: Array = [[first, "below" if first_low else "above"],
		[last, "above" if first_low else "below"], [ridge_lo, "beside"], [ridge_hi, "beside"]]
	var most: Array = [0.0, ""]
	for side: Array in sides:
		if float(side[0]) > float(most[0]):
			most = side
	return most


## A half dressed cell by cell: its plates in strips two wide up the slope as
## [method _panel] lays them, round [param holes]; on them the eave's row (the
## row [param eave]), the verges (the first and last studs along the ridge) and
## a collar round each hole in [param trim]'s colour; the rest the field, in
## rows along the ridge whose seams never fall on a strip's edge: tiles, or
## with [param snow] a blanket, a plate and a tile, a plate proud of the trim,
## its edge over the eave's row two rows of curved slopes. [param toward] is
## which way up the slope runs in rows, 1 or -1; [param cap_row] the row whose
## top is the ridge's cap.
static func _dressed(bricks: Array, section: String, along_x: bool, low: int, long: int, w0: int, w1: int,
		eave: int, toward: int, holes: Dictionary, under: int, tiles: int, cap_row: int, cap: int, trim: int,
		snow: int, below: Dictionary = {}) -> void:
	var kind: Dictionary = {}
	# Each opening's collar: the rectangle of cells a stud round its hole.
	var boxes: Dictionary = _boxes(holes)    ## opening -> Rect2i of its hole, in (up, along)
	# The plates are cut where the layers under the top are ([method _holes]),
	# the top where it is: each layer to what passes through it.
	var plate_kind: Dictionary = {}
	for s5: int in range(low, low + long):
		for w5: int in range(w0, w1):
			plate_kind[Vector2i(s5, w5)] = Cell.HOLE if below.has(Vector2i(s5, w5)) or (below.is_empty()
				and holes.has(Vector2i(s5, w5))) else Cell.FIELD
	# The collar: a stud round the hole, and on along the slope over what the
	# layers under the top leave cut beyond it, so it bridges them.
	var collar: Dictionary = {}
	var ends: Dictionary = {}     ## opening -> the rows along the ridge the collar's ends take
	var below_boxes: Dictionary = _boxes(below)
	for n: int in boxes:
		var box: Rect2i = boxes[n]
		var first: int = box.position.x - 1
		var last: int = box.end.x + 1
		if below_boxes.has(n):
			first = mini(first, (below_boxes[n] as Rect2i).position.x)
			last = maxi(last, (below_boxes[n] as Rect2i).end.x)
		var rows: Array = []
		for s: int in range(first, last + 1):
			if s < box.position.x or s > box.end.x:
				rows.append(s)
			for w: int in range(box.position.y - 1, box.end.y + 2):
				collar[Vector2i(s, w)] = n
		ends[n] = rows
	for s: int in range(low, low + long):
		for w: int in range(w0, w1):
			var cell := Vector2i(s, w)
			if holes.has(cell):
				kind[cell] = Cell.HOLE
				continue
			var k: int = Cell.FIELD
			if trim >= 0 and (s == eave or w == w0 or w == w1 - 1):
				k = Cell.TRIM
			elif collar.has(cell):
				k = Cell.COLLAR
			kind[cell] = k
	# The blanket's edge: the two rows over the eave's, where both are field.
	var lip: Dictionary = {}
	if snow >= 0:
		var first: int = eave + toward
		var second: int = eave + 2 * toward
		for w: int in range(w0, w1):
			if kind.get(Vector2i(first, w), -1) == Cell.FIELD and kind.get(Vector2i(second, w), -1) == Cell.FIELD:
				lip[w] = true
				kind[Vector2i(first, w)] = Cell.LIP
				kind[Vector2i(second, w)] = Cell.LIP
	# The plates: strips up the slope, two wide, a hole's columns whole strips,
	# and an odd width's one-wide strip inside, where the rows over it tie it
	# (at a verge only its trim would lie on it).
	var starts: Dictionary = {}
	for n: int in boxes:
		starts[(boxes[n] as Rect2i).position.y] = true
		starts[(boxes[n] as Rect2i).end.y + 1] = true
	var strips: Array = _strips(w0, w1, starts)
	if trim >= 0 and (int(strips.back()[1]) == 1 or int(strips[0][1]) == 1):
		# A strip begins an odd number of studs in, so the one before it is
		# the one-wide.
		var middle: int = w0 + (w1 - w0) / 2
		starts[middle + (1 if (middle - w0) % 2 == 0 else 0)] = true
		var again: Array = _strips(w0, w1, starts)
		if int(again.back()[1]) == 2 and int(again[0][1]) == 2:
			strips = again
	var seams: Dictionary = {}
	for one: Array in strips:
		seams[int(one[0])] = true
	seams.erase(w0)
	for strip: int in strips.size():
		var w: int = strips[strip][0]
		var wide: int = strips[strip][1]
		var s: int = low
		while s < low + long:
			var mask: int = _mask(plate_kind, s, w, wide)
			var e: int = s
			while e < low + long and _mask(plate_kind, e, w, wide) == mask:
				e += 1
			if mask == 3 and wide == 2:
				var at: int = s
				for piece: int in _split(e - s, [1] + WIDE.keys(), strip % 2 == 1):
					bricks.append(_on(section, along_x, PLATES[2] if piece == 1 else WIDE[piece], under, at, 0, w,
						piece == 1))
					at += piece
			else:
				for c: int in wide:
					if mask & (1 << c) == 0:
						continue
					var at: int = s
					for piece: int in _split(e - s, PLATES.keys(), strip % 2 == 1):
						bricks.append(_on(section, along_x, PLATES[piece], under, at, 0, w + c, false))
						at += piece
			s = e
	# The trim: the verges up the slope; the eave's row and what rings a hole
	# row by row below.
	for v: int in ([w0, w1 - 1] if trim >= 0 else []):
		var s2: int = low
		while s2 < low + long:
			if s2 == eave or kind.get(Vector2i(s2, v), -1) != Cell.TRIM:
				s2 += 1
				continue
			var e2: int = s2
			while e2 < low + long and e2 != eave and kind.get(Vector2i(e2, v), -1) == Cell.TRIM:
				e2 += 1
			var at2: int = s2
			for piece: int in _split(e2 - s2, TILES.keys(), false):
				bricks.append(_on(section, along_x, TILES[piece], trim, at2, 1, v, false))
				at2 += piece
			s2 = e2
	# A collar: its ends tiles along the ridge a stud past the hole each side,
	# across the strips' edges there, so each ties the strip the hole cut to
	# the strips beside it; its sides tiles up the slope beside the hole, on
	# the strips beside it, which the hole leaves whole.
	# Flush with what is round it: on a snow roof a plate under each tile, so
	# its top is the blanket's, not a plate down in it.
	var ring: int = trim if trim >= 0 else tiles
	var lift: int = 1 if snow >= 0 else 0
	for n: int in boxes:
		var box: Rect2i = boxes[n]
		for s4: int in ends[n]:
			for run: Array in _runs(kind, s4, box.position.y - 1, box.end.y + 2, Cell.COLLAR):
				# Over plates cut for the column (the low end, where the layers
				# under the top meet it a plate further down), the row bridges
				# them: each piece reaches a strip beside the hole.
				var open: Dictionary = {}
				for w6: int in range(int(run[0]), int(run[1])):
					if plate_kind.get(Vector2i(s4, w6), Cell.FIELD) == Cell.HOLE:
						open[w6] = true
				for layer: int in range(1, 2 + lift):
					var sizes: Dictionary = TILES if layer == 1 + lift else PLATES
					if open.is_empty():
						_row(bricks, section, along_x, sizes, ring, s4, layer, run, seams, 0)
					elif layer == 1 + lift:
						_bridge(bricks, section, along_x, sizes, ring, s4, layer, run, open)
					else:
						# A snow roof's collar plate is in the layers the column
						# passes through: only where they are whole, the tile over
						# them bridging the rest.
						var w7: int = int(run[0])
						while w7 < int(run[1]):
							if open.has(w7):
								w7 += 1
								continue
							var e7: int = w7
							while e7 < int(run[1]) and not open.has(e7):
								e7 += 1
							_row(bricks, section, along_x, sizes, ring, s4, layer, [w7, e7], {}, 0)
							w7 = e7
		for v: int in [box.position.y - 1, box.end.y + 1]:
			var s3: int = box.position.x
			while s3 <= box.end.x:
				if kind.get(Vector2i(s3, v), -1) != Cell.COLLAR:
					s3 += 1
					continue
				var e3: int = s3
				while e3 <= box.end.x and kind.get(Vector2i(e3, v), -1) == Cell.COLLAR:
					e3 += 1
				for layer: int in range(1, 2 + lift):
					var sizes: Dictionary = TILES if layer == 1 + lift else PLATES
					var at3: int = s3
					for piece: int in _split(e3 - s3, sizes.keys(), false):
						bricks.append(_on(section, along_x, sizes[piece], ring, at3, layer, v, false))
						at3 += piece
				s3 = e3
	for s: int in range(low, low + long):
		var r: int = absi(s - eave)
		var verges: int = 1 if trim >= 0 and s != eave else 0
		for run: Array in _runs(kind, s, w0 + verges, w1 - verges, Cell.TRIM):
			_row(bricks, section, along_x, TILES, trim if trim >= 0 else tiles, s, 1, run, seams, r)
		# The field, a row of tiles; or a blanket, a plate and its tile over it.
		var top: int = cap if s == cap_row else (snow if snow >= 0 else tiles)
		for run: Array in _runs(kind, s, w0, w1, Cell.FIELD):
			if snow >= 0:
				_row(bricks, section, along_x, PLATES, snow, s, 1, run, seams, r)
				_row(bricks, section, along_x, TILES, top, s, 2, run, seams, r + 1)
			else:
				_row(bricks, section, along_x, TILES, top, s, 1, run, seams, r)
	# The blanket's edge: curved slopes two rows deep falling to the eave, two
	# wide across a strip's edge, one wide where a run's end leaves one.
	var lower: int = mini(eave + toward, eave + 2 * toward)
	# A curved slope's high side is its own -z: turned to face up the slope.
	var turn: int = posmod((3 if toward > 0 else 1) + (3 if along_x else 0), 4)
	var c2: int = w0
	while c2 < w1:
		if not lip.has(c2):
			c2 += 1
			continue
		var wide2: int = 2 if lip.has(c2 + 1) and not seams.has(c2 + 2) and seams.has(c2 + 1) else 1
		var x: int = c2 if along_x else lower
		var z: int = lower if along_x else c2
		bricks.append({"part": LIP_WIDE if wide2 == 2 else LIP_ONE, "color": snow, "x": x, "y": 1, "z": z,
			"rot": turn, "section": section})
		c2 += wide2


## Which of a strip's columns at row [param s] are roof (not a hole): bit 0 the
## first, bit 1 the second.
static func _mask(kind: Dictionary, s: int, w: int, wide: int) -> int:
	var mask: int = 0
	for c: int in wide:
		if kind.get(Vector2i(s, w + c), Cell.HOLE) != Cell.HOLE:
			mask |= 1 << c
	return mask


## A row along the ridge [param run] ([from, to)) laid over cells cut under
## it ([param open], along -> true): in one piece where a size is that long,
## else in two, each reaching past the cut cells to one end, which stands on a
## strip beside the hole. A piece wholly over cut cells would hold by nothing.
static func _bridge(bricks: Array, section: String, along_x: bool, sizes: Dictionary, color: int, s: int,
		plates: int, run: Array, open: Dictionary) -> void:
	var from: int = run[0]
	var length: int = int(run[1]) - from
	if sizes.has(length):
		bricks.append(_on(section, along_x, sizes[length], color, s, plates, from, true))
		return
	var sorted: Array = sizes.keys()
	sorted.sort()
	sorted.reverse()
	for first: int in sorted:
		var second: int = length - first
		if first >= length or not sizes.has(second):
			continue
		var held: Callable = func(a: int, b: int) -> bool:
			for w: int in range(a, b):
				if not open.has(w):
					return true
			return false
		if held.call(from, from + first) and held.call(from + first, from + length):
			bricks.append(_on(section, along_x, sizes[first], color, s, plates, from, true))
			bricks.append(_on(section, along_x, sizes[second], color, s, plates, from + first, true))
			return
	_row(bricks, section, along_x, sizes, color, s, plates, run, {}, 0)


## The runs [from, to) along the ridge of row [param s] whose cells are [param want].
static func _runs(kind: Dictionary, s: int, from: int, to: int, want: int) -> Array:
	var out: Array = []
	var w: int = from
	while w < to:
		if kind.get(Vector2i(s, w), -1) != want:
			w += 1
			continue
		var e: int = w
		while e < to and kind.get(Vector2i(s, e), -1) == want:
			e += 1
		out.append([w, e])
		w = e
	return out


## A half's plate strips from [param w0] to [param w1]: [[first column, 1 or
## 2 wide]], two wide but where a strip must begin at a column in [param
## starts] (a hole's first, the one past its last).
static func _strips(w0: int, w1: int, starts: Dictionary) -> Array:
	var out: Array = []
	var w: int = w0
	while w < w1:
		var wide: int = 1 if w + 1 >= w1 or starts.has(w + 1) else 2
		out.append([w, wide])
		w += wide
	return out


## A run along the ridge in pieces from [param sizes] (a part a length), at
## [param plates] up, its seams never on a strip's edge ([param seams]), so
## each piece over an edge ties the strips both sides; staggered row to row by
## [param r].
static func _row(bricks: Array, section: String, along_x: bool, sizes: Dictionary, color: int, s: int,
		plates: int, run: Array, seams: Dictionary, r: int) -> void:
	var sorted: Array = sizes.keys()
	sorted.sort()
	sorted.reverse()
	var at: int = run[0]
	var first: bool = true
	while at < int(run[1]):
		var left: int = int(run[1]) - at
		var valid: Array = sorted.filter(func(size: int) -> bool:
			return size <= left and (size == left or not seams.has(at + size)))
		var pick: int = sorted.back()
		if not valid.is_empty():
			pick = valid.back() if first and r % 2 == 1 else valid[0]
		bricks.append(_on(section, along_x, sizes[pick], color, s, plates, at, true))
		at += pick
		first = false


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
## over every column whose step rises past it, laid from alternate ends; on
## each column's top its slope or tile ([method _topped]: [param tops]).
static func _gable(bricks: Array, tops: Array, along_x: bool, ax: int, ay: int, az: int, row: int,
		color: int) -> void:
	var heights: Array = tops.map(func(top: Array) -> int: return int(top[0]))
	for c: int in tops.size():
		var part: String = tops[c][1]
		if part.is_empty():
			continue
		bricks.append({"part": part, "color": color, "x": ax + row if along_x else ax + c + 1,
			"y": ay + int(tops[c][0]), "z": az + c + 1 if along_x else az + row, "rot": int(tops[c][2])})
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
