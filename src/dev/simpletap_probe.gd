## simpletap: in Simple nothing moves from under a finger on its way, and a
## press goes to the control the person saw under it (sharetap, 2026-12-03). A
## set's step bar, worked out seconds after Simple opens on a loaded phone,
## came in over Save and Share and put them 160 points lower; a tap on Share
## as it went landed on the bar and opened nothing (8 of 20 at 390 in
## WebKit). The row of Fit, Save and Share now stands over the bar, and
## SimpleLayer.routed_press gives a press where a control stood until a
## moment before to that control, for whatever moves one.
##
##   godot --headless --path . --script src/dev/simpletap_probe.gd
##   godot --headless --path . --script src/dev/simpletap_probe.gd -- --desktop
##
## Headless, the window's input never reaches the layer, so each press is
## given to SimpleLayer.routed_press as _input gives it, a touch and the click
## Godot raises from it. Each button's own work is set aside for a count of
## its presses.
##   bar       a bar of 160 points put where a set's step bar goes, as one
##             comes, moves none of the layer's nine buttons, and stands under
##             the row of Fit, Save and Share
##   moved     the tray 160 points taller (as its rows wrap) puts the round
##             buttons shown (Undo and Redo with nothing chosen: Turn, Copy,
##             Delete and the bin show with a part) higher: the moves the
##             rule is for
##   twins     a finger down before their new place was drawn, on Undo's old
##             place: its touch and the click Godot raises from it are one
##             press of Undo at the lift
##   redo      the same on Redo's old place: Redo's
##   panel     a panel drawn over Undo's old place: the press is the panel's
##   seen300   on Redo's old place, the finger down 300 ms after the new
##             place was drawn: Redo's (a finger already on its way)
##   seen800   800 ms after: left to land where it does (the person saw it go)
##   carried   a brick carried out of the tray by one finger, a second on
##             Redo's old place: the brick goes back to the tray (a second
##             finger always puts it back) and Redo is pressed, through the
##             layer's own _input
##   dragged   down on Undo's old place and lifted 200 points aside: nothing
##   mouse     the tray back as it was: a mouse's click on the place Undo just
##             left is Undo's
##   elsewhere a press where no control was, and one on Undo where it is:
##             each goes where it lands
##   field     a notice under the row; Describe it's field opened goes under
##             the row and the notice under the field, the row unmoved; a tap
##             on the field where the notice stood a moment before is the
##             field's; shut, the notice goes back (sharetap2)
##   came      a bar comes in where a notice stood and moves it down: a finger
##             down on the notice's old place before the bar was drawn there
##             is the notice's; down after, the bar's, which the person saw
##             (uprightfit2). The notice comes into a slot the field case left
##             as tall as one, so nothing resizes: its place is noted all the
##             same (ipadtap)
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

const NAMES: Array[String] = ["undo", "redo", "turn", "copy", "delete", "bin", "fit", "save", "share"]
const ROUND: Array[String] = ["undo", "redo", "turn", "copy", "delete", "bin"]

var _failures: int = 0
var _main: Node
var _simple: SimpleLayer
var _counts: Dictionary = {}


func _initialize() -> void:
	_run()


