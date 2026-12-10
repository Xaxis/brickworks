## Foliage seats as real sets seat it, and solid parts still may not meet.
##
##   godot --headless --path . --script src/dev/foliage_probe.gd [-- --pictures=DIR]
##
## The Ideas designers (bench/results/ideas2-2026-12-09, designs/mill
## FINDINGS.txt §3) could build no tree but a "lollipop": leaf parts (2417,
## 2423) were refused against their trunks. The collision check is not why:
## 10197's (the Fire Brigade) tree, from its own LDraw file
## (vendor/omr/files/10197-1.mpd, "m-2q'"), leaves threaded on a bar through
## a column of round bricks at 30 degrees to each other, fronds lying over
## fronds, passes as a model opened and as a design. What failed was where a
## design's numbers put a plant: x and z name its box's corner, and a plant's
## one hole is nowhere near its box's middle (2423's 1.5 studs in from one
## side and half a stud from the other), so the bee's leaves came down a stud
## off the trunk's stud. And the mill's catalogue trees (3470, 3471), anchored
## by their centre tube as a stud's middle, came down half a stud off the 2 x 2
## under them, the tube on one stud and three studs in their solid. Those
## designs, as written, must now be seated and pass (a tree on a 1 x 1 neck by
## its tube stays where written); a leaf whose fronds run into a post's side,
## a brick through the trunk and a leaf's hub sunk in a brick must still be
## refused.
##
## --pictures=DIR writes each passing design's model as DIR/<case>.ldr.
extends SceneTree

var _library: PartLibrary
var _world: BrickWorld
var _builder: Builder
var _assistant: Assistant
var _store: ModelStore
var _failed: int = 0
var _passed: int = 0
var _pictures: String = ""

## 10197's tree (m-2q'), stood on the floor: its own lines, 6 LDU lower so
## the first round brick's foot is at y 0.
const TREE: Array = [
	"1 72 0 -28 0 1 0 0 0 1 0 0 0 1 63965.dat",
	"1 70 0 -24 0 1 0 0 0 1 0 0 0 1 3062b.dat",
	"1 70 0 -48 0 1 0 0 0 1 0 0 0 1 3062b.dat",
	"1 70 0 -72 0 1 0 0 0 1 0 0 0 1 3062b.dat",
	"1 70 0 -96 0 1 0 0 0 1 0 0 0 1 3062b.dat",
	"1 70 0 -120 0 1 0 0 0 1 0 0 0 1 3062b.dat",
	"1 70 0 -144 0 1 0 0 0 1 0 0 0 1 3062b.dat",
	"1 72 0 -148 0 1 0 0 0 1 0 0 0 1 63965.dat",
	"1 70 0 -168 0 1 0 0 0 1 0 0 0 1 3062b.dat",
	"1 2 0 -176 0 0 0 1 0 1 0 -1 0 0 2423.dat",
	"1 2 0 -184 0 -0.866025 0 -0.5 0 1 0 0.5 0 -0.866025 2423.dat",
	"1 2 0 -192 0 0.866025 0 -0.5 0 1 0 0.5 0 0.866025 2423.dat",
	"1 70 0 -216 0 1 0 0 0 1 0 0 0 1 3062b.dat",
	"1 288 0 -224 0 -1 0 0 0 1 0 0 0 -1 2417.dat",
	"1 2 0 -232 0 1 0 0 0 1 0 0 0 1 2423.dat",
	"1 2 0 -240 0 -0.5 0 -0.866025 0 1 0 0.866025 0 -0.5 2423.dat",
]

## Solid against solid, which must still be refused: a 1 x 2 brick standing
## in the trunk's column, and a leaf's hub sunk into a brick.
const THROUGH_TRUNK: Array = [
	"1 70 0 -24 0 1 0 0 0 1 0 0 0 1 3062b.dat",
	"1 70 0 -48 0 1 0 0 0 1 0 0 0 1 3062b.dat",
	"1 4 10 -48 0 1 0 0 0 1 0 0 0 1 3004.dat",
]
const HUB_SUNK: Array = [
	"1 70 0 -24 0 1 0 0 0 1 0 0 0 1 3005.dat",
	"1 2 0 -16 0 1 0 0 0 1 0 0 0 1 2417.dat",
]

## A 6 x 6 plate under each design.
const GROUND := {"part": "3958", "color": 2, "x": 0, "y": 0, "z": 0}


