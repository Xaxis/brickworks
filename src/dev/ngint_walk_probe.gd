## ngint's walk (12-06): the core tasks of building done as a person does them
## in the integrated studio (themecore, studioshell with partsdock and
## cmdregistry, radialmenu, simpleshell, buildfeel), a picture after each, in
## dark and then in light: start a model; find and place 20 parts; select and
## move one; turn and colour it by the bar at the selection, by the ring and by
## the keys; swing a hinge; the steps; save it and open it again; share. And
## what must not be on the screen: the old bar of pictures, the old parts
## column, one command's control twice, Full's frame over Simple.
##
##   godot --path . --resolution 1280x800 --script src/dev/ngint_walk_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1920x1080 tools/probe.sh ngint_walk_probe --pictures=DIR
##   PROBE_SIZE=1280x800 tools/probe.sh ngint_walk_probe --pictures=DIR --walk=simple
##   PROBE_SIZE=390x844 tools/probe.sh ngint_walk_probe --pictures=DIR --walk=phone
##
## --walk= full (the default), simple or phone; --only=dark or light walks one
## theme. --pictures=DIR (not --out, the app's own export) takes the pictures,
## named by the walk, the window, the theme and the step. Parts are found in the
## parts browser by their number and put down by a click where their ghost
## stands, as a person does; Simple's from its tray by the layer's own drop
## (memory headless-simple-probe-input), the phone's from its Parts sheet's
## choice. Exits non-zero when a check fails.
extends SceneTree

const PARTS: Array[String] = ["3001", "3003", "3004", "3010", "3020", "3022", "3023", "3024", "3039", "3040",
	"3062b", "3068b", "3069b", "3070b", "2357", "3005", "3009", "3622", "4070", "3666"]

var _failures: int = 0
var _main: Node
var _walk: String = "full"
var _out: String = "user://ngint_walk"
var _themes: Array = [true, false]
var _tag: String = ""
var _n: int = 0
## The model shown, read from Main each time: with document tabs on (always,
## for a person), New over the car opens a tab of its own, and Main's world,
## builder and store follow the tab shown (DocRebind.move). Kept from the
## start, they were the car's: the walk counted the car's 61 parts on the new
## tab's empty baseplate, added its hinge to the hidden car, and opened the
## saved model into it (EDIT TRIPWIRE, redprobes2).
var _world: BrickWorld:
	get:
		return _main.get("_world") as BrickWorld
var _builder: Builder:
	get:
		return _main.get("_builder") as Builder
var _store: ModelStore:
	get:
		return _main.get("_store") as ModelStore
var _camera: CadCamera
var _shell: Shell
var _verbs: EditVerbs
var _placed: Array[int] = []
var _part: int = 0
var _mouse_at := Vector2.ZERO
var _fold_checked: bool = false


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
		elif arg.begins_with("--walk="):
			_walk = arg.trim_prefix("--walk=")
		elif arg == "--only=dark":
			_themes = [true]
		elif arg == "--only=light":
			_themes = [false]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = _own_data_folder()
	if _walk == "phone":
		Phone._on = 1
		Phone._wide = false
	Account.where = "user://probe_session.json"
	Account._clear()
	# Sound made as the app makes it, to hear a seat's snap (FeelAudio.heard),
	# and motion as a person sees it: Xvfb asks for reduced motion, which
	# keeps the settle still (BwTheme.reduce_override, as buildfeel's probe).
	FeelAudio.heard_by_a_check = true
	BwTheme.reduce_override = 0
	await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _i: int in 1800:
		await process_frame
		if bool(_main.get("_built")):
			break
	await _frames(30)
	var playback: Variant = _main.get("_playback")
	if playback != null:
		(playback as BuildPlayback).stop()
	await SignInHelper.put_away_first_screen(_main)
	_main.call("use_controls", &"simple" if _walk == "simple" else &"full")
	await _settle()
	_camera = _main.get("_camera")
	_shell = _main.get("_shell")
	_verbs = _main.get("_verbs")
	var size: Vector2i = DisplayServer.window_get_size()
	print("ngint walk: %s in a %d x %d window" % [_walk, size.x, size.y])
	for dark: bool in _themes:
		BwTheme.set_dark(self, dark)
		await _settle()
		_tag = "%s%d_%s" % [_walk, size.x, "dark" if dark else "light"]
		_n = 0
		print("\n== %s" % _tag)
		await _one_walk()
	_finish()


