## The weigh a slice at a time gives the weigh in one go's answer, to the bit,
## and gives the frame back (paceweigh, 2026-12-10).
##
##   godot --headless --path . --script src/dev/paceweigh_probe.gd
##   tools/probe.sh paceweigh_probe
##
## Without threads the status bar's weigh (Main.weigh_joints) and Check
## stability (Stability.check_paced) ran Stability.check in one frame: the
## corner shop's 797 parts held the window about 0.1 s, Orthanc's 10,101
## 2.3 s, after every edit. Now Stability.check_stepped runs the same steps
## (Stability.Weighing) a slice a frame. The bar:
## 1. twenty models (every shipped one, 75969-1 and the ambulance), each with
##    its baseplates as the floor, with and without margins: weighed in
##    slices as small as they go (every step past its time at once), the
##    report is the one Stability.check gives, every number and word;
## 2. the shop and Orthanc weighed by check_stepped over real frames: the same
##    report, more than one frame taken, and no step over 8 ms by more than
##    one part's reading (each slice's length said);
## 3. a part moved between two steps: the weighing gives up (null), as a
##    newer edit supersedes it; another model opened (the world cleared)
##    the same; a stop asked the same.
## 4. GrabDrag's reading of the joints ahead (Bodies, Balance, gear trains),
##    which without threads held the window longer still (0.7-0.9 s on the
##    shop, 5.9-7.6 s on Orthanc, after every edit), read a slice a frame
##    (GrabDrag._read_all_paced) on six models in slices as small as they go:
##    the same bodies, joints, anchors, weights, balance and gears as in one
##    go; over real 8 ms slices on the shop and Orthanc the same, each's
##    longest frame said; a part moved while it reads stops it.
extends SceneTree

const MODELS: Array[String] = ["res://models/barn_owl.ldr", "res://models/bench.ldr",
	"res://models/boat.ldr", "res://models/brickworks_mark.ldr", "res://models/car.ldr",
	"res://models/castle.ldr", "res://models/corner_shop.ldr", "res://models/house.ldr",
	"res://models/kart.ldr", "res://models/lighthouse.ldr", "res://models/orrery.ldr",
	"res://models/orthanc.ldr", "res://models/rocket.ldr", "res://models/sports_car.ldr",
	"res://models/station.ldr", "res://models/three_core_rocket.ldr", "res://models/tower.ldr",
	"res://models/tree.ldr", "res://vendor/omr/files/75969-1.mpd",
	"res://vendor/omr/files/6680-1.mpd"]
## Models whose joints GrabDrag reads ahead in section 4: the orrery's and
## 75969-1's gears and hinges, the shop and Orthanc for size.
const JOINTED: Array[String] = ["res://models/orrery.ldr", "res://models/kart.ldr",
	"res://models/corner_shop.ldr", "res://vendor/omr/files/75969-1.mpd",
	"res://vendor/omr/files/6680-1.mpd", "res://models/orthanc.ldr"]
## A slice's length may pass STEP_US by one part's reading: Orthanc's
## slowest part is under this, natively.
const OVER_BY_US := 12000

## Stability's source as it was before (pre261 634aeb3a5), class_name and all.
const BEFORE := "res://src/dev/fixtures/stability_before.gd.txt"

