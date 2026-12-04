## How long edit_model's tie to its read (Assistant._changed_since_read) takes
## in the one frame an edit lands, on Orthanc (about 10,100 parts), and that
## it still finds what changed: a part the edit paints, painted meanwhile; a
## part it moves, moved; the whole model turned (no history event a part).
## Before, the tie compared every part read and boxed every part standing:
## 55-97 ms on Orthanc (tfq5's time_read.log). Bars: under 5 ms with nothing
## changed since the read, under 16 ms with one part laid.
##
##   godot --headless --path . --script src/dev/read_tie_probe.gd
##   tools/probe.sh read_tie_probe
extends SceneTree

const ROUNDS := 3
var _main: Node
var _fails: int = 0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _run() -> void:
	await process_frame
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 150:
		await process_frame
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null:
		playback.stop()
	var store: ModelStore = _main.get("_store")
	var world: BrickWorld = _main.get("_world")
	_main.call("clear_model")
	for _n: int in 3:
		await process_frame
	store.open("res://models/orthanc.ldr")
	for _n: int in 3000:
		if store.awaited.is_empty():
			break
		await process_frame
	for _n: int in 30:
		await process_frame
	var parts: int = world.brick_count()
	print("orthanc: %d parts" % parts)
	_check("Orthanc open (%d parts)" % parts, parts > 9000)
	var assistant: Node = _main.get("_assistant")
	var quiet: Array = []
	var laid_ms: Array = []
	for round: int in ROUNDS:
		var edited: Variant = assistant.call("_edit", {"add": [{"part": "3001", "color": 2,
			"x": 400, "y": 0, "z": 400, "rot": 0}]})
		var plan: Array = assistant.call("_edit_plan", edited)
		var t0: int = Time.get_ticks_usec()
		var said: String = assistant.call("_changed_since_read", edited, plan)
		var t1: int = Time.get_ticks_usec()
		# The person laid one part meanwhile, far from the edit.
		var laid: int = world.add_brick("3001", 1, Transform3D(Basis.IDENTITY, Vector3(-4000, 24, -4000)))
		var t2: int = Time.get_ticks_usec()
		var said2: String = assistant.call("_changed_since_read", edited, plan)
		var t3: int = Time.get_ticks_usec()
		world.remove_brick(laid)
		quiet.append((t1 - t0) / 1000.0)
		laid_ms.append((t3 - t2) / 1000.0)
		print("round %d: tie, nothing since %.2f ms \"%s\"; one laid far off %.2f ms \"%s\""
			% [round, quiet[-1], said.left(40), laid_ms[-1], said2.left(40)])
		_check("round %d: nothing since, the edit goes on" % round, said.is_empty())
		_check("round %d: one part laid far off, the edit goes on" % round, said2.is_empty())
		await process_frame
	_check("nothing since: worst of %d under 5 ms (%.2f)" % [ROUNDS, quiet.max()], quiet.max() < 5.0)
	_check("one laid: worst of %d under 16 ms (%.2f)" % [ROUNDS, laid_ms.max()], laid_ms.max() < 16.0)

	# What changed is still found from the record.
	var some: BrickWorld.Brick = null
	for brick: BrickWorld.Brick in world.bricks():
		if not store.scenery.has(brick.id):
			some = brick
			break
	var other: int = 4 if some.color_code != 4 else 1
	var paint: Variant = assistant.call("_edit", {"recolor": [{"bricks": [some.id], "color": other}]})
	var paint_plan: Array = assistant.call("_edit_plan", paint)
	world.recolor_brick(some.id, 14 if other != 14 else 2)
	var said3: String = assistant.call("_changed_since_read", paint, paint_plan)
	_check("a part the edit paints, painted meanwhile: not applied (\"%s\")" % said3.left(60),
		said3.begins_with("Not applied"))
	var move: Variant = assistant.call("_edit", {"move": [{"bricks": [some.id], "dx": 2, "dy": 0, "dz": 0}]})
	var move_plan: Array = assistant.call("_edit_plan", move)
	world.move_brick(some.id, some.transform.translated(Vector3(0, 0, 40)))
	var said4: String = assistant.call("_changed_since_read", move, move_plan)
	_check("a part the edit moves, moved meanwhile: not applied (\"%s\")" % said4.left(60),
		said4.begins_with("Not applied"))
	var turn: Variant = assistant.call("_edit", {"move": [{"bricks": [some.id], "dx": 2, "dy": 0, "dz": 0}]})
	var turn_plan: Array = assistant.call("_edit_plan", turn)
	var t4: int = Time.get_ticks_usec()
	_main.call("_turn_model", 1)
	var t5: int = Time.get_ticks_usec()
	var said5: String = assistant.call("_changed_since_read", turn, turn_plan)
	var t6: int = Time.get_ticks_usec()
	print("turned whole in %.1f ms; tie after %.1f ms" % [(t5 - t4) / 1000.0, (t6 - t5) / 1000.0])
	_check("the whole model turned meanwhile: not applied (\"%s\")" % said5.left(60),
		said5.begins_with("Not applied"))
	print("read_tie: %d FAIL" % _fails)
	_main.queue_free()
	await process_frame
	quit(1 if _fails > 0 else 0)
