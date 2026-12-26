## The studio's tool bar made compact (toolbar, 12-19; the owner's #426: the
## bar of 56 "seems too big and takes up a lot of vertical screen space").
##
##   godot --path . --resolution 1920x1080 --script src/dev/toolbar_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1920x1080 tools/probe.sh toolbar_probe --pictures=DIR
##   PROBE_SIZE=1024x768 tools/probe.sh toolbar_probe --tablet    a tablet's layout (Phone, wide): its targets
##   PROBE_SIZE=390x844 tools/probe.sh toolbar_probe --phone      a phone's: its targets
##
## In the real app, the first visit's car, Full, in one window resized as a
## browser window is dragged (narrowfit's way):
##   at 1920 x 1080, 1440 x 900 and 1280 x 800 the bar is 40 high under the app
##   bar, one row, every tool a 32 square with no word under it, what is made
##   (Steps, Stability, Booklet, Render) its word beside its picture on one
##   line; the model's room measured, and again with the bar at the 56 it was,
##   so the height given back is read off the line; pictures dark and light;
##   every tool pressed by its button where it is drawn (a click), and by its
##   key where it has one: each runs its command, and the tool on is lit;
##   each tooltip names its tool and says its key where it has one, and the
##   pointer resting on Move shows it;
##   narrower (700, 560 and 440 across) the groups go into More, Wall and Roof
##   first, nothing cut or off the bar: More's menu holds what left the bar,
##   and a row of it runs its command;
##   laid out for a finger (set_finger) the row is 52 and every target 44.
## With --tablet or --phone the layout for a finger (PhoneShell, which never
## shows this bar): every target of its bars 44 points or more.
## --pictures=DIR (not --out, the app's export) keeps each picture.
extends SceneTree

const ToolBarScript := preload("res://src/ui/studio/tool_bar.gd")
const Folds := preload("res://src/ui/studio/folds.gd")

var _failures: int = 0
var _main: Node
var _out: String = "user://toolbar"
var _mode: String = "desk"
var _shell: Shell
## Commands run since the recorder was put on: names.
var _ran: Array[String] = []
var _kept_runs: Dictionary = {}


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--tablet":
			_mode = "tablet"
		elif arg == "--phone":
			_mode = "phone"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	if _mode != "desk":
		Phone._on = 1
		Phone._wide = _mode == "tablet"
	Account.where = "user://probe_session.json"
	Account._clear()
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	_shell = _main.get("_shell")
	if _mode != "desk":
		await _finger_layout()
		_finish()
		return
	var frame: Node = _main.get("_frame")
	_check("the studio's frame is mounted", frame != null)
	if frame == null:
		_finish()
		return
	var bar: Control = frame.get("tool_bar")
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(1440, 900), Vector2i(1280, 800)]:
		await _size_to(size)
		await _wide(bar, size)
	await _size_to(Vector2i(1280, 800))
	await _presses(bar)
	await _tooltips(bar)
	for across: int in [700, 560, 440]:
		await _size_to(Vector2i(across, 800))
		await _narrow(bar, across)
	await _size_to(Vector2i(1024, 768))
	await _fingers(bar)
	_finish()


## The window to [param size] points, the frame laid out again (narrowfit).
func _size_to(size: Vector2i) -> void:
	root.size = size
	await _frames(3)
	if root.size != size:
		root.size = size
		await _frames(3)
	root.size_changed.emit()
	await _frames(8)
	await create_timer(0.45).timeout
	await _frames(6)


## One wide window: the bar's height and row, the model's room with it and
## with the bar at the 56 it was, the tools' squares, pictures dark and light.
func _wide(bar: Control, size: Vector2i) -> void:
	var tag: String = "%dx%d" % [size.x, size.y]
	var app_bar: Control = _main.get("_bar")
	var view: Control = _main.get("_over_model")
	_check("%s: the tool bar is 40 high, right under the app bar (%.1f at y %.1f, the app bar's foot %.1f)" % [tag,
		bar.size.y, bar.global_position.y, app_bar.get_global_rect().end.y],
		absf(bar.size.y - 40.0) <= 0.5 and absf(bar.global_position.y - app_bar.get_global_rect().end.y) <= 1.0)
	_check("%s: the bar is one row across the window (%.0f of %.0f)" % [tag, bar.size.x, root.get_visible_rect().size.x],
		bar.get_global_rect().end.x <= root.get_visible_rect().size.x + 1.0)
	var buttons: Dictionary = bar.get("buttons")
	var squares: Array[String] = []
	var beside: Array[String] = []
	for command: String in buttons:
		var button: BwToolButton = buttons[command]
		if not button.is_visible_in_tree():
			continue
		var made: bool = ToolBarScript.MAKING.has(command)
		if made:
			if button.word.is_empty() or button.lay != BwToolButton.Lay.BESIDE or absf(button.size.y - 32.0) > 0.5:
				beside.append("%s \"%s\" %s" % [command, button.word, button.size])
		elif not button.word.is_empty() or button.size.distance_to(Vector2(32, 32)) > 0.5:
			squares.append("%s \"%s\" %s" % [command, button.word, button.size])
	_check("%s: every tool a 32 square, its picture alone (%s)" % [tag, ", ".join(squares) if squares else "all"],
		squares.is_empty())
	var wide_enough: bool = size.x >= 1200
	if wide_enough:
		_check("%s: what is made says its word beside its picture, 32 high (%s)" % [tag,
			", ".join(beside) if beside else "all"], beside.is_empty())
	var tops: Array[float] = []
	for command: String in buttons:
		var button: Control = buttons[command]
		if button.is_visible_in_tree():
			tops.append(snappedf(button.global_position.y, 0.5))
	var one_row: bool = not tops.is_empty() and tops.min() == tops.max()
	_check("%s: every tool on the row's one line (tops %s..%s)" % [tag, tops.min(), tops.max()], one_row)
	var room: float = view.size.y
	var kept: Vector2 = bar.custom_minimum_size
	bar.custom_minimum_size = Vector2(kept.x, 56.0)
	await _frames(8)
	var room_before: float = view.size.y
	bar.custom_minimum_size = kept
	await _frames(8)
	print("  measure %s model_room %.0f, with the bar at 56 %.0f: %.0f more for the model" % [tag, room,
		room_before, room - room_before])
	_check("%s: the model's room is 16 taller than with the bar at 56 (%.0f)" % [tag, room - room_before],
		absf(room - room_before - 16.0) <= 1.0)
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var bricks: Array = (world.get("_bricks") as Dictionary).values()
	if not bricks.is_empty():
		builder.select_brick((bricks[bricks.size() / 2] as BrickWorld.Brick).id, false)
	_shell.run("mode_rotate")
	await _settle()
	var rotate: Button = buttons["mode_rotate"]
	_check("%s: Rotate on is lit (pressed, raised)" % tag, rotate.button_pressed)
	await _shot(tag + "_dark")
	BwTheme.set_dark(self, false)
	await _settle()
	await _shot(tag + "_light")
	BwTheme.set_dark(self, true)
	_shell.run("mode_select")
	builder.clear_selection()
	await _settle()


## Each command's run noted as it runs: a tool's, then its own; what opens a
## panel or a dialog only noted.
func _record(names: Array) -> void:
	for name: String in names:
		var command: Commands.Command = _shell.command(name)
		if command == null or _kept_runs.has(name):
			continue
		var was: Callable = command.run
		_kept_runs[name] = was
		var through: bool = name.begins_with("mode_")
		command.run = func() -> void:
			_ran.append(name)
			if through:
				await was.call()


func _unrecord() -> void:
	for name: String in _kept_runs:
		(_shell.command(name) as Commands.Command).run = _kept_runs[name]
	_kept_runs.clear()


## Every tool by its button, where it is drawn, and by its key.
func _presses(bar: Control) -> void:
	var buttons: Dictionary = bar.get("buttons")
	var names: Array = buttons.keys()
	_record(names)
	var verbs: EditVerbs = _shell.verbs
	var commands: RefCounted = bar.get("commands")
	for command: String in names:
		var button: Button = buttons[command]
		if not button.is_visible_in_tree():
			_check("%s is on the bar at 1280" % command, false)
			continue
		# From another tool, so the press is seen to change it.
		var from: String = "mode_move" if command == "mode_select" else "mode_select"
		_shell.run(from)
		await _frames(4)
		_ran.clear()
		await _click(button.get_global_rect().get_center())
		await _frames(6)
		var on: String = ""
		if command.begins_with("mode_"):
			on = ", the tool on %s, lit %s" % [verbs.mode, button.button_pressed]
		var ran: bool = _ran.has(command)
		var lit: bool = not command.begins_with("mode_") \
			or (verbs.mode == command.trim_prefix("mode_") and button.button_pressed)
		_check("%s pressed by its button runs it%s" % [command, on], ran and lit)
		var accel: int = Keymap.shown_key(command)
		if accel == 0:
			print("    %s has no key" % command)
			continue
		_shell.run(from)
		await _frames(4)
		_ran.clear()
		var was_on: int = int(commands.call("ticked", command))
		await _press(accel)
		# The timeline comes up over frames (Main._toggle_steps).
		for _n: int in 180:
			if _ran.has(command) or was_on < 0 or int(commands.call("ticked", command)) != was_on:
				break
			await process_frame
		# A tool's key may be the verbs' own (EditVerbs.handle_key) rather
		# than its command's run: the tool it puts on, lit, is the proof; a
		# toggle's, that it turned.
		var by_key: bool = _ran.has(command)
		var said: String = "ran"
		if command.begins_with("mode_"):
			by_key = verbs.mode == command.trim_prefix("mode_") and button.button_pressed
			said = "the tool on %s, lit %s" % [verbs.mode, button.button_pressed]
		elif not by_key and was_on >= 0 and int(commands.call("ticked", command)) != was_on:
			by_key = true
			said = "turned %s" % ("on" if was_on == 0 else "off")
			_unrecord()
			_shell.run(command)
			await _settle()
			_record(names)
		_check("%s by its key %s runs it (%s)" % [command, _shell.key_words(command), said], by_key)
	_unrecord()
	_shell.run("mode_select")
	await _settle()


## Each tooltip names its tool and says its key; resting on Move shows it.
func _tooltips(bar: Control) -> void:
	var buttons: Dictionary = bar.get("buttons")
	var commands: RefCounted = bar.get("commands")
	var wrong: Array[String] = []
	for command: String in buttons:
		var tip: String = (buttons[command] as Control).tooltip_text
		var first: String = tip.get_slice("\n", 0)
		var keys: String = str(commands.call("key", command))
		# Held in English, said as drawn (trainfix2): the button's own word.
		var words: String = str(commands.call("bar_english", command))
		var want: String = words if keys.is_empty() else "%s   %s" % [words, keys]
		if first != want:
			wrong.append("%s: \"%s\" not \"%s\"" % [command, first, want])
		print("    tooltip %s: %s" % [command, tip.replace("\n", " | ")])
	_check("every tooltip's first line is its name and its key (%s)" % ("; ".join(wrong) if wrong else "all"),
		wrong.is_empty())
	var move: Control = buttons["mode_move"]
	await _move(move.get_global_rect().get_center())
	var shown: String = ""
	for _n: int in 180:
		await process_frame
		shown = _tooltip_shown()
		if not shown.is_empty():
			break
	_check("the pointer on Move shows its tooltip with its key (\"%s\")" % shown.replace("\n", " | "),
		shown.begins_with("Move") and shown.get_slice("\n", 0).ends_with(_shell.key_words("mode_move")))
	await _shot("1280x800_tooltip_move")
	await _move(Vector2(root.get_visible_rect().size.x * 0.5, root.get_visible_rect().size.y * 0.6))
	await _frames(10)


## The words of the tooltip up now, "" for none.
func _tooltip_shown() -> String:
	for sub: Window in root.get_embedded_subwindows():
		if Tooltips.is_tooltip(sub) and sub.visible:
			for label: Node in sub.find_children("*", "Label", true, false):
				if not (label as Label).text.is_empty():
					return (label as Label).text
	return ""


## A narrow window: More at the bar's right end holds what left it, in the
## bar's order; nothing cut or off the bar; a row of it runs its command.
func _narrow(bar: Control, across: int) -> void:
	var tag: String = "%dx800" % across
	var room: float = root.get_visible_rect().size.x
	_check("%s: the bar fits the window (%.0f of %.0f) and is 40 high (%.1f)" % [tag,
		bar.get_combined_minimum_size().x, room, bar.size.y],
		bar.get_combined_minimum_size().x <= room + 0.5 and absf(bar.size.y - 40.0) <= 0.5)
	var named: Dictionary = bar.call("controls_by_name")
	var more: Button = named.get("tool_more")
	_check("%s: More is on the bar (folds %s)" % [tag, ", ".join(Folds.holding())], more != null)
	if more == null:
		return
	var buttons: Dictionary = bar.get("buttons")
	var off: Array[String] = []
	for command: String in buttons:
		if not (buttons[command] as Control).is_visible_in_tree():
			off.append(command)
	await _click(more.get_global_rect().get_center())
	await _frames(6)
	var menu: PopupMenu = bar.get("_more_menu")
	var ids: Array = bar.get("_more_ids")
	var rows: Array[String] = []
	if menu != null and menu.visible:
		for n: int in menu.item_count:
			if not menu.is_item_separator(n):
				rows.append(menu.get_item_text(n))
	var missing: Array[String] = []
	for command: String in off:
		if not ids.has(command):
			missing.append(command)
	_check("%s: More's menu is open and holds every tool off the bar (%d off; menu: %s%s)" % [tag, off.size(),
		", ".join(rows), ("; missing " + ", ".join(missing)) if missing else ""],
		menu != null and menu.visible and missing.is_empty() and not off.is_empty())
	await _shot(tag + "_more")
	if menu != null and menu.visible and not ids.is_empty():
		var command: String = str(ids[ids.size() - 1])
		_record([command])
		_ran.clear()
		menu.id_pressed.emit(ids.size() - 1)
		await _frames(6)
		_check("%s: More's %s row runs it" % [tag, command], _ran.has(command))
		_unrecord()
		menu.hide()
	_shell.run("mode_select")
	await _frames(6)


## Laid out for a finger: the row 52, every target of the bar 44 each way.
func _fingers(bar: Control) -> void:
	bar.call("set_finger", true)
	await _settle()
	var small: Array[String] = []
	for control: Node in bar.find_children("*", "BaseButton", true, false):
		var button := control as Control
		if button.is_visible_in_tree() and (button.size.x < 43.5 or button.size.y < 43.5):
			small.append("%s %s" % [button.name, button.size])
	_check("for a finger at 1024: the row is 52 (%.1f) and every target 44 or more (%s)" % [bar.size.y,
		", ".join(small) if small else "all"], absf(bar.size.y - 52.0) <= 0.5 and small.is_empty())
	await _shot("1024x768_finger")
	bar.call("set_finger", false)
	await _settle()
	_check("back for a mouse: the row is 40 (%.1f)" % bar.size.y, absf(bar.size.y - 40.0) <= 0.5)


## The layout for a finger (PhoneShell): every target of its bars and dock,
## in points, 44 or more each way, as it was before the bar was made compact.
func _finger_layout() -> void:
	var per_point: float = Phone.per_point(root)
	var phone: Control = _main.get("_phone")
	_check("%s: the layout for a finger is up" % _mode, phone != null and phone.is_visible_in_tree())
	if phone == null:
		return
	var small: Array[String] = []
	var counted: int = 0
	var least: float = INF
	for control: Node in phone.find_children("*", "BaseButton", true, false):
		var button := control as Control
		if not button.is_visible_in_tree() or button.get_global_rect().size.x < 1.0:
			continue
		var rect: Rect2 = button.get_global_rect()
		if not root.get_visible_rect().encloses(rect.grow(-1.0)):
			continue
		counted += 1
		var points: Vector2 = rect.size / per_point
		least = minf(least, minf(points.x, points.y))
		if points.x < 43.5 or points.y < 43.5:
			small.append("%s %.0fx%.0f" % [button.name, points.x, points.y])
	print("  measure %s targets %d, the least %.1f points (%.3f units a point)" % [_mode, counted, least, per_point])
	_check("%s: every target 44 points or more (%d; %s)" % [_mode, counted, ", ".join(small.slice(0, 10))
		if small else "all"], small.is_empty() and counted > 0)
	await _shot(_mode)


func _as_event(at: Vector2) -> Vector2:
	return root.get_final_transform() * at


func _move(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _as_event(at)
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames(3)


func _button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = _as_event(at)
	event.global_position = event.position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _click(at: Vector2) -> void:
	await _move(at)
	_button(at, true)
	await _frames(2)
	_button(at, false)
	await _frames(4)


## A key and its modifiers, down and up, as the window delivers them.
func _press(accel: int) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = Keymap.press_of(accel)
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await _frames(6)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join(name + ".png"))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	if _failures == 0:
		print("toolbar probe: the tool bar is compact, every tool pressed by button and key, More holds the rest")
	else:
		print("toolbar probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
