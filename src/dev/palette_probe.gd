## Find a command by typing (CommandPalette), the menus that hold each
## command once, and the menu on a part (appux371 A9, A7, A8).
##
##   godot --path . --resolution 1280x720 --script src/dev/palette_probe.gd
##   PROBE_SIZE=1400x900 tools/probe.sh palette_probe
##
## Every key here is an input event against the real window:
##
## - Ctrl+K (and Ctrl+/) opens the box over the model with the keys in it,
##   the assistant on or off: Ctrl+Shift+K is Ask Claude's. Every
##   command in the shell's table is found by typing its words, reached
##   with Down and run with Return: the box hands it to Shell.run, as its
##   menu row does (a stand-in records it, so nothing opens a file dialog,
##   a browser or the network), and its row says its key and its menu. One
##   that cannot be used now is in the list greyed, says why, and Return
##   runs nothing.
## - Render opens for real in five key presses: Ctrl+/, R, E, N, Return.
## - A part's number lists the part: "3001" and Return take it into hand.
## - Words, not just the start of a name: "same colour", "colour same",
##   "turn left", "xray", "export picture", "lock". The recent first.
## - Ctrl+Shift+P opens it too; the app's menu has Find a command… with its
##   key; Escape puts it away and the keys go back to the model.
## - No command is in two of the six menus, and the logo's menu holds Help's
##   rows about the app alone; Edit is at most 25 rows and stands whole in
##   the window; Help is Keys, What's This? and the tour, Report a
##   bug… (bugreport, e2cc9e032: one press from anywhere while the beta is
##   open), and on the desktop the updater's Check for updates…, Reinstall
##   and Restart.
## - The menu on a part holds Duplicate, Replace, and in its submenus
##   (menus2) the same part and colour, the moves a step earlier and later
##   and the swing on a hinge, each with its key, and each runs from there.
## - Its Ask Claude about this… opens the assistant with a chip saying what
##   the next request is about, Ctrl+Shift+K on two parts says two, and the
##   chip's ×, clicked, takes it back to the whole model (handbuild's,
##   re-homed in reds20).
##
## Pictures in shots/palette/, named by the window's size.
extends SceneTree

var _failures: int = 0
var _main: Node
var _shell: Shell
var _palette: CommandPalette
var _world: BrickWorld
var _builder: Builder
var _camera: CadCamera
var _store: ModelStore
## What the palette handed to be run, while the stand-in is in.
var _ran: Array[String] = []
var _size: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("  no rendering device — this probe needs a window")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# The assistant on, so its commands are in the palette and the menus too.
	ShellPrefs.put("assistant", "on")
	ShellPrefs.put("assistant_offered", true)
	BookletMaker.open_when_written = false
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(120)
	var playback: Variant = _main.get("_playback")
	if playback is BuildPlayback:
		(playback as BuildPlayback).stop()
	(_main.get("_store") as ModelStore).keeps = false
	_shell = _main.get("_shell")
	_palette = _shell.palette
	_world = _main.get("_world")
	_builder = _main.get("_builder")
	_camera = _main.get("_camera")
	_store = _main.get("_store")
	var window := Vector2i(DisplayServer.window_get_size())
	_size = "%dx%d" % [window.x, window.y]
	var bar: ModelBar = _main.get("_bar")
	var placed: int = await bar.open_with_progress("res://models/car.ldr")
	bar.opened.emit(placed)
	await _frames(60)
	print("palette probe at %s, the car's %d parts" % [_size, placed])
	await _menus()
	await _render_by_keys()
	await _words()
	await _greyed()
	await _a_part()
	await _every_command()
	await _part_menu()
	if _failures == 0:
		print("palette probe: all checks passed")
	else:
		print("palette probe: %d checks failed" % _failures)
	_world.clear()
	await _frames(6)
	quit(1 if _failures > 0 else 0)


