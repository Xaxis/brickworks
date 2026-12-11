## Keys: every tool has one, Studio's keys as a preset, and a key set in the
## keys sheet that outlives a restart (APP_UX A11).
##
##   tools/probe.sh keys_probe
##   godot --path . --resolution 1280x720 --script src/dev/keys_probe.gd
##   ... -- --shots=DIR    each step pictured there
##
## Every key is pressed as a person presses it, an input event to the
## window, and each check reads what the key did to the model, the view or
## the tool, so a key bound to nothing fails:
## - the app's own keys: each of the twelve tools by its key, and C with
##   nothing selected painting nothing;
## - by hand, under the studio's frame (handbuild_probe's, retired in reds18,
##   re-homed in reds19): R turns a selected bay of three where it stands, on
##   its studs, still selected, one undo back and four turns home; L locks a
##   part, the tool bar's Delete leaves it and says it is locked, Shift-L
##   unlocks it and Delete takes it; the tool bar's Snap at ½ stud snaps to
##   10 LDU and an arrow moves the selection half a stud, Stud 20 again;
##   Ctrl-H names the keys that show it again, H (the Pan tool) not one of
##   them; and View › Panels › Key strip shows the strip of keys over the
##   model's foot and hides it again;
## - Keys like BrickLink Studio, chosen in the keys sheet: Studio's own keys
##   (V, H, C, L, Ctrl-L, Ctrl-Shift-L, Ctrl-Shift-V, WASD, the arrows, Shift
##   and an arrow, Ctrl-G, Ctrl-U, Ctrl-T, Ctrl-0, Ctrl-= and -, Ctrl-F) each
##   doing what Studio's does;
## - Mecabricks' W, D and M, and LDCad's M, C, Z, V, H and Insert;
## - a key set in the sheet by clicking the Paint tool's key and pressing
##   Shift-B, which then takes the Paint tool; a key that is another's
##   refused with whose it is, and Tab refused;
## - and the app started again, in a run of its own on the same data folder:
##   Shift-B is still the Paint tool there.
##
## The data folder is the run's own (probe.sh gives one), where the keys are
## written as the app writes them; a run with no folder of its own does not
## write the person's, and says so.
extends SceneTree

var _failures: int = 0
var _main: Node
var _world: BrickWorld
var _builder: Builder
var _verbs: EditVerbs
var _camera: CadCamera
var _sheet: ControlsDialog
var _shots: String = ""
var _step: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var after_restart: bool = OS.get_cmdline_user_args().has("--after-restart")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
	# Written as the app writes them, in this run's own folder only.
	var own_folder: bool = _own_data_folder()
	ShellPrefs.kept_by_a_check = own_folder
	if not after_restart and DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	for _n: int in 600:
		await process_frame
		_world = _main.get("_world")
		if _world != null and _world.brick_count() > 1 and _main.get("_shell") != null:
			break
	if _world == null or _main.get("_shell") == null:
		print("  keys probe: SKIPPED — the window did not come up")
		quit(3)
		return
	_builder = _main.get("_builder")
	_verbs = _main.get("_verbs")
	_camera = _main.get("_camera")
	_sheet = _main.get("_controls")
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	await _frames(30)

	if after_restart:
		await _after_restart()
	else:
		var window := DisplayServer.window_get_size()
		print("  a %d x %d window" % [window.x, window.y])
		await _own_keys()
		await _by_hand()
		await _studio()
		await _mecabricks_and_ldcad()
		await _set_a_key()
		await _restart(own_folder)

	print("")
	if _failures == 0:
		print("keys probe: all checks passed")
	else:
		print("keys probe: %d check(s) FAILED" % _failures)
	_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)


## Whether user:// is this run's own (probe.sh's XDG_DATA_HOME), never the
## person's.
func _own_data_folder() -> bool:
	var data: String = OS.get_environment("XDG_DATA_HOME")
	return not data.is_empty() and data.simplify_path() \
		!= OS.get_environment("HOME").path_join(".local/share").simplify_path()


# -- the app's own keys ----------------------------------------------------------

