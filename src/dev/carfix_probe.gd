## carfix: the untouched-car rule costs a car's worth of work at most, never a
## model's (carrev3 F1). Every case of carrev3_probe, with each ask of the rule
## timed: the first after every change, and again with nothing changed, each
## under 16 ms (a frame). ModelStore.as_shipped counts first (the parts, those
## in a sub-assembly, each step's, a cut, a light, a view, a program) and writes
## the model out only when all of them are the car's; and no write of a model
## moves what its answer is kept by. Headless (a CPU slot), a phone's layout;
## --desktop for a desktop's.
##
##   godot --headless --path . --script src/dev/carfix_probe.gd -- --headless-ok
##   tools/probe.sh carfix_probe -- --headless-ok [--desktop] [--case=cold,files,carback,held,art,big,subcache]
##
## --case= (all when not said): carrev3_probe's, each ask timed, and
##   cold     the car as a first visit opens it, the rule's answer forgotten:
##            the first ask writes the car (61 parts) and says untouched; what
##            that costs beside the autosave's own write of the car.
##   subcache (in place of carrev3's) the car, four parts made a sub-assembly,
##            the history forgotten: every ask under 16 ms, the first too, says
##            touched and New asks; and a write of the model moves nothing the
##            answer is kept by (paths_written, revision, outside, generation).
## Exits non-zero when a check fails.
extends "res://src/dev/carrev3_probe.gd"

## A frame at 60 Hz: what one ask of the rule may cost at most.
const ASK_MS := 16.0


func _run() -> void:
	if not await _start("cold,files,carback,held,art,big,subcache"):
		return
	_car_bytes = FileAccess.get_file_as_bytes(CAR)
	_tools = AppTools.new()
	_tools.app = _main
	_tools.assistant = _main.get("_assistant")
	print("carfix: the branch's rule here: %s" % str(_store.has_method("as_shipped")))
	for one: String in ["cold", "files", "carback", "held", "art", "big", "subcache"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"cold":
				await _case_cold()
			"files":
				await _case_files()
			"carback":
				await _case_carback()
			"held":
				await _case_held()
			"art":
				await _case_art()
			"big":
				await _case_big()
			"subcache":
				await _case_subcache()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _probe_name() -> String:
	return "carfix_probe"


## Both asks of New's rule timed (carrev3's), each under a frame.
func _timed_unsaved() -> Array:
	var timed: Array = super()
	_check("...New's ask under %.0f ms (the first %.1f ms, again %.1f ms)" % [ASK_MS, timed[1], timed[2]],
		float(timed[1]) < ASK_MS and float(timed[2]) < ASK_MS)
	return timed


## Both asks of the car's rule timed (carrev3's), each under a frame.
func _timed_untouched() -> Array:
	var timed: Array = super()
	_check("...the car's rule under %.0f ms (the first %.1f ms, again %.1f ms)" % [ASK_MS, timed[1],
		timed[2]], float(timed[1]) < ASK_MS and float(timed[2]) < ASK_MS)
	return timed


## Each change of carrev3's files case, and the first asks after it, timed:
## New's and the car's rule, before anything else asks.
func _change(kind: String) -> String:
	var said: String = await super(kind)
	var began: int = Time.get_ticks_usec()
	var unsaved: bool = _store.has_unsaved_work()
	var unsaved_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	began = Time.get_ticks_usec()
	var untouched: bool = _untouched()
	var untouched_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	_note2("...after %s, the first asks: unsaved %s in %.1f ms, untouched %s in %.1f ms (%d parts, example %s)"
		% [kind, str(unsaved), unsaved_ms, str(untouched), untouched_ms, _parts_now().size(),
		str(_store.example)])
	_check("...after %s, the first asks under %.0f ms (New's %.1f ms, the rule's %.1f ms)" % [kind, ASK_MS,
		unsaved_ms, untouched_ms], unsaved_ms < ASK_MS and untouched_ms < ASK_MS)
	if _store.example:
		_note2("...counted: %s" % _counted())
	return said


# -- the car's own write ---------------------------------------------------------------


func _case_cold() -> void:
	await _car_ready()
	await _frames(4)
	_store.set("_written_of", [])
	var began: int = Time.get_ticks_usec()
	var untouched: bool = _untouched()
	var cold_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	began = Time.get_ticks_usec()
	var again: bool = _untouched()
	var again_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	# Beside it, the write the autosave makes of the car after any change.
	began = Time.get_ticks_usec()
	_store.call("_saving", _store.title, false)
	var autosave_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	_note2("the car as a first visit opens it, the answer forgotten: untouched %s, the first ask %.1f ms (the car written), again %s in %.2f ms; the autosave's own write of the car %.1f ms"
		% [str(untouched), cold_ms, str(again), again_ms, autosave_ms])
	_note2("...counted: %s" % _counted())
	_check("...the car untouched (%s, again %s)" % [str(untouched), str(again)], untouched and again)
	_check("...asked again: nothing written (%.2f ms, under 1)" % again_ms, again_ms < 1.0)
	# The car's own write is what the first ask pays, at most: no more than the
	# autosave pays for the same car once anything changes, by more than a frame.
	_check("...the first ask costs the car's write at most (%.1f ms, the autosave's %.1f ms + %.0f)"
		% [cold_ms, autosave_ms, ASK_MS], cold_ms < autosave_ms * 2.0 + ASK_MS)


## What the rule counts of the car as it ships, and of the model now.
func _counted() -> String:
	if not _store.has_method("_counts_as_shipped"):
		return "(no counts on this build)"
	var rows: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id):
			rows.append([brick.unit, brick.group, brick.part_id, brick.color_code, brick.step])
	var held: Array = _store.call("_held_placements")
	for placement: LdrModel.Placement in held:
		rows.append([placement.unit, placement.group, _store.library.resolve(placement.part_id),
			placement.color_code, placement.step])
	var said: bool = bool(_store.call("_counts_as_shipped"))
	var shipped: Array = _store.get("_shipped_counts")
	var now: Array = ModelStore._tally(rows)
	var apart: Array = []
	if shipped.size() == 2:
		for key: Variant in now[1]:
			if (shipped[1][1] as Dictionary).get(key, 0) != now[1][key]:
				apart.append("%s: %d, shipped %d" % [key, now[1][key], (shipped[1][1] as Dictionary).get(key, 0)])
		for key: Variant in shipped[1][1]:
			if not (now[1] as Dictionary).has(key):
				apart.append("%s: 0, shipped %d" % [key, shipped[1][1][key]])
	return "shipped %d parts, %d kinds (plain %s); now %d parts (%d held), %d in a sub-assembly (shipped %s), %d kinds, apart: %s; cut %d, lights %d, views %d, program %d chars; counts say %s"\
		% [int(shipped[0]) if shipped.size() == 2 else -1, (shipped[1][1] as Dictionary).size() if shipped.size() == 2 else -1,
		str(_store.get("_shipped_plain")), rows.size(), held.size(), now[0],
		str(shipped[1][0]) if shipped.size() == 2 else "?", (now[1] as Dictionary).size(),
		"none" if apart.is_empty() else "; ".join(apart.slice(0, 6)), _world.cut_kept.size(),
		_world.scene_lights.size(), _world.saved_views.size(), _world.program.length(), str(said)]


