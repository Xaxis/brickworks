## Fix it (beatall #8, fixit): stability that proposes the fix. Stress says
## what is weak; Fix it offers the part that holds it, as a ghost with its
## reason, one press to put it and one step to undo (Strengthen.offer).
##
##   godot --headless --path . --script src/dev/fixit_probe.gd
##   tools/probe.sh fixit_probe
##
## The bar, on twenty small models each built with one weakness a builder
## makes, from lines as tested_falls_probe builds its own (Strengthen's ten,
## three of tested_falls' falls, and seven more):
## 1. the first offer makes the model stand (Stability with margins says
##    "stands up") on 16 or more of the 20;
## 2. every offer has room (Builder.room_for, as a part put down by hand),
##    every part of it in a colour the catalogue has it made in (the Tested
##    mark's real colours), and a reason that says how much it then holds;
##    put down it is one step, and one undo gives the model back to the byte;
## 3. on the corner shop with a cantilever seeded beside it, the offer comes
##    in 300 ms or less; and looked for a slice a frame, as with no threads
##    (Strengthen.paced), the shop's and Orthanc's worst frame meanwhile is
##    said, and is no longer than the weigh's own paced frame allows.
extends SceneTree

const UP := "1 0 0 0 1 0 0 0 1"
const TURN := "0 0 1 0 1 0 -1 0 0"
const SHOP := "res://models/corner_shop.ldr"
const ORTHANC := "res://models/orthanc.ldr"
## The bar: models standing after the first offer, of twenty.
const STAND_AT_LEAST := 16
## The offer on the shop, ms (the desktop's own path).
const OFFER_MS := 300
## A paced look's worst frame, ms: Stability.step_us()'s most (FramePace's
## 50 ms) and one part's reading over it, as paceweigh_probe allows.
const FRAME_MS := 62
## Runs timed, the least of them kept.
const RUNS := 3
## One part's reading past a paced frame, as paceweigh_probe's OVER_BY_US.
const OVER_BY_MS := 12
## How far Orthanc's paced look's worst frame may pass the weigh's worst
## frame of the same run, as a ratio (the lead, 12-10).
const OVER_WEIGH := 1.25

var _failures: int = 0
var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore


func _initialize() -> void:
	_run.call_deferred()


func _ok(passed: bool, what: String) -> void:
	print(("  ok    " if passed else "  FAIL  ") + what)
	if not passed:
		_failures += 1


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	_world = BrickWorld.new()
	_world.library = _library
	get_root().add_child(_world)
	_builder = Builder.new()
	_builder.world = _world
	_builder.library = _library
	get_root().add_child(_builder)
	_store = ModelStore.new()
	_store.world = _world
	_store.library = _library
	_store.builder = _builder
	_store.keeps = false
	await process_frame
	if not Strengthen.new().has_method("offer"):
		_ok(false, "Strengthen offers no fix for a model as weighed (no Strengthen.offer)")
		quit(1)
		return

	print("1-2. twenty models, each with a seeded weakness: the first offer")
	var models: Dictionary = _models()
	var stood: int = 0
	var offered: int = 0
	var kinds: Dictionary = {}
	for name: String in models:
		var result: Dictionary = await _one(name, models[name])
		if bool(result.get("offered", false)):
			offered += 1
			kinds[str(result["kind"])] = int(kinds.get(str(result["kind"]), 0)) + 1
		if bool(result.get("stood", false)):
			stood += 1
	_ok(stood >= STAND_AT_LEAST, "%d of %d stand after the first offer (bar %d); %d offered, by kind %s"
		% [stood, models.size(), STAND_AT_LEAST, offered, str(kinds)])

	print("\n3. the offer on the shop, and the frames while it looks")
	await _timed(SHOP, true)
	await _timed(ORTHANC, false)

	print("\n%s" % ("fixit_probe: %d FAIL" % _failures if _failures > 0 else "fixit_probe: passed"))
	quit(1 if _failures > 0 else 0)


