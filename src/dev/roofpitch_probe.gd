## A pitched roof on hinges, as a design says it (roofpitch).
##
##   godot --headless --path . --script src/dev/roofpitch_probe.gd
##
## BrickManBill's town shop came last in 12 of 12 blind trials for a roof "a
## staircase of bricks": its designer laid rings of 45 degree slopes, one stud in
## and one brick up, believing the app had no hinge. A section has one, but it
## took any angle, even past what the real hinge turns, and a long panel hung on
## one 1 x 2 hinge at a corner unless its others were laid by hand. This asks
## that a small house's two roof halves on tilting hinges, hinges: 2 each, hold
## as one piece with their second pairs laid where the far end of each half is;
## that an edit and a repeat keep every pair; and that a hinge set past its
## travel, or a click hinge between its clicks, or more hinges than its parts
## hold, is refused with the reason, while hinges false is as if not said.
extends SceneTree

var _failures: int = 0
var _assistant: Assistant
var _library: PartLibrary


func _initialize() -> void:
	_run()


func _run() -> void:
	_library = PartLibrary.new()
	if not _library.load_catalogue():
		print("no catalogue")
		quit(1)
		return
	var world := BrickWorld.new()
	world.library = _library
	get_root().add_child(world)
	var builder := Builder.new()
	builder.world = world
	builder.library = _library
	get_root().add_child(builder)
	_assistant = Assistant.new()
	_assistant.library = _library
	_assistant.world = world
	_assistant.builder = builder
	get_root().add_child(_assistant)
	await process_frame

	_roof()
	_travel()
	_counts()
	_edit_and_repeat()

	print("")
	print("%s: %d failure%s" % ["PASS" if _failures == 0 else "FAIL", _failures,
		"" if _failures == 1 else "s"])
	quit(0 if _failures == 0 else 1)


## A house 6 studs square, its walls tied by a plate, and a roof of two halves
## on tilting hinges along the side walls' tops: the left rising to +x at
## [param left], the right to -x at minus it.
static func _house(kind: String, left: float, hinges: Variant) -> Dictionary:
	var halves: Array = []
	for side: Array in [["roof left", 0, left], ["roof right", 5, -left]]:
		var section := {"name": side[0], "x": side[1], "y": 4, "z": 0, "roll": side[2],
			"hinge": kind, "hinge_color": 70}
		if hinges != null:
			section["hinges"] = hinges
		halves.append(section)
	return {"name": "roofpitch house", "sections": halves, "bricks": [
		{"part": "3009", "color": 15, "x": 0, "y": 0, "z": 0, "rot": 1},
		{"part": "3009", "color": 15, "x": 5, "y": 0, "z": 0, "rot": 1},
		{"part": "3010", "color": 15, "x": 1, "y": 0, "z": 0, "rot": 0},
		{"part": "3010", "color": 15, "x": 1, "y": 0, "z": 5, "rot": 0},
		{"part": "3958", "color": 70, "x": 0, "y": 3, "z": 0, "rot": 0},
		{"part": "3032", "color": 320, "x": 0, "y": 0, "z": 0, "rot": 1, "section": "roof left"},
		{"part": "3032", "color": 320, "x": -3, "y": 0, "z": 0, "rot": 1,
			"section": "roof right"}]}


## Where each of a part's placements stands, as "x,z" in studs, sorted.
static func _where(model: Assistant.Model, part: String) -> Array:
	var out: Array = []
	for placement: Assistant.Placement in model.placements:
		if placement.part == part:
			out.append("%s:%s,%s" % [placement.section, Assistant.Placement._num(placement.x),
				Assistant.Placement._num(placement.z)])
	out.sort()
	return out


func _roof() -> void:
	print("")
	print("  a pitched roof of two halves, each on two tilting hinges")
	var model: Assistant.Model = _assistant._read_model(_house("tilting", 45.0, 2))
	var bases: Array = _where(model, "3937")
	var tops: Array = _where(model, "3938")
	_check("two bases along each eave, the second at the far end of its half: %s" % [bases],
		bases == [":0,0", ":0,4", ":5,0", ":5,4"])
	_check("and two tops in each half, the same stud apart: %s" % [tops],
		tops == ["roof left:0,0", "roof left:0,4", "roof right:0,0", "roof right:0,4"])
	var verdict: Dictionary = _assistant._check(model, true)
	# Held through its hinges, its only faults the roof's own (roofbuild, 12-07): two 4-stud halves
	# tipped 45 degrees reach 2.8 studs across each, so on a house 6 wide their tops stop apart with
	# nothing over the slit or under their tops, which the check now says (src/dev/roofcheck_probe.gd).
	var summary: String = str(verdict["summary"])
	_check("it holds, held through its hinges; its only faults the roof's ridge and rest: %s" % summary,
		summary.contains("roof ridge") and summary.contains("roof resting")
			and summary.begins_with("%d problems" % 3))
	if not summary.begins_with("3 problems"):
		print("     %s" % str(verdict["feedback"]).replace("\n", " ").left(600))
	var feedback: String = str(verdict.get("feedback", ""))
	_check("and the check says its ridge is a slit, with the fix",
		feedback.contains("slit of open air") and feedback.contains("cos(pitch)"))
	# Said without hinges, one pair a half, as a design always had it.
	var one: Assistant.Model = _assistant._read_model(_house("tilting", 45.0, null))
	_check("without hinges each half has the one pair it always had: %s" % [_where(one, "3937")],
		_where(one, "3937") == [":0,0", ":5,0"])
	var none: Assistant.Model = _assistant._read_model(_house("tilting", 45.0, false))
	_check("hinges false is as if not said: %s" % [_where(none, "3937")],
		_where(none, "3937") == [":0,0", ":5,0"] and _odd(none).is_empty())


