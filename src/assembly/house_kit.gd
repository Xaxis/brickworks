## Walls and roofs laid the way a builder lays them, from a line drawn on the
## plate (the Wall tool) and a closed wall's top (the Roof tool): wallroof,
## 12-10 (bench/results/beatall-2026-12-10/AHEAD.md, change 3).
##
## No LEGO® CAD draws a wall as a line or lays a roof over the walls. A small
## house took Studio's own webinar half an hour, a brick at a time. The
## techniques are the technique library's (tools/designlib/lib2.py, techlib
## 12-10, held to the physical audit), worked here in the app's own frame:
##
##   wall   1 x N bricks in a running bond, each course's joints off the
##          course's below, the courses woven at every corner (one leg takes
##          the corner on a course, the other on the next), on a plinth of
##          embossed stone two courses high, mossy at its foot (21325's). The
##          timber look frames it: dark posts at the corners and between bays
##          four studs wide, a sill beam, a rail at each storey and a head
##          beam, white plaster between (lib2.timber_wall's colours).
##   opening  a window (a 1 x 4 x 3 frame and a latticed pane, 21325's) or a
##          door (a 1 x 4 x 6 frame and door, 10243's) set into a bay: its
##          courses cut round it, a lintel a stud longer than it each side over
##          it.
##   roof   lib2.stepped_roof: 2-deep plate courses stepped up the pitch,
##          each dressed on its front row (pantiles: round tiles over every
##          other stud and cheese troughs between), an overhang of a stud at
##          the eaves and the gables, a ridge of double slopes, and the gables
##          built up under each course.
##
## Frame (the app's, and lib2's): x studs across, z studs deep, y plates up,
## a part's low corner. A part is an origin and a turn in LDU, Y up, which is
## the world's own (Builder places Transform3D(turn, origin) as it is).
## Everything here is pure: a layout is a list of {part, color, at}, the
## same for the same input every time, and checking it for room and putting
## it down are the tool's (HouseTool).
class_name HouseKit
extends RefCounted

const STUD := 20.0
const PLATE := 8.0
## A course: a brick, three plates.
const COURSE := 3

## LDraw colours by name.
const BLACK := 0
const RED := 4
const WHITE := 15
const TAN := 19
const DARK_TAN := 28
const REDDISH_BROWN := 70
const LBG := 71
const DBG := 72
const MEDIUM_NOUGAT := 84
const DARK_GREEN := 288
const DARK_BROWN := 308
const DARK_RED := 320
const OLIVE_GREEN := 330
const SAND_GREEN := 378
const DARK_ORANGE := 484

## Runs a stud wide, by length.
const BRICKS: Dictionary = {1: "3005", 2: "3004", 3: "3622", 4: "3010", 6: "3009", 8: "3008"}
const MASONRY: Dictionary = {1: "3005", 2: "98283", 4: "15533"}
const PLATE1: Dictionary = {1: "3024", 2: "3023b", 3: "3623", 4: "3710", 6: "3666", 8: "3460", 10: "4477"}
const PLATE2: Dictionary = {2: "3022", 3: "3021", 4: "3020", 6: "3795", 8: "3034", 10: "3832", 12: "2445"}

## The wall's styles, in the order the tool offers them: brick in the colour
## picked first (the lead, 12-10: a red picked and white walls laid was the
## colour not respected).
const LOOKS: Array[String] = ["brick", "timber", "stone"]
const LOOK_WORDS: Dictionary = {"timber": "Timber frame", "brick": "Brick", "stone": "Stone"}
## The looks' words are what a wall is built as, never the part: drawn in
## this context (tr(word, LOOK_CONTEXT); msgctxt "wall" in locale/*.po). A
## German brick is a Stein, and Brick and Stone side by side read "Stein |
## Fachwerk | Stein" (uxaudit9 #2); as walls they are Ziegel and Naturstein.
const LOOK_CONTEXT := "wall"

## The roof's looks: the plates under it, the colours mixed by weight, the
## ridge (lib2.ROOF_STYLES), and whether it is stepped up the pitch, studs up
## (lib2.stepped_roof: pantiles), or two panels tipped on tilting hinges
## (lib2.hinged_roof: slate and thatch, as 21325 and 21343 build theirs).
const ROOFS: Dictionary = {
	"pantile": {"under": REDDISH_BROWN, "colours": [[DARK_ORANGE, 6], [REDDISH_BROWN, 3], [MEDIUM_NOUGAT, 1]],
		"ridge": "3044b", "ridge_colour": DARK_ORANGE, "hinged": false},
	"slate": {"under": DBG, "colours": [[DBG, 12], [BLACK, 1]], "ridge_colour": DBG, "hinged": true},
	"thatch": {"under": DARK_TAN, "colours": [[TAN, 5], [DARK_TAN, 5], [OLIVE_GREEN, 1]],
		"ridge_colour": DARK_TAN, "hinged": true},
}
const ROOF_ORDER: Array[String] = ["pantile", "slate", "thatch"]
const ROOF_WORDS: Dictionary = {"pantile": "Pantile", "slate": "Slate", "thatch": "Thatch"}
## Low, medium and steep: plates a stepped roof climbs for each stud in, and
## the degrees a hinged one is tipped nearest to.
const RISES: Array[int] = [1, 2, 3]
const RISE_WORDS: Array[String] = ["Low", "Medium", "Steep"]
const PITCHES: Dictionary = {1: 25.0, 2: 35.0, 3: 45.0}
## A run of 1 x 2 grille tiles, a 1 x 1 tile for an odd stud (a thatch's cap),
## and of tiles (a slate's).
const GRILLE1: Dictionary = {1: "3070b", 2: "2412b"}
const TILE1: Dictionary = {1: "3070b", 2: "3069b", 3: "63864", 4: "2431", 6: "6636", 8: "4162"}

## A window and a door as their sets build them: [part, colour, LDraw position,
## LDraw turn], the first the anchor (lib2.WINDOW_1x4x3, DOOR_1x4x6).
const WINDOW: Array = [["60594", REDDISH_BROWN, [0, 0, 0], [-1, 0, 0, 0, 1, 0, 0, 0, -1]],
	["60607", BLACK, [-32, 4, -4], [0, 0, -1, 0, 1, 0, 1, 0, 0]]]