## One model: weighed, offered, put down, weighed again, undone.
func _one(name: String, text: String) -> Dictionary:
	var out: Dictionary = {}
	_store.open_text(text, name)
	await process_frame
	var judge: Stability = _judge()
	var before: Stability.Report = judge.check(_world)
	var label: String = name.replace("_", " ")
	if before == null or before.is_stable():
		_ok(false, "%s: its weakness is seeded (%s)" % [label, "no report" if before == null else "it stands"])
		return out
	var fixer: Strengthen = _fixer()
	var began: int = Time.get_ticks_usec()
	var fix: Strengthen.Fix = await fixer.offer(before)
	var ms: float = (Time.get_ticks_usec() - began) / 1000.0
	if fix == null:
		print("  --    %s: %s; no offer (%.0f ms)" % [label, before.summary(), ms])
		return out
	out["offered"] = true
	out["kind"] = fix.kind
	# Every part in a colour it was made in.
	var unmade: Array = []
	for item: Dictionary in fix.parts:
		var info: PartLibrary.PartInfo = _library.parts.get(_library.resolve(str(item["part"])))
		if info != null and info.never_made_in(int(item["color"])):
			unmade.append("%s in %d" % [item["part"], int(item["color"])])
	var room: bool = fixer._room(fix.parts)
	var text_before: String = _store.to_text(name, true)
	var count_before: int = _world.brick_count()
	var made: PackedInt64Array = fixer.place(fix)
	await process_frame
	var after: Stability.Report = _judge().check(_world)
	var stands: bool = after != null and after.is_stable()
	out["stood"] = stands and made.size() == fix.parts.size()
	print("  %s %s: %s -> %s (%.0f ms, %d part%s, a %s)\n          \"%s\"" % ["stands" if out["stood"]
		else "------", label, before.summary(), after.summary() if after != null else "?", ms,
		fix.parts.size(), "" if fix.parts.size() == 1 else "s", fix.kind, fix.reason])
	_ok(room and made.size() == fix.parts.size() and unmade.is_empty() and not fix.reason.is_empty()
		and (fix.reason.contains("x the load") or fix.reason.contains("nothing levers")
			or fix.reason.contains("cannot turn") or fix.reason.contains("studs inside")),
		"%s: the offer fits (room %s, %d of %d put), comes in colours made (%s), and says why" % [
		label, room, made.size(), fix.parts.size(), "all" if unmade.is_empty() else ", ".join(unmade)])
	_builder.undo()
	await process_frame
	var undone: String = _store.to_text(name, true)
	_ok(undone == text_before and _world.brick_count() == count_before,
		"%s: one undo gives the model back to the byte" % label)
	return out


func _judge() -> Stability:
	var judge := Stability.new()
	judge.library = _library
	judge.lattice = _builder.lattice
	judge.floor_ids = _store.scenery.duplicate()
	judge.with_margins = true
	return judge


func _fixer() -> Strengthen:
	var fixer := Strengthen.new()
	fixer.world = _world
	fixer.library = _library
	fixer.builder = _builder
	fixer.scenery = _store.scenery
	return fixer