func _run() -> void:
	var desktop: bool = OS.get_cmdline_user_args().has("--desktop")
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	Phone._on = 0 if desktop else 1
	Phone._wide = false
	ShellPrefs.put("controls", "simple")
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await _frames(20)
	_simple = _main.get("_simple")
	print("simpletap: %s, the room %s" % ["desktop" if desktop else "phone", str(root.get_visible_rect().size)])
	if not _check(_simple != null and _simple.is_visible_in_tree(), "Simple's layer is up"):
		_finish()
		return
	for name: String in NAMES:
		var button: BaseButton = _simple.button(name)
		for link: Dictionary in button.pressed.get_connections():
			button.pressed.disconnect(link["callable"])
		button.pressed.connect(_count.bind(name))

	# -- bar: a set's step bar comes and moves nothing -------------------------------
	var stood: Dictionary = _rects(NAMES)
	var bar := Button.new()
	bar.name = "SimpletapBar"
	bar.text = "step bar"
	bar.custom_minimum_size = Vector2(0.0, _simple.p(160.0))
	_simple.steps_slot.add_child(bar)
	await _frames(6)
	var bar_rect: Rect2 = bar.get_global_rect()
	_check(bar_rect.size.y >= _simple.p(150.0) and _moved_of(stood).is_empty(),
		"a step bar of 160 points comes in and none of the nine moves (%s)" % _said(_moved_of(stood)))
	var row_foot: float = 0.0
	for name: String in ["fit", "save", "share"]:
		row_foot = maxf(row_foot, _simple.button(name).get_global_rect().end.y)
	_check(bar_rect.position.y >= row_foot - 0.5,
		"...and stands under the row of Fit, Save and Share (its top %d, the row's foot %d)"
		% [bar_rect.position.y, row_foot])
	_simple.steps_slot.remove_child(bar)
	bar.free()
	await _frames(6)
	_check(_moved_of(stood).is_empty(), "...and going moves none of them (%s)" % _said(_moved_of(stood)))
	_counts.clear()

	# A touch screen's top bar holds Undo, Redo, Save, Share and Fit since
	# uxfixA (uxaudit3, item 9): nothing of them moves with the tray, so the
	# cases of a round button moved from under a finger (moved to mouse) have
	# none of theirs to move here; the rule stands for Turn, Copy, Delete and
	# the bin, and --desktop by hand.
	if _simple._bar_owns():
		print("  (the top bar holds Undo, Redo, Save, Share and Fit: no round button of theirs moves with the tray)")
		var bar_names: Array[String] = ["undo", "redo", "save", "share", "fit"]
		var bar_stood: Dictionary = _rects(bar_names)
		await _tray_by(160.0)
		_check(_moved_of(bar_stood).is_empty(), "the tray 160 points taller moves none of the bar's (%s)"
			% _said(_moved_of(bar_stood)))
		await _tray_by(-160.0)
		await _field_case()
		await _came_case()
		_finish()
		return

	# -- moved: the tray taller puts the round buttons higher -------------------------
	# Only the shown ones are noted: Turn, Copy, Delete and the bin show with a
	# part chosen or carried.
	var low: Array[String] = []
	for name: String in ROUND:
		if _simple.button(name).is_visible_in_tree():
			low.append(name)
	var before: Dictionary = _rects(low)
	await _tray_by(160.0)
	var higher: bool = low.has("undo") and low.has("redo")
	for name: String in low:
		higher = higher and _simple.button(name).get_global_rect().position.y < (before[name] as Rect2).position.y - 50.0 \
			and not _simple.button(name).get_global_rect().has_point((before[name] as Rect2).get_center())
	_check(higher, "the tray 160 points taller puts the round buttons shown (%s) higher (Undo %s -> %s)"
		% [", ".join(low), str((before["undo"] as Rect2).position), str(_simple.button("undo").get_global_rect().position)])
	var shown: int = await _shown("undo")
	_check(shown >= 0, "the move's new place drawn is noted (%d ms ago)" % (Time.get_ticks_msec() - shown))

	# -- twins ------------------------------------------------------------------
	var at: Vector2 = (before["undo"] as Rect2).get_center()
	_down_at(shown - 100)
	var taken: Array[bool] = _tap(7, at)
	_check(taken == [true, true, true, true] and _counted() == {"undo": 1},
		"a finger down before Undo's new place was drawn, on its old place: Undo pressed once (taken %s, pressed %s)"
		% [str(taken), str(_counted())])
	_counts.clear()

	# -- redo: the same rule for every button of the layer ---------------------------
	var redo_taken: Array[bool] = _tap(10, (before["redo"] as Rect2).get_center())
	_check(redo_taken == [true, true, true, true] and _counted() == {"redo": 1},
		"on Redo's old place, down before its new place was drawn: Redo pressed (%s, %s)"
		% [str(redo_taken), str(_counted())])
	_counts.clear()

	# -- panel: something of the window's own drawn over the place has the press -----
	var panel := PanelContainer.new()
	panel.position = (before["undo"] as Rect2).position - Vector2(20.0, 20.0)
	panel.size = (before["undo"] as Rect2).size + Vector2(40.0, 40.0)
	# Beside the layer, after it: drawn over it, on its canvas.
	_simple.get_parent().add_child(panel)
	await _frames(2)
	_enable()
	var under_panel: bool = _simple.routed_press(_touch(14, at, true))
	_simple.routed_press(_touch(14, at, false))
	panel.free()
	_check(not under_panel and _counted().is_empty(),
		"a panel drawn over Undo's old place has the press there, as it lands (taken %s, %s)"
		% [str(under_panel), str(_counted())])
	_counts.clear()

	# -- elsewhere: the press after a routed one goes where it lands ---------------
	var open_middle: Vector2 = Vector2(root.get_visible_rect().size.x * 0.5, root.get_visible_rect().size.y * 0.45)
	var middle_free: bool = true
	for name: String in NAMES:
		middle_free = middle_free and not _simple.button(name).get_global_rect().grow(8.0).has_point(open_middle)
	for name: String in low:
		middle_free = middle_free and not (before[name] as Rect2).grow(8.0).has_point(open_middle)
	_check(middle_free and not _simple.routed_press(_touch(8, open_middle, true))
		and not _simple.routed_press(_touch(8, open_middle, false)),
		"the next press, on the model where no control was, goes where it lands")
	var undo_now: Vector2 = _simple.button("undo").get_global_rect().get_center()
	_check(not _simple.routed_press(_touch(9, undo_now, true)) and not _simple.routed_press(_touch(9, undo_now, false)),
		"a press on Undo where it is now is the button's own")
	_counts.clear()

	# -- seen300 / seen800 -----------------------------------------------------------
	while Time.get_ticks_msec() < shown + 1000:
		await process_frame
	var redo_old: Vector2 = (before["redo"] as Rect2).get_center()
	_down_at(shown + 300)
	var seen_taken: Array[bool] = _tap(11, redo_old)
	_check(seen_taken == [true, true, true, true] and _counted() == {"redo": 1},
		"a finger down 300 ms after Redo's new place was drawn, on its old place: Redo's (%s, %s)"
		% [str(seen_taken), str(_counted())])
	_counts.clear()
	_down_at(shown + 800)
	var late_taken: Array[bool] = _tap(12, redo_old)
	_check(late_taken == [false, false, false, false] and _counted().is_empty(),
		"800 ms after: left to land where it does (%s, %s)" % [str(late_taken), str(_counted())])
	_counts.clear()

	# -- carried ----------------------------------------------------------------
	_down_at(shown - 100)
	_enable()
	var cancelled: int = int(_simple.counts["cancelled"])
	_simple.set("_tray_dragging", true)
	_simple.set("_tray_part", "3001")
	_simple._input(_touch(15, open_middle, true))
	_simple._input(_touch(16, redo_old, true))
	_simple._input(_touch(16, redo_old, false))
	_simple._input(_touch(15, open_middle, false))
	var put_back: bool = not bool(_simple.get("_tray_dragging")) and int(_simple.counts["cancelled"]) == cancelled + 1
	_check(put_back and _counted() == {"redo": 1},
		"a second finger on Redo's old place while a brick is carried from the tray: the brick back (%s), Redo pressed (%s)"
		% [str(put_back), str(_counted())])
	_counts.clear()

	# -- dragged ----------------------------------------------------------------
	_down_at(shown - 100)
	_enable()
	var off: Vector2 = at + Vector2(_simple.p(200.0), 0.0)
	var dragged: Array[bool] = [
		_simple.routed_press(_touch(13, at, true)),
		_simple.routed_press(_touch(13, off, false))]
	_check(dragged == [true, true] and _counted().is_empty(),
		"down on Undo's old place and lifted 200 points aside: nothing pressed (%s)" % str(_counted()))
	_counts.clear()

	# -- mouse ------------------------------------------------------------------
	_main.set("touch_down", Callable())
	var raised: Rect2 = _simple.button("undo").get_global_rect()
	await _tray_by(-160.0)
	var mouse_at: Vector2 = raised.get_center()
	_check(not _simple.button("undo").get_global_rect().has_point(mouse_at),
		"the tray back as it was, Undo went back down from under %s" % str(mouse_at))
	_enable()
	var clicked: Array[bool] = [
		_simple.routed_press(_click(mouse_at, true, 0)),
		_simple.routed_press(_click(mouse_at, false, 0))]
	_check(clicked == [true, true] and _counted() == {"undo": 1},
		"a mouse's click on Undo's place a moment before: Undo's (%s, %s)" % [str(clicked), str(_counted())])
	_counts.clear()
	await _field_case()
	await _came_case()
	_finish()


