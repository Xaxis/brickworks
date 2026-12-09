## simplestart4: the example car is untouched exactly when Save would write it
## as it ships (ModelStore.as_shipped: saved_text is the car's file byte for
## byte, nothing to undo or redo, nothing in hand), and steps forgotten over a
## model mark it changed (Builder.forgot_hook, ModelStore.forgot). What
## carreview, simplestart3 and carrev2 did not drive. Headless (a CPU slot),
## a phone's layout; --desktop for a desktop's.
##
##   godot --headless --path . --script src/dev/simplestart4_probe.gd -- --headless-ok
##   tools/probe.sh simplestart4_probe -- --headless-ok [--desktop] [--case=bytes,cache,redo,forget,example]
##
## --case= (all when not said):
##   bytes    the car as a first visit opens it: Save would write its file
##            byte for byte, and the rule says untouched; New asks nothing.
##   cache    the rule asked again with nothing changed costs no write; a
##            light set past the store (no step, no mark) and a view kept
##            are read at once, and taken out again the car is the car.
##   redo     the car painted, then the paint undone: Save would write the car,
##            but its Redo is the person's: not untouched, New asks, Simple
##            keeps it; the Redo then forgotten (a session's start), nothing of
##            the paint is in it: the car again.
##   forget   the person's own file: a model with steps in its history, then
##            the file opened over it (the history forgotten over an empty
##            world): New asks nothing; painted, then the history forgotten
##            by each caller over the model as it stands (Together.start and
##            _stop, a bare forget_history): New asks every time, the autosave
##            holds the paint.
##   example  another example (res://models/house.ldr): painted, then the
##            history forgotten: New asks; opened and only forgotten over
##            (nothing to undo): New asks nothing.
## Exits non-zero when a check fails.
extends "res://src/dev/carrev2_probe.gd"

const OTHER_EXAMPLE := "res://models/house.ldr"


func _run() -> void:
	if not await _start("bytes,cache,redo,forget,example"):
		return
	_car_bytes = FileAccess.get_file_as_bytes(CAR)
	_tools = AppTools.new()
	_tools.app = _main
	_tools.assistant = _main.get("_assistant")
	for one: String in ["bytes", "cache", "redo", "forget", "example"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"bytes":
				await _case_bytes4()
			"cache":
				await _case_cache()
			"redo":
				await _case_redo()
			"forget":
				await _case_forget()
			"example":
				await _case_example()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _probe_name() -> String:
	return "simplestart4_probe"


# -- the car's bytes ----------------------------------------------------------------------


func _case_bytes4() -> void:
	await _car_ready()
	var written: PackedByteArray = _store.saved_text().to_utf8_buffer()
	_note2("the car as a first visit opens it: Save would write %d bytes, its file %d, the same %s; %s"
		% [written.size(), _car_bytes.size(), str(written == _car_bytes), _marks()])
	_check("the car as a first visit opens it: Save would write its file byte for byte",
		written == _car_bytes)
	_check("...and the rule says untouched (%s)" % str(_untouched()), _untouched())
	_check("...and New asks nothing (unsaved work %s)" % str(_store.has_unsaved_work()),
		not _store.has_unsaved_work())


# -- the answer read from what is there, worked out once a change ------------------------


## How long [param asks] asks of the rule take, in ms, and what the last said.
func _timed(asks: int) -> Array:
	var began: int = Time.get_ticks_usec()
	var said: bool = false
	for _n: int in asks:
		said = _untouched()
	return [(Time.get_ticks_usec() - began) / 1000.0, said]


func _case_cache() -> void:
	await _car_ready()
	await _frames(4)
	_store.set("_written_of", [])
	var cold: Array = _timed(1)
	var warm: Array = _timed(100)
	# Beside it, what the autosave already does in one frame after a change
	# to a model this small (ModelStore.tick, under PACED_FROM parts): the
	# car's text made once without its steps.
	var began: int = Time.get_ticks_usec()
	_store.call("_saving", _store.title, false)
	var autosave_ms: float = (Time.get_ticks_usec() - began) / 1000.0
	_note2("the rule over the untouched car: the first ask %.2f ms, 100 more %.2f ms in all; the autosave's own text of the car %.2f ms"
		% [cold[0], warm[0], autosave_ms])
	_check("...asked again with nothing changed, nothing is written out again (100 asks %.2f ms, the first %.2f)"
		% [warm[0], cold[0]], warm[1] and float(warm[0]) < 5.0)
	# A light set past the store: no step, nothing marked, only what Save
	# would write changes.
	_world.scene_lights = [SceneLights.made("point", AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80)))]
	var lit: bool = _untouched()
	var lit_unsaved: bool = _store.has_unsaved_work()
	_world.scene_lights = []
	var unlit: bool = _untouched()
	_note2("a light set past the store: untouched %s, unsaved %s; taken out: untouched %s; %s" % [str(lit),
		str(lit_unsaved), str(unlit), _marks()])
	_check("a light set past the store (no step, no mark): not the car at once (untouched %s), New asks (%s)"
		% [str(lit), str(lit_unsaved)], not lit and lit_unsaved)
	_check("...taken out, in the same frame: the car again (untouched %s)" % str(unlit), unlit)
	_shell().saved_views().save_now("From the front")
	var viewed: bool = _untouched()
	_world.saved_views = []
	var unviewed: bool = _untouched()
	_check("a view kept: not the car at once (untouched %s); taken out: the car again (%s)"
		% [str(viewed), str(unviewed)], not viewed and unviewed)
	await _frames(4)