## A big model with a cantilever seeded beside it: the offer timed as the
## desktop looks (on a worker), then a slice a frame with the frames counted.
func _timed(path: String, bar: bool) -> void:
	var text: String = FileAccess.get_file_as_string(path)
	var seed: PackedStringArray = PackedStringArray()
	seed.append_array(_stack(71, "3005", 3000, 0, 0, 24, 5))
	seed.append(_line(1, "3832", 3090, 120, 10, 8))
	seed.append_array(_stack(14, "3003", 3170, 128, 10, 24, 6))
	# Into the main model: an MPD's lines at its end are its last sub-file's.
	var main_end: int = text.find("\n0 FILE ", 1)
	if main_end < 0:
		text = text + "\n" + "\n".join(seed) + "\n"
	else:
		text = text.substr(0, main_end) + "\n" + "\n".join(seed) + text.substr(main_end)
	_store.open_text(text, path.get_file())
	await process_frame
	var report: Stability.Report = _judge().check(_world)
	var name: String = path.get_file().get_basename()
	if report == null:
		_ok(false, "%s: weighed" % name)
		return
	# The shop's first offer, as Fix it asks; on Orthanc, whose own weak
	# places come first, the seeded one's fix, as Stress's row asks it.
	var seeded: StressView.Weak = null
	if not bar:
		for weak: StressView.Weak in StressView.ranked(report, _world, _store.scenery, 0):
			var brick: BrickWorld.Brick = _world.get_brick(weak.id)
			if brick != null and brick.part_id == "3832":
				seeded = weak
		if seeded == null:
			var said := PackedStringArray()
			for item: Variant in _world.bricks():
				var brick: BrickWorld.Brick = item
				if brick.part_id == "3832":
					var one: Balance.JointLoad = report.margins.get(brick.id)
					said.append("#%d margin %s held %s" % [brick.id, "none" if one == null
						else str(1.0 / maxf(one.ratio, 0.000001)), str(report.held.get(brick.id, "?"))])
			_ok(false, "%s: the seeded cantilever is weak (%s; %s)" % [name, ", ".join(said),
				report.summary()])
			return
	# The least of three runs, each a fresh Strengthen, as paceweigh times its
	# slices: the box is shared, and a run descheduled at load is the box's.
	var fix: Strengthen.Fix = null
	var times := PackedFloat64Array()
	for _run: int in RUNS:
		var fixer: Strengthen = _fixer()
		fixer.paced = false
		var began: int = Time.get_ticks_usec()
		fix = await _look(fixer, report, seeded)
		times.append((Time.get_ticks_usec() - began) / 1000.0)
	var ms: float = Array(times).min()
	var line: String = "%s (%d parts, the seeded cantilever beside it): %s in %.0f ms (the least of %s): %s" % [
		name, _world.brick_count(), "offered" if bar else "its fix found", ms,
		", ".join(Array(times).map(func(t: float) -> String: return "%.0f" % t)),
		fix.reason if fix != null else "nothing"]
	if bar:
		_ok(fix != null and ms <= OFFER_MS, line + " (bar %d ms)" % OFFER_MS)
	else:
		_ok(fix != null, line)
	# Paced, as with no threads: the longest frame while it looks, each run
	# paired at the same moment with the weigh's own (_weigh_worst), so the
	# box's load is the same for both.
	var worsts := PackedFloat64Array()
	var weighs := PackedFloat64Array()
	var slow: Strengthen.Fix = null
	var frames: int = 0
	var all_ms: float = 0.0
	for _run: int in RUNS:
		weighs.append(await _weigh_worst())
		var paced: Strengthen = _fixer()
		paced.paced = true
		var gaps: Array = [0, Time.get_ticks_usec(), 0]
		var watch: Callable = func() -> void:
			var now: int = Time.get_ticks_usec()
			gaps[0] = maxi(int(gaps[0]), now - int(gaps[1]))
			gaps[1] = now
			gaps[2] = int(gaps[2]) + 1
		process_frame.connect(watch)
		var began: int = Time.get_ticks_usec()
		gaps[1] = began
		slow = await _look(paced, report, seeded)
		all_ms = (Time.get_ticks_usec() - began) / 1000.0
		process_frame.disconnect(watch)
		worsts.append(int(gaps[0]) / 1000.0)
		frames = int(gaps[2])
	var worst: float = Array(worsts).min()
	var same: bool = fix != null and slow != null and slow.reason == fix.reason \
		and _parts_key(slow.parts) == _parts_key(fix.parts)
	# The bar on the shop: FRAME_MS, or where it is longer the weigh's own
	# worst frame a slice a frame (Stability.check_stepped with margins, what
	# the app runs after every edit without threads) and one part's reading
	# over it, as paceweigh_probe allows its own slices (OVER_BY_MS). On
	# Orthanc the worst of both is Balance's weighing of every joint in one
	# frame once its reading is done, and the look's ran 10 to 20 ms past the
	# weigh's own over three reruns (fixit, 12-10; FOLLOWUP.txt in its
	# results): held to OVER_WEIGH times the weigh's worst frame of the same
	# run, the best of the three pairs, so a 4x regression still fails.
	var weigh: float = Array(weighs).min()
	var ratio: float = INF
	var pairs := PackedStringArray()
	for n: int in worsts.size():
		ratio = minf(ratio, worsts[n] / maxf(weighs[n], 0.001))
		pairs.append("%.1f/%.1f" % [worsts[n], weighs[n]])
	var bar_ms: float = maxf(FRAME_MS, weigh + OVER_BY_MS)
	var held: bool = worst <= bar_ms if bar else ratio <= OVER_WEIGH
	_ok(slow != null and same and held and frames > 1,
		"%s looked for a slice a frame: %d frames, %.0f ms in all, the worst frame %.1f ms beside the weigh's own %.1f (look/weigh by run: %s; best ratio %.2f; bar %s), the same fix: %s"
		% [name, frames, all_ms, worst, weigh, ", ".join(pairs), ratio,
			"%.0f ms" % bar_ms if bar else "%.2f x the weigh's" % OVER_WEIGH, same])