## A7: each command in one of the six menus; Edit short enough to read and
## whole in the window; Help the app's own rows; the app's menu has Find a
## command with its key.
func _menus() -> void:
	var ids: Array = _shell.get("_ids")
	# The six menus along the bar, each command in one (menus2). The mark's
	# own menu (the logo on the desktop, Menu on a phone and over the plain
	# header) repeats Help's rows about the app by design (Shell.menu_rows,
	# menus2's MENUS.txt), so it is checked against Help, not counted.
	var homes: Dictionary = {}
	for button: MenuButton in _shell.get("_menus"):
		_count_rows(button.get_popup(), ids, homes)
	var twice: Array = homes.keys().filter(func(named: String) -> bool: return homes[named] > 1)
	_check("no command is in two of the six menus (%d commands in them%s)" % [homes.size(),
		"" if twice.is_empty() else "; twice: " + ", ".join(twice)], twice.is_empty() and homes.size() > 150)
	var help_homes: Dictionary = {}
	_count_rows(_shell.menu("Help").get_popup(), ids, help_homes)
	var app_rows: Dictionary = {}
	_count_rows((_main.get("_bar") as ModelBar).mark.get_popup(), ids, app_rows)
	var not_help: Array = app_rows.keys().filter(func(named: String) -> bool:
		return not help_homes.has(named))
	_check("the logo's menu holds Help's rows about the app and no other (%s%s)" % [", ".join(app_rows.keys()),
		"" if not_help.is_empty() else "; not in Help: " + ", ".join(not_help)],
		not app_rows.is_empty() and not_help.is_empty())
	# Where Find a command says a command lives is the row a person opens:
	# Print instructions… in File (docs/STUDIO_LAYOUT.md's File, menus2; it
	# was File › Export › Instructions…), and in no other menu.
	var home: String = Keymap.menu_row("instructions")
	_check("Print instructions… in File alone (Find a command says %s; in %d menus)" % [home,
		int(homes.get("instructions", 0))], home == "File › " + Keymap.words("instructions")
		and homes.get("instructions", 0) == 1)
	var edit: MenuButton = _shell.menu("Edit")
	edit.show_popup()
	await _frames(10)
	var popup: PopupMenu = edit.get_popup()
	var room: Rect2 = root.get_visible_rect()
	# 25 rows were allowed when Edit was 23 at 60% of a window drawn to its
	# height; the 25th (Find and replace…, swapfind) measured 62% at 1280 x
	# 720. Since the frame a unit is a point at every size (shortscreen): a
	# short window gives the model less height, never the words, so Edit's
	# share of 720 grew with no row added. What a person needs of it is every
	# row in sight: the menu whole in the window, the count what stops another.
	var drawn := Rect2(Vector2(popup.position), Vector2(popup.size))
	_check("Edit has %d rows (at most 25), %d units tall, whole in a window of %d (%s)" % [
		popup.item_count, popup.size.y, roundi(room.size.y), drawn],
		popup.item_count <= 25 and room.encloses(drawn))
	await _shot("edit_menu")
	popup.hide()
	await _frames(4)
	var help: PopupMenu = _shell.menu("Help").get_popup()
	var help_rows: Array = []
	for index: int in help.item_count:
		help_rows.append(help.get_item_text(index))
	# Help as menus2 left it: the searches, the keys and the tour, the docs,
	# a word to the people who make it, the updater's own, the account and
	# About (the app's own menu's rows, every command in one of six menus).
	var help_wanted: Array = ["Search commands and parts", "Search the parts", "A colour by name or number", "",
		"Keys and controls", "What's This?", "Take the tour", "", "Documentation", "Brickworks website", "",
		"Send feedback…", "Report a bug…", ""]
	if not OS.has_feature("web"):
		help_wanted.append_array(["Check for updates…", "Reinstall Brickworks…", "Restart Brickworks", ""])
	help_wanted.append("Account…")
	if OS.has_feature("web"):
		help_wanted.append("Back to brickworks.diy")
	help_wanted.append("About Brickworks")
	_check("Help is the searches, Keys, What's This? and the tour, the docs, Report a bug…, the updater's own, Account and About (%s)"
		% ", ".join(help_rows),
		help_rows == help_wanted)
	var mark: MenuButton = (_main.get("_bar") as ModelBar).mark
	mark.show_popup()
	await _frames(10)
	var app_menu: PopupMenu = mark.get_popup()
	var at: int = _shell.item_index(app_menu, "palette")
	_check("the app's menu has Search commands and parts with its key (\"%s\", %s)" % [
		app_menu.get_item_text(at) if at >= 0 else "none", _shell.key_words("palette")],
		at >= 0 and app_menu.get_item_text(at) == "Search commands and parts"
		and app_menu.get_item_accelerator(at) == KEY_MASK_CMD_OR_CTRL | KEY_K
		and _shell.key_words("palette") == EditVerbs.held_key() + "+K")
	await _shot("app_menu")
	app_menu.id_pressed.emit(app_menu.get_item_id(at))
	app_menu.hide()
	await _frames(6)
	_check("...which opens the box, the keys in it", _palette.visible and _typing())
	# Its first open: in a browser it stood at the window's top over the
	# menu bar, as tall as the window (palfix, 2026-11-27).
	_check("...its first open where it is meant: %s" % _placed_words(), _placed())
	await _shot("first_open")
	await _key(KEY_ESCAPE)
	_check("...and Escape puts it away", not _palette.visible)
	await _keys_from(KEY_P, true, true)
	_check("Ctrl+Shift+P opens it on the desktop", _palette.visible and _typing())
	await _key(KEY_ESCAPE)
	# A beta tester's Beta hub: in the app's menu and the box for a tester
	# alone (Shell.set_early).
	var keys: Array[String] = ["beta_hub"]
	_shell.set_early(keys)
	var tester: bool = _shell.item_index(mark.get_popup(), "beta_hub") >= 0 \
		and "beta_hub" in _palette.matches("beta hub")
	keys.clear()
	_shell.set_early(keys)
	_check("a beta tester has Beta hub in the app's menu and the box, and nobody else (%s)"
		% ", ".join(_palette.matches("beta hub")), tester
		and _shell.item_index(mark.get_popup(), "beta_hub") == -1
		and not "beta_hub" in _palette.matches("beta hub"))
	# The keys list under the model says what I does as the menus and the
	# box do: it said I brickified, which is Ctrl+I; I is X-ray (keysheet).
	var said: Dictionary = {}
	for binding: ControlsHint.Binding in ControlsHint.for_keyboard():
		for key: String in binding.keys:
			said[key.replace("-", "+")] = binding.verb
	_check("the keys list says %s brickifies and I is not that (\"%s\"), as the menus have %s and %s" % [
		_shell.key_words("brickify"), said.get("I", "not listed"), _shell.key_words("brickify"),
		_shell.key_words("xray")], str(said.get(_shell.key_words("brickify"), "")).contains("brickify")
		and not str(said.get("I", "")).contains("brickify") and _shell.key_words("xray") == "I")


