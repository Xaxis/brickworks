## walk4_simple: appwalk3's F4 and F5 in Simple, each at its cause (walk4 R4, R5).
## Built on smrev's probe (its scenes and its plate).
##
##   godot --headless --path . --script src/dev/walk4_simple_probe.gd -- --headless-ok
##   tools/probe.sh walk4_simple_probe -- --headless-ok
##   tools/probe.sh walk4_simple_probe -- --headless-ok --case=plate
##
## --case= (all when not said):
##   plate    R4. SimpleLayer._into_plate, which refuses a part that would
##            reach down into the plate under it: the plate's top is where
##            it reads it (0), a 2 x 4 seated on the plate is not into it (a
##            drop onto the plate is never refused), the same 2 x 4 half a
##            brick lower is.
##   nothing  R5. A drop with no ghost (aimed at nothing to stand on) puts
##            nothing down and says why, "Put it on the plate or on a brick";
##            before walk4 it went on to place and said "No room there".
## Exits non-zero when a check fails.
extends "res://src/dev/smrev_probe.gd"


func _probe_name() -> String:
	return "walk4_simple_probe"


func _run() -> void:
	if not await _start("plate,nothing"):
		return
	for one: String in ["plate", "nothing"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"plate":
				await _case_plate()
			"nothing":
				await _case_nothing()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _case_plate() -> void:
	if not await _base("3001"):
		return
	_check("the plate's top, where a 2 x 4 put on it stands, is at 0 as _into_plate reads it (%.2f)" % _plate_top,
		absf(_plate_top) < 1.0)
	var sunk := Transform3D(_t0.basis, _t0.origin - Vector3.UP * 12.0)
	_check("a 2 x 4 seated on the plate is not into the plate",
		not bool(_simple.call("_into_plate", "3001", _t0)))
	_check("the same 2 x 4 half a brick lower is into the plate",
		bool(_simple.call("_into_plate", "3001", sunk)))


func _case_nothing() -> void:
	if not await _base("3001"):
		return
	var count: int = _world.brick_count()
	_simple.call("_take", "3001")
	await _frames(2)
	_builder.hide_preview()
	_simple.call("_put_down")
	await _frames(2)
	var why: String = str((_simple.get("last_drop") as Dictionary).get("why", ""))
	var said: String = str(_simple.get("_said"))
	_check("a drop with no ghost puts nothing down: %d parts, as before it (%d)" % [_world.brick_count(), count],
		_world.brick_count() == count)
	_check("and says why: \"%s\" (%s)" % [said, why],
		why == "off the plate" and said == "Put it on the plate or on a brick")
	_simple.call("_put_hand_away")
	await _frames(2)