func _own_keys() -> void:
	print("\n  the app's own keys: a key for every tool")
	_check("the preset is the app's own (%s)" % Keymap.preset(), Keymap.preset() == "brickworks")
	_scene()
	for tool: String in EditVerbs.MODES:
		if tool == "place":
			continue
		var key: int = Keymap.key_of("mode_" + tool)
		# From another tool, so the key is seen to change it.
		_verbs.set_mode("zoom" if tool != "zoom" else "select")
		await _press(key)
		_check("%s takes the %s tool (%s)" % [Keymap.listed_key(key), tool, _verbs.mode],
			key != 0 and _verbs.mode == tool)
	await _press(KEY_ESCAPE)
	_verbs.set_mode("select")
	# C paints the selection only: with nothing selected, nothing.
	_builder.clear_selection()
	_builder.held_color = 1
	var colours: Dictionary = _colours()
	await _press(KEY_C)
	var said: String = _said()
	_check("C with nothing selected paints nothing (%s) and says what to do: \"%s\""
		% [str(_colours()), said], _colours() == colours and said.to_lower().contains("select parts"))
	_select(_ids()[0])
	await _press(KEY_C)
	_check("...and with a part selected, paints it (%s)" % str(_colours()),
		_colours() != colours)
	await _shot("own_keys")


# -- by hand ---------------------------------------------------------------------

