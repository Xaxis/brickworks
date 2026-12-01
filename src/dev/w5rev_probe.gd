## w5rev: an independent review's attacks on walk5 (f45f907c6), the second on
## the line: the into-plate gate in Builder.place() (floor_takes) wherever a
## part goes down, a refused copy kept in hand and what the next acts do with
## it, Full's place() beside it, and the hold read per finger from the page's
## times (Main.touch_held_ms) in Full and in Simple: a drag, a pinch, two
## fingers. Headless, by the layer's and Main's own calls (memory
## headless-simple-probe-input). Runs on walk5 and on pre261 alike: walk5's
## names are asked for with get/has_method, and each line says what it saw.
##
##   godot --headless --path . --script src/dev/w5rev_probe.gd -- --headless-ok
##   tools/probe.sh w5rev_probe -- --headless-ok
##   tools/probe.sh w5rev_probe -- --headless-ok --case=gate,hand
##
## --case= gate, hand, full, hold, simplehold (all when not said). Exits
## non-zero when a check fails.
extends "res://src/dev/walk5_probe.gd"

## The Roof 6 x 8 x 9 Half Pyramid: the one tray part that, put on a 2 x 4,
## reaches down through the plate (appwalk3 F4; w4rev's plate case, -98 LDU).
const ROOF := "33215"


func _probe_name() -> String:
	return "w5rev_probe"


