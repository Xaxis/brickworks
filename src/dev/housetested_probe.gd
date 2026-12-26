## A newcomer's first house is marked Tested whichever part of their own it
## has (housepolish, 12-26). yourhouse found the door, the window and the
## flowers called "held by nothing" when the link was made: each stands on the
## studs of the baseplate the house sits on, against its wall, and the test
## never saw the baseplate, so they stood on a bare floor against the house.
## Only the chimney, on the ridge's studs, passed.
##
##   godot --headless --path . --script src/dev/housetested_probe.gd
##
## The house is the guide's own plan (FirstBuild: its eight parts and the four
## of the person's own, each where its glow is), tested as Share tests it:
## the saved file's text through SharedPages.attach_tested.
##
## (a) The house with each of its four own parts, on the guide's baseplate:
##     marked Tested, every part held, one piece.
## (b) What Tested caught still caught: the flowers put down in the air in
##     front of the house; the door a plate up, touching only the wall's side;
##     the door half a stud along the wall, off the baseplate's studs; and the
##     house with its door on the grid floor, no baseplate under it: each not
##     Tested, the part named as held by nothing.
## (c) The note in the person's language: in German, a part a note names
##     (the chimney's 1 x 2 brick, the door) said in German, and no English
##     left in the note.
##
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

var _failures: int = 0
var _main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	ShellPrefs.kept_by_a_check = true
	ShellPrefs.put("first_build", "")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")) and _main.get("_shell") != null and _main.get("_bar") != null:
			break
	await _a_while(30)
	var shell: Shell = _main.get("_shell")
	var guide: FirstBuild = shell.first_build if shell != null else null
	if guide == null:
		_check(false, "the app made its guide")
		_finish()
		return
	if Exact.shape_for(_main.get("_library") as PartLibrary, "3001") == null:
		print("housetested probe: SKIPPED, no exact shapes in this build")
		quit(3)
		return

	# The guide's plan: its eight parts, then the four of the person's own.
	guide.begin(FirstBuild.BY_HELP)
	for _n: int in 1200:
		await process_frame
		if (guide.get("_targets") as Array).size() == FirstBuild.HOUSE.size() \
				and (guide.get("_offers") as Array).size() == FirstBuild.OWN.size():
			break
	var house: Array = (guide.get("_targets") as Array).duplicate(true)
	var own: Dictionary = {}           ## name -> [part, colour, Transform3D]
	for one: Array in guide.get("_offers"):
		own[str(one[5])] = [str(one[0]), int(one[1]), one[2]]
	_check(house.size() == 8 and own.size() == 4, "the guide's house: %d parts, own parts %s"
		% [house.size(), own.keys()])
	if house.size() != 8 or own.size() != 4:
		_finish()
		return
	guide.stop()
	await _a_while(10)
	var store: ModelStore = _main.get("_store")
	print("     its floor: %s" % store.model_floor.to_meta())

	print("\n(a) each of the four, on the guide's baseplate")
	for name: String in ["door", "window", "chimney", "flowers"]:
		var found: Dictionary = await _tested(house, [own[name]])
		_check(Tested.passed(found) and _why(found).begins_with("One piece"),
			"the house with its %s is marked Tested: %s" % [name, _said(found)])

	print("\n(b) what is held by nothing is still found")
	var flowers: Array = own["flowers"]
	var aloft: Transform3D = flowers[2]
	aloft.origin.y += 2.0 * FirstBuild.COURSE
	var found_aloft: Dictionary = await _tested(house, [[flowers[0], flowers[1], aloft]])
	_check(not Tested.passed(found_aloft) and _named_loose(found_aloft, flowers[0]),
		"the flowers two bricks up in front of the house, in the air: %s" % _said(found_aloft))
	var door: Array = own["door"]
	var raised: Transform3D = door[2]
	raised.origin.y += 8.0
	var found_raised: Dictionary = await _tested(house, [[door[0], door[1], raised]])
	_check(not Tested.passed(found_raised) and _named_loose(found_raised, door[0]),
		"the door a plate up, touching only the wall's side: %s" % _said(found_raised))
	var slid: Transform3D = door[2]
	var along: Vector3 = (slid.basis.x).normalized()
	slid.origin += along * FirstBuild.STUD * 0.5
	var found_slid: Dictionary = await _tested(house, [[door[0], door[1], slid]])
	_check(not Tested.passed(found_slid) and _named_loose(found_slid, door[0]),
		"the door half a stud along the wall, off the baseplate's studs: %s" % _said(found_slid))
	var was: ModelFloor = store.model_floor.copy()
	_main.call("choose_floor", ModelFloor.make(ModelFloor.GRID))
	await _a_while(10)
	var found_grid: Dictionary = await _tested(house, [door])
	_check(store.model_floor.kind == ModelFloor.GRID and not Tested.passed(found_grid)
		and _named_loose(found_grid, door[0]),
		"the house and its door on the grid floor, no baseplate: %s" % _said(found_grid))
	_main.call("choose_floor", was)
	await _a_while(10)

	print("\n(c) the note in German")
	Language.apply("de")
	var chimney: Array = own["chimney"]
	var lifted: Transform3D = chimney[2]
	lifted.origin.y += 2.0 * FirstBuild.COURSE
	var found_de: Dictionary = await _tested(house, [[chimney[0], chimney[1], lifted]])
	_in_german(found_de, "Stein 1×2", "the chimney two bricks over the ridge")
	var door_de: Dictionary = await _tested(house, [[door[0], door[1], slid]])
	var info: PartLibrary.PartInfo = (_main.get("_library") as PartLibrary).parts.get(str(door[0]))
	_in_german(door_de, PartWords.part(PartWords.english(info.name), "de") if info != null else "",
		"the door off the baseplate's studs")
	var named: PackedStringArray = []
	var english_left: PackedStringArray = []
	for name: String in own:
		var part: PartLibrary.PartInfo = (_main.get("_library") as PartLibrary).parts.get(str(own[name][0]))
		var said: String = PartWords.shown(part.name, str(own[name][0])) if part != null else ""
		named.append(said)
		if part == null or said == PartWords.english(part.name):
			english_left.append(name)
	_check(english_left.is_empty(), "(c) each of the four own parts has its German name: %s%s"
		% [" / ".join(named), "" if english_left.is_empty() else " (English: %s)" % ", ".join(english_left)])
	Language.apply("en")
	_finish()