## A bay of three and a lone brick on the floor, worked on by the keys and
## the frame's tool bar as a person does (what handbuild_probe checked until
## reds18 retired it).
func _by_hand() -> void:
	print("\n  by hand: a turn where it stands, a lock, half a stud, hiding, the key strip")
	var shell: Shell = _main.get("_shell")
	var frame: Node = _main.get("_frame")
	_verbs.set_mode("select")
	_main.call("clear_model")
	var bay: Array = [_put("3001", 4, Vector3(-60, 24, 20)), _put("3004", 1, Vector3(-60, 48, 10)),
		_put("3022", 14, Vector3(-60, 56, 20))]
	_put("3001", 1, Vector3(60, 24, 20))
	_builder.clear_selection()
	_camera.frame(AABB(Vector3(-160, 0, -100), Vector3(320, 80, 240)), 1.0)
	await create_timer(1.0).timeout
	await _frames(10)

	# R turns the selection where it stands.
	_builder.clear_selection()
	for brick_id: int in bay:
		_builder.select_brick(brick_id, true)
	await _frames(2)
	var before: Dictionary = _places(bay)
	await _press(KEY_R)
	var after: Dictionary = _places(bay)
	var turned: bool = after.size() == 3
	for brick_id: int in bay:
		turned = turned and after.has(brick_id) and not (before[brick_id] as Transform3D).basis.is_equal_approx(
			(after[brick_id] as Transform3D).basis)
	var moved: float = _middle(before).distance_to(_middle(after))
	_check("R turns the selected bay of three where it stands (its middle %.1f LDU off)" % moved,
		turned and moved < BrickLattice.STUD)
	_check("...still on the studs", _all_on_studs())
	_check("...still three selected (%d)" % _builder.selection.size(), _builder.selection.size() == 3)
	await _shot("turned_in_place")
	await _press(KEY_Z, CTRL)
	_check("one undo turns it back", _same_places(before, _places(bay)))
	for _n: int in 4:
		await _press(KEY_R)
	_check("four turns bring it back exactly where it was", _same_places(before, _places(bay)))

	# L locks; the tool bar's Delete leaves a locked part alone and says so.
	var tools: Dictionary = frame.call("controls_by_name") if frame != null else {}
	var delete: Control = tools.get("tool_mode_delete")
	var blue: int = _near(Vector3(60, 0, 20))
	_select(blue)
	await _press(KEY_L)
	_check("L locks the selection (%s)" % _status(shell), _builder.is_locked(blue))
	_check("the tool bar has Delete", delete != null and delete.is_visible_in_tree())
	if delete != null:
		await _click(delete.get_global_rect().get_center())
	_check("...and a click on it takes the Delete tool (%s)" % _verbs.mode, _verbs.mode == "delete")
	var count: int = _ids().size()
	await _click(_camera.unproject_position(Vector3(60, 24, 20)))
	_check("the Delete tool leaves a locked part alone (%d parts, %d before)" % [_ids().size(), count],
		_ids().size() == count and _near(Vector3(60, 0, 20)) == blue)
	_check("...and says it is locked (%s)" % _status(shell), _status(shell).contains("locked"))
	await _press(KEY_L, SHIFT)
	_check("Shift-L unlocks it (%s)" % _status(shell), not _builder.is_locked(blue))
	await _click(_camera.unproject_position(Vector3(60, 24, 20)))
	_check("then the Delete tool takes the part clicked off (%d parts)" % _ids().size(),
		_ids().size() == count - 1 and _near(Vector3(60, 0, 20)) == 0)
	await _press(KEY_Z, CTRL)
	_check("...and undo puts it back (%d parts)" % _ids().size(), _ids().size() == count)
	await _press(KEY_ESCAPE)
	_verbs.set_mode("select")
	blue = _near(Vector3(60, 0, 20))

	# The tool bar's Snap: ½ stud, an arrow half a stud, then Stud again.
	var picker: Control = tools.get("picker_snap")
	_check("the tool bar has Snap", picker != null and picker.is_visible_in_tree())
	if picker != null and picker.is_visible_in_tree():
		await _snap_to(frame, picker, "½ stud")
		_check("½ stud on the Snap snaps to half a stud (%.0f LDU)" % _builder.snap_across,
			is_equal_approx(_builder.snap_across, 10.0))
		_select(blue)
		var was: Vector3 = _at(blue)
		await _press(KEY_RIGHT)
		var step: Vector3 = _at(blue) - was
		_check("...and an arrow then moves the selection half a stud (%s)" % _short(step),
			is_equal_approx(absf(step.x) + absf(step.z), 10.0))
		await _press(KEY_Z, CTRL)
		await _snap_to(frame, picker, "Stud")
		_check("Stud snaps to whole studs again (%.0f LDU)" % _builder.snap_across,
			is_equal_approx(_builder.snap_across, 20.0))

	# Ctrl-H says what shows it again, and H alone is the Pan tool.
	_select(blue)
	await _press(KEY_H, CTRL)
	var said: String = _status(shell)
	_check("Ctrl-H hides it and says the keys that show it again (%s)" % said,
		_builder.lattice.unseen.has(blue) and said.contains(Keymap.listed("show_all"))
		and said.contains(Keymap.listed("hide") + " with nothing selected") and not said.contains(" H with"))
	await _press(KEY_H)
	_check("...and H, the Pan tool, is not one of them (%s, still hidden: %s)" % [_verbs.mode,
		_builder.lattice.unseen.has(blue)], _verbs.mode == "pan" and _builder.lattice.unseen.has(blue))
	await _press(KEY_ESCAPE)
	_verbs.set_mode("select")
	await _press(KEY_H, KEY_MASK_ALT)
	_check("Alt-H shows it again", _builder.lattice.unseen.is_empty())

	# View › Panels › Key strip: the strip of keys over the model's foot.
	var hint: Control = _main.get("_hint")
	var was_shown: bool = shell.key_strip_shown()
	await _menu_row(shell, "View", "Panels", "Key strip")
	await _frames(10)
	var room: Rect2 = root.get_visible_rect()
	var strip: Rect2 = hint.get_global_rect() if hint != null else Rect2()
	_check("View › Panels › Key strip shows the strip of keys (shown before: %s, now %s, at %s)"
		% [was_shown, shell.key_strip_shown(), strip], not was_shown and shell.key_strip_shown()
		and hint.is_visible_in_tree() and room.encloses(strip) and strip.size.y > 10.0
		and strip.end.y <= shell.status.get_global_rect().position.y + 0.5)
	await _shot("key_strip")
	await _menu_row(shell, "View", "Panels", "Key strip")
	await _frames(10)
	_check("...and again hides it", not shell.key_strip_shown() and not hint.is_visible_in_tree())


