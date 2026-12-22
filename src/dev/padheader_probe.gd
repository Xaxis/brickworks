## A touch header's taps land where they look (padfix, 2026-12-22):
## devicewalk on an iPad side by side counted "phone_tabs under phone_save"
## and "phone_save under the name" 22 times a night since 12-17, and on an
## iPhone SE Simple | Full's "Full" 38 points wide.
##
##   godot --headless --path . --script src/dev/padheader_probe.gd
##   tools/probe.sh padheader_probe
##
## Laid out as a browser's touch layout at an iPad side by side (1180 x 820,
## a tablet) and an iPhone SE (375 x 667, a phone), Full then Simple, two
## models open (the chevron shown) and the model unsaved (the dot, Save). At
## each, a press pushed into the window at the name's last points, the dot,
## just right of the dot and the chevron's left edge, and which of the name,
## Save and the chevron heard it (Godot's own hit test, gui_input):
## - the name's end is the name's, the dot and just right of it Save's, the
##   chevron's edge the chevron's;
## - Save's fingertip square a fingertip each way and over neither the name
##   nor the chevron;
## - Simple | Full's each side a fingertip each way, "Full" alone too.
## The dot's old 12-point slot is laid once first and the same presses said
## (before), to show the fault was real: no verdict on those.
extends SceneTree

var _failures: int = 0
var _main: Node
var _phone: Node
var _heard: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _run() -> void:
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	create_timer(600.0).timeout.connect(func() -> void:
		print("padheader probe: not finished in time")
		quit(1))
	var tablet: bool = not OS.get_cmdline_user_args().has("--phone")
	await _device(tablet)
	print("\npadheader probe: %s" % ("all checks passed" if _failures == 0
		else "%d checks failed" % _failures))
	quit(1 if _failures > 0 else 0)


func _device(tablet: bool) -> void:
	Phone._on = 1
	Phone._wide = tablet
	ShellPrefs.put("controls", "full")
	root.size = Vector2i(1180, 820) if tablet else Vector2i(375, 667)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(60)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	_phone = _main.get("_phone")
	if not _check("%s: the touch layout is up" % ("tablet" if tablet else "phone"), _phone != null):
		return
	print("== %s, room %s, a point %s" % ["iPad side by side" if tablet else "iPhone SE",
		str(root.get_visible_rect().size), str(_phone.call("p", 1.0))])
	# Unsaved: a part put and moved, as a person's first edit.
	var builder: Builder = _main.get("_builder")
	var bar: ModelBar = _main.get("_bar")
	var opened: Dictionary = await bar.open_text_with_progress("0 header\n1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat\n",
		"model")
	bar.opened.emit(int(opened.get("placed", 0)))
	await _frames(10)
	builder.select_bricks([(_main.get("_world") as BrickWorld).bricks()[0].id])
	builder.move_selection(Vector3i(1, 0, 0))
	_main.call("_on_model_edited")
	_phone.call("show_tabs", 2)
	await _frames(20)
	for layer: StringName in [&"full", &"simple"]:
		_main.call("use_controls", layer)
		await _frames(30)
		print("\n-- %s" % layer)
		var dot: Control = _phone.get("_dirty")
		var wanted: float = dot.custom_minimum_size.x
		dot.custom_minimum_size.x = float(_phone.call("p", 12.0))
		await _frames(6)
		print("  before (a 12-point slot):")
		await _presses(false)
		dot.custom_minimum_size.x = wanted
		await _frames(6)
		print("  now:")
		await _presses(true)
		_switch_sizes()
	_main.queue_free()
	await _frames(10)