## Each command row of [param popup] and its submenus counted into
## [param homes] by its name.
func _count_rows(popup: PopupMenu, ids: Array, homes: Dictionary) -> void:
	for sub: PopupMenu in [popup] + _submenus(popup):
		for index: int in sub.item_count:
			var id: int = sub.get_item_id(index)
			if sub.is_item_separator(index) or id < 0 or id >= ids.size():
				continue
			var named: String = ids[id]
			homes[named] = int(homes.get(named, 0)) + 1


func _submenus(popup: PopupMenu) -> Array[PopupMenu]:
	var out: Array[PopupMenu] = []
	for child: Node in popup.get_children():
		if child is PopupMenu:
			out.append(child as PopupMenu)
			out.append_array(_submenus(child as PopupMenu))
	return out


## Render from the model by keys alone, through Shell.run as its menu row.
func _render_by_keys() -> void:
	_builder.clear_selection()
	root.gui_release_focus()
	await _frames(4)
	var presses: int = 0
	await _keys_from(KEY_K, true)
	presses += 1
	var over: Rect2 = _shell.model_area.get_global_rect()
	var box := Rect2(Vector2(_palette.position), Vector2(_palette.size))
	_check("Ctrl+K opens the box over the model (%s in %s), the keys in its field" % [box, over],
		_palette.visible and _typing() and over.encloses(box))
	var opened_at: Vector2i = _palette.position
	var opened_under: float = over.position.y
	for letter: String in "ren":
		await _type(letter)
		presses += 1
	var rows: Array = _palette.get("_names")
	_check("\"ren\": Render… first (%s)" % ", ".join(rows.slice(0, 3)), not rows.is_empty() and rows[0] == "render")
	_check("...the box stays put as the rows change (%s, opened at %s): %s" % [_palette.position, opened_at,
		_placed_words()], _palette.position == opened_at and _placed(opened_under))
	var list: Tree = _palette.get("_list")
	var heights: Dictionary = {}
	for n: int in mini(rows.size(), CommandPalette.ROWS_SHOWN):
		heights[roundi(list.get_item_area_rect(list.get_root().get_child(n)).size.y)] = true
	_check("...every row as tall as the next (%s)" % ", ".join(heights.keys()), heights.size() == 1)
	# The foot says each row's tip in its two lines: the box keeps its height
	# as the keys go down the rows.
	var tall: Dictionary = {}
	for _n: int in mini(rows.size(), CommandPalette.ROWS_SHOWN) - 1:
		await _key(KEY_DOWN, 1)
		tall[_palette.size.y] = true
	for _n: int in mini(rows.size(), CommandPalette.ROWS_SHOWN) - 1:
		await _key(KEY_UP, 1)
	_check("...and as tall whatever the lit row's tip (%s)" % ", ".join(tall.keys()), tall.size() == 1
		and int(_palette.get("_lit")) == 0)
	# One lit row, the pointer's: it lit a grey row of its own beside the
	# blue one the keys were on.
	var third: TreeItem = list.get_root().get_child(2)
	var row_rect: Rect2 = list.get_item_area_rect(third)
	var at_row: Vector2 = Vector2(_palette.position) + list.get_global_rect().position + row_rect.get_center()
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at_row)
	move.global_position = move.position
	move.relative = Vector2(4, 4)
	Input.parse_input_event(move)
	await _frames(4)
	var lit_rows: int = 0
	for n: int in list.get_root().get_child_count():
		if list.get_root().get_child(n).is_selected(0):
			lit_rows += 1
	_check("...the pointer on the third row lights it, and it alone (lit %d, %d rows lit, the pointer's "
		% [int(_palette.get("_lit")) + 1, lit_rows] + "own grey drawn: %s)" % str(not (
		list.get_theme_stylebox("hovered") is StyleBoxEmpty)), int(_palette.get("_lit")) == 2
		and lit_rows == 1 and list.get_theme_stylebox("hovered") is StyleBoxEmpty)
	# Back over the model, so the keys' row is the first again.
	move = InputEventMouseMotion.new()
	move.position = _as_event(over.get_center() + Vector2(0, over.size.y * 0.4))
	move.global_position = move.position
	Input.parse_input_event(move)
	await _key(KEY_UP, 1)
	await _key(KEY_UP, 1)
	# Up to ROWS_SHOWN; past those it scrolls (German finds "ren" in every -ieren).
	var shown: int = mini(rows.size(), CommandPalette.ROWS_SHOWN)
	var last: Rect2 = list.get_item_area_rect(list.get_root().get_child(shown - 1))
	_check("...the list as tall as its %d rows%s (the last's foot %d, the list %d)" % [shown,
		"" if shown == rows.size() else " of %d, the rest scrolled to" % rows.size(),
		roundi(last.end.y), roundi(list.size.y)], last.end.y <= list.size.y + 1.0
		and list.size.y - last.end.y < last.size.y / 2.0)
	await _shot("render_typed")
	await _key(KEY_ENTER)
	presses += 1
	await _frames(20)
	var dialog: RenderDialog = _main.get("_render")
	_check("Return opens Render: %d key presses from the model (at most 6)" % presses,
		dialog != null and dialog.visible and presses <= 6 and not _palette.visible)
	await _shot("render_open")
	(dialog as RenderDialog).close()
	await _frames(10)
	await _keys_from(KEY_K, true)
	rows = _palette.get("_names")
	_check("opened again, the recent first (%s)" % ", ".join(rows.slice(0, 3)), rows[0] == "render")
	await _key(KEY_ESCAPE)


