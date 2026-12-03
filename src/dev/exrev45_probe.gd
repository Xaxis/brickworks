## exrev45: attacks on snot45's Exact.own, which puts back holes a part's labels miss (f79af7e9f).
##
##   godot --headless --path . --script src/dev/exrev45_probe.gd
##
## Runs unchanged on pre261 (it names no new method), so the two trees can be run side by side.
## For each part of each attack class:
##   A. its exact connectors as loaded (through Exact.own) against the file's own (Exact.parse): the holes put back,
##      where (LDraw frame), and its top studs with no connector below them (the cells the rule asks of);
##   B. a hand build through the studio's check (Assistant._check, as review_model and the studio say it): the part
##      held to the bare floor by a column of 1 x 1 bricks under one labelled hole, and a 1 x 1 plate hanging under
##      a cell by its stud alone. Under each cell the rule asks of (or, with none, under one labelled hole), the
##      check's words and whether it holds the plate. Real LEGO holds it only where the part grips a stud there:
##      TRUTH says so per part, and a verdict against it FAILs.
## Ends "exrev45 probe: N passed, M failed".
extends SceneTree

var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _assistant: Assistant
var _store: ModelStore
var _passed: int = 0
var _failed: int = 0

## class, parts.
const CLASSES: Array = [
	["tile underside", ["3070b", "3069b", "3068b", "87079", "11203", "2431"]],
	["slope face", ["3040", "3039", "3298", "4286", "60481", "54200", "15068", "11477", "3037", "3044", "50950"]],
	["round 1x1", ["4073", "6141", "3062b", "98138", "85861", "33291"]],
	["technic", ["3700", "3701", "3702", "32064", "32524", "32526", "2780", "3709", "4274", "6541"]],
	["bars clips", ["4085", "61252", "87994", "4081b", "2540", "48336", "30374", "60470", "15712", "11458"]],
	["jumper", ["3794b", "15573", "3794a", "87580"]],
	["turntable", ["3403c01", "3680c02", "61485", "3403", "3404", "3680", "3679"]],
	["minifig", ["970c00", "3815", "3816", "3817", "3820", "973", "3626cpbd", "3626c", "76382", "93088"]],
	["hollow studs", ["6143", "3941", "553", "87087", "4589", "6141", "85861"]],
	["panel", ["4865b", "87552", "4215b", "30413", "23969", "4864b", "2362b", "87544"]],
	["open underside", ["4589", "3665", "3660", "2449", "4871", "3747b", "13547", "4287", "3676"]],
	["wing family", ["3936", "3935", "41769", "41770", "43722", "43723", "54383", "54384", "3933", "3934", "2450",
		"30357", "41747", "41748"]],
]

## What real LEGO does with a stud from below under the part's top studs that its labels leave out: "held" where
## the part grips it, "apart" where it does not. A part not named here is only reported.
const TRUTH: Dictionary = {
	# The wing: three tubes round the room, as under its other studs (snot45).
	"3936": "held", "3935": "held",
	# A torso's neck stud stands over its hollow body: nothing grips a stud pushed up there.
	"973": "apart", "76382": "apart",
	# A minifig head's neck takes a stud from below (it goes on any stud).
	"3626cpbd": "held", "3626c": "held",
	# An inverted slope's studs over its sloped underside: no wall there.
	"3665": "apart", "3660": "apart", "2449": "apart", "13547": "apart", "4871": "apart", "3747b": "apart",
	"3676": "apart",
	# A cone's top stud over its open hollow: a stud from below enters its bottom hole (labelled), never higher.
	"4589": "held",
}


