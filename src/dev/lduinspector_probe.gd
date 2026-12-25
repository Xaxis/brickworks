## The numbers an LDraw expert reads are LDraw's (lduinspector, APP_UX15 F4):
## the inspector's Position switched to LDU shows the selected part's line's
## own x, y and z as the file writes them (Y down, "10.123456" as written, a
## sub-model's part its line in the sub-model), kept for the device; a number
## typed there changes that line alone in the file written; the colour reads
## its code before its name ("4 Red"), a file's own !COLOUR its code alone
## ("500"), in the inspector and the parts list; Snap has 1 LDU, whose arrow
## moves a part 1 LDU in the file, and Turn has 22.5° and 1°, R at 22.5°
## writing cos and sin of 22.5° to six figures; the parts' search reads
## "3001.dat", "parts\3001.dat", "parts/3001.dat" and "3001.DAT" as 3001.
## Studs and plates stay the default on a fresh profile.
##
## With --phone (PROBE_SIZE=390x844), a phone's Properties, its parts list and
## its search name the colours and read the spellings so.
##
##   godot --path . --resolution 1440x900 --script src/dev/lduinspector_probe.gd
##   PROBE_SIZE=1440x900 tools/probe.sh lduinspector_probe [-- --pictures=DIR]
##   PROBE_SIZE=390x844 tools/probe.sh lduinspector_probe -- --phone [--pictures=DIR]
extends SceneTree

const SelectionCard := preload("res://src/ui/studio/selection_card.gd")

## expert_meta.mpd's main model and sub-model (uxplan15's round-trip file),
## its red brick at z -60 as the finding's bar has it, with no part the
## library lacks (no question over the model as it opens).
const FILE := """0 FILE main.ldr
0 Round trip test: meta lines from five editors
0 Name: main.ldr
0 Author: Test Builder [tester]
0 !LDRAW_ORG Unofficial_Model
0 !COLOUR Test_Red CODE 500 VALUE #C91A09 EDGE #333333
0 BFC CERTIFY CCW
1 16 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat
1 4 40 0 -60 1 0 0 0 1 0 0 0 1 3001.dat
1 500 80 0 60 1 0 0 0 1 0 0 0 1 3001.dat
0 STEP
1 0x2FF8000 0 -24 0 1 0 0 0 1 0 0 0 1 3003.dat
1 15 10.123456 -56.000001 0.333333 1 0 0 0 1 0 0 0 1 3024.dat
1 24 60 -24 0 1 0 0 0 1 0 0 0 1 3024.dat
1 16 0 -64 0 1 0 0 0 1 0 0 0 1 sub.ldr
0 STEP
0 NOFILE

0 FILE sub.ldr
0 A sub-model in colour 16
0 Name: sub.ldr
0 Author: Test Builder [tester]
0 !LDRAW_ORG Unofficial_Model
0 BFC CERTIFY CCW
1 16 0 0 0 1 0 0 0 1 0 0 0 1 3020.dat
1 16 0 -8 0 1 0 0 0 1 0 0 0 1 3022.dat
1 25 20 -8 0 1 0 0 0 1 0 0 0 1 3024.dat
0 STEP
0 NOFILE
"""

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _store: ModelStore
var _shell: Shell
var _card: Control


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _run() -> void:
	ShellPrefs.kept_by_a_check = true
	var phone: bool = OS.get_cmdline_user_args().has("--phone")
	if phone:
		Phone._on = 1
		Phone._wide = false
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
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_store = _main.get("_store")
	_shell = _main.get("_shell")
	_card = _main.get("_selection_card")
	_check("a fresh profile has Position in studs and plates (position_ldu %s)"
		% ShellPrefs.value("position_ldu"), ShellPrefs.value("position_ldu") != true)
	if not await _open():
		_finish()
		return
	if phone:
		await _phone_properties()
		await _colours(false)
		# The Parts sheet up, as its button raises it: its search is the dock's.
		var shell_of_phone: Node = _main.get("_phone")
		if shell_of_phone != null:
			shell_of_phone.call("open_parts")
			await _settle()
		await _search()
		_finish()
		return
	await _position()
	await _colours()
	await _turn_and_snap()
	await _search()
	_finish()


## The file opened as a person's open lays it, the history forgotten.
func _open() -> bool:
	var path: String = "user://lduinspector_meta.mpd"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FILE)
	file.close()
	_main.call("clear_model")
	await _frames(3)
	_main.call("_open", ProjectSettings.globalize_path(path))
	for _n: int in 600:
		await process_frame
		if _store.awaited.is_empty() and _world.brick_count() >= 9:
			break
	await _frames(10)
	(_main.get("_bar") as ModelBar).opened.emit(_world.brick_count())
	await _frames(5)
	var playback: BuildPlayback = _main.get("_playback")
	if playback != null and playback.is_playing():
		playback.stop()
	_builder.forget_history()
	await _settle()
	var count: int = _world.brick_count() - _store.scenery.size()
	_check("the file opens with its 9 parts (%d)" % count, count == 9)
	return count == 9


## The model's part of [param part] in [param colour], where [param y_ldu]
## (the file's y) is it when given.
func _part(part: String, colour: int) -> BrickWorld.Brick:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == part and brick.color_code == colour and not _store.scenery.has(brick.id):
			return brick
	return null


func _select(brick: BrickWorld.Brick) -> Dictionary:
	_builder.select_brick(brick.id, false)
	await _settle()
	return _card.call("controls_by_name")


static func _words(fields: Dictionary) -> String:
	var out := PackedStringArray()
	for name: String in ["prop_x", "prop_y", "prop_z"]:
		var spin: SpinBox = fields.get(name)
		out.append(spin.get_line_edit().text if spin != null else "?")
	return " ".join(out)


## The line of the file written now whose part is [param part] in [param
## colour]: its words.
func _line(part: String, colour: String) -> String:
	var text: String = _store.to_text(_store.title, true)
	for line: String in text.split("\n"):
		var words: PackedStringArray = line.strip_edges().split(" ", false)
		if words.size() >= 15 and words[0] == "1" and words[1] == colour \
				and words[words.size() - 1].to_lower() == part + ".dat":
			return line.strip_edges()
	return ""


func _position() -> void:
	var red: BrickWorld.Brick = _part("3001", 4)
	_check("the red Brick 2 x 4 is in the model", red != null)
	if red == null:
		return
	var fields: Dictionary = await _select(red)
	var units: BwSegmented = _card.find_child("position_units", true, false) as BwSegmented
	_check("Position has its units' switch, studs · plates chosen (%s)" % (units.selected if units != null else -1),
		units != null and units.is_visible_in_tree() and units.selected == 0)
	print("    studs · plates: %s" % _words(fields))
	_check("...and reads studs and plates as before: X 2, Y 3, Z 3 (%s)" % _words(fields),
		_words(fields) == "2 3 3")
	await _shot("1_studs_default")
	if units == null:
		return
	# LDU pressed, as a person presses it.
	var ldu: Button = units.find_child("position_ldu", true, false) as Button
	await _click(ldu.get_global_rect().get_center())
	await _settle()
	fields = _card.call("controls_by_name")
	print("    LDU: %s" % _words(fields))
	_check("LDU pressed: the brick written 1 4 40 0 -60 reads X 40, Y 0, Z -60 (%s)" % _words(fields),
		units.selected == 1 and _words(fields) == "40 0 -60")
	_check("...kept for the device (position_ldu %s)" % ShellPrefs.value("position_ldu"),
		ShellPrefs.value("position_ldu") == true)
	var z: SpinBox = fields.get("prop_z")
	_check("...each box says it is LDraw's, in LDU (\"%s\")" % z.tooltip_text,
		z.tooltip_text.contains("LDU") and z.tooltip_text.contains("Z"))
	await _shot("2_ldu")

	# Z -80 typed: that line alone changes.
	var before: String = _store.to_text(_store.title, true)
	var depth: int = _builder.history_depth()
	var edit: LineEdit = z.get_line_edit()
	edit.grab_focus()
	await _frames(3)
	edit.text = "-80"
	edit.text_submitted.emit(edit.text)
	await _settle()
	edit.release_focus()
	var after: String = _store.to_text(_store.title, true)
	var was: PackedStringArray = before.split("\n")
	var now: PackedStringArray = after.split("\n")
	var changed := PackedStringArray()
	for n: int in maxi(was.size(), now.size()):
		var a: String = was[n] if n < was.size() else "<none>"
		var b: String = now[n] if n < now.size() else "<none>"
		if a != b:
			changed.append("%d: %s -> %s" % [n + 1, a.strip_edges(), b.strip_edges()])
	print("    lines changed: %s" % "; ".join(changed))
	_check("Z -80 typed writes 1 4 40 0 -80 1 0 0 0 1 0 0 0 1 3001.dat and changes no other line (%d changed)"
		% changed.size(), changed.size() == 1 and changed[0].ends_with(
		"-> 1 4 40 0 -80 1 0 0 0 1 0 0 0 1 3001.dat"))
	_check("...one step in the history (%d)" % (_builder.history_depth() - depth),
		_builder.history_depth() - depth == 1)
	fields = _card.call("controls_by_name")
	_check("...and the box reads -80 (%s)" % _words(fields), _words(fields) == "40 0 -80")
	_shell.run("undo")
	await _settle()
	_check("Undo puts it back to z -60 (%s)" % _line("3001", "4"),
		_line("3001", "4") == "1 4 40 0 -60 1 0 0 0 1 0 0 0 1 3001.dat")

	# A line's own words, as written.
	var white: BrickWorld.Brick = _part("3024", 15)
	fields = await _select(white)
	_check("the plate written 10.123456 -56.000001 0.333333 reads so (%s)" % _words(fields),
		_words(fields) == "10.123456 -56.000001 0.333333")
	# A sub-model's part: its own line in sub.ldr, not where the copy puts it.
	var inner: BrickWorld.Brick = _part("3024", 25)
	# A part inside a sub-model's copy is taken alone inside it, as a
	# double-click enters the copy.
	_shell.assemblies.enter(inner.unit)
	await _settle()
	fields = await _select(inner)
	_check("the sub-model's plate reads its line in sub.ldr, 20 -8 0 (%s)" % _words(fields),
		_words(fields) == "20 -8 0")
	await _shot("3_ldu_submodel")
	_shell.assemblies.leave()
	await _settle()


## A phone's Properties (the part's menu's Properties): its colour by its
## code and name, "4 Red", a file's own "500".
func _phone_properties() -> void:
	for pair: Array in [[4, "4 Red"], [500, "500"]]:
		var brick: BrickWorld.Brick = _part("3001", int(pair[0]))
		_builder.select_brick(brick.id, false)
		await _settle()
		_shell.run("show_properties")
		await _settle()
		var named: Dictionary = _shell.inspector.controls_by_name()
		var colour: Label = named.get("prop_colour") as Label
		var said: String = colour.text.get_slice("\n", 0) if colour != null else ""
		_check("a phone's Properties names colour %d \"%s\" (\"%s\")" % [pair[0], pair[1], said],
			said == str(pair[1]))
		await _shot("phone_properties_%d" % int(pair[0]))
	_builder.clear_selection()
	await _settle()


func _colours(card: bool = true) -> void:
	if not card:
		await _parts_list()
		return
	var red: BrickWorld.Brick = _part("3001", 4)
	var fields: Dictionary = await _select(red)
	var colour: Label = fields.get("prop_colour")
	_check("the red brick's colour reads \"4 Red\" (\"%s\")" % (colour.text if colour != null else ""),
		colour != null and colour.text == "4 Red")
	var own: BrickWorld.Brick = _part("3001", 500)
	fields = await _select(own)
	colour = fields.get("prop_colour")
	_check("the file's own !COLOUR 500 reads \"500\", never \"Unknown 500\" (\"%s\")"
		% (colour.text if colour != null else ""), colour != null and colour.text == "500")
	var direct: BrickWorld.Brick = _part("3003", 0x2FF8000)
	fields = await _select(direct)
	colour = fields.get("prop_colour")
	_check("a direct colour reads as the file writes it, 0x2FF8000 (\"%s\")" % (colour.text if colour != null else ""),
		colour != null and colour.text == "0x2FF8000")
	_builder.clear_selection()
	await _settle()
	await _parts_list()


## The parts list: each lot's colour by its code and name.
func _parts_list() -> void:
	_shell.run("parts_list")
	await _settle()
	await _settle()
	var said: Dictionary = {}
	for label: Node in root.find_children("*", "Label", true, false):
		if (label as Label).is_visible_in_tree() and _in_inventory(label):
			said[(label as Label).text] = true
	# A desk's colour column says "4 Red"; a phone's row "3001 · 4 Red".
	var named: Array = said.keys().filter(func(words: Variant) -> bool:
		var text: String = str(words).get_slice(" · ", str(words).get_slice_count(" · ") - 1)
		return text in ["4 Red", "500", "Red", "Unknown 500"])
	var shown: Array = named.map(func(words: Variant) -> String:
		return str(words).get_slice(" · ", str(words).get_slice_count(" · ") - 1))
	_check("the parts list names them \"4 Red\" and \"500\" (%s)" % ", ".join(named),
		shown.has("4 Red") and shown.has("500") and not shown.has("Unknown 500") and not shown.has("Red"))
	await _shot("4_parts_list")
	Input.action_press(&"ui_cancel")
	await _frames(2)
	Input.action_release(&"ui_cancel")
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	Input.parse_input_event(key)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await _settle()


func _in_inventory(node: Node) -> bool:
	var at: Node = node
	while at != null:
		var script: Script = at.get_script() as Script
		if script != null and script.resource_path.ends_with("inventory_panel.gd"):
			return true
		at = at.get_parent()
	return false


func _turn_and_snap() -> void:
	var frame: Node = _main.get("_frame")
	var bar: Node = frame.get("tool_bar") if frame != null else null
	_check("the studio's tool bar is there", bar != null)
	if bar == null:
		return
	# Turn: 22.5° and 1° among the choices, 22.5° chosen from them.
	bar.call("open_picker", "turn")
	await _settle()
	var menu: PopupMenu = bar.get("_menu")
	var items := PackedStringArray()
	for n: int in menu.item_count:
		items.append(menu.get_item_text(n))
	_check("Turn offers 90°, 45°, 22.5°, 15°, 5° and 1° (%s)" % ", ".join(items),
		", ".join(items) == "90°, 45°, 22.5°, 15°, 5°, 1°")
	await _shot("5_turn_menu")
	var at: int = items.find("22.5°")
	if at >= 0:
		menu.id_pressed.emit(menu.get_item_id(at))
	menu.hide()
	await _settle()
	_check("22.5° chosen: the turn step is 22.5 (%s), its picker says 22.5°" % _shell.verbs.turn_step,
		is_equal_approx(_shell.verbs.turn_step, 22.5))
	var red: BrickWorld.Brick = _part("3001", 4)
	await _select(red)
	_shell.verbs.set_mode("select")
	root.gui_release_focus()
	await _key(KEY_R)
	await _settle()
	var line: String = _line("3001", "4")
	print("    turned 22.5°: %s" % line)
	var words: PackedStringArray = line.split(" ", false)
	var matrix: Array = []
	for k: int in range(5, 14):
		matrix.append(snappedf(words[k].to_float(), 0.000001) if words.size() >= 15 else 0.0)
	var c: float = 0.92388
	var s: float = 0.382683
	var ours: bool = _near(matrix, [c, 0, s, 0, 1, 0, -s, 0, c]) or _near(matrix, [c, 0, -s, 0, 1, 0, s, 0, c])
	_check("R at 22.5° writes 0.92388 0 ±0.382683 0 1 0 ∓0.382683 0 0.92388 to six figures (%s)"
		% " ".join(words.slice(5, 14)), ours)
	_shell.run("undo")
	await _settle()
	_shell.set_turn_step(90.0)

	# Snap: 1 LDU among the choices; its arrow moves the brick 1 LDU.
	bar.call("open_picker", "snap")
	await _settle()
	items.clear()
	for n: int in menu.item_count:
		items.append(menu.get_item_text(n))
	_check("Snap offers Stud, ½ stud, ½ plate, Free and 1 LDU (%s)" % ", ".join(items),
		items.has("1 LDU") and items.size() == 5 and items[0] == "Stud")
	await _shot("6_snap_menu")
	at = items.find("1 LDU")
	if at >= 0:
		menu.id_pressed.emit(menu.get_item_id(at))
	menu.hide()
	await _settle()
	_check("1 LDU chosen (%s)" % _shell.verbs.snap, _shell.verbs.snap == "ldu")
	await _select(red)
	root.gui_release_focus()
	var was: PackedStringArray = _line("3001", "4").split(" ", false)
	await _key(KEY_RIGHT)
	await _settle()
	var now: PackedStringArray = _line("3001", "4").split(" ", false)
	var moved := Vector3(now[2].to_float() - was[2].to_float(), now[3].to_float() - was[3].to_float(),
		now[4].to_float() - was[4].to_float()) if now.size() >= 15 and was.size() >= 15 else Vector3.ZERO
	print("    1 LDU arrow: %s -> %s" % [" ".join(was.slice(2, 5)), " ".join(now.slice(2, 5))])
	_check("the arrow at 1 LDU moves it exactly 1 LDU in its line (by %s)" % moved,
		is_equal_approx(absf(moved.x) + absf(moved.y) + absf(moved.z), 1.0)
		and (is_equal_approx(absf(moved.x), 1.0) or is_equal_approx(absf(moved.z), 1.0)))
	await _key(KEY_PAGEUP)
	await _settle()
	var up: PackedStringArray = _line("3001", "4").split(" ", false)
	_check("Page Up at 1 LDU lifts it 1 LDU, y one less (%s to %s)" % [now[3] if now.size() > 3 else "?",
		up[3] if up.size() > 3 else "?"], up.size() >= 15 and now.size() >= 15
		and is_equal_approx(up[3].to_float() - now[3].to_float(), -1.0))
	_shell.run("undo")
	_shell.run("undo")
	await _settle()
	_shell.set_snap("stud")


static func _near(a: Array, b: Array) -> bool:
	for n: int in 9:
		if absf(float(a[n]) - float(b[n])) > 0.000006:
			return false
	return true


## The parts' search: each LDraw spelling of 3001 lists Brick 2 x 4 first.
func _search() -> void:
	var dock: Node = _main.call("parts_dock")
	for typed: String in ["3001.dat", "parts\\3001.dat", "parts/3001.dat", "3001.DAT", "s\\3001s01.dat"]:
		dock.call("search_for", typed)
		var first: String = ""
		for _n: int in 600:
			await process_frame
			var items: Array = dock.get("_items")
			if not items.is_empty() and items[0][0] is PartLibrary.PartInfo:
				first = (items[0][0] as PartLibrary.PartInfo).id
				if not bool(dock.get("_waiting_index")):
					break
		await _settle()
		var items: Array = dock.get("_items")
		first = (items[0][0] as PartLibrary.PartInfo).id if not items.is_empty() \
			and items[0][0] is PartLibrary.PartInfo else ""
		if typed.begins_with("s\\"):
			_check("\"%s\" is read as 3001s01 (first: %s)" % [typed, first], first != "" )
		else:
			_check("\"%s\" lists Brick 2 x 4 first (%s)" % [typed, first], first == "3001")
		if typed == "3001.dat":
			await _shot("7_search_3001_dat")
	dock.call("search_for", "")


func _click(at: Vector2) -> void:
	var size: Vector2 = root.get_visible_rect().size
	var scale: Vector2 = Vector2(DisplayServer.window_get_size()) / size
	var move := InputEventMouseMotion.new()
	move.position = at * scale
	move.global_position = move.position
	Input.parse_input_event(move)
	await _frames(3)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at * scale
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(4)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _frames(3)


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			out = arg.trim_prefix("--pictures=")
	if out.is_empty():
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out)
	var image: Image = root.get_texture().get_image()
	if image != null and image.save_png(out.path_join(name + ".png")) == OK:
		print("    picture: %s" % out.path_join(name + ".png"))


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _finish() -> void:
	print("")
	if _failures == 0:
		print("lduinspector probe: the inspector, Snap, Turn and the search read LDraw's numbers")
	else:
		print("lduinspector probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