const DOOR: Array = [["60596", REDDISH_BROWN, [0, 0, 0], [-1, 0, 0, 0, 1, 0, 0, 0, -1]],
	["60623", DARK_GREEN, [32, 0, -5], [-1, 0, 0, 0, 1, 0, 0, 0, -1]]]
## An opening's width in studs and height in courses.
const OPENING_WIDE := 4
const WINDOW_TALL := 3
const DOOR_TALL := 6
## The plinth's courses, and the courses from one beam to the next above it.
const PLINTH := 2
const STOREY := 4
## A bay between posts at most this wide (lib2's timber bays, a window's).
const BAY := 4
## One storey: the plinth, a storey and the head beam (beams at 2 and 6).
## The least a door (6 courses from the foot) and the course over it stand
## in, and a window on the storey: the height a wall is drawn at first.
const ONE_STOREY := PLINTH + STOREY + 1
## Two storeys, beams at 2, 6 and 10.
const TWO_STOREYS := PLINTH + 2 * STOREY + 1
## A room's shorter side from which it stands two storeys high.
const TWO_STOREYS_FROM := 12
const LEAST_COURSES := 3
const MOST_COURSES := 40


## How high a room from [param low] to [param high] (cells, corner to
## corner) is drawn when its height was not chosen: by its footprint, as a
## house's walls go with its plan. Every first room was 11 bricks whatever
## its size, an 8 x 6 a chimney 2.2 times taller than deep with its roof a hat
## on it (uxaudit9 #5). One storey under a shorter side of 12 studs, two from
## there, so a room is no taller in bricks than its shorter side in studs once
## it can hold a door: never under one storey, the least a door and a window
## stand in, as the line after a room tells the next act (HouseTool._lay).
static func courses_for(low: Vector2i, high: Vector2i) -> int:
	var shorter: int = mini(absi(high.x - low.x), absi(high.y - low.y)) + 1
	return TWO_STOREYS if shorter >= TWO_STOREYS_FROM else ONE_STOREY


# -- parts in the frame ---------------------------------------------------------


## The part's body box in its own frame, [low, high] in LDU: its bounds with
## the studs on top taken off, on the lattice (lib2.body).
static func body(library: PartLibrary, part: String) -> Array:
	var info: PartLibrary.PartInfo = library.parts.get(part)
	if info == null:
		return [Vector3(-10, -24, -10), Vector3(10, 0, 10)]
	var b0: Vector3 = info.bounds.position
	var b1: Vector3 = info.bounds.end
	var y1: float = b1.y
	if absf(fposmod(y1, 8.0) - 4.0) < 0.7:
		y1 -= 4.0
	return [Vector3(_r(b0.x, 10), _r(b0.y, 8), _r(b0.z, 10)), Vector3(_r(b1.x, 10), _r(y1, 8), _r(b1.z, 10))]


## [param v] to the nearest [param q], a tie to the even one, as Python rounds.
static func _r(v: float, q: float) -> float:
	var t: float = v / q
	var f: float = floorf(t)
	if absf(t - f - 0.5) < 1e-9:
		return (f if posmod(int(f), 2) == 0 else f + 1.0) * q
	return roundf(t) * q


## Whether the catalogue has [param part] in [param colour] (or says nothing).
static func made_in(library: PartLibrary, part: String, colour: int) -> bool:
	var info: PartLibrary.PartInfo = library.parts.get(part)
	return info != null and (info.colors.is_empty() or info.colors.has(colour))


## A quarter turn [param rot] about the upright: what faces +z at 0 faces +x
## at 1.
static func turn(rot: int) -> Basis:
	var c: float = [1.0, 0.0, -1.0, 0.0][posmod(rot, 4)]
	var s: float = [0.0, 1.0, 0.0, -1.0][posmod(rot, 4)]
	return Basis(Vector3(c, 0, -s), Vector3(0, 1, 0), Vector3(s, 0, c))


## The low and high corners of the part's body turned by [param basis] and
## put at [param origin].
static func box_of(library: PartLibrary, part: String, basis: Basis, origin: Vector3) -> Array:
	var b: Array = body(library, part)
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for x: float in [(b[0] as Vector3).x, (b[1] as Vector3).x]:
		for y: float in [(b[0] as Vector3).y, (b[1] as Vector3).y]:
			for z: float in [(b[0] as Vector3).z, (b[1] as Vector3).z]:
				var p: Vector3 = basis * Vector3(x, y, z) + origin
				lo = lo.min(p)
				hi = hi.max(p)
	return [lo, hi]


## Part [param part] face up, turned [param rot], its body's low corner at
## [param x], [param z] studs and [param y] plates.
static func put(out: Array, library: PartLibrary, part: String, colour: int, x: float, y: float, z: float,
		rot: int = 0, role: String = "") -> void:
	var basis: Basis = turn(rot)
	var lo: Vector3 = box_of(library, part, basis, Vector3.ZERO)[0]
	var origin := Vector3(x * STUD - lo.x, y * PLATE - lo.y, z * STUD - lo.z)
	out.append({"part": part, "color": colour, "at": Transform3D(basis, origin), "role": role})


