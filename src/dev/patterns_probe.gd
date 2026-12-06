## Can a shape be said rather than counted out?
##
##   godot --headless --path . --script src/dev/patterns_probe.gd
##
## Writing placements one at a time is the arithmetic a language model is
## worst at. An ellipse twenty studs across is a hundred and fifty plates
## by hand; a wing said twice is a wing a stud out on one side, which is
## why there is a check for exactly that; and four thousand parts cannot
## be dictated in one reply at all.
##
## So the design says the shape — repeat, mirror, fill — and the app does
## the counting. What has to be right is the counting, and the two places
## it goes wrong are both here: a placement names its low corner, so a
## mirrored brick moves by its own width as well; and a part with a hand
## has to swap to its twin, or a model gets two left wings, which looks
## exactly like two right wings until somebody looks at it.
extends SceneTree

var _failures: int = 0
var _library: PartLibrary


func _initialize() -> void:
	_run()


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return

	print("  repeat")
	var row: Array = _made([{
		"pattern": "repeat", "times": 4, "step": {"x": 2},
		"bricks": [{"part": "3023", "color": 71, "x": 0, "y": 0, "z": 0,
			"rot": 0}],
	}])
	_check("four copies, stepped two studs", row.size() == 4)
	_check("...the first where it was written, the last six along",
		row.size() == 4 and float(row[0]["x"]) == 0.0
			and float(row[3]["x"]) == 6.0)
	_check("a repeat with no step is refused",
		_trouble([{"pattern": "repeat", "times": 3,
			"bricks": [{"part": "3023", "x": 0, "y": 0, "z": 0}]}])
			.contains("step"))

	print("")
	print("  mirror")
	# A 2 x 4 brick at x=0 covers studs 0 to 3. Mirrored about x=6 it has
	# to cover 8 to 11, so its corner is 8 — not 12, which is where
	# reflecting the corner alone would put it, and not 11 either.
	var pair: Array = _made([
		{"pattern": "mirror", "about": "x", "at": 6,
			"bricks": [{"part": "3001", "color": 4, "x": 0, "y": 0,
				"z": 0, "rot": 0}]},
	])
	_check("one brick reflected, %d back" % pair.size(), pair.size() == 1)
	_check("...and it lands by its far corner, x=%s"
		% (str(pair[0]["x"]) if pair.size() == 1 else "none"),
		pair.size() == 1 and is_equal_approx(float(pair[0]["x"]), 8.0))

	# A wedge plate has a hand. Reflecting one without swapping it gives
	# two left wings.
	var wing: Array = _made([
		{"pattern": "mirror", "about": "z", "at": 4,
			"bricks": [{"part": "41769b", "color": 4, "x": 0, "y": 0,
				"z": 0, "rot": 0}]},
	])
	_check("a wedge plate mirrors to its other hand, %s"
		% (str(wing[0]["part"]) if wing.size() == 1 else "none"),
		wing.size() == 1 and str(wing[0]["part"]) == "41770b")

	# And with nothing named, it reflects everything written so far,
	# which is how a half-built model becomes a whole one.
	var whole: Array = _made([{"pattern": "mirror", "about": "x", "at": 10}],
		[{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0, "rot": 0},
			{"part": "3001", "color": 4, "x": 4, "y": 0, "z": 0, "rot": 0}])
	_check("with nothing named it reflects what is already there, %d"
		% whole.size(), whole.size() == 2)

	print("")
	print("  fill")
	var slab: Array = _made([{"pattern": "fill", "shape": "rectangle",
		"at": {"x": 0, "y": 0, "z": 0}, "across": 8, "deep": 4, "color": 71}])
	_check("a rectangle is covered, %d plates" % slab.size(),
		not slab.is_empty())
	_check("...with the largest that fit, not thirty-two ones",
		slab.size() <= 4)
	_check("...and every stud of it", _covers(slab, 8, 4))

	var disc: Array = _made([{"pattern": "fill", "shape": "ellipse",
		"at": {"x": 0, "y": 0, "z": 0}, "across": 20, "deep": 16,
		"color": 71}])
	_check("an ellipse comes back, %d plates for 20 x 16" % disc.size(),
		disc.size() > 4 and disc.size() < 80)
	# The shape of it: an ellipse is narrower at its ends than a
	# rectangle, so the corners must be empty.
	var corners: bool = true
	for one: Variant in disc:
		var brick: Dictionary = one
		if float(brick["x"]) < 1.0 and float(brick["z"]) < 1.0:
			corners = false
	_check("...and it is an ellipse, not the box round it", corners)

	print("")
	print("  a solid, said in one object")
	# The shapes a model actually needs and could not say: a dome, a
	# tube, a hull. Each of these was three hundred plates written by
	# hand, and the hundredth plate of a dome is where a design stops
	# being able to check its own work.
	var dome: Array = _made([{"pattern": "fill", "shape": "ellipse",
		"at": {"x": 0, "y": 0, "z": 0}, "across": 16, "deep": 16,
		"layers": 8, "shrink": 2, "color": 71}])
	_check("a dome comes back, %d plates" % dome.size(), dome.size() > 20)
	var heights: Dictionary = {}
	var widest: Dictionary = {}   ## height -> studs across at that height
	for one: Variant in dome:
		var brick: Dictionary = one
		var y: float = float(brick["y"])
		heights[y] = true
		var x: float = float(brick["x"])
		widest[y] = maxf(widest.get(y, -999.0), x)
	_check("...eight layers of it, one plate apart, %d" % heights.size(),
		heights.size() == 8)
	# Narrower as it rises, which is the whole of what shrink means.
	_check("...and each layer narrower than the one below",
		float(widest.get(0.0, 0.0)) > float(widest.get(7.0, 99.0)))

	var tube: Array = _made([{"pattern": "fill", "shape": "ellipse",
		"at": {"x": 0, "y": 0, "z": 0}, "across": 12, "deep": 12,
		"wall": 1, "layers": 3, "color": 71}])
	var solid: Array = _made([{"pattern": "fill", "shape": "ellipse",
		"at": {"x": 0, "y": 0, "z": 0}, "across": 12, "deep": 12,
		"layers": 3, "color": 71}])
	_check("a wall leaves the middle out, %d plates against %d solid"
		% [tube.size(), solid.size()], not tube.is_empty())
	# Counted in studs rather than plates: a ring is more plates than
	# the disc it came from, because a 1-wide ring cannot be tiled in
	# 6x4s. Area is the thing that got smaller.
	_check("...and it is hollow, %d studs against %d"
		% [_area(tube), _area(solid)], _area(tube) < _area(solid) / 2)

	var hull: Array = _made([{"pattern": "fill", "shape": "rectangle",
		"at": {"x": 0, "y": 0, "z": 0}, "across": 6, "deep": 4,
		"layers": 4, "rise": 3, "color": 71}])
	var courses: Dictionary = {}
	for one: Variant in hull:
		courses[float((one as Dictionary)["y"])] = true
	_check("rise puts courses three plates apart, %s"
		% str(courses.keys()), courses.has(0.0) and courses.has(9.0)
		and not courses.has(1.0))

	# A taper that runs out before its layers do is a cone, not an error.
	var cone: Array = _made([{"pattern": "fill", "shape": "ellipse",
		"at": {"x": 0, "y": 0, "z": 0}, "across": 8, "deep": 8,
		"layers": 40, "shrink": 2, "color": 71}])
	_check("a taper that comes to a point stops there, %d plates"
		% cone.size(), not cone.is_empty() and cone.size() < 200)

	_a_wall_is_long_bricks()
	_a_wall_has_texture()
	_wedges_read_off_the_parts()
	_wedges_go_in_symmetrically()
	_holds_up()

	print("")
	print("  rock")
	var crag: Array = _made([{"pattern": "rock", "at": {"x": 0, "y": 0, "z": 0},
		"across": 16, "deep": 12, "height": 15, "seed": 1}])
	var faces: Dictionary = {}
	var greys: Dictionary = {}
	var high := Vector2.ZERO
	var counted: int = 0
	for one: Dictionary in crag:
		faces[str(one["part"])] = true
		greys[int(one["color"])] = true
		if float(one["y"]) >= 6.0:
			high += Vector2(float(one["x"]) + 0.5, float(one["z"]) + 0.5)
			counted += 1
	var drift: float = (high / maxf(counted, 1.0)).distance_to(Vector2(8, 6))
	_check("a crag comes back, %d parts" % crag.size(), crag.size() > 100)
	_check("...faced with slopes, not left as steps: %s" % ", ".join(faces.keys()),
		faces.has("3040b") and faces.has("54200"))
	_check("...in two greys", greys.has(72) and greys.has(71))
	_check("...leaning one way, not a cone: its upper half %.1f studs off the middle"
		% drift, drift > 1.0)
	var other: Array = _made([{"pattern": "rock", "at": {"x": 0, "y": 0, "z": 0},
		"across": 16, "deep": 12, "height": 15, "seed": 2}])
	_check("...and another seed is another rock", JSON.stringify(other) != JSON.stringify(crag))
	_check("a rock too small to be one is refused",
		_trouble([{"pattern": "rock", "across": 1, "deep": 1}]).contains("rock wants"))

	print("")
	print("  and nonsense is refused rather than built")
	_check("an odd shrink, which would lean the stack",
		_trouble([{"pattern": "fill", "shape": "ellipse", "across": 10,
			"deep": 10, "layers": 4, "shrink": 1}]).contains("even"))
	# Each layer is inside the cap and forty of them are not, which is
	# the one that got through: the first version only measured the
	# footprint, so a reasonable footprint stacked forty high was six
	# thousand plates and no complaint.
	_check("a fill too big to be a shape",
		_trouble([{"pattern": "fill", "shape": "rectangle", "across": 60,
			"deep": 60, "layers": 40}]).contains("mistake in the numbers"))
	_check("a pattern nobody has",
		_trouble([{"pattern": "spiral"}]).contains("no pattern called"))
	_check("a fill with no size",
		_trouble([{"pattern": "fill", "shape": "rectangle"}]).contains("across"))
	_check("a mirror with no line",
		_trouble([{"pattern": "mirror", "about": "x"}]).contains("at"))

	await _clustered()
	await _in_storeys()
	await _display_proportions()
	await _display_faults()
	await _cluster_opened()
	await _no_daylight()
	_round_bodies()
	_side_studs_cover_one()

	print("")
	if _failures == 0:
		print("a shape can be said instead of counted out")
	else:
		print("%d FAILURE(S)" % _failures)
	quit(1 if _failures else 0)