func _one_walk() -> void:
	await _frame_is_one()
	await _start_model()
	await _place_parts()
	await _select_and_move()
	await _by_the_bar()
	await _by_the_ring()
	await _by_the_keys()
	await _replace()
	await _hinge()
	await _steps()
	await _save_and_open()
	await _share()


# -- the frame ------------------------------------------------------------------


## What the walk sees first: one frame, nothing of the old one, nothing twice.
func _frame_is_one() -> void:
	await _shot("open")
	var frame: Node = _main.get("_frame")
	var simple: Node = _main.get("_simple")
	var in_simple: bool = _walk == "simple"
	if _walk == "full":
		_check("the studio's frame is mounted", frame != null)
	if frame != null:
		# The tool bar under the app bar (studio2, docs/STUDIO_LAYOUT.md), where
		# the rail floated over the model: Full's tools, or Simple's few.
		var tools: Control = frame.get("tool_bar")
		_check("the tool bar is in sight", tools != null and tools.is_visible_in_tree())
		var select: Control = tools.find_child("tool_mode_select", true, false) as Control if tools != null else null
		_check("Full's tools %s" % ("are put away under Simple" if in_simple else "are in sight"),
			select != null and select.is_visible_in_tree() != in_simple)
		if tools != null and not in_simple:
			# The hand's order, the layout's.
			var order: Array = []
			for button: Node in tools.find_children("tool_mode_*", "Button", true, false):
				order.append(str(button.name).trim_prefix("tool_mode_"))
			var want: Array = ["select", "place", "move", "rotate", "hinge", "connect", "paint", "clone",
				"hide", "delete"]
			_check("the tool bar in the hand's order: %s" % ", ".join(order), order == want)
	_check("the old bar of pictures is not on the screen",
		_shell.toolbar == null or not _shell.toolbar.is_visible_in_tree())
	var bin: Control = _main.get("_bin")
	if _walk == "full":
		_check("the old parts column is not on the screen", bin == null or not bin.is_visible_in_tree())
		var dock: Control = _main.call("parts_dock")
		_check("the parts browser is", dock != null and dock.is_visible_in_tree())
	if in_simple:
		_check("Simple's layer is up", simple != null and (simple as Control).is_visible_in_tree())
	_twice()
	# One theme: every control of the frame dressed in the theme of the moment.
	var wrong: Array = []
	var others: Array = [BwTheme.theme(not BwTheme.dark, false), BwTheme.theme(not BwTheme.dark, true)]
	_dressed_in(_main, others, wrong)
	_check("one theme: no control in the other one, the top bar dark in both (%s)" % str(wrong.slice(0, 6)),
		wrong.is_empty())


func _dressed_in(node: Node, others: Array, into: Array) -> void:
	# The top bar, and its model's name, which a phone's own top bar holds.
	var bar: Node = _main.get("_bar")
	if node == bar or (bar != null and node == bar.get("_name")):
		return
	var control := node as Control
	if control != null and control.theme != null and others.has(control.theme) and control.is_visible_in_tree():
		into.append(str(control.name))
	for child: Node in node.get_children():
		_dressed_in(child, others, into)


## No command with two controls on the screen at once that do the same thing
## side by side: the names checks press, by the command after its prefix.
func _twice() -> void:
	var by_command: Dictionary = {}
	var named: Dictionary = {}
	named.merge(_shell.controls_by_name(), true)
	var frame: Node = _main.get("_frame")
	if frame != null:
		named.merge(frame.call("controls_by_name"), true)
	var bar: ModelBar = _main.get("_bar")
	for part: String in ["undo_button", "redo_button", "share_button", "save_button"]:
		named["bar_" + part.trim_suffix("_button")] = bar.get(part)
	var layer: Node = _main.get("_simple")
	if layer != null and _walk == "simple":
		var own: Dictionary = layer.call("controls_by_name")
		for name: String in own:
			named["simple_" + name] = own[name]
	for name: String in named:
		var control: Control = named[name] as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var command: String = name
		for prefix: String in ["simple_", "studio_", "tool_", "selection_", "rail_", "bar_"]:
			command = command.trim_prefix(prefix)
		if not by_command.has(command):
			by_command[command] = []
		if not (by_command[command] as Array).has(control):
			(by_command[command] as Array).append(control)
	var doubled: Array = []
	for command: String in by_command:
		if (by_command[command] as Array).size() > 1:
			var where: Array = []
			for control: Control in by_command[command]:
				where.append("%s@%s" % [control.name, control.get_global_rect().position.round()])
			doubled.append("%s: %s" % [command, ", ".join(where)])
	for line: String in doubled:
		print("    twice: %s" % line)
	_check("no command's control twice on the screen (%d)" % doubled.size(), doubled.is_empty())