## The world as the guide's [param house] and [param more] ([part, colour,
## Transform3D] each), on the floor in use, tested as Share tests it.
func _tested(house: Array, more: Array) -> Dictionary:
	var world: BrickWorld = _main.get("_world")
	var store: ModelStore = _main.get("_store")
	ModelDocument.edit_world(world, "the probe's house", func() -> void:
		var gone: PackedInt64Array = []
		for brick: BrickWorld.Brick in world.bricks():
			if not store.scenery.has(brick.id):
				gone.append(brick.id)
		world.remove_bricks(gone)
		for t: Array in house + more:
			world.add_brick(str(t[0]), int(t[1]), t[2]))
	await _a_while(5)
	var text: String = await store.text_for_file(store.title, "the probe's house")
	var made: Dictionary = await SharedPages.attach_tested(text, store.library, store)
	return made.get("tested", {})


## Whether the whole test names [param part] as held by nothing.
func _named_loose(found: Dictionary, part: String) -> bool:
	var info: PartLibrary.PartInfo = (_main.get("_library") as PartLibrary).parts.get(part)
	var name: String = PartWords.english(info.name) if info != null else part
	return not _passes(found, "whole") and (Tested.said_all.get("whole", []) as Array).any(
		func(one: String) -> bool: return one.begins_with(name))


## The note Share shows its designer, drawn in German: [param part] said in
## German in it, and no words left in English.
func _in_german(found: Dictionary, part: String, what: String) -> void:
	var words: String = Tested.words(found)
	var drawn: String = TranslationServer.translate(words)
	var left: Array = Language.left_in_english(words)
	_check(not Tested.passed(found) and not part.is_empty() and drawn.contains(part) and left.is_empty(),
		"(c) %s: the note names \"%s\" in German, nothing left in English: \"%s\"%s" % [what, part, drawn,
			"" if left.is_empty() else " (English left: %s)" % str(left)])


func _passes(found: Dictionary, test: String) -> bool:
	return bool(((found.get("tests", {}) as Dictionary).get(test, {}) as Dictionary).get("ok", false))


func _why(found: Dictionary, test: String = "whole") -> String:
	return str(((found.get("tests", {}) as Dictionary).get(test, {}) as Dictionary).get("why", ""))


func _said(found: Dictionary) -> String:
	if not found.has("tests"):
		return "not tested: %s" % str(found.get("untested", found))
	return "%s (failed %s) whole: %s" % ["Tested" if Tested.passed(found) else "not Tested",
		",".join(Tested.failed(found)), _why(found)]


func _a_while(frames: int) -> void:
	for _n: int in frames:
		await process_frame


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "a first house is Tested with each of its own parts")
	quit(1 if _failures else 0)
