## carrev3: a fresh review of simplestart4 (the example car untouched exactly
## while Save would write car.ldr byte for byte; files on pre261's "as it was
## opened" clause plus ModelStore.forgot). Where the person's work could be
## lost or New could nag. Headless (a CPU slot), a phone's layout; --desktop
## for a desktop's. Runs on pre261 too (the branch's calls guarded).
##
##   godot --headless --path . --script src/dev/carrev3_probe.gd -- --headless-ok
##   tools/probe.sh carrev3_probe -- --headless-ok [--desktop] [--case=files,carback,held,art,big]
##
## --case= (all when not said):
##   files    the person's own file opened three ways (File › Open from their
##            saves, a file from disk outside them, a session's open_model),
##            then New with nothing done (must not ask), and after one change
##            each (a paint, a guest's paint in a Build together session that
##            then ended, a cut kept, a session's set_floor): must ask. And the
##            example car beside them, the same changes. --opens=0,3 picks
##            which of the four (by their order here).
##   carback  the car painted, then painted back by hand: what Save writes is
##            the car; what the rule says, New, Simple, the autosave, and what
##            a start would bring back of it.
##   held     the car, a part lifted and held: the rule, New, Simple, the
##            autosave; then put back.
##   art      Brick Art (make_art) laid over the car, and over another
##            example: New must ask; the first ask's cost.
##   big      Orthanc opened as an example: the first ask's cost (none should
##            pay a write but the car); then Orthanc put into the car as a
##            sub-assembly (open_model into) and the history forgotten (as a
##            session's start does): New must ask, and what the first ask costs.
##   subcache the car, four parts made a sub-assembly, the history forgotten:
##            the rule asked three times running, and what one write of the
##            model moves of what its cache is keyed on.
## Exits non-zero when a check fails.
extends "res://src/dev/simplestart4_probe.gd"

const ART_SVG := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 64 64'><rect width='64' height='64' fill='#0055BF'/><circle cx='32' cy='32' r='18' fill='#F2CD37'/><rect x='6' y='44' width='52' height='12' fill='#237841'/></svg>"