## A group of [param group] (WINDOW, DOOR) whose anchor's body low corner is
## at [param x], [param z] studs and [param y] plates, turned [param rot]
## (lib2.place_group). The parts after the anchor sit in it as their set's
## do ("in": true), so only the anchor is asked for room.
static func put_group(out: Array, library: PartLibrary, group: Array, x: float, y: float, z: float,
		rot: int, colours: Array, role: String) -> void:
	var r: Basis = turn(rot)
	var items: Array = []
	for n: int in group.size():
		var item: Array = group[n]
		var pos: Array = item[2]
		var m: Array = item[3]
		# LDraw's frame to the app's: x, -y, -z (a half turn about x).
		var f := Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, -1))
		var l := Basis(Vector3(m[0], m[3], m[6]), Vector3(m[1], m[4], m[7]), Vector3(m[2], m[5], m[8]))
		var o := Vector3(float(pos[0]), -float(pos[1]), -float(pos[2]))
		items.append([str(item[0]), int(colours[n]) if n < colours.size() else int(item[1]), r * o, r * (f * l * f)])
	var anchor: Array = items[0]
	var lo: Vector3 = box_of(library, anchor[0], anchor[3], anchor[2])[0]
	var shift := Vector3(x * STUD - lo.x, y * PLATE - lo.y, z * STUD - lo.z)
	for n: int in items.size():
		var one: Array = items[n]
		out.append({"part": one[0], "color": one[1], "at": Transform3D(one[3], (one[2] as Vector3) + shift),
			"role": role, "in": n > 0})


# -- a run in a bond --------------------------------------------------------------


## The lengths [param table] has made in [param colour], longest first.
static func lengths(library: PartLibrary, table: Dictionary, colour: int) -> Array:
	var out: Array = []
	for n: int in table:
		if made_in(library, str(table[n]), colour):
			out.append(n)
	out.sort()
	out.reverse()
	return out


## [param n] studs as pieces from [param avail], their joints off the places
## in [param avoid] where they can be: a running bond (lib2.split).
static func split(n: int, avail: Array, rng: RandomNumberGenerator, avoid: Dictionary,
		prefer_long: bool = true, tries: int = 60) -> Array:
	var sizes: Array = avail.duplicate()
	sizes.sort()
	sizes.reverse()
	var can: Array = [true]
	for r: int in range(1, n + 1):
		var ok: bool = false
		for k: int in sizes:
			if k <= r and bool(can[r - k]):
				ok = true
				break
		can.append(ok)
	var best: Array = []
	var best_bad: int = 1 << 30
	for t: int in tries:
		var out: Array = []
		var at: int = 0
		while at < n:
			var fits: Array = []
			for k: int in sizes:
				if k <= n - at and bool(can[n - at - k]):
					fits.append(k)
			if fits.is_empty():
				for _i: int in n - at:
					out.append(1)
				return out
			var k: int = fits[0]
			if not (prefer_long and t == 0):
				k = fits[rng.randi() % mini(3, fits.size())] if prefer_long else fits[rng.randi() % fits.size()]
			out.append(k)
			at += k
		var bad: int = 0
		var s: int = 0
		for i: int in out.size() - 1:
			s += int(out[i])
			if avoid.has(s):
				bad += 1
		if bad < best_bad:
			best = out
			best_bad = bad
		if bad == 0 and t > 0:
			break
	if best_bad > 0:
		# Picks among the longest three can miss the only clean splits (18 studs
		# with every even joint barred needs an odd piece): the fewest pieces with
		# no joint barred, where there is such a split.
		var way: Dictionary = {n: []}
		for r: int in range(n - 1, -1, -1):
			if r > 0 and avoid.has(r):
				continue
			for k: int in sizes:
				if way.has(r + k) and (not way.has(r) or (way[r + k] as Array).size() + 1 < (way[r] as Array).size()):
					way[r] = [k] + (way[r + k] as Array)
		if way.has(0):
			best = way[0]
	return best


## A colour from [param mix], [[colour, weight], ...], by weight.
static func pick(mix: Array, rng: RandomNumberGenerator) -> int:
	var total: float = 0.0
	for one: Array in mix:
		total += float(one[1])
	var at: float = rng.randf() * total
	for one: Array in mix:
		at -= float(one[1])
		if at < 0.0:
			return int(one[0])
	return int((mix[mix.size() - 1] as Array)[0])


## A row of [param n] studs of [param table]'s parts along x from [param x]
## (or z), at row [param z] (or x) and [param y] plates, coloured by [param
## mix]. The joints made, as places along the row from its start.
static func run(out: Array, library: PartLibrary, table: Dictionary, mix: Array, x: int, y: int, z: int,
		n: int, along_x: bool, rng: RandomNumberGenerator, avoid: Dictionary, role: String) -> Dictionary:
	var c0: int = pick(mix, rng)
	var avail: Array = lengths(library, table, c0)
	if avail.is_empty():
		avail = [1] if table.has(1) else [table.keys().min()]
	var pieces: Array = split(n, avail, rng, avoid)
	var at: int = 0
	var joints: Dictionary = {}
	for k: int in pieces:
		var c: int = pick(mix, rng)
		var part: String = str(table.get(k, table.values()[0]))
		if not made_in(library, part, c):
			c = c0
		if along_x:
			put(out, library, part, c, x + at, y, z, 0, role)
		else:
			put(out, library, part, c, x, y, z + at, 1, role)
		at += k
		if at < n:
			joints[at] = true
	return joints


# -- walls ------------------------------------------------------------------------


## The legs of [param path] (cells, each leg square to the grid): [from, to,
## step, cells]. A leg of no length is passed over.
static func legs_of(path: Array) -> Array:
	var out: Array = []
	for i: int in path.size() - 1:
		var a: Vector2i = path[i]
		var b: Vector2i = path[i + 1]
		if a == b:
			continue
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var n: int = maxi(absi(b.x - a.x), absi(b.y - a.y)) + 1
		out.append([a, b, step, n])
	return out


## Whether [param path] goes round and back to where it began.
static func closed(path: Array) -> bool:
	return path.size() >= 4 and path[0] == path[path.size() - 1] and legs_of(path).size() >= 3


## Whether every leg of [param path] is square to the grid.
static func square(path: Array) -> bool:
	for i: int in path.size() - 1:
		var a: Vector2i = path[i]
		var b: Vector2i = path[i + 1]
		if a.x != b.x and a.y != b.y:
			return false
	return true


## Where the posts of a timber leg [param n] studs long stand, as places
## along it from 0: its two ends and between bays as even as they come, each
## [constant BAY] wide or more so a window fits it (12 studs: bays of 4 and 5).
static func posts(n: int) -> Array:
	if n <= 2:
		return [0, n - 1]
	var bays: int = maxi(1, floori((n - 1) / float(BAY + 1)))
	var out: Array = []
	for m: int in bays + 1:
		var p: int = roundi(m * (n - 1) / float(bays))
		if not out.has(p):
			out.append(p)
	return out