## Does a shape said this way actually stand up?
##
## Expanding to plates is half the job and the easy half. A dome whose
## layers do not reach the one below is a stack of floating rings, and
## the pattern would then be worse than counting it out by hand: wrong
## in a way the design cannot see, arriving as a refusal it cannot
## account for. So each of the five shapes the prompt offers is run
## through the same checker a submission goes through.
func _holds_up() -> void:
	print("")
	print("  and it stands up — the same checker a submission faces")
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	var assistant := Assistant.new()
	assistant.library = _library
	assistant.world = world
	assistant.builder = builder
	get_root().add_child(assistant)

	for one: Array in [
		["a dome", {"pattern": "fill", "shape": "ellipse",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 16, "deep": 16,
			"layers": 8, "shrink": 2, "color": 71}],
		["a cone", {"pattern": "fill", "shape": "ellipse",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 20, "deep": 20,
			"layers": 10, "shrink": 4, "color": 71}],
		["a round tower", {"pattern": "fill", "shape": "ellipse",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 12, "deep": 12,
			"wall": 1, "layers": 12, "rise": 3, "color": 71}],
		["a hull", {"pattern": "fill", "shape": "rectangle",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 10, "deep": 6,
			"layers": 6, "rise": 3, "color": 71}],
		# Two layers of plates laid the same way were columns of two, each
		# joined only to the one over it: the held-out owl's base was eleven
		# pieces side by side. Now one.
		["a display base two plates thick", {"pattern": "fill", "shape": "rectangle",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 20, "deep": 16,
			"layers": 2, "color": 0}],
		["a round base of two plates (its rim wedges lie wedge on wedge)", {"pattern": "fill", "shape": "ellipse",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 14, "deep": 14,
			"layers": 2, "color": 0}],
		["a bowl", {"pattern": "fill", "shape": "ellipse",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 8, "deep": 8,
			"wall": 2, "layers": 6, "shrink": -2, "color": 71}],
		# Laid in short bricks, which only hold as one thing if the bond
		# carries every course across the joints of the one below.
		["a curtain wall", {"pattern": "fill", "shape": "rectangle",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 40, "deep": 24,
			"wall": 1, "layers": 12, "rise": 3, "color": 71}],
		["a wall two studs thick", {"pattern": "fill", "shape": "rectangle",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 30, "deep": 18,
			"wall": 2, "layers": 8, "rise": 3, "color": 71}],
		["a weathered wall", {"pattern": "fill", "shape": "rectangle",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 40, "deep": 24,
			"wall": 1, "layers": 12, "rise": 3, "color": 71,
			"mix_color": 72, "masonry": 0.5}],
		["a stone wall, partly on its side", {"pattern": "fill", "shape": "rectangle",
			"at": {"x": 0, "y": 0, "z": 0}, "across": 24, "deep": 16,
			"wall": 1, "layers": 8, "rise": 3, "color": 71,
			"mix_color": 72, "masonry": 0.4, "sideways": 0.3}],
		["an octagonal shaft", {"pattern": "prism", "at": {"x": 10, "y": 0, "z": 10},
			"sides": 8, "radius": 7, "courses": 10, "color": 0, "mix_color": 72}],
		["an octagonal shaft in worked stone, partly on its side", {"pattern": "prism",
			"at": {"x": 10, "y": 0, "z": 10}, "sides": 8, "radius": 8, "courses": 10,
			"color": 0, "mix_color": 72, "masonry": 0.3, "sideways": 0.25}],
		["an octagonal tower open at the back", {"pattern": "prism",
			"at": {"x": 10, "y": 0, "z": 10}, "sides": 8, "radius": 8, "courses": 6,
			"color": 0, "open": 3}],
		["a hexagonal tower one stud thick, in masonry", {"pattern": "prism",
			"at": {"x": 10, "y": 0, "z": 10}, "sides": 6, "radius": 6, "courses": 8,
			"thickness": 1, "color": 71, "masonry": 0.5}],
		# Faces 1 and 2 both turned off the grid met a tenth of a stud apart at
		# radius 8 and ran into each other; laid at 8.5.
		["a twelve-sided turret of radius 8", {"pattern": "prism",
			"at": {"x": 12, "y": 0, "z": 12}, "sides": 12, "radius": 8, "courses": 4,
			"color": 15}],
		# Piers of radius 4.5 (the least an octagon allows) had faces a
		# twenty-eighth of a stud apart, and their horns ran into themselves.
		["a small core with small piers rising into horns", {"pattern": "prism",
			"at": {"x": 24, "y": 0, "z": 24}, "sides": 8, "radius": 7, "courses": 10,
			"color": 0, "open": 3, "piers": {"count": 4, "radius": 4.5, "courses": 18}}],
		["a crag", {"pattern": "rock", "at": {"x": 0, "y": 0, "z": 0},
			"across": 16, "deep": 12, "height": 15, "seed": 1}],
		["another crag", {"pattern": "rock", "at": {"x": 0, "y": 0, "z": 0},
			"across": 24, "deep": 20, "height": 21, "seed": 7}],
		["a boulder", {"pattern": "rock", "at": {"x": 0, "y": 0, "z": 0},
			"across": 5, "deep": 4, "height": 6, "seed": 3}],
		["a face built sideways, looking +z", {"pattern": "studs_out",
			"at": {"x": 0, "y": 0, "z": 0}, "length": 8, "courses": 4,
			"facing": "+z", "color": 0, "face_color": 72, "mix_color": 71}],
		["...looking -z", {"pattern": "studs_out", "at": {"x": 0, "y": 0, "z": 0},
			"length": 6, "courses": 3, "facing": "-z", "color": 0}],
		["...looking +x", {"pattern": "studs_out", "at": {"x": 0, "y": 0, "z": 0},
			"length": 6, "courses": 3, "facing": "+x", "color": 0}],
		["...looking -x", {"pattern": "studs_out", "at": {"x": 0, "y": 0, "z": 0},
			"length": 6, "courses": 3, "facing": "-x", "color": 0}],
	]:
		var model: Assistant.Model = assistant._read_model(
			{"patterns": [one[1]]})
		var verdict: Dictionary = assistant._check(model)
		if bool(verdict["ok"]) and str(one[0]).ends_with("plates thick"):
			_check("%s holds together, %d parts, %d piece%s"
				% [one[0], model.placements.size(), int(verdict["pieces"]),
				"" if int(verdict["pieces"]) == 1 else "s"], int(verdict["pieces"]) == 1)
		elif bool(verdict["ok"]):
			_check("%s holds together, %d parts"
				% [one[0], model.placements.size()], true)
		else:
			_check("%s — %s" % [one[0], str(verdict["summary"])], false)
		if (one[1] as Dictionary).has("sideways") and str((one[1] as Dictionary)["pattern"]) == "prism":
			var turned_out: int = 0
			var dressed: int = 0
			var stone: int = 0
			for placement: Assistant.Placement in model.placements:
				if placement.part == "87087":
					turned_out += 1
				elif placement.face != "up":
					dressed += 1
				elif placement.part in ["98283", "15533"]:
					stone += 1
			_check("...with %d bricks turned out and %d dressed, and %d masonry"
				% [turned_out, dressed, stone], turned_out > 10 and dressed == turned_out and stone > 5)
		elif (one[1] as Dictionary).has("sideways"):
			var turned: int = 0
			var dressed: int = 0
			for placement: Assistant.Placement in model.placements:
				if placement.part == "87087":
					turned += 1
				elif placement.face != "up":
					dressed += 1
			_check("...with %d bricks turned out and %d parts dressed on their sides"
				% [turned, dressed], turned > 10 and dressed == turned)
		if str((one[1] as Dictionary)["pattern"]) == "prism" and not (one[1] as Dictionary).has("piers"):
			var sides: int = int((one[1] as Dictionary)["sides"])
			var turned: Dictionary = {}
			for placement: Assistant.Placement in model.placements:
				var section: Assistant.Section = model.section_for(placement)
				# The faces' own: a post at a corner two turned faces meet is
				# turned to the half-way angle in a section of its own.
				if section != null and placement.section.contains(" face "):
					turned[snappedf(section.degrees, 0.1)] = true
			var left: int = int((one[1] as Dictionary).get("open", 0))
			_check("...its %d faces each turned to their own angle, %d angles%s"
				% [sides - left, turned.size(), " (%d left open)" % left if left else ""],
				turned.size() == sides - left)
		if str((one[1] as Dictionary)["pattern"]) == "studs_out":
			var sideways: int = 0
			var face: String = str((one[1] as Dictionary)["facing"])
			for placement: Assistant.Placement in model.placements:
				if placement.face == face:
					sideways += 1
			var studs: int = int((one[1] as Dictionary)["length"]) \
				* int((one[1] as Dictionary)["courses"])
			_check("...with a part on its side on every one of its %d side studs, %d"
				% [studs, sideways], sideways == studs)

	# A band of one kind of detail: rivets down a hull plate, portholes,
	# lights, a smooth panel. Each stud carries the kind asked, and it holds.
	for dress: Array in [["rivets", "6141"], ["lights", "98138"], ["tiles", "3070b"]]:
		var band: Assistant.Model = assistant._read_model({"patterns": [
			{"pattern": "studs_out", "at": {"x": 0, "y": 0, "z": 0}, "length": 6,
				"courses": 2, "facing": "+z", "color": 0, "dress": dress[0],
				"face_color": 46 if dress[0] == "lights" else 0}]})
		var carried: Dictionary = {}
		for placement: Assistant.Placement in band.placements:
			if placement.face == "+z":
				carried[placement.part] = int(carried.get(placement.part, 0)) + 1
		var held: Dictionary = assistant._check(band)
		_check("a band of %s: every side stud carries %s, %s"
			% [dress[0], dress[1], str(carried)],
			carried.keys() == [dress[1]] and int(carried[dress[1]]) == 12
				and bool(held["ok"]))

	# Dressing gives way: a face of tiles on side studs, and a wall of
	# 1 x 1s standing where the tiles go — the prism core against its
	# piers that a run stripped of all its dressing to get past. Both
	# orders, because the check meets whichever comes first first.
	var face: Dictionary = {"pattern": "studs_out", "at": {"x": 0, "y": 0, "z": 0},
		"length": 6, "courses": 3, "facing": "+z", "color": 0}
	var wall: Array = []
	for x: int in 6:
		for course: int in 3:
			wall.append({"part": "3005", "color": 71, "x": x, "y": course * 3,
				"z": 1, "rot": 0})
	for wall_first: bool in [false, true]:
		var both: Assistant.Model = assistant._read_model(
			{"patterns": [face], "bricks": wall})
		var dressing: Array[Assistant.Placement] = []
		var solid: Array[Assistant.Placement] = []
		var walls: Array[Assistant.Placement] = []
		for placement: Assistant.Placement in both.placements:
			if placement.dressing:
				dressing.append(placement)
			elif placement.part == "3005":
				walls.append(placement)
			else:
				solid.append(placement)
		both.placements = (walls + solid + dressing) if wall_first \
			else (solid + dressing + walls)
		var tiles: int = dressing.size()
		var verdict: Dictionary = assistant._check(both)
		var left: int = 0
		for placement: Assistant.Placement in both.placements:
			if placement.dressing:
				left += 1
		# And with the tiles gone, the face's side studs stand against the
		# wall's bricks, which by their real shapes (ExactCheck) is the studs
		# pushed into them: the fault BrickBench refused 12 pairs for. Said as
		# that, so the wall moves a stud out or the face turns in.
		_check("a wall where a face's %d tiles go, %s: %s, %d tiles left, and the side studs named"
			% [tiles, "built first" if wall_first else "built after",
				str(verdict["summary"]), left],
			tiles > 0 and left < tiles and not bool(verdict["ok"])
				and str(verdict["feedback"]).contains("side stud"))
		_check("...and it says what was left out",
			str(verdict["feedback"]).contains("left out"))


