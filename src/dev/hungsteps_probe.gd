## A part that hangs from a sub-assembly built on the side alone is not left
## hidden under it (designtested, 12-07), headless, through the app as it
## saves:
##
##   godot --headless --path . --script src/dev/hungsteps_probe.gd
##
## roofdesign's keeper (fixtures/house/keeper_roofdesign.ldr, as its designer
## saved it) failed Tested's steps test: "Step 57: Plate 1 x 2 is hidden behind
## what is already built". Eight 1 x 2 plates of its roof's halves stood in
## the main build, joined to nothing but the roof, which the planner builds in
## the hand and puts on whole: they could go in only after it, under it. The
## mend (HeldSteps) moves a part only within the main steps, where the walls
## and hinges hid them as well. The planner now works such a model out again
## with that sub-assembly built where it stands (Instructions._hung_from_side),
## and keeps it where fewer parts are left in the air or hidden.
##
## Opened as File > Open opens it, its steps taken off as Plan steps takes
## them, and saved as Save saves it (the order worked out, AuthorSteps'
## numbers written): with the planner's second look off, the saved file fails
## the steps test on a hidden 1 x 2 plate; with it, the file passes, every
## part in it and its parts the file's.
extends SceneTree

const FILE := "res://src/dev/fixtures/house/keeper_roofdesign.ldr"
const LODGE := "res://src/dev/fixtures/house/skilodge_designtested.ldr"

var _failures: int = 0
var _main: Node
var _store: ModelStore
var _world: BrickWorld
var _library: PartLibrary


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(900.0).timeout.connect(func() -> void:
		print("hungsteps_probe: not finished in 900 s")
		quit(1))
	SaveTo.native = false
	_main = (load("res://src/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	for _n: int in 30:
		await process_frame
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_store = _main.get("_store")
	_store.keeps = false
	_world = _main.get("_world")
	_library = _main.get("_library")
	if Exact.shape_for(_library, "3001") == null:
		print("hungsteps probe: SKIPPED, no exact shapes in this build")
		quit(3)
		return
	var text: String = FileAccess.get_file_as_string(FILE)

	print("\nthe keeper, its steps planned again and saved, the planner's second look off")
	Instructions.reopens = false
	var alone: Dictionary = await _saved_and_tested(text)
	Instructions.reopens = true
	print("  steps: %s" % _why(alone, "steps"))
	# A part's size as its name says it since PartWords (9cead6c29): "1×2".
	_ok(not _passes(alone, "steps") and _why(alone, "steps").contains("Plate 1×2 is hidden"),
		"without it the saved steps hide a 1 x 2 plate of the roof: %s" % _why(alone, "steps").left(160))

	print("\nthe same, with it")
	var mended: Dictionary = await _saved_and_tested(text)
	print("  steps: %s; the mend said %s" % [_why(mended, "steps"), str(HeldSteps.said)])
	_ok(_passes(mended, "steps"), "the saved steps put every part onto what is built, in sight: %s"
		% _why(mended, "steps"))
	_ok(_passes(mended, "whole") and _passes(mended, "stands"),
		"...and it still stands at every step and is one piece: stands %s, whole %s" % [
			_passes(mended, "stands"), _passes(mended, "whole")])
	_ok(int(mended.get("parts", 0)) == int(alone.get("parts", -1)) and int(mended.get("parts", 0)) > 500,
		"...every part in it: %d parts, as without it" % int(mended.get("parts", 0)))

	# designtested's own ski lodge: its chimney's 2 x 6 plate on the roof's
	# studs and on its chimney's brick, which goes in with it in its step.
	print("\nthe ski lodge, its chimney plate on the roof built in the hand")
	var lodge: String = FileAccess.get_file_as_string(LODGE)
	Instructions.reopens = false
	var lodge_alone: Dictionary = await _saved_and_tested(lodge)
	Instructions.reopens = true
	var lodge_mended: Dictionary = await _saved_and_tested(lodge)
	print("  without: %s\n  with: %s" % [_why(lodge_alone, "steps"), _why(lodge_mended, "steps")])
	_ok(not _passes(lodge_alone, "steps") and _why(lodge_alone, "steps").contains("Plate 2×6 is hidden")
			and _passes(lodge_mended, "steps") and _passes(lodge_mended, "stands"),
		"hidden under the roof without it, in sight with it, standing at every step")

	print("%d FAILED" % _failures if _failures else
		"a part hanging from a sub-assembly built on the side is built with it where it stands, in sight")
	quit(1 if _failures else 0)


## [param text] opened, its steps taken off (Plan steps), saved as a save
## writes it, and the saved text tested as a share tests it: Tested's finding.
func _saved_and_tested(text: String) -> Dictionary:
	_store.open_text(text, "keeper")
	for _n: int in 20:
		await process_frame
	AuthorSteps.cleared(_world, _store.scenery)
	# As Save writes a model of 300 parts or more: the order worked out a
	# slice at a time (Instructions.plan_paced), the numbers written.
	var job: Working.Job = Working.begin("Saving", 0, true)
	var saved: String = await _store.to_text_paced("keeper", job)
	job.end()
	return (await SharedPages.attach_tested(saved, _library, _store))["tested"]


func _ok(passed: bool, said: String) -> void:
	print("  %s  %s" % ["ok  " if passed else "FAIL", said])
	if not passed:
		_failures += 1


func _passes(found: Dictionary, test: String) -> bool:
	return bool(((found.get("tests", {}) as Dictionary).get(test, {}) as Dictionary).get("ok", false))


func _why(found: Dictionary, test: String) -> String:
	return str(((found.get("tests", {}) as Dictionary).get(test, {}) as Dictionary).get("why", ""))