## The presses at the name's end, the dot, just right of it and the
## chevron's edge, and who heard each; checked when [param judge].
func _presses(judge: bool) -> void:
	var named: Dictionary = _phone.call("controls_by_name")
	var name: Control = _phone.get("_name")
	var save: Control = named.get("phone_save") as Control
	var tabs: Control = named.get("phone_tabs") as Control
	if not _check("the name, Save and the chevron shown", save != null and save.is_visible_in_tree()
			and tabs != null and tabs.is_visible_in_tree()):
		return
	var hearers: Dictionary = {name: "the name", save: "Save", tabs: "the chevron"}
	var calls: Array = []
	for one: Control in hearers:
		var said: String = hearers[one]
		var call := func(event: InputEvent) -> void:
			if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and _heard.is_empty():
				_heard = said
		one.gui_input.connect(call)
		calls.append([one, call])
	var pt: float = float(_phone.call("p", 1.0))
	var at_dot: Vector2 = _screen(save).get_center()
	var spots: Array = []
	if name.is_visible_in_tree() and _screen(name).size.x > 1.0:
		spots.append(["the name's end", _screen(name).end - Vector2(3.0 * pt, _screen(name).size.y * 0.5), "the name"])
	spots.append(["the dot", at_dot, "Save"])
	spots.append(["just right of the dot", at_dot + Vector2(14.0 * pt, 0.0), "Save"])
	spots.append(["the chevron's edge", Vector2(_screen(tabs).position.x + 3.0 * pt, at_dot.y), "the chevron"])
	for spot: Array in spots:
		_heard = ""
		await _press(spot[1])
		var said: String = "%s (%d, %d) reached %s" % [spot[0], roundi(spot[1].x / pt), roundi(spot[1].y / pt),
			_heard if not _heard.is_empty() else "none of them"]
		if judge:
			_check(said, _heard == spot[2])
		else:
			print("    %s%s" % [said, "" if _heard == spot[2] else "  (looks like %s)" % spot[2]])
	var boxes: Array = [_screen(save), _screen(tabs)]
	var square: Rect2 = boxes[0]
	var over_name: float = maxf(0.0, _screen(name).intersection(square).size.x) if name.is_visible_in_tree() else 0.0
	var over_tabs: float = maxf(0.0, square.intersection(boxes[1]).size.x)
	var said_boxes: String = "Save %dx%d, over the name %d, over the chevron %d points" % [roundi(square.size.x / pt),
		roundi(square.size.y / pt), roundi(over_name / pt), roundi(over_tabs / pt)]
	if judge:
		_check(said_boxes, square.size.x >= 44.0 * pt - 0.5 and square.size.y >= 44.0 * pt - 0.5
			and over_name < pt and over_tabs < pt)
	else:
		print("    %s" % said_boxes)
	for one: Array in calls:
		(one[0] as Control).gui_input.disconnect(one[1])


## Simple | Full's sides, each a fingertip each way.
func _switch_sizes() -> void:
	var named: Dictionary = _phone.call("controls_by_name")
	var pt: float = float(_phone.call("p", 1.0))
	for key: String in ["controls_simple", "controls_full"]:
		var side: Control = named.get(key) as Control
		if side == null or not side.is_visible_in_tree():
			print("  %s not shown" % key)
			continue
		var box: Rect2 = _screen(side)
		_check("%s \"%s\" %dx%d points" % [key, (side as Button).text, roundi(box.size.x / pt), roundi(box.size.y / pt)],
			box.size.x >= 44.0 * pt - 0.5 and box.size.y >= 44.0 * pt - 0.5)
	var share: Control = named.get("phone_share") as Control
	var row: Control = share.get_parent() as Control
	print("  the bar's row %d of %d points wide, Share \"%s\"" % [roundi(row.size.x / pt),
		roundi(root.get_visible_rect().size.x / pt), (share as Button).text])
	_check("the header's row inside the window", _screen(row).end.x <= root.get_visible_rect().size.x + 0.5)


func _screen(control: Control) -> Rect2:
	var xf: Transform2D = control.get_global_transform_with_canvas()
	return Rect2(xf.origin, control.size * xf.get_scale())


func _press(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		root.push_input(event, true)
		await _frames(2)
