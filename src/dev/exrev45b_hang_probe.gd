## exrev45b: the studio's verdict on a 1 x 1 plate hung by its stud under the holes snot45b puts back where the real
## LDraw mesh says a stud is not gripped (bench/results/exrev45b-2026-12-03/realgrip.py).
##
##   godot --headless --path . --script src/dev/exrev45b_hang_probe.gd
##
## Runs unchanged on pre261 (it names no new method). For each part: the holes Exact.own puts back (against
## Exact.parse's), and under each (or, on pre261, under the same places, read from PLACES) the part held to the bare
## floor by a column of 1 x 1 bricks under one labelled hole and a 1 x 1 plate hanging by its stud alone, through
## the studio's check (Assistant._check). TRUTH says what real LEGO does there; a verdict against it FAILs.
## Ends "exrev45b hang: N passed, M failed".
extends SceneTree

var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _assistant: Assistant
var _store: ModelStore
var _passed: int = 0
var _failed: int = 0

## Part -> the places snot45b puts a hole back (LDraw frame), as its catalogue scan found them (exrev45b_probe).
const PLACES: Dictionary = {
	# Roof 6 x 8 x 9 Half Pyramid: a slot 13 LDU across, two faces at 6.5 on opposite sides and nothing nearer, on
	# the real mesh and on the exact shape's pieces alike: a 6 LDU stud there has half an LDU of play each way. The
	# rule's reach is 6.5 to the hundredth, so it is held on a tie (exrev45b F1).
	"33215": [Vector3(-70, 216, -80), Vector3(70, 216, -80)],
	# Technic Plate 4 x 6 with Gear Shift Gate: a post 5.5 to 5.6 LDU from the stud's line, inside a stud's 6, as
	# at none of the 3,185 labelled holes of the same parts (5.84 the nearest); 3936's cell has its slanted wall at
	# 5.7. Reported only: whether a stud is pressed in there is a tenth of an LDU from 3936's.
	"6543": [Vector3(-30, 8, -10), Vector3(-50, 8, 10), Vector3(30, 8, 10), Vector3(50, 8, -10)],
	# Opposite walls, one at 6.0 to 6.1 and the other at 6.3 to 6.5: loose by a few tenths (reported only).
	"47406": [Vector3(-30, 0, -10)],
	"76409": [Vector3(-10, 143.63, 10)],
	# The wing snot45 is for: three places within 6.25 all round on the real mesh.
	"3936": [Vector3(-10, 8, -10)],
}

const TRUTH: Dictionary = {
	"33215": "apart",
	"3936": "held",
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
	for part: String in PLACES:
		_attack(part)
	print("exrev45b hang: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## App frame (x, y up, z) to the part's LDraw frame (x, -y, -z), and back: the same flip.
static func _ld(p: Vector3) -> Vector3:
	return Vector3(p.x, -p.y, -p.z)


func _attack(part: String) -> void:
	var info: PartLibrary.PartInfo = _library.parts.get(part)
	var shape: Exact.Shape = Exact.shape_for(_library, part)
	var path: String = Exact.file_for(_library, part)
	if info == null or shape == null or not FileAccess.file_exists(path):
		print("   %s: no exact shape" % part)
		return
	var raw: Exact.Shape = Exact.parse(FileAccess.get_file_as_bytes(path))
	var added: Array = []
	for k: int in range(raw.kind.size(), shape.kind.size()):
		added.append(_ld(shape.frames[k].origin).snapped(Vector3.ONE * 0.01))
	var up_holes: Array = []
	for k: int in raw.kind.size():
		if raw.kind[k] == Exact.HOLE and raw.sub[k] == Exact.S_HOLE and (-raw.frames[k].basis.y).y >= Exact.AXIS_THR:
			up_holes.append(raw.frames[k].origin)
	print("   %s (%s): connectors %d as labelled, %d loaded; holes put back %s" % [part, info.name.strip_edges(),
		raw.kind.size(), shape.kind.size(), added])
	for at: Vector3 in PLACES[part]:
		var put_back: bool = added.any(func(a: Vector3) -> bool: return a.distance_to(at) < 0.5)
		_hang("hole put back" if put_back else "no hole", part, raw, up_holes, _ld(at),
			"a %s" % ("hole put back" if put_back else "place with no hole"), str(TRUTH.get(part, "?")))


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
