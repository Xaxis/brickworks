## walk6: a refused place has one outcome, the Builder's (Builder.refuse):
## the model exactly as before, the hand empty, no undo step, and why said.
## Proven with the one tray part that really reaches the plate, the Roof
## 6 x 8 x 9 half pyramid (33215) on a 2 x 4 (lowest -98 LDU, w5rev F2), each
## way it goes down in Simple: from the tray, moved, a copy, a paste, and a
## session's open_model into=true; then a carried copy's ways out (a tray
## pick, Undo, let go off the plate), and Full beside it (the roof put through
## the floor as pre261 puts it; a refused drag back where it was, said on the
## status line). Runs on walk6 and on pre261 alike: walk6's checks ask for
## Builder.refusal, and each line says what it saw for the two runs to compare.
## Headless by the layer's and Main's own calls (memory
## headless-simple-probe-input); "pictures" in a window, for the lead.
##
##   godot --path . --resolution 390x844 --script src/dev/walk6_probe.gd -- --case=pictures
##   godot --headless --path . --script src/dev/walk6_probe.gd -- --headless-ok
##   tools/probe.sh walk6_probe -- --headless-ok
##   PROBE_SIZE=390x844 tools/probe.sh walk6_probe -- --case=pictures --pictures=DIR
##
## --case= tray, move, copy, paste, mcp, ways, full (all when not said), and
## pictures (a window's only). Exits non-zero when a check fails.
extends "res://src/dev/w5rev_probe.gd"

var _tools: AppTools


func _probe_name() -> String:
	return "walk6_probe"