# -- the rule's cache over a sub-assembly ------------------------------------------------


func _key_inputs() -> Array:
	return [BrickWorld.paths_written, _world.revision, _world.outside, _world.generation()]


func _case_subcache() -> void:
	await _car_ready()
	var shell: Shell = _main.get("_shell")
	_builder.clear_selection()
	for id: Variant in _plain_ids().slice(0, 4):
		_builder.select_brick(int(id), true)
	var path: String = shell.assemblies.make("Probe sub")
	await _frames(6)
	_builder.clear_selection()
	_builder.forget_history()
	await _frames(6)
	if not _store.has_method("as_shipped"):
		_note2("no rule on this build: sub-assembly %s, unsaved %s" % [path, str(_store.has_unsaved_work())])
		return
	var times: Array = []
	var said: Array = []
	for _n: int in 3:
		var at: int = Time.get_ticks_usec()
		said.append(_store.call("as_shipped"))
		times.append((Time.get_ticks_usec() - at) / 1000.0)
	var was: Array = _key_inputs()
	var at_write: int = Time.get_ticks_usec()
	var text: String = _store.saved_text()
	var write_ms: float = (Time.get_ticks_usec() - at_write) / 1000.0
	var now: Array = _key_inputs()
	var at_after: int = Time.get_ticks_usec()
	var after: bool = bool(_store.call("as_shipped"))
	var after_ms: float = (Time.get_ticks_usec() - at_after) / 1000.0
	var untouched: bool = _untouched()
	var asked: bool = await _new_asks()
	var shown: Array = times.map(func(ms: float) -> String: return "%.2f" % ms)
	_note2("the car, 4 parts made sub-assembly %s, history forgotten: as_shipped %s ms (said %s); Save's write of it %.1f ms (%d bytes) moved paths_written/revision/outside/generation %s -> %s; asked after it %.2f ms (%s); untouched %s; New asked %s"
		% [path, ", ".join(shown), str(said), write_ms, text.length(), str(was), str(now), after_ms,
		str(after), str(untouched), str(asked)])
	_check("...every ask under %.0f ms, the first too (%s ms)" % [ASK_MS, ", ".join(shown)],
		times.all(func(ms: float) -> bool: return ms < ASK_MS) and after_ms < ASK_MS)
	_check("...not the car as it ships (said %s, after a write %s; untouched %s)" % [str(said), str(after),
		str(untouched)], not said.has(true) and not after and not untouched)
	_check("...New keeps it, asking or beside it (asked %s, beside %s)" % [str(asked), str(_new_beside)],
		_new_keeps(asked))
	_check("...a write of the model moves nothing its answer is kept by (%s -> %s)" % [str(was), str(now)],
		was == now)
	await _to_full()
