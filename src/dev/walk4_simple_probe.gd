## walk4_simple: appwalk3's F5 in Simple, at its cause (walk4 R5). Built on
## smrev's probe (its scenes and its plate). walk4's R4, a part refused for
## reaching into the plate under it, is parked (walk7: wheels and bogies stand
## 1 LDU under their cover, w6rev F1), and its case with it.
##
##   godot --headless --path . --script src/dev/walk4_simple_probe.gd -- --headless-ok
##   tools/probe.sh walk4_simple_probe -- --headless-ok
##   tools/probe.sh walk4_simple_probe -- --headless-ok --case=nothing
##
## --case= (all when not said):
##   nothing  R5. A drop with no ghost (aimed at nothing to stand on) puts
##            nothing down and says why, "Put it on the plate or on a brick";
##            before walk4 it went on to place and said "No room there".
## Exits non-zero when a check fails.
extends "res://src/dev/smrev_probe.gd"


func _probe_name() -> String:
	return "walk4_simple_probe"


func _run() -> void:
	if not await _start("nothing"):
		return
	for one: String in ["nothing"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"nothing":
				await _case_nothing()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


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
