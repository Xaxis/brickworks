## simplestart3: the example car is untouched only while Save would write it
## as it ships (ModelStore.as_shipped, simplestart4), whatever the history
## says. carreview's attacks, every one also judged by New
## (ModelStore.has_unsaved_work, the same answer as the rule), and those
## carreview did not drive (its N2). Headless (a CPU slot), a phone's layout;
## --desktop for a desktop's.
##
##   godot --headless --path . --script src/dev/simplestart3_probe.gd -- --headless-ok
##   tools/probe.sh simplestart3_probe -- --headless-ok [--desktop] [--case=chat,socket,paste,reopen,own,together,mcp,person,bytes]
##
## --case= (all but kill and after when not said; kill and after as
## carreview_probe's):
##   chat      the assistant's edit_model as a chat runs it (Assistant._run_tool,
##             which marks the model as it begins and ends): a part added; and
##             one refused (no such part), which changes nothing.
##   socket    a connected session's call as the connector runs it
##             (CommandSocket._run: the example off first for a design, the
##             model marked before and after): edit_model add; edit_model
##             refused, then a start after it; a design begun (the room it
##             makes first, Assistant.make_room) over the car untouched, which
##             goes, and over the car a session changed, which stays.
##   paste     copy, paste, the part in hand aimed and put down (Builder.place).
##   reopen    an open over the car taken back (ModelBar.reopen): the car as it
##             shipped is nobody's again (New asks nothing); the car with a
##             guest's parts is somebody's (New asks, the parts back).
##   own       the person's own file painted, then a session begun and ended
##             (Together's forget_history): New asks before the paint goes
##             (steps forgotten over a model mark it changed, ModelStore.forgot).
##   together, mcp, person, bytes   carreview_probe's.
## Every touch whose Save would write other than the car: the rule says
## touched, New asks, the autosave holds it, Simple keeps it or asks.
## Exits non-zero when a check fails.
extends "res://src/dev/carreview_probe.gd"