func _initialize() -> void:
	_run()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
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
		print("foliage probe: SKIPPED — this build has no exact shapes")
		quit(3)
		return
	_assistant.floor_kind = func() -> String: return ModelFloor.NONE
	for fresh: bool in [false, true]:
		var how: String = "put down as a design" if fresh else "opened"
		_clean("10197's tree, %s" % how, TREE, fresh)
		_refused("a brick standing in the trunk, %s" % how, THROUGH_TRUNK, fresh, "3004")
		_refused("a leaf's hub sunk into a brick, %s" % how, HUB_SUNK, fresh, "2417")
	await _leaf_a_stud_off()
	await _tree_on("3470", "3941")
	await _tree_on("3471", "3003")
	await _tree_on_a_neck()
	await _fronds_into_a_wall()
	print("foliage probe: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _checked(lines: Array, fresh: bool) -> Dictionary:
	var text: String = "0 probe\n" + "\n".join(PackedStringArray(lines)) + "\n"
	_store.open_text(text, "probe.ldr")
	var model: Assistant.Model = _assistant._model_from_world()
	for placement: Assistant.Placement in model.placements:
		placement.mine = true
		if fresh:
			placement.id = 0
	_assistant.set("_strict_mine", true)
	var report: Dictionary = _assistant._check(model, true)
	_assistant.set("_strict_mine", false)
	return report


## Every fault the exact check names, in one list.
static func _faults(report: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var found: Dictionary = report.get("exact", {})
	for kind: Variant in found:
		for sentence: Variant in found[kind]:
			out.append("%s: %s" % [kind, str(sentence).left(400)])
	return out


func _clean(name: String, lines: Array, fresh: bool) -> void:
	var report: Dictionary = _checked(lines, fresh)
	var said: PackedStringArray = _faults(report)
	var ok: bool = bool(report.get("ok", false)) and said.is_empty() \
		and int(report.get("pieces", 0)) == 1
	_say(ok, "%s: passes, in one piece" % name,
		"%s: %s; in %d pieces; exact: %s" % [name, report.get("summary", ""),
			int(report.get("pieces", 0)), "; ".join(said)])
	if ok and fresh and not _pictures.is_empty():
		_keep("tree_10197", "0 10197's tree\n" + "\n".join(PackedStringArray(lines)) + "\n")


func _refused(name: String, lines: Array, fresh: bool, part: String) -> void:
	var report: Dictionary = _checked(lines, fresh)
	var said: String = "%s\n%s" % ["; ".join(_faults(report)), str(report.get("feedback", ""))]
	var ok: bool = not bool(report.get("ok", true)) and said.contains(part)
	_say(ok, "%s: refused, naming %s" % [name, part],
		"%s: not refused naming %s (%s): %s" % [name, part, report.get("summary", ""),
			said.left(800)])


func _clear() -> void:
	_assistant.clear_built()
	_world.clear()
	_builder.lattice.clear()


func _submit(name: String, bricks: Array) -> String:
	_clear()
	var answer: Variant = await _assistant.use_tool("submit_design", {"name": name,
		"description": name, "bricks": [GROUND] + bricks})
	var text: String = ""
	if answer is Array:
		for block: Variant in answer:
			if block is Dictionary and (block as Dictionary).get("type", "") == "text":
				text += str((block as Dictionary)["text"])
	else:
		text = str(answer)
	return text.replace("\n", " / ")


func _brick(part: String) -> BrickWorld.Brick:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == part:
			return brick
	return null


## A 2423 on a round brick trunk written as the bee's designer wrote its
## bushes: its box's corner one stud back and one left of the trunk, so its
## hole came down a stud behind the trunk's stud.
func _leaf_a_stud_off() -> void:
	var said: String = await _submit("a leaf on a trunk", [
		{"part": "3062b", "color": 6, "x": 2, "y": 1, "z": 2},
		{"part": "3062b", "color": 6, "x": 2, "y": 4, "z": 2},
		{"part": "2423", "color": 2, "x": 1, "y": 7, "z": 1}])
	var trunk: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == "3062b" and (trunk == null or brick.transform.origin.y > trunk.transform.origin.y):
			trunk = brick
	var leaf: BrickWorld.Brick = _brick("2423")
	var on_stud: bool = trunk != null and leaf != null \
		and Vector2(leaf.transform.origin.x, leaf.transform.origin.z).distance_to(
			Vector2(trunk.transform.origin.x, trunk.transform.origin.z)) < 0.5
	_say(said.begins_with("Built") and on_stud,
		"a leaf written a stud off its trunk: seated by its hole on the trunk's stud",
		"a leaf written a stud off its trunk: %s (on the stud: %s)" % [said.left(600), on_stud])
	if on_stud and not _pictures.is_empty():
		_store.save_file(_pictures.path_join("leaf_seated.ldr"), "A leaf seated")


## A catalogue tree written centred on a 2 x 2 by its box, as the mill's
## designer wrote it: its centre tube came down on one stud and the other three
## in its solid ("their real shapes overlap by 2.9 LDU", v32). Seated on all
## four, centred on the 2 x 2.
func _tree_on(tree_part: String, trunk_part: String) -> void:
	var said: String = await _submit("a tree on a 2 x 2", [
		{"part": trunk_part, "color": 6, "x": 2, "y": 1, "z": 2},
		{"part": tree_part, "color": 2, "x": 1, "y": 4, "z": 1}])
	var trunk: BrickWorld.Brick = _brick(trunk_part)
	var tree: BrickWorld.Brick = _brick(tree_part)
	var centred: bool = trunk != null and tree != null \
		and Vector2(tree.transform.origin.x, tree.transform.origin.z).distance_to(
			Vector2(trunk.transform.origin.x, trunk.transform.origin.z)) < 0.5
	_say(said.begins_with("Built") and centred,
		"%s written by its box on a %s: seated on its four studs, centred" % [tree_part, trunk_part],
		"%s on a %s: %s (centred: %s)" % [tree_part, trunk_part, said.left(600), centred])
	if centred and tree_part == "3470" and not _pictures.is_empty():
		DirAccess.make_dir_recursive_absolute(_pictures)
		_store.save_file(_pictures.path_join("tree_seated.ldr"), "A tree seated")


## A catalogue tree on a 1 x 1 round brick, its centre tube on the brick's one
## stud as sets stand one on a neck: it runs into nothing, and stays.
func _tree_on_a_neck() -> void:
	var said: String = await _submit("a tree on a neck", [
		{"part": "3062b", "color": 6, "x": 2, "y": 1, "z": 2},
		{"part": "3470", "color": 2, "x": 0, "y": 4, "z": 0}])
	var neck: BrickWorld.Brick = _brick("3062b")
	var tree: BrickWorld.Brick = _brick("3470")
	var stays: bool = neck != null and tree != null \
		and Vector2(tree.transform.origin.x, tree.transform.origin.z).distance_to(
			Vector2(neck.transform.origin.x, neck.transform.origin.z)) < 0.5
	_say(said.begins_with("Built") and stays,
		"3470 on a 1 x 1 round neck by its centre tube: built where written",
		"3470 on a 1 x 1 round neck: %s (on the neck: %s)" % [said.left(600), stays])


## A leaf seated on its trunk whose fronds run into a 1 x 1 brick's side
## beside it, at the leaf's own height: plastic into plastic, still refused.
func _fronds_into_a_wall() -> void:
	var said: String = await _submit("a leaf against a post", [
		{"part": "3062b", "color": 6, "x": 1, "y": 1, "z": 1},
		{"part": "2423", "color": 2, "x": 0, "y": 4, "z": 1},
		{"part": "3024", "color": 71, "x": 2, "y": 1, "z": 2},
		{"part": "3024", "color": 71, "x": 2, "y": 2, "z": 2},
		{"part": "3005", "color": 71, "x": 2, "y": 3, "z": 2}])
	# The leaf is brick 2 (after the ground and the trunk), named by number or part.
	_say(said.begins_with("Not applied") and (said.contains("2423") or said.contains("brick 2,")
			or said.contains("brick 2 ")),
		"a leaf whose fronds run into a post's side: still refused, naming the leaf",
		"a leaf whose fronds run into a post's side: %s" % said.left(500))


func _keep(name: String, text: String) -> void:
	if text.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	var file: FileAccess = FileAccess.open(_pictures.path_join(name + ".ldr"), FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()


func _say(ok: bool, good: String, bad: String) -> void:
	if ok:
		_passed += 1
		print("PASS: " + good)
	else:
		_failed += 1
		print("FAIL: " + bad)