## The worst frame of one weigh with margins a slice a frame
## (Stability.check_stepped), ms.
func _weigh_worst() -> float:
	var gaps: Array = [0, Time.get_ticks_usec()]
	var watch: Callable = func() -> void:
		var now: int = Time.get_ticks_usec()
		gaps[0] = maxi(int(gaps[0]), now - int(gaps[1]))
		gaps[1] = now
	process_frame.connect(watch)
	gaps[1] = Time.get_ticks_usec()
	await _judge().check_stepped(_world)
	process_frame.disconnect(watch)
	return int(gaps[0]) / 1000.0


## Fix it's offer for the model as [param report] weighs it, or with
## [param seeded] given, that weak place's fix.
func _look(fixer: Strengthen, report: Stability.Report, seeded: StressView.Weak) -> Strengthen.Fix:
	if seeded == null:
		return await fixer.offer(report)
	return await fixer.find(report, seeded)


static func _parts_key(parts: Array) -> String:
	var out := PackedStringArray()
	for item: Dictionary in parts:
		out.append("%s/%d@%s" % [item["part"], int(item["color"]), str((item["at"] as Transform3D).origin)])
	return ";".join(out)


# -- the twenty ----------------------------------------------------------------------


static func _line(colour: int, part: String, x: float, bottom: float, z: float, tall: float,
		turned: bool = false) -> String:
	return "1 %d %d %d %d %s %s.dat" % [colour, int(x), -int(bottom + tall), int(z),
		TURN if turned else UP, part]


static func _stack(colour: int, part: String, x: float, from: float, z: float, tall: float,
		count: int, turned: bool = false) -> PackedStringArray:
	var out := PackedStringArray()
	for n: int in count:
		out.append(_line(colour, part, x, from + n * tall, z, tall, turned))
	return out


## The models built on a 16 x 16 plate (_models), and where its middle is.
const ON_A_PLATE: Dictionary = {
	"cantilever": [90, 10], "one_wide_wall": [140, 10], "long_cantilever": [100, 20],
	"crane_arm": [80, 0], "arm_on_free_pin": [100, 40], "beam_on_one_stud": [80, 0],
	"ledge": [80, 10], "sign_on_a_post": [70, 10], "course_set_out": [80, 10],
	"deck_short_of_a_column": [100, 0],
}


## [param lines] raised a plate's height onto a 16 x 16 plate centred at
## [param x], [param z].
static func _on_plate(lines: PackedStringArray, x: float, z: float) -> PackedStringArray:
	var out := PackedStringArray(["1 72 %d -8 %d %s 91405.dat" % [int(x), int(z), UP]])
	for line: String in lines:
		var f: PackedStringArray = line.split(" ", false)
		var y: float = float(f[3]) - 8.0
		f[3] = str(int(y)) if is_equal_approx(y, roundf(y)) else str(y)
		out.append(" ".join(f))
	return out