func _run() -> void:
	if not await _start("chat,socket,paste,reopen,own,together,mcp,person,bytes"):
		return
	_car_bytes = FileAccess.get_file_as_bytes(CAR)
	_tools = AppTools.new()
	_tools.app = _main
	_tools.assistant = _main.get("_assistant")
	var arm: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--arm="):
			arm = arg.get_slice("=", 1)
	for one: String in ["chat", "socket", "paste", "reopen", "own", "together", "mcp", "person", "bytes",
			"kill", "after"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"chat":
				await _case_chat()
			"socket":
				await _case_socket()
			"paste":
				await _case_paste()
			"reopen":
				await _case_reopen()
			"own":
				await _case_own()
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
	return "simplestart3_probe"


## carreview's bar, and New's answer the same as the rule's: somebody's work
## on the baseplate is unsaved work, New asks before it goes.
func _judge(touch: String, state: Dictionary) -> void:
	super._judge(touch, state)
	var unsaved: bool = _store.has_unsaved_work()
	if state["differs"]:
		_check("%s: New asks before it goes (unsaved work %s)" % [touch, str(unsaved)], unsaved)
	elif state["untouched"]:
		_check("%s: the car untouched, New asks nothing (unsaved work %s)" % [touch, str(unsaved)],
			not unsaved)


## A part of ADDED as an edit_model call adds it, on the floor clear of the
## car (studs across and deep, plates up); [param part] another to have it
## refused.
func _add_call(part: String = ADDED) -> Dictionary:
	return {"add": [{"part": part, "color": 1, "x": 10, "y": 0, "z": 10}]}


## Waited out a call's parts and the autosave.
func _settled() -> void:
	for _n: int in 600:
		await process_frame
		if not _store.laying and _store.awaited.is_empty():
			break
	await _autosave_long()


# -- the assistant's edit_model, as a chat runs it ---------------------------------------


func _case_chat() -> void:
	var assistant: Assistant = _main.get("_assistant")
	if not _check("the app has its assistant", assistant != null):
		return
	await _car_ready()
	var answer: String = str(await assistant._run_tool({"name": "edit_model",
		"input": _add_call()})).replace("\n", " ").left(140)
	await _settled()
	_note2("the chat's edit_model add: %s" % answer)
	_check("...the chat's edit_model added its part, so the checks after mean something (%d added)"
		% _added(), _added() == 1)
	_judge("the chat's edit_model add", _state())
	await _judge_simple("the chat's edit_model add")

	await _car_ready()
	answer = str(await assistant._run_tool({"name": "edit_model",
		"input": _add_call("no_such_part_x")})).replace("\n", " ").left(140)
	await _settled()
	var state: Dictionary = _state()
	_note2("the chat's edit_model refused: %s; %s" % [answer, _words_of(state)])
	_check("the chat's refused edit_model changes nothing a save keeps", not state["differs"])
	_check("...and the autosave holds nothing but the car as it ships (%d bytes)" % int(state["autosave"]),
		_autosave_bytes().is_empty() or _autosave_bytes() == _car_bytes)
	await _to_full()


# -- a connected session's call, as the connector runs it -------------------------------


func _socket() -> Node:
	var made: Node = Later.make(&"CommandSocket")
	made.set("assistant", _main.get("_assistant"))
	made.set("app", _main)
	root.add_child(made)
	return made


func _case_socket() -> void:
	var socket: Node = _socket()
	await _car_ready()
	var answer: String = str(await socket.call("_run", "edit_model", _add_call(), null)) \
		.replace("\n", " ").left(140)
	await _settled()
	_note2("a session's edit_model add: %s" % answer)
	_check("...the session's edit_model added its part, so the checks after mean something (%d added)"
		% _added(), _added() == 1)
	_judge("a session's edit_model add", _state())
	await _judge_simple("a session's edit_model add")

	await _car_ready()
	answer = str(await socket.call("_run", "edit_model", _add_call("no_such_part_x"), null)) \
		.replace("\n", " ").left(140)
	await _settled()
	var state: Dictionary = _state()
	_note2("a session's edit_model refused (the model marked, nothing changed): %s; %s" % [answer,
		_words_of(state)])
	_check("a session's refused edit_model changes nothing a save keeps", not state["differs"])
	_check("...and the autosave holds nothing but the car as it ships (%d bytes)" % int(state["autosave"]),
		_autosave_bytes().is_empty() or _autosave_bytes() == _car_bytes)
	var placed: int = await _start_again()
	_note2("...the start's restore of it: %d placed, \"%s\", untouched %s" % [placed, _store.title,
		str(_untouched())])
	_check("...and a start after it opens the car as a first visit, or the person's model (%d placed)"
		% placed, placed == 0 or _store.title == "Car")

	# A session's design begun over the car: the connector makes room first
	# (CommandSocket._run: Assistant.make_room, as submit_design begins).
	# Over the car untouched it goes; over the car a session changed it stays.
	var assistant: Assistant = _main.get("_assistant")
	await _car_ready()
	assistant.make_room("Little wall")
	await _frames(6)
	var parts: int = _parts_now().size()
	_note2("a session's design begun over the untouched car: %d parts, \"%s\"" % [parts, _store.title])
	_check("a design begun over the untouched car takes it off (%d parts)" % parts, parts == 0)
	await _car_ready()
	await socket.call("_run", "edit_model", _add_call(), null)
	await _settled()
	var changed: bool = _state()["differs"]
	var before: int = _parts_now().size()
	assistant.make_room("Little wall")
	await _frames(6)
	parts = _parts_now().size()
	_note2("a session's design begun over the car it changed (changed %s): %d parts -> %d" % [str(changed),
		before, parts])
	_check("...the session's edit changed the car, so the next check means something", changed)
	_check("a design begun over the car a session changed leaves it (%d -> %d parts)" % [before, parts],
		parts == before)
	socket.queue_free()
	await _to_full()


# -- a paste landing ---------------------------------------------------------------------


func _case_paste() -> void:
	await _car_ready()
	_builder.clear_selection()
	_builder.select_brick(int(_plain_ids()[3]), false)
	await _verbs.press("copy")
	await _frames(2)
	await _verbs.press("paste")
	await _frames(4)
	# Aimed straight down at the floor clear of the car (its parts stand
	# within x -30..30, z -104..90 LDU), as stepfast2_probe aims.
	var placed: int = 0
	var carrying: bool = _builder.is_carrying()
	if carrying:
		for spot: Vector3 in [Vector3(200, 0, 200), Vector3(-200, 0, 200), Vector3(200, 0, -200)]:
			for _n: int in 4:
				_builder.update_preview(spot + Vector3(0, 4000, 0), Vector3.DOWN)
				await process_frame
			placed = _builder.place()
			if placed > 0:
				break
	await _frames(4)
	_note2("the person's paste: in hand %s, put down %d (carrying %s after)" % [str(carrying), placed,
		str(_builder.is_carrying())])
	_check("the paste was put down (%d)" % placed, placed > 0)
	await _autosave_long()
	_judge("the person's paste, put down", _state())
	await _judge_simple("the person's paste, put down")


# -- an open taken back -------------------------------------------------------------------


func _case_reopen() -> void:
	# The car as it ships, an open over it, taken back.
	await _car_ready()
	await _frames(4)
	var opened: int = int(_main.call("_open", SS_HOUSE))
	await _frames(10)
	var back: bool = await _bar().reopen()
	await _settled()
	_note2("the car, an open over it taken back: opened %d, back %s, \"%s\", example %s, %d parts, unsaved %s"
		% [opened, str(back), _store.title, str(_store.example), _parts_now().size(),
		str(_store.has_unsaved_work())])
	_check("an open over the car taken back puts the car back (%s, \"%s\")" % [str(back), _store.title],
		back and _store.title == "Car" and _store.example)
	_check("...as it shipped: New asks nothing (unsaved work %s)" % str(_store.has_unsaved_work()),
		not _store.has_unsaved_work())

	# The car with a guest's parts, an open over it, taken back.
	await _car_ready()
	var together: Together = await _session_alone()
	await _guest_parts(together, 3)
	await together.end()
	await _frames(6)
	var had: int = _parts_now().size()
	opened = int(_main.call("_open", SS_HOUSE))
	await _frames(10)
	back = await _bar().reopen()
	await _settled()
	var unsaved: bool = _store.has_unsaved_work()
	_note2("the guests' car, an open over it taken back: back %s, \"%s\", %d of %d parts, %d added, unsaved %s"
		% [str(back), _store.title, _parts_now().size(), had, _added(), str(unsaved)])
	_check("...the guests' car taken back has every part (%d of %d, %d added)" % [_parts_now().size(),
		had, _added()], back and _parts_now().size() == had and _added() == 3)
	_check("...and it is somebody's: New asks (unsaved work %s), not the untouched car (%s)"
		% [str(unsaved), str(_untouched())], unsaved and not _untouched())
	await _judge_simple("the guests' car, an open over it taken back")


# -- the person's own file, painted, then a session begun ---------------------------------


## The sibling of the car's rule in New's other early answer, a model as it
## was opened (ModelStore._opened_whole): a part painted is in the history,
## and Together.start forgets the history, so nothing to undo said the file
## was as it opened and New put the paint away without a word.
func _case_own() -> void:
	await _car_ready()
	var path: String = ModelStore.SAVE_DIR + "Mine.ldr"
	_write(path, FileAccess.get_file_as_string(SS_HOUSE))
	var opened: bool = await _open(path)
	var fresh: bool = _store.has_unsaved_work()
	_note2("the person's own file opened: %s, \"%s\", %d parts, unsaved %s" % [str(opened), _store.title,
		_parts_now().size(), str(fresh)])
	_check("the person's own file just opened: New asks nothing (unsaved work %s)" % str(fresh),
		opened and not fresh)
	var brick: BrickWorld.Brick = _world.get_brick(int(_plain_ids()[0]))
	var to: int = 1 if brick.color_code != 1 else 4
	_builder.paint_brick(brick.id, to)
	await _autosave_long()
	var painted: bool = _store.has_unsaved_work()
	var together: Together = await _session_alone()
	_builder.forget_history()
	await _frames(4)
	var begun: bool = _store.has_unsaved_work()
	await together.end()
	await _frames(6)
	var ended: bool = _store.has_unsaved_work()
	_note2("...painted %s; then a session begun %s; then ended %s (unsaved work each)" % [str(painted),
		str(begun), str(ended)])
	_check("the person's own file painted: New asks (unsaved work %s)" % str(painted), painted)
	_check("...then a session begun over it: New still asks before the paint goes (unsaved work %s)"
		% str(begun), begun)
	_check("...and once the session ended (unsaved work %s)" % str(ended), ended)
	_empty_saves()
	await _to_full()