func _run() -> void:
	if not await _start("files,carback,held,art,big,subcache,burst,undone"):
		return
	_car_bytes = FileAccess.get_file_as_bytes(CAR)
	_tools = AppTools.new()
	_tools.app = _main
	_tools.assistant = _main.get("_assistant")
	print("carrev3: the branch's rule here: %s" % str(_store.has_method("as_shipped")))
	for one: String in ["files", "carback", "held", "art", "big", "subcache", "burst", "undone"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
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
			"burst":
				await _case_burst()
			"undone":
				await _case_undone()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _probe_name() -> String:
	return "carrev3_probe"


func _shipped() -> String:
	return str(_store.call("as_shipped")) if _store.has_method("as_shipped") else "(no rule)"


# -- the person's own files ----------------------------------------------------------------


## A file of the person's outside their saves, as File › Open finds one on disk.
func _disk_path() -> String:
	var path: String = "user://elsewhere/Theirs.ldr"
	_write(path, FileAccess.get_file_as_string(SS_HOUSE))
	return path


## The file opened by [param how]: whether its parts are down.
func _open_by(how: String) -> bool:
	match how:
		"the example car (beside them)":
			return _store.example and _parts_now().size() > 50
		"File › Open from the saves":
			return await _open(_own_path())
		"a file from disk":
			return await _open(_disk_path())
		"a session's open_model":
			_own_path()
			var answer: String = str(await _tools.run("open_model", {"name": "Mine"})).replace("\n", " ").left(120)
			for _n: int in 600:
				await process_frame
				if not _store.laying and _store.awaited.is_empty() and _world.brick_count() > 0:
					break
			await _frames(30)
			_builder.clear_selection()
			_note2("...open_model said: %s" % answer)
			return _house_opened()
	return false


## A guest in a Build together session over the model paints one of its
## parts (past this side's history, as a poll brings it), then the session ends.
func _guest_paints() -> String:
	var together: Together = await _session_alone()
	var brick: BrickWorld.Brick = _world.get_brick(int(_plain_ids()[0]))
	var uid: String = together.uid_of(brick.id)
	var state: Array = Together.state_of(brick)
	var was: int = brick.color_code
	state[1] = 1 if was != 1 else 4
	together._take([{"seq": together.seq + 1, "client": "guest01", "cid": 1, "who": "0123abcd",
		"changes": {uid: state}}])
	await _frames(6)
	var now: int = _world.get_brick(brick.id).color_code
	await together.end()
	await _frames(6)
	return "uid %s, colour %d -> %d, live after %s" % [uid, was, now, str(together.live)]


func _change(kind: String) -> String:
	match kind:
		"a paint":
			await _paint_one()
			return "undo %d" % _builder.history_depth()
		"a guest's paint, the session ended":
			return await _guest_paints()
		"a cut kept (See inside)":
			var shell: Shell = _main.get("_shell")
			# Left kept, as a person leaves it: the case takes it out after New.
			shell.see_inside.set_cut(true)
			await _frames(10)
			var kept: bool = not _world.cut_kept.is_empty()
			return "cut kept %s, Save would write it %s" % [str(kept),
				str(_store.saved_text().contains("CUT_AWAY"))]
		"a session's set_floor 48":
			var answer: String = str(await _tools.run("set_floor", {"across": 48})).replace("\n", " ").left(100)
			await _frames(20)
			return "said %s; undo %d" % [answer, _builder.history_depth()]
	return ""


func _case_files() -> void:
	var opens: Array = ["File › Open from the saves", "a file from disk", "a session's open_model",
		"the example car (beside them)"]
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--opens="):
			only = arg.trim_prefix("--opens=")
	if not only.is_empty():
		opens = opens.filter(func(one: String) -> bool: return only.split(",").has(str(opens.find(one))))
	var kinds: Array = ["nothing", "a paint", "a guest's paint, the session ended",
		"a cut kept (See inside)", "a session's set_floor 48"]
	for how: String in opens:
		for kind: String in kinds:
			await _car_ready()
			_empty_saves()
			var opened: bool = await _open_by(how)
			if not _check("%s: the file opened (%d parts)" % [how, _parts_now().size()], opened):
				continue
			var before: String = _store.saved_text()
			var said: String = "" if kind == "nothing" else await _change(kind)
			var differs: bool = _store.saved_text() != before
			var unsaved: bool = _store.has_unsaved_work()
			var asked: bool = await _new_asks()
			if kind.begins_with("a cut kept"):
				(_main.get("_shell") as Shell).see_inside.set_cut(false)
				await _frames(4)
			_note2("%s, then %s: %s; Save would write %s; unsaved %s, New asked %s; %s" % [how, kind, said,
				"something else" if differs else "the file as opened", str(unsaved), str(asked), _marks()])
			if kind == "nothing":
				_check("%s, nothing done: New asks nothing (asked %s)" % [how, str(asked)], not asked)
			else:
				_check("%s, then %s: New keeps it, asking before it goes or beside it in a tab of its own (asked %s, beside %s, Save would write %s)"
					% [how, kind, str(asked), str(_new_beside), "a change" if differs else "the file as opened"],
					_new_keeps(asked) or not differs)
	_empty_saves()
	await _to_full()


# -- the car put back by hand ----------------------------------------------------------------


func _case_carback() -> void:
	await _car_ready()
	var brick: BrickWorld.Brick = _world.get_brick(int(_plain_ids()[0]))
	var was: int = brick.color_code
	_builder.paint_brick(brick.id, 1 if was != 1 else 4)
	await _frames(6)
	_builder.paint_brick(brick.id, was)
	await _frames(6)
	await _autosave_long()
	var same: bool = _store.saved_text().to_utf8_buffer() == _car_bytes
	var untouched: bool = _untouched()
	var unsaved: bool = _store.has_unsaved_work()
	var kept: PackedByteArray = _autosave_bytes()
	_note2("the car painted, then painted back by hand: Save would write the car %s; undo %d; untouched %s; unsaved %s; the autosave %d bytes, the car's bytes %s; as_shipped %s"
		% [str(same), _builder.history_depth(), str(untouched), str(unsaved), kept.size(),
		str(kept == _car_bytes), _shipped()])
	_check("...Save would write the car as it ships", same)
	# The person's two undo steps are theirs: not the car untouched while they
	# stand, so Simple keeps it and New asks (asking over the same bytes).
	_check("...not the car untouched while its undo steps stand (untouched %s)" % str(untouched),
		not untouched)
	var had: Array = _parts_now()
	var got: Array = await _simple_now(had)
	_note2("...then Simple: %s, asked %s" % [got[0], str(got[1])])
	_check("...Simple keeps it or asks (%s, asked %s)" % [got[0], str(got[1])], got[0] == "kept" or got[1])
	# A start in this data folder: what comes back of the autosave.
	if _store.has_method("_autosaved"):
		var back: String = str(_store.call("_autosaved"))
		_note2("...a start now would bring back %s" % ("nothing: a first visit's start, the car untouched"
			if back.is_empty() else "%d characters of the autosave as the person's model" % back.length()))
	await _to_full()


# -- a part held -----------------------------------------------------------------------------


func _case_held() -> void:
	await _car_ready()
	var id: int = int(_plain_ids()[2])
	var lifted: bool = _builder.lift_brick(id)
	await _frames(10)
	await _autosave_long()
	var held: bool = _builder.holds_lift()
	var untouched: bool = _untouched()
	var unsaved: bool = _store.has_unsaved_work()
	var kept: PackedByteArray = _autosave_bytes()
	_note2("the car, a part lifted (%s) and held (%s): untouched %s, unsaved %s, the autosave %d bytes (the car's %s)"
		% [str(lifted), str(held), str(untouched), str(unsaved), kept.size(), str(kept == _car_bytes)])
	_check("...a part held: not the car untouched (untouched %s)" % str(untouched), held and not untouched)
	_check("...a part held: New asks (unsaved %s)" % str(unsaved), unsaved)
	var had: Array = _parts_now()
	var got: Array = await _simple_now(had)
	_note2("...then Simple: %s, asked %s; held after %s" % [got[0], str(got[1]), str(_builder.holds_lift())])
	_check("...a part held, then Simple: the car kept or asked about (%s, asked %s)" % [got[0], str(got[1])],
		got[0] == "kept" or got[1])
	_builder.put_hand_back()
	await _frames(10)
	_note2("...put back: untouched %s, Save would write the car %s" % [str(_untouched()),
		str(_store.saved_text().to_utf8_buffer() == _car_bytes)])
	await _to_full()


# -- Brick Art over an example ---------------------------------------------------------------


func _lay_art(name: String, panels: Array) -> String:
	var assistant: Assistant = _main.get("_assistant") as Assistant
	var answer: Variant = await assistant.use_tool("make_art", {"name": name, "panels": panels,
		"svg": ART_SVG, "depth": 0, "base_colour": 0})
	for _n: int in 900:
		await process_frame
		if not _store.laying and _store.awaited.is_empty():
			break
	await _frames(20)
	var said: String = str((answer as Array)[0].get("text", "")) if answer is Array and not (answer as Array).is_empty() \
		else str(answer)
	return said.replace("\n", " ").left(100)


func _timed_unsaved() -> Array:
	var began: int = Time.get_ticks_usec()
	var unsaved: bool = _store.has_unsaved_work()
	var first: float = (Time.get_ticks_usec() - began) / 1000.0
	began = Time.get_ticks_usec()
	_store.has_unsaved_work()
	var second: float = (Time.get_ticks_usec() - began) / 1000.0
	return [unsaved, first, second]


func _timed_untouched() -> Array:
	var began: int = Time.get_ticks_usec()
	var untouched: bool = _untouched()
	var first: float = (Time.get_ticks_usec() - began) / 1000.0
	began = Time.get_ticks_usec()
	_untouched()
	var second: float = (Time.get_ticks_usec() - began) / 1000.0
	return [untouched, first, second]


func _case_art() -> void:
	for over: String in ["the car", "another example (house.ldr)"]:
		await _car_ready()
		if over != "the car":
			_main.call("clear_model")
			await _frames(3)
			_main.call("_open", OTHER_EXAMPLE)
			for _n: int in 600:
				await process_frame
				if not _store.laying and _store.awaited.is_empty():
					break
			await _frames(20)
		var said: String = await _lay_art("Probe sun", [3, 3])
		var parts: int = _parts_now().size()
		await _autosave_long()
		var timed: Array = _timed_unsaved()
		var touched: Array = _timed_untouched()
		var kept: PackedByteArray = _autosave_bytes()
		var asked: bool = await _new_asks()
		_note2("Brick Art over %s: %s; %d parts, example %s, title \"%s\", undo %d; unsaved %s (first ask %.1f ms, again %.1f ms); untouched %s (%.1f ms, again %.1f ms); the autosave %d bytes; New asked %s"
			% [over, said, parts, str(_store.example), _store.title, _builder.history_depth(), str(timed[0]),
			timed[1], timed[2], str(touched[0]), touched[1], touched[2], kept.size(), str(asked)])
		if not _check("Brick Art over %s: laid (%d parts)" % [over, parts], parts > 100):
			continue
		_check("Brick Art over %s: New keeps the picture, asking before it goes or beside it (asked %s, beside %s, unsaved %s)"
			% [over, str(asked), str(_new_beside), str(timed[0])], _new_keeps(asked))
		_check("Brick Art over %s: not the car untouched (untouched %s)" % [over, str(touched[0])],
			not touched[0])
		_check("Brick Art over %s: the autosave holds it (%d bytes)" % [over, kept.size()], kept.size() > 3000)
	await _to_full()


# -- the rule's cache over a sub-assembly ------------------------------------------------


## The car, four of its parts made a sub-assembly (a step), then the history
## forgotten (as a session's start forgets it): asked three times with
## nothing changed between, does the rule write the model again each time?
## And what a write of it moves of what the rule's cache is keyed on.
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
	for _n: int in 3:
		var at: int = Time.get_ticks_usec()
		_store.call("as_shipped")
		times.append("%.1f" % ((Time.get_ticks_usec() - at) / 1000.0))
	var paths_was: int = BrickWorld.paths_written
	var revision_was: int = _world.revision
	_store.saved_text()
	_note2("the car, 4 parts made sub-assembly %s, history forgotten: as_shipped %s ms three asks running; one saved_text() moved paths_written %d -> %d, revision %d -> %d"
		% [path, ", ".join(times), paths_was, BrickWorld.paths_written, revision_was, _world.revision])
	_check("the rule asked again with nothing changed writes nothing (%s ms)" % ", ".join(times),
		float(times[2]) < float(times[0]) / 4.0 or float(times[0]) < 1.0)
	await _to_full()


# -- a burst of edits on the car, frame by frame --------------------------------------------


var _fw_last: int = 0
var _fw_worst: float = 0.0
var _fw_frames: int = 0
var _fw_over16: int = 0
var _fw_over33: int = 0


func _fw_reset() -> void:
	_fw_last = Time.get_ticks_usec()
	_fw_worst = 0.0
	_fw_frames = 0
	_fw_over16 = 0
	_fw_over33 = 0


## One frame, counted.
func _fw_frame() -> void:
	await process_frame
	var now: int = Time.get_ticks_usec()
	var took: float = (now - _fw_last) / 1000.0
	_fw_last = now
	_fw_worst = maxf(_fw_worst, took)
	_fw_frames += 1
	if took > 16.7:
		_fw_over16 += 1
	if took > 33.4:
		_fw_over33 += 1


func _fw_frames_for(ms: int) -> void:
	var until: int = Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await _fw_frame()


func _fw_said(what: String) -> String:
	return "%s: %d frames, worst %.1f ms, %d over 16.7 ms, %d over 33.4 ms" % [what, _fw_frames,
		_fw_worst, _fw_over16, _fw_over33]


## The car as a first visit has it, then what a person does to it in a
## burst, every frame timed from the first edit to 3 s after the last (the
## autosave's delay out, so its write and the rule's ask by the autosave's
## gate land inside): idle, a drag of one part a stud along over 30 frames,
## 20 paints, every step undone, 5 views kept (a change with no step, so the
## rule writes the car's text after each), and Brickify of the fox. Twice
## each. The same on pre261 at the same moment: a frame worse here than there
## is the rule's.
func _case_burst() -> void:
	for pass_n: int in 2:
		await _car_ready()
		await _frames(10)
		_fw_reset()
		await _fw_frames_for(3000)
		_note2(_fw_said("pass %d, the car idle 3 s" % pass_n))

		await _car_ready()
		await _frames(10)
		_builder.clear_selection()
		_builder.select_brick(int(_plain_ids()[0]), false)
		_fw_reset()
		var held: int = _builder.drag_begin()
		var by := Transform3D.IDENTITY
		for n: int in 30:
			by = Transform3D(Basis(), Vector3(20.0 * float(n + 1) / 30.0, 0, 0))
			_builder.drag_fits(by)
			await _fw_frame()
		var moved: int = _builder.drag_end(Transform3D(Basis(), Vector3(20, 0, 0)), "Move")
		await _fw_frames_for(3000)
		_note2(_fw_said("pass %d, a drag (%d held, %d moved, undo %d)" % [pass_n, held, moved,
			_builder.history_depth()]) + "; the rule then %s" % _rule_time())

		await _car_ready()
		await _frames(10)
		var ids: Array = _plain_ids()
		_fw_reset()
		for n: int in 20:
			_builder.paint_brick(int(ids[n % ids.size()]), [1, 4, 14, 2][n % 4])
			await _fw_frame()
			await _fw_frame()
		await _fw_frames_for(3000)
		_note2(_fw_said("pass %d, 20 paints (undo %d)" % [pass_n, _builder.history_depth()])
			+ "; the rule then %s" % _rule_time())
		_fw_reset()
		var undone: int = 0
		while _builder.history_depth() > 0 and undone < 40:
			_builder.undo()
			undone += 1
			await _fw_frame()
			await _fw_frame()
		await _fw_frames_for(3000)
		_note2(_fw_said("pass %d, %d undone (undo %d, redo %d, Save would write the car %s)" % [
			pass_n, undone, _builder.history_depth(), _builder._redo.size(),
			str(_store.saved_text().to_utf8_buffer() == _car_bytes)]) + "; the rule then %s" % _rule_time())

		await _car_ready()
		await _frames(10)
		_fw_reset()
		for n: int in 5:
			_shell().saved_views().save_now("View %d" % n)
			for _f: int in 40:
				await _fw_frame()
		await _fw_frames_for(3000)
		_note2(_fw_said("pass %d, 5 views kept, 40 frames apart (undo %d, untouched %s)" % [pass_n,
			_builder.history_depth(), str(_untouched())]) + "; the rule then %s" % _rule_time())
		_world.saved_views = []

		await _car_ready()
		await _frames(10)
		_fw_reset()
		var said: String = str(await _tools.run("brickify",
			{"file": ProjectSettings.globalize_path(FOX), "studs": 6})).replace("\n", " ").left(80)
		for _n: int in 600:
			await _fw_frame()
			if not _store.laying and _store.awaited.is_empty():
				break
		await _fw_frames_for(3000)
		_note2(_fw_said("pass %d, Brickify the fox (%s; %d parts, undo %d)" % [pass_n, said,
			_parts_now().size(), _builder.history_depth()]) + "; the rule then %s" % _rule_time())
	await _to_full()


## The rule asked twice now, each timed: "a ms, b ms" (no rule: "none").
func _rule_time() -> String:
	if not _store.has_method("as_shipped"):
		return "none (no rule here)"
	var at: int = Time.get_ticks_usec()
	var first: bool = bool(_store.call("as_shipped"))
	var one: float = (Time.get_ticks_usec() - at) / 1000.0
	at = Time.get_ticks_usec()
	_store.call("as_shipped")
	var two: float = (Time.get_ticks_usec() - at) / 1000.0
	return "%s in %.1f ms, again %.1f ms" % [str(first), one, two]


# -- a paint undone: Redo the person's ------------------------------------------------------


## The car painted, the paint undone: Save would write the car byte for byte
## and the one Redo is the person's. What Simple, a design and New each do
## with it, beside the car untouched and the car painted (kept painted).
func _case_undone() -> void:
	var assistant: Assistant = _main.get("_assistant")
	for how: String in ["untouched", "painted", "painted, then undone"]:
		await _car_ready()
		await _frames(6)
		if how != "untouched":
			var brick: BrickWorld.Brick = _world.get_brick(int(_plain_ids()[0]))
			_builder.paint_brick(brick.id, 1 if brick.color_code != 1 else 4)
			await _frames(6)
		if how.ends_with("undone"):
			_builder.undo()
			await _frames(6)
		await _autosave_long()
		var same: bool = _store.saved_text().to_utf8_buffer() == _car_bytes
		var redo: int = _builder._redo.size()
		var untouched: bool = _untouched()
		var unsaved: bool = _store.has_unsaved_work()
		var kept: PackedByteArray = _autosave_bytes()
		_note2("the car %s: Save would write the car %s, undo %d, redo %d; untouched %s; unsaved %s; the autosave %s"
			% [how, str(same), _builder.history_depth(), redo, str(untouched), str(unsaved),
			"none" if kept.is_empty() else ("the car's bytes" if kept == _car_bytes else "%d bytes" % kept.size())])
		var asked: bool = await _new_asks()
		_note2("...New: asked %s" % str(asked))
		# Simple, from the same start.
		await _car_ready()
		await _frames(6)
		_redo_state(how)
		await _frames(6)
		var had: Array = _parts_now()
		var got: Array = await _simple_now(had)
		_note2("...Simple: %s, asked %s, redo after %d" % [got[0], str(got[1]), _builder._redo.size()])
		# A design begun over it (the chat's and a session's make room first).
		await _car_ready()
		await _frames(6)
		_redo_state(how)
		await _frames(6)
		var before: int = _parts_now().size()
		assistant.make_room("Little wall")
		await _frames(6)
		_note2("...a design begun: %d parts -> %d, \"%s\", example %s, redo after %d" % [before,
			_parts_now().size(), _store.title, str(_store.example), _builder._redo.size()])
		if how.ends_with("undone"):
			_check("the car painted, then undone: Save would write the car (%s, redo %d)" % [str(same), redo],
				same and redo == 1)
	await _to_full()


func _redo_state(how: String) -> void:
	if how == "untouched":
		return
	var brick: BrickWorld.Brick = _world.get_brick(int(_plain_ids()[0]))
	_builder.paint_brick(brick.id, 1 if brick.color_code != 1 else 4)
	if how.ends_with("undone"):
		_builder.undo()


# -- Orthanc --------------------------------------------------------------------------------


func _case_big() -> void:
	# Orthanc opened as an example: nobody's work, and no write to say so.
	await _car_ready()
	_main.call("clear_model")
	await _frames(3)
	var began: int = Time.get_ticks_msec()
	_main.call("_open", ORTHANC)
	for _n: int in 3000:
		await process_frame
		if not _store.laying and _store.awaited.is_empty() and _world.brick_count() > 1000:
			break
	await _frames(20)
	var parts: int = _parts_now().size()
	var timed: Array = _timed_unsaved()
	var touched: Array = _timed_untouched()
	var shipped_ms: float = -1.0
	if _store.has_method("as_shipped"):
		var at: int = Time.get_ticks_usec()
		_store.call("as_shipped")
		shipped_ms = (Time.get_ticks_usec() - at) / 1000.0
	_note2("Orthanc opened as an example in %d ms: %d parts, example %s; unsaved %s (first ask %.1f ms, again %.1f ms); untouched %s (%.1f ms, again %.1f ms); as_shipped %.1f ms"
		% [Time.get_ticks_msec() - began, parts, str(_store.example), str(timed[0]), timed[1], timed[2],
		str(touched[0]), touched[1], touched[2], shipped_ms])
	if _check("Orthanc opened (%d parts)" % parts, parts > 5000):
		_check("Orthanc as an example: New asks nothing (unsaved %s)" % str(timed[0]), not timed[0])
		_check("Orthanc as an example: the first ask writes nothing (%.1f ms, under 20)" % timed[1],
			timed[1] < 20.0)
		_check("Orthanc as an example: the rule's ask writes nothing (%.1f ms, as_shipped %.1f ms, under 5)"
			% [touched[1], shipped_ms], touched[1] < 5.0 and shipped_ms < 5.0)

	# Orthanc put into the car as one sub-assembly, then the history forgotten
	# over it (Together.start does that): the car with nothing to undo.
	await _car_ready()
	_empty_saves()
	_write(ModelStore.SAVE_DIR + "Big.ldr", FileAccess.get_file_as_string(ORTHANC))
	began = Time.get_ticks_msec()
	var answer: String = str(await _tools.run("open_model", {"name": "Big", "into": true})).replace("\n", " ").left(120)
	for _n: int in 3000:
		await process_frame
		if not _store.laying and _store.awaited.is_empty() and _world.brick_count() > 1000:
			break
	await _frames(20)
	parts = _parts_now().size()
	var depth: int = _builder.history_depth()
	_builder.forget_history()
	await _frames(4)
	timed = _timed_unsaved()
	touched = _timed_untouched()
	var flag: bool = bool(_main.get("_sample_untouched"))
	# The autosave's own gate asks the rule once its delay is out.
	var worst: float = 0.0
	var frames: int = 0
	var last: int = Time.get_ticks_usec()
	var until: int = Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < until:
		await process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		frames += 1
	var asked: bool = await _new_asks()
	_note2("Orthanc put into the car (%s) in %d ms: %d parts, undo %d, then forgotten; example %s, car flag %s; unsaved %s (first ask %.1f ms, again %.1f ms); untouched %s (%.1f ms, again %.1f ms); the 6 s after: %d frames, worst %.1f ms; New asked %s"
		% [answer, Time.get_ticks_msec() - began, parts, depth, str(_store.example), str(flag), str(timed[0]),
		timed[1], timed[2], str(touched[0]), touched[1], touched[2], frames, worst, str(asked)])
	if _check("Orthanc put into the car (%d parts)" % parts, parts > 5000):
		_check("Orthanc in the car, its history forgotten: New keeps it, asking or beside it (asked %s, beside %s)"
			% [str(asked), str(_new_beside)], _new_keeps(asked))
		_check("...not the car untouched (untouched %s)" % str(touched[0]), not touched[0])
	_empty_saves()
	await _to_full()
