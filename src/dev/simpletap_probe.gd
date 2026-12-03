## simpletap: in Simple a press goes to the control the person saw under the
## finger (sharetap, 2026-12-03). A set's step bar, worked out seconds after
## Simple opens on a loaded phone, came in over Save and Share and put them
## lower; a tap on Share as it went landed on the bar and opened nothing (3
## runs of 14 at 390 in WebKit, rel-m372). SimpleLayer.routed_press gives a
## press where a control stood until a moment before to that control.
##
##   godot --headless --path . --script src/dev/simpletap_probe.gd
##   godot --headless --path . --script src/dev/simpletap_probe.gd -- --desktop
##
## A bar of 160 points is put where the step bar goes, over Fit, Save and
## Share, as a set's comes; it is a button itself, as the step bar's chips
## are. Each button's own work is set aside for a count of its presses.
## Headless, the window's input never reaches the layer, so each press is
## given to SimpleLayer.routed_press as _input gives it, a touch and the click
## Godot raises from it.
##   moved     the bar came in over the three and they went lower
##   twins     a finger down before their new place was drawn, on Share's old
##             place: its touch and the click Godot raises from it are one
##             press of Share at the lift, none of the bar
##   save      the same on Save's old place: Save's
##   panel     a panel drawn over Share's old place: the press is the panel's
##   seen300   on Fit's old place, the finger down 300 ms after the new place
##             was drawn: Fit's (a person's finger was already on its way)
##   seen800   800 ms after: left to land where it does, on the bar (the
##             person saw it go)
##   dragged   down on Share's old place and lifted 200 points off: nothing
##   mouse     a mouse's click on a place just left (the bar taken away):
##             that control's
##   elsewhere a press where no control was, and one on Share where it is:
##             each goes where it lands
## One PASS or FAIL line per check; it exits 1 on any FAIL.
extends SceneTree

