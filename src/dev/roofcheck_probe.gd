## check_design's roof tests (roofbuild, RoofCheck): the ridge and the rest.
##
##   godot --headless --path . --script src/dev/roofcheck_probe.gd
##
## Owner, 12-07: the AI's roofs "don't physically work nor sit flat on the
## sets". Five listed builds hung each roof half on its eave hinges, held, with
## a slit 25-39 LDU wide along the ridge and nothing under the halves' tops,
## and check_design passed them. This asks, of designs a session sends:
## - a house 8 studs wide whose two halves are 2 studs long at 45 degrees
##   (the guidance's old "its bricks up to the ridge" read as the half-span in
##   studs, tipped) is refused for its ridge, with the fix in words;
## - a house whose halves meet at the ridge, hung on their eave hinges with
##   nothing under them, is refused for resting on nothing;
## - the same house with a ridge post built up under the halves' tops (found
##   by trying each height, as a builder would) has no roof fault;
## - the guidance no longer calls a slit at the ridge a real roof's.
extends SceneTree

var _failures: int = 0
var _assistant: Assistant


func _initialize() -> void:
	_run()


func _run() -> void:
	var library := PartLibrary.new()
	if not library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	var world := BrickWorld.new()
	world.library = library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = library
	get_root().add_child(builder)
	_assistant = Assistant.new()
	_assistant.library = library
	_assistant.world = world
	_assistant.builder = builder
	get_root().add_child(_assistant)
	await process_frame

	print("")
	print("  a slit at the ridge: halves 2 studs long on a house 6 wide")
	var slit: Dictionary = _assistant._check(_assistant._read_model(_house(2, 0)), true)
	var said: String = str(slit.get("feedback", ""))
	_check("it is refused: %s" % slit["summary"], not bool(slit["ok"]))
	_check("for its ridge, the halves named and how far apart",
		said.contains("roof ridge") and said.contains("'roof left' and 'roof right'"))
	_check("with the fix in words: the length (half the span + the overhang) / cos(pitch), or a join",
		said.contains("cos(pitch)") and said.contains("63868"))
	print("     %s" % _roof_words(said))

	print("")
	print("  roofpitch's house: halves 4 studs long on a house 6 wide, nothing under them")
	var bare: Dictionary = _assistant._check(_assistant._read_model(_house(4, 0)), true)
	var bare_said: String = str(bare.get("feedback", ""))
	print("     %s" % _roof_words(bare_said))
	_check("its ridge is said: 4 x cos 45 across from each wall leaves the tops short",
		bare_said.contains("roof ridge"))
	_check("each half is said to rest on nothing past its hinge",
		bare_said.contains("roof resting") and bare_said.contains("section 'roof left' hangs")
			and bare_said.contains("section 'roof right' hangs"))

	print("")
	print("  the same with a ridge post built up under the halves' tops")
	var post: int = 0
	var words: String = ""
	for plates: int in range(1, 16):
		var tried: Dictionary = _assistant._check(_assistant._read_model(_house(4, plates)), true)
		words = str(tried.get("feedback", ""))
		if not words.contains("roof resting") and not words.contains("overlap"):
			post = plates
			break
	print("     %s" % _roof_words(words))
	_check("a post %d plates tall carries both halves' tops: neither is said to rest on nothing" % post,
		post > 0)

	print("")
	print("  the guidance")
	var guide: String = FileAccess.get_file_as_string("res://src/ai/assistant.gd")
	_check("no longer says a slit at the ridge is a real roof's, and says the halves must meet or be joined",
		not guide.contains("is a real roof's") and guide.contains("The two must meet at")
			and guide.contains("A slit at the ridge is open air"))

	print("")
	print("%s: %d failure%s" % ["PASS" if _failures == 0 else "FAIL", _failures,
		"" if _failures == 1 else "s"])
	quit(0 if _failures == 0 else 1)


## roofpitch's house, 6 studs square, its walls a brick high under a 6 x 6
## plate, and a roof of two halves on tilting hinges at 45 degrees along the
## side walls' tops, each a plate [param long] studs up the slope (a 2 x 8 or
## the 4 x 6). With [param post] plates, a post of 2 x 6 plates stands on the
## 6 x 6 under the ridge.
static func _house(long: int, post: int) -> Dictionary:
	var bricks: Array = [
		{"part": "3009", "color": 15, "x": 0, "y": 0, "z": 0, "rot": 1},
		{"part": "3009", "color": 15, "x": 5, "y": 0, "z": 0, "rot": 1},
		{"part": "3010", "color": 15, "x": 1, "y": 0, "z": 0, "rot": 0},
		{"part": "3010", "color": 15, "x": 1, "y": 0, "z": 5, "rot": 0},
		{"part": "3958", "color": 70, "x": 0, "y": 3, "z": 0, "rot": 0},
	]
	for n: int in post:
		bricks.append({"part": "3795", "color": 70, "x": 2, "y": 4 + n, "z": 0, "rot": 1})
	var plate: String = "3034" if long == 2 else "3032"
	bricks.append({"part": plate, "color": 320, "x": 0, "y": 0, "z": 0, "rot": 1, "section": "roof left"})
	bricks.append({"part": plate, "color": 320, "x": 1 - long, "y": 0, "z": 0, "rot": 1, "section": "roof right"})
	var halves: Array = []
	for side: Array in [["roof left", 0, 45.0], ["roof right", 5, -45.0]]:
		halves.append({"name": side[0], "x": side[1], "y": 4, "z": 0, "roll": side[2], "hinge": "tilting",
			"hinge_color": 70, "hinges": 2})
	return {"name": "roofcheck house", "sections": halves, "bricks": bricks}


## The roof faults said, shortened.
static func _roof_words(feedback: String) -> String:
	var out := PackedStringArray()
	for line: String in feedback.split("\n"):
		if line.contains("roof ridge") or line.contains("roof resting") or line.contains("sections '") \
				or line.contains("section '"):
			out.append(line.strip_edges().left(220))
	return " | ".join(out) if not out.is_empty() else "(no roof fault said)"


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