## came: a control come into view where another stood a moment before. A
## bar put in over a notice moves the notice down under it; a finger down on
## the notice's old place before the bar's place there was drawn is the
## notice's (sharetap's rule), one down after it was drawn is the bar's, the
## control the person saw there (uprightfit2: Got it drawn where Fit had just
## stood took the tap away to Fit).
func _came_case() -> void:
	_main.set("touch_down", Callable())
	var notice := Button.new()
	notice.name = "SimpletapCameNotice"
	notice.text = "a notice"
	notice.custom_minimum_size = Vector2(0.0, _simple.p(44.0))
	notice.pressed.connect(_count.bind("notice"))
	_simple.notices_slot.add_child(notice)
	await _frames(6)
	var stood: Rect2 = notice.get_global_rect()
	# Its place noted as drawn before the bar comes, whatever the slot's size
	# was: the field case left the slot as tall as one notice, so this one
	# coming into it resized nothing and was never laid out (ipadtap).
	var placed: Dictionary = _simple.get("_placed")
	_check(placed.has(notice.get_instance_id())
		and (placed[notice.get_instance_id()] as Rect2).is_equal_approx(stood),
		"came: a notice come into the slot is noted where it is drawn (%s; the slot %s tall, %s least)"
		% [str(placed.get(notice.get_instance_id(), "not noted")), _simple.notices_slot.size.y,
			_simple.notices_slot.get_combined_minimum_size().y])
	var bar := Button.new()
	bar.name = "SimpletapCameBar"
	bar.text = "a bar"
	bar.custom_minimum_size = Vector2(0.0, _simple.p(160.0))
	bar.pressed.connect(_count.bind("bar"))
	_simple.steps_slot.add_child(bar)
	var shown: int = -1
	for _n: int in 30:
		await process_frame
		var moved: Dictionary = _simple.get("_moved")
		if moved.has(bar.get_instance_id()) and int(moved[bar.get_instance_id()]["shown"]) >= 0:
			shown = int(moved[bar.get_instance_id()]["shown"])
			break
	# A point of the notice's old place, under the bar now, where nothing not
	# of the layer is drawn over it (a panel there has the press as it lands,
	# whatever moved: that rule is the "panel" case's). On f0ba02628 the
	# place's middle gave the press to neither (cause unnamed); the others
	# over each point tried are printed.
	var at: Vector2 = stood.get_center()
	var over: Array[String] = []
	for share: float in [0.5, 0.3, 0.7, 0.15, 0.85]:
		var point := Vector2(stood.position.x + stood.size.x * share, stood.get_center().y)
		if not bar.get_global_rect().has_point(point):
			continue
		var others: Array[String] = _over_layer(point)
		if others.is_empty():
			at = point
			break
		over.append("%d,%d: %s" % [roundi(point.x), roundi(point.y), ", ".join(others)])
	if not over.is_empty():
		print("  (came: drawn over the layer at %s)" % "; ".join(over))
	_check(shown >= 0 and bar.get_global_rect().has_point(at) and not notice.get_global_rect().has_point(at),
		"came: a bar comes in where a notice stood, the notice under it (the bar %s, the notice %s -> %s)"
		% [str(bar.get_global_rect()), str(stood), str(notice.get_global_rect())])
	var noted: Dictionary = _simple.get("_moved")
	var said: Array[String] = []
	for control: Control in [notice, bar]:
		if noted.has(control.get_instance_id()):
			var move: Dictionary = noted[control.get_instance_id()]
			said.append("%s from %s, drawn at %d" % [control.name, str(move["from"]), int(move["shown"])])
	_down_at(shown - 100)
	var before: Array[bool] = _tap(18, at)
	_check(before == [true, true, true, true] and _counted() == {"notice": 1},
		"...a finger down before the bar was drawn there: the notice's (taken %s, pressed %s; noted %s)"
		% [str(before), str(_counted()), ", ".join(said)])
	_counts.clear()
	_down_at(shown + 100)
	var after: Array[bool] = _tap(19, at)
	_check(after == [false, false, false, false] and _counted().is_empty(),
		"...down 100 ms after the bar was drawn there: the bar's, where it lands (taken %s, pressed %s)"
		% [str(after), str(_counted())])
	_counts.clear()
	_main.set("touch_down", Callable())
	_simple.steps_slot.remove_child(bar)
	bar.free()
	_simple.notices_slot.remove_child(notice)
	notice.free()
	await _frames(4)