## Matched by its words and its menu's, in any order, not only by how its
## name starts. A command named by the words comes first, greyed or not
## (Lock with nothing selected), before what can run that only its tooltip
## names (Simulate); of those as well named, what can run now first
## (uxaudit4 item 8): "swing" is the Hinge tool's other name too, which can
## run, so Swing on its hinge, greyed, is second.
func _words() -> void:
	_stand_in()
	for case: Array in [["same colour", "select_colour", 1], ["colour same", "select_colour", 3],
			["turn left", "turn_left", 1], ["xray", "xray", 1], ["export picture", "export_picture", 1],
			["lock", "lock", 1], ["lock", "unlock", 3], ["swing", "swing", 2],
			["bricklink", "export_bricklink", 3], ["import ldraw", "import_ldraw", 1],
			# Buying by the words a person types for it (uxaudit8 #5): "shops"
			# listed stickers and Return took one into hand; "parts list" put
			# its CSV export first, and Return downloaded a file.
			["shops", "shop_settings", 1], ["prices", "shop_settings", 1], ["bricklink keys", "shop_settings", 1],
			["make it cheaper", "make_cheaper", 1], ["cheaper", "make_cheaper", 2],
			["parts list", "parts_list", 1], ["cost", "parts_list", 2]]:
		await _keys_from(KEY_K, true)
		await _type(case[0])
		var rows: Array = _palette.get("_names")
		var at: int = rows.find(case[1])
		_check("\"%s\" finds %s, row %d (in the first %d: %s)" % [case[0], case[1], at + 1, case[2],
			", ".join(rows.slice(0, 3))], at >= 0 and at < int(case[2]))
		await _key(KEY_ESCAPE)
	# The assistant off in Settings: its commands are not found, as they are
	# not in the menus.
	_shell.set_assistant(false)
	var found: Array[String] = _palette.matches("claude")
	_check("with the assistant off, \"claude\" finds none of its commands (%s)" % ", ".join(found),
		found.filter(func(named: String) -> bool: return named in Shell.ASSISTANT_COMMANDS).is_empty())
	_shell.set_assistant(true)
	found = _palette.matches("claude")
	_check("...and on again, Ask Claude is back (%s)" % ", ".join(found.slice(0, 3)), "ask_claude" in found)
	# Make it cheaper… run with no BrickLink keys (this run's own data):
	# Settings › Shops, where they go, and the bar saying why (uxaudit8 #5).
	_shell.run("make_cheaper")
	await _frames(30)
	var controls: Control = _main.get("_controls")
	_check("Make it cheaper… with no keys opens Settings › Shops (%s, %s)" % [
		"shown" if controls != null and controls.is_visible_in_tree() else "not shown",
		str(controls.get("section_shown")) if controls != null else "none"],
		controls != null and controls.is_visible_in_tree() and str(controls.get("section_shown")) == "shops")
	if controls != null:
		controls.hide()
	await _frames(5)


