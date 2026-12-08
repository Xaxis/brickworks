## The designer's own check refuses a part hovering over the studs it is on,
## as the strict audit fails it: one test (Seats) for both (apphunt3, 12-08).
##
##   godot --headless --path . --script src/dev/hoverseat_probe.gd
##
## designtested's canal house (12-07, fixtures/house/canalhouse_designtested.ldr,
## as its designer saved it) put a 4L bar (30374) 1.5 LDU over a bicycle's
## studs: roof_audit --gate failed it ("hover 1") and check_design passed it,
## so the designer never heard. BrickNet joins a stud and a hole up to 3 LDU
## apart (Exact.POS_THR), and the check held the bar there. This opens it, and
## the bakery the audit passes, as the designer's session left them (every
## part its own), and asks:
## - Seats, as roof_audit asks it, finds the bar over the bicycle, 1.5 LDU;
## - check_design, the model as it stands, refuses it for that, the part and
##   the one it is on named, with what to do, and names no part the audit
##   does not;
## - the bakery has no part hovering, by either.
extends SceneTree

const CANAL := "res://src/dev/fixtures/house/canalhouse_designtested.ldr"
const BAKERY := "res://src/dev/fixtures/house/bakery_designtested.ldr"

var _failures: int = 0
var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _assistant: Assistant
var _store: ModelStore


func _initialize() -> void:
	_run()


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
		print("hoverseat probe: SKIPPED, no exact shapes in this build")
		quit(3)
		return

	print("\n  the canal house, as its designer saved it")
	await _open(CANAL)
	var began: int = Time.get_ticks_msec()
	var audit: Array = _hovering()
	var took: int = Time.get_ticks_msec() - began
	print("    Seats, as the audit asks it (%d ms): %s" % [took, JSON.stringify(audit)])
	var bar: Array = audit.filter(func(one: Array) -> bool:
		return str(one[0]) == "30374" and str(one[1]) == "4719c01" and absf(float(one[2]) - 1.5) < 0.05)
	_check("Seats finds the 4L bar (30374) 1.5 LDU over the bicycle's (4719c01) studs, and nothing else hovering",
		bar.size() == 1 and audit.size() == 1)
	var said: String = await _check_design()
	var lines: PackedStringArray = _hover_lines(said)
	print("    check_design: %s" % said.get_slice("\n", 0))
	for line: String in lines:
		print("      %s" % line)
	_check("check_design refuses it for that: the part, how far, the part it is on, what to do",
		said.contains("hovering (1)") and lines.size() == 1 and lines[0].contains("30374")
		and lines[0].contains("1.5 LDU") and lines[0].contains("4719c01")
		and lines[0].contains("Put it down on them"))

	print("\n  the bakery, which the audit passes")
	await _open(BAKERY)
	audit = _hovering()
	print("    Seats, as the audit asks it: %s" % JSON.stringify(audit))
	_check("Seats finds no part hovering", audit.is_empty())
	said = await _check_design()
	print("    check_design: %s" % said.get_slice("\n", 0))
	_check("check_design says no part hovers", not said.contains("hovering") and _hover_lines(said).is_empty())

	print("")
	print("%d FAILED" % _failures if _failures else
		"check_design refuses a part hovering over its studs as the audit fails it, and passes what it passes")
	quit(1 if _failures else 0)


## Opened as a file, each part the designer's session's own (its placed ids),
## as the session that saved it left them.
func _open(path: String) -> void:
	_store.open_text(FileAccess.get_file_as_string(path), path.get_file())
	await process_frame
	_assistant.scenery = _store.scenery
	var ids := PackedInt64Array()
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			ids.append(brick.id)
	_assistant._placed_ids = ids


## The parts hovering as roof_audit measures them (Seats.off_studs over the
## parts by their exact shapes, its roofs the slopes and parts off the grid):
## [part, the part under it, LDU] each.
func _hovering() -> Array:
	var bricks: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _library.mesh_for(brick.part_id) != null:
			bricks.append(brick)
	var items: Array = []
	var roofs: Dictionary = {}
	for i: int in bricks.size():
		var brick: BrickWorld.Brick = bricks[i]
		var shape: Exact.Shape = Exact.shape_for(_library, brick.part_id)
		if shape == null or not shape.has_pieces():
			items.append(null)
			continue
		items.append(Exact.Item.new(shape, brick.transform))
		if Seats.roof_part(_library, brick.part_id, items[i]):
			roofs[i] = true
	var out: Array = []
	var found: Dictionary = Seats.off_studs(items, roofs)
	for i: int in found:
		var seat: Dictionary = (found[i] as Array)[1]
		if Seats.kind(seat) == "hover":
			out.append([(bricks[i] as BrickWorld.Brick).part_id,
				(bricks[int((found[i] as Array)[0])] as BrickWorld.Brick).part_id, snappedf(float(seat["along"]), 0.01)])
	return out


## check_design of the model as it stands, as a session asks it.
func _check_design() -> String:
	var answer: Variant = await _assistant.use_tool("check_design", {})
	if answer is String:
		return answer
	var out := PackedStringArray()
	if answer is Array:
		for block: Variant in answer:
			if block is Dictionary and str((block as Dictionary).get("type", "")) == "text":
				out.append(str((block as Dictionary).get("text", "")))
	return "\n".join(out)


func _hover_lines(said: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line: String in said.split("\n"):
		if line.contains(" hovers ") and line.contains("LDU over the studs of"):
			out.append(line.strip_edges())
	return out


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
