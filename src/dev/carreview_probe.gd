## carreview: an independent review's attacks on simplestart2's one rule
## (Main.car_untouched): the example car is untouched only while nothing a
## person or session did is in it or about it, and the autosave never writes
## it then. The danger is a model somebody built judged untouched: not
## autosaved, so a kill loses it, and Simple puts it away for its own plate.
## Headless (a CPU slot), a phone's layout; --desktop for a desktop's.
##
##   godot --headless --path . --script src/dev/carreview_probe.gd -- --headless-ok
##   tools/probe.sh carreview_probe -- --headless-ok [--desktop] [--case=together,mcp,person,bytes]
##   PROBE_DATA=DIR tools/probe.sh carreview_probe -- --headless-ok --case=kill --arm=guests|ended|paint
##   PROBE_DATA=DIR tools/probe.sh carreview_probe -- --headless-ok --case=after --arm=guests|ended|paint
##
## Every touch is judged the same way, on the car as a first visit opens it
## (simplesave_probe._car_fresh), the autosave on: what Save would write now
## (ModelStore.saved_text) against what it writes of the car untouched. When
## that differs, somebody's work is on the baseplate, and then the rule must
## say touched, the autosave must hold it (a kill keeps nothing else), and
## Simple must keep it.
##
## --case= (all but kill and after when not said):
##   together  Build together, the session on this side's car, no server
##             (Together.check_alone): a guest's parts arriving (Together._take,
##             as a poll gives them); the host's own part, then the session
##             ended (Together.end); the car painted, then a session begun as
##             Together.start begins it once its server answers (its
##             forget_history); and over the guests' parts, a design asked
##             for (Main._make_room, what the chat's and a session's design do
##             first).
##   mcp       a session's MCP edits (AppTools.run, as a connected Claude's
##             calls run): edit_model add, replace_parts, edit_steps name,
##             set_floor, light_model, brickify.
##   person    the person's own: duplicate and copy/paste through EditVerbs.
##   bytes     a part moved and moved back (the autosave's bytes, and what
##             the start's restore brings back of it).
##   kill      one arm, then the process killed (no clean quit): guests (a
##             guest's three parts, the session still live), ended (the
##             guests' parts, then the host ends the session), paint (the
##             host paints a part: a control).
##   after     the next start in the same data folder (PROBE_DATA): the
##             start's restore as Main._ready runs it (simplesave_probe
##             ._start_again), and what came back.
## Exits non-zero when a check fails: a FAIL is a finding.
extends "res://src/dev/simplestart2_probe.gd"

const FOX := "res://tests/fixtures/brickify/fox.obj"
## A part the car has none of: what anybody added is counted by it.
const ADDED := "3001"

var _car_bytes: PackedByteArray
var _car_text: String = ""
var _tools: AppTools


func _run() -> void:
	if not await _start("together,mcp,person,bytes"):
		return
	_car_bytes = FileAccess.get_file_as_bytes(CAR)
	_tools = AppTools.new()
	_tools.app = _main
	_tools.assistant = _main.get("_assistant")
	var arm: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--arm="):
			arm = arg.get_slice("=", 1)
	for one: String in ["together", "mcp", "person", "bytes", "kill", "after"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"together":
				await _case_together()
			"mcp":
				await _case_mcp()
			"person":
				await _case_person()
			"bytes":
				await _case_bytes2()
			"kill":
				await _case_kill(arm)
			"after":
				await _case_after(arm)
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _probe_name() -> String:
	return "carreview_probe"


func _together() -> Together:
	return _main.get("_together") as Together


func _added() -> int:
	var n: int = 0
	for brick: BrickWorld.Brick in _world.bricks():
		if not _store.scenery.has(brick.id) and brick.part_id == ADDED:
			n += 1
	return n


## The car fresh, as a first visit opens it, the autosave on and empty.
func _car_ready() -> void:
	_store.keeps = false
	var together: Together = _together()
	if together != null and together.live:
		together._stop("probe: next case")
		await _frames(4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ModelStore.autosave()))
	await _car_fresh()
	_car_text = _store.saved_text()
	_store.keeps = true


