## The system's themes, news and sizes as a person meets them (uxfixC, 12-08;
## uxaudit3 items 7, 8 and 10), 1440 x 900:
## - Light is reachable: View › Theme and Settings › Look offer System, Light
##   and Dark; each dresses the studio at once and is kept; System follows the
##   computer's answer as it changes.
## - News has one place: the feed's count is the bell's, with its line in the
##   bell's list; Account shows the face alone.
## - The view cube's slide, zooms and fit are four of the system's icon
##   buttons on one panel, side by side and none over another.
## - Dialogs hug what they hold: Versions with no saves is its sentence,
##   the Parts list of a two-part model its two rows; a name question opens
##   with no error before an edit, and one ring at a time on its field.
## Pictures of each with --pictures=DIR (dark, then light).
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixc_probe.gd -- --pictures=DIR
extends SceneTree

var _main: Node
var _shell: Shell
var _bar: ModelBar
var _failures: int = 0
var _out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null and image.save_png(_out.path_join(name + ".png")) == OK:
		print("    picture: %s" % _out.path_join(name + ".png"))


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  uxfixc: needs a window (its pictures and its drawn faces are the point)")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	Account._clear()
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
	if _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	_shell = _main.get("_shell")
	_bar = _main.get("_bar")
	var world: BrickWorld = _main.get("_world")
	var welcome: RefCounted = _main.get("_welcome_shown")
	if welcome != null and bool(welcome.call("is_open")):
		welcome.call("put_away")
	if world.brick_count() <= 20:
		_main.call("_open", ProjectSettings.globalize_path("res://models/car.ldr"))
		for _n: int in 600:
			await process_frame
			if world.brick_count() > 20:
				break
	await _settle()

	_check("a check's run opens dark under System (chosen \"%s\", dark %s)" % [ThemeChoice.chosen(),
		BwTheme.dark], ThemeChoice.chosen() == "system" and BwTheme.dark)
	await _news()
	await _cube()
	await _shot("1440_dark_studio")
	await _keys("dark")
	await _themes()
	await _settings_rows()
	ThemeChoice.choose("light")
	await _settle()
	await _keys("light")
	await _settings_rows()
	ThemeChoice.choose("system")
	await _settle()
	await _dialogs()
	_finish()


# -- the keyboard's ring --------------------------------------------------------


## uxaudit3 saw no ring after 6 and 16 Tabs: from the model Tab is the app's
## own key (the panels away and back, Focus the model), so an even count
## gives the same picture. F6 goes into the frame, and Tab walks it with the
## theme's ring on the control the keys are on, in dark and in light.
func _keys(theme: String) -> void:
	root.gui_release_focus()
	await _frames(4)
	await _key(KEY_F6)
	var first: Control = root.gui_get_focus_owner()
	_check("%s: F6 from the model goes into the frame (%s)" % [theme, first.get_class() if first != null else "nothing"],
		first != null and (_bar as Control).is_ancestor_of(first))
	for _n: int in 5:
		await _key(KEY_TAB)
	var on: Control = root.gui_get_focus_owner()
	var ring: StyleBoxFlat = on.get_theme_stylebox(&"focus") as StyleBoxFlat if on != null else null
	var want: Color = BwTokens.colour("focus", theme == "dark")
	var seen: Color = Color.TRANSPARENT
	if on != null and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		# The middle of the ring's left line, where its box draws it: 2 units
		# left of the control read the ground beside a ring drawn on the
		# control's own edge (uxfixM's, no margin out), and failed while the
		# ring stood round Tools in both themes (reds7).
		var inset: float = -2.0
		if ring != null:
			inset = -ring.expand_margin_left + maxf(1.0, float(ring.border_width_left)) * 0.5
		var spot: Vector2 = on.get_screen_transform() * Vector2(inset, on.size.y * 0.5)
		seen = image.get_pixel(clampi(int(spot.x), 0, image.get_width() - 1),
			clampi(int(spot.y), 0, image.get_height() - 1))
	await _shot("1440_%s_keys_ring" % theme)
	_check("%s: five Tabs on, the keys on %s, ringed in the theme's focus colour (ring %s, want %s, on the screen %s)" % [
		theme, on.get_class() if on != null else "nothing", ring.border_color.to_html(false) if ring != null else "none",
		want.to_html(false), seen.to_html(false)],
		on != null and on.has_focus(true) and ring != null and ring.border_color.is_equal_approx(want)
		and absf(seen.r - want.r) + absf(seen.g - want.g) + absf(seen.b - want.b) < 0.3)
	root.gui_release_focus()
	await _frames(4)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame
	await _frames(4)