## A part's number lists the part, and Return takes it into hand.
func _a_part() -> void:
	_palette.run_command = _shell.run
	_builder.clear_selection()
	# Of the app's own time, less the main thread's wait for a CPU, the bar
	# three times as long at a load past the box's cores (ProbeTime).
	var span := ProbeTime.Span.new()
	_palette.matches("brick 2 x 4")
	_palette.parts_for("brick 2 x 4")
	var took: float = span.end().own
	await _keys_from(KEY_K, true)
	await _type("3001")
	var rows: Array = _palette.get("_names")
	_check("\"3001\" lists the part first (%s); finding \"brick 2 x 4\" took %s, under %.0f" % [
		", ".join(rows.slice(0, 3)), span.said(), 50.0 * span.slack()], not rows.is_empty()
		and rows[0] == "part:3001" and took < 50.0 * span.slack())
	var list: Tree = _palette.get("_list")
	var scrolled: Array = list.get_children(true).filter(func(child: Node) -> bool:
		return child is VScrollBar and (child as VScrollBar).visible)
	_check("...its %d rows in sight with no scroll bar" % rows.size(), scrolled.is_empty())
	await _shot("a_part")
	# A long name whole while the columns beside it have room: Figure
	# Friends Hand Mirror with Heart… was cut at half the row, "Part 96488"
	# beside it with a third.
	await _key(KEY_ESCAPE)
	await _keys_from(KEY_K, true)
	await _type("hand mirror with heart")
	rows = _palette.get("_names")
	var at: int = rows.find("part:96488")
	var named: String = list.get_root().get_child(at).get_text(0) if at >= 0 else ""
	var font: Font = list.get_theme_font("font")
	var needs: float = font.get_string_size(named, HORIZONTAL_ALIGNMENT_LEFT, -1,
		list.get_theme_font_size("font_size")).x + list.get_theme_constant("inner_item_margin_left") \
		+ list.get_theme_constant("inner_item_margin_right")
	_check("...a long name whole where there is room (\"%s\", %d wide in a column of %d)" % [named,
		roundi(needs), list.get_column_width(0)], at >= 0 and needs <= list.get_column_width(0) + 1.0)
	await _shot("long_name")
	await _key(KEY_ESCAPE)
	await _keys_from(KEY_K, true)
	await _type("3001")
	await _key(KEY_ENTER)
	_check("...and Return takes it into hand (%s, the %s tool)" % [_builder.held_part,
		(_main.get("_verbs") as EditVerbs).mode], _builder.held_part == "3001"
		and (_main.get("_verbs") as EditVerbs).mode == "place" and not _palette.visible)
	(_main.get("_verbs") as EditVerbs).put_away()
	(_main.get("_verbs") as EditVerbs).set_mode("select")
	await _frames(4)


## A command that cannot be used now: greyed, says why, and runs nothing.
func _greyed() -> void:
	_stand_in()
	_builder.clear_selection()
	await _frames(2)
	await _keys_from(KEY_K, true)
	await _type("mirror")
	var rows: Array = _palette.get("_names")
	var item: TreeItem = (_palette.get("_list") as Tree).get_root().get_child(0)
	var why: String = _shell.why_not("mirror")
	# Greyed in the menus' look since menus2 (c4c9a36d3): the faint ink, as a
	# menu's greyed row, where it was the ink at half strength.
	var faint: Color = BwTokens.colour("ink_faint", BwTheme.dark)
	_check("with nothing selected Mirror is listed, greyed in the faint ink, saying why (\"%s\" in %s, \"%s\")" % [
		item.get_text(0), item.get_custom_color(0).to_html(false), item.get_text(1)], rows[0] == "mirror"
		and (item.get_custom_color(0).is_equal_approx(faint) or item.get_custom_color(0).a < 0.6)
		and item.get_text(1) == why and why == "Select a part first")
	# A part where its name has the word, never by a keyword alone: "mirror"
	# listed Minifig Cutlery Spoon (80179, keyword Mirror), and Thorn
	# Mirrored beside Hand Mirror, whose name has the word whole.
	var parts: Array = rows.filter(func(named: String) -> bool: return named.begins_with(CommandPalette.PART))
	var unnamed: Array = parts.filter(func(named: String) -> bool:
		var info: PartLibrary.PartInfo = (_main.get("_library") as PartLibrary).parts.get(
			named.trim_prefix(CommandPalette.PART))
		return info == null or not info.name.to_lower().contains("mirror"))
	_check("...the parts listed have \"mirror\" in their names, whole where one does (%s)" % ", ".join(parts),
		unnamed.is_empty() and "part:96488" in parts and not "part:80179" in parts
		and not "part:73828k02" in parts)
	await _shot("greyed")
	await _key(KEY_ENTER)
	var foot: Label = _palette.get("_foot")
	_check("...Return runs nothing and says why there (\"%s\"), the words still being typed"
		% foot.text, _ran.is_empty() and _palette.visible and foot.text.contains(why)
		and _typing() and (_palette.get("_field") as LineEdit).is_editing())
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_check("Escape puts it away, the keys back with the model", not _palette.visible
		and root.gui_get_focus_owner() == null)