var _failures: int = 0
var _library: PartLibrary
var _before: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	# Stability as it was before the weigh was stepped (pre261 634aeb3a5),
	# kept as text and compiled here: what "the same answer as today" is
	# held to, not only the new code against itself.
	var text: String = FileAccess.get_file_as_string(BEFORE)
	_before = GDScript.new()
	_before.source_code = text.replace("\nclass_name Stability\n", "\n")
	if text.is_empty() or _before.reload() != OK:
		_fail("the Stability of before (%s) did not compile" % BEFORE)
		quit(1)
		return
	print("1. today's one go, in one go now and in slices as small as they go: one answer")
	for path: String in MODELS:
		var model: Array = await _open(path)
		if model.is_empty():
			_fail("%s did not open" % path.get_file())
			continue
		var world: BrickWorld = model[0]
		var builder: Builder = model[1]
		var floor: Dictionary = _baseplates(world)
		for margins: bool in [false, true]:
			var was: String = _said(_check_before(builder, floor, margins, world))
			var judge := _judge(builder, floor, margins)
			var whole: Stability.Report = judge.check(world)
			var weighing := Stability.Weighing.new(_judge(builder, floor, margins), world, true)
			while not weighing.step(1):
				pass
			var said: String = _said(whole)
			var sliced: String = _said(weighing.report)
			var line: String = "%-22s %5d parts, %s floor, %s: %d steps, %d risks, %d joints, %s g" % [
				path.get_file(), world.brick_count(), str(floor.size()),
				"margins" if margins else "no margins", weighing.steps,
				whole.risks.size() if whole != null else -1, whole.joints if whole != null else -1,
				str(snappedf(whole.total_grams, 0.01)) if whole != null else "?"]
			if whole != null and was == said and said == sliced and weighing.steps > 1:
				print("  ok    " + line)
			else:
				_fail(line + ": the reports differ\n    before: %s\n    one go: %s\n    sliced: %s" % [
					was.left(400), said.left(400), sliced.left(400)])
		if path.ends_with("corner_shop.ldr") or path.ends_with("orthanc.ldr"):
			await _over_frames(path.get_file(), world, builder, floor)
		if path.ends_with("corner_shop.ldr"):
			await _superseded(world, builder, floor)
		world.queue_free()
		builder.queue_free()
		await process_frame
	await _arrangements()
	await _joints_read()
	if _failures > 0:
		print("\npaceweigh_probe: %d FAIL" % _failures)
	else:
		print("\npaceweigh_probe: passed")
	quit(1 if _failures > 0 else 0)


## 2. check_stepped over real frames: the same report, and each step's slice.
func _over_frames(name: String, world: BrickWorld, builder: Builder, floor: Dictionary) -> void:
	var whole: Stability.Report = _judge(builder, floor, false).check(world)
	var frames: Array[int] = [0]
	var counting: Callable = func() -> void: frames[0] += 1
	process_frame.connect(counting)
	var began: int = Time.get_ticks_msec()
	var stepped: Stability.Report = await _judge(builder, floor, false).check_stepped(world)
	var took: int = Time.get_ticks_msec() - began
	process_frame.disconnect(counting)
	var line: String = "%s by check_stepped: %d frames, %d ms" % [name, frames[0], took]
	if stepped != null and _said(stepped) == _said(whole) and frames[0] > 1:
		print("  ok    " + line + ", the report one go's")
	else:
		_fail(line + ": %s" % ("null" if stepped == null else "a report of its own"))
	# With margins (Stress, Check stability): Balance weighs them a slice a
	# frame too (Balance.measure_paced), every margin the one go's and the
	# Stability of before's.
	var was: String = _said(_check_before(builder, floor, true, world))
	frames[0] = 0
	process_frame.connect(counting)
	began = Time.get_ticks_msec()
	var margined: Stability.Report = await _judge(builder, floor, true).check_stepped(world)
	took = Time.get_ticks_msec() - began
	process_frame.disconnect(counting)
	_say(margined != null and _said(margined) == _said(_judge(builder, floor, true).check(world))
		and _said(margined) == was and frames[0] > 1 and not margined.margins.is_empty(),
		"%s with margins by check_stepped: %d frames, %d ms, %d margins, before's and one go's" % [
		name, frames[0], took, margined.margins.size() if margined != null else -1])
	# Each slice timed, as the frames give them, three times: on a box at a
	# load of 80 a slice is sometimes put off the processor for tens of ms
	# (brickworks-measuring-speed), so the bar is the least of the three
	# weighings' longest slices, and every one is said.
	var longest: int = 0x7FFFFFFF
	var each := PackedStringArray()
	var weighing: Stability.Weighing
	var steps: int = 0
	for run: int in 3:
		weighing = Stability.Weighing.new(_judge(builder, floor, false), world, true)
		var most: int = 0
		var where: int = -1
		steps = 0
		while true:
			var phase: int = weighing._phase
			var at: int = Time.get_ticks_usec()
			var finished: bool = weighing.step(at + Stability.STEP_US)
			var slice: int = Time.get_ticks_usec() - at
			if slice > most:
				most = slice
				where = phase
			steps += 1
			if finished:
				break
		longest = mini(longest, most)
		each.append("%.1f (phase %d)" % [most / 1000.0, where])
	var phases := PackedStringArray()
	for n: int in weighing.longest_us.size():
		phases.append("%s %.1f" % [Stability.Weighing.PHASE_LAPS[n], weighing.longest_us[n] / 1000.0])
	line = "%s in %d slices of %d ms: the longest of three runs %s ms; the last's each phase's: %s" % [
		name, steps, Stability.STEP_US / 1000, ", ".join(each), ", ".join(phases)]
	if longest <= Stability.STEP_US + OVER_BY_US and _said(weighing.report) == _said(whole):
		print("  ok    " + line)
	else:
		_fail(line)