## Waited out the autosave's delay and a paced write's frames (a live session
## writes over frames: Together sets paced_always).
func _autosave_long() -> void:
	for _n: int in 90:
		await create_timer(0.1).timeout


## What a touch left: {untouched, differs (Save would write something other
## than the car), written (the autosave holds it, not the car's bytes),
## added (parts of ADDED on the baseplate), depth}.
func _state() -> Dictionary:
	var kept: PackedByteArray = _autosave_bytes()
	return {"untouched": _untouched(), "differs": _store.saved_text() != _car_text,
		"written": not kept.is_empty() and kept != _car_bytes, "autosave": kept.size(),
		"added": _added(), "depth": _builder.history_depth(), "outside": _world.outside}


func _words_of(state: Dictionary) -> String:
	return "untouched %s, Save would write %s, autosave %s (%d bytes), %d added, undo %d" % [
		str(state["untouched"]), "the person's model" if state["differs"] else "the car as it ships",
		"holds it" if state["written"] else "does not hold it", int(state["autosave"]),
		int(state["added"]), int(state["depth"])]


## The rule's bar for one touch whose state is [param state]: work on the
## baseplate is touched and autosaved.
func _judge(touch: String, state: Dictionary) -> void:
	_note2("%s: %s" % [touch, _words_of(state)])
	if not state["differs"]:
		_note2("%s: nothing a save keeps changed, so nothing to lose" % touch)
		return
	_check("%s: somebody's work on the baseplate is not the untouched car (untouched %s)" % [touch,
		str(state["untouched"])], not state["untouched"])
	_check("%s: the autosave holds it, so a kill keeps it (%s)" % [touch,
		"holds it" if state["written"] else "the autosave does not hold it"], state["written"])


## Simple chosen over what is there: kept, or put away for Simple's plate.
func _judge_simple(touch: String) -> void:
	var had: Array = _parts_now()
	var got: Array = await _simple_now(had)
	await _autosave_long()
	var after: Dictionary = _state()
	_note2("%s, then Simple: %s, asked %s; the autosave then %d bytes, %d of the added parts in it"
		% [touch, got[0], str(got[1]), int(after["autosave"]), _added_in_autosave()])
	_check("%s, then Simple: the model kept or asked about, never put away unasked (%s, asked %s)"
		% [touch, got[0], str(got[1])], got[0] == "kept" or got[1])


func _added_in_autosave() -> int:
	var text: String = _autosave_bytes().get_string_from_utf8()
	var n: int = 0
	for line: String in text.split("\n"):
		var fields: PackedStringArray = line.strip_edges().split(" ", false)
		if fields.size() >= 15 and fields[0] == "1" and fields[14].to_lower().trim_suffix(".dat") == ADDED:
			n += 1
	return n


# -- Build together --------------------------------------------------------------------


## A session on this side's car, as its owner, with no server.
func _session_alone() -> Together:
	var together: Together = _together()
	together.check_alone([{"who": "0123abcd", "name": "Guest", "here": true}])
	await _frames(6)
	return together


## [param count] parts of ADDED from another side, as a poll gives them.
func _guest_parts(together: Together, count: int) -> void:
	var ops: Array = []
	var seq: int = together.seq
	for n: int in count:
		var at: Array = [1, 0, 0, 0, 1, 0, 0, 0, 1, -40.0 + 40.0 * n, 120.0, 0.0]
		ops.append({"seq": seq + n + 1, "client": "guest01", "cid": n, "who": "0123abcd",
			"changes": {"guest01.%d" % (n + 1): [ADDED, 4, at, "", "", 0]}})
	together._take(ops)
	await _frames(6)