## Every command in the shell's table, found by its words and run from the
## box by Down and Return: handed to Shell.run, as its menu row hands it.
func _every_command() -> void:
	_stand_in()
	(_main.get("_verbs") as EditVerbs).select_by("all")
	await _frames(4)
	var names: Array = (_shell.get("_commands") as Dictionary).keys()
	var ran: int = 0
	var greyed: int = 0
	var unlisted: Array[String] = []
	var wrong: Array[String] = []
	var deepest: int = 0
	for named: String in names:
		if named == "palette":
			continue
		if _shell._shown([named]).is_empty():
			unlisted.append(named)
			continue
		await _keys_from(KEY_K, true)
		if not _palette.visible:
			wrong.append("%s: the box did not open" % named)
			continue
		await _type(_shell.command(named).words)
		var rows: Array = _palette.get("_names")
		var at: int = rows.find(named)
		deepest = maxi(deepest, at)
		if at < 0 or at >= CommandPalette.ROWS_SHOWN:
			wrong.append("%s: row %d for \"%s\"" % [named, at + 1, _shell.command(named).words])
			await _key(KEY_ESCAPE)
			continue
		var item: TreeItem = (_palette.get("_list") as Tree).get_root().get_child(at)
		var why: String = _shell.why_not(named)
		if item.get_text(2) != _shell.key_words(named) \
				or item.get_text(1) != (why if not why.is_empty() else _palette.where(named)):
			wrong.append("%s: its row says \"%s\", \"%s\"" % [named, item.get_text(1), item.get_text(2)])
		for _n: int in at:
			await _key(KEY_DOWN, 0)
		_ran.clear()
		await _key(KEY_ENTER)
		if _shell.can(named):
			ran += 1
			if _ran != [named] or _palette.visible:
				wrong.append("%s: ran %s" % [named, str(_ran)])
		else:
			greyed += 1
			if not _ran.is_empty() or not _palette.visible:
				wrong.append("%s: greyed, but ran %s" % [named, str(_ran)])
			await _key(KEY_ESCAPE)
	_check("every command found by its words, its key and menu on its row, and Return hands it to "
		+ "Shell.run: %d run, %d greyed with why and not run, the deepest on row %d; %s%s" % [ran,
		greyed, deepest + 1, "not listed here: " + ", ".join(unlisted) if not unlisted.is_empty() else "",
		"" if wrong.is_empty() else "; wrong: " + "; ".join(wrong.slice(0, 12))],
		wrong.is_empty() and ran > 120 and unlisted.all(func(named: String) -> bool:
			# In a browser alone, or a beta tester's alone.
			return named in Shell.WEB_ONLY or Shell.EARLY_COMMANDS.has(named)))
	_builder.clear_selection()


## A8: the menu on a part, opened by a right click on it, holds what is
## done to a part, each with its key, and each runs from there.
func _part_menu() -> void:
	_palette.run_command = _shell.run
	_main.call("clear_model")
	await _frames(4)
	_put("3001", 4, Vector3(-60, 24, 20))
	_put("3001", 4, Vector3(-60, 48, 20))
	_put("3001", 1, Vector3(60, 24, 20))
	# A hinge brick's base and top on a brick, as handbuild_probe swings it.
	_put("3004", 15, Vector3(0, 24, 10))
	_put("3937", 7, Vector3(0, 48, 10))
	_put("3938", 7, Vector3(0, 48, 10))
	_camera.frame(AABB(Vector3(-90, 0, -20), Vector3(180, 80, 80)))
	await _frames(30)
	var red: int = _brick_of("3001", 4)
	var hinged: int = _brick_of("3938", 7)
	var menu: PopupMenu = await _right_click(red)
	var words: PackedStringArray = []
	for index: int in menu.item_count:
		words.append("-" if menu.is_item_separator(index) else menu.get_item_text(index))
	print("    the menu on a part: %s" % " | ".join(words))
	# Since menus2 the rarer of them are a level down, as menu.png groups
	# them: Select by › the same part and colour, Build steps › the step
	# moves, Change parts › Swing on its hinge; Duplicate and Replace… on
	# the menu itself.
	var keyed: Array[String] = []
	var where: PackedStringArray = []
	for named: String in ["duplicate", "replace", "select_part", "select_colour", "step_prev",
			"step_next", "swing"]:
		var row: Array = _row_of(menu, named)
		var key: String = _shell.key_words(named)
		var held: PopupMenu = row[0]
		var at: int = row[1]
		var shows: bool = at >= 0 and (key.is_empty() or held.get_item_accelerator(at) != 0
			or held.get_item_text(at).ends_with(key))
		if not shows:
			keyed.append(named)
		where.append("%s%s" % ["" if held == menu else str(held.name) + " › ", named])
	_check("a right click on a part holds Duplicate, Replace, Select by › the same part and colour, "
		+ "Build steps › the step moves and Change parts › Swing on its hinge, each with its key (%s)%s"
		% [", ".join(where), "" if keyed.is_empty() else ": not " + ", ".join(keyed)], keyed.is_empty())
	_check("...Swing on its hinge greyed on a part on studs", _greyed_row(menu, "swing"))
	await _shot("part_menu")
	menu.hide()
	await _frames(4)
	# Each from the menu.
	await _from_menu(red, "select_part")
	_check("Select the same part takes every 3001 (%d)" % _builder.selection.size(),
		_builder.selection.size() == 3)
	await _from_menu(red, "select_colour")
	_check("Select the same colour takes the two red (%d)" % _builder.selection.size(),
		_builder.selection.size() == 2)
	var before: int = _world.brick_count()
	await _from_menu(red, "duplicate")
	# ux14: beside the selection at once, seated, nothing in hand.
	_check("Duplicate puts a copy beside it (%d to %d parts)" % [before, _world.brick_count()],
		not _builder.is_carrying() and _world.brick_count() > before)
	_builder.undo()
	await _frames(4)
	# The blue brick, with nothing on it, for what changes the part clicked.
	# The menu is there only with nothing in hand, so Replace… from it lists
	# the parts like the one clicked in the bin, where a click swaps it
	# (likethis_probe swaps from there): the last part held, a 3003 here,
	# is never put in its place unchosen, as it was (fullwalk).
	var blue: int = _brick_of("3001", 1)
	_builder.held_part = "3003"
	var depth: int = _builder.history_depth()
	await _from_menu(blue, "replace")
	await create_timer(SideDock.SLIDE_SECONDS * 2.0).timeout
	var bin: PartsBin = _main.get("_bin")
	# Under the studio's frame the parts browser stands where the bin was, and
	# shows the bin's Like this in its place (ngint).
	var dock: Control = _main.call("parts_dock") if _main.get("_frame") != null else null
	var shown: bool = bin.is_visible_in_tree() or (dock != null and dock.is_visible_in_tree()
		and str(dock.get("_place")) == "Like this")
	_check("Replace… lists the parts like it in the bin, out (%s of %s, %s), and swaps nothing (%s, %d steps)"
		% [bin.get("_category"), bin.get("_like_of"), "out" if shown else "out of sight",
		_part_of(blue), _builder.history_depth() - depth], str(bin.get("_category")) == PartsBin.LIKE
		and str(bin.get("_like_of")) == "3001" and shown
		and _brick_of("3001", 1) == blue and _brick_of("3003", 1) == 0 and _builder.history_depth() == depth)
	while _builder.history_depth() > depth:
		_builder.undo()
	await _frames(4)
	blue = _brick_of("3001", 1)
	# The first step edit gives the model its worked-out steps (AuthorSteps).
	await _from_menu(blue, "step_next")
	var was: int = _world.get_brick(blue).step
	await _from_menu(blue, "step_next")
	var later: int = _world.get_brick(blue).step
	_check("Move to next step takes it a step later (%d to %d)" % [was, later], later == was + 1)
	await _from_menu(blue, "step_prev")
	_check("Move to previous step takes it back (%d)" % _world.get_brick(blue).step,
		_world.get_brick(blue).step == was)
	var turned: Transform3D = _world.get_brick(hinged).transform
	menu = await _right_click(hinged)
	_check("on the hinge's top, Swing on its hinge is not greyed", _row_of(menu, "swing")[1] >= 0
		and not _greyed_row(menu, "swing"))
	menu.hide()
	await _from_menu(hinged, "swing")
	var angle: float = rad_to_deg(turned.basis.get_rotation_quaternion().angle_to(
		_world.get_brick(hinged).transform.basis.get_rotation_quaternion()))
	_check("...and swings it %.1f degrees on its pin" % angle, absf(angle - EditVerbs.SWING) < 0.5)
	await _ask_claude()


