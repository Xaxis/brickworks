## Three dialogs More opens, on a tablet held sideways and laid out for a
## finger, as dialogs_flow.mjs's last steps at 1024 x 768 take them (dlgold,
## 12-08: four reds of that check that live had too).
##
##   godot --path . --resolution 1024x768 --script src/dev/touch_ways_out_probe.gd -- [--pictures=DIR]
## --pictures=DIR keeps the window at each step as DIR/<step>.png, the
## keyboard drawn as a dark band where a tablet's stands. In a window only:
## headless the app keeps a 1600 x 1200 root whatever it is asked, with no
## tablet's scale and none of its targets a fingertip, so nothing here is
## measured as a tablet has it.
##
##   collection      My collection: the app's audit (Main._phone_audit, what
##                   the check's Phone ask is answered) names it by its title,
##                   every target in it a fingertip, its × told as its way out;
##                   the × pressed puts it away
##   hidden_colours  Colour the hidden parts, a panel of the tools' column:
##                   its × told as its way out (only a question's × was), and
##                   pressed it puts the panel away
##   minifig         the Minifigure builder, its torso's choices, the search
##                   tapped and the keyboard up (38% of the screen, as the
##                   check's): nothing of the dialog under the keyboard or off
##                   the screen, the search above it; the figure and the
##                   colours made way and come back as the keyboard goes
##
## A target is pressed by its own signal here: a headless run never presses
## a Button by a pushed touch (memory: godot-probe-traps); the check presses
## them by finger. One "ok" or "FAIL" line per check; exits 1 on any FAIL.
extends SceneTree

const TARGET := 44.0
## The check's keyboard on a tablet: 38% of the screen's height.
const KEYBOARD_SHARE := 0.38

var _failures: int = 0
var _main: Node
var _shell: Shell
var _touch: TouchSizing
var _pictures: String = ""
var _band: ColorRect


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	if DisplayServer.get_name() == "headless":
		print("  no window: this probe needs one (its header)")
		quit(1)
		return
	# A tablet held sideways, laid out for a finger, as dialogs_1024 is.
	Phone._on = 1
	Phone._wide = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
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
	await SignInHelper.put_away_first_screen(_main)
	_shell = _main.get("_shell")
	_touch = root.find_children("*", "TouchSizing", true, false).front() \
		if not root.find_children("*", "TouchSizing", true, false).is_empty() else null
	if not _check(_shell != null and _touch != null and Phone.wide(),
			"the app, laid out wide for a finger (%s)" % str(root.get_visible_rect().size)):
		_finish()
		return
	await _collection()
	await _hidden_colours()
	await _minifig()
	_finish()


func _collection() -> void:
	print("\ncollection: My collection, from More")
	_shell.run("collection")
	await _settle()
	await _picture("collection")
	var told: Dictionary = _audit()
	_check("My collection" in told["dialogs"], "the app names it by its title (%s)" % str(told["dialogs"]))
	var mine: Array = _in(told, "My collection")
	var small: Array = mine.filter(func(t: Dictionary) -> bool: return _small(t))
	_check(not mine.is_empty() and small.is_empty(), "%d of its targets, %d under %d points%s"
		% [mine.size(), small.size(), int(TARGET), _sizes(small)])
	await _out_by_its_way(told, "My collection", func() -> bool:
		return not "My collection" in _audit()["dialogs"])


func _hidden_colours() -> void:
	print("\nhidden_colours: Colour the hidden parts, from More")
	_shell.run("hidden_colours")
	await _settle()
	await _settle()
	await _picture("hidden_colours")
	var panel: Control = _main.get("_hidden_colours_made")
	var told: Dictionary = _audit()
	var named: String = ""
	for dialog: String in told["dialogs"]:
		if dialog.begins_with("HiddenColoursPanel"):
			named = dialog
	if not _check(panel != null and panel.is_visible_in_tree() and not named.is_empty(),
			"it is open, told as %s" % str(told["dialogs"])):
		return
	var small: Array = _in(told, named).filter(func(t: Dictionary) -> bool: return _small(t))
	_check(small.is_empty(), "%d of its targets, %d under %d points%s"
		% [_in(told, named).size(), small.size(), int(TARGET), _sizes(small)])
	await _out_by_its_way(told, named, func() -> bool: return not panel.is_visible_in_tree())


func _minifig() -> void:
	print("\nminifig: the Minifigure builder, a torso searched for with the keyboard up")
	_shell.run("minifig")
	await _settle()
	await _settle()
	var figures: Control = _main.get("_figures_made")
	if not _check(figures != null and figures.is_visible_in_tree(), "it is open"):
		return
	var named: Dictionary = figures.call("controls_by_name")
	(named["minifig_torso"] as Button).pressed.emit()
	await _settle()
	await _picture("minifig_torso")
	var frame_shown: bool = _figure_shown(figures)
	var search: LineEdit = named["minifig_search"]
	search.grab_focus()
	await _frames(3)
	var keys: float = roundf(root.get_visible_rect().size.y / Phone.per_point(root) * KEYBOARD_SHARE)
	_touch.keyboard_is(keys)
	await _settle()
	await _picture("minifig_typing", keys)
	var told: Dictionary = _audit()
	var mine: Array = _in(told, "Minifigure")
	var off: Array = mine.filter(func(t: Dictionary) -> bool: return bool(t["off"]))
	var top: float = root.get_visible_rect().size.y - keys * Phone.per_point(root)
	_check(not mine.is_empty() and off.is_empty(), "%d of its targets, %d under the keyboard (its top at %d) or off the screen%s"
		% [mine.size(), off.size(), roundi(top), _places(off)])
	var field: Array = told["typing"]
	_check(field.size() == 4 and float(field[1]) >= 0.0 and float(field[1] + field[3]) <= top + 1.0,
		"the search typed in is above the keyboard (its foot at %s)" % (str(field[1] + field[3]) if field.size() == 4 else "none"))
	_check(frame_shown and not _figure_shown(figures),
		"the figure and the colours made way for the keyboard (shown before: %s)" % str(frame_shown))
	_touch.keyboard_is(0.0)
	search.release_focus()
	await _settle()
	_check(_figure_shown(figures), "and are back once it goes")


## Its way out as the audit tells it, pressed: [param gone] says it went.
func _out_by_its_way(told: Dictionary, dialog: String, gone: Callable) -> void:
	var way: Dictionary = {}
	for target: Dictionary in _in(told, dialog):
		if bool(target.get("close", false)):
			way = target
	if not _check(not way.is_empty() and not _small(way), "a way out a finger can press (%s)"
			% ("%s %dx%d" % [way["name"], way["box"][2], way["box"][3]] if not way.is_empty() else "none")):
		return
	var button: BaseButton = _button_at(way["box"])
	if not _check(button != null, "the control at its place is a button (%s)" % str(button)):
		return
	button.pressed.emit()
	await _settle()
	_check(bool(gone.call()), "pressed, it is put away (%s)" % str(_audit()["dialogs"]))


## The audit the check reads, in the window's points.
func _audit() -> Dictionary:
	return _main.call("_phone_audit", _main.get_viewport().get_final_transform(), 1.0)


static func _in(told: Dictionary, dialog: String) -> Array:
	return (told["targets"] as Array).filter(func(t: Dictionary) -> bool: return str(t.get("in", "")) == dialog)


static func _small(target: Dictionary) -> bool:
	return float(target["box"][2]) < TARGET or float(target["box"][3]) < TARGET


static func _sizes(targets: Array) -> String:
	if targets.is_empty():
		return ""
	return " (" + "; ".join(targets.slice(0, 4).map(func(t: Dictionary) -> String:
		return "%s %dx%d" % [t["name"], t["box"][2], t["box"][3]])) + ")"


static func _places(targets: Array) -> String:
	if targets.is_empty():
		return ""
	return " (" + "; ".join(targets.slice(0, 4).map(func(t: Dictionary) -> String:
		return "%s at %s" % [t["name"], str(t["box"])])) + ")"


## The button drawn at [param box] (window points), told Close to a screen
## reader: the × the audit called the way out.
func _button_at(box: Array) -> BaseButton:
	var at := Vector2(float(box[0]) + float(box[2]) * 0.5, float(box[1]) + float(box[3]) * 0.5)
	for node: Node in root.find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		if button.is_visible_in_tree() and button.accessibility_name == "Close" \
				and (_main.get_viewport().get_final_transform() * (_main.call("drawn_rect", button) as Rect2)).has_point(at):
			return button
	return null


static func _figure_shown(figures: Control) -> bool:
	var frame: Control = figures.get("_frame")
	var palette: Control = figures.get("_palette_scroll")
	return frame != null and frame.is_visible_in_tree() and palette != null and palette.is_visible_in_tree()


## The window as it is, with the keyboard ([param keys] points) drawn as a
## dark band where it stands (--pictures=DIR, in a window).
func _picture(step: String, keys: float = 0.0) -> void:
	if _pictures.is_empty() or DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute(_pictures)
	if keys > 0.0:
		var layer := CanvasLayer.new()
		layer.layer = 128
		_band = ColorRect.new()
		_band.color = Color(0.02, 0.02, 0.03, 0.86)
		_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tall: float = keys * Phone.per_point(root)
		_band.position = Vector2(0.0, root.get_visible_rect().size.y - tall)
		_band.size = Vector2(root.get_visible_rect().size.x, tall)
		var said := Label.new()
		said.text = "keyboard"
		said.position = Vector2(16.0, 12.0)
		said.modulate = Color(1, 1, 1, 0.6)
		_band.add_child(said)
		layer.add_child(_band)
		root.add_child(layer)
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _pictures.path_join("%s.png" % step)
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)
	if _band != null:
		_band.get_parent().queue_free()
		_band = null
		await _frames(2)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _finish() -> void:
	print("\ntouch_ways_out probe: %s" % ("every dialog has a way out a finger can press, and nothing of the minifigure builder under the keyboard" if _failures == 0 else "%d FAIL" % _failures))
	quit(1 if _failures > 0 else 0)