## The tool bar's Snap clicked open, and its row [param row] chosen from the
## keys, as a person moves down a menu.
func _snap_to(frame: Node, picker: Control, row: String) -> void:
	await _click(picker.get_global_rect().get_center())
	await _frames(6)
	var menu: PopupMenu = (frame.get("tool_bar") as Node).get("_menu")
	_check("Snap drops its choices under it", menu != null and menu.visible)
	if menu == null or not menu.visible:
		return
	await _to_row(menu, row)


## Menu [param title] on the app bar clicked open, Down to [param row],
## Right into it, Down to [param sub_row], Return (edges_probe's way).
func _menu_row(shell: Shell, title: String, row: String, sub_row: String) -> void:
	var button: MenuButton = shell.menu(title)
	if button == null or not button.is_visible_in_tree():
		_check("the %s menu on the app bar" % title, false)
		return
	await _click(button.get_global_rect().get_center())
	await _frames(6)
	var popup: PopupMenu = button.get_popup()
	if not popup.visible:
		button.show_popup()
		await _frames(6)
	var at: int = _row_in(popup, row)
	if at < 0:
		_check("%s has a row %s" % [title, row], false)
		popup.hide()
		return
	for _n: int in 40:
		if popup.get_focused_item() == at:
			break
		await _press(KEY_DOWN)
	await _press(KEY_RIGHT)
	await _frames(4)
	var sub: PopupMenu = null
	for child: Node in popup.get_children():
		if child is PopupMenu and (child as PopupMenu).visible:
			sub = child
	if sub == null:
		_check("%s › %s opens with Right" % [title, row], false)
		popup.hide()
		return
	await _to_row(sub, sub_row)
	if popup.visible:
		popup.hide()
	await _frames(4)


## Down through [param menu] to the row reading [param row], then Return.
func _to_row(menu: PopupMenu, row: String) -> void:
	var target: int = _row_in(menu, tr(row))
	if target < 0:
		_check("the menu has a row %s" % row, false)
		menu.hide()
		return
	for _n: int in 20:
		if menu.get_focused_item() == target:
			break
		await _press(KEY_DOWN)
	await _press(KEY_ENTER)
	await _frames(4)


func _row_in(menu: PopupMenu, words: String) -> int:
	for n: int in menu.item_count:
		if menu.get_item_text(n) == words:
			return n
	return -1


# -- BrickLink Studio's ----------------------------------------------------------