# -- Redo is the person's ----------------------------------------------------------------


func _case_redo() -> void:
	await _car_ready()
	var had: Array = _parts_now()
	_builder.paint_brick(int(_plain_ids()[3]), 14)
	await _frames(2)
	_undo_full()
	await _frames(4)
	var same: bool = _store.saved_text() == _car_text
	var redo: int = (_builder.get("_redo") as Array).size()
	var untouched: bool = _untouched()
	var unsaved: bool = _store.has_unsaved_work()
	_note2("the car painted, the paint undone: Save would write the car %s, redo %d, untouched %s, unsaved %s"
		% [str(same), redo, str(untouched), str(unsaved)])
	_check("...Save would write the car as it ships, and there is a Redo, so the case means something",
		same and redo > 0)
	_check("the car painted, then undone: its Redo is the person's, not the untouched car (%s); New asks (%s)"
		% [str(untouched), str(unsaved)], not untouched and unsaved)
	var got: Array = await _simple_now(had)
	_check("...then Simple: kept, nothing asked, the Redo there (%s, asked %s, redo %d)" % [got[0],
		str(got[1]), (_builder.get("_redo") as Array).size()], got[0] == "kept" and not got[1]
		and (_builder.get("_redo") as Array).size() > 0)
	# Redo's steps alone forgotten: nothing of the paint is in the car.
	_builder.forget_history()
	await _frames(4)
	var after: bool = _untouched()
	var after_unsaved: bool = _store.has_unsaved_work()
	_note2("...the Redo forgotten (nothing to undo): untouched %s, unsaved %s; %s" % [str(after),
		str(after_unsaved), _marks()])
	_check("...its Redo forgotten, nothing of the paint in it: the car as it ships again (untouched %s, unsaved %s)"
		% [str(after), str(after_unsaved)], after and not after_unsaved)
	await _to_full()


# -- forgetting steps over the model as it stands ------------------------------------------


func _paint_one() -> void:
	var brick: BrickWorld.Brick = _world.get_brick(int(_plain_ids()[0]))
	_builder.paint_brick(brick.id, 1 if brick.color_code != 1 else 4)
	await _frames(6)