## field: Describe it's field (the Simple start screen) and a notice. The
## notice stands under the row; the field opened goes under the row too and
## the notice under the field, the row unmoved; a tap on the field's words
## where the notice stood a moment before is the field's (the layer's own
## controls are never "drawn over" it); shut, the notice goes back.
func _field_case() -> void:
	_main.set("touch_down", Callable())
	var notice := Button.new()
	notice.name = "SimpletapNotice"
	notice.text = "a notice"
	notice.custom_minimum_size = Vector2(0.0, _simple.p(44.0))
	notice.pressed.connect(_count.bind("notice"))
	_simple.notices_slot.add_child(notice)
	await _frames(6)
	var row_names: Array[String] = ["fit", "save", "share"]
	var row: Dictionary = _rects(row_names)
	var row_foot: float = 0.0
	for name: String in row.keys():
		row_foot = maxf(row_foot, (row[name] as Rect2).end.y)
	var stood: Rect2 = notice.get_global_rect()
	_check(stood.position.y >= row_foot - 0.5,
		"field: a notice stands under the row of Fit, Save and Share (its top %d, the row's foot %d)"
		% [stood.position.y, row_foot])
	_simple.open_describe()
	await _frames(4)
	var field: Control = _simple.get("_ask")
	var field_rect: Rect2 = field.get_global_rect() if field != null else Rect2()
	var now: Rect2 = notice.get_global_rect()
	_check(field != null and field.is_visible_in_tree() and field_rect.position.y >= row_foot - 0.5
		and now.position.y >= field_rect.end.y - 0.5 and _moved_of(row).is_empty(),
		"...Describe it opened: its field under the row (%s), the notice under the field (%s), the row unmoved (%s)"
		% [str(field_rect), str(now), _said(_moved_of(row))])
	var at: Vector2 = stood.get_center()
	_down_at(Time.get_ticks_msec() - 50)
	var taken: Array[bool] = _tap(17, at)
	_check(field_rect.has_point(at) and taken == [false, false, false, false] and _counted().is_empty(),
		"...a tap on the field where the notice stood a moment before is the field's (taken %s, pressed %s)"
		% [str(taken), str(_counted())])
	_counts.clear()
	_main.set("touch_down", Callable())
	_simple.close_describe()
	await _frames(4)
	_check(not field.is_visible_in_tree() and notice.get_global_rect().is_equal_approx(stood),
		"...shut, the notice back under the row (%s)" % str(notice.get_global_rect()))
	_simple.notices_slot.remove_child(notice)
	notice.free()
	await _frames(4)