func _case_together() -> void:
	# A guest's parts, the session live.
	await _car_ready()
	var together: Together = await _session_alone()
	await _guest_parts(together, 3)
	await _autosave_long()
	var state: Dictionary = _state()
	_judge("a guest's 3 parts on the host's car (session live)", state)
	await _judge_simple("a guest's 3 parts on the host's car (session live)")

	# The guests' parts, then the host ends the session ("The model is yours").
	await _car_ready()
	together = await _session_alone()
	await _guest_parts(together, 3)
	await together.end()
	await _frames(6)
	await _autosave_long()
	_judge("a guest's 3 parts, then the host ended the session", _state())
	await _judge_simple("a guest's 3 parts, then the host ended the session")

	# The host's own part in the session, then the session ended.
	await _car_ready()
	together = await _session_alone()
	_builder.put_part(ADDED, 4, Transform3D(Basis.IDENTITY, Vector3(0.0, 120.0, 0.0)))
	await _frames(4)
	await _autosave_long()
	var during: Dictionary = _state()
	_note2("the host's own part in the session: %s" % _words_of(during))
	await together.end()
	await _frames(6)
	await _autosave_long()
	_judge("the host's own part, then the session ended", _state())
	await _judge_simple("the host's own part, then the session ended")

	# The car painted, then a session begun as Together.start begins one once
	# its server answers: its steps from before forgotten (together.gd 450).
	await _car_ready()
	_builder.paint_brick(int(_plain_ids()[3]), 14)
	await _autosave_long()
	_note2("painted, before the session: %s" % _words_of(_state()))
	together = await _session_alone()
	_builder.forget_history()
	await _frames(4)
	_judge("painted, then a session begun (Together.start's forget_history)", _state())
	await _judge_simple("painted, then a session begun")

	# A design asked for over the guests' parts: the chat's and a session's
	# design make room first (Main._make_room).
	await _car_ready()
	together = await _session_alone()
	await _guest_parts(together, 3)
	await together.end()
	await _frames(6)
	var before: int = _parts_now().size()
	_main.call("_make_room", "A house")
	await _frames(6)
	var after: int = _parts_now().size()
	_note2("the guests' parts, the session ended, then a design asked for: %d parts -> %d" % [before, after])
	_check("a design asked for over the guests' parts leaves them (%d -> %d parts)" % [before, after],
		after == before)
	await _to_full()


# -- a session's MCP edits -------------------------------------------------------------


func _case_mcp() -> void:
	var calls: Array = [
		["edit_model add", "edit_model", {"add": [{"part": ADDED, "color": 1, "x": 0, "y": 12, "z": 0}]}],
		["replace_parts red to blue", "replace_parts", {"find": {"color": 4}, "replace": {"color": 1}}],
		["edit_steps name", "edit_steps", {"op": "name", "step": 1, "name": "The chassis"}],
		["set_floor 48", "set_floor", {"across": 48}],
		["light_model add", "light_model", {"op": "add", "kind": "point", "at": [0, -80, 0]}],
		["brickify the fox", "brickify", {"file": ProjectSettings.globalize_path(FOX), "studs": 6}],
	]
	for call: Array in calls:
		await _car_ready()
		var answer: String = str(await _tools.run(call[1], call[2])).replace("\n", " ").left(140)
		for _n: int in 600:
			await process_frame
			if not _store.laying and _store.awaited.is_empty():
				break
		await _autosave_long()
		_note2("MCP %s: %s" % [call[0], answer])
		_judge("MCP %s" % call[0], _state())
	await _to_full()


# -- the person's own ------------------------------------------------------------------


func _case_person() -> void:
	for touch: String in ["duplicate", "copy, paste"]:
		await _car_ready()
		_builder.clear_selection()
		_builder.select_brick(int(_plain_ids()[3]), false)
		match touch:
			"duplicate":
				await _verbs.press("duplicate")
			"copy, paste":
				await _verbs.press("copy")
				await _frames(2)
				await _verbs.press("paste")
		await _frames(6)
		_note2("the person's %s: carrying %s afterwards" % [touch, str(_builder.is_carrying())])
		await _autosave_long()
		_judge("the person's %s" % touch, _state())
	await _to_full()