# -- start a model ----------------------------------------------------------------


func _start_model() -> void:
	var bar: ModelBar = _main.get("_bar")
	var tabs: Control = bar.get("tabs")
	var plus: Control = null
	if _walk == "full" and tabs != null and tabs.is_visible_in_tree():
		plus = (tabs.call("controls_by_name") as Dictionary).get("doc_new")
	if plus != null and plus.is_visible_in_tree():
		await _click(plus.get_global_rect().get_center())
	else:
		_shell.run("new")
	await _frames(20)
	# New's question (a BwDialog): Start new without saving, its danger answer.
	var ask: BwDialog = bar.get("_confirm_new")
	if ask != null:
		await _shot("start_asks")
		ask.extra_button().pressed.emit()
		await _frames(10)
	for _i: int in 600:
		if _model_parts() == 0:
			break
		await process_frame
	await _settle()
	_check("a new model: the baseplate is empty (%d parts)" % _model_parts(), _model_parts() == 0)
	_placed.clear()
	await _shot("new_model")


# -- find and place 20 parts ------------------------------------------------------


func _place_parts() -> void:
	var floor: FloorLayer = _main.get("_floor")
	var middle: Vector3 = floor.area.get_center() if floor != null else Vector3.ZERO
	var span := Vector3(5 * 80.0, 60.0, 4 * 80.0)
	_camera.frame(AABB(middle - span * 0.5, span))
	await _settle()
	var layer: Node = _main.get("_simple")
	var began: int = Time.get_ticks_msec()
	for n: int in PARTS.size():
		var at3: Vector3 = middle + Vector3(-160.0 + (n % 5) * 80.0, 0.0, -120.0 + (n / 5) * 80.0)
		if _walk == "simple":
			# Simple's own plate, smaller than Full's.
			at3 = middle + Vector3(-100.0 + (n % 5) * 50.0, 24.0, -75.0 + (n / 5) * 50.0)
		var at: Vector2 = _camera.unproject_position(at3)
		var before: Array = _ids()
		if _walk == "simple":
			layer.call("_on_swatch", [4, 1, 14, 2, 15][n % 5])
			layer.call("_take", PARTS[n])
			if n == 0:
				await _shot("simple_takes_a_part")
			layer.call("_drop_from_tray", at, at)
			await _frames(4)
			layer.call("reset", false)
		else:
			var taken: bool = await _take(PARTS[n])
			if not taken:
				_check("found %s" % PARTS[n], false)
				continue
			await _move(at + Vector2(-30, -20))
			await _move(at)
			await _frames(6)
			if n == 0:
				await _shot("first_part_aimed")
			# The seat: the snap (FeelAudio) and the settle (BuildFeel) on the
			# same event, in the frame the part goes on (buildsound, ngint).
			var audio: Variant = _main.get("_feel_audio")
			var feel: Variant = _builder.get("feel")
			var played_was: int = (audio.get("played") as Array).size() if audio != null else 0
			var settles_was: int = int(feel.get("settles")) if feel != null else 0
			var seat_frames: Array = []
			var hear := func(event: StringName, _detail: Dictionary) -> void:
				if event == FeelEvents.SEAT:
					seat_frames.append(Engine.get_process_frames())
			FeelEvents.hub().fired.connect(hear)
			await _click_whole(at)
			FeelEvents.hub().fired.disconnect(hear)
			if n == 0 and _walk == "full":
				var played: Array = (audio.get("played") as Array) if audio != null else []
				var snapped: Array = played.slice(played_was) if played.size() > played_was else []
				var same_frame: bool = not seat_frames.is_empty() and not snapped.is_empty() \
					and int(snapped[0][3]) == int(seat_frames[0])
				_check("a seat settles and snaps at once: %d settle, sound %s in the seat's frame %s"
					% [int(feel.get("settles")) - settles_was if feel != null else -1,
					str(snapped[0][0]) if not snapped.is_empty() else "none", str(seat_frames)],
					feel != null and int(feel.get("settles")) == settles_was + 1 and same_frame)
		for _i: int in 120:
			if _ids().size() > before.size():
				break
			await process_frame
		var now: Array = _ids()
		for id: int in now:
			if not before.has(id):
				_placed.append(id)
		if n == 9:
			await _shot("ten_parts")
	if _walk != "simple":
		await _key(KEY_ESCAPE)
	await _settle()
	print("  measure place_twenty_s %.1f" % ((Time.get_ticks_msec() - began) / 1000.0))
	_check("twenty parts found and put down (%d)" % _placed.size(), _placed.size() >= 20)
	await _shot("twenty_parts")