func _studio() -> void:
	print("\n  Keys like BrickLink Studio, chosen in the keys sheet")
	await _press(KEY_F1)
	await _frames(10)
	_check("F1 opens the keys sheet", _sheet.visible)
	# Its choice clicked open, and the arrows down to Studio and Return, as
	# from the keys.
	var choice: OptionButton = _sheet.keys_choice
	await _click(choice.get_global_rect().get_center())
	await _frames(6)
	var popup: PopupMenu = choice.get_popup()
	print("    the choice open: %s, on its row %d" % [popup.visible, popup.get_focused_item()])
	for _n: int in Keymap.PRESETS.find("studio") - popup.get_focused_item():
		await _press(KEY_DOWN)
	await _press(KEY_ENTER)
	await _frames(6)
	_check("Keys like: BrickLink Studio (%s)" % Keymap.preset(), Keymap.preset() == "studio")
	# Each row a sentence since uxaudit6 #9 ("C The Clone tool: ..."), and the
	# status line's words since a017de829 ("Select parts to paint them"):
	# matched in either case, the key and the tool being what is checked.
	var rows: String = _sheet_words().to_lower()
	_check("the sheet says Studio's C, H and L: the Clone, Hinge and Hide tools",
		rows.contains("c the clone tool") and rows.contains("h the hinge tool")
		and rows.contains("l the hide tool"))
	await _shot("sheet_studio")
	await _press(KEY_ESCAPE)
	await _frames(4)
	_check("Escape closes it", not _sheet.visible)

	_scene()
	var ids: Array = _ids()
	# The tools.
	for pair: Array in [[KEY_V, "select"], [KEY_H, "hinge"], [KEY_C, "clone"], [KEY_L, "hide"]]:
		_verbs.set_mode("zoom")
		await _press(pair[0])
		_check("%s: the %s tool (%s)" % [OS.get_keycode_string(pair[0]), pair[1], _verbs.mode],
			_verbs.mode == pair[1])
	await _press(KEY_ESCAPE)
	_verbs.set_mode("select")
	# Hiding.
	_select(ids[0])
	await _press(KEY_L, CTRL)
	_check("Ctrl-L hides the selection", _builder.lattice.unseen.has(ids[0]))
	var hid: String = str((_main.get("_shell") as Shell).status.fields()["message"])
	_check("...and says Ctrl-Shift-L shows it again, not Alt-H (%s)" % hid,
		hid.to_lower().contains("ctrl-shift-l, or ctrl-l with nothing selected") and not hid.contains("Alt-H"))
	await _press(KEY_L, CTRL | SHIFT)
	_check("Ctrl-Shift-L shows everything", _builder.lattice.unseen.is_empty())
	# Invert.
	_select(ids[0])
	await _press(KEY_V, CTRL | SHIFT)
	_check("Ctrl-Shift-V inverts the selection (%d selected, not the first)"
		% _builder.selection.size(),
		not _builder.selection.has(ids[0]) and _builder.selection.size() == ids.size() - 1)
	# WASD move the selection.
	_select(ids[1])
	for pair: Array in [[KEY_W, "W"], [KEY_A, "A"], [KEY_S, "S"], [KEY_D, "D"]]:
		var was: Vector3 = _at(ids[1])
		await _press(pair[0])
		_check("%s moves the selection (%s to %s)" % [pair[1], _short(was), _short(_at(ids[1]))],
			not _at(ids[1]).is_equal_approx(was))
	# The arrows turn and tip it.
	var basis: Basis = _basis(ids[1])
	await _press(KEY_RIGHT)
	_check("Right turns the selection", not _basis(ids[1]).is_equal_approx(basis))
	await _press(KEY_LEFT)
	_check("...Left turns it back", _basis(ids[1]).is_equal_approx(basis))
	await _press(KEY_UP)
	_check("Up tips it forward", not _basis(ids[1]).is_equal_approx(basis))
	await _press(KEY_DOWN)
	_check("...Down tips it back", _basis(ids[1]).is_equal_approx(basis))
	var yaw: float = _yaw(ids[1])
	await _press(KEY_RIGHT, SHIFT)
	_check("Shift-Right turns it 45° (%.0f° to %.0f°)" % [yaw, _yaw(ids[1])],
		is_equal_approx(absf(wrapf(_yaw(ids[1]) - yaw, -180.0, 180.0)), 45.0))
	await _press(KEY_LEFT, SHIFT)
	# A sub-model, and back.
	_select(ids[0])
	_builder.select_brick(ids[1], true)
	await _press(KEY_G, CTRL)
	var naming: BwDialog = _verbs.get("_naming")
	_check("Ctrl-G asks a sub-model's name", naming != null and naming.visible)
	if naming != null and naming.visible:
		naming.primary_button().pressed.emit()
		await _frames(4)
	var grouped: String = Assemblies.path_of(_world.get_brick(ids[0]))
	_check("...and makes one (%s)" % grouped, not grouped.is_empty())
	_select(ids[0])
	await _press(KEY_U, CTRL)
	_check("Ctrl-U releases it (%s)" % Assemblies.path_of(_world.get_brick(ids[0])),
		Assemblies.path_of(_world.get_brick(ids[0])).is_empty())
	# A step from the selection: Studio's Ctrl-T, which a browser keeps.
	_select(ids[2])
	var depth: int = _builder.history_depth()
	await _press(KEY_T, CTRL)
	await _frames(6)
	_check("Ctrl-T adds a step (a change to undo: %d to %d)" % [depth, _builder.history_depth()],
		_builder.history_depth() == depth + 1)
	# The view.
	_builder.clear_selection()
	var framed: float = _distance()
	_camera.set("_target_distance", framed * 4.0)
	await _frames(4)
	await _press(KEY_0, CTRL)
	await _frames(30)
	_check("Ctrl-0 zooms to fit (%.0f, from %.0f)" % [_distance(), framed * 4.0],
		_distance() < framed * 2.0)
	var far: float = _distance()
	await _press(KEY_EQUAL, CTRL)
	_check("Ctrl-= zooms in (%.0f to %.0f)" % [far, _distance()], _distance() < far)
	far = _distance()
	await _press(KEY_MINUS, CTRL)
	_check("Ctrl-- zooms out (%.0f to %.0f)" % [far, _distance()], _distance() > far)
	await _press(KEY_F, CTRL)
	var focused: Control = root.gui_get_focus_owner()
	_check("Ctrl-F puts the keys in the parts' search (%s)" % [focused], focused is LineEdit)
	if focused != null:
		focused.release_focus()
	# What Studio does not have is not where the app's own was.
	_verbs.set_mode("select")
	await _press(KEY_H)
	_check("H is no longer the Pan tool (%s)" % _verbs.mode, _verbs.mode != "pan")
	await _press(KEY_ESCAPE)
	_select(ids[0])
	await _press(KEY_L)
	_check("...nor L the lock (%d locked)" % _builder.locked.size(), _builder.locked.is_empty())
	await _press(KEY_ESCAPE)
	await _shot("studio_keys")