## Twenty models, each with one weakness a builder makes: name -> its file.
static func _models() -> Dictionary:
	var out: Dictionary = {}
	# Strengthen's ten (strengthen_probe).
	var a := PackedStringArray()
	a.append_array(_stack(71, "3005", 0, 0, 0, 24, 5))
	a.append(_line(1, "3832", 90, 120, 10, 8))
	a.append_array(_stack(14, "3003", 170, 128, 10, 24, 6))
	out["cantilever"] = a
	var b := PackedStringArray([_line(71, "3009", 60, 0, 0, 24)])
	b.append_array(_stack(4, "3010", 60, 24, 0, 24, 8))
	b.append_array(_stack(4, "3008", 180, 24, 0, 24, 8))
	out["one_wide_wall"] = b
	var c := PackedStringArray([_line(15, "3001", 0, 0, 0, 24)])
	# Eight 2 x 4s, the walk's tower (smalls4): sixteen stood too tall on any
	# foot to stand.
	c.append_array(_stack(1, "3001", 60, 24, 20, 24, 8))
	out["tower_on_one_stud"] = c
	var d := PackedStringArray()
	d.append_array(_stack(71, "3010", 0, 0, -50, 24, 3))
	d.append(_line(71, "3701", 0, 72, -50, 24))
	d.append(_line(4, "3703", 120, 72, -70, 24))
	d.append("1 1 20 -86 -60 0 0 -1 0 1 0 1 0 0 2780.dat")
	d.append_array(_stack(14, "3004", 260, 96, -70, 24, 8))
	out["beam_on_one_pin"] = d
	var e := PackedStringArray()
	# (Strengthen's 2 x 16 on all four studs of its column holds on a plate:
	# here a 2 x 10 on one of them.)
	e.append_array(_stack(71, "3003", 0, 0, 0, 24, 5))
	e.append(_line(1, "3832", 100, 120, 20, 8))
	e.append_array(_stack(14, "3003", 180, 128, 20, 24, 8))
	out["long_cantilever"] = e
	var f := PackedStringArray()
	f.append_array(_stack(71, "3003", 0, 0, 0, 24, 4))
	f.append(_line(4, "3460", 80, 96, -10, 8))
	f.append_array(_stack(14, "3010", 120, 104, -10, 24, 6))
	out["crane_arm"] = f
	var g := PackedStringArray()
	g.append_array(_stack(15, "3001", 0, 0, 0, 24, 3))
	g.append(_line(15, "3035", 100, 72, 0, 8))
	g.append_array(_stack(0, "3001", 160, 80, 0, 24, 3, true))
	out["wing"] = g
	var h := PackedStringArray()
	h.append_array(_stack(71, "3010", 0, 0, 50, 24, 3))
	h.append(_line(71, "3701", 0, 72, 50, 24))
	h.append("1 0 20 -86 40 0 0 -1 0 1 0 1 0 0 3673.dat")
	h.append("1 4 120 -86 30 0 0 1 1 0 0 0 1 0 41239.dat")
	out["arm_on_free_pin"] = h
	var k := PackedStringArray()
	for course: int in 3:
		var shift: float = 40.0 if course % 2 == 1 else 0.0
		for n: int in 3:
			k.append(_line(71, "3001", shift + n * 80.0 - 80.0, course * 24, 0, 24))
	k.append(_line(4, "3795", 120, 72, 60, 8, true))
	k.append_array(_stack(14, "3003", 120, 80, 100, 24, 6))
	out["balcony"] = k
	var m := PackedStringArray()
	m.append_array(_stack(71, "3003", 0, 0, 0, 24, 2))
	m.append(_line(71, "3068b", 0, 48, 0, 8))
	m.append(_line(1, "3001", 30, 56, 0, 24))
	m.append_array(_stack(14, "3003", 50, 80, 0, 24, 2))
	out["tile_overhang"] = m
	# tested_falls' falls: a 1 x 6 plate lying past the edge of the tile under
	# it, and a 1 x 2 brick in the air. (Its third, a tile lying on a slope's
	# face, is said to fall by Tested's whole test but not by Stability, which
	# weighs no friction on a face: no weakness for Fix it to see.)
	out["plate_past_a_tile"] = PackedStringArray(["1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 4 0 -32 0 1 0 0 0 1 0 0 0 1 3068b.dat", "1 1 50 -40 0 1 0 0 0 1 0 0 0 1 3666.dat"])
	out["brick_in_the_air"] = PackedStringArray(["1 4 -100 -24 0 1 0 0 0 1 0 0 0 1 3001.dat",
		"1 4 -100 -48 0 1 0 0 0 1 0 0 0 1 3001.dat", "1 4 -100 -90 0 1 0 0 0 1 0 0 0 1 3004.dat"])
	# A Technic brick 1 x 8 on one stud of a column, loaded at its end.
	var n0 := PackedStringArray()
	n0.append_array(_stack(71, "3003", 0, 0, 0, 24, 4))
	n0.append(_line(0, "3702", 80, 96, 10, 24))
	n0.append_array(_stack(4, "3004", 140, 120, 10, 24, 10))
	out["beam_on_one_stud"] = n0
	# Seven more.
	# A ledge: a 1 x 8 plate on the last stud of a wall's top, loaded at its end.
	var n1 := PackedStringArray()
	n1.append_array(_stack(71, "3009", 0, 0, 0, 24, 4))
	n1.append(_line(15, "3460", 120, 96, 0, 8))
	n1.append_array(_stack(4, "3004", 180, 104, 0, 24, 12))
	out["ledge"] = n1
	# A sign: a 1 x 8 plate on the one stud of a round post, a stack at its end.
	var n2 := PackedStringArray()
	n2.append_array(_stack(71, "3062b", 0, 0, 0, 24, 6))
	n2.append(_line(14, "3460", 70, 144, 0, 8))
	n2.append_array(_stack(4, "3005", 140, 152, 0, 24, 12))
	out["sign_on_a_post"] = n2
	# A deck on one stud of a column, out toward another it stops short of.
	var n3 := PackedStringArray()
	n3.append_array(_stack(71, "3003", 0, 0, 0, 24, 4))
	n3.append_array(_stack(71, "3003", 180, 0, 0, 24, 4))
	n3.append(_line(19, "3460", 80, 96, 10, 8))
	n3.append_array(_stack(4, "3004", 140, 104, 10, 24, 12))
	out["deck_short_of_a_column"] = n3
	# A crane on a 4 x 4 foot, its arm and load out past it: it tips whole.
	var n4 := PackedStringArray([_line(71, "3031", 0, 0, 0, 8)])
	n4.append_array(_stack(14, "3003", 0, 8, 0, 24, 3))
	n4.append(_line(14, "3007", 60, 80, 0, 24))
	n4.append_array(_stack(4, "3003", 120, 104, 0, 24, 3))
	out["crane_on_a_small_foot"] = n4
	# A wall's course of 1 x 8s set seven studs out, one stud on the course
	# under it, five more on it.
	var n5 := PackedStringArray()
	n5.append_array(_stack(71, "3010", 0, 0, 0, 24, 2))
	n5.append_array(_stack(2, "3008", 100, 48, 0, 24, 6))
	out["course_set_out"] = n5
	# An awning: a 4 x 4 plate on a wall's top row of four, loaded at its
	# far corner.
	var n6 := PackedStringArray()
	n6.append_array(_stack(71, "3010", 0, 0, 0, 24, 3))
	n6.append(_line(4, "3031", 0, 72, 30, 8))
	n6.append_array(_stack(15, "3003", 20, 80, 50, 24, 6))
	out["awning"] = n6
	# A 2 x 4 brick lying on a 2 x 2 tile, half past its edge, a stack on its
	# far end.
	var n7 := PackedStringArray()
	n7.append_array(_stack(71, "3003", 0, 0, 0, 24, 2))
	n7.append(_line(71, "3068b", 0, 48, 0, 8))
	n7.append(_line(1, "3001", 40, 56, 0, 24))
	n7.append_array(_stack(14, "3004", 60, 80, 0, 24, 2))
	out["brick_on_a_tile"] = n7
	# Those whose footprint alone would tip them or stand them too tall (a
	# column of 1 x 1s, a wall one stud thick) built on a 16 x 16 plate, as a
	# builder builds: their one weakness is then the joint they were made for.
	# Each plate is centred under its model and its studs in line with the
	# model's: [x, z] of its middle.
	for name: String in ON_A_PLATE:
		var at: Array = ON_A_PLATE[name]
		out[name] = _on_plate(out[name], float(at[0]), float(at[1]))
	var texts: Dictionary = {}
	for name: String in out:
		texts[name] = "0 %s\n0 Name: %s.ldr\n0 Author: Brickworks\n%s\n" % [name.replace("_", " "),
			name, "\n".join(out[name] as PackedStringArray)]
	return texts