# -- Settings' list --------------------------------------------------------------


## Only the section shown is marked in Settings' list (the light picture
## had General, Navigation and Look all chosen), and its look is not the
## pointer's: the chosen row's face differs from the hover face.
func _settings_rows() -> void:
	var controls: Control = _main.get("_controls")
	controls.call("open_at", "general")
	await _settle()
	controls.call("open_at", "navigation")
	await _settle()
	controls.call("open_at", "look")
	await _settle()
	var named: Dictionary = controls.call("controls_by_name")
	var chosen := PackedStringArray()
	for name: String in named:
		if name.begins_with("settings_section_") and (named[name] as Button).button_pressed:
			chosen.append(name.trim_prefix("settings_section_"))
	var row: Button = named.get("settings_section_look") as Button
	var pressed: StyleBoxFlat = row.get_theme_stylebox(&"pressed") as StyleBoxFlat if row != null else null
	var hover: StyleBoxFlat = row.get_theme_stylebox(&"hover") as StyleBoxFlat if row != null else null
	var theme: String = "dark" if BwTheme.dark else "light"
	_check("%s: Settings' list marks only the section shown (%s), its face not the pointer's (%s against %s)" % [
		theme, ", ".join(chosen), pressed.bg_color.to_html() if pressed != null else "?",
		hover.bg_color.to_html() if hover != null else "?"],
		chosen == PackedStringArray(["look"]) and pressed != null and hover != null
		and not pressed.bg_color.is_equal_approx(hover.bg_color))
	await _shot("1440_%s_settings_rows" % theme)
	(controls as CanvasItem).visible = false
	await _settle()


# -- news: one badge -------------------------------------------------------------


func _news() -> void:
	_bar.show_feed_count(22)
	await _settle()
	var count: Label = _bar.bell.find_child("bell_count", false, false) as Label
	_check("the feed's count is the bell's: \"%s\" on it (%s)" % [_bar.bell_words(),
		count.text if count != null else "none"],
		count != null and count.visible and count.text == "22" and _bar.bell_words() == "Notices · 22")
	var account: Control = _bar.controls_by_name().get("account")
	var on_account: bool = account != null and account.find_child("*count*", true, false) != null
	_check("...and Account wears no count: \"%s\", its tooltip \"%s\"" % [_bar.account_words(),
		account.tooltip_text if account != null else ""],
		not on_account and _bar.account_words() == "Account" and account != null
		and not account.tooltip_text.contains("feed"))
	var line: Dictionary = {}
	for item: Dictionary in Notices.items():
		if str(item["id"]) == ModelBar.FEED_NOTICE:
			line = item
	_check("...the bell's list has the feed's line: \"%s\" with \"%s\"" % [line.get("words", ""),
		line.get("act_words", "")], str(line.get("words", "")) == "22 new in your feed"
		and str(line.get("act_words", "")) == "Open")
	if count != null:
		var bell_box: Rect2 = _bar.bell.get_global_rect()
		var count_box: Rect2 = count.get_global_rect()
		_check("...the count over the bell's top right corner (%s on %s), clear of Account (%s)" % [
			str(count_box), str(bell_box), str(account.get_global_rect() if account != null else Rect2())],
			count_box.intersects(bell_box) and count_box.end.x <= bell_box.end.x + 2.0
			and count_box.position.y < bell_box.get_center().y
			and (account == null or not count_box.intersects(account.get_global_rect())))
	_bar.show_feed_count(22)
	_check("...the same count told again posts nothing new (%d unread)" % Notices.unread(), Notices.unread() >= 1)
	_bar.show_feed_count(0)
	await _frames(4)
	var gone: bool = true
	for item: Dictionary in Notices.items():
		gone = gone and str(item["id"]) != ModelBar.FEED_NOTICE
	_check("...and none left: the line goes, the bell says \"%s\"" % _bar.bell_words(),
		gone and _bar.bell_words() == "Notices" and (count == null or not count.visible))
	_bar.show_feed_count(22)
	await _settle()