## Four faceted piers clustered round an eight-sided core, in one call: the
## guidance's own line for a tower like Orthanc.
##
## The fourteenth Orthanc built its piers square by hand, and nothing in it
## was at an angle (0%, against a real-set median of 27%); the fifth built
## them octagonal from 150 sections it worked out itself and spent the run on
## it. What a design needs to trust the one call with is what is checked
## here: it passes the check as laid — nothing given way, nothing floating —
## stands as one piece, turns its faces to more angles than a square has, is
## open at the back onto the inside, and add_rooms finds that inside and
## furnishes it, every floor shown from behind.
func _clustered() -> void:
	print("")
	print("  four piers clustered round an eight-sided core")
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	var assistant := Assistant.new()
	assistant.library = _library
	assistant.world = world
	assistant.builder = builder
	get_root().add_child(assistant)
	await process_frame
	var tower := {"pattern": "prism", "at": {"x": 24, "y": 0, "z": 24}, "sides": 8,
		"radius": 9, "courses": 30, "color": 0, "mix_color": 72, "open": 3,
		"piers": {"count": 4, "courses": 38}, "windows": true}
	var model: Assistant.Model = assistant._read_model({"name": "Orthanc",
		"patterns": [tower]})
	_check("it is laid without trouble: %s" % str(assistant._pattern_trouble),
		assistant._pattern_trouble.is_empty() and model.placements.size() > 1000)
	var verdict: Dictionary = assistant._check(model)
	_check("it passes the check, %s" % verdict["summary"], bool(verdict["ok"]))
	_check("...as laid: no dressing had to give way",
		not str(verdict["feedback"]).contains("left out"))
	_check("...and it stands in one piece, %d" % int(verdict["pieces"]),
		int(verdict["pieces"]) == 1)
	# Narrow lit windows up the faces, two courses tall: the sixteenth
	# Orthanc had none, and its faces dressed black on black would read as
	# one black mass without them.
	var lights := func(placements: Array) -> Dictionary:
		var at: Dictionary = {}
		for placement: Assistant.Placement in placements:
			if placement.part == "3005" and placement.color == Assistant.WINDOW_COLOUR:
				at["%s %s %s %s" % [placement.section, placement.x, placement.y,
					placement.z]] = true
		return at
	var windows: Dictionary = lights.call(model.placements)
	var paired: int = 0
	for key: Variant in windows:
		var bits: PackedStringArray = str(key).rsplit(" ", true, 3)
		var above: String = "%s %s %s %s" % [bits[0], bits[1], float(bits[2]) + 3.0, bits[3]]
		var below: String = "%s %s %s %s" % [bits[0], bits[1], float(bits[2]) - 3.0, bits[3]]
		if windows.has(above) or windows.has(below):
			paired += 1
	# Asked for, a few dark slits, each two courses tall. They were lit
	# yellow every eight courses up every face by default, and the homepage
	# Orthanc read as an office block: 228 of them in rows.
	_check("asked for, its faces have a few narrow dark windows, %d studs, each two courses tall (%d)"
		% [windows.size(), paired], windows.size() >= 6 and windows.size() <= 40
			and paired == windows.size())
	_check("...in Trans-Brown, a dark slit, not lit yellow",
		Assistant.WINDOW_COLOUR == 40)
	_check("...and the check does not call them an office block",
		not str(verdict["feedback"]).contains("office block"))
	var dark: Dictionary = tower.duplicate(true)
	dark.erase("windows")
	_check("...and none unless asked",
		lights.call(assistant._read_model({"patterns": [dark]}).placements).is_empty())
	# A great door at the foot of the core's front, at the top of whatever
	# stair a design builds: the seventeenth Orthanc's stair led to a blank
	# wall. An arch in the front face's outside row, the door set back a stud
	# behind it, two studs wide.
	var doors := func(placements: Array) -> Array:
		var arch: Array = []
		var panels: int = 0
		for placement: Assistant.Placement in placements:
			if placement.part == Assistant.DOOR_ARCH:
				arch.append(placement)
			elif placement.part == Assistant.DOOR_PANEL and placement.color == Assistant.DOOR_COLOUR:
				panels += 1
		return [arch, panels]
	var door_found: Array = doors.call(model.placements)
	var arch_at: String = "none"
	if (door_found[0] as Array).size() == 1:
		var arch: Assistant.Placement = door_found[0][0]
		arch_at = "%s at x %s, y %s" % [arch.section, arch.x, arch.y]
	_check("a door at the foot of the core's front: an arch (%s) over %d courses of door"
		% [arch_at, door_found[1]], (door_found[0] as Array).size() == 1
			and (door_found[0][0] as Assistant.Placement).section.ends_with(" face 0")
			and is_equal_approx((door_found[0][0] as Assistant.Placement).y, 3.0 * Assistant.DOOR_BELOW)
			and int(door_found[1]) == Assistant.DOOR_BELOW + Assistant.DOOR_ARCH_COURSES)
	var shut: Dictionary = tower.duplicate(true)
	shut["door"] = false
	_check("...and none with \"door\": false",
		(doors.call(assistant._read_model({"patterns": [shut]}).placements)[0] as Array).is_empty())
	# The seventeenth Orthanc's own cluster, its piers pulled in to 10: they
	# leave two studs of the core's front in view, and the door is in them.
	var seventeen := {"pattern": "prism", "at": {"x": 28, "y": 0, "z": 28}, "sides": 10,
		"radius": 9, "courses": 20, "color": 0, "mix_color": 72, "mix": 0.12, "open": 3,
		"sideways": 0.25, "piers": {"count": 4, "sides": 8, "radius": 6, "out": 10,
			"courses": 24, "turn": 45}}
	var its: Assistant.Model = assistant._read_model({"patterns": [seventeen]})
	var its_door: Array = doors.call(its.placements)
	var its_check: Dictionary = assistant._check(its)
	_check("...and on the seventeenth Orthanc's cluster, in the two studs its piers leave in view, %s"
		% its_check["summary"], (its_door[0] as Array).size() == 1
			and is_equal_approx((its_door[0][0] as Assistant.Placement).x, -2.0)
			and bool(its_check["ok"]))
	# Each foot of the arch carries two studs' worth of the wall over it. On a
	# jamb one stud wide it stood on two 1 x 1s, a column on one stud untied to
	# the inside row: the Wizard's Tower's eight weak joints, 83-85 g on studs
	# that hold 80. The brick under each foot is two studs or more, across both
	# rows where the jamb is one stud.
	var long_of := func(part: String) -> int:
		for plain: String in Patterns.MASONRY:
			if Patterns.MASONRY[plain] == part:
				return int(Patterns.ONE_WIDE[plain])
		return int(Patterns.ONE_WIDE.get(part, 0))
	var feet := func(placements: Array, arch: Assistant.Placement) -> Array:
		var said := PackedStringArray()
		var tied: bool = true
		for foot: float in [arch.x, arch.x + 3.0]:
			var under: Assistant.Placement = null
			for placement: Assistant.Placement in placements:
				if placement.section != arch.section \
						or absf(placement.y - (arch.y - 3.0)) > 0.01:
					continue
				var long: int = long_of.call(placement.part)
				if placement.rot % 2 == 0 and absf(placement.z - arch.z) < 0.01 \
						and foot > placement.x - 0.01 and foot < placement.x + long - 0.01:
					under = placement
				elif placement.rot % 2 == 1 and absf(placement.x - foot) < 0.01 \
						and arch.z > placement.z - 0.01 and arch.z < placement.z + long - 0.01:
					under = placement
			if under == null:
				said.append("nothing")
				tied = false
				continue
			said.append("%s%s" % [under.part, " across both rows" if under.rot % 2 == 1 else ""])
			tied = tied and int(long_of.call(under.part)) >= 2
		return [", ".join(said), tied]
	for laid: Array in [[model, door_found, "the guidance's"], [its, its_door, "the seventeenth's"]]:
		if (laid[1][0] as Array).size() != 1:
			continue
		var stood: Array = feet.call((laid[0] as Assistant.Model).placements, laid[1][0][0])
		_check("...%s arch's feet each on two studs or more, across both rows where its "
			% laid[2] + "jamb is one stud: %s" % stood[0], bool(stood[1]))
	# The summit is whole where a figure stands. Only its largest piece is
	# kept, and the eighteenth Orthanc's ten-sided cluster lost a 6 x 6 block
	# from its middle: six-long strips both ways over a block six by six, tied
	# to nothing round it. Its run found "nothing to stand on" for Gandalf and
	# laid a plate over the hole by hand. 468 of 544 studs before.
	var middle := Vector2(24, 24)
	var outline: Array = [Assistant._outline(middle, 10, 9.0, 0.0)]
	for k: int in 4:
		var angle: float = 45.0 + 90.0 * k
		outline.append(Assistant._outline(middle + Assistant._towards(angle) * 11.0, 10, 6.0, angle))
	var studs: Dictionary = Assistant._studs_within(outline, Vector2i(0, 0), Vector2i(48, 48))
	var on_top: Dictionary = {}
	for plate: Dictionary in Assistant._summit(studs, 171.0, 0):
		if not is_equal_approx(float(plate["y"]), 171.0):
			for cell: Vector2i in Assistant._plate_studs(plate):
				on_top[cell] = true
	_check("the eighteenth Orthanc's summit is whole: %d of its %d studs, the middle %s"
		% [on_top.size(), studs.size(), "covered" if on_top.has(Vector2i(23, 23)) else "open"],
		on_top.has(Vector2i(23, 23)) and on_top.size() >= studs.size() * 0.97)
	# A black face takes a second tone and grille bricks among its masonry,
	# unless told otherwise: LEGO's 10237 is 66% black and 13% dark bluish
	# grey, with 86 grille bricks. The grey in bands, a course of it every
	# eight, where 10237 has its ledges: scattered through the bricks, the
	# next Orthanc's grey read as noise.
	var bare: Dictionary = dark.duplicate(true)
	bare.erase("mix_color")
	var toned: Assistant.Model = assistant._read_model({"patterns": [bare]})
	var greys: int = 0
	var grilles: int = 0
	var off_band: int = 0
	var band_black: int = 0
	for placement: Assistant.Placement in toned.placements:
		var course: int = int(round(placement.y / 3.0))
		var on_band: bool = course % Assistant.BAND_EVERY == Assistant.BAND_EVERY - 1
		if placement.color == 72:
			greys += 1
			if not on_band:
				off_band += 1
		elif on_band and placement.color == 0 and placement.section.contains("face") \
				and placement.part != "87087" and is_equal_approx(placement.y, course * 3.0):
			band_black += 1
		if placement.part == "2877":
			grilles += 1
	# As densely as 10237 has them, 86 in 2,359 parts: the Orthanc built
	# after the bands had 12 in 7,222, its long bricks out of the grille's
	# reach.
	_check("a black prism takes dark bluish grey in bands and grille bricks near 10237's 3.6%%: %d grey, %d grille in %d parts (%.1f%%)"
		% [greys, grilles, toned.placements.size(), 100.0 * grilles / toned.placements.size()],
		greys > 50 and grilles * 100 >= toned.placements.size() * 2 and grilles * 100 <= toned.placements.size() * 8)
	_check("...the grey in its band courses only, none sprinkled (%d off them, %d black in them)"
		% [off_band, band_black], off_band == 0 and band_black * 4 < greys)
	var headings: Dictionary = {}
	var turned: Dictionary = {}
	var piers: Dictionary = {}
	var looking_back: int = 0
	for placement: Assistant.Placement in model.placements:
		var section: Assistant.Section = model.section_for(placement)
		if section == null:
			continue
		var heading: float = snappedf(fposmod(section.degrees, 360.0), 0.1)
		headings[heading] = true
		if not is_zero_approx(fposmod(heading, 90.0)):
			turned[heading] = true
		if section.name.contains(" pier ") and section.name.contains(" face "):
			piers[section.name.get_slice(" face ", 0)] = true
		elif is_equal_approx(heading, 180.0):
			looking_back += 1
	_check("its faces look %d ways, %d of them at an angle to the grid"
		% [headings.size(), turned.size()], turned.size() >= 4)
	_check("...in the core and %d piers" % piers.size(), piers.size() == 4)
	_check("open at the back: no face of the core looks -z (%d bricks do)"
		% looking_back, looking_back == 0)
	var parts: Array = []
	for placement: Assistant.Placement in model.placements:
		var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
		if mesh != null:
			parts.append([placement.part, placement.color, assistant._transform(
				placement, mesh, model.section_for(placement)), mesh.bounds])
	var style: Dictionary = Style.measure(parts)
	_check("%d%% of it at an angle (real fantasy sets: 27%%), %d%% on its side"
		% [int(round(float(style["angled"]) * 100)), int(round(float(style["snot"]) * 100))],
		float(style["angled"]) >= 0.27)

	# The horns are blades, as LEGO's 10237 builds them: each a fin of plates
	# on their side in a section of its own over its pier, pressed onto bricks
	# with side studs on the summit, its edges cut by wedge plates, rising in
	# one sweep out and back in to a point. The generated horns before were
	# square spires stepping in to a cone and a bar, and from the corner read
	# as four turrets with roofs.
	_check_blades(assistant, model, "the default horns")

	# Asked for, the spire that came before: each pier rising past the summit,
	# capped square, and a crown stepping in to a point.
	var spired: Dictionary = tower.duplicate(true)
	spired["piers"]["horns"] = "spire"
	var spire: Assistant.Model = assistant._read_model({"name": "Orthanc", "patterns": [spired]})
	var spire_check: Dictionary = assistant._check(spire)
	_check("asked for spires, it passes the check in one piece: %s, %d"
		% [spire_check["summary"], int(spire_check["pieces"])],
		bool(spire_check["ok"]) and int(spire_check["pieces"]) == 1)
	# The horns end square: a cap of plates on the grid over each, and on the
	# cap's studs a crown of square bricks. The fifteenth Orthanc took its
	# horns down because their tops were turned to 45 degrees and nothing
	# square sat on them; the whole passed the check above, so a square part
	# sits on every horn.
	var crown: float = 3.0 * 38 + Assistant.SUMMIT
	var capping: int = 0
	var on_caps: int = 0
	var turned_caps: int = 0
	var tips: Array = []
	var steep: int = 0
	for placement: Assistant.Placement in spire.placements:
		var at_cap: bool = is_equal_approx(placement.y, crown) \
			or is_equal_approx(placement.y, crown + 1.0)
		if at_cap and not placement.section.is_empty():
			turned_caps += 1
		if not placement.section.is_empty():
			continue
		if at_cap:
			capping += 1
		if is_equal_approx(placement.y, crown + Assistant.SUMMIT) and placement.part != "54200" \
				and placement.part != Assistant.HORN_SLOPE:
			on_caps += 1
		if placement.part == "30374":
			tips.append(placement)
		if placement.part == Assistant.HORN_SLOPE:
			steep += 1
	_check("each horn is capped square at y %s: %d plates, none turned (%d are)"
		% [crown, capping, turned_caps], capping >= 4 * 8 and turned_caps == 0)
	# And rises from its cap to a point at its outer edge: the seventeenth
	# Orthanc's horns were flat caps with a point stood in the middle, four
	# turrets with roofs from the front. Each crown steps in two studs every
	# two courses towards the cap's outermost 2 x 2, its ledges faced with 65
	# degree slopes looking in, and the bar at its tip is further from the
	# tower's middle than the horn's own middle is.
	var out: float = 9.0 + 6.0 - 2.0
	var outer: int = 0
	var tallest: float = 0.0
	for tip: Assistant.Placement in tips:
		tallest = maxf(tallest, tip.y)
		if Vector2(tip.x + 0.2 - 24.0, tip.z + 0.2 - 24.0).length() > out + 2.0:
			outer += 1
	_check("...and rises from its cap to a point at its outer edge: %d bricks on the caps, "
		% on_caps + "%d 65 degree slopes looking in, %d of 4 tips out past the horn's middle, "
		% [steep, outer] + "the highest %s plates over the cap" % (tallest - crown),
		on_caps >= 4 * 6 and steep >= 4 * 8 and tips.size() == 4 and outer == 4
			and tallest - crown >= 3.0 * Assistant.HORN_RING * 3)
	# Flat: a turret's square cap and nothing on it; anything else is said.
	var capped: Dictionary = tower.duplicate(true)
	capped["piers"]["horns"] = "flat"
	var flat: Assistant.Model = assistant._read_model({"patterns": [capped]})
	var points: int = 0
	var blade_parts: int = 0
	for placement: Assistant.Placement in flat.placements:
		if placement.part == "30374" or placement.part == Assistant.HORN_SLOPE:
			points += 1
		if placement.section.contains(" horn "):
			blade_parts += 1
	_check("flat horns are capped and carry nothing: %d points, %d blade parts, %s"
		% [points, blade_parts, assistant._check(flat)["summary"]],
		points == 0 and blade_parts == 0 and bool(assistant._check(flat)["ok"]))
	var odd: Dictionary = tower.duplicate(true)
	odd["piers"]["horns"] = "antlers"
	_check("horns of a kind there is not are refused, naming the kinds: %s"
		% _assistant_trouble(assistant, odd),
		_assistant_trouble(assistant, odd).contains("blade, spire, flat"))

	assistant._brief = "The Tower of Orthanc"
	assistant._apply(model)
	await process_frame
	var said: Variant = await assistant.use_tool("add_rooms", {
		"prism": {"at": tower["at"], "sides": 8, "radius": 9},
		"floors": [{"room": "dungeon"}, {"room": "forge", "stair": true},
			{"room": "library"}, {"room": "study"}, {"room": "palantir room"}],
		"seed": 3})
	var text: String = ""
	if said is String:
		text = said
	else:
		for block: Variant in said:
			if block is Dictionary and str((block as Dictionary).get("type", "")) == "text":
				text += str(block["text"])
	_check("add_rooms finds the inside and furnishes it: %s" % text.get_slice("\n", 0),
		text.begins_with("Laid 5 floors") and text.contains("open to the back"))
	var highest: int = -1
	for one: Variant in assistant._last_rooms.get("floors", []):
		highest = maxi(highest, int((one as Dictionary)["y"]))
	_check("...every floor under the summit at 90, none on it: the top at %d" % highest,
		highest >= 0 and highest + Rooms.LOWEST <= 90)
	_check("...with nothing the check had to take out (%d)"
		% int(assistant._last_rooms.get("dropped", -1)),
		int(assistant._last_rooms.get("dropped", -1)) == 0)
	var whole: Dictionary = assistant._check(assistant._model_from_world(), true)
	_check("and the whole of it passes the check: %s" % whole["summary"],
		bool(whole["ok"]))

	# The finishing pass reaches the faces in their sections, two-wide bricks
	# and all. The fifteenth Orthanc called it over its shaft and was told
	# "Restyled 4 bricks": every face was in a section.
	var counts := func() -> Dictionary:
		var found := {"turned": 0, "stone": 0, "grille": 0, "two": 0, "inward": 0, "grey": 0,
			"black": 0}
		for placement: Assistant.Placement in assistant._model_from_world().placements:
			# The faces, not the horns: a blade is built on its side whole.
			if placement.section.is_empty() or placement.section.contains(" horn "):
				continue
			if placement.face != "up" and placement.part != "87087":
				found["grey" if placement.color == 72 else "black"] += 1
			if placement.part == "87087":
				found["turned"] += 1
			elif placement.part in ["98283", "15533"]:
				found["stone"] += 1
			elif placement.part == "2877":
				found["grille"] += 1
			elif Assistant.TWO_WIDE.has(placement.part):
				found["two"] += 1
			elif placement.face != "up" and placement.face != "+z":
				found["inward"] += 1
		return found
	var before: Dictionary = counts.call()
	# Asked for grey, as the sixteenth Orthanc asked: its 149 round tiles all
	# came out grey on black and read as polka dots. The wall's own colour,
	# with the grey an accent.
	var restyled: String = _text(await assistant.use_tool("restyle_model",
		{"sideways": 0.25, "masonry": 0.3, "face_color": 72}))
	var after: Dictionary = counts.call()
	var grey: int = int(after["grey"]) - int(before["grey"])
	var black: int = int(after["black"]) - int(before["black"])
	# The grey goes on every fifth new rib and on bands, never on the faces'
	# dressing at large: the tower's own ribs stand already, so it adds none.
	_check("dressing asked in grey on a black tower adds no grey to its faces: %d black, %d grey"
		% [black, grey], grey <= 0)
	# On a black wall, panels of grille between its ribs, the faces in their
	# sections: the old pass turned out only the bricks that started on a
	# column, each carrying a tile, broken columns over plain black.
	_check("restyle_model lays the faces in their sections in panels of grille: %s, %d grille "
		% [restyled.get_slice("\n", 0), int(after["grille"]) - int(before["grille"])]
		+ "bricks more", restyled.begins_with("Restyled") and restyled.contains("in panels")
			and int(after["grille"]) > int(before["grille"]) + 300)
	_check("...two-wide bricks too, as two rows: %d in the faces, %d before"
		% [after["two"], before["two"]], int(after["two"]) < int(before["two"]))
	_check("...dressing only the faces' outsides, none looking into a shaft or a groove (%d do)"
		% int(after["inward"]), int(after["inward"]) == 0)
	_check("...and leaving the windows as they were, %d"
		% lights.call(assistant._model_from_world().placements).size(),
		lights.call(assistant._model_from_world().placements).size() == windows.size())
	whole = assistant._check(assistant._model_from_world(), true)
	_check("...and it still passes the check: %s" % whole["summary"], bool(whole["ok"]))
	_check("...and is not called speckle",
		not "\n".join(PackedStringArray(whole.get("advice", []))).contains("speckle"))

	# Piers asked too small for their sides keep their sides. The fifteenth
	# and sixteenth Orthancs both asked for piers of radius 4 at eight sides,
	# were refused with "make their radius larger or their sides fewer", and
	# took six, which meet an octagonal core corner first and leave the sky
	# beside every cleft. The sixteenth's own first call:
	var small := {"pattern": "prism", "at": {"x": 22, "y": 0, "z": 22}, "sides": 8,
		"radius": 6, "courses": 12, "open": 2, "color": 0,
		"piers": {"count": 4, "out": 7, "radius": 4, "sides": 8, "courses": 15}}
	var kept: Assistant.Model = assistant._read_model({"patterns": [small]})
	var most: int = -1
	for name: Variant in kept.sections:
		if str(name).contains(" pier ") and str(name).contains(" face "):
			most = maxi(most, int(str(name).get_slice(" face ", 1)))
	var laid_small: Dictionary = assistant._check(kept)
	_check("piers of radius 4 at eight sides are laid, not refused: %s, %s"
		% [str(assistant._pattern_trouble), laid_small["summary"]],
		assistant._pattern_trouble.is_empty() and bool(laid_small["ok"]))
	_check("...with eight sides each (faces numbered to %d)" % most, most == 7)
	_check("...and the check says at what radius: %s" % str(laid_small.get("advice", [])).substr(0, 160),
		str(laid_small.get("advice", [])).contains("laid at radius 4.5"))
	# A core too small says the radius that would do, not fewer sides.
	assistant._read_model({"patterns": [{"pattern": "prism", "sides": 8, "radius": 4,
		"courses": 4}]})
	_check("a core too small is told the radius that would do: %s"
		% str(assistant._pattern_trouble),
		str(assistant._pattern_trouble).contains("radius of 4.5")
			and not str(assistant._pattern_trouble).contains("fewer"))

	# What does not make a cluster is said, not built.
	var apart: Dictionary = tower.duplicate(true)
	apart["piers"] = {"count": 4, "out": 20}
	assistant._read_model({"patterns": [apart]})
	var trouble: Array = assistant._pattern_trouble
	_check("piers set clear of the core are refused: %s" % str(trouble),
		str(trouble).contains("would not meet"))
	assistant.queue_free()
	builder.queue_free()
	world.queue_free()


## A prism in storeys steps in as it rises, each storey on a ledge of the
## second tone. The owner's verdict on the homepage's Orthanc was a straight
## shaft with its top stuck on; LEGO's 10237 steps in at every storey on a
## ledge of grey, and every Orthanc built here rose the same width throughout.
func _in_storeys() -> void:
	print("")
	print("  a prism in storeys")
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	var assistant := Assistant.new()
	assistant.library = _library
	assistant.world = world
	assistant.builder = builder
	get_root().add_child(assistant)
	await process_frame
	assistant._brief = "a tall stone tower"
	var shaft := {"pattern": "prism", "at": {"x": 16, "y": 0, "z": 16}, "sides": 8,
		"radius": 7, "courses": 45, "color": 0}
	var plain: Dictionary = assistant._check(assistant._read_model({"patterns": [shaft]}), true)
	_check("a plain shaft is told it is one",
		"\n".join(plain.get("advice", [])).contains("straight shaft"))
	var stepped: Dictionary = shaft.duplicate(true)
	stepped["storeys"] = {"count": 3, "in": 1}
	var model: Assistant.Model = assistant._read_model({"patterns": [stepped]})
	var verdict: Dictionary = assistant._check(model, true)
	var advice: String = "\n".join(verdict.get("advice", []))
	_check("in three storeys it is laid without trouble and passes the check, in one piece: %s, %d"
		% [verdict["summary"], int(verdict["pieces"])], assistant._pattern_trouble.is_empty()
			and bool(verdict["ok"]) and int(verdict["pieces"]) == 1)
	_check("...and is not called a shaft", not advice.contains("straight shaft"))
	_check("...and the reply says the top storey's radius, for add_rooms",
		advice.contains("the top one is radius 5"))
	# Storeys of 15 courses: ledges at 45 and 92, two plates each, and the
	# faces black between them.
	var ledges: Dictionary = {}
	var grey_faces: int = 0
	var radii: Dictionary = {}
	for placement: Assistant.Placement in model.placements:
		if placement.color == 72:
			if placement.section.is_empty():
				ledges[int(placement.y)] = true
			else:
				grey_faces += 1
		var section: Assistant.Section = model.section_for(placement)
		if section != null and placement.part != "87087":
			# In a face's own frame z is out from the middle.
			var storey: int = int(section.name.get_slice(" ", 3))
			radii[storey] = maxf(float(radii.get(storey, 0.0)), placement.z + 1.0)
	var heights: Array = ledges.keys()
	heights.sort()
	_check("...on a ledge of dark bluish grey round the top of each storey but the last: %s"
		% str(heights), heights == [45, 46, 92, 93])
	_check("...its faces black between them, %d grey" % grey_faces, grey_faces == 0)
	_check("...each storey a stud in from the one below: outsides at %s" % str(radii),
		radii.size() == 3 and float(radii[0]) - float(radii[1]) >= 0.9
			and float(radii[1]) - float(radii[2]) >= 0.9)
	_check("too many storeys for the radius is refused, saying what would do",
		_assistant_trouble(assistant, {"pattern": "prism", "at": {"x": 16, "y": 0, "z": 16},
			"sides": 8, "radius": 7, "courses": 45, "storeys": {"count": 5}}).contains("radius of"))

	# The guidance's cluster, in storeys: horns on the top one only, rooms
	# in all of them from the top one's radius. Its ledges, crossing the
	# clefts on the diagonal, come in pieces; keeping only the largest left
	# a whole pier of the storey above standing on nothing.
	var tower := {"pattern": "prism", "at": {"x": 24, "y": 0, "z": 24}, "sides": 8,
		"radius": 10, "courses": 36, "color": 0, "open": 3,
		"piers": {"count": 4, "courses": 44}, "storeys": {"count": 3, "in": 2}}
	model = assistant._read_model({"name": "Orthanc", "patterns": [tower]})
	verdict = assistant._check(model)
	_check("a cluster in storeys passes the check, in one piece: %s, %d"
		% [verdict["summary"], int(verdict["pieces"])], assistant._pattern_trouble.is_empty()
			and bool(verdict["ok"]) and int(verdict["pieces"]) == 1)
	var blades: Dictionary = {}
	for placement: Assistant.Placement in model.placements:
		if placement.section.contains(" horn "):
			blades[placement.section.get_slice(" horn ", 0)] = true
	_check("...horns on the top storey only: %s" % str(blades.keys()),
		blades.keys() == ["prism 0 storey 2"])
	var doors: int = 0
	for placement: Assistant.Placement in model.placements:
		if placement.part == Assistant.DOOR_ARCH:
			doors += 1
	_check("...and one door, at the foot of the lowest: %d" % doors, doors == 1)
	assistant._brief = "The Tower of Orthanc"
	assistant._apply(model)
	await process_frame
	var said: String = _text(await assistant.use_tool("add_rooms", {
		"prism": {"at": tower["at"], "sides": 8, "radius": 6},
		"floors": [{"room": "dungeon"}, {"room": "forge", "stair": true},
			{"room": "library"}, {"room": "study"}],
		"seed": 3}))
	_check("add_rooms at the top storey's radius furnishes every storey: %s"
		% said.get_slice("\n", 0), said.begins_with("Laid 4 floors"))
	# A column of the floor above stood on a piece of floor taken out for
	# being held by nothing, and it, its plate and its tile came back out.
	_check("...with nothing the check had to take out (%d)"
		% int(assistant._last_rooms.get("dropped", -1)),
		int(assistant._last_rooms.get("dropped", -1)) == 0)
	var whole: Dictionary = assistant._check(assistant._model_from_world(), true)
	_check("and the whole of it passes the check: %s" % whole["summary"], bool(whole["ok"]))

	# On a plinth: square terraces stepping down from its foot and a stair
	# cut into their front up to its door's level, the tower raised onto
	# them. Every Orthanc built here stood on a ring of rubble; the first
	# plinth was a ring, its hollow open through its top round the tower and
	# its stair a piece of its own.
	var raised: Dictionary = tower.duplicate(true)
	raised["plinth"] = {"steps": 2, "out": 2, "rock": false}
	var on_plinth: Assistant.Model = assistant._read_model({"name": "Orthanc", "patterns": [raised]})
	var plinth_check: Dictionary = assistant._check(on_plinth)
	var foot: float = INF
	var treads: int = 0
	var tiled: int = 0
	var terraces: int = 0
	for placement: Assistant.Placement in on_plinth.placements:
		var section: Assistant.Section = on_plinth.section_for(placement)
		if section != null:
			foot = minf(foot, section.y)
		elif placement.y < 12:
			terraces += 1
			if placement.color == 72 and placement.y < 11 and placement.z >= 24 + 17 \
					and absf(placement.x - 23.5) <= 2.5:
				treads += 1
			elif placement.color == 72 and placement.y == 11:
				tiled += 1
	_check(("on a plinth it passes the check in one piece: %s, %d; its foot raised to y %s, "
		+ "%d terrace parts, %d tiled on top, %d stair treads") % [plinth_check["summary"],
			int(plinth_check["pieces"]), foot, terraces, tiled, treads],
		bool(plinth_check["ok"]) and int(plinth_check["pieces"]) == 1
			and is_equal_approx(foot, 12.0) and terraces > 100 and tiled > 100 and treads >= 4)
	_check("...and the reply says where its foot is",
		"\n".join(plinth_check.get("advice", [])).contains("its foot, and add_rooms' y, is at y 12"))
	assistant.queue_free()
	builder.queue_free()
	world.queue_free()


## A tower of piers stands at a display model's proportions unless told
## otherwise: 3.3 times as tall as its base is wide, horns and all, as LEGO's
## 10237 does (21 cm by 73). The homepage's Orthanc stood 2.1, and the next 2.6:
## thin towers on bases twice their width.
func _display_proportions() -> void:
	print("")
	print("  a tower at a display model's proportions")
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	var assistant := Assistant.new()
	assistant.library = _library
	assistant.world = world
	assistant.builder = builder
	get_root().add_child(assistant)
	await process_frame
	var ratio := func(model: Assistant.Model) -> Vector2:
		var bounds := AABB()
		var first: bool = true
		for placement: Assistant.Placement in model.placements:
			var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
			if mesh == null:
				continue
			var box: AABB = assistant._transform(placement, mesh,
				model.section_for(placement)) * mesh.bounds
			bounds = box if first else bounds.merge(box)
			first = false
		var wide: float = maxf(bounds.size.x, bounds.size.z)
		return Vector2(bounds.size.y / wide, wide / Assistant.STUD)
	# The guidance's own tower, as it is written there: no courses.
	var guidance := {"pattern": "prism", "at": {"x": 24, "y": 0, "z": 24}, "sides": 8,
		"radius": 7, "color": 0, "piers": {"count": 4},
		"storeys": {"count": 3, "in": 1}, "plinth": {"steps": 2, "out": 2}}
	var model: Assistant.Model = assistant._read_model({"name": "Orthanc",
		"patterns": [guidance]})
	var said: String = "\n".join(PackedStringArray(assistant._pattern_advice))
	var verdict: Dictionary = assistant._check(model)
	var shape: Vector2 = ratio.call(model)
	_check(("the guidance's tower, its courses not said, stands %.2f times as tall as it is "
		+ "wide (%d studs), base and horns and all") % [shape.x, int(shape.y)],
		absf(shape.x - Assistant.DISPLAY_TALL) <= 0.25)
	_check("...passes the check in one piece: %s, %d" % [verdict["summary"],
		int(verdict.get("pieces", 0))], bool(verdict["ok"]) and int(verdict["pieces"]) == 1)
	_check("...and the reply says how many courses it was laid in: %s"
		% said.get_slice("No courses", 1).get_slice(":", 0),
		said.contains("No courses were said, so the tower is laid in"))
	# Without a plinth or storeys, wider: the same.
	var plain := {"pattern": "prism", "at": {"x": 24, "y": 0, "z": 24}, "sides": 8,
		"radius": 9, "color": 0, "piers": {"count": 4}}
	shape = ratio.call(assistant._read_model({"patterns": [plain]}))
	_check("a cluster of radius 9 alone, its courses not said, stands %.2f times its %d studs"
		% [shape.x, int(shape.y)], absf(shape.x - Assistant.DISPLAY_TALL) <= 0.25)
	# Courses given are laid as given, and far from it, said: the guidance's
	# tower as it was written before, 36 courses on a core of 10, stood 1.65.
	var squat := {"pattern": "prism", "at": {"x": 24, "y": 0, "z": 24}, "sides": 8,
		"radius": 10, "courses": 36, "color": 0, "open": 3,
		"piers": {"count": 4, "courses": 44}, "storeys": {"count": 3, "in": 2},
		"plinth": {"steps": 2, "out": 2}}
	model = assistant._read_model({"patterns": [squat]})
	said = "\n".join(PackedStringArray(assistant._pattern_advice))
	shape = ratio.call(model)
	_check("courses given are laid as given: %.2f times as tall as wide" % shape.x,
		shape.x < 2.0)
	_check("...and the reply says it is far from a display model's, and how many would do: %s"
		% said.get_slice("This tower", 1).substr(0, 120),
		said.contains("This tower stands 1.") and said.contains("Taller, about"))
	assistant.queue_free()
	builder.queue_free()
	world.queue_free()


## The four faults the run after the blades showed, each a rule of any model:
## dressing scattered over a dark wall (speckle), sky through a slit, a horn
## edge on from the corner, and a wide flat yard for a base.
func _display_faults() -> void:
	print("")
	print("  a display model's faults, each a rule")
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	var assistant := Assistant.new()
	assistant.library = _library
	assistant.world = world
	assistant.builder = builder
	get_root().add_child(assistant)
	await process_frame
	var advice := func(verdict: Dictionary) -> String:
		return "\n".join(PackedStringArray(verdict.get("advice", [])))
	var guidance := {"pattern": "prism", "at": {"x": 24, "y": 0, "z": 24}, "sides": 8,
		"radius": 7, "color": 0, "piers": {"count": 4},
		"storeys": {"count": 3, "in": 1}, "plinth": {"steps": 2, "out": 2}}
	var model: Assistant.Model = assistant._read_model({"name": "Orthanc", "patterns": [guidance]})
	var verdict: Dictionary = assistant._check(model)
	var said: String = advice.call(verdict)
	var ribs: int = 0
	var crag: int = 0
	var turned: int = 0
	var blades: Dictionary = {}
	for placement: Assistant.Placement in model.placements:
		if placement.part == Assistant.RIB_PART and placement.face != "up" \
				and placement.section.contains(" face "):
			ribs += 1
		if placement.section.is_empty() and placement.y >= 12.0 and placement.color in [0, 72]:
			crag += 1
		if placement.section.contains(" horn ") and not blades.has(placement.section):
			blades[placement.section] = true
			var heading: float = model.sections[placement.section].degrees
			if absf(fposmod(heading, 90.0) - 45.0) > 5.0:
				turned += 1
	_check("the guidance's tower passes in one piece: %s, %d" % [verdict["summary"],
		int(verdict.get("pieces", 0))], bool(verdict["ok"]) and int(verdict["pieces"]) == 1)
	# Speckle: a dark face's dressing up it in ribs, never scattered.
	_check("...its dark faces dressed in ribs, %d round plates up them, and not called speckle"
		% ribs, ribs >= 40 and not said.contains("speckle"))
	# The horns: none on a corner view's line, edge on.
	_check("...none of its %d blades on its pier's diagonal, edge on from a corner (%d turned off it)"
		% [blades.size(), turned], blades.size() == 4 and turned == 4)
	# The base: rock rising against it on its terraces, no wider for it.
	_check("...rock rising against it from its terraces, %d parts in its dark tones, and no yard"
		% crag, crag >= 40 and not said.contains("Its base is"))
	_check("...and no sky through it", not said.contains("Sky shows through"))
	# Opened at the back for its rooms, the back piers stand closed where the
	# core's corner was taken out: the sky came up the clefts beside them.
	var opened: Dictionary = guidance.duplicate(true)
	opened["open"] = 3
	model = assistant._read_model({"patterns": [opened]})
	verdict = assistant._check(model)
	var daylight: GDScript = preload("res://src/dev/daylight_probe.gd")
	var parts: Array = []
	for placement: Assistant.Placement in model.placements:
		var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
		if mesh != null:
			parts.append([assistant._transform(placement, mesh, model.section_for(placement)),
				mesh.bounds])
	var prints: Array = daylight.footprints(parts)
	var slits: Dictionary = {}
	for heading: float in [0.0, 45.0, 135.0, 180.0, 225.0, 315.0]:
		for n: int in daylight.LEVELS:
			for gap: Array in daylight.gaps(prints, 14.0 + 216.0 * (n + 1) / (daylight.LEVELS + 1),
					heading):
				var wide: float = float(gap[1]) - float(gap[0])
				if wide >= Assistant.DAYLIGHT_SLIT.x and wide < Assistant.DAYLIGHT_SLIT.y:
					slits[int(heading)] = int(slits.get(int(heading), 0)) + 1
	_check("opened at the back, it passes in one piece (%s) with no slit of sky from the "
		% verdict["summary"] + "front, behind or a corner: %s" % str(slits),
		bool(verdict["ok"]) and slits.is_empty()
			and not str(advice.call(verdict)).contains("Sky shows through"))
	# A core of radius 8, as the run after these rules asked for: each pier's
	# two faces towards the core were too short for a two-thick wall and left
	# out, and from every corner the sky showed a stud wide straight through
	# the piers, full height.
	var wider := {"pattern": "prism", "at": {"x": 30, "y": 0, "z": 30}, "sides": 8,
		"radius": 8, "color": 0, "courses": 40, "piers": {"count": 4}}
	model = assistant._read_model({"patterns": [wider]})
	verdict = assistant._check(model)
	parts.clear()
	for placement: Assistant.Placement in model.placements:
		var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
		if mesh != null:
			parts.append([assistant._transform(placement, mesh, model.section_for(placement)),
				mesh.bounds])
	prints = daylight.footprints(parts)
	slits.clear()
	for heading: float in [0.0, 45.0, 90.0, 135.0, 180.0, 225.0, 270.0, 315.0]:
		for n: int in daylight.LEVELS:
			for gap: Array in daylight.gaps(prints, 120.0 * (n + 1) / (daylight.LEVELS + 1),
					heading):
				if float(gap[1]) - float(gap[0]) >= Assistant.DAYLIGHT_SLIT.x:
					slits[int(heading)] = int(slits.get(int(heading), 0)) + 1
	_check("a core of radius 8 among its piers is closed from every way round: %s, %s"
		% [str(slits), verdict["summary"]], bool(verdict["ok"]) and slits.is_empty()
			and not str(advice.call(verdict)).contains("Sky shows through"))
	# And each fault is called when it is there. Speckle: a black wall with a
	# grey brick here and there.
	var sprinkled: Array = []
	for x: int in 12:
		for c: int in 10:
			sprinkled.append({"part": "3005", "color": 72 if posmod(x * 7 + c * 3, 10) < 3 else 0,
				"x": x, "y": 3 * c, "z": 0, "section": "wall"})
	verdict = assistant._check(assistant._read_model({"sections": [{"name": "wall",
		"x": 4, "y": 0, "z": 4, "axis": "y", "degrees": 0}], "bricks": sprinkled}))
	_check("a black wall sprinkled with grey is called speckle",
		str(advice.call(verdict)).contains("speckle"))
	# Daylight: a wall split half a stud wide with nothing behind, a lintel
	# over the split. Without one it is two walls standing apart, the sky open
	# above them, which is not called a crack (designfric7).
	var apart: Array = []
	for c: int in 30:
		for x: int in 4:
			apart.append({"part": "3005", "color": 0, "x": x, "y": 3 * c, "z": 0, "section": "a"})
			apart.append({"part": "3005", "color": 0, "x": x + 4.5, "y": 3 * c, "z": 0,
				"section": "a"})
	apart.append({"part": "3008", "color": 0, "x": 0, "y": 90, "z": 0, "section": "a"})
	verdict = assistant._check(assistant._read_model({"sections": [{"name": "a",
		"x": 4, "y": 0, "z": 4, "axis": "y", "degrees": 0}], "bricks": apart}))
	_check("a slit of sky half a stud wide is called: %s"
		% str(advice.call(verdict)).get_slice("Sky shows through", 1).substr(0, 80),
		str(advice.call(verdict)).contains("Sky shows through"))
	# A yard: the guidance's tower on a flat plate 60 studs across.
	var raised: Dictionary = guidance.duplicate(true)
	raised["at"] = {"x": 30, "y": 1, "z": 30}
	verdict = assistant._check(assistant._read_model({"patterns": [raised,
		{"pattern": "fill", "shape": "rectangle", "at": {"x": 0, "y": 0, "z": 0},
			"across": 60, "deep": 60, "color": 19}]}))
	_check("the same tower on a flat yard 60 studs across is told its base is too wide: %s"
		% str(advice.call(verdict)).get_slice("Its base is", 1).substr(0, 60),
		str(advice.call(verdict)).contains("Its base is"))
	assistant.queue_free()
	builder.queue_free()
	world.queue_free()


func _assistant_trouble(assistant: Assistant, pattern: Dictionary) -> String:
	assistant._read_model({"patterns": [pattern]})
	return str(assistant._pattern_trouble)


## A cluster's horns as blades, measured by the geometry of each blade's parts
## in its own section, where z runs out along the blade (or back along it, for
## one built the other way round) and y up it.
func _check_blades(assistant: Assistant, model: Assistant.Model, what: String) -> void:
	var blades: Dictionary = {}
	for placement: Assistant.Placement in model.placements:
		if placement.section.contains(" horn "):
			if not blades.has(placement.section):
				blades[placement.section] = []
			(blades[placement.section] as Array).append(placement)
	var wedges: Dictionary = {}
	for kind: Variant in (assistant._blade_side()["wedges"] as Dictionary).values():
		wedges[str(kind).get_slice(" ", 0)] = true
	var good: Dictionary = {"side": 0, "wedged": 0, "anchored": 0, "tall": 0, "out": 0,
		"back": 0, "point": 0, "whole": 0, "deep": 0}
	var said: Array = []
	for name: Variant in blades:
		var boxes: Array = []
		var is_wedge: Array[bool] = []
		var on_side: bool = true
		var wedged: int = 0
		var anchored: int = 0
		for placement: Assistant.Placement in blades[name]:
			if placement.part in ["30414", "11211", "87087"]:
				anchored += 1 if placement.face == "up" and is_zero_approx(placement.y) else 0
				continue
			on_side = on_side and placement.face == "+x"
			wedged += 1 if wedges.has(placement.part) else 0
			is_wedge.append(wedges.has(placement.part))
			var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
			boxes.append(assistant._square_transform(placement, mesh) * mesh.bounds)
		var foot := Vector2(INF, -INF)
		var lowest: float = INF
		var top: AABB = boxes[0]
		for box: AABB in boxes:
			lowest = minf(lowest, box.position.y)
			if box.end.y > top.end.y:
				top = box
		var widest: float = -INF
		var way: float = 0.0
		# The foot by its plates: a wedge there is already the edge sweeping out.
		for n: int in boxes.size():
			var box: AABB = boxes[n]
			if box.position.y <= lowest + 1.0 and not is_wedge[n]:
				foot = Vector2(minf(foot.x, box.position.z), maxf(foot.y, box.end.z))
			way += box.get_center().z
		way = signf(way)
		# Out along the blade, whichever way round it was built.
		var out := func(box: AABB) -> float:
			return box.end.z if way > 0.0 else -box.position.z
		var foot_out: float = foot.y if way > 0.0 else -foot.x
		for box: AABB in boxes:
			widest = maxf(widest, out.call(box))
		var high: float = top.end.y - lowest
		# Sky through it: at the middle of each row, what its parts cover along
		# it, merged, with no gap between. Wedges seated by their cover left
		# two LDU between a wedge and the plate beside it, one a row.
		var slits: int = 0
		var row: float = lowest + Assistant.STUD * 0.5
		while row < top.end.y:
			var spans: Array = []
			for box: AABB in boxes:
				if box.position.y < row and box.end.y > row:
					spans.append(Vector2(box.position.z, box.end.z))
			spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
			var reach: float = -INF
			for span: Vector2 in spans:
				if reach > -INF and span.x > reach + 1.0:
					slits += 1
				reach = maxf(reach, span.y)
			row += Assistant.STUD
		good["whole"] += 1 if slits == 0 else 0
		# Solid edge on: two layers and tiles, 24 LDU, read from the corner as
		# a sheet standing out of the middle of the summit.
		var across := Vector2(INF, -INF)
		for box: AABB in boxes:
			across = Vector2(minf(across.x, box.position.x), maxf(across.y, box.end.x))
		good["deep"] += 1 if across.y - across.x >= 2.0 * Assistant.STUD - 1.0 else 0
		good["side"] += 1 if on_side else 0
		good["wedged"] += 1 if wedged >= 2 * 4 else 0
		good["anchored"] += 1 if anchored >= 1 else 0
		good["tall"] += 1 if high >= 2.5 * (foot.y - foot.x) else 0
		good["out"] += 1 if widest >= foot_out + Assistant.STUD else 0
		good["back"] += 1 if out.call(top) <= widest - Assistant.STUD else 0
		good["point"] += 1 if top.size.z <= 2.0 * Assistant.STUD + 1.0 else 0
		said.append("%s %d tall from a foot %d wide, out %d past it, tip %d in from the widest"
			% [str(name).get_slice(" horn ", 1), int(high / Assistant.STUD),
				int((foot.y - foot.x) / Assistant.STUD), int((widest - foot_out) / Assistant.STUD),
				int((widest - out.call(top)) / Assistant.STUD)])
	_check("%s: four blades, each in a section of its own: %d" % [what, blades.size()],
		blades.size() == 4)
	_check("...every part of each on its side, studs out of the blade (%d of 4)" % good["side"],
		good["side"] == 4)
	_check("...their edges cut by wedge plates, both layers (%d of 4)" % good["wedged"],
		good["wedged"] == 4)
	_check("...each pressed onto bricks with side studs standing on the summit (%d of 4)"
		% good["anchored"], good["anchored"] == 4)
	_check("...rising at least two and a half times their foot (%d of 4): %s"
		% [good["tall"], "; ".join(PackedStringArray(said))], good["tall"] == 4)
	_check("...sweeping out past their foot (%d of 4), then back in (%d of 4)"
		% [good["out"], good["back"]], good["out"] == 4 and good["back"] == 4)
	_check("...to a point no more than two studs across (%d of 4)" % good["point"],
		good["point"] == 4)
	_check("...with no slit of sky between two of its parts, row by row (%d of 4)"
		% good["whole"], good["whole"] == 4)
	_check("...and two studs deep, solid seen edge on (%d of 4)" % good["deep"],
		good["deep"] == 4)


## The fifteenth Orthanc's own cluster, "open": 2: an octagonal core of
## radius 7, four six-sided piers turned 45 degrees. It opened one back face
## and one pier, and its rooms were behind a slot between two piers. With
## piers, an opening is the core's whole back, so looking in from behind at
## the middle of the shaft sees through to the middle across the core's
## inside, wall to wall.
func _cluster_opened() -> void:
	print("")
	print("  a cluster opened two faces is open across the core")
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	var assistant := Assistant.new()
	assistant.library = _library
	assistant.world = world
	assistant.builder = builder
	get_root().add_child(assistant)
	await process_frame
	var tower := {"pattern": "prism", "color": 0, "at": {"x": 20, "y": 0, "z": 20},
		"sides": 8, "radius": 7, "courses": 12, "open": 2, "piers": {"count": 4,
			"courses": 15, "radius": 4.5, "sides": 6, "out": 7, "turn": 45}}
	var model: Assistant.Model = assistant._read_model({"name": "Orthanc",
		"patterns": [tower]})
	var verdict: Dictionary = assistant._check(model)
	_check("it passes the check, %s" % verdict["summary"], bool(verdict["ok"]))
	var back_faces: Dictionary = {}
	for placement: Assistant.Placement in model.placements:
		var section: Assistant.Section = model.section_for(placement)
		if section != null and not section.name.contains(" pier ") \
				and not section.name.contains(" horn "):
			var heading: float = fposmod(section.degrees, 360.0)
			if heading > 90.5 and heading < 269.5:
				back_faces[snappedf(heading, 0.1)] = true
	_check("no face of the core looks backwards (%s do)" % str(back_faces.keys()),
		back_faces.is_empty())
	# Its back piers, set as deep into the core as these, meet across its back
	# now they are closed where the core's corner was taken out, which keeps the
	# sky from coming up the clefts beside them. The guidance's tower, opened,
	# shows its inside from behind between them: across the core's inside, a
	# column a stud apart at mid height of its lowest storey, from well behind
	# to its middle, through nothing. Its closed back piers stand in front of
	# the inside's outer columns, so what shows is the slot between them, the
	# middle four studs: opened as well, they let the sky up the clefts.
	var opened := {"pattern": "prism", "at": {"x": 24, "y": 0, "z": 24}, "sides": 8,
		"radius": 7, "color": 0, "open": 3, "piers": {"count": 4},
		"storeys": {"count": 3, "in": 1}, "plinth": {"steps": 2, "out": 2}}
	assistant._apply(assistant._read_model({"name": "Orthanc", "patterns": [opened]}))
	await process_frame
	var y: float = 12.0 + 36.0
	var inside: float = 7.0 - 2.0
	var clear: int = 0
	var columns: int = 0
	var open_at: Array = []
	var x: float = 24.0 - inside + 0.5
	while x < 24.0 + inside:
		columns += 1
		var through: bool = true
		var z: float = 0.0
		while z <= 24.0 and through:
			var cell: Vector3i = BrickLattice.to_cell(Vector3(x * Assistant.STUD,
				y * Assistant.PLATE, z * Assistant.STUD))
			through = builder.lattice.brick_at(cell) == 0
			z += 0.25
		if through:
			clear += 1
			open_at.append(x)
		x += 1.0
	var middle_open: bool = open_at.has(23.5) and open_at.has(24.5)
	_check("the guidance's tower opened, seen from behind: %d of the %d columns across its "
		% [clear, columns] + "core's inside are open to its middle, the middle two among them %s"
		% str(open_at), clear >= 4 and middle_open)
	assistant.queue_free()
	builder.queue_free()
	world.queue_free()


## An open tower is not see-through. A prism face's inner corner stops short
## of its neighbour's (its width is floored to whole studs), and a channel
## 2.4 LDU wide runs up beside it: narrower than a lattice cell, so the check
## never saw it, and with the back open the sky showed through it — a white
## slit up the front of the sixteenth Orthanc's core. A post up the inside of
## each such corner closes it (Assistant._corner_posts). Measured off the
## parts' own boxes (src/dev/daylight_probe.gd) at nine heights up the shaft.
##
## Still open, and printed rather than judged: on a cluster, a corridor a
## clearance wide runs along the core's outside under each pier (a pier's
## faces keep CLUSTER_CLEAR from the core), seen through only from straight
## along that core face; a pier's corners are not posted, and two of its
## grooves can line up; and an open hexagon's corner is wider than a post
## behind it can cover. A decagon's and a twelve-sided prism's corners take a
## post turned half way between their faces.
func _no_daylight() -> void:
	print("")
	print("  an open tower is not see-through")
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	var assistant := Assistant.new()
	assistant.library = _library
	assistant.world = world
	assistant.builder = builder
	get_root().add_child(assistant)
	await process_frame
	var daylight: GDScript = preload("res://src/dev/daylight_probe.gd")
	var everywhere: Array[float] = daylight.HEADINGS
	for case: Array in [
		["an octagonal prism open at the back", {"pattern": "prism", "color": 0,
			"at": {"x": 20, "y": 0, "z": 20}, "sides": 8, "radius": 7, "courses": 12,
			"open": 3}, 36.0, everywhere],
		["...and one of radius 9, as the rooms probe's", {"pattern": "prism", "color": 0,
			"at": {"x": 20, "y": 0, "z": 20}, "sides": 8, "radius": 9, "courses": 12,
			"mix_color": 72, "open": 3}, 36.0, everywhere],
		# And from its front-right and back-left corners, the view a picture of
		# it is taken from: a groove between two outward faces of a pier at
		# the back looked into that open frame and out behind it, 9 sightlines
		# of 12 LDU up the right cleft, until those piers' corners were posted.
		["the guidance's cluster open at the back, from the front, the sides, behind and the 45 and 225 corners",
			{"pattern": "prism", "at": {"x": 24, "y": 0, "z": 24}, "sides": 8,
			"radius": 9, "courses": 14, "color": 0, "open": 3,
			"piers": {"count": 4, "courses": 17}}, 42.0, [0.0, 45.0, 90.0, 180.0, 225.0, 270.0]],
		["the guidance's cluster, closed", {"pattern": "prism",
			"at": {"x": 24, "y": 0, "z": 24}, "sides": 8, "radius": 9, "courses": 14,
			"color": 0, "piers": {"count": 4, "courses": 17}}, 42.0, everywhere],
		# A face's outside row cannot run on into a ten- or twelve-sided
		# prism's corner groove, so even closed it was open straight through
		# along its corners (54 and 172 sightlines), and no post square to
		# either face fitted.
		["a ten-sided prism, closed", {"pattern": "prism", "color": 0,
			"at": {"x": 20, "y": 0, "z": 20}, "sides": 10, "radius": 9, "courses": 12},
			36.0, everywhere],
		["a twelve-sided prism, closed", {"pattern": "prism", "color": 0,
			"at": {"x": 20, "y": 0, "z": 20}, "sides": 12, "radius": 9, "courses": 12},
			36.0, everywhere],
		["...and open at the back", {"pattern": "prism", "color": 0,
			"at": {"x": 20, "y": 0, "z": 20}, "sides": 12, "radius": 9, "courses": 12,
			"open": 3}, 36.0, everywhere],
		# The seventeenth Orthanc's own cluster: its core opened five of its ten
		# faces as "the back", which opened the hollows of its front piers onto
		# the core's inside, and 2 to 2.5 studs of sky showed from its front
		# right corner at every height (90 sightlines). Its piers' own corner
		# grooves still pass a slit seen from the diagonals 135 and 315 degrees.
		# The eighteenth's: ten-sided piers of radius 6 on a ten-sided core, their
		# faces two studs wide and their outside rows unable to run on, so two
		# grooves of a front pier lined up and the sky showed up both front
		# clefts from the corner (9 sightlines from 45 and from 225).
		["the eighteenth Orthanc's cluster, its piers ten-sided, from all but 135 and 315",
			{"pattern": "prism", "at": {"x": 24, "y": 0, "z": 24}, "sides": 10, "radius": 9,
			"courses": 14, "color": 0, "open": 1, "door": true, "piers": {"count": 4,
				"out": 11, "radius": 6, "courses": 17}}, 42.0,
			[0.0, 45.0, 90.0, 180.0, 225.0, 270.0]],
		["the seventeenth Orthanc's ten-sided cluster, open at the back, but from the diagonals",
			{"pattern": "prism", "at": {"x": 28, "y": 0, "z": 28}, "sides": 10, "radius": 9,
			"courses": 14, "color": 0, "mix_color": 72, "mix": 0.12, "open": 3,
			"sideways": 0.25, "piers": {"count": 4, "sides": 8, "radius": 6, "out": 10,
				"courses": 17, "turn": 45}}, 42.0, [0.0, 45.0, 90.0, 180.0, 225.0, 270.0]],
	]:
		var model: Assistant.Model = assistant._read_model({"patterns": [case[1]]})
		var verdict: Dictionary = assistant._check(model)
		var parts: Array = []
		var posts: int = 0
		var core_faces: Dictionary = {}
		for placement: Assistant.Placement in model.placements:
			var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
			if mesh != null:
				parts.append([assistant._transform(placement, mesh,
					model.section_for(placement)), mesh.bounds])
			if placement.part in ["3062b", "3941"]:
				posts += 1
			elif placement.section.contains(" face ") and not placement.section.contains(" pier "):
				core_faces[placement.section] = true
		var prints: Array = daylight.footprints(parts)
		var through: Dictionary = {}
		var top: float = case[2]
		for heading: float in daylight.HEADINGS:
			for n: int in daylight.LEVELS:
				var found: Array = daylight.gaps(prints, top * (n + 1) / (daylight.LEVELS + 1), heading)
				if not found.is_empty():
					through[int(heading)] = int(through.get(int(heading), 0)) + found.size()
		var judged: Dictionary = {}
		for heading: float in case[3]:
			if through.has(int(heading)):
				judged[int(heading)] = through[int(heading)]
		_check("%s, %s, %d post bricks: %s" % [case[0], verdict["summary"], posts,
			"no sightline through it" if judged.is_empty()
				else "seen through from %s degrees" % str(judged)],
			bool(verdict["ok"]) and judged.is_empty())
		if (case[1] as Dictionary).has("piers") and int(case[1].get("open", 0)) > 0:
			var sides: int = int(case[1]["sides"])
			_check("...its core opened at the back, %d of its %d faces left out"
				% [sides - core_faces.size(), sides], sides - core_faces.size() == 3)
		if judged.size() < through.size():
			print("  --    ...and still seen through from %s degrees, not judged (the corridor "
				% str(through) + "under each pier, a pier's own corner grooves)")
	assistant.queue_free()
	builder.queue_free()
	world.queue_free()


## A body of revolution in one call: a rocket, a booster, a silo.
##
## The owner's Falcon Heavy was square columns of bricks, 67% plain and
## 9% curved, and real rockets are round parts on one axis. What a design
## needs to trust the call with is checked here: every diameter round
## parts come in stands as one piece; a ring of four corner rounds is a
## ring (the turn of each was the thing the old worked example got wrong,
## and built a bow tie); a Falcon Heavy in one call holds, its boosters
## held on by the pins across their skirts and by nothing else; and the
## advice does not call a round body a wall to be staggered or a slab.
func _round_bodies() -> void:
	print("")
	print("  a body of revolution, in one call")
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	var assistant := Assistant.new()
	assistant.library = _library
	assistant.world = world
	assistant.builder = builder
	get_root().add_child(assistant)

	for d: int in [1, 2, 4, 6, 8]:
		var model: Assistant.Model = assistant._read_model({"patterns": [
			{"pattern": "round", "at": {"x": 0, "y": 0, "z": 0}, "diameter": d,
				"color": 15, "stack": [{"plates": 20}, {"plates": 4, "color": 0},
					{"nose": "cone"}]}]})
		var verdict: Dictionary = assistant._check(model)
		var square: int = 0
		for placement: Assistant.Placement in model.placements:
			if Style.kinds_of(placement.part).contains("p"):
				square += 1
		_check("a round %d studs across stands, in one piece, of round parts only: %s, %d pieces, %d square"
			% [d, verdict["summary"], int(verdict["pieces"]), square],
			bool(verdict["ok"]) and int(verdict["pieces"]) == 1 and square == 0)

	# A ring is a ring: at mid-course, the middle and the corners of its
	# square are empty and the four points on its rim are full.
	for one: Array in [[8, "48092"], [6, "5152"]]:
		var d: int = one[0]
		var model: Assistant.Model = assistant._read_model({"patterns": [
			{"pattern": "round", "at": {"x": 0, "y": 0, "z": 0}, "diameter": d,
				"color": 71, "stack": [{"plates": 8}]}]})
		var plan: Dictionary = _plan_at(assistant, model, 2.5)
		var r: float = d * 10.0
		var rim: int = 0
		# Four on the axes and four on the diagonals, nine tenths of the way
		# out: a quarter turned the wrong way has its curve round the
		# ring's outer corner, and is empty there.
		var slant: float = r * 0.9 / sqrt(2.0)
		for at: Vector2 in [Vector2(r, 3.0), Vector2(r, 2.0 * r - 3.0), Vector2(3.0, r),
				Vector2(2.0 * r - 3.0, r), Vector2(r - slant, r - slant),
				Vector2(r + slant, r - slant), Vector2(r + slant, r + slant),
				Vector2(r - slant, r + slant)]:
			if plan.has(Vector2i(int(at.x / 2.0), int(at.y / 2.0))):
				rim += 1
		var empty: int = 0
		for at: Vector2 in [Vector2(r, r), Vector2(3.0, 3.0), Vector2(2.0 * r - 3.0, 3.0),
				Vector2(3.0, 2.0 * r - 3.0), Vector2(2.0 * r - 3.0, 2.0 * r - 3.0)]:
			if not plan.has(Vector2i(int(at.x / 2.0), int(at.y / 2.0))):
				empty += 1
		_check("four %s round a ring are a ring: %d of 8 rim points full, %d of 5 middle and corners empty"
			% [one[1], rim, empty], rim == 8 and empty == 5)

	# The turns the pattern lays corner rounds and cylinder halves at are
	# written down, for a browser that has not fetched the parts; read
	# them off the parts again.
	for part: String in ["48092", "5152", "30562"]:
		var mesh: Lbm.PartMesh = _library.mesh_for(part)
		var outward: bool = mesh != null
		var want: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1),
			Vector2(-1, 1)]
		for n: int in 4:
			if mesh != null and Rounds.lean(mesh, Rounds.QUARTER_TURNS[n]) != want[n]:
				outward = false
		_check("%s at the turns written down leans out of every quarter of a ring" % part,
			outward)
	for part: String in ["85941", "24593"]:
		var mesh: Lbm.PartMesh = _library.mesh_for(part)
		_check("%s's halves at the turns written down curve to -z and +z" % part,
			mesh != null and Rounds.lean(mesh, Rounds.HALF_TURNS[0]).y < 0.0
				and Rounds.lean(mesh, Rounds.HALF_TURNS[1]).y > 0.0)

	# A Falcon Heavy, said in the general words: cones under a plate, a
	# Technic course with struts pinned on, spokes, and two more stacks
	# beside it, pinned where their Technic courses meet.
	var heavy := {"pattern": "round", "at": {"x": 10, "y": 0, "z": 6}, "diameter": 4,
		"color": 15, "stack": [
			{"cones": 9, "color": 0}, {"technic": true, "struts": 2, "color": 0},
			{"plates": 60}, {"plates": 13, "color": 0, "spokes": 4}, {"plates": 20},
			{"diameter": 6, "plates": 14}, {"nose": "ogive"}],
		"beside": {"count": 2, "stack": [
			{"cones": 9, "color": 0}, {"technic": true, "struts": 3, "color": 0},
			{"plates": 60}, {"plates": 9, "color": 0, "spokes": 4}, {"nose": "cone"}]}}
	# And in a rocket's words, which are the same calls.
	var said := {"pattern": "round", "at": {"x": 10, "y": 0, "z": 6}, "diameter": 4,
		"color": 15, "stack": [
			{"engines": 9, "color": 0, "legs": 2}, {"plates": 60},
			{"plates": 13, "color": 0, "grid_fins": 4}, {"plates": 20},
			{"diameter": 6, "plates": 14}, {"nose": "ogive"}],
		"boosters": {"count": 2, "stack": [
			{"engines": 9, "color": 0, "legs": 3}, {"plates": 60},
			{"plates": 9, "color": 0, "grid_fins": 4}, {"nose": "cone"}]}}
	_check("a rocket's words (engines, legs, grid fins, boosters) lay the same parts",
		JSON.stringify(_made([said])) == JSON.stringify(_made([heavy])))
	var rocket: Assistant.Model = assistant._read_model({"patterns": [heavy]})
	var held: Dictionary = assistant._check(rocket)
	var counted: Dictionary = {}
	for placement: Assistant.Placement in rocket.placements:
		counted[placement.part] = int(counted.get(placement.part, 0)) + 1
	_check("a Falcon Heavy in one call holds, in one piece: %s, %d pieces, %d parts"
		% [held["summary"], int(held["pieces"]), rocket.placements.size()],
		bool(held["ok"]) and int(held["pieces"]) == 1)
	_check("...27 cones under three round plates, %d" % (int(counted.get("59900", 0))
		+ int(counted.get("98100", 0))),
		int(counted.get("59900", 0)) == 24 and int(counted.get("98100", 0)) == 3)
	_check("...eight struts, each a Technic beam on a pin: %d beams, %d pins"
		% [int(counted.get("32524", 0)), int(counted.get("2780", 0))],
		int(counted.get("32524", 0)) == 8 and int(counted.get("2780", 0)) == 10)
	_check("...spokes on all three, none into a body beside: %d grille tiles"
		% int(counted.get("2412b", 0)), int(counted.get("2412b", 0)) == 8)
	var advice: String = str(held.get("feedback", ""))
	_check("...and no advice to stagger a round's seams or to detail its \"slabs\"",
		not advice.contains("Nothing bridges") and not advice.contains("is structure"))
	# The boosters are held by the two pins across the skirts, and by
	# nothing else: take those two out and it is three rockets.
	var unpinned: Assistant.Model = assistant._read_model({"patterns": [heavy]})
	var kept: Array[Assistant.Placement] = []
	var dropped: int = 0
	for placement: Assistant.Placement in unpinned.placements:
		# A joint's pin runs along x across the core's side, x 10 or 14,
		# so its low corner is a stud short of it.
		if placement.part == "2780" and placement.rot == 0 \
				and (is_equal_approx(placement.x, 9.0) or is_equal_approx(placement.x, 13.0)):
			dropped += 1
			continue
		kept.append(placement)
	unpinned.placements = kept
	var apart: Dictionary = assistant._check(unpinned)
	_check("...held on by its two joint pins: without them, %d pieces" % int(apart["pieces"]),
		dropped == 2 and int(apart["pieces"]) == 3)

	# Pinned at every height both have a Technic course, as a real
	# booster is attached top and bottom; and a spoke told "tile": true
	# carries the grille, not a part called "true" (the first Falcon Heavy
	# after this said both).
	var twice := {"pattern": "round", "at": {"x": 10, "y": 0, "z": 6}, "diameter": 4,
		"color": 15, "stack": [{"technic": true}, {"plates": 30}, {"technic": true},
			{"plates": 4, "spokes": 4, "tile": true}],
		"beside": {"count": 2, "stack": [{"technic": true}, {"plates": 30},
			{"technic": true}, {"nose": "cone"}]}}
	var tied: Assistant.Model = assistant._read_model({"patterns": [twice]})
	var joints: int = 0
	var grilles: int = 0
	for placement: Assistant.Placement in tied.placements:
		if placement.part == "2780":
			joints += 1
		if placement.part == "2412b":
			grilles += 1
	var both: Dictionary = assistant._check(tied)
	_check("two Technic courses each side pin it at both: %d pins, %s, %d grille spokes"
		% [joints, both["summary"], grilles],
		joints == 4 and bool(both["ok"]) and int(both["pieces"]) == 1 and grilles > 0)

	# The same calls lying down: a boiler, a fuselage, a log.
	for axis: String in ["x", "z"]:
		var lying: Assistant.Model = assistant._read_model({"patterns": [
			{"pattern": "round", "at": {"x": 2, "y": 0, "z": 2}, "diameter": 4,
				"axis": axis, "color": 0, "stack": [{"cones": 1, "color": 72},
					{"plates": 30}, {"plates": 2, "color": 70}, {"plates": 10},
					{"nose": "dome"}]}]})
		var verdict: Dictionary = assistant._check(lying)
		var sideways: int = 0
		var low := Vector3(INF, INF, INF)
		var high := -low
		for placement: Assistant.Placement in lying.placements:
			if placement.face == "+" + axis:
				sideways += 1
			var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
			var box: AABB = assistant._transform(placement, mesh) * AABB(
				mesh.boxes[0].position * mesh.cell_ldu, mesh.boxes[0].size * mesh.cell_ldu)
			for one: AABB in mesh.boxes:
				box = box.merge(assistant._transform(placement, mesh) * AABB(
					one.position * mesh.cell_ldu, one.size * mesh.cell_ldu))
			low = low.min(box.position)
			high = high.max(box.end)
		var along: float = (high - low)[0 if axis == "x" else 2] / 20.0
		var across: float = (high - low)[2 if axis == "x" else 0] / 20.0
		_check("lying along %s it holds, in one piece, every part on its side: %s, %d pieces, %d of %d +%s"
			% [axis, verdict["summary"], int(verdict["pieces"]), sideways,
				lying.placements.size(), axis],
			bool(verdict["ok"]) and int(verdict["pieces"]) == 1
				and sideways == lying.placements.size())
		_check("...on the ground, %.1f studs long and %.1f across, from y=%.1f"
			% [along, across, low.y / 8.0],
			is_equal_approx(low.y, 0.0) and along > 18.0 and across <= 4.01)

	_check("a diameter round parts do not come in is refused, and says the sizes",
		_trouble([{"pattern": "round", "diameter": 5, "stack": [{"plates": 6}]}])
			.contains("1, 2, 4, 6 and 8"))
	_check("nothing goes on a nose in the same stack",
		_trouble([{"pattern": "round", "diameter": 4, "stack": [{"nose": "cone"},
			{"plates": 6}]}]).contains("nose is the top"))
	assistant.queue_free()
	builder.queue_free()
	world.queue_free()


## Which 2-LDU cells of the plan a model's parts cover at a height in
## plates, by the app's own transform of each part's cover.
func _plan_at(assistant: Assistant, model: Assistant.Model, plates: float) -> Dictionary:
	var at_y: float = plates * 8.0
	var cells: Dictionary = {}
	for placement: Assistant.Placement in model.placements:
		var mesh: Lbm.PartMesh = _library.mesh_for(placement.part)
		if mesh == null:
			continue
		var where: Transform3D = assistant._transform(placement, mesh)
		for box: AABB in mesh.boxes:
			var real: AABB = where * AABB(box.position * mesh.cell_ldu, box.size * mesh.cell_ldu)
			if at_y < real.position.y or at_y > real.end.y:
				continue
			for x: int in range(int(floor(real.position.x / 2.0)), int(ceil(real.end.x / 2.0))):
				for z: int in range(int(floor(real.position.z / 2.0)), int(ceil(real.end.z / 2.0))):
					cells[Vector2i(x, z)] = true
	return cells


## What a tool said, as text.
static func _text(said: Variant) -> String:
	if said is String:
		return said
	var text: String = ""
	for block: Variant in said:
		if block is Dictionary and str((block as Dictionary).get("type", "")) == "text":
			text += str(block["text"])
	return text


## A brick with a stud on its side stands on the studs its body covers.
##
## Its box reaches a fifth of a stud past them, and read off the box a
## 1 x 1 brick with a stud on its side (87087) covered two: the empty stud
## beside it was its top. A shape raised onto that stud was taken for held,
## its foot laid in a brick and nothing said why it floated; a sculpt the
## same; a part stood on a shape kept the stud beside it too; and a mirror
## moved one a stud too far (fills313, 2026-10-27).
func _side_studs_cover_one() -> void:
	print("")
	print("  a brick with a stud on its side covers the studs its body does")
	for one: Array in [["87087", Vector2i(1, 1)], ["4733", Vector2i(1, 1)],
			["30414", Vector2i(4, 1)], ["11211", Vector2i(2, 1)], ["99780", Vector2i(2, 2)],
			["3001", Vector2i(4, 2)], ["3941", Vector2i(2, 2)]]:
		var covers := Vector2i(roundi(Patterns._spans(_library, one[0], 0, "x")),
			roundi(Patterns._spans(_library, one[0], 0, "z")))
		_check("%s covers %dx%d (its box %s)" % [one[0], covers.x, covers.y,
			str((_library.parts[one[0]] as PartLibrary.PartInfo).footprint_studs())],
			covers == one[1])
	var row: Array = []
	for x: int in 6:
		row.append({"part": "87087", "color": 71, "x": x, "y": 0, "z": 0, "rot": 0})
	var beside: Array = []
	for x: int in 6:
		beside.append({"part": "3005", "color": 71, "x": x, "y": 0, "z": 1, "rot": 0})
	var ledge: Dictionary = {"pattern": "shape", "at": {"x": 0, "y": 3, "z": 1}, "color": 4,
		"box": {"from": [0, 0, 0], "size": [6, 6, 1]}}
	# Patterns._over_nothing, and the shape's own foot (its _under).
	for case: Array in [[row, true, "beside a row of them"], [beside, false, "on 1 x 1 bricks"]]:
		var made: Array = _made([ledge], case[0])
		var foot: Array = made.filter(func(one: Dictionary) -> bool:
			return is_equal_approx(float(one["y"]), 3.0))
		var said: bool = str(Shapes.said).contains("so it floats")
		_check("a shape raised %s is said to float: %s, its foot %s" % [case[2],
			"yes" if said else "no", str(foot.map(func(one: Dictionary) -> String:
				return str(one["part"])))], said == case[1])
		if case[1]:
			_check("...its foot laid in plates, as a foot over nothing is",
				not foot.is_empty() and foot.all(func(one: Dictionary) -> bool:
					return str(one["part"]) == "3666"))
	# Assistant._sculpt_on_nothing.
	var assistant := Assistant.new()
	assistant.library = _library
	var laid: Dictionary = {"box": AABB(Vector3(0, 3, 1), Vector3(2, 3, 2)),
		"bricks": [{"part": "3003", "color": 29, "x": 0, "y": 3, "z": 1, "rot": 0}]}
	_check("a sculpt raised beside a row of them is said to float",
		assistant._sculpt_on_nothing(laid, row).contains("so it floats"))
	_check("...and on 1 x 1 bricks it is not",
		assistant._sculpt_on_nothing(laid, beside).is_empty())
	assistant.free()
	# Patterns.feet_of, and _mirror.
	var feet: Dictionary = Patterns.feet_of([row[1]], _library)
	_check("one stood on a shape stands on one stud: %s" % str(feet.keys()),
		feet.keys() == [Vector2i(1, 0)])
	var mirrored: Array = _made([{"pattern": "mirror", "about": "z", "at": 5,
		"bricks": [row[0]]}])
	_check("one mirrored about z 5 lands at z %s" % str(mirrored[0]["z"]),
		is_equal_approx(float(mirrored[0]["z"]), 9.0))


func _made(patterns: Array, already: Array = []) -> Array:
	var trouble: Array = []
	return Patterns.expand(patterns, already, trouble, _library)


func _trouble(patterns: Array) -> String:
	var trouble: Array = []
	Patterns.expand(patterns, [], trouble, _library)
	var said := PackedStringArray()
	for one: Variant in trouble:
		said.append(str(one))
	return " ".join(said)


## How many studs a set of parts actually covers.
##
## A wedge's footprint box is bigger than the studs on it — that is
## what makes it a wedge — so counting boxes made a ring full of
## wedges measure wider than the disc it came from while being just as
## hollow. The wedge table knows which cells each one covers, so ask
## it, and fall back to the footprint for anything square.
func _area(bricks: Array) -> int:
	var shapes: Dictionary = Patterns.wedge_shapes(_library)
	var total: int = 0
	for one: Variant in bricks:
		var brick: Dictionary = one
		var named: String = "%s %d" % [str(brick["part"]),
			int(brick.get("rot", 0))]
		if shapes.has(named):
			total += (shapes[named][2] as Dictionary).size()
			continue
		var info: PartLibrary.PartInfo = _library.parts.get(str(brick["part"]))
		if info == null:
			continue
		var footprint: Vector2i = info.footprint_studs()
		total += footprint.x * footprint.y
	return total


## Whether the plates cover every stud of a footprint exactly once.
func _covers(bricks: Array, across: int, deep: int) -> bool:
	var seen: Dictionary = {}
	for one: Variant in bricks:
		var brick: Dictionary = one
		var info: PartLibrary.PartInfo = _library.parts.get(str(brick["part"]))
		if info == null:
			return false
		var footprint: Vector2i = info.footprint_studs()
		var wide: int = footprint.x
		var tall: int = footprint.y
		if int(brick.get("rot", 0)) % 2 == 1:
			var swap: int = wide
			wide = tall
			tall = swap
		for dx: int in wide:
			for dz: int in tall:
				var cell := Vector2i(int(brick["x"]) + dx, int(brick["z"]) + dz)
				if seen.has(cell):
					return false
				seen[cell] = true
	return seen.size() == across * deep


func _check(what: String, ok: bool) -> void:
	if ok:
		print("  ok    %s" % what)
		return
	_failures += 1
	print("  FAIL  %s" % what)


## A wall is the shape fill is best at and the one a design was most
## likely to write out by hand.
##
## Measured on a castle run: it dictated its curtain walls as two hundred
## and twenty-three 1x2 bricks, every joint in a column. fill then laid
## the longest brick that fitted — 1x8s and 2x10s — and every castle
## built that way was 39-56% pieces as big as a 2 x 4 brick, where a real
## set is 10%. So it lays a real set's sizes now, in a bond, and what is
## asserted is both halves: no long bricks, and no columns.
func _a_wall_is_long_bricks() -> void:
	print("")
	print("  a curtain wall, which fill is best at")
	var trouble: Array = []
	var made: Array = Patterns.expand([{
		"pattern": "fill", "shape": "rectangle",
		"at": {"x": 0, "y": 0, "z": 0},
		"across": 40, "deep": 24, "wall": 1,
		"layers": 12, "rise": 3, "color": 71,
	}], [], trouble, _library)
	_check("a 40 by 24 wall twelve courses high is said in one object, "
		+ "%d parts%s" % [made.size(), "" if trouble.is_empty()
			else " — but %s" % str(trouble)],
		trouble.is_empty() and made.size() > 0 and made.size() < 500)
	var counted: Dictionary = {}
	for raw: Variant in made:
		var id: String = str((raw as Dictionary).get("part", "?"))
		counted[id] = int(counted.get(id, 0)) + 1
	_check("laid in the sizes a real set uses: %s" % str(counted),
		int(counted.get("3010", 0)) > made.size() / 2
			and not counted.has("3008") and not counted.has("3006"))
	# The bond: where two bricks of a course meet is a joint, and a joint
	# directly over a joint in the course below is how a wall becomes
	# columns. A half brick at the end of a run is fine — it is the
	# joints that must not stack.
	var at: Dictionary = {}          ## course -> {cell: index}
	for n: int in made.size():
		var one: Dictionary = made[n]
		var course: int = int(round(float(one["y"]) / 3.0))
		if not at.has(course):
			at[course] = {}
		for cell: Vector2i in _cells_of(one):
			(at[course] as Dictionary)[cell] = n
	var joints: Dictionary = {}      ## course -> {"cell|step": true}
	for course: Variant in at:
		var here: Dictionary = at[course]
		var found: Dictionary = {}
		for key: Variant in here:
			var cell: Vector2i = key
			for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				if here.has(cell + step) and here[cell + step] != here[cell]:
					found["%s|%s" % [cell, step]] = true
		joints[course] = found
	var stacked: int = 0
	var all_joints: int = 0
	for course: Variant in joints:
		if int(course) == 0:
			continue
		for joint: Variant in joints[course]:
			all_joints += 1
			if (joints[int(course) - 1] as Dictionary).has(joint):
				stacked += 1
	_check("bonded: %d of %d joints stand on a joint in the course below"
		% [stacked, all_joints], all_joints > 0 and stacked * 20 < all_joints)


## What a wall's short bricks are: a second grey through some of them,
## and some laid as masonry with the stonework facing out.
func _a_wall_has_texture() -> void:
	print("")
	print("  a weathered wall, said in the same one object")
	var wall: Dictionary = {
		"pattern": "fill", "shape": "rectangle",
		"at": {"x": 0, "y": 0, "z": 0},
		"across": 40, "deep": 24, "wall": 1, "layers": 12, "rise": 3,
		"color": 71, "mix_color": 72, "masonry": 0.5,
	}
	var trouble: Array = []
	var made: Array = Patterns.expand([wall], [], trouble, _library)
	var again: Array = Patterns.expand([wall], [], [], _library)
	var dark: int = 0
	var stone: int = 0
	var plain: int = 0
	var facing_in: int = 0
	for raw: Variant in made:
		var one: Dictionary = raw
		if int(one["color"]) == 72:
			dark += 1
		var part: String = str(one["part"])
		if part == "3004" or part == "3010":
			plain += 1
		if part == "98283" or part == "15533":
			stone += 1
			# Out is away from the middle, at x 20 and z 12.
			var rot: int = int(one.get("rot", 0))
			var out: bool
			if rot == 0:
				out = float(one["z"]) >= 12.0
			elif rot == 2:
				out = float(one["z"]) < 12.0
			elif rot == 1:
				out = float(one["x"]) >= 20.0
			else:
				out = float(one["x"]) < 20.0
			if not out:
				facing_in += 1
	_check("about a seventh of it in the second grey when no share is said, %d of %d"
		% [dark, made.size()], trouble.is_empty()
			and dark * 100 > made.size() * 9 and dark * 100 < made.size() * 22)
	_check("about half the 1x2s and 1x4s laid as masonry, %d of %d"
		% [stone, stone + plain], stone * 100 > (stone + plain) * 35
			and stone * 100 < (stone + plain) * 65)
	_check("...every one with its stonework facing out, %d facing in"
		% facing_in, stone > 0 and facing_in == 0)
	_check("and the same wall every time, which a check and a build need",
		str(made) == str(again))
	_check("a share over a half is held to a half",
		_dark_share({"mix_color": 72, "mix": 0.9}) <= 0.55)
	# Black, nothing said: a band of dark bluish grey a storey up, the
	# whole way round, and none sprinkled — the scattered grey of the
	# Orthanc after run 18 read as noise.
	var black: Dictionary = wall.duplicate(true)
	black.erase("mix_color")
	black["color"] = 0
	black["layers"] = 16
	var heights: Dictionary = {}
	var banded: int = 0
	var black_in_band: int = 0
	for raw: Variant in Patterns.expand([black], [], [], _library):
		var one: Dictionary = raw
		if int(one["color"]) == 72:
			banded += 1
			heights[float(one["y"])] = true
		elif is_equal_approx(float(one["y"]), 3.0 * (Patterns.BAND_EVERY - 1)):
			black_in_band += 1
	_check("a black wall takes its grey as one band a storey up, %d bricks at %s, %d black in it"
		% [banded, str(heights.keys()), black_in_band], banded > 20
			and heights.keys() == [3.0 * (Patterns.BAND_EVERY - 1)] and black_in_band == 0)


func _dark_share(extra: Dictionary) -> float:
	var wall: Dictionary = {"pattern": "fill", "shape": "rectangle",
		"at": {"x": 0, "y": 0, "z": 0}, "across": 20, "deep": 12, "wall": 1,
		"layers": 6, "rise": 3, "color": 71}
	wall.merge(extra)
	var made: Array = Patterns.expand([wall], [], [], _library)
	var dark: int = 0
	for raw: Variant in made:
		if int((raw as Dictionary)["color"]) == 72:
			dark += 1
	return float(dark) / maxf(1.0, float(made.size()))


func _cells_of(one: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var info: PartLibrary.PartInfo = _library.parts.get(str(one["part"]))
	if info == null:
		return cells
	var footprint: Vector2i = info.footprint_studs()
	var wide: int = footprint.x
	var deep: int = footprint.y
	if int(one.get("rot", 0)) % 2 == 1:
		var swap: int = wide
		wide = deep
		deep = swap
	for i: int in wide:
		for j: int in deep:
			cells.append(Vector2i(int(one["x"]) + i, int(one["z"]) + j))
	return cells


## A fill that lays wedges has to know which cells of a wedge's
## footprint it covers and which it leaves to the outside of the shape.
## Writing that down by hand is how a model gets two left wings, so it
## is read off each part's own top studs — and the handedness falls out
## of the arithmetic rather than being asserted.
func _wedges_read_off_the_parts() -> void:
	print("")
	print("  wedge shapes, read off the parts themselves")
	var shapes_read: Dictionary = Patterns.wedge_shapes(_library)
	_check("every wedge in the list has a shape, %d of them"
		% shapes_read.size(), shapes_read.size() == Patterns.WEDGES.size() * 4)

	# The one shape worth writing out, because every other check here
	# would pass on a table of empty sets.
	var drawn_as: String = _draw(shapes_read.get("3936 0", []))
	_check("Wing 4 x 4 Left is %s" % drawn_as,
		drawn_as == "###. / ###. / ##.. / #...")
	# And its twin is the mirror of it, which is the whole reason the
	# shapes are derived rather than typed.
	_check("...and Wing 4 x 4 Right is the mirror of it, %s"
		% _draw(shapes_read.get("3935 0", [])),
		_draw(shapes_read.get("3935 0", [])) == ".### / .### / ..## / ...#")

	# Every shape has a mirror twin somewhere in the family. Without
	# that, laying wedges in pairs could not be guaranteed — and the
	# first attempt at this laid them greedily and threw out the ones
	# that came up unpaired, which was all of them.
	var twinless: int = 0
	for named: String in shapes_read:
		if Patterns.wedge_mirror_of(_library, named).is_empty():
			twinless += 1
			if twinless <= 3:
				print("        %s has no twin" % named)
	_check("every shape has a mirror twin, %d without" % twinless,
		twinless == 0)

	# The trap that cost the first attempt: a right hand's own corner
	# cell is never one of its studs, so a candidate position taken
	# from the shape's cells can only ever place left hands.
	var right_hand: Array = shapes_read.get("3935 0", [])
	_check("a right hand does not cover its own low corner, which is "
		+ "why positions are tried over the whole box",
		not right_hand.is_empty()
			and not (right_hand[2] as Dictionary).has(Vector2i(0, 0)))


## A shape as "###. / ##.. / ...", for a message somebody can read.
func _draw(shape: Array) -> String:
	if shape.is_empty():
		return "(nothing)"
	var across: int = shape[0]
	var deep: int = shape[1]
	var cells: Dictionary = shape[2]
	var rows := PackedStringArray()
	for j: int in deep:
		var row: String = ""
		for i: int in across:
			row += "#" if cells.has(Vector2i(i, j)) else "."
		rows.append(row)
	return " / ".join(rows)


## Are the wedges laid symmetrically, as a property of the output?
##
## Not "does the checker complain": its symmetry advice forgives up to
## three lonely bricks, so one unpaired wedge can slip under it — tested,
## an ellipse laid with only the across-mirror came back eighteen parts
## and no complaint. The invariant is stronger and deterministic: reflect
## every cell the wedges cover about the shape's middle across, and about
## its middle deep, and the set has to map onto itself.
func _wedges_go_in_symmetrically() -> void:
	print("")
	print("  and they go in symmetrically, which is a property not an opinion")
	for size: Array in [[16, 12], [20, 16], [26, 32]]:
		var wanted: Dictionary = {}
		for x: int in int(size[0]):
			for z: int in int(size[1]):
				var u: float = (float(x) + 0.5) / (float(size[0]) / 2.0) - 1.0
				var v: float = (float(z) + 0.5) / (float(size[1]) / 2.0) - 1.0
				if u * u + v * v <= 1.0:
					wanted[Vector2i(x, z)] = true
		var low := Vector2i(0x7FFFFFFF, 0x7FFFFFFF)
		var high := Vector2i(-0x7FFFFFFF, -0x7FFFFFFF)
		for key: Variant in wanted:
			var at: Vector2i = key
			low = Vector2i(mini(low.x, at.x), mini(low.y, at.y))
			high = Vector2i(maxi(high.x, at.x), maxi(high.y, at.y))
		var laid_cells: Dictionary = {}
		var made: Array = Patterns._lay_wedges(wanted, 0.0, 71, {},
			laid_cells, _library)
		# Vacuous otherwise: an empty set is symmetric about anything.
		_check("%d x %d lays wedges at all, %d of them"
			% [size[0], size[1], made.size()], made.size() > 0)
		if made.is_empty():
			continue
		var mapped: int = 0
		for key: Variant in laid_cells:
			var at: Vector2i = key
			if laid_cells.has(Vector2i(low.x + high.x - at.x, at.y)) \
					and laid_cells.has(Vector2i(at.x,
						low.y + high.y - at.y)):
				mapped += 1
		_check("...and every one of its %d studs has its reflection in "
			% laid_cells.size() + "both directions, %d of %d"
			% [mapped, laid_cells.size()], mapped == laid_cells.size())