func _initialize() -> void:
	_run()


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("FAIL: no catalogue")
		quit(1)
		return
	_world = BrickWorld.new()
	_world.library = _library
	get_root().add_child(_world)
	_builder = Builder.new()
	_builder.world = _world
	_builder.library = _library
	get_root().add_child(_builder)
	_assistant = Assistant.new()
	_assistant.library = _library
	_assistant.world = _world
	_assistant.builder = _builder
	get_root().add_child(_assistant)
	_store = ModelStore.new()
	_store.world = _world
	_store.library = _library
	_store.builder = _builder
	_store.keeps = false
	await process_frame
	if Exact.shape_for(_library, "3001") == null:
		print("FAIL: no exact shapes in this build")
		quit(1)
		return
	_assistant.floor_kind = func() -> String: return ModelFloor.NONE
	var seen: Dictionary = {}
	for one: Array in CLASSES:
		print("== class: ", one[0])
		for part: String in one[1]:
			if seen.has(part):
				print("   %s: as above" % part)
				continue
			seen[part] = true
			_attack(str(one[0]), part)
	print("exrev45 probe: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## App frame (x, y up, z) to the part's LDraw frame (x, -y, -z).
static func _ld(p: Vector3) -> Vector3:
	return Vector3(p.x, -p.y, -p.z)


func _attack(klass: String, part: String) -> void:
	var info: PartLibrary.PartInfo = _library.parts.get(part)
	if info == null:
		print("   %s: not in the catalogue" % part)
		return
	var shape: Exact.Shape = Exact.shape_for(_library, part)
	var path: String = Exact.file_for(_library, part)
	if shape == null or not FileAccess.file_exists(path):
		print("   %s (%s): no exact shape" % [part, info.name.strip_edges()])
		return
	var raw: Exact.Shape = Exact.parse(FileAccess.get_file_as_bytes(path))
	var added: Array = []
	for k: int in range(raw.kind.size(), shape.kind.size()):
		added.append(_ld(shape.frames[k].origin).snapped(Vector3.ONE * 0.1))
	var cells: Array = _asked(raw)
	var up_holes: Array = []
	for k: int in raw.kind.size():
		if raw.kind[k] == Exact.HOLE and raw.sub[k] == Exact.S_HOLE and (-raw.frames[k].basis.y).y >= Exact.AXIS_THR:
			up_holes.append(raw.frames[k].origin)
	print("   %s (%s): connectors %d as labelled, %d loaded; holes put back %s; top studs with nothing below %d; labelled up holes %d"
		% [part, info.name.strip_edges(), raw.kind.size(), shape.kind.size(), added, cells.size(), up_holes.size()])
	if up_holes.is_empty():
		return
	var truth: String = str(TRUTH.get(part, "?"))
	var builds: Array = []
	for c: Vector3 in cells.slice(0, 6):
		var put_back: bool = added.any(func(a: Vector3) -> bool: return a.distance_to(_ld(c)) < 0.5)
		builds.append([c, "cell the rule asks of (%s)" % ("hole put back" if put_back else "refused"), truth])
	if builds.is_empty():
		builds.append([up_holes[0], "a labelled hole", "held"])
	for b: Array in builds:
		_hang(klass, part, raw, up_holes, b[0], str(b[1]), str(b[2]))


## The cells Exact.missed_holes asks of, found as it finds them but without its room and grip tests: under each top
## stud (up, stud or open) with no connector on its line below, at the highest labelled up hole's level below it
## with such a hole a stud's pitch beside it. [where (app frame)] each.
static func _asked(shape: Exact.Shape) -> Array:
	var out: Array = []
	var levels: Dictionary = {}
	for k: int in shape.kind.size():
		if shape.kind[k] == Exact.HOLE and shape.sub[k] == Exact.S_HOLE and (-shape.frames[k].basis.y).y >= Exact.AXIS_THR:
			var level: float = snappedf(shape.frames[k].origin.y, 0.01)
			if not levels.has(level):
				levels[level] = []
			(levels[level] as Array).append(shape.frames[k].origin)
	if levels.is_empty():
		return out
	var heights: Array = levels.keys()
	heights.sort()
	heights.reverse()
	for k: int in shape.kind.size():
		if shape.kind[k] != Exact.STUD or (shape.sub[k] != Exact.S_STUD and shape.sub[k] != Exact.S_OPEN) \
				or (-shape.frames[k].basis.y).y < Exact.AXIS_THR:
			continue
		var top: Vector3 = shape.frames[k].origin
		var below: bool = false
		for j: int in shape.kind.size():
			var at: Vector3 = shape.frames[j].origin
			if Vector2(at.x - top.x, at.z - top.z).length() <= Exact.POS_THR and at.y < top.y - 0.5:
				below = true
				break
		if below:
			continue
		for y: Variant in heights:
			if float(y) >= top.y:
				continue
			var beside: bool = (levels[y] as Array).any(func(h: Vector3) -> bool:
				return absf(h.x - top.x) <= 20.5 and absf(h.z - top.z) <= 20.5)
			if beside:
				out.append([Vector3(top.x, float(y), top.z)])
				break
	return out.map(func(a: Array) -> Vector3: return a[0])


## The part held on a column of 1 x 1 bricks under one labelled hole, and a 1 x 1 plate hanging by its stud under
## [param cell] (app frame): the check's words, and whether it holds the plate, against [param truth].
func _hang(klass: String, part: String, shape: Exact.Shape, up_holes: Array, cell: Vector3, what: String,
		truth: String) -> void:
	# The support: a labelled hole a stud or more across from the cell, lowest first.
	var holds: Array = up_holes.filter(func(h: Vector3) -> bool:
		return absf(h.x - cell.x) >= 19.5 or absf(h.z - cell.z) >= 19.5)
	if holds.is_empty():
		holds = up_holes.filter(func(h: Vector3) -> bool: return h.distance_to(cell) > 0.5)
	var hanging: bool = true
	if holds.is_empty():
		# The cell is the part's only hole: stand the plate's stud in it from a column instead.
		holds = [cell]
		hanging = false
	holds.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	var h: Vector3 = holds[0]
	# LDraw: the part at (X, Y, Z), its hole h at X + h.x, Y - h.y, Z - h.z, on the column at (0, 0).
	var need: float = maxf(h.y - shape.lo.y, h.y - cell.y + 16.0)
	var n: int = maxi(1, ceili(need / 24.0))
	var yh: float = -24.0 * n
	var X: float = -h.x
	var Y: float = yh + h.y
	var Z: float = h.z
	var lines: Array = []
	for k: int in n:
		lines.append("1 4 0 %s 0 1 0 0 0 1 0 0 0 1 3005.dat" % [yh + 24.0 * k])
	lines.append("1 14 %s %s %s 1 0 0 0 1 0 0 0 1 %s.dat" % [X, Y, Z, part])
	var target: int = lines.size()
	if hanging:
		lines.append("1 1 %s %s %s 1 0 0 0 1 0 0 0 1 3024.dat" % [X + cell.x, Y - cell.y, Z - cell.z])
	var report: Dictionary = _checked(lines)
	var model: Assistant.Model = report["model"]
	var said: PackedStringArray = PackedStringArray()
	var found: Dictionary = report.get("exact", {})
	for kind: Variant in found:
		for sentence: Variant in found[kind]:
			said.append("%s: %s" % [kind, str(sentence).left(220)])
	target = -1
	for i: int in model.placements.size():
		if model.placements[i].part == "3024":
			target = i
	var verdict: String = "held"
	if not hanging:
		verdict = "n/a"
	elif target < 0:
		verdict = "lost"
	else:
		for key: String in ["floating", "come_away", "unheld"]:
			if (report.get(key, []) as Array).has(target):
				verdict = "apart (%s)" % key
		if verdict == "held" and int(report.get("pieces", 1)) > 1:
			verdict = "apart (pieces %d)" % int(report.get("pieces", 1))
	print("     %s | %s under %s (LDraw %s): plate %s | pieces %s | summary: %s | said: %s" % [klass, part, what,
		_ld(cell).snapped(Vector3.ONE * 0.1), verdict, report.get("pieces", "?"),
		str(report.get("summary", "")).left(160), " / ".join(said)])
	if truth == "?" or not hanging:
		return
	var ok: bool = verdict.begins_with(truth)
	if ok:
		_passed += 1
		print("     ok: %s %s, as real LEGO" % [part, truth])
	else:
		_failed += 1
		print("     FAIL: %s under %s at %s: the check says %s, real LEGO %s" % [part, what,
			_ld(cell).snapped(Vector3.ONE * 0.1), verdict, truth])


func _checked(lines: Array) -> Dictionary:
	var text: String = "0 probe\n" + "\n".join(PackedStringArray(lines)) + "\n"
	_store.open_text(text, "probe.ldr")
	var model: Assistant.Model = _assistant._model_from_world()
	for placement: Assistant.Placement in model.placements:
		placement.mine = true
	_assistant.set("_strict_mine", true)
	var report: Dictionary = _assistant._check(model, true)
	_assistant.set("_strict_mine", false)
	report["model"] = model
	return report