## What not of Simple's layer is drawn over it at [param at] and takes a
## pointer there (as SimpleLayer._drawn_over reads it), by name.
func _over_layer(at: Vector2) -> Array[String]:
	var named: Array[String] = []
	if not bool(_simple.call("_drawn_over", at)):
		return named
	var hud: Node = _simple.get_parent()
	for index: int in range(_simple.get_index() + 1, hud.get_child_count()):
		var other := hud.get_child(index) as Control
		if other != null and other.is_visible_in_tree() and other.mouse_filter != Control.MOUSE_FILTER_IGNORE \
				and other.get_global_rect().has_point(at):
			named.append(str(other.name))
	if named.is_empty():
		named.append("something on a higher layer")
	return named


func _count(name: String) -> void:
	_counts[name] = int(_counts.get(name, 0)) + 1


func _counted() -> Dictionary:
	return _counts.duplicate()


func _rects(names: Array[String]) -> Dictionary:
	var rects: Dictionary = {}
	for name: String in names:
		rects[name] = _simple.button(name).get_global_rect()
	return rects


func _moved_of(stood: Dictionary) -> Array[String]:
	var moved: Array[String] = []
	for name: String in stood.keys():
		var now: Rect2 = _simple.button(name).get_global_rect()
		if not now.is_equal_approx(stood[name]):
			moved.append("%s %s -> %s" % [name, str((stood[name] as Rect2).position), str(now.position)])
	return moved