## Ask Claude about this… from the menu on a part, and Ctrl+Shift+K
## (handbuild_probe's until reds18, re-homed in reds20; noai_probe presses
## the key only with the assistant off and back on): the assistant opens
## with a chip saying what the next request is about, Ctrl+Shift+K on two
## parts says two, and the chip's ×, clicked, takes it back to the whole
## model.
func _ask_claude() -> void:
	print("\nAsk Claude about a part: its chip, Ctrl+Shift+K and the chip's ×")
	var chat: ChatPanel = _main.get("_chat")
	var assistant: Assistant = _main.get("_assistant")
	var blue: int = _brick_of("3001", 1)
	var red: int = _brick_of("3001", 4)
	await _from_menu(blue, "ask_claude")
	await create_timer(SideDock.SLIDE_SECONDS + 0.3).timeout
	await _frames(6)
	var words: Label = chat.get("_chip_words")
	var chip: Control = chat.get("_chip")
	_check("Ask Claude about this… on a part opens the assistant with a chip: \"%s\"" % words.text,
		chip.is_visible_in_tree() and words.text == "About 1 selected part" and assistant.focus != null
		and assistant.focus.ids.keys() == [blue])
	await _shot("ask_claude_chip")
	# Two picked in the model, which takes the keys back from the brief box.
	root.gui_release_focus()
	_builder.clear_selection()
	_builder.select_brick(blue, false)
	_builder.select_brick(red, true)
	await _frames(4)
	_check("Ask Claude has its key, %s" % _shell.key_words("ask_claude"),
		_shell.key_words("ask_claude") == "Ctrl+Shift+K")
	await _keys_from(KEY_K, true, true)
	await _frames(6)
	_check("Ctrl+Shift+K asks about the two (\"%s\", %d)" % [words.text,
		assistant.focus.ids.size() if assistant.focus != null else 0],
		chip.is_visible_in_tree() and words.text == "About 2 selected parts" and assistant.focus != null
		and assistant.focus.ids.size() == 2)
	var cross: Button = chat.get("_chip_clear")
	_check("the chip's × is in sight", cross != null and cross.is_visible_in_tree())
	if cross != null and cross.is_visible_in_tree():
		var at: Vector2 = cross.get_global_rect().get_center()
		# The window's own pointer there too: a button counts a press only
		# while hovered (BaseButton).
		Input.warp_mouse(_as_event(at))
		var move := InputEventMouseMotion.new()
		move.position = _as_event(at)
		move.global_position = move.position
		Input.parse_input_event(move)
		await _frames(3)
		for down: bool in [true, false]:
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.pressed = down
			press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
			press.position = _as_event(at)
			press.global_position = press.position
			Input.parse_input_event(press)
			await _frames(2)
		await _frames(4)
		_check("...and clicked takes it back to the whole model (chip %s, focus %s)" % [
			"shown" if chip.visible else "gone", "on %d" % assistant.focus.ids.size() if assistant.focus != null else "none"],
			not chip.visible and assistant.focus == null)
	_builder.clear_selection()
	(_main.get("_chat_dock") as SideDock).set_open(false)
	await _frames(6)