# -- Mecabricks' and LDCad's -----------------------------------------------------

func _mecabricks_and_ldcad() -> void:
	print("\n  Keys like Mecabricks, then LDCad")
	Keymap.use("mecabricks")
	_scene()
	for pair: Array in [[KEY_W, "select"], [KEY_D, "clone"], [KEY_M, "move"],
			[KEY_S, "connect"]]:
		_verbs.set_mode("zoom")
		await _press(pair[0])
		_check("Mecabricks' %s: the %s tool (%s)" % [OS.get_keycode_string(pair[0]), pair[1],
			_verbs.mode], _verbs.mode == pair[1])
	await _press(KEY_ESCAPE)
	_check("...and D held slides no view: it is the Clone tool's",
		not Keymap.held_as_ever(KEY_D))
	_check("...nor S: it is Connect's", not Keymap.held_as_ever(KEY_S))
	Keymap.use("ldcad")
	_scene()
	var ids: Array = _ids()
	_verbs.set_mode("zoom")
	await _press(KEY_M)
	_check("LDCad's M: the Move tool (%s)" % _verbs.mode, _verbs.mode == "move")
	await _press(KEY_ESCAPE)
	_verbs.set_mode("select")
	var square: bool = _camera.is_square_on()
	await _press(KEY_V)
	_check("V switches the projection", _camera.is_square_on() != square)
	await _press(KEY_V)
	_select(ids[0])
	var focus: Vector3 = _camera.get("_target_focus")
	await _press(KEY_C)
	await _frames(20)
	_check("C centres on the selection", not (_camera.get("_target_focus") as Vector3)
		.is_equal_approx(focus))
	_camera.set("_target_distance", _distance() * 4.0)
	var far: float = _distance()
	await _press(KEY_Z)
	await _frames(20)
	_check("Z fits the model (%.0f, from %.0f)" % [_distance(), far], _distance() < far)
	_select(ids[0])
	await _press(KEY_H)
	_check("H hides the selection", _builder.lattice.unseen.has(ids[0]))
	var hid: String = str((_main.get("_shell") as Shell).status.fields()["message"])
	_check("...and says Ctrl-Shift-H shows it again (%s)" % hid,
		hid.to_lower().contains("ctrl-shift-h, or h with nothing selected"))
	await _press(KEY_H, CTRL | SHIFT)
	_check("Ctrl-Shift-H shows everything", _builder.lattice.unseen.is_empty())
	await _press(KEY_INSERT)
	_check("Insert puts the last part in hand (%s)" % _verbs.mode, _verbs.mode == "place")
	await _press(KEY_ESCAPE)
	Keymap.use("brickworks")


# -- a key set in the sheet ------------------------------------------------------