## [param number] into hand as a person takes it: the parts browser's search
## and its tile in Full, the phone's Parts sheet's choice.
func _take(number: String) -> bool:
	if _walk == "phone":
		_main.call("_on_part_chosen", number)
		await _frames(6)
		return _builder.held_part == number or not _builder.held_part.is_empty()
	var dock: Control = _main.call("parts_dock")
	if dock == null:
		return false
	var field: Control = (dock.call("controls_by_name") as Dictionary).get("parts_search")
	if field == null:
		return false
	await _click(field.get_global_rect().get_center())
	await _key(KEY_A, true)
	await _type(number)
	await create_timer(0.3).timeout
	var first: Variant = null
	for _i: int in 180:
		for cell: Variant in dock.call("grid").call("visible_cells"):
			if cell.info != null and (cell.info.id == number
					or (first == null and str(cell.info.id).begins_with(number))):
				first = cell
		if first != null:
			break
		await process_frame
	if first == null:
		return false
	await _click((first as Control).get_global_rect().get_center())
	for _i: int in 600:
		if not _builder.held_part.is_empty():
			break
		await process_frame
	await _frames(10)
	return not _builder.held_part.is_empty()


# -- select and move -------------------------------------------------------------


func _select_and_move() -> void:
	if _placed.is_empty():
		_check("a part to select", false)
		return
	_part = _placed[_placed.size() / 2]
	var at: Vector2 = _point_of(_part)
	await _click(at)
	await _settle()
	if _walk == "simple" and not _builder.selection.has(_part):
		# Simple chooses by its own list (acts_on), not the builder's selection.
		pass
	_check("a click on a part selects it", _chosen().has(_part))
	if _walk == "full" and not _fold_checked:
		# The card's swatches alone: the colour grid folded under it until
		# asked (the first walk; the bar's Colour opens it, and it stays so).
		_fold_checked = true
		# Every colour is in a popover by All (studioshell aaabdda62), the column none.
		var grid: Control = (_main.get("_bin") as Node).get("colours")
		var folded: bool = grid == null or not grid.is_visible_in_tree()
		_check("one set of colours beside the selection: the grid not in the column under the card's swatches",
			folded)
	await _shot("selected")
	var was: Vector3 = _origin(_part)
	var to: Vector2 = at + Vector2(90, 0)
	await _button(MOUSE_BUTTON_LEFT, true, at)
	for k: int in 12:
		await _move(at.lerp(to, float(k + 1) / 12.0), MOUSE_BUTTON_MASK_LEFT)
	await _frames(4)
	await _shot("dragging")
	await _button(MOUSE_BUTTON_LEFT, false, to)
	await _settle()
	_check("dragged, it moved (%s to %s)" % [was.round(), _origin(_part).round()],
		_origin(_part).distance_to(was) > 1.0)
	await _shot("moved")


# -- turn and colour by the bar, the ring and the keys ---------------------------


## Where the selection's acts are, now that no bar floats beside it (studio2):
## Simple's in the tool bar, Full's in the inspector; on a phone, its own
## sheet (null here).
func _the_bar() -> Control:
	var frame: Node = _main.get("_frame")
	if frame == null or _walk == "phone":
		return null
	if _walk == "simple":
		return frame.get("tool_bar")
	return frame.get("inspector")


## Its controls by the old bar's names ("selection_" and the command).
func _bar_buttons(bar: Control) -> Dictionary:
	var out: Dictionary = {}
	if bar == null:
		return out
	for key: Variant in (bar.call("controls_by_name") as Dictionary).keys():
		var named: String = str(key)
		for prefix: String in ["simple_tool_", "inspect_"]:
			if named.begins_with(prefix):
				out["selection_" + named.trim_prefix(prefix)] = (bar.call("controls_by_name") as Dictionary)[key]
	return out


func _by_the_bar() -> void:
	if _part == 0:
		return
	if not _chosen().has(_part):
		await _click(_point_of(_part))
		await _settle()
	var bar: Control = _the_bar()
	var buttons: Dictionary = _bar_buttons(bar)
	if _walk != "phone":
		_check("the selection's acts are in the frame (%s)" % str(buttons.keys()), not buttons.is_empty())
	if _walk == "phone":
		var twice: Array = []
		for item: Array in Commands.PHONE_BAR:
			if buttons.has("selection_" + str(item[1])) or (str(item[0]) == "colour"
					and buttons.has("selection_find_colour")):
				twice.append(str(item[0]))
		_check("nothing on the phone's bar at the selection that the row along the foot has (%s)" % str(twice),
			twice.is_empty())
	var turn: Control = buttons.get("selection_rotate_held")
	if turn != null:
		var basis: Basis = _basis(_part)
		await _click(turn.get_global_rect().get_center())
		await _settle()
		_check("the bar's Turn turns it", not _basis(_part).is_equal_approx(basis))
	var colour: Control = buttons.get("selection_find_colour")
	if colour != null:
		var was: int = _colour(_part)
		await _click(colour.get_global_rect().get_center())
		await _settle()
		await _shot("bar_colour")
		_report_columns("after the bar's Colour")
		var word: String = "yellow" if was == 1 else "blue"
		await _type(word)
		await _key(KEY_ENTER)
		await _settle()
		_check("the bar's Colour, then \"%s\" and Enter, paints it (%d to %d)" % [word, was, _colour(_part)],
			_colour(_part) != was)
		await _key(KEY_ESCAPE)
		await _settle()
	await _shot("after_the_bar")


func _by_the_ring() -> void:
	if _part == 0:
		return
	if _walk == "phone":
		print("  (the phone's ring is a finger's long press: radial_menu_phone's)")
		return
	_main.call("_make_radial")
	await _frames(4)
	var ring: Variant = _main.call("radial_menu")
	if ring == null:
		_check("the ring is made", false)
		return
	var at: Vector2 = _point_of(_part)
	await _move(at)
	await _button(MOUSE_BUTTON_RIGHT, true, at)
	var shown: bool = await _until(func() -> bool: return bool(ring.call("is_shown")), 160)
	_check("a held right button opens the ring", shown)
	if not shown:
		await _button(MOUSE_BUTTON_RIGHT, false, at)
		return
	await _shot("ring")
	var where: Vector2 = at
	var to: Vector2 = ring.call("item_point", ">colour")
	if to.x >= 0.0:
		await _glide(where, to, MOUSE_BUTTON_MASK_RIGHT)
		where = to
		await _until(func() -> bool: return int((ring.call("state") as Dictionary)["depth"]) >= 1, 90)
		await _frames(6)
		await _shot("ring_colours")
		var was: int = _colour(_part)
		var chose: Vector2 = Vector2(-1, -1)
		for code: int in [14, 2, 15, 25, 70, 0, 4, 1]:
			if code == was:
				continue
			chose = ring.call("item_point", "colour:%d" % code)
			if chose.x >= 0.0:
				break
		if chose.x >= 0.0:
			await _glide(where, chose, MOUSE_BUTTON_MASK_RIGHT)
			where = chose
		await _button(MOUSE_BUTTON_RIGHT, false, where)
		await _settle()
		_check("the ring's Colour paints it (%d to %d)" % [was, _colour(_part)], _colour(_part) != was)
	else:
		await _button(MOUSE_BUTTON_RIGHT, false, where)
		_check("the ring has Colour", false)
	# Turn, the ring's top.
	at = _point_of(_part)
	await _move(at)
	await _button(MOUSE_BUTTON_RIGHT, true, at)
	if await _until(func() -> bool: return bool(ring.call("is_shown")), 160):
		var turn: Vector2 = ring.call("item_point", "rotate_held")
		var basis: Basis = _basis(_part)
		# Delete lit on the way, for its hint under the ring: said once, not
		# "Delete Delete" (the lead, 12-06).
		var gone: Vector2 = ring.call("item_point", "delete")
		if gone.x >= 0.0:
			await _glide(at, gone, MOUSE_BUTTON_MASK_RIGHT)
			await _frames(6)
			await _shot("ring_delete_lit")
			var lit: String = str((ring.call("state") as Dictionary).get("lit", ""))
			_check("the ring's hint for Delete says it once (lit %s, its key beside it \"%s\")"
				% [lit, BwRadialMenu.key_beside("Delete", _shell.key_words("delete"))],
				lit == "delete" and BwRadialMenu.key_beside("Delete", _shell.key_words("delete")).is_empty())
			await _glide(gone, at, MOUSE_BUTTON_MASK_RIGHT)
		if turn.x >= 0.0:
			await _glide(at, turn, MOUSE_BUTTON_MASK_RIGHT)
			await _button(MOUSE_BUTTON_RIGHT, false, turn)
		else:
			await _button(MOUSE_BUTTON_RIGHT, false, at)
		await _settle()
		_check("the ring's Turn turns it", not _basis(_part).is_equal_approx(basis))
	else:
		await _button(MOUSE_BUTTON_RIGHT, false, at)
	await _shot("after_the_ring")


func _by_the_keys() -> void:
	if _part == 0 or _walk == "phone":
		return
	if not _chosen().has(_part):
		await _click(_point_of(_part))
		await _settle()
	var basis: Basis = _basis(_part)
	await _key(KEY_R)
	await _settle()
	_check("R turns it (%s)" % _shell.key_words("rotate_held"), not _basis(_part).is_equal_approx(basis))
	var was: int = _colour(_part)
	# Shift+5: the fifth favourite colour, Red out of the box. Simple keeps
	# the registry's Simple keys alone, its colours on its own row.
	await _key(KEY_5, false, true)
	await _settle()
	if _walk != "simple":
		_check("Shift+5 paints it (%d to %d)" % [was, _colour(_part)], _colour(_part) != was or was == 4)
	await _shot("after_the_keys")


# -- replace ------------------------------------------------------------------------


## Replace… on the selection: what could stand in its place listed in the parts
## browser, a click on one swapping it (Full's frame).
func _replace() -> void:
	if _walk != "full" or _part == 0:
		return
	if not _chosen().has(_part):
		await _click(_point_of(_part))
		await _settle()
	var was: String = _world.get_brick(_part).part_id if _world.get_brick(_part) != null else ""
	var count: int = _model_parts()
	_shell.run("replace")
	await _settle()
	var dock: Control = _main.call("parts_dock")
	var first: Variant = null
	for _i: int in 300:
		for cell: Variant in dock.call("grid").call("visible_cells"):
			if cell.info != null and str(cell.info.id) != was:
				first = cell
				break
		if first != null:
			break
		await process_frame
	await _shot("replace_lists")
	_check("Replace… lists what could stand in its place in the parts browser (%s)" % str(dock.get("_place")),
		first != null and str(dock.get("_place")) == "Like this")
	if first == null:
		return
	var chosen: String = str(first.info.id)
	await _click((first as Control).get_global_rect().get_center())
	await _settle()
	var now: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == chosen:
			now.append(brick.id)
	_check("a click on one swaps the part for it (%s for %s, %d parts as before)" % [chosen, was, _model_parts()],
		not now.is_empty() and _model_parts() == count)
	if not now.is_empty():
		_part = int(now[0])
	await _shot("replaced")
	dock.call("show_place", "All")
	await _settle()


# -- a hinge ----------------------------------------------------------------------


func _hinge() -> void:
	if _walk == "simple":
		print("  (Simple has no hinge on its bar: Full's)")
		return
	var floor: FloorLayer = _main.get("_floor")
	var middle: Vector3 = floor.area.get_center() if floor != null else Vector3.ZERO
	# Held up off the baseplate on a column, so its swing hits nothing.
	var base: Transform3D = Transform3D(Basis.IDENTITY, middle + Vector3(260.0, 0.0, 0.0))
	for k: int in 4:
		var block := Transform3D(Basis.IDENTITY, middle + Vector3(260.0, 24.0 * (k + 1), 0.0))
		var column: int = _world.add_brick("3005", 71, block)
		_builder.register(column, "3005", block)
	base.origin.y += 24.0 * 4 + 24.0
	var lower: int = _world.add_brick("3937", 71, base)
	_builder.register(lower, "3937", base)
	var upper: int = _world.add_brick("3938", 14, base)
	_builder.register(upper, "3938", base)
	await _settle()
	await _click(_point_of(upper))
	await _settle()
	if not _chosen().has(upper):
		_builder.select_brick(upper, false)
		await _settle()
	var buttons: Dictionary = _bar_buttons(_the_bar())
	var swing: Control = buttons.get("selection_swing")
	var basis: Basis = _basis(upper)
	if swing != null:
		await _click(swing.get_global_rect().get_center())
	else:
		await _key(KEY_J)
	await _settle()
	_check("the bar's Hinge swings the top half (%s)" % ("by its button" if swing != null else "by J"),
		not _basis(upper).is_equal_approx(basis))
	await _shot("hinge")


# -- steps ------------------------------------------------------------------------


func _steps() -> void:
	var frame: Node = _main.get("_frame")
	var button: Control = null
	if frame != null and _walk == "full":
		button = (frame.get("tool_bar").call("controls_by_name") as Dictionary).get("tool_timeline")
	if button != null and button.is_visible_in_tree():
		await _click(button.get_global_rect().get_center())
	else:
		_shell.run("timeline")
	await _settle()
	await _frames(20)
	await _shot("steps")
	_report_columns("with the steps open")
	if button != null and button.is_visible_in_tree():
		await _click(button.get_global_rect().get_center())
	else:
		_shell.run("timeline")
	await _settle()


# -- save and open it again --------------------------------------------------------


func _save_and_open() -> void:
	var count: int = _model_parts()
	var name: String = "ngint %s" % _tag
	await _key(KEY_S, true)
	await _frames(30)
	await _shot("save_asks")
	await _type(name)
	await _key(KEY_ENTER)
	var path: String = ModelStore.SAVE_DIR + name + ".ldr"
	for _i: int in 600:
		if FileAccess.file_exists(path):
			break
		await process_frame
	await _settle()
	_check("Ctrl+S, a name and Enter save it (%s)" % path, FileAccess.file_exists(path))
	await _shot("saved")
	if not FileAccess.file_exists(path):
		return
	_shell.run("new")
	await _frames(20)
	var bar: ModelBar = _main.get("_bar")
	var ask: BwDialog = bar.get("_confirm_new")
	if ask != null:
		_check("a saved model starts a new one without asking", false)
		ask.extra_button().pressed.emit()
	for _i: int in 300:
		if _model_parts() == 0:
			break
		await process_frame
	# As a person's open of a saved model goes (StudioStart's open_saved): asked
	# over the tab shown, which goes beside it unless the tab is untouched, then
	# the bar's open into the tab shown. Not the store's own open of a document
	# kept from the start, which landed in the hidden car (EDIT TRIPWIRE).
	if await bar.ask_to_replace("“%s”" % name):
		var placed: int = await bar.open_with_progress(path)
		if placed >= 0:
			bar.opened.emit(placed)
	for _i: int in 900:
		if _model_parts() >= count:
			break
		await process_frame
	await _settle()
	_check("opened again, every part is back (%d of %d)" % [_model_parts(), count], _model_parts() == count)
	await _shot("opened_again")


# -- share --------------------------------------------------------------------------


func _share() -> void:
	var bar: ModelBar = _main.get("_bar")
	var button: Control = bar.get("share_button")
	if _walk == "full" and button != null and button.is_visible_in_tree():
		await _click(button.get_global_rect().get_center())
	else:
		_shell.run("share")
	await _settle()
	await _frames(30)
	await _shot("share")
	await _key(KEY_ESCAPE)
	await _settle()
	await _shot("after_share")


# -- what is on the screen -------------------------------------------------------------


## The visible columns and panels at the window's edges, by name: what a seam
## shows as (an old column back in sight after a press).
func _report_columns(when: String) -> void:
	var shown: Array = []
	for named: String in ["_bin_dock", "_props_dock", "_side", "_parts_slot", "_bin"]:
		var control: Control = _main.get(named) as Control
		if control != null and control.is_visible_in_tree():
			var rect: Rect2 = control.get_global_rect()
			shown.append("%s %dx%d@%d" % [named, rect.size.x, rect.size.y, rect.position.x])
	print("    in sight %s: %s" % [when, ", ".join(shown)])


# -- helpers ----------------------------------------------------------------------------


func _model_parts() -> int:
	return _world.brick_count() - _store.scenery.size()


func _ids() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		out.append(brick.id)
	return out


func _chosen() -> Array:
	if _walk == "simple":
		var layer: Node = _main.get("_simple")
		if layer != null:
			return layer.call("acts_on")
	return _builder.selection.keys()


func _origin(id: int) -> Vector3:
	var brick: BrickWorld.Brick = _world.get_brick(id)
	return brick.transform.origin if brick != null else Vector3.INF


func _basis(id: int) -> Basis:
	var brick: BrickWorld.Brick = _world.get_brick(id)
	return brick.transform.basis if brick != null else Basis()


func _colour(id: int) -> int:
	var brick: BrickWorld.Brick = _world.get_brick(id)
	return brick.color_code if brick != null else -1


func _point_of(id: int) -> Vector2:
	var brick: BrickWorld.Brick = _world.get_brick(id)
	if brick == null:
		return Vector2.ZERO
	var library: PartLibrary = _main.get("_library")
	var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
	var middle: Vector3 = (brick.transform * info.bounds).get_center() if info != null else brick.transform.origin
	return _camera.unproject_position(middle)


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _move(at: Vector2, mask: int = 0) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _as_event(at)
	motion.global_position = motion.position
	motion.relative = motion.position - _as_event(_mouse_at)
	motion.button_mask = mask
	Input.parse_input_event(motion)
	_mouse_at = at
	await _frames(2)


func _glide(from: Vector2, to: Vector2, mask: int) -> void:
	for k: int in 6:
		await _move(from.lerp(to, float(k + 1) / 6.0), mask)
	await _frames(2)


func _button(index: MouseButton, down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = down
	event.position = _as_event(at).floor()
	event.global_position = event.position
	event.button_mask = (1 << (index - 1)) if down else 0
	Input.parse_input_event(event)
	await _frames(2)


func _click(at: Vector2) -> void:
	await _move(at)
	await _click_whole(at)


func _click_whole(at: Vector2) -> void:
	await _button(MOUSE_BUTTON_LEFT, true, at)
	await _button(MOUSE_BUTTON_LEFT, false, at)
	await _frames(3)


func _type(text: String) -> void:
	for k: int in text.length():
		var c: String = text[k]
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = OS.find_keycode_from_string(c.to_upper()) if c != " " else KEY_SPACE
			event.unicode = c.unicode_at(0)
			event.pressed = down
			Input.parse_input_event(event)
			await process_frame
	await _frames(3)


func _key(code: Key, command: bool = false, shift: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.ctrl_pressed = command
		event.shift_pressed = shift
		Input.parse_input_event(event)
		await process_frame
	await _frames(3)


func _until(done: Callable, most: int = 600) -> bool:
	var ends: int = Time.get_ticks_msec() + most * 10
	var frames: int = 0
	while frames < most or Time.get_ticks_msec() < ends:
		if done.call():
			return true
		await process_frame
		frames += 1
	return bool(done.call())


func _settle() -> void:
	await _frames(12)
	await create_timer(SideDock.SLIDE_SECONDS + 0.15).timeout
	await _frames(6)


func _frames(count: int) -> void:
	for _i: int in count:
		await process_frame


func _shot(what: String) -> void:
	_n += 1
	if DisplayServer.get_name() == "headless":
		return
	await _frames(4)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(_out.path_join("%s_%02d_%s.png" % [_tag, _n, what]))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


func _finish() -> void:
	print("")
	print("ngint walk: %s" % ("every check passed" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)