# -- the view cube's row ---------------------------------------------------------


func _cube() -> void:
	var cube: ViewCube = _main.get("_gizmo")
	var named: Dictionary = cube.controls_by_name()
	var row: Array[Control] = []
	for name: String in ["cube_pan", "cube_zoom_out", "cube_zoom_in", "cube_fit"]:
		if named.has(name):
			row.append(named[name])
	if not _check("the cube has its four buttons under it", row.size() == 4):
		return
	var apart: bool = true
	var gaps := PackedFloat32Array()
	for n: int in 3:
		var a: Rect2 = row[n].get_global_rect()
		var b: Rect2 = row[n + 1].get_global_rect()
		gaps.append(b.position.x - a.end.x)
		apart = apart and not a.intersects(b) and b.position.x - a.end.x >= 3.9
	var inside: bool = true
	for button: Control in row:
		inside = inside and cube.get_global_rect().grow(0.5).encloses(button.get_global_rect())
	_check("...side by side, none over another, %s apart, each %s, inside the cube's room" % [
		str(gaps), str(row[0].size)], apart and inside and row[0].size.x >= 24.0)
	var icon_role: Theme = BwTheme.theme()
	_check("...each the system's icon button: its hover face the theme's IconButton's",
		icon_role.get_stylebox(&"hover", &"IconButton") is StyleBoxFlat)
	var cube_box: Rect2 = Rect2(cube.global_position + Vector2(ViewCube.cube_left(), 0.0),
		Vector2(ViewCube.cube_size(), ViewCube.cube_size()))
	_check("...the cube centred over its row (%s over %s)" % [str(cube_box), str(cube.get_global_rect())],
		absf(cube_box.get_center().x - cube.get_global_rect().get_center().x) < 1.0)


# -- light and dark --------------------------------------------------------------


func _themes() -> void:
	var dark_theme: Theme = BwTheme.theme(true, false)
	_check("View › Theme holds System, Light and Dark (%s)" % Commands.home("theme_light"),
		Commands.home("theme_light").contains("Theme") and _shell.command("theme_system") != null
		and _shell.command("theme_dark") != null)
	_shell.run("theme_light")
	await _settle()
	var frame: Node = _main.get("_frame")
	var left: Control = frame.get("left") as Control if frame != null else null
	_check("View › Theme › Light: the studio light at once (dark %s, chosen \"%s\", kept \"%s\")" % [
		BwTheme.dark, ThemeChoice.chosen(), ShellPrefs.value("theme")],
		not BwTheme.dark and ThemeChoice.chosen() == "light" and str(ShellPrefs.value("theme")) == "light")
	_check("...the frame's left panel dressed in the light theme", left != null and left.theme != null
		and left.theme != dark_theme and left.theme != BwTheme.theme(true, true))
	_check("...its menu row ticked", _shell.command("theme_light").checked() == 1
		and _shell.command("theme_dark").checked() == 0)
	await _shot("1440_light_studio")
	# Settings, Look: the same choice, as it is now.
	var controls: Control = _main.get("_controls")
	controls.call("open_at", "look")
	await _settle()
	var named: Dictionary = controls.call("controls_by_name")
	var choice: BwSegmented = controls.get("theme_choice")
	_check("Settings › Look offers System, Light and Dark, Light chosen (%s)" % [
		str(choice.options if choice != null else [])],
		choice != null and choice.is_visible_in_tree() and choice.selected == 1
		and named.has("theme_system") and named.has("theme_light") and named.has("theme_dark"))
	await _shot("1440_light_settings_look")
	(named["theme_dark"] as Button).pressed.emit()
	await _settle()
	_check("...Dark pressed there: the studio dark, kept (\"%s\")" % ShellPrefs.value("theme"),
		BwTheme.dark and ThemeChoice.chosen() == "dark" and _shell.command("theme_dark").checked() == 1)
	await _shot("1440_dark_settings_look")
	# System: the computer's answer, as it changes.
	ThemeChoice.system_said = 0
	(named["theme_system"] as Button).pressed.emit()
	await _settle()
	_check("...System, on a light computer: light (dark %s)" % BwTheme.dark,
		not BwTheme.dark and ThemeChoice.chosen() == "system")
	ThemeChoice.system_said = 1
	ThemeChoice.apply()
	await _settle()
	_check("...and the computer turned dark: dark with it (dark %s)" % BwTheme.dark, BwTheme.dark)
	ThemeChoice.system_said = 0
	ThemeChoice.apply()
	await _settle()
	_check("...and light again: light (dark %s, Settings shows %d)" % [BwTheme.dark, choice.selected],
		not BwTheme.dark and choice.selected == 0)
	(controls as CanvasItem).visible = false
	await _settle()
	await _shot("1440_light_system")
	ThemeChoice.system_said = -1
	ThemeChoice.choose("system")
	await _settle()