func _set_a_key() -> void:
	print("\n  a key set in the keys sheet")
	await _press(KEY_F1)
	await _frames(10)
	var chip: Control = _sheet.controls_by_name().get("key_mode_paint")
	_check("the Paint tool's key is on the sheet (%s)" % (chip.tooltip_text if chip else "none"),
		chip != null)
	if chip == null:
		return
	await _click_chip(chip)
	await _shot("press_a_key")
	await _press(KEY_B, SHIFT)
	await _frames(4)
	var said: String = (_sheet.get("_said") as Label).text
	_check("clicked, then Shift-B: the Paint tool's key (%s), and said: \"%s\""
		% [Keymap.listed("mode_paint"), said], Keymap.key_of("mode_paint") == SHIFT | KEY_B
		and said.contains("shift-B"))
	await _shot("key_set")
	var rotate: int = Keymap.key_of("mode_rotate")
	chip = _sheet.controls_by_name().get("key_mode_rotate")
	await _click_chip(chip)
	await _press(KEY_B, SHIFT)
	said = (_sheet.get("_said") as Label).text
	_check("Shift-B for the Rotate tool is refused, saying whose it is: \"%s\"" % said,
		Keymap.key_of("mode_rotate") == rotate and said.contains("already the key for Paint tool"))
	await _shot("key_refused")
	chip = _sheet.controls_by_name().get("key_mode_rotate")
	await _click_chip(chip)
	await _press(KEY_TAB)
	said = (_sheet.get("_said") as Label).text
	_check("...and Tab, kept for itself: \"%s\"" % said,
		Keymap.key_of("mode_rotate") == rotate and said.contains("kept for itself"))
	await _press(KEY_ESCAPE)
	await _frames(4)
	_check("Escape closes the sheet", not _sheet.visible)
	_verbs.set_mode("select")
	await _press(KEY_B, SHIFT)
	_check("Shift-B takes the Paint tool (%s)" % _verbs.mode, _verbs.mode == "paint")
	await _press(KEY_ESCAPE)
	var shell: Shell = _main.get("_shell")
	var tip: String = (shell.toolbar.get("_buttons")["mode_paint"] as Control).tooltip_text
	_check("the toolbar's Paint says it: \"%s\"" % tip.get_slice("\n", 0), tip.contains("Shift+B"))


# -- started again ---------------------------------------------------------------

func _restart(own_folder: bool) -> void:
	print("\n  the app started again")
	if not own_folder:
		_check("a data folder of this run's own to write the keys in (run by tools/probe.sh)",
			false)
		return
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://src/dev/keys_probe.gd",
		"--", "--after-restart"], output, true)
	var lines: PackedStringArray = "\n".join(output).split("\n")
	for line: String in lines:
		if line.begins_with("  ok") or line.begins_with("  FAIL"):
			print("  " + line)
	_check("a run of its own, on the same data folder, passed (exit %d)" % code, code == 0)


func _after_restart() -> void:
	_check("Shift-B is still the Paint tool's (%s)" % Keymap.listed("mode_paint"),
		Keymap.key_of("mode_paint") == SHIFT | KEY_B)
	_verbs.set_mode("select")
	await _press(KEY_B, SHIFT)
	_check("...and takes it (%s)" % _verbs.mode, _verbs.mode == "paint")


# -- helpers ---------------------------------------------------------------------

const CTRL := KEY_MASK_CMD_OR_CTRL
const SHIFT := KEY_MASK_SHIFT


## Three bricks up off the baseplate, with room all round to turn and tip.
func _scene() -> void:
	_main.call("clear_model")
	for n: int in 3:
		var where := Transform3D(Basis.IDENTITY, Vector3(-120 + n * 120, 24 * 6, 0))
		var brick_id: int = _world.add_brick("3001", 4, where)
		_builder.register(brick_id, "3001", where)
	_builder.clear_selection()


func _put(part: String, colour: int, at: Vector3) -> int:
	var where := Transform3D(Basis.IDENTITY, at)
	var brick_id: int = _world.add_brick(part, colour, where)
	_builder.register(brick_id, part, where)
	return brick_id


## The part whose middle is within a stud of [param point] across the
## floor, or 0.
func _near(point: Vector3) -> int:
	for brick_id: int in _ids():
		var at: Vector3 = _at(brick_id)
		if absf(at.x - point.x) <= 20.0 and absf(at.z - point.z) <= 20.0:
			return brick_id
	return 0