## 1b. Models that do not stand (an arm, a slab on one 1x1, a tall thin
## tower, each tipping, leaning or top-heavy), so every risk the courses and
## the tipping find is compared too, not only "it stands".
func _arrangements() -> void:
	print("\n1b. what does not stand, in slices and in one go:")
	var arm: Array = [["3001", Vector3(0, 24, 0)]]
	for i: int in 7:
		arm.append(["3001", Vector3(40.0 + i * 40.0, 48 + i * 24, 0)])
	var slab: Array = [["3005", Vector3(0, 24, 0)]]
	for i: int in 9:
		slab.append(["3001", Vector3(0, 48 + i * 24, 0)])
	var tower: Array = []
	for i: int in 40:
		tower.append(["3005", Vector3(0, 24 + i * 24, 0)])
	tower.append(["3001", Vector3(30, 24 + 40 * 24, 0)])
	for case: Array in [["an arm of eight 2 x 4s", arm], ["a slab on one 1 x 1", slab],
			["a tower of forty 1 x 1s", tower]]:
		var world := BrickWorld.new()
		world.library = _library
		get_root().add_child(world)
		var builder := Builder.new()
		builder.world = world
		builder.library = _library
		get_root().add_child(builder)
		await process_frame
		for one: Array in case[1]:
			var at := Transform3D(Basis.IDENTITY, one[1])
			var id: int = world.add_brick(one[0], 4, at)
			if id != 0:
				builder.register(id, one[0], at)
		for margins: bool in [false, true]:
			var was: String = _said(_check_before(builder, {}, margins, world))
			var whole: Stability.Report = _judge(builder, {}, margins).check(world)
			var weighing := Stability.Weighing.new(_judge(builder, {}, margins), world, true)
			while not weighing.step(1):
				pass
			var kinds := PackedStringArray()
			for risk: Stability.Risk in whole.risks:
				kinds.append(risk.kind)
			_say(not whole.risks.is_empty() and was == _said(whole) and _said(whole) == _said(weighing.report)
				and weighing.steps > 1, "%s, %s: %d steps, the same %d risks as before (%s)" % [case[0],
				"margins" if margins else "no margins", weighing.steps, whole.risks.size(),
				", ".join(kinds)])
		world.queue_free()
		builder.queue_free()
		await process_frame


## 4. GrabDrag's joints read ahead a slice a frame (its reading where there
## are no threads, GrabDrag._read_paced): the bodies, the balance and the gear
## trains GrabDrag._read_all reads in one go, in slices as small as they go;
## with real 8 ms slices, no frame's share past 8 ms by more than one piece
## the reading does not cut (said, each the longest); and a part moved while
## it reads stops it.
func _joints_read() -> void:
	print("\n4. the joints read ahead a slice a frame, and in one go: one reading")
	for path: String in JOINTED:
		var model: Array = await _open(path)
		if model.is_empty():
			_fail("%s did not open" % path.get_file())
			continue
		var world: BrickWorld = model[0]
		var builder: Builder = model[1]
		var floor: Dictionary = _baseplates(world)
		var whole: Array = GrabDrag._read_all(world, _library, builder.lattice, floor, {})
		FramePace.slice_us_for_probe = 1
		# With no screen Godot sleeps each frame out (a window that cannot
		# draw waits OS.low_processor_usage_mode_sleep_usec, 6,900 us):
		# Orthanc's 218,196 slices slept 25 minutes, past the nightly's
		# 1,200 s, at 7 % of a core (nightred1230). The same slices and
		# frames, unslept.
		var slept: int = OS.low_processor_usage_mode_sleep_usec
		OS.low_processor_usage_mode_sleep_usec = 0
		var frames: Array[int] = [0]
		var counting: Callable = func() -> void: frames[0] += 1
		process_frame.connect(counting)
		var stop := WorkerTasks.Stop.new()
		var sliced: Array = await GrabDrag._read_all_paced(world, _library, builder.lattice, floor, {},
			stop, ModelPace.new(world, builder.lattice, stop, &"grab.read"))
		process_frame.disconnect(counting)
		OS.low_processor_usage_mode_sleep_usec = slept
		FramePace.slice_us_for_probe = 0
		var said: String = _read_said(whole)
		_say(sliced[0] != null and said == _read_said(sliced) and frames[0] > 2,
			"%-22s %5d parts: %d frames, %s" % [path.get_file(), world.brick_count(), frames[0],
			(whole[0] as Bodies).summary().split(" (")[0]])
		if path.ends_with("corner_shop.ldr") or path.ends_with("orthanc.ldr"):
			await _joints_over_frames(path.get_file(), world, builder, floor, said)
		if path.ends_with("corner_shop.ldr"):
			stop = WorkerTasks.Stop.new()
			var reading: Array = [null]
			var pace := ModelPace.new(world, builder.lattice, stop, &"grab.read")
			var reader: Callable = func() -> void:
				reading[0] = await GrabDrag._read_all_paced(world, _library, builder.lattice, floor,
					{}, stop, pace)
			reader.call()
			await process_frame
			await process_frame
			var moving: BrickWorld.Brick = world.bricks()[world.bricks().size() / 2]
			var was: Transform3D = moving.transform
			world.move_brick(moving.id, Transform3D(was.basis, was.origin + Vector3(0, 0, 20)))
			for n: int in 200:
				if reading[0] != null:
					break
				await process_frame
			_say(reading[0] != null and reading[0][0] == null and stop.asked(),
				"a part moved while the joints are read: it stops, nothing read kept")
			world.move_brick(moving.id, was)
		world.queue_free()
		builder.queue_free()
		await process_frame


## The joints read with real 8 ms slices over frames: the same reading, and
## each frame's share of it.
func _joints_over_frames(name: String, world: BrickWorld, builder: Builder, floor: Dictionary,
		said: String) -> void:
	var longest: Array[int] = [0, 0]
	var at: Array[int] = [Time.get_ticks_usec()]
	var timing: Callable = func() -> void:
		var now: int = Time.get_ticks_usec()
		longest[0] = maxi(longest[0], now - at[0])
		longest[1] += 1
		at[0] = now
	process_frame.connect(timing)
	var stop := WorkerTasks.Stop.new()
	at[0] = Time.get_ticks_usec()
	var read: Array = await GrabDrag._read_all_paced(world, _library, builder.lattice, floor, {},
		stop, ModelPace.new(world, builder.lattice, stop, &"grab.read"))
	process_frame.disconnect(timing)
	print("  %s: read in %d frames of 8 ms slices, the longest frame %.1f ms" % [name, longest[1],
		longest[0] / 1000.0])
	_say(read[0] != null and _read_said(read) == said, "%s: the same reading over real frames" % name)


## Every body, joint, anchor and weight GrabDrag's reading holds, the balance
## it prepared weighed as the model stands, and whether it found gear trains.
func _read_said(read: Array) -> String:
	if read.is_empty() or read[0] == null:
		return "null"
	var bodies: Bodies = read[0]
	var out := PackedStringArray()
	for table: Dictionary in [bodies.body_of, bodies.anchors, bodies.parent_of, bodies.grams,
			bodies.flexible, bodies.pressed_on]:
		var keys: Array = table.keys()
		keys.sort()
		var row := PackedStringArray()
		for key: Variant in keys:
			row.append("%s:%s" % [str(key), var_to_str(table[key])])
		out.append(",".join(row))
	for link: Bodies.Link in bodies.links:
		out.append("%d|%d|%s|%s|%s|%s|%s|%s" % [link.a, link.b, link.kind, var_to_str(link.point),
			var_to_str(link.axis), str(link.holds), var_to_str(link.detent), var_to_str(link.slide)])
	out.append("closing %d rests %d" % [bodies.closing.size(), bodies.rests.size()])
	var judge: Balance = read[1]
	if judge != null:
		var stands: Balance.Report = judge.weigh_pose({})
		out.append("balance %s %s %s %s" % [var_to_str(stands.margin), var_to_str(stands.centre),
			str(stands.edge), var_to_str(stands.support)])
		for one: Balance.JointLoad in stands.joints:
			out.append("j%d %s %s" % [one.beyond, var_to_str(one.ratio), var_to_str(one.grams)])
	else:
		out.append("no balance")
	out.append("gears %s" % str(read[2] != null))
	return "\n".join(out)