func _run() -> void:
	if not await _start("wheel,gate,hand,full,hold,simplehold"):
		return
	print("w5rev: floor_takes here %s, touch_times here %s" % [str("floor_takes" in _builder),
		str("touch_times" in _main)])
	for one: String in ["wheel", "gate", "hand", "full", "hold", "simplehold"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"wheel":
				await _case_wheel()
			"gate":
				await _case_gate()
			"hand":
				await _case_hand()
			"full":
				await _case_full()
			"hold":
				await _case_hold5()
			"simplehold":
				await _case_simplehold()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _walk5() -> bool:
	return "floor_takes" in _builder


## walk6's one outcome for a refused place (Builder.refuse, Builder.refusal).
func _walk6() -> bool:
	return "refusal" in _builder


## The model's parts as [part, colour, place] lines, sorted: what a Save of it
## must hold.
func _sig() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var o: Vector3 = brick.transform.origin
		out.append("%s c%d %d %d %d" % [brick.part_id, brick.color_code, roundi(o.x), roundi(o.y), roundi(o.z)])
	out.sort()
	return out


func _parts_named(part: String) -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == part and not _store.scenery.has(brick.id):
			out.append(brick.id)
	return out


## A 2 x 4 on the plate, and the roof standing on the plate beside it (where
## it reaches nothing under the floor): [base, roof], 0 for one not put.
func _base_and_roof() -> Array:
	await _to_simple()
	await _fresh()
	var base: int = await _drop("3001", 4, _base_point(-0.4, -0.4))
	await _seat_done()
	var roof: int = 0
	for spot: Vector2 in [Vector2(0.45, 0.45), Vector2(0.5, -0.3), Vector2(-0.3, 0.5), Vector2(0.3, 0.3)]:
		roof = await _drop(ROOF, 1, _base_point(spot.x, spot.y))
		await _seat_done()
		if roof != 0:
			break
		_simple.call("_put_hand_away")
	return [base, roof]


# -- wheel: Simple's Specials, a wheel on its wheel holder ----------------------------------


## The tray's wheel holder (4600) and wheel (4624c01), a car's first two
## parts: the holder on the plate, then the wheel aimed at each pin's tip; and
## the holder on a 2 x 4, the same. Each line says what went down.
func _case_wheel() -> void:
	for raised: bool in [false, true]:
		await _to_simple()
		await _fresh()
		var under: int = 0
		var at_base: Vector2 = _base_point(0.0, 0.0)
		if raised:
			under = await _drop("3001", 4, at_base)
			await _seat_done()
			at_base = _top_point(under)
		var holder: int = await _drop("4600", 4, at_base)
		await _seat_done()
		print("  WHEEL holder on the %s: %d, lowest %.2f, box %s" % ["2 x 4" if raised else "plate", holder,
			_lowest(holder), str(_box_of(holder))])
		if holder == 0:
			_check("a wheel holder put on the %s" % ("2 x 4" if raised else "plate"), false)
			continue
		var box: AABB = _box_of(holder)
		var pin_y: float = box.position.y + 3.0
		var result: String = ""
		for side: float in [1.0, -1.0]:
			var tip_x: float = box.end.x - 1.0 if side > 0.0 else box.position.x + 1.0
			for dx: float in [0.0, 3.0 * side, -3.0 * side]:
				var spot: Vector3 = Vector3(tip_x + dx, pin_y, box.get_center().z)
				var aim: Vector2 = _camera.unproject_position(spot)
				var count: int = _world.brick_count()
				var put: int = await _drop("4624c01", 4, aim)
				await _seat_done()
				result = "side %+d dx %+.0f: put %d, why \"%s\", said \"%s\", lowest %s, parts %d -> %d" % [
					int(side), dx, put, _why(), _said(), "%.2f" % _lowest(put) if put != 0 else "-", count,
					_world.brick_count()]
				print("  WHEEL on the %s's holder, %s" % ["2 x 4" if raised else "plate", result])
				_simple.call("_put_hand_away")
				await _frames(2)
				if put != 0 or _why() == "into the plate":
					break
			if put_or_refused(result):
				break
		if not raised:
			_note2("a wheel on the holder standing on the plate: %s" % result)


func put_or_refused(line: String) -> bool:
	return not line.contains(": put 0,") or line.contains("into the plate")


# -- gate: each way the roof goes down onto the 2 x 4 --------------------------------------


func _case_gate() -> void:
	var made: Array = await _base_and_roof()
	var base: int = made[0]
	var roof: int = made[1]
	_check("a 2 x 4 (%d) and the roof standing on the plate (%d, lowest %.2f)" % [base, roof, _lowest(roof)],
		base != 0 and roof != 0 and _lowest(roof) > -1.0)
	if base == 0 or roof == 0:
		return
	# From the tray onto the 2 x 4.
	var count: int = _world.brick_count()
	var put: int = await _drop(ROOF, 2, _top_point(base))
	await _seat_done()
	print("  GATE tray onto the 2 x 4: put %d, why \"%s\", said \"%s\", lowest %.2f, parts %d -> %d" % [put,
		_why(), _said(), _lowest(put) if put != 0 else INF, count, _world.brick_count()])
	if _walk5():
		_check("walk5: the roof from the tray onto the 2 x 4 is refused, into the plate (why %s)" % _why(),
			put == 0 and _why() == "into the plate")
	if put != 0:
		await _press_button("undo")
		await _frames(3)
	_simple.call("_put_hand_away")
	await _frames(2)
	# Moved by a finger from the plate onto the 2 x 4.
	var was: Transform3D = _world.get_brick(roof).transform
	var from: Vector2 = _point_on(roof)
	var to: Vector2 = _top_point(base)
	if from == Vector2.INF:
		_note2("the roof is not under any point of the model's room")
	else:
		_simple.call("_press", from, 0)
		for n: int in range(1, 11):
			_simple.call("_drag", from.lerp(to, n / 10.0))
			await _frames(1)
		_simple.call("_release", to)
		await _frames(4)
		await _seat_done()
		var moved: bool = not _world.get_brick(roof).transform.is_equal_approx(was)
		print("  GATE moved onto the 2 x 4: moved %s, why \"%s\", said \"%s\", lowest %.2f" % [str(moved), _why(),
			_said(), _lowest(roof)])
		if _walk5():
			_check("walk5: the roof moved onto the 2 x 4 is put back where it was (moved %s, lowest %.2f)" % [
				str(moved), _lowest(roof)], not moved and _lowest(roof) > -1.0)
		if moved:
			await _press_button("undo")
			await _frames(3)
	# A copy in hand (as when there is no room beside it) tapped onto the 2 x 4.
	_simple.call("_pick", [roof])
	await _frames(2)
	_verbs.duplicate_selection(false)
	await _frames(3)
	count = _world.brick_count()
	var holding: bool = _builder.is_carrying()
	if holding:
		await _layer_tap(_top_point(base))
		await _frames(3)
	var lows: Array = []
	for id: int in _parts_named(ROOF):
		lows.append(snappedf(_lowest(id), 0.01))
	print("  GATE copy in hand %s tapped onto the 2 x 4: parts %d -> %d, in hand %s, why \"%s\", said \"%s\", roofs' lowest %s"
		% [str(holding), count, _world.brick_count(), str(_builder.is_carrying()), _why(), _said(), str(lows)])
	# walk6 (the lead's one outcome, Builder.refuse): the copy refused is not
	# put, and the hand is empty; walk5 kept it in hand, which F3 found a trap.
	if _walk6():
		_check("walk6: the copy is refused, not put, the hand empty (parts %d -> %d, in hand %s, why %s)" % [count,
			_world.brick_count(), str(_builder.is_carrying()), _why()],
			holding and _world.brick_count() == count and not _builder.is_carrying() and _why() == "into the plate")
	elif _walk5():
		_check("walk5: the copy is refused and kept in hand (parts %d -> %d, in hand %s)" % [count,
			_world.brick_count(), str(_builder.is_carrying())],
			holding and _world.brick_count() == count and _builder.is_carrying())
	if _builder.is_carrying():
		_verbs.put_away()
	await _frames(3)


# -- hand: a refused copy kept in hand, then the next acts ---------------------------------


## The roof's copy in hand, refused on the 2 x 4: true when it is still held.
func _refused_copy(base: int, roof: int) -> bool:
	if _builder.is_carrying():
		_verbs.put_away()
	_simple.call("_pick", [roof])
	await _frames(2)
	_verbs.duplicate_selection(false)
	await _frames(3)
	if not _builder.is_carrying():
		return false
	await _layer_tap(_top_point(base))
	await _frames(3)
	return _builder.is_carrying()


func _case_hand() -> void:
	var made: Array = await _base_and_roof()
	var base: int = made[0]
	var roof: int = made[1]
	if base == 0 or roof == 0:
		_check("a 2 x 4 and the roof to copy (%d, %d)" % [base, roof], false)
		return
	# 1. A brick dragged from the tray onto open plate, the copy in hand: which
	# part goes down?
	var held: bool = await _refused_copy(base, roof)
	var before: Array = _sig()
	var put: int = await _drop("3003", 14, _base_point(-0.6, 0.6))
	await _seat_done()
	var went: String = _world.get_brick(put).part_id if put != 0 and _world.get_brick(put) != null else ""
	var added: Array = _sig().filter(func(line: String) -> bool: return not before.has(line))
	print("  HAND tray 2 x 2 dropped on open plate with the copy in hand %s: put %d (%s), why \"%s\", said \"%s\", added %s, still in hand %s"
		% [str(held), put, went, _why(), _said(), str(added), str(_builder.is_carrying())])
	if held:
		_check("a 2 x 2 from the tray with a refused copy in hand: the 2 x 2 goes down, not the copy (%s; added %s)"
			% [went, str(added)], added.size() == 1 and str(added[0]).begins_with("3003 "))
	for _n: int in 4:
		if _world.brick_count() <= 2 + _store.scenery.size():
			break
		if not await _press_button("undo"):
			break
		await _frames(2)
	if _builder.is_carrying():
		_verbs.put_away()
	await _frames(2)
	# 2. Undo with the refused copy in hand: the copy or the model's last change?
	var extra: int = await _drop("3003", 14, _base_point(0.6, -0.6))
	await _seat_done()
	held = await _refused_copy(base, roof)
	before = _sig()
	var undone: bool = await _press_button("undo")
	await _frames(3)
	var after: Array = _sig()
	var lost: Array = before.filter(func(line: String) -> bool: return not after.has(line))
	print("  HAND Undo with the copy in hand %s: pressed %s, parts taken back %s, still in hand %s" % [str(held),
		str(undone), str(lost), str(_builder.is_carrying())])
	if held:
		_note2("Undo with a refused copy in hand takes back %s (the 2 x 2 put before it: %d)" % [
			"the model's last change" if not lost.is_empty() else "nothing of the model", extra])
	if not lost.is_empty():
		await _press_button("redo")
		await _frames(3)
	# 3. Delete and Copy with the copy in hand: refused silently?
	held = await _refused_copy(base, roof)
	_simple.call("_pick", [base])
	var deleted: int = int(_simple.call("delete_selected"))
	var copied: int = int(_simple.call("copy_selected"))
	print("  HAND with the copy in hand %s: Delete took %d, Copy made %d, said \"%s\"" % [str(held), deleted, copied,
		_said()])
	# 4. Escape with the copy in hand.
	held = await _refused_copy(base, roof)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	Input.flush_buffered_events()
	await _frames(2)
	var up := esc.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await _frames(3)
	print("  HAND Escape with the copy in hand %s: still in hand %s" % [str(held), str(_builder.is_carrying())])
	# 5. Save with the copy in hand: the file has the model's parts, not the copy.
	held = await _refused_copy(base, roof)
	before = _sig()
	var path: String = ModelStore.SAVE_DIR + "w5rev_hand.ldr"
	var saved: bool = bool(_main.call("save_model", path))
	if _builder.is_carrying():
		_verbs.put_away()
	await _frames(2)
	await _open(path)
	var reopened: Array = _sig()
	print("  HAND Save with the copy in hand %s: saved %s, %d parts before, %d reopened, same %s" % [str(held),
		str(saved), before.size(), reopened.size(), str(before == reopened)])
	_check("Save with a refused copy in hand writes the model's parts, the copy not among them (%d vs %d)" % [
		before.size(), reopened.size()], saved and before == reopened)
	await _to_full()


# -- full: Full's place() beside pre261 ---------------------------------------------------


func _case_full() -> void:
	# Simple first, so its floor_takes is set and put back on the way out.
	await _to_simple()
	await _fresh()
	await _to_full()
	if _walk5():
		_check("Full after Simple: floor_takes put back (%s)" % str(_builder.get("floor_takes")),
			_builder.get("floor_takes") == true)
	var base: int = await _full_put("3001", 4, _base_point(-0.4, -0.4))
	var roof: int = await _full_put(ROOF, 1, _top_point(base) if base != 0 else _base_point(0.0, 0.0))
	print("  FULL a 2 x 4 %d; the roof put on it %d, lowest %.2f, below %.2f, said \"%s\"" % [base, roof,
		_lowest(roof), float(_builder.get("below")), _bar_said()])
	_check("Full puts the roof on the 2 x 4 through the floor, as pre261 does (%d, lowest %.2f)" % [roof,
		_lowest(roof)], base != 0 and roof != 0)
	# Full's drag: the roof moved off and back onto the 2 x 4 by Main's own drop.
	if roof != 0:
		var other: int = await _full_put("3001", 2, _base_point(0.5, 0.5))
		_builder.clear_selection()
		_builder.select_brick(roof, false)
		_verbs.lift()
		await _frames(2)
		_main.call("_drop_dragged", _top_point(other) if other != 0 else _base_point(0.5, 0.5))
		await _frames(3)
		print("  FULL the roof lifted and let go on another 2 x 4 (%d): in hand %s, lowest %.2f, said \"%s\"" % [
			other, str(_builder.is_carrying()), _lowest(roof), _bar_said()])
		_check("Full's drag puts the roof down on the 2 x 4, into the floor as pre261 (lowest %.2f, in hand %s)" % [
			_lowest(roof), str(_builder.is_carrying())], not _builder.is_carrying() and _lowest(roof) <= -1.0)
		# Full's copy and paste onto the 2 x 4.
		_builder.clear_selection()
		_builder.select_brick(roof, false)
		_shell().run("copy")
		await _frames(2)
		_shell().run("paste")
		await _frames(3)
		var count: int = _world.brick_count()
		var pasting: bool = _builder.is_carrying()
		if pasting:
			_main.call("_aim_at", _top_point(base))
			_builder.place()
			await _frames(3)
		print("  FULL paste of the roof onto the first 2 x 4: in hand %s, parts %d -> %d" % [str(pasting), count,
			_world.brick_count()])
		_check("Full pastes the roof onto the 2 x 4 as pre261 (in hand %s, parts %d -> %d)" % [str(pasting), count,
			_world.brick_count()], not pasting or _world.brick_count() == count + 1)
		if _builder.is_carrying():
			_verbs.put_away()


func _full_put(part: String, colour: int, at: Vector2) -> int:
	_builder.cancel_carry()
	_main.call("_on_part_chosen", part)
	_builder.held_color = colour
	await _frames(2)
	_main.call("_aim_at", at)
	var id: int = _builder.place()
	await _frames(3)
	return id


func _bar_said() -> String:
	var bar: Object = _main.get("_bar")
	for name: String in ["_said", "said", "_status_text"]:
		if name in bar:
			return str(bar.get(name))
	return "?"


# -- hold: Full on a phone, by the finger's own times ---------------------------------------


func _case_hold5() -> void:
	await _from_full_open()
	await _frames(10)
	if _phone == null or not ("touch_times" in _main):
		_note2("hold: phone %s, touch_times %s: walk5's hold is not here" % [str(_phone != null),
			str("touch_times" in _main)])
		return
	var sheet: Variant = _phone.get("_context")
	var blue: int = _id_where(func(b: BrickWorld.Brick) -> bool: return b.color_code == 1 and b.group.is_empty())
	var at: Vector2 = _camera.unproject_position(_box_of(blue).get_center() + Vector3(0, 12, 0))
	var times: Dictionary = {}
	_main.set("touch_times", func(index: int) -> int: return int(times.get(index, -1)))
	# A drag held 800 ms by its times: press, a move past the slop, lift, in one frame.
	await _shut(sheet)
	times.merge({0: 800}, true)
	_main.call("_input", _touch5(0, at, true))
	_main.call("_unhandled_input", _touch5(0, at, true))
	for step: int in range(1, 6):
		var moved := InputEventMouseMotion.new()
		moved.position = at + Vector2(step * 24.0, 0.0)
		moved.button_mask = MOUSE_BUTTON_MASK_LEFT
		_main.call("_input", moved)
		_main.call("_unhandled_input", moved)
	_main.call("_input", _touch5(0, at + Vector2(120, 0), false))
	_main.call("_unhandled_input", _touch5(0, at + Vector2(120, 0), false))
	await _frames(4)
	var open: bool = (sheet as Object).call("is_open")
	_check("Full, a drag of 120 px held 800 ms by its times, in one frame: no part's actions (open %s)" % str(open),
		not open)
	# A pinch: two fingers down, both held 800 ms, lifted, in one frame.
	await _shut(sheet)
	times.clear()
	times.merge({0: 800, 1: 800})
	_main.call("_input", _touch5(0, at, true))
	_main.call("_unhandled_input", _touch5(0, at, true))
	_main.call("_input", _touch5(1, at + Vector2(80, 80), true))
	_main.call("_unhandled_input", _touch5(1, at + Vector2(80, 80), true))
	_main.call("_input", _touch5(0, at, false))
	_main.call("_unhandled_input", _touch5(0, at, false))
	_main.call("_input", _touch5(1, at + Vector2(80, 80), false))
	_main.call("_unhandled_input", _touch5(1, at + Vector2(80, 80), false))
	await _frames(4)
	open = (sheet as Object).call("is_open")
	_check("Full, two fingers down and lifted in one frame, both held 800 ms: no part's actions (open %s)" % str(open),
		not open)
	# The second finger lifted first, the first held on: still a pinch.
	await _shut(sheet)
	_main.call("_input", _touch5(0, at, true))
	_main.call("_unhandled_input", _touch5(0, at, true))
	_main.call("_input", _touch5(1, at + Vector2(80, 80), true))
	_main.call("_unhandled_input", _touch5(1, at + Vector2(80, 80), true))
	_main.call("_input", _touch5(1, at + Vector2(80, 80), false))
	_main.call("_unhandled_input", _touch5(1, at + Vector2(80, 80), false))
	_main.call("_input", _touch5(0, at, false))
	_main.call("_unhandled_input", _touch5(0, at, false))
	await _frames(4)
	open = (sheet as Object).call("is_open")
	_check("Full, a pinch's second finger lifted first, the first held 800 ms: no part's actions (open %s)" % str(open),
		not open)
	# A hold the frames saw, then its lift read again by the times: one sheet, not two.
	await _shut(sheet)
	times.clear()
	times.merge({0: 900})
	_main.call("_unhandled_input", _touch5(0, at, true))
	await create_timer(0.7).timeout
	var by_timer: bool = (sheet as Object).call("is_open")
	var opens: int = 0
	if by_timer:
		(sheet as Object).call("close")
		await _frames(2)
	_main.call("_input", _touch5(0, at, false))
	_main.call("_unhandled_input", _touch5(0, at, false))
	await _frames(4)
	opens = 1 if (sheet as Object).call("is_open") else 0
	_check("Full, a hold the timer saw (%s), shut, then lifted: the lift opens nothing again (%d)" % [str(by_timer),
		opens], by_timer and opens == 0)
	# Quick taps in a row of one finger, times 120: none a hold.
	await _shut(sheet)
	times.clear()
	times.merge({0: 120})
	var any: bool = false
	for n: int in 4:
		_one_frame_touch(0, at)
		await _frames(2)
		any = any or bool((sheet as Object).call("is_open"))
	_check("Full, four quick taps of 120 ms: no part's actions (%s)" % str(any), not any)
	await _shut(sheet)
	_main.set("touch_times", Callable())


func _touch5(index: int, at: Vector2, down: bool) -> InputEventScreenTouch:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.pressed = down
	touch.position = at
	return touch


# -- simplehold: Simple's lift read by the times --------------------------------------------


func _case_simplehold() -> void:
	await _to_simple()
	await _fresh()
	if not ("touch_times" in _main):
		_note2("simplehold: walk5's hold is not here")
		return
	var base: int = await _drop("3001", 4, _base_point(0.0, 0.0))
	await _seat_done()
	var at: Vector2 = _point_on(base)
	var times: Dictionary = {}
	_main.set("touch_times", func(index: int) -> int: return int(times.get(index, -1)))
	var counts: Dictionary = _simple.get("counts")
	var rows: Array = [
		["press and lift in one frame, 700 ms by its times", {0: 700}, 0, Vector2.ZERO, true],
		["a tap of 120 ms", {0: 120}, 0, Vector2.ZERO, false],
		["finger 2 held 700 ms, its own times", {2: 700, 0: 100}, 2, Vector2.ZERO, true],
		["a drag of 150 points held 900 ms", {0: 900}, 0, Vector2(150, 0), false],
	]
	for row: Array in rows:
		_simple.call("reset", false)
		var sheet: Object = _simple.get("_more")
		if sheet != null and sheet.call("is_open"):
			sheet.call("close")
		await _frames(3)
		times.clear()
		times.merge(row[1])
		var was: int = int(counts.get("like_opened", 0))
		var where_was: Transform3D = _world.get_brick(base).transform
		_simple.call("_press", at, int(row[2]))
		var shift: Vector2 = row[3]
		if shift != Vector2.ZERO:
			for n: int in range(1, 6):
				_simple.call("_drag", at + shift * (n / 5.0))
		_simple.call("_release", at + shift)
		await _frames(4)
		await _seat_done()
		var opened: bool = int(counts.get("like_opened", 0)) > was
		_check("Simple, %s: more like it %s (opened %s)" % [row[0], "opens" if row[4] else "stays shut",
			str(opened)], opened == bool(row[4]))
		if not _world.get_brick(base).transform.is_equal_approx(where_was):
			await _press_button("undo")
			await _frames(3)
	# Two fingers, both held 900 ms by their times, in one frame, by the
	# layer's own routing of each touch (its _input, then _unhandled_input):
	# the second lifted first, then the first; and the first lifted first.
	for order: Array in [[0, 1, 1, 0], [0, 1, 0, 1]]:
		_simple.call("reset", false)
		await _frames(3)
		times.clear()
		times.merge({0: 900, 1: 900})
		var before: int = int(counts.get("like_opened", 0))
		var downs: Dictionary = {}
		for index: int in order:
			var spot: Vector2 = at if index == 0 else at + Vector2(120, 120)
			var ev: InputEventScreenTouch = _touch5(index, spot, not downs.has(index))
			downs[index] = true
			_simple.call("_input", ev)
			_simple.call("_unhandled_input", ev)
		await _frames(4)
		_check("Simple, two fingers both held 900 ms, %s in one frame: nothing opens (%d -> %d)" % [
			"second lifted first" if order[2] == 1 else "first lifted first", before,
			int(counts.get("like_opened", 0))], int(counts.get("like_opened", 0)) == before)
	_main.set("touch_times", Callable())
	_simple.call("reset", false)
	await _to_full()