## What course [param k] of a wall [param courses] high is: "plinth", "beam"
## (a sill, a rail or the head) or "body".
static func course_kind(k: int, courses: int) -> String:
	if courses >= PLINTH + 2 and k < PLINTH:
		return "plinth"
	if k == courses - 1 or (k >= PLINTH and (k - PLINTH) % STOREY == 0):
		return "beam"
	return "body"


## Which side of each leg is outside, as a step across it: away from the
## middle of the path, or toward [param toward] (a point in studs, the
## camera's) for a leg the middle lies on.
static func outsides(path: Array, toward: Vector2) -> Array:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p: Vector2i in path:
		lo = lo.min(Vector2(p))
		hi = hi.max(Vector2(p))
	var middle: Vector2 = (lo + hi) * 0.5
	var out: Array = []
	for leg: Array in legs_of(path):
		var a: Vector2i = leg[0]
		var step: Vector2i = leg[2]
		var across := Vector2i(-step.y, step.x)
		var off: float = (Vector2(a) - middle).dot(Vector2(across))
		if absf(off) < 0.25:
			off = (toward - Vector2(a)).dot(Vector2(across))
		out.append(across if off >= 0.0 else -across)
	return out


## The quarter turn that faces a window built facing +z toward [param out].
static func facing(out: Vector2i) -> int:
	if out == Vector2i(0, 1):
		return 0
	if out == Vector2i(1, 0):
		return 1
	if out == Vector2i(0, -1):
		return 2
	return 3


## Where an opening of [param kind] goes on leg [param leg] of [param path]
## near place [param along], as {leg, at, kind, base}; {} with why in
## [param why] when none fits there ([English pattern, its values], for the
## tool to say in the person's language; a roof's why the same). [param course]: the course clicked,
## which picks the storey a window is in.
static func opening_near(path: Array, look: String, courses: int, leg: int, along: int, course: int,
		kind: String, why: Array) -> Dictionary:
	var legs: Array = legs_of(path)
	if leg < 0 or leg >= legs.size():
		why.append(["that is not on a wall", []])
		return {}
	var n: int = int((legs[leg] as Array)[3])
	var base: int = 0
	var tall: int = DOOR_TALL
	if kind == "window":
		tall = WINDOW_TALL
		var band: int = maxi(0, floori((course - (PLINTH + 1)) / float(STOREY)))
		base = PLINTH + 1 + STOREY * band
		while base > PLINTH + 1 and base + tall >= courses:
			base -= STOREY
	if base + tall >= courses:
		why.append(["the wall is %d bricks high: a %s needs %d, and a course over it", [courses, kind,
			base + tall + 1]])
		return {}
	# In the bay clicked, in every style: a timber frame's bays between its
	# posts, and the same bays in brick and stone, so openings stand evenly
	# with a stud of wall between them.
	var at: int = -1
	var p: Array = posts(n)
	for i: int in p.size() - 1:
		var a: int = p[i]
		var b: int = p[i + 1]
		if along >= a and along <= b:
			if b - a - 1 < OPENING_WIDE:
				why.append(["this bay is %d studs wide: a %s needs %d", [b - a - 1, kind, OPENING_WIDE]])
				return {}
			at = a + 1 + (b - a - 1 - OPENING_WIDE) / 2
			break
	if at < 1 or at + OPENING_WIDE > n - 1:
		why.append(["this wall is %d studs long: a %s needs %d and a stud each side", [n, kind,
			OPENING_WIDE + 2]])
		return {}
	return {"leg": leg, "at": at, "kind": kind, "base": base}


## Whether two openings are in each other's way: on one wall, their courses
## (a lintel's with them) shared, and less than a stud of wall between them.
## Side by side with a post between, as a door and the window in the next
## bay are, they are not: their lintels meet over it (wall).
static func clash(one: Dictionary, two: Dictionary) -> bool:
	if int(one["leg"]) != int(two["leg"]):
		return false
	var tall1: int = DOOR_TALL if str(one["kind"]) == "door" else WINDOW_TALL
	var tall2: int = DOOR_TALL if str(two["kind"]) == "door" else WINDOW_TALL
	var b1: int = int(one["base"])
	var b2: int = int(two["base"])
	if b1 > b2 + tall2 or b2 > b1 + tall1:
		return false
	var a1: int = int(one["at"])
	var a2: int = int(two["at"])
	return a1 <= a2 + OPENING_WIDE and a2 <= a1 + OPENING_WIDE