## The menu, or the submenu of it, that holds [param named]'s row, and the
## row's index there (-1 in none).
func _row_of(menu: PopupMenu, named: String) -> Array:
	for held: PopupMenu in [menu] + _submenus(menu):
		var at: int = _shell.item_index(held, named)
		if at >= 0:
			return [held, at]
	return [menu, -1]


## Whether [param named]'s row is greyed as a person sees it: a submenu's
## rows are made current as it opens (Shell._refresh on about_to_popup).
func _greyed_row(menu: PopupMenu, named: String) -> bool:
	var row: Array = _row_of(menu, named)
	var held: PopupMenu = row[0]
	if int(row[1]) < 0:
		return false
	if held != menu:
		held.about_to_popup.emit()
	return held.is_item_disabled(int(row[1]))


## A right click on [param brick_id], then its row of [param named] chosen,
## in the menu or the submenu holding it, as a person points through to it.
func _from_menu(brick_id: int, named: String) -> void:
	_builder.clear_selection()
	await _frames(2)
	var menu: PopupMenu = await _right_click(brick_id)
	if _builder.selection.keys() != [brick_id]:
		print("    (the right click for %s took %s, not %d)" % [named, str(_builder.selection.keys()), brick_id])
	var row: Array = _row_of(menu, named)
	var held: PopupMenu = row[0]
	if int(row[1]) >= 0:
		if held != menu:
			held.about_to_popup.emit()
		held.id_pressed.emit(held.get_item_id(int(row[1])))
	else:
		print("    (no row of %s in the menu on a part)" % named)
	menu.hide()
	await _frames(6)


func _right_click(brick_id: int) -> PopupMenu:
	var at: Vector2 = _camera.unproject_position(_world.get_brick(brick_id).transform.origin
		+ Vector3(0, -12, 0))
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = move.position
	Input.parse_input_event(move)
	await _frames(2)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = down
		event.position = _as_event(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(4)
	return _shell.context


func _put(part: String, colour: int, at: Vector3) -> void:
	var where := Transform3D(Basis.IDENTITY, at)
	_builder.register(_world.add_brick(part, colour, where), part, where)


func _brick_of(part: String, colour: int) -> int:
	for brick: BrickWorld.Brick in _world.bricks():
		if brick.part_id == part and brick.color_code == colour and not _store.scenery.has(brick.id):
			return brick.id
	return 0


func _part_of(brick_id: int) -> String:
	var brick: BrickWorld.Brick = _world.get_brick(brick_id)
	return brick.part_id if brick != null else "gone"


## What the box chooses is recorded, not run.
func _stand_in() -> void:
	_ran.clear()
	_palette.run_command = func(named: String) -> bool:
		_ran.append(named)
		return true


func _typing() -> bool:
	var field: LineEdit = _palette.get("_field")
	return field.has_focus()


## Whether the box is where it is meant: wholly in the window, and under the
## top of the model's part of it, so the menu bar, the toolbar and the
## model's banners over that are in sight; that top as it was when the box
## opened ([param floor]), if given: a banner come since moves it down, and
## the box stays put.
func _placed(floor: float = -1.0) -> bool:
	var room: Rect2 = root.get_visible_rect()
	var box := Rect2(Vector2(_palette.position), Vector2(_palette.size))
	var top: float = floor if floor >= 0.0 else _shell.model_area.get_global_rect().position.y
	return _palette.visible and room.encloses(box) and box.size.y > 0.0 and box.position.y >= top


func _placed_words() -> String:
	return "the box %s in the window %s, the model's part from y %d" % [
		Rect2(Vector2(_palette.position), Vector2(_palette.size)), root.get_visible_rect().size,
		roundi(_shell.model_area.get_global_rect().position.y)]


func _type(text: String) -> void:
	for letter: String in text:
		for down: bool in [true, false]:
			var event := InputEventKey.new()
			event.unicode = letter.unicode_at(0)
			event.pressed = down
			Input.parse_input_event(event)
	await _frames(2)


func _key(code: Key, settle: int = 3) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _frames(settle)


## A key with Ctrl, and Shift, as a person holds them.
func _keys_from(code: Key, ctrl: bool, shift: bool = false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.ctrl_pressed = ctrl
		event.shift_pressed = shift
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
	await _frames(4)


func _as_event(at: Vector2) -> Vector2:
	var rect: Vector2 = root.get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	return at * (window / rect)


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _shot(named: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path("res://shots/palette/%s_%s.png" % [named, _size])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("    picture: %s" % path)