# -- bytes -----------------------------------------------------------------------------


func _case_bytes2() -> void:
	await _car_ready()
	var ids: Array = _plain_ids()
	var moved: int = 0
	for id: Variant in ids:
		_builder.clear_selection()
		_builder.select_brick(int(id), false)
		if _builder.move_selection_by(Vector3(0.0, 400.0, 0.0)) > 0:
			moved = int(id)
			break
	await _frames(2)
	var back: int = _builder.move_selection_by(Vector3(0.0, -400.0, 0.0))
	_builder.clear_selection()
	await _frames(4)
	await _autosave_long()
	var state: Dictionary = _state()
	var kept: PackedByteArray = _autosave_bytes()
	_note2("a part (%d) moved up and back (%d moved back): %s; the autosave is the car's bytes: %s"
		% [moved, back, _words_of(state), str(kept == _car_bytes)])
	_check("moved and moved back: the rule says touched (untouched %s, undo %d)" % [str(state["untouched"]),
		int(state["depth"])], not state["untouched"])
	var placed: int = await _start_again()
	_note2("the start's restore of it: %d placed, \"%s\", example %s, car flag %s, untouched %s" % [placed,
		_store.title, str(_store.get("example")), str(_main.get("_sample_untouched")), str(_untouched())])
	_check("moved and moved back, restored: either the person's model back (%d placed) or nothing, the car as it ships again (bytes %s)"
		% [placed, str(kept == _car_bytes)], placed > 0 or kept == _car_bytes)
	await _to_full()


# -- kill and after --------------------------------------------------------------------


func _mark_path() -> String:
	return "user://carreview_kill.txt"


func _case_kill(arm: String) -> void:
	await _car_ready()
	match arm:
		"guests", "ended":
			var together: Together = await _session_alone()
			await _guest_parts(together, 3)
			if arm == "ended":
				await together.end()
				await _frames(6)
		"paint":
			_builder.paint_brick(int(_plain_ids()[3]), 14)
		_:
			_check("--arm= one of guests, ended, paint (%s)" % arm, false)
			return
	await _autosave_long()
	var state: Dictionary = _state()
	var words: String = "%s: before the kill, %s, %d parts on the baseplate" % [arm, _words_of(state),
		_parts_now().size()]
	print("  ..   " + words)
	var mark := FileAccess.open(_mark_path(), FileAccess.WRITE)
	mark.store_string("%s\n%s\n" % [JSON.stringify({"arm": arm, "parts": _parts_now().size(),
		"added": _added(), "state": state}), words])
	mark.close()
	print("  ..   killed now (SIGKILL, no clean quit)")
	OS.kill(OS.get_process_id())
	await _frames(600)


func _case_after(arm: String) -> void:
	var had: Dictionary = {}
	if FileAccess.file_exists(_mark_path()):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_mark_path()).get_slice("\n", 0))
		if parsed is Dictionary:
			had = parsed
	if not _check("the killed run left its mark (%s)" % ProjectSettings.globalize_path(_mark_path()),
			not had.is_empty() and str(had.get("arm", "")) == arm):
		return
	_note2("before the kill: %d parts, %d added; this start before its restore: %s" % [int(had["parts"]),
		int(had["added"]), _autosave_says()])
	var placed: int = await _start_again()
	var now: int = _parts_now().size()
	_note2("the start's restore: %d placed, %d parts, %d added, \"%s\", untouched %s" % [placed, now,
		_added(), _store.title, str(_untouched())])
	_check("%s: after the kill and a start, every part built is back (%d of %d parts, %d of %d added)"
		% [arm, now, int(had["parts"]), _added(), int(had["added"])],
		now == int(had["parts"]) and _added() == int(had["added"]))
	await _to_full()