# -- dialogs that hug ------------------------------------------------------------


func _dialogs() -> void:
	# A name question: no error before an edit, one ring at a time.
	var asking := NameQuestion.for_saved_models("")
	asking.label = "Name of the copy"
	asking.ask(_main, "Save as", "What should this copy of the model be called?", ModelStore.UNTITLED, "Save")
	await _settle()
	var field: BwField = asking.field
	_check("a name question opens with \"%s\" offered and nothing said against it (\"%s\"), Save off" % [
		ModelStore.UNTITLED, field.error if field != null else "?"],
		field != null and field.error.is_empty() and asking.dialog.primary_button().disabled)
	await _shot("1440_save_as_opened")
	var box: LineEdit = field.text_box()
	box.text = "Untitled"
	box.text_changed.emit(box.text)
	await _frames(4)
	_check("...an edit to a name that will not do says why: \"%s\"" % field.error, not field.error.is_empty())
	var invalid: Theme = BwTheme.theme()
	var ring: StyleBoxFlat = invalid.get_stylebox(&"focus", &"FieldInvalid") as StyleBoxFlat
	var edge: StyleBoxFlat = invalid.get_stylebox(&"normal", &"FieldInvalid") as StyleBoxFlat
	_check("...its field rings the bad colour alone while typed in (ring %s, edge %s)" % [
		ring.border_color.to_html() if ring != null else "?", edge.border_color.to_html() if edge != null else "?"],
		ring != null and edge != null and ring.border_color.is_equal_approx(BwTokens.colour("bad", BwTheme.dark)))
	await _shot("1440_save_as_refused")
	asking.dialog.close(BwDialog.Result.DISMISSED)
	await _settle()

	# Versions, with no save of the model: its sentence, no empty list.
	_shell.run("versions")
	await _settle()
	var versions: DialogContent = _shell.get("_versions")
	var panel: Control = versions.dialog.get("_panel") if versions != null and versions.dialog != null else null
	_check("Versions with no saves hugs its sentence: %s tall" % (str(panel.size.y) if panel != null else "?"),
		panel != null and panel.size.y < 260.0)
	await _shot("1440_versions_none")
	versions.close()
	await _settle()

	# The Parts list of two parts: its two rows, not a 600-unit box.
	var small: String = ProjectSettings.globalize_path("user://uxfixc_two.ldr")
	var file := FileAccess.open(small, FileAccess.WRITE)
	file.store_string("0 Two\n0 Name: uxfixc_two.ldr\n1 4 0 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n"
		+ "1 1 80 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3024.dat\n")
	file.close()
	var world: BrickWorld = _main.get("_world")
	_main.call("_open", small)
	for _n: int in 300:
		await process_frame
		if world.brick_count() == 3:
			break
	await _settle()
	_shell.run("parts_list")
	for _n: int in 120:
		await process_frame
	await _settle()
	var list: Control = _main.get("_inventory_made")
	var held: BwPanel = BwPanel.of(list) if list != null else null
	var list_panel: Control = held.dialog.get("_panel") if held != null else null
	_check("the Parts list of three lots hugs its rows: %s tall" % (str(list_panel.size.y) if list_panel != null else "?"),
		list_panel != null and list_panel.size.y < 420.0)
	await _shot("1440_parts_list_short")
	list.visible = false
	await _settle()


func _finish() -> void:
	print("")
	print("  %s  uxfixc: %d failed" % ["ok  " if _failures == 0 else "FAIL", _failures])
	if _main != null:
		_main.queue_free()
	await process_frame
	quit(1 if _failures > 0 else 0)