func _places(ids: Array) -> Dictionary:
	var out: Dictionary = {}
	for brick_id: int in ids:
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		if brick != null:
			out[brick_id] = brick.transform
	return out


func _same_places(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for brick_id: int in a:
		if not b.has(brick_id) or not (a[brick_id] as Transform3D).is_equal_approx(b[brick_id]):
			return false
	return true


## The middle of [param places]' origins across the floor.
func _middle(places: Dictionary) -> Vector3:
	var sum := Vector3.ZERO
	for at: Transform3D in places.values():
		sum += Vector3(at.origin.x, 0.0, at.origin.z)
	return sum / maxf(places.size(), 1.0)


## Whether every part sits where snapping would have put it: its middle on
## the stud grid for its own footprint, as a part put down by hand is.
func _all_on_studs() -> bool:
	var library: PartLibrary = _main.get("_library")
	for brick_id: int in _ids():
		var brick: BrickWorld.Brick = _world.get_brick(brick_id)
		var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
		var box: AABB = (Transform3D(brick.transform.basis, Vector3.ZERO) * part.bounds).abs()
		var footprint := Vector2i(roundi(box.size.x / BrickLattice.STUD), roundi(box.size.z / BrickLattice.STUD))
		var snapped: Vector3 = BrickLattice.snap_to_studs(brick.transform.origin, footprint)
		if not snapped.is_equal_approx(brick.transform.origin):
			print("    off the studs: %s at %s" % [brick.part_id, brick.transform.origin])
			return false
	return true


## What the status line says now, on its left.
func _status(shell: Shell) -> String:
	return str(shell.status.fields()["message"])


func _ids() -> Array:
	var store: ModelStore = _main.get("_store")
	return _world.bricks().filter(func(b: BrickWorld.Brick) -> bool:
		return not store.scenery.has(b.id)).map(func(b: BrickWorld.Brick) -> int: return b.id)


func _select(brick_id: int) -> void:
	_builder.clear_selection()
	_builder.select_brick(brick_id, false)


func _colours() -> Dictionary:
	var out: Dictionary = {}
	for brick_id: int in _ids():
		out[brick_id] = _world.get_brick(brick_id).color_code
	return out


func _at(brick_id: int) -> Vector3:
	return _world.get_brick(brick_id).transform.origin


func _basis(brick_id: int) -> Basis:
	return _world.get_brick(brick_id).transform.basis.orthonormalized()


func _yaw(brick_id: int) -> float:
	return rad_to_deg(_basis(brick_id).get_euler().y)


func _short(at: Vector3) -> String:
	return "(%d, %d, %d)" % [roundi(at.x), roundi(at.y), roundi(at.z)]


func _distance() -> float:
	return float(_camera.get("_target_distance"))


func _said() -> String:
	return (_main.get("_bar").get("_status") as Label).text


## Every row of the sheet as "keys words", one a line.
func _sheet_words() -> String:
	var out: PackedStringArray = []
	for row: Node in _sheet.find_children("*", "HBoxContainer", true, false):
		if row.get_child_count() == 3 and row.get_child(2) is Label \
				and row.get_child(1) is CenterContainer and (row as Control).is_visible_in_tree():
			var keys: PackedStringArray = []
			for key: Control in row.get_child(0).get_children():
				keys.append(key.tooltip_text)
			out.append("%s %s" % [" ".join(keys), (row.get_child(2) as Label).text])
	return "\n".join(out)


## A key and its modifiers, down and up, as the window delivers them.
func _press(accel: int, mods: int = 0) -> void:
	accel |= mods
	for down: bool in [true, false]:
		var event: InputEventKey = Keymap.press_of(accel)
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _frames(4)


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	Input.parse_input_event(move)
	await _frames(3)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(4)


## A key's chip on the sheet, scrolled into sight as a person would, then
## clicked.
func _click_chip(chip: Control) -> void:
	(_sheet.get("_keys") as ScrollContainer).ensure_control_visible(chip)
	await _frames(4)
	await _click(chip.get_global_rect().get_center())


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if _shots.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	_step += 1
	var path: String = _shots.path_join("%02d_%s.png" % [_step, name])
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)


func _check(what: String, ok: bool) -> bool:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok
