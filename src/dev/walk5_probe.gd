## walk5: w4rev's FIX FIRST on walk4 (d2a51ee15) held, beside w4rev_probe (its
## first bar). Full's hold on a phone read from the finger's own times when its
## press and its lift reach the app in one frame, as a loaded page hands them
## over (F1), each finger by its own (F5); another set's version opened over a
## set's step bar, in Full and in Simple (F3); a part put while a set's steps
## are still being worked out (F4); a start-up copy's credit putting its bar up
## (F6); and each why a part refused at the plate says, however it came: from
## the tray, moved, a copy (F2). Headless by the layer's and Main's own calls
## (memory headless-simple-probe-input); "pictures" in a window, for the lead.
##
##   godot --path . --resolution 390x844 --script src/dev/walk5_probe.gd -- --case=pictures
##   godot --headless --path . --script src/dev/walk5_probe.gd -- --headless-ok
##   tools/probe.sh walk5_probe -- --headless-ok
##   PROBE_SIZE=820x1180 tools/probe.sh walk5_probe -- --case=pictures --pictures=DIR
##
## --case= hold, over, early, startcopy, whys (all of them when not said), and
## pictures (a window's only). Exits non-zero when a check fails.
extends "res://src/dev/w4rev_probe.gd"


## The Roof 6 x 8 x 9 Half Pyramid: put on a 2 x 4 it reaches down through
## the plate (w4rev's plate case, -98 LDU).
const ROOF_33215 := "33215"


func _probe_name() -> String:
	return "walk5_probe"


func _run() -> void:
	if not await _start("hold,over,early,startcopy,whys"):
		return
	print("walk5: the floor gate here %s, touch_times here %s" % [str("floor_takes" in _builder),
		str("touch_times" in _main)])
	for one: String in ["hold", "over", "early", "startcopy", "whys", "pictures"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"hold":
				await _case_hold()
			"over":
				await _case_over()
			"early":
				await _case_early5()
			"startcopy":
				await _case_startcopy()
			"whys":
				await _case_whys(false)
			"pictures":
				await _case_pictures()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


# -- helpers ---------------------------------------------------------------------------


func _set_text(text: String, file: String, credited: bool = true) -> String:
	return text.replace("@CREDIT@", CREDIT + "\n" if credited else "").replace("w4r_set.ldr", file) \
		.replace("w4r_other.ldr", file)


## [stale, missing]: parts the bar's steps name that are not in the model, and
## parts of the model in none of them.
func _bar_fit(steps: StepsBar) -> Array:
	var named: Dictionary = {}
	for step: Instructions.Step in steps.steps():
		for id: int in step.brick_ids:
			named[id] = true
	var stale: int = 0
	for id: Variant in named:
		if _world.get_brick(int(id)) == null:
			stale += 1
	var missing: int = 0
	for id: Variant in _records():
		if not named.has(id):
			missing += 1
	return [stale, missing]


## [param path] opened over what is open, as Open, Open recent and a link
## open it: no clear_model first (w4rev's _open clears the model before).
func _open_over(path: String) -> void:
	_main.call("_open", ProjectSettings.globalize_path(path))
	for _n: int in 900:
		await process_frame
		if _store.awaited.is_empty() and _world.brick_count() > 0 and not _store.laying:
			break
	await _frames(30)


## The layer's own drop: [param part] in [param colour] taken from the tray and
## let go where [param at] aims, a window's run as a headless one.
func _drop(part: String, colour: int, at: Vector2) -> int:
	if int(_simple.call("chosen_colour")) != colour:
		_simple.call("_on_swatch", colour)
	_simple.call("_take", part)
	_simple.call("_drop_from_tray", at, at)
	await _frames(3)
	var put: Array = (_simple.get("last_drop") as Dictionary).get("put", [])
	return int(put[0]) if not put.is_empty() else 0


func _why() -> String:
	return str((_simple.get("last_drop") as Dictionary).get("why", ""))


# -- hold (F1, F5) -----------------------------------------------------------------------


func _case_hold() -> void:
	await _from_full_open()
	await _frames(10)
	if _phone == null:
		_check("a phone's shell to hold a part on", false)
		return
	var sheet: Variant = _phone.get("_context")
	var blue: int = _id_where(func(b: BrickWorld.Brick) -> bool: return b.color_code == 1 and b.group.is_empty())
	var at: Vector2 = _camera.unproject_position(_box_of(blue).get_center() + Vector3(0, 12, 0))
	_note2("part %d under the finger: %d; over a panel %s" % [blue, _verbs.brick_at(at),
		str(_main.call("_over_panel_at", at))])
	# The page's times for each finger, as a loaded browser's touchend gives
	# them (Main.touch_held_ms): a stand-in, there being no page headless.
	var times: Dictionary = {}
	_main.set("touch_times", func(index: int) -> int: return int(times.get(index, -1)))
	for row: Array in [[0, {0: 600}, true, "held 600 ms by its own times"],
			[0, {0: 120}, false, "a tap of 120 ms"],
			[0, {0: 120, 1: 900}, false, "a tap of 120 ms after another finger was held 900 ms (F5)"],
			[3, {3: 700, 0: 100}, true, "a finger of index 3 held 700 ms, finger 0's tap kept apart (F5)"],
			[0, {}, false, "no times heard (a desktop, a page before any touch)"]]:
		await _shut(sheet)
		times.clear()
		times.merge(row[1])
		_one_frame_touch(int(row[0]), at)
		await _frames(4)
		var open: bool = (sheet as Object).call("is_open")
		_check("Full on a phone, press and lift in one frame, %s: the part's actions %s (open %s)" % [row[3],
			"open" if row[2] else "stay shut", str(open)], open == bool(row[2]))
	# The frames' own timer, as ever: held past HOLD_MS with frames drawn.
	await _shut(sheet)
	times.clear()
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = at
	_main.call("_unhandled_input", press)
	await create_timer(0.7).timeout
	var by_timer: bool = (sheet as Object).call("is_open")
	var lift := InputEventScreenTouch.new()
	lift.index = 0
	lift.position = at
	_main.call("_input", lift)
	_main.call("_unhandled_input", lift)
	await _frames(4)
	_check("Full on a phone, held with frames drawn: the timer opens the part's actions (%s)" % str(by_timer),
		by_timer)
	await _shut(sheet)
	_main.set("touch_times", Callable())


## A finger's press and lift handed to Main in one frame, as a page drawing a
## frame a second hands them over: no frame between for the hold's timer.
func _one_frame_touch(index: int, at: Vector2) -> void:
	var press := InputEventScreenTouch.new()
	press.index = index
	press.pressed = true
	press.position = at
	var lift := InputEventScreenTouch.new()
	lift.index = index
	lift.position = at
	_main.call("_input", press)
	_main.call("_unhandled_input", press)
	_main.call("_input", lift)
	_main.call("_unhandled_input", lift)


func _shut(sheet: Variant) -> void:
	if (sheet as Object).call("is_open"):
		(sheet as Object).call("close")
	_builder.clear_selection()
	_main.set("_touch_index", -1)
	await _frames(6)


# -- over (F3) ---------------------------------------------------------------------------


func _case_over() -> void:
	var steps: StepsBar = _main.get("_steps")
	var y_path: String = ModelStore.SAVE_DIR + "w5_y.ldr"
	var out := FileAccess.open(y_path, FileAccess.WRITE)
	out.store_string(_set_text(OTHER_SET, "w5_y.ldr"))
	out.close()
	# Full: X's timeline up, Y opened over it as Open and Open recent open.
	await _open_saved(_set_text(SET_MODEL, "w5_x.ldr"), "w5_x.ldr")
	_main.call("_toggle_steps")
	var x_up: bool = await _wait_bar(steps)
	_note2("Full, X's timeline: %s" % _bar_words(steps))
	await _open_over(y_path)
	var fit: Array = _bar_fit(steps)
	_check("Full: Y opened over X's timeline puts X's away (up %s; %d of its parts not Y's)" % [
		str(steps.is_playing_back()), fit[0]], x_up and (not steps.is_playing_back() or fit == [0, 0]))
	_check("...and a part put in Full goes in none of X's steps (%d)" % int(_main.call("_place_step", "")),
		int(_main.call("_place_step", "")) == -1 or steps.is_playing_back())
	# Simple: X's bar up there, then Y opened in Simple.
	await _open_saved(_set_text(SET_MODEL, "w5_x.ldr"), "w5_x.ldr")
	await _to_simple()
	var up: bool = await _wait_bar(steps)
	_note2("Simple, X: %s" % _bar_words(steps))
	_check("Simple: X's bar up (%s)" % _bar_words(steps), up)
	await _open_over(y_path)
	var up_y: bool = await _wait_bar(steps)
	fit = _bar_fit(steps)
	_check("Simple: Y opened over X's bar shows Y's steps (%s; %d not Y's, %d of Y's in none)" % [
		_bar_words(steps), fit[0], fit[1]], up_y and fit == [0, 0] and steps.steps().size() == 2)
	if up_y:
		var at: Instructions.Step = steps.current_step()
		var put: int = await _put("3003", 4, _base_point(0.45, 0.45))
		await _seat_done()
		var brick: BrickWorld.Brick = _world.get_brick(put)
		_check("...a brick put there goes in Y's step showing (%d, shown %d of Y's 2)" % [
			brick.step if brick != null else -9, at.authored_step if at != null else -9],
			brick != null and at != null and brick.step == at.authored_step and brick.step <= 2)
	# A model of one's own over it: the bar put away, back where Full has it.
	var own_path: String = ModelStore.SAVE_DIR + "w5_own.ldr"
	out = FileAccess.open(own_path, FileAccess.WRITE)
	out.store_string(_set_text(SET_MODEL, "w5_own.ldr", false))
	out.close()
	await _open_over(own_path)
	await _frames(20)
	_check("Simple: a model of one's own over Y's bar puts it away (up %s, in Simple's slot %s)" % [
		str(steps.is_playing_back()), str(steps.get_parent() == _simple.get("steps_slot"))],
		not steps.is_playing_back() and steps.get_parent() != _simple.get("steps_slot"))
	# New over a set's bar.
	await _open_over(y_path)
	await _wait_bar(steps)
	(_main.get("_bar") as Object).call("_start_new")
	await _frames(20)
	_check("Simple: New over Y's bar puts it away (up %s)" % str(steps.is_playing_back()),
		not steps.is_playing_back())
	await _to_full()


# -- early (F4) ---------------------------------------------------------------------------


func _case_early5() -> void:
	var steps: StepsBar = _main.get("_steps")
	await _open_saved(_set_text(SET_MODEL, "w5_early.ldr"), "w5_early.ldr")
	_main.call("use_controls", &"simple")
	await _frames(1)
	var starting: bool = steps.is_starting()
	var put: int = await _put("3003", 14, _base_point(0.45, 0.45))
	await _seat_done()
	var up: bool = await _wait_bar(steps, 600)
	var fit: Array = _bar_fit(steps)
	_note2("into Simple: working out %s; put %d; the bar then %s" % [str(starting), put, _bar_words(steps)])
	_check("a brick put while a set's steps were worked out (%d)" % put, put != 0)
	_check("...the bar comes up after it, for the model with that brick (up %s; %d not in it, %d in none)" % [
		str(up), fit[0], fit[1]], up and fit == [0, 0])
	if steps.is_playing_back():
		steps.stop()
		await _frames(4)
	await _to_full()


# -- startcopy (F6) -----------------------------------------------------------------------


func _case_startcopy() -> void:
	var steps: StepsBar = _main.get("_steps")
	# A set's version's text, its credit not in it: /app?copy= opens it, then
	# credits it from the link's page (Main._credit_copy), with no ModelBar.opened.
	await _open_saved(_set_text(SET_MODEL, "w5_copy.ldr", false), "w5_copy.ldr")
	await _to_simple()
	await _frames(20)
	var before: bool = steps.is_playing_back()
	_main.set("_copying", "w5copy00001")
	_main.call("_credit_copy", {"author": "Some Builder", "licence": "CC-BY-4.0", "version": 1})
	var up: bool = await _wait_bar(steps)
	_check("a start-up copy's bar: down before its credit (%s), up once it is credited (%s)" % [str(before),
		_bar_words(steps)], not before and up)
	if steps.is_playing_back():
		steps.stop()
		await _frames(4)
	_main.set("_copying", "")
	await _to_full()


# -- whys (F2) ---------------------------------------------------------------------------


## Each way a part comes refused at the plate, and the why it says; with
## [param shots], a picture of each.
func _case_whys(shots: bool) -> void:
	await _to_simple()
	await _fresh()
	_check("Simple keeps parts out of the plate (floor_takes %s)" % str(_builder.get("floor_takes")),
		_builder.get("floor_takes") == false)
	# The part that really reaches the plate: the Roof 6 x 8 x 9 half pyramid
	# (33215) put on a 2 x 4 goes 98 LDU down through it (w4rev's plate case).
	# The 1 x 2 down bracket walk5 first aimed stands on its flange, lowest 0,
	# and nothing it did reached the gate (w5rev F2). The roof stands on the
	# plate beside the 2 x 4 first, then goes onto the 2 x 4 each way.
	var base: int = await _drop("3001", 4, _base_point(-0.4, -0.4))
	await _seat_done()
	var roof: int = 0
	for spot: Vector2 in [Vector2(0.45, 0.45), Vector2(0.5, -0.3), Vector2(-0.3, 0.5), Vector2(0.3, 0.3)]:
		roof = await _drop(ROOF_33215, 1, _base_point(spot.x, spot.y))
		await _seat_done()
		if roof != 0:
			break
		_simple.call("_put_hand_away")
	_check("a 2 x 4 (%d) and the roof standing on the plate beside it (%d, lowest %.2f)" % [base, roof,
		_lowest(roof) if roof != 0 else INF], base != 0 and roof != 0 and _lowest(roof) > -1.0)
	if base == 0 or roof == 0:
		return
	var into: String = str(_simple.call("atr", "It would go into the plate there"))
	var count: int = _world.brick_count()
	# From the tray, onto the 2 x 4.
	var direct: int = await _drop(ROOF_33215, 2, _top_point(base))
	await _frames(4)
	var said: String = _said()
	_check("the roof from the tray onto the 2 x 4: refused, \"%s\" (why %s, put %d)" % [said, _why(), direct],
		direct == 0 and _why() == "into the plate" and said == into)
	if shots:
		await _shot("why_tray_into_plate")
	_simple.call("_put_hand_away")
	await _frames(2)
	# Moved by a finger off the plate onto the 2 x 4.
	var was: Transform3D = _world.get_brick(roof).transform
	var from: Vector2 = _point_on(roof)
	var to: Vector2 = _top_point(base)
	_simple.call("_press", from, 0)
	for n: int in range(1, 11):
		_simple.call("_drag", from.lerp(to, n / 10.0))
		await _frames(1)
	_simple.call("_release", to)
	await _frames(4)
	await _seat_done()
	said = _said()
	_check("the roof moved onto the 2 x 4: put back where it was, \"%s\" (why %s, lowest %.2f)" % [said, _why(),
		_lowest(roof)], _world.get_brick(roof).transform.is_equal_approx(was) and _why() == "into the plate"
		and said == into)
	if shots:
		await _shot("why_moved_into_plate")
	# A copy of it in hand, tapped onto the 2 x 4: refused. walk5 kept it in
	# hand; walk6's one outcome (Builder.refuse) does not put it, the hand
	# empty (w5rev F3: a copy kept had no way out on a phone).
	_simple.call("_pick", [roof])
	await _frames(2)
	_verbs.duplicate_selection(false)
	await _frames(4)
	var carrying: bool = _builder.is_carrying()
	_check("a copy of the roof in hand", carrying)
	if carrying:
		await _layer_tap(_top_point(base))
		await _frames(4)
	said = _said()
	var kept: bool = not ("refusal" in _builder)
	_check("a copy tapped onto the 2 x 4: refused, %s, \"%s\" (why %s, in hand %s, parts %d -> %d)"
		% ["kept in hand" if kept else "not put and the hand empty", said, _why(), str(_builder.is_carrying()),
		count, _world.brick_count()], carrying and _builder.is_carrying() == kept
		and _world.brick_count() == count and _why() == "into the plate" and said == into)
	if shots:
		await _shot("why_copy_into_plate")
	if _builder.is_carrying():
		_verbs.put_away()
		await _frames(2)
	# Let go over nothing to stand on.
	var sky: int = await _drop("3001", 1, Vector2(root.get_visible_rect().size.x * 0.5, 4.0))
	said = _said()
	_note2("let go at the top of the screen: put %d, why %s, \"%s\"" % [sky, _why(), said])
	if shots and sky == 0:
		await _shot("why_off_plate")
	_simple.call("_put_hand_away")
	await _frames(2)
	# Full takes it, and says how far below it goes, as ever.
	await _to_full()
	_check("Full puts parts where it is aimed (floor_takes %s)" % str(_builder.get("floor_takes")),
		_builder.get("floor_takes") == true)


# -- pictures (a window's) ------------------------------------------------------------------


func _case_pictures() -> void:
	if DisplayServer.get_name() == "headless":
		print("  pictures: a window's only")
		return
	var steps: StepsBar = _main.get("_steps")
	var y_path: String = ModelStore.SAVE_DIR + "w5_y.ldr"
	var out := FileAccess.open(y_path, FileAccess.WRITE)
	out.store_string(_set_text(OTHER_SET, "w5_y.ldr"))
	out.close()
	await _open_saved(_set_text(SET_MODEL, "w5_x.ldr"), "w5_x.ldr")
	await _to_simple()
	await _wait_bar(steps)
	await _frames(20)
	await _shot("bar_first_set")
	await _open_over(y_path)
	var up: bool = await _wait_bar(steps)
	await _frames(20)
	var fit: Array = _bar_fit(steps)
	_check("pictures: the second set's own bar (%s; %d not its, %d in none)" % [_bar_words(steps), fit[0], fit[1]],
		up and fit == [0, 0])
	await _shot("bar_after_second_set")
	if steps.is_playing_back():
		steps.stop()
		await _frames(4)
	await _to_full()
	await _case_whys(true)