## 3. A change between steps, another model, a stop: given up, null.
func _superseded(world: BrickWorld, builder: Builder, floor: Dictionary) -> void:
	print("\n3. given up when what it reads changes:")
	var weighing := Stability.Weighing.new(_judge(builder, floor, false), world, true)
	weighing.step(1)
	var moving: BrickWorld.Brick = world.bricks()[world.bricks().size() / 2]
	var was: Transform3D = moving.transform
	world.move_brick(moving.id, Transform3D(was.basis, was.origin + Vector3(0, 0, 20)))
	while not weighing.step(1):
		pass
	_say(weighing.report == null, "a part moved between two steps: null")
	world.move_brick(moving.id, was)
	var stopping := _judge(builder, floor, false)
	weighing = Stability.Weighing.new(stopping, world, true)
	weighing.step(1)
	stopping.stopped = true
	while not weighing.step(1):
		pass
	_say(weighing.report == null, "a stop asked between two steps: null")
	# Unwatched (check(), a worker's copy), nothing is read between steps.
	weighing = Stability.Weighing.new(_judge(builder, floor, false), world)
	_say(weighing.step(0) and weighing.report != null and weighing.steps == 1,
		"one go: done in one step")


## [param world] weighed by the Stability of before, set as [method _judge] sets one.
func _check_before(builder: Builder, floor: Dictionary, margins: bool, world: BrickWorld) -> Variant:
	var old: Object = _before.new()
	old.set("library", _library)
	old.set("lattice", builder.lattice)
	old.set("floor_ids", floor.duplicate())
	old.set("with_margins", margins)
	return old.call("check", world)


func _judge(builder: Builder, floor: Dictionary, margins: bool) -> Stability:
	var judge := Stability.new()
	judge.library = _library
	judge.lattice = builder.lattice
	judge.floor_ids = floor.duplicate()
	judge.with_margins = margins
	return judge


## The model's baseplates, as a model opened on one has them for its floor.
func _baseplates(world: BrickWorld) -> Dictionary:
	var floor: Dictionary = {}
	for item: Variant in world.bricks():
		var brick: BrickWorld.Brick = item
		var info: PartLibrary.PartInfo = _library.parts.get(brick.part_id)
		if info != null and "baseplate" in info.name.to_lower():
			floor[brick.id] = true
	return floor


## [world, builder] with [param path]'s parts put down, or [] when it read none.
func _open(path: String) -> Array:
	var ldr: LdrModel = LdrModel.load_file(path)
	if ldr == null:
		return []
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	await process_frame
	for piece: LdrModel.Placement in ldr.flatten():
		var part_id: String = piece.part_id.to_lower().trim_suffix(".dat")
		if _library.mesh_for(part_id) == null:
			continue
		var id: int = world.add_brick(part_id, piece.color_code, piece.transform)
		if id != 0:
			builder.register(id, part_id, piece.transform)
	if world.brick_count() == 0:
		world.queue_free()
		builder.queue_free()
		return []
	return [world, builder]


## Every number and word of [param report], to compare two exactly: a
## Stability.Report, or the Stability of before's own Report.
func _said(report: Variant) -> String:
	if report == null:
		return "null"
	var out := PackedStringArray()
	out.append("g=%s joints=%d" % [var_to_str(report.total_grams), report.joints])
	for risk: Variant in report.risks:
		out.append("%d|%s|%s|%s|%d|%s|%s|%s" % [risk.brick_id, risk.kind, var_to_str(risk.margin),
			var_to_str(risk.carrying_grams), risk.studs, var_to_str(risk.past), risk.edge, risk.message])
	out.append("weakest=%s" % (str(report.weakest.brick_id) + report.weakest.kind
		if report.weakest != null else "none"))
	var ids: Array = report.margins.keys()
	ids.sort()
	for id: Variant in ids:
		var one: Balance.JointLoad = report.margins[id]
		out.append("m%s=%s/%s" % [str(id), var_to_str(one.ratio), var_to_str(one.grams)])
	var held: Array = report.held.keys()
	held.sort()
	for id: Variant in held:
		out.append("h%s=%s" % [str(id), str(report.held[id])])
	out.append("tipping=%s" % var_to_str(report.tipping))
	return "\n".join(out)


func _say(passed: bool, line: String) -> void:
	if passed:
		print("  ok    " + line)
	else:
		_fail(line)


func _fail(line: String) -> void:
	_failures += 1
	print("  FAIL  " + line)