## Why the model's sections could not be read as asked, joined; "" for none.
static func _odd(model: Assistant.Model) -> String:
	var said := PackedStringArray()
	for section: Assistant.Section in model.sections.values():
		if not section.odd.is_empty():
			said.append(section.odd)
	return " | ".join(said)


func _travel() -> void:
	print("")
	print("  a hinge turns only as far as the real one does")
	for case: Array in [["tilting", 45.0, ""], ["tilting", 95.0, ""],
			["tilting", 120.0, "at most 95 degrees"], ["click", 45.0, ""],
			["click", 67.5, ""], ["click", 30.0, "every 22.5 degrees"],
			["click", 112.5, "at most 90 degrees"]]:
		if not Hinges.available(str(case[0]), _library):
			print("     (%s: this build's parts do not say where its joint is)" % case[0])
			continue
		var model: Assistant.Model = _assistant._read_model(_house(case[0], case[1], null))
		var odd: String = _odd(model)
		var want: String = case[2]
		_check("a %s hinge at %s: %s" % [case[0], Assistant.Placement._num(case[1]),
			odd if not odd.is_empty() else "stands"],
			odd.is_empty() if want.is_empty() else odd.contains(want))
	# Refused, the check says why, not only that it overlaps.
	var past: Dictionary = _assistant._check(_assistant._read_model(_house("tilting", 120.0, null)),
		true)
	_check("the check refuses it and names the hinge's travel",
		not bool(past["ok"]) and str(past["feedback"]).contains("turns at most 95 degrees"))


func _counts() -> void:
	print("")
	print("  more hinges than the half holds, or not a count")
	for case: Array in [[9, "only 3 fit"], ["many", "a whole number from 1 to"],
			[2.5, "a whole number from 1 to"], [1, ""], [3, ""]]:
		var model: Assistant.Model = _assistant._read_model(_house("tilting", 45.0, case[0]))
		var odd: String = _odd(model)
		_check("hinges %s: %s" % [JSON.stringify(case[0]), odd if not odd.is_empty() else "laid"],
			odd.is_empty() if str(case[1]).is_empty() else odd.contains(str(case[1])))
	var three: Assistant.Model = _assistant._read_model(_house("tilting", 45.0, 3))
	_check("hinges 3 spreads them to the far end: %s" % [_where(three, "3937")],
		_where(three, "3937") == [":0,0", ":0,2", ":0,4", ":5,0", ":5,2", ":5,4"])
	# Turned about the upright, a half's bases stand in its hinge's frame, the
	# second along the line in that frame as the first is at its origin.
	var turned_args: Dictionary = _house("tilting", 45.0, 2)
	(turned_args["sections"][0] as Dictionary)["yaw"] = 90
	var turned: Assistant.Model = _assistant._read_model(turned_args)
	var framed: Array = _where(turned, "3937").filter(func(s: String) -> bool:
		return s.begins_with("roof left hinge:"))
	_check("a half turned about the upright has both bases in its hinge's frame: %s" % [framed],
		framed == ["roof left hinge:0,0", "roof left hinge:0,4"])


func _edit_and_repeat() -> void:
	print("")
	print("  an edit and a repeat keep every pair")
	var model: Assistant.Model = _assistant._read_model(_house("tilting", 45.0, 2))
	var was: Assistant.Section = model.sections["roof left"]
	var now: Assistant.Section = Assistant.Section.from_dict({"name": "roof left", "hinges": 3},
		was)
	model.sections["roof left"] = now
	_assistant._rehinge(model, now, was)
	_check("an edit to hinges 3 takes the old pairs off and lays three: %s"
		% [_where(model, "3937")],
		_where(model, "3937") == [":0,0", ":0,2", ":0,4", ":5,0", ":5,4"])
	_check("and three tops in the half: %s" % [_where(model, "3938")],
		_where(model, "3938") == ["roof left:0,0", "roof left:0,2", "roof left:0,4",
			"roof right:0,0", "roof right:0,4"])
	var args: Dictionary = _house("tilting", 45.0, 2)
	args["repeat_section"] = [{"from": "roof left", "times": 1, "dz": 6}]
	var repeated: Assistant.Model = _assistant._read_model(args)
	var copies: Array = _where(repeated, "3937").filter(func(s: String) -> bool:
		return s.begins_with(":0,"))
	_check("a repeated half lays its copy's second base too: %s" % [copies],
		copies == [":0,0", ":0,10", ":0,4", ":0,6"])


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