func _run() -> void:
	if not await _start("tray,move,copy,paste,mcp,ways,full"):
		return
	print("walk6: one outcome here %s (floor_takes %s)" % [str(_walk6()), str(_walk5())])
	_tools = AppTools.new()
	_tools.app = _main
	_tools.assistant = _main.get("_assistant")
	for one: String in ["tray", "move", "copy", "paste", "mcp", "ways", "full", "pictures"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"tray":
				await _case_tray(false)
			"move":
				await _case_move6(false)
			"copy":
				await _case_copy6(false)
			"paste":
				await _case_paste6(false)
			"mcp":
				await _case_mcp()
			"ways":
				await _case_ways()
			"full":
				await _case_full6(false)
			"pictures":
				await _case_pictures6()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


# -- the outcome ----------------------------------------------------------------------------


## The status line's words now (w5rev's read the bar's count of sayings,
## its _said, not what it says).
func _bar_said() -> String:
	return (_main.get("_bar") as ModelBar).status_text()


## What a refusal must leave: [the model's parts, undo depth].
func _before() -> Array:
	return [_sig(), _builder.history_depth()]


## The one outcome checked after a refused place, in [param where]: the model
## as [param was] holds it, no undo step, nothing in hand, why said ([param
## why]: Simple's last_drop why, or "" for Full, whose line is read instead).
func _outcome(where: String, was: Array, put: bool, why: String) -> void:
	var same: bool = _sig() == was[0]
	var depth: int = _builder.history_depth()
	var empty: bool = not _builder.is_carrying() and not _builder.holds_lift()
	var refusal: Dictionary = _builder.get("refusal") if _walk6() else {}
	var said: String = _said() if why != "" else _bar_said()
	print("  OUTCOME %s: put %s, model same %s, undo %d -> %d, in hand %s, why \"%s\", said \"%s\", refusal %s" % [
		where, str(put), str(same), int(was[1]), depth, str(not empty), _why() if why != "" else "",
		said, str(refusal)])
	if not _walk6():
		return
	_check("%s: refused, the model exactly as before (put %s, same %s)" % [where, str(put), str(same)],
		not put and same)
	_check("%s: no undo step (%d -> %d)" % [where, int(was[1]), depth], depth == int(was[1]))
	_check("%s: the hand empty (carrying %s, lift %s)" % [where, str(_builder.is_carrying()),
		str(_builder.holds_lift())], empty)
	if why != "":
		var words: String = str(_simple.call("atr", "It would go into the plate there" if why == "into the plate"
			else "No room there" if why == "no room" else "Put it on the plate or on a brick"))
		_check("%s: why said, \"%s\" (why %s)" % [where, said, _why()], _why() == why and said == words)
	else:
		_check("%s: why said on the status line, \"%s\"" % [where, said],
			not refusal.is_empty() and said == str(refusal.get("words", "")) and said != "")


# -- tray, move, copy, paste: the roof onto the 2 x 4 in Simple ---------------------------------


func _roofed() -> Array:
	var made: Array = await _base_and_roof()
	var ok: bool = int(made[0]) != 0 and int(made[1]) != 0 and _lowest(int(made[1])) > -1.0
	_check("a 2 x 4 (%d) and the roof standing on the plate beside it (%d)" % [made[0], made[1]], ok)
	return made if ok else []


func _case_tray(shots: bool) -> void:
	var made: Array = await _roofed()
	if made.is_empty():
		return
	var was: Array = _before()
	var put: int = await _drop(ROOF, 2, _top_point(int(made[0])))
	await _frames(3)
	print("  TRAY the roof from the tray onto the 2 x 4: put %d, lowest %.2f" % [put,
		_lowest(put) if put != 0 else INF])
	await _outcome("tray", was, put != 0, "into the plate")
	if shots:
		await _shot("w6_tray_into_plate")
	if put != 0:
		await _press_button("undo")
	_simple.call("_put_hand_away")
	await _frames(2)


func _case_move6(shots: bool) -> void:
	var made: Array = await _roofed()
	if made.is_empty():
		return
	var roof: int = made[1]
	var from: Vector2 = _point_on(roof)
	if from == Vector2.INF:
		_check("the roof under a point of the screen", false)
		return
	var was: Array = _before()
	var at: Transform3D = _world.get_brick(roof).transform
	var to: Vector2 = _top_point(int(made[0]))
	_simple.call("_press", from, 0)
	for n: int in range(1, 11):
		_simple.call("_drag", from.lerp(to, n / 10.0))
		await _frames(1)
	_simple.call("_release", to)
	await _frames(4)
	await _seat_done()
	var moved: bool = not _world.get_brick(roof).transform.is_equal_approx(at)
	print("  MOVE the roof moved onto the 2 x 4: moved %s, lowest %.2f" % [str(moved), _lowest(roof)])
	await _outcome("move", was, moved, "into the plate")
	if shots:
		await _shot("w6_move_into_plate")
	if moved:
		await _press_button("undo")


## The roof's copy in hand by Copy (no room beside it: in hand, as
## EditVerbs.duplicate_beside falls back to), tapped onto the 2 x 4.
func _case_copy6(shots: bool) -> void:
	var made: Array = await _roofed()
	if made.is_empty():
		return
	_simple.call("_pick", [int(made[1])])
	await _frames(2)
	_verbs.duplicate_selection(false)
	await _frames(3)
	var holding: bool = _builder.is_carrying()
	_check("a copy of the roof in hand", holding)
	var was: Array = _before()
	await _layer_tap(_top_point(int(made[0])))
	await _frames(3)
	await _outcome("copy", was, _sig() != was[0], "into the plate")
	if shots:
		await _shot("w6_copy_into_plate")
	if _builder.is_carrying():
		_verbs.put_away()


## The roof copied and pasted (Ctrl+C, Ctrl+V: the shell's own), in hand,
## tapped onto the 2 x 4.
func _case_paste6(shots: bool) -> void:
	var made: Array = await _roofed()
	if made.is_empty():
		return
	_builder.clear_selection()
	_builder.select_brick(int(made[1]), false)
	_shell().run("copy")
	await _frames(2)
	_shell().run("paste")
	await _frames(3)
	var holding: bool = _builder.is_carrying()
	print("  PASTE in Simple: in hand %s" % str(holding))
	if not holding:
		_note2("paste put nothing in Simple's hand here")
		return
	var was: Array = _before()
	await _layer_tap(_top_point(int(made[0])))
	await _frames(3)
	await _outcome("paste", was, _sig() != was[0], "into the plate")
	if shots:
		await _shot("w6_paste_into_plate")
	if _builder.is_carrying():
		_verbs.put_away()


# -- mcp: a session's open_model into=true while Simple is up ----------------------------------


## A model of a 2 x 4 with the roof put on it in Full (through the floor, as
## Full puts it), saved; then in Simple, a session brings it into the model.
## Refused, the answer says why and the model is as it was; put, it says
## where. Either way the hand is empty after.
func _case_mcp() -> void:
	await _to_simple()
	await _fresh()
	await _to_full()
	var base: int = await _full_put("3001", 4, _base_point(0.0, 0.0))
	var roof: int = await _full_put(ROOF, 1, _top_point(base) if base != 0 else _base_point(0.0, 0.0))
	_builder.held_part = ""
	var path: String = ModelStore.SAVE_DIR + "w6_roofed.ldr"
	var saved: bool = bool(_main.call("save_model", path))
	print("  MCP a 2 x 4 %d and the roof on it %d (lowest %.2f), saved %s" % [base, roof, _lowest(roof), str(saved)])
	var name: String = ""
	for entry: ModelStore.Entry in _store.list_saved():
		if entry.path.get_file() == path.get_file():
			name = entry.name
	_check("the roofed model saved to bring in (%s, \"%s\")" % [str(saved), name], saved and not name.is_empty())
	if name.is_empty():
		return
	await _to_simple()
	await _fresh()
	var under: int = await _drop("3001", 4, _base_point(0.0, 0.0))
	await _seat_done()
	var was: Array = _before()
	var answer: String = str(await _tools.run("open_model", {"name": name, "into": true}))
	await _frames(4)
	var refused: bool = answer.begins_with("Could not put")
	var lows: Array = []
	for id: int in _parts_named(ROOF):
		lows.append(snappedf(_lowest(id), 0.01))
	print("  MCP into=true over Simple (a 2 x 4 %d down): \"%s\"; roofs' lowest %s, in hand %s" % [under,
		answer.replace("\n", " ").left(260), str(lows), str(_builder.is_carrying())])
	_check("MCP: the hand empty after open_model into=true (carrying %s)" % str(_builder.is_carrying()),
		not _builder.is_carrying())
	if refused:
		_check("MCP: refused, the model as it was and no undo step (undo %d -> %d)" % [int(was[1]),
			_builder.history_depth()], _sig() == was[0] and _builder.history_depth() == int(was[1]))
		if _walk6():
			_check("MCP: the refusal says why (\"%s\")" % answer.left(200), answer.contains(": it would go into")
				or answer.contains(": no room there") or answer.contains(": nothing there"))
	else:
		_check("MCP: put, nothing reaching into the plate in Simple (%s)" % str(lows),
			not _walk6() or lows.all(func(low: float) -> bool: return low > -1.0))
	# The Builder's own refusal under a session's name, as open_model's
	# place() is: its words, the hand empty, said on Simple's line too.
	_simple.call("_pick", [under])
	await _frames(2)
	if _walk6():
		var lone: Array = await _base_and_roof()
		if int(lone[0]) != 0 and int(lone[1]) != 0:
			_builder.clear_selection()
			_builder.hold_copy(Carry.gather(_world, _world.library, [int(lone[1])]))
			_main.call("_aim_at", _top_point(int(lone[0])))
			was = _before()
			var first: int = int(Builder.by("w6 session", _builder.place))
			await _frames(3)
			var refusal: Dictionary = _builder.get("refusal")
			print("  MCP the Builder's place() by a session, the roof's copy onto the 2 x 4: %d, refusal %s" % [
				first, str(refusal)])
			_check("a session's place() of the roof onto the 2 x 4: refused into the plate, its words %s" % str(
				refusal.get("words", "")), first == 0 and str(refusal.get("why", "")) == "into the plate"
				and str(refusal.get("words", "")).begins_with("it would go into the plate there"))
			await _outcome("session place", was, first != 0, "into the plate")


# -- ways: a copy in hand and the ways out of it --------------------------------------------


func _case_ways() -> void:
	var made: Array = await _roofed()
	if made.is_empty():
		return
	var base: int = made[0]
	var roof: int = made[1]
	# A tray pick lets go of the copy first: the 2 x 2 goes down, not the copy.
	await _copy_in_hand(roof)
	var before: Array = _sig()
	var put: int = await _drop("3003", 14, _base_point(-0.6, 0.6))
	await _seat_done()
	var added: Array = _sig().filter(func(line: String) -> bool: return not before.has(line))
	print("  WAYS a 2 x 2 from the tray with a copy in hand: put %d, added %s, in hand %s" % [put, str(added),
		str(_builder.is_carrying())])
	if _walk6():
		_check("a tray pick lets go of the copy: the 2 x 2 goes down, not the copy (added %s)" % str(added),
			added.size() == 1 and str(added[0]).begins_with("3003 ") and not _builder.is_carrying())
	if put != 0:
		await _press_button("undo")
	_simple.call("_put_hand_away")
	await _frames(2)
	# Undo with a copy in hand puts the copy away, the model untouched.
	var extra: int = await _drop("3003", 14, _base_point(0.6, -0.6))
	await _seat_done()
	await _copy_in_hand(roof)
	var was: Array = _before()
	await _press_button("undo")
	await _frames(3)
	print("  WAYS Undo with a copy in hand (a 2 x 2 %d put before): model same %s, undo %d -> %d, in hand %s" % [
		extra, str(_sig() == was[0]), int(was[1]), _builder.history_depth(), str(_builder.is_carrying())])
	if _walk6():
		_check("Undo with a copy in hand puts the copy away and leaves the model (same %s, in hand %s)" % [
			str(_sig() == was[0]), str(_builder.is_carrying())],
			_sig() == was[0] and _builder.history_depth() == int(was[1]) and not _builder.is_carrying())
	if _builder.is_carrying():
		_verbs.put_away()
	# Let go off the plate: refused, the hand empty, why said.
	await _copy_in_hand(roof)
	was = _before()
	await _layer_tap(Vector2(root.get_visible_rect().size.x * 0.5, 4.0))
	await _frames(3)
	await _outcome("copy let go off the plate", was, _sig() != was[0], "off the plate")
	if _builder.is_carrying():
		_verbs.put_away()
	# No room: the copy tapped onto the roof itself, where it stands.
	await _copy_in_hand(roof)
	was = _before()
	await _layer_tap(_point_on(roof) if _point_on(roof) != Vector2.INF else _top_point(base))
	await _frames(3)
	print("  WAYS copy tapped onto the roof: why \"%s\", said \"%s\", in hand %s" % [_why(), _said(),
		str(_builder.is_carrying())])
	if _sig() == was[0] and _why() != "":
		await _outcome("copy tapped where there is no room", was, false, _why())
	if _builder.is_carrying():
		_verbs.put_away()


func _copy_in_hand(roof: int) -> void:
	if _builder.is_carrying():
		_verbs.put_away()
	_simple.call("_pick", [roof])
	await _frames(2)
	_verbs.duplicate_selection(false)
	await _frames(3)
	_check("a copy of the roof in hand", _builder.is_carrying())


# -- full: Full places what pre261 places; its refusal is the same outcome --------------------


func _case_full6(shots: bool) -> void:
	await _to_simple()
	await _fresh()
	await _to_full()
	var base: int = await _full_put("3001", 4, _base_point(-0.4, -0.4))
	var roof: int = await _full_put(ROOF, 1, _top_point(base) if base != 0 else _base_point(0.0, 0.0))
	print("  FULL the roof on the 2 x 4: %d, lowest %.2f" % [roof, _lowest(roof)])
	_check("Full puts the roof on the 2 x 4 through the floor, as pre261 (%d, lowest %.2f)" % [roof, _lowest(roof)],
		base != 0 and roof != 0)
	var other: int = await _full_put("3001", 2, _base_point(0.5, 0.5))
	_check("Full puts a second 2 x 4 on open plate (%d)" % other, other != 0)
	if base == 0 or other == 0:
		return
	# A part chosen, clicked where a part stands: refused, said, the part kept
	# chosen (a tool, not a carry: Full's next click puts another).
	_builder.cancel_carry()
	_main.call("_on_part_chosen", "3001")
	await _frames(2)
	var was: Array = _before()
	_main.call("_aim_at", _camera.unproject_position(_box_of(other).get_center()))
	# The ghost red there, as where a part stands in the way: what the click
	# does with a red ghost is what is checked, not how it came red.
	_builder.set("_ghost_valid", false)
	var id: int = _builder.place()
	await _frames(2)
	print("  FULL a 2 x 4 clicked on a red ghost: %d, said \"%s\", chosen \"%s\"" % [id, _bar_said(),
		_builder.held_part])
	if _walk6():
		_check("Full: a click on a red ghost puts nothing, no step, says why (\"%s\")" % _bar_said(),
			id == 0 and _bar_said() == str((_builder.get("refusal") as Dictionary).get("words", "-"))
			and _sig() == was[0] and _builder.history_depth() == int(was[1]))
		_check("Full: the part stays chosen after (a tool, not a carry: \"%s\")" % _builder.held_part,
			_builder.held_part == "3001")
	_builder.held_part = ""
	_verbs.set_mode("select")
	# The second 2 x 4 dragged into the first: refused, back where it was.
	var at: Transform3D = _world.get_brick(other).transform
	_builder.clear_selection()
	_builder.select_brick(other, false)
	_verbs.lift()
	await _frames(2)
	was = [_sig(), _builder.history_depth()]
	var into: Vector3 = _box_of(base).get_center()
	_main.call("_drop_dragged", _camera.unproject_position(into))
	await _frames(3)
	var back: bool = _world.get_brick(other).transform.is_equal_approx(at)
	print("  FULL the second 2 x 4 let go inside the first: back %s, in hand %s, said \"%s\"" % [str(back),
		str(_builder.is_carrying()), _bar_said()])
	if not back:
		_note2("the drag found room there; no refusal to read")
		await _undo_full()
	else:
		await _outcome("Full drag with no room", was, false, "")
		if _walk6():
			_check("Full drag: \"put back where it was\" said (\"%s\")" % _bar_said(),
				_bar_said().ends_with("put back where it was"))
	if shots:
		await _shot("w6_full_refused")


# -- pictures (a window's) --------------------------------------------------------------------


func _case_pictures6() -> void:
	if DisplayServer.get_name() == "headless":
		print("  pictures: a window's only")
		return
	await _case_tray(true)
	await _case_move6(true)
	await _case_copy6(true)
	await _case_full6(true)