var _failures: int = 0
var _main: Node
var _simple: SimpleLayer
var _counts: Dictionary = {}
var _bar: Button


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
	var names: Array[String] = ["fit", "save", "share"]
	for name: String in names:
		var button: BaseButton = _simple.button(name)
		for link: Dictionary in button.pressed.get_connections():
			button.pressed.disconnect(link["callable"])
		button.pressed.connect(_count.bind(name))
	_bar = Button.new()
	_bar.name = "SimpletapBar"
	_bar.text = "step bar"
	_bar.custom_minimum_size = Vector2(0.0, _simple.p(160.0))
	_bar.pressed.connect(_count.bind("bar"))

	# -- moved ------------------------------------------------------------------
	var before: Dictionary = {}
	for name: String in names:
		before[name] = _simple.button(name).get_global_rect()
	var at: Vector2 = (before["share"] as Rect2).get_center()
	_simple.steps_slot.add_child(_bar)
	for _n: int in 30:
		await process_frame
		if not _simple.button("share").get_global_rect().is_equal_approx(before["share"]):
			break
	_enable(names)
	var lower: bool = true
	for name: String in names:
		var now_at: Rect2 = _simple.button(name).get_global_rect()
		lower = lower and now_at.position.y > (before[name] as Rect2).position.y + 50.0 \
			and _bar.get_global_rect().has_point((before[name] as Rect2).get_center())
	_check(lower, "the bar came in over Fit, Save and Share and they went lower (Share %s -> %s)"
		% [str((before["share"] as Rect2).position), str(_simple.button("share").position)])
	var shown: int = await _shown("share")
	_check(shown >= 0, "the move's new place drawn is noted (%d ms ago)" % (Time.get_ticks_msec() - shown))

	# -- twins ------------------------------------------------------------------
	_down_at(shown - 100)
	_enable(names)
	var taken: Array[bool] = [
		_simple.routed_press(_touch(7, at, true)),
		_simple.routed_press(_click(at, true, InputEvent.DEVICE_ID_EMULATION)),
		_simple.routed_press(_touch(7, at, false)),
		_simple.routed_press(_click(at, false, InputEvent.DEVICE_ID_EMULATION))]
	_check(taken == [true, true, true, true] and _counted() == {"share": 1},
		"a finger down before Share's new place was drawn, on its old place: Share pressed once (taken %s, pressed %s)"
		% [str(taken), str(_counted())])
	_counts.clear()

	# -- panel: something of the window's own drawn over the place has the press -----
	var panel := PanelContainer.new()
	panel.position = (before["share"] as Rect2).position - Vector2(20.0, 20.0)
	panel.size = (before["share"] as Rect2).size + Vector2(40.0, 40.0)
	# Beside the layer, after it: drawn over it, on its canvas.
	_simple.get_parent().add_child(panel)
	await _frames(2)
	_enable(names)
	var under_panel: bool = _simple.routed_press(_touch(14, at, true))
	_simple.routed_press(_touch(14, at, false))
	panel.free()
	_check(not under_panel and _counted().is_empty(),
		"a panel drawn over Share's old place has the press there, as it lands (%s)" % str(_counted()))
	_counts.clear()

	# -- elsewhere: the press after a routed one goes where it lands ---------------
	var open_middle: Vector2 = Vector2(root.get_visible_rect().size.x * 0.5, root.get_visible_rect().size.y * 0.55)
	var middle_free: bool = true
	for name: String in names:
		middle_free = middle_free and not (before[name] as Rect2).grow(8.0).has_point(open_middle)
	_check(middle_free and not _simple.routed_press(_touch(8, open_middle, true))
		and not _simple.routed_press(_touch(8, open_middle, false)),
		"the next press, on the model where no control was, goes where it lands")
	var share_now: Vector2 = _simple.button("share").get_global_rect().get_center()
	_check(not _simple.routed_press(_touch(9, share_now, true)) and not _simple.routed_press(_touch(9, share_now, false)),
		"a press on Share where it is now is the button's own")
	_counts.clear()

	# -- save: the same rule for every button of the layer -------------------------
	_down_at(shown - 100)
	var save_old: Vector2 = (before["save"] as Rect2).get_center()
	var save_taken: Array[bool] = _tap(10, save_old)
	_check(save_taken == [true, true, true, true] and _counted() == {"save": 1},
		"on Save's old place, down before its new place was drawn: Save pressed, not the bar (%s, %s)"
		% [str(save_taken), str(_counted())])
	_counts.clear()

	# -- seen300 / seen800 -----------------------------------------------------------
	while Time.get_ticks_msec() < shown + 1000:
		await process_frame
	var fit_old: Vector2 = (before["fit"] as Rect2).get_center()
	_down_at(shown + 300)
	var fit_taken: Array[bool] = _tap(11, fit_old)
	_check(fit_taken == [true, true, true, true] and _counted() == {"fit": 1},
		"a finger down 300 ms after Fit's new place was drawn, on its old place: Fit's (%s, %s)"
		% [str(fit_taken), str(_counted())])
	_counts.clear()
	_down_at(shown + 800)
	var late_taken: Array[bool] = _tap(12, fit_old)
	_check(late_taken == [false, false, false, false] and _counted().is_empty(),
		"800 ms after: left to land where it does, on the bar (%s, %s)" % [str(late_taken), str(_counted())])
	_counts.clear()

	# -- dragged ----------------------------------------------------------------
	_down_at(shown - 100)
	var off: Vector2 = at + Vector2(0.0, _simple.p(200.0))
	var dragged: Array[bool] = [
		_simple.routed_press(_touch(13, at, true)),
		_simple.routed_press(_touch(13, off, false))]
	_check(dragged == [true, true] and _counted().is_empty(),
		"down on Share's old place and lifted 200 points off: nothing pressed (%s)" % str(_counted()))
	_counts.clear()

	# -- mouse ------------------------------------------------------------------
	_main.set("touch_down", Callable())
	var lowered: Rect2 = _simple.button("share").get_global_rect()
	_simple.steps_slot.remove_child(_bar)
	for _n: int in 30:
		await process_frame
		if not _simple.button("share").get_global_rect().is_equal_approx(lowered):
			break
	var mouse_at: Vector2 = lowered.get_center()
	_check(not _simple.button("share").get_global_rect().has_point(mouse_at),
		"the bar taken away, Share went back up from under %s" % str(mouse_at))
	_enable(names)
	var clicked: Array[bool] = [
		_simple.routed_press(_click(mouse_at, true, 0)),
		_simple.routed_press(_click(mouse_at, false, 0))]
	_check(clicked == [true, true] and _counted() == {"share": 1},
		"a mouse's click on Share's place a moment before: Share's (%s, %s)" % [str(clicked), str(_counted())])
	_bar.free()
	_finish()


func _count(name: String) -> void:
	_counts[name] = int(_counts.get(name, 0)) + 1


func _counted() -> Dictionary:
	return _counts.duplicate()


## Save and Share pressable whatever the model allows (SimpleLayer._process
## sets them each frame): their presses are counted, not run.
func _enable(names: Array[String]) -> void:
	for name: String in names:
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
	_enable(["fit", "save", "share"])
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