func _said(moved: Array[String]) -> String:
	return "none moved" if moved.is_empty() else "; ".join(moved)


## The tray [param points] taller (or shorter), as its rows wrapping make it,
## and the layer laid out again.
func _tray_by(points: float) -> void:
	var tall: float = float(_simple.get("_tray_tall")) + points
	_simple.set("_tray_tall", tall)
	(_simple.get("_foot") as Control).offset_top = -_simple.p(tall)
	_simple.call("_lay_out")
	await _frames(2)


## Every button pressable whatever the model allows (SimpleLayer._process
## sets Undo, Redo, Save and Share each frame): their presses are counted,
## not run.
func _enable() -> void:
	for name: String in NAMES:
		_simple.button(name).disabled = false


## When the move of [param name] was first drawn (ticks), waited for.
func _shown(name: String) -> int:
	var id: int = _simple.button(name).get_instance_id()
	for _n: int in 30:
		var moved: Dictionary = _simple.get("_moved")
		if moved.has(id) and int(moved[id]["shown"]) >= 0:
			return int(moved[id]["shown"])
		await process_frame
	return -1


## Every finger as come down at [param ticks], by the page's clock as Main
## reads it in a browser (Main.touch_down_ago_ms).
func _down_at(ticks: int) -> void:
	_main.set("touch_down", func(_index: int) -> int: return maxi(0, Time.get_ticks_msec() - ticks))


func _touch(index: int, at: Vector2, down: bool) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	return event


func _click(at: Vector2, down: bool, device: int) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.device = device
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.position = at
	event.global_position = at
	event.pressed = down
	return event


## A finger's tap as a browser gives it, the touch and the click Godot
## raises from it, each down and up, through the layer's own routing (headless,
## the window's input never reaches the layer): what each was taken as.
func _tap(index: int, at: Vector2) -> Array[bool]:
	_enable()
	return [
		_simple.routed_press(_touch(index, at, true)),
		_simple.routed_press(_click(at, true, InputEvent.DEVICE_ID_EMULATION)),
		_simple.routed_press(_touch(index, at, false)),
		_simple.routed_press(_click(at, false, InputEvent.DEVICE_ID_EMULATION))]


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _check(ok: bool, what: String) -> bool:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	print("")
	print("%d FAILED" % _failures if _failures else "simpletap: every check passed")
	quit(1 if _failures else 0)