func _case_forget() -> void:
	# A model with steps in its history, then the person's own file opened
	# over it: the open forgets that history over an empty world.
	await _car_ready()
	await _paint_one()
	var depth: int = _builder.history_depth()
	var path: String = _own_path()
	var opened: bool = await _open(path)
	var fresh: bool = _store.has_unsaved_work()
	_note2("a model painted (undo %d), then the person's own file opened over it: opened %s, unsaved %s; %s"
		% [depth, str(opened), str(fresh), _marks()])
	_check("a model with steps, then the person's own file opened over it: New asks nothing over the file (unsaved %s)"
		% str(fresh), opened and depth > 0 and not fresh)

	# Painted, then the history forgotten by each caller over the model.
	for how: String in ["Together.start (its forget_history)", "Together._stop", "forget_history"]:
		_empty_saves()
		opened = await _open(_own_path())
		_store.keeps = true
		await _paint_one()
		var painted: bool = _store.has_unsaved_work()
		var together: Together = _together()
		match how:
			"Together.start (its forget_history)":
				together = await _session_alone()
				_builder.forget_history()
			"Together._stop":
				together = await _session_alone()
				together._stop("probe")
				await _frames(4)
			"forget_history":
				_builder.forget_history()
		await _frames(4)
		var asks: bool = _store.has_unsaved_work()
		var new_asked: bool = await _new_asks()
		await _autosave_long()
		# Its parts as Save would write them, the paint among them. The
		# autosave writes no STEP lines of its own (ModelStore.tick), so
		# the parts are compared, not the whole text.
		var kept: String = _autosave_bytes().get_string_from_utf8()
		var now: String = _store.saved_text()
		var painted_kept: bool = not kept.is_empty() and _part_lines(kept) == _part_lines(now) \
			and _part_lines(kept) != _part_lines(FileAccess.get_file_as_string(SS_HOUSE))
		_note2("own file painted (unsaved %s), then %s: undo %d, unsaved %s, New asked %s, autosave holds the model %s; %s"
			% [str(painted), how, _builder.history_depth(), str(asks), str(new_asked), str(painted_kept), _marks()])
		if not painted_kept:
			_note2("...the autosave %d bytes (the file as opened %s), Save would write %d; pending %s, keeps %s, autosaves %d, first line apart: %s"
				% [kept.length(), str(kept == FileAccess.get_file_as_string(SS_HOUSE)), now.length(),
				str(_store.get("_pending")), str(_store.keeps), int(_store.get("_autosaves")), _apart(kept, now)])
		_check("own file painted, then %s: New keeps the paint, asking before it goes or beside it (unsaved %s, asked %s, beside %s)"
			% [how, str(asks), str(new_asked), str(_new_beside)], painted and asks and _new_keeps(new_asked))
		_check("...and the autosave holds its parts as they stand, the paint among them (%s)" % str(painted_kept),
			painted_kept)
		if together != null and together.live:
			await together.end()
			await _frames(6)
		_store.keeps = false
	_empty_saves()
	await _to_full()


## The part lines of [param text], sorted.
func _part_lines(text: String) -> Array:
	var lines: Array = []
	for line: String in text.split("\n"):
		if line.strip_edges().begins_with("1 "):
			lines.append(line.strip_edges())
	lines.sort()
	return lines


## The first line where [param a] and [param b] differ, both sides, or "none".
func _apart(a: String, b: String) -> String:
	var one: PackedStringArray = a.split("\n")
	var two: PackedStringArray = b.split("\n")
	for i: int in maxi(one.size(), two.size()):
		var x: String = one[i] if i < one.size() else "(end)"
		var y: String = two[i] if i < two.size() else "(end)"
		if x != y:
			return "line %d: \"%s\" / \"%s\"" % [i + 1, x.c_escape(), y.c_escape()]
	return "none"


# -- another example ---------------------------------------------------------------------


func _case_example() -> void:
	await _car_ready()
	_main.call("clear_model")
	await _frames(3)
	_main.call("_open", OTHER_EXAMPLE)
	await _settled()
	var example: bool = bool(_store.get("example"))
	var fresh: bool = _store.has_unsaved_work()
	_builder.forget_history()
	await _frames(4)
	var only_forgot: bool = _store.has_unsaved_work()
	_note2("%s opened: example %s, unsaved %s; forgotten over with nothing to undo: unsaved %s"
		% [OTHER_EXAMPLE.get_file(), str(example), str(fresh), str(only_forgot)])
	_check("another example just opened: New asks nothing (example %s, unsaved %s)" % [str(example),
		str(fresh)], example and not fresh)
	_check("...a history with nothing in it forgotten over it: still nothing (unsaved %s)" % str(only_forgot),
		not only_forgot)
	await _paint_one()
	var painted: bool = _store.has_unsaved_work()
	_builder.forget_history()
	await _frames(4)
	var after: bool = _store.has_unsaved_work()
	_note2("...painted: unsaved %s; the history forgotten: unsaved %s, undo %d; %s" % [str(painted), str(after),
		_builder.history_depth(), _marks()])
	_check("another example painted, then its history forgotten: New asks before the paint goes (unsaved %s, then %s)"
		% [str(painted), str(after)], painted and after)
	await _to_full()