## The wall along [param path] (cells, each leg square to the grid; back to
## its first cell for a room), [param courses] bricks high on [param base]
## plates, of [param look] in [param colour] (the brick look's), with
## [param openings] ({leg, at, kind, base}, opening_near's). [param toward]
## is where it is seen from (studs), for which side of a straight wall is
## out. {parts: [{part, color, at, role, in}], top: plates, path, closed}.
static func wall(library: PartLibrary, path: Array, base: int, courses: int, look: String, colour: int,
		openings: Array, toward: Vector2 = Vector2.ZERO, seed: int = 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out: Array = []
	var legs: Array = legs_of(path)
	var round_it: bool = closed(path)
	var count: int = legs.size()
	var outs: Array = outsides(path, toward)
	var timber: bool = look == "timber"
	var plaster: Array = [[WHITE, 8], [TAN, 1]] if timber else ([[LBG, 5], [DBG, 2]] if look == "stone"
		else [[colour, 1]])
	var trim: int = DARK_BROWN if look != "brick" else (WHITE if colour != WHITE else DARK_TAN)
	var post_at: Array = []
	for leg: Array in legs:
		post_at.append(posts(int(leg[3])) if timber else [])
	# Per leg, the course below's joints, as places along it.
	var below: Array = []
	for _i: int in count:
		below.append({})
	for k: int in courses:
		var kind: String = course_kind(k, courses)
		var y: int = base + COURSE * k
		for i: int in count:
			var leg: Array = legs[i]
			var a: Vector2i = leg[0]
			var step: Vector2i = leg[2]
			var n: int = leg[3]
			# The corners: leg i's start is corner i, its end corner i + 1; each
			# taken by one leg on a course and the other on the next.
			var has_start: bool = i > 0 or round_it
			var has_end: bool = i < count - 1 or round_it
			var first: int = 0 if not has_start or (k + i) % 2 == 1 else 1
			var last: int = n - 1 if not has_end or (k + (i + 1) % count) % 2 == 0 else n - 2
			if last < first:
				continue
			# What is not laid in the run: openings' cells, and the posts of a
			# timber body course (laid as posts).
			var taken: Dictionary = {}
			var fixed: Array = []        ## [from, to, part, colour, role]
			# Every opening's own columns on this course first, its body's or
			# its lintel's: a lintel laid a stud past its opening each side
			# never laps another's. Taken in the order the openings came, a
			# lintel moved along at a corner lapped the next bay's columns
			# before that bay was counted, and a window over a door between two
			# windows was refused, its lintel in the next one's way (uxaudit10 #5).
			var lintels: Array[int] = []
			for o: Dictionary in openings:
				if int(o["leg"]) != i:
					continue
				var tall: int = DOOR_TALL if str(o["kind"]) == "door" else WINDOW_TALL
				var ob: int = int(o["base"])
				var at: int = int(o["at"])
				if k >= ob and k <= ob + tall:
					for cell: int in range(at, at + OPENING_WIDE):
						taken[cell] = true
				if k == ob + tall:
					lintels.append(at)
			for at: int in lintels:
				# The lintel: a stud past the opening each side, in one piece;
				# moved along where a corner this course is the other leg's.
				var from: int = at - 1
				var to: int = at + OPENING_WIDE
				if from < first:
					to += first - from
					from = first
				if to > last:
					from -= to - last
					to = last
				var lintel: String = str(BRICKS[to - from + 1]) if BRICKS.has(to - from + 1) else ""
				# The next bay's opening or lintel over the post between
				# already: this one over its own opening alone.
				var shared: bool = false
				for cell: int in range(from, to + 1):
					if (cell < at or cell >= at + OPENING_WIDE) and taken.has(cell):
						shared = true
				if from > at or to < at + OPENING_WIDE - 1 or lintel.is_empty() or shared:
					from = at
					to = at + OPENING_WIDE - 1
					lintel = str(BRICKS[OPENING_WIDE])
				var lc: int = trim if made_in(library, lintel, trim) else DARK_BROWN
				fixed.append([from, to, lintel, lc, "lintel"])
				for cell: int in range(from, to + 1):
					taken[cell] = true
			if timber and kind == "body":
				for p: int in post_at[i]:
					if not taken.has(p) and p >= first and p <= last:
						fixed.append([p, p, str(BRICKS[1]), DARK_BROWN, "post"])
						taken[p] = true
			var joints: Dictionary = {}
			# The free stretches, each in a bond off the course below's joints.
			var cell: int = first
			while cell <= last:
				if taken.has(cell):
					cell += 1
					continue
				var from: int = cell
				while cell <= last and not taken.has(cell):
					cell += 1
				var span: int = cell - from
				var avoid: Dictionary = {}
				for j: int in below[i]:
					if j > from and j < from + span:
						avoid[j - from] = true
				var table: Dictionary = BRICKS
				var mix: Array = plaster
				var role: String = "wall"
				if kind == "plinth":
					table = MASONRY
					var share: float = maxf(0.0, 0.45 - 0.2 * k)
					mix = [[SAND_GREEN, share * 7.0 / maxf(0.01, 1.0 - share)], [LBG, 5], [DBG, 2]] \
						if share > 0.0 else [[LBG, 5], [DBG, 2]]
					role = "plinth"
				elif kind == "beam" and timber:
					mix = [[DARK_BROWN, 1]]
					role = "beam"
				elif look == "stone":
					table = MASONRY
				var start: Vector2i = a + step * from
				var made: Dictionary = run(out, library, table, mix, start.x if step.x >= 0 else start.x - span + 1,
					y, start.y if step.y >= 0 else start.y - span + 1, span, step.y == 0, rng,
					_flipped(avoid, span, step), role)
				for j: int in _flipped(made, span, step):
					joints[from + j] = true
				joints[from] = true
				joints[from + span] = true
			for f: Array in fixed:
				var lo: Vector2i = a + step * int(f[0])
				var hi: Vector2i = a + step * int(f[1])
				var corner := Vector2i(mini(lo.x, hi.x), mini(lo.y, hi.y))
				put(out, library, str(f[2]), int(f[3]), corner.x, y, corner.y, 0 if step.y == 0 else 1, str(f[4]))
				joints[int(f[0])] = true
				joints[int(f[1]) + 1] = true
			below[i] = joints
	# The openings' frames, on the course their foot is at.
	for o: Dictionary in openings:
		var i: int = o["leg"]
		if i < 0 or i >= count:
			continue
		var leg: Array = legs[i]
		var a: Vector2i = leg[0]
		var step: Vector2i = leg[2]
		var at: int = o["at"]
		var lo: Vector2i = a + step * at
		var hi: Vector2i = a + step * (at + OPENING_WIDE - 1)
		var corner := Vector2i(mini(lo.x, hi.x), mini(lo.y, hi.y))
		var door: bool = str(o["kind"]) == "door"
		var frame: int = REDDISH_BROWN if look != "brick" else WHITE
		put_group(out, library, DOOR if door else WINDOW, corner.x, base + COURSE * int(o["base"]), corner.y,
			facing(outs[i]), [frame, DARK_GREEN if door else BLACK], str(o["kind"]))
	return {"parts": out, "top": base + COURSE * courses, "path": path, "closed": round_it}


## Places along a stretch read from its other end, for a leg laid toward -x
## or -z: a run is laid from its low corner, so its joints are counted from
## there.
static func _flipped(places: Dictionary, span: int, step: Vector2i) -> Dictionary:
	if step.x >= 0 and step.y >= 0:
		return places
	var out: Dictionary = {}
	for p: int in places:
		out[span - p] = true
	return out


# -- roofs ------------------------------------------------------------------------


## A roof over the walls whose outer corners are [param low] and [param high]
## (cells) and whose tops are at [param y] plates: its ridge along the longer
## side, a stud of overhang at the eaves and the gables. [param look] one of
## ROOFS: stepped (lib2.stepped_roof, [param rise] plates a stud) or hinged
## (lib2.hinged_roof, tipped nearest PITCHES[rise]). The gables are built up
## under it in [param gable_colour], framed in timber over their steps.
## {parts, top, along_x, pitch} or {} with why in [param why]: a stepped
## roof's span across the ridge must be even, to meet there in whole studs.
static func roof(library: PartLibrary, low: Vector2i, high: Vector2i, y: int, look: String, rise: int,
		why: Array, seed: int = 1, overhang: int = 1, gable_colour: int = WHITE) -> Dictionary:
	var w: int = high.x - low.x + 1
	var d: int = high.y - low.y + 1
	if w < 4 or d < 4:
		why.append(["a roof goes over walls at least 4 studs each way (these are %d x %d)", [w, d]])
		return {}
	var hinged: bool = bool((ROOFS.get(look, ROOFS["pantile"]) as Dictionary)["hinged"])
	var along_x: bool = w >= d
	if not hinged and along_x and d % 2 == 1 and w % 2 == 0:
		along_x = false
	elif not hinged and not along_x and w % 2 == 1 and d % 2 == 0:
		along_x = true
	var across: int = d if along_x else w
	if not hinged and across % 2 == 1:
		why.append(["a roof needs an even number of studs across its ridge: these walls are %d x %d", [w, d]])
		return {}
	var out: Array = []
	var said: Dictionary = {}
	# Laid with its ridge along x; along z in a frame turned a quarter: its x
	# is the world's -z, its z the world's x, so a cell i along it is the
	# world's cell -i - 1.
	var lx: int = low.x if along_x else -high.y - 1
	var lz: int = low.y if along_x else low.x
	var length: int = w if along_x else d
	var local: Array = out if along_x else []
	if hinged:
		said = _hinged(local, library, lx, y, lz, length, across, look, float(PITCHES.get(rise, 35.0)), seed,
			overhang, gable_colour)
		if said.is_empty():
			why.append(["no pitch lets the two halves meet over walls %d studs apart", [across]])
			return {}
	else:
		_stepped(local, library, lx, y, lz, length, across, look, rise, seed, overhang, gable_colour)
		var rows: int = across / 2 + overhang
		said = {"top": y + rise * (rows - 1) + 1 + COURSE, "pitch": rad_to_deg(atan2(rise * PLATE, STUD))}
	if not along_x:
		var t: Basis = turn(1)
		for one: Dictionary in local:
			var at: Transform3D = one["at"]
			one["at"] = Transform3D(t * at.basis, t * at.origin)
			out.append(one)
	return {"parts": out, "top": said["top"], "along_x": along_x, "pitch": said["pitch"]}


## lib2.stepped_roof, its ridge along x: [param x], [param z] the walls'
## outer corner, [param length] studs along the ridge, [param depth] across.
static func _stepped(out: Array, library: PartLibrary, x: int, y: int, z: int, length: int, depth: int,
		look: String, rise: int, seed: int, overhang: int, gable_colour: int) -> void:
	var st: Dictionary = ROOFS.get(look, ROOFS["pantile"])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var r_: int = clampi(rise, 1, 3)
	var rows: int = depth / 2 + overhang
	var x0: int = x - overhang
	var l: int = length + 2 * overhang
	var under: int = int(st["under"])
	for side: int in 2:
		var avoid: Dictionary = {}
		for k: int in rows:
			var h: int = y + r_ * k
			var r: int = (z - overhang + k) if side == 0 else (z + depth - 1 + overhang - k)
			var rr: int = r + 1 if side == 0 else r - 1
			var last: bool = k == rows - 1
			if last and side == 1:
				break
			avoid = run(out, library, PLATE2, [[under, 1]], x0, h, mini(r, rr), l, true, rng, avoid,
				"roof course")
			if last:
				break
			_dress(out, library, st, look, x0, l, h + 1, r, side, rng, k)
			for f: int in r_ - 1:
				run(out, library, PLATE1, [[under, 1]], x0, h + 1 + f, rr, l, true, rng, {}, "roof filler")
	var top: int = y + r_ * (rows - 1) + 1
	var zr: int = z - overhang + rows - 1
	var ridge: String = str(st["ridge"])
	var ridge_colour: int = int(st["ridge_colour"])
	for i: int in l:
		put(out, library, ridge, ridge_colour if made_in(library, ridge, ridge_colour) else DBG, x0 + i, top, zr,
			0, "ridge")
	# The gables: a column up each gable wall's cell to the underside of the
	# course over it, framed in timber.
	for gx: int in [x, x + length - 1]:
		for zz: int in range(z, z + depth):
			var k: int = _row_course(zz, z, depth, overhang, rows)
			var under_h: int = y + r_ * k
			if under_h > y:
				_gable_column(out, library, gable_colour, gx, y, zz, under_h - y, zz - z, depth)


## A gable's column of [param plates] at cell [param gx], [param zz] from
## [param y] plates, framed as lib2.hinged_roof frames its gables: the top
## plate of every column dark, so a rafter runs up under the roof over the
## steps, and a dark post up every third row ([param at] of [param depth]),
## the rest the wall's [param colour].
static func _gable_column(out: Array, library: PartLibrary, colour: int, gx: int, y: int, zz: int, plates: int,
		at: int, depth: int) -> void:
	var post: bool = at % 3 == 1 and at > 0 and at < depth - 1
	if plates > 1:
		_column(out, library, DARK_BROWN if post else colour, gx, y, zz, plates - 1)
	put(out, library, str(PLATE1[1]), DARK_BROWN, gx, y + plates - 1, zz, 0, "gable rafter")


## The lowest course whose strip covers row [param zz].
static func _row_course(zz: int, z: int, depth: int, overhang: int, rows: int) -> int:
	var best: int = 1 << 20
	for side: int in 2:
		for k: int in rows:
			var r: int = (z - overhang + k) if side == 0 else (z + depth - 1 + overhang - k)
			var rr: int = r + 1 if side == 0 else r - 1
			if zz == r or zz == rr:
				best = mini(best, k)
	return 0 if best == 1 << 20 else best


static func _column(out: Array, library: PartLibrary, colour: int, x: int, y: int, z: int, plates: int) -> void:
	var at: int = y
	var left: int = plates
	while left >= COURSE:
		put(out, library, str(BRICKS[1]), colour, x, at, z, 0, "gable")
		at += COURSE
		left -= COURSE
	while left >= 1:
		put(out, library, str(PLATE1[1]), colour, x, at, z, 0, "gable")
		at += 1
		left -= 1


## A course's front row dressed: pantiles' round tiles over every other stud
## with cheese troughs between, or slopes and cheese for slate and thatch,
## each running down toward the eave (lib2._dress).
static func _dress(out: Array, library: PartLibrary, st: Dictionary, look: String, x0: int, l: int, y: int,
		r: int, side: int, rng: RandomNumberGenerator, k: int) -> void:
	var rot: int = 2 if side == 0 else 0
	var mix: Array = st["colours"]
	if look == "pantile":
		for i: int in l:
			var part: String = "98138" if (i + posmod(x0, 2)) % 2 == 0 else "54200"
			var c: int = pick(mix, rng)
			if not made_in(library, part, c):
				c = DARK_ORANGE
			put(out, library, part, c, x0 + i, y, r, 0 if part == "98138" else rot, "pantile")
		return
	var at: int = 0
	if look == "slate":
		# 1 x 2 slates in a running bond: every second course starts with a
		# half slate, so each joint sits over the middle of the slate below;
		# the eave course doubled in black.
		if k % 2 == 1:
			put(out, library, "54200", pick(mix, rng), x0, y, r, rot, "slate")
			at = 1
		while at < l:
			var c: int = BLACK if k == 0 else pick(mix, rng)
			if at + 2 <= l:
				put(out, library, "85984", c, x0 + at, y, r, rot, "slate")
				at += 2
			else:
				put(out, library, "54200", c, x0 + at, y, r, rot, "slate")
				at += 1
		return
	# Thatch: straw laid in courses, each mostly one tone (tan and dark tan in
	# turn, a little olive), every second course a band of grille tiles between
	# cheese lips, the others a row of cheese slopes; the outer stud each end
	# runs down sideways, the thatch rolled over the verge.
	var tone: int = [TAN, DARK_TAN][k % 2]
	while at < l:
		var edge: bool = at == 0 or at == l - 1
		var part: String = "54200"
		if not edge and k % 2 == 0 and rng.randf() < 0.85 and at + 2 <= l - 1:
			part = "2412b"
		var c: int = tone if rng.randf() < 0.93 else pick(mix, rng)
		if not made_in(library, part, c):
			c = TAN
		if part == "54200":
			put(out, library, part, c, x0 + at, y, r, ((3 if at == 0 else 1) if edge else rot), "thatch")
			at += 1
		else:
			put(out, library, part, c, x0 + at, y, r, 0, "thatch grille")
			at += 2


## Runs of consecutive whole numbers in a sorted list (lib2._segments).
static func _segments(values: Array) -> Array:
	var out: Array = []
	for v: int in values:
		if not out.is_empty() and v == int((out[out.size() - 1] as Array)[-1]) + 1:
			(out[out.size() - 1] as Array).append(v)
		else:
			out.append([v])
	return out


## Two plates over [param cells] (Vector2i -> true) at [param y] and y + 1,
## woven (lib2.woven): the lower in 2-wide runs along x row pair by row pair,
## the upper along z column pair by column pair (1-wide where one is left
## over), every plate of one layer crossing the other's, so the whole is one
## piece whatever stands on it.
static func woven(out: Array, library: PartLibrary, cells: Dictionary, y: int, colour: int,
		rng: RandomNumberGenerator, role: String) -> void:
	for layer: int in 2:
		var along_x: bool = layer == 0
		var yy: int = y + layer
		var left: Dictionary = cells.duplicate()
		var rows: Array = []
		var first: int = 1 << 30
		for c: Vector2i in cells:
			var row: int = c.y if along_x else c.x
			if not rows.has(row):
				rows.append(row)
			first = mini(first, c.x if along_x else c.y)
		rows.sort()
		# The other layer's pairs break every second stud from its first: a
		# run's joints keep off those lines, so no seam runs through both.
		var seams: Array = []
		for k: int in range(1, 64):
			seams.append(first + 2 * k)
		for r: int in range(int(rows[0]), int(rows[rows.size() - 1]) + 1, 2):
			var ps: Array = []
			for c: Vector2i in left:
				var p: int = c.x if along_x else c.y
				if (c.y if along_x else c.x) == r and left.has(_cell(r + 1, p, along_x)):
					ps.append(p)
			ps.sort()
			for seg: Array in _segments(ps):
				if seg.size() < 2:
					continue
				var at: Vector2i = _cell(r, int(seg[0]), along_x)
				run(out, library, PLATE2, [[colour, 1]], at.x, yy, at.y, seg.size(), along_x, rng,
					_from(seams, int(seg[0])), role)
				for p: int in seg:
					left.erase(_cell(r, p, along_x))
					left.erase(_cell(r + 1, p, along_x))
		for r: int in rows:
			var ps: Array = []
			for c: Vector2i in left:
				if (c.y if along_x else c.x) == r:
					ps.append(c.x if along_x else c.y)
			ps.sort()
			for seg: Array in _segments(ps):
				var at: Vector2i = _cell(r, int(seg[0]), along_x)
				run(out, library, PLATE1, [[colour, 1]], at.x, yy, at.y, seg.size(), along_x, rng,
					_from(seams, int(seg[0])), role)


static func _cell(row: int, place: int, along_x: bool) -> Vector2i:
	return Vector2i(place, row) if along_x else Vector2i(row, place)


## Places in [param places] past [param start], counted from it.
static func _from(places: Array, start: int) -> Dictionary:
	var out: Dictionary = {}
	for p: int in places:
		if p > start:
			out[p - start] = true
	return out


## lib2.hinged_roof, its ridge along x: two halves tipped on tilting hinges
## (3937 on the eave walls, 3938 under each half), each a panel of two woven
## plates dressed in the look's courses, tipped as one; the back half's top
## edge just under the front half's underside, the front running on past it
## as the ridge's cap; the pitch the one nearest [param pitch] (15 to 45
## degrees) at which they meet so. Gables stepped up the gable walls to just
## under the halves, framed in timber. {top, pitch} or {} when no pitch meets.
static func _hinged(out: Array, library: PartLibrary, x: int, y: int, z: int, length: int, depth: int,
		look: String, pitch: float, seed: int, overhang: int, gable_colour: int) -> Dictionary:
	var st: Dictionary = ROOFS[look]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var zf: int = z + depth - 1
	var zb: int = z
	# A tilting hinge's pin: 14 LDU over its base's foot.
	var pin_y: float = y * PLATE + 14.0
	var pf: float = zf * STUD + 10.0
	var pb: float = zb * STUD + 10.0
	var span: float = pf - pb
	# A panel's underside and dressed top over its pin.
	var t0: float = 10.0
	var top: float = 34.0
	var nb: int = -1
	var a: float = 0.0
	for n: int in range(2, 24):
		var s_end: float = STUD * (n - 1) + 10.0
		var f := func(angle: float) -> float:
			return -span * sin(angle) + s_end * sin(2.0 * angle) + top * cos(2.0 * angle) - (t0 - 0.5)
		var lo: float = deg_to_rad(15.0)
		var hi: float = deg_to_rad(45.0)
		if float(f.call(lo)) * float(f.call(hi)) > 0.0:
			continue
		for _i: int in 60:
			var mid: float = (lo + hi) * 0.5
			if float(f.call(lo)) * float(f.call(mid)) <= 0.0:
				hi = mid
			else:
				lo = mid
		var angle: float = (lo + hi) * 0.5
		if nb < 0 or absf(rad_to_deg(angle) - pitch) < absf(rad_to_deg(a) - pitch):
			nb = n
			a = angle
	if nb < 0:
		return {}
	var s_end: float = STUD * (nb - 1) + 10.0
	var sa: float = sin(a)
	var ca: float = cos(a)
	# The back half's dressed top edge, in the front half's slope distance.
	var cy: float = pin_y + s_end * sa + top * ca
	var cz: float = pb + s_end * ca - top * sa
	var s_c: float = (cy - pin_y) * sa - (cz - pf) * ca
	var nf: int = ceili(s_c / STUD) + 1
	var x0: int = x - 1
	var l: int = length + 2
	var mix: Array = st["colours"]
	var hinge_xs: Array = range(x + 1, x + length - 2, 3)
	for hx: int in hinge_xs:
		put(out, library, "3937", DBG, hx, y, zf, 0, "roof hinge")
		put(out, library, "3937", DBG, hx, y, zb, 2, "roof hinge")
	for front: bool in [false, true]:
		var n: int = nf if front else nb
		var row: int = zf if front else zb
		var local: Array = []
		var rows: Array = range(row - (n - 1), row + overhang + 1) if front else range(row - overhang, row + n)
		# A tilting hinge tips one way only: the back's is turned half round.
		for hx: int in hinge_xs:
			put(local, library, "3938", DBG, hx, y + 1, row, 0 if front else 2, "roof hinge")
		var cells: Dictionary = {}
		for i: int in l:
			for r: int in rows:
				cells[Vector2i(x0 + i, r)] = true
		woven(local, library, cells, y + 3, int(st["under"]), rng, "roof panel")
		var order: Array = rows.duplicate()
		order.sort()
		if front:
			order.reverse()
		for k: int in order.size():
			var r: int = order[k]
			var up: int = (row - r) if front else (r - row)
			if (not front and up == n - 1) or (front and STUD * up + 10.0 > s_c - 10.0):
				# The cap: one run along the top, grille tiles for thatch, tiles
				# for slate, the front's in the ridge's colour.
				run(local, library, GRILLE1 if look == "thatch" else TILE1,
					[[int(st["ridge_colour"]), 1]] if front else mix, x0, y + 5, r, l, true, rng, {}, "ridge")
				continue
			_dress(local, library, st, look, x0, l, y + 5, r, 1 if front else 0, rng, k)
		var tip := Basis(Vector3.RIGHT, a if front else -a)
		var pin := Vector3(0.0, pin_y, pf if front else pb)
		for one: Dictionary in local:
			var at: Transform3D = one["at"]
			one["at"] = Transform3D(tip * at.basis, tip * (at.origin - pin) + pin)
			out.append(one)
	# The gables: up each gable wall to just under the halves, where a half
	# reaches over the cell (from its eave overhang to its top edge).
	var s_lo: float = -(10.0 + STUD * overhang)
	for gx: int in [x, x + length - 1]:
		for zz: int in range(z, z + depth):
			var lowest: float = INF
			for half: Array in [[true, pf, nf], [false, pb, nb]]:
				var s_hi: float = STUD * (int(half[2]) - 1) + 10.0
				for zc: float in [zz * STUD, zz * STUD + STUD]:
					var s: float = (((float(half[1]) - zc) if bool(half[0]) else (zc - float(half[1]))) + t0 * sa) / ca
					if s >= s_lo and s <= s_hi:
						lowest = minf(lowest, pin_y + s * sa + t0 * ca)
			if lowest == INF:
				continue
			var plates: int = floori((lowest - 4.5 - y * PLATE) / PLATE)
			if plates > 0:
				_gable_column(out, library, gable_colour, gx, y, zz, plates, zz - z, depth)
	return {"top": ceili((cy + 26.0) / PLATE), "pitch": snappedf(rad_to_deg(a), 0.1)}
