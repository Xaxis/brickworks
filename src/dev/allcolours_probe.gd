## Every way to the colours opens one picker a person can use (allcolours,
## 12-07: "the 'all colors' and the resizable inner menu system is completely
## broken ... user can't access that when they click on it").
##
##   godot --path . --resolution 1440x900 --script src/dev/allcolours_probe.gd -- --pictures=DIR
##   PROBE_SIZE=1280x720 tools/probe.sh allcolours_probe --pictures=DIR
##
## The app's main scene in Full, and each way a person takes to every colour,
## pressed where it is drawn as the mouse presses it (the pointer over it
## first, then down and up): the parts' "All N colours" at the left panel's
## foot with a part in hand (3001); the inspector's "All colours" with a part
## selected; the colours' command with neither (Shift+C, Help's row, the held
## right button's ring). Each must open the one picker (a headed BwPopover
## holding the colours) hanging from what was pressed (from the parts' link
## for the command): wholly inside the window, in the menu look (rounded, a
## shadow), on top (a swatch in it hears the click), its search field and
## its scrolling grid in it, the part's own colours first each with its set
## count, the colour in use lit, and no fold that empties it. A swatch
## clicked is taken (the colour for new parts, or the selection painted) and
## the picker goes; opened again the same way, Escape, its × and a click
## beside it each put it away. Dark, then light. --pictures=DIR (not --out,
## the app's export).
## Then (handbuild's, re-homed in reds20) a colour by its name typed, as a
## builder reads it off a parts list: with 3001 in hand, Shift+C, "light
## grey", "dark gray", "71", "Light Bluish" each named first and Enter taking
## it into hand, the field emptied and the keys given back.
## Since splitpanel (12-09) the parts' All colours and the colours' command
## grow the Parts panel's docked colours in place into the same picker, no
## popover (_judge_docked); the inspector's keeps its popover, as there is
## no dock there.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = "user://allcolours"
var _tag: String = ""
var _popovers: int = 0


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
		elif arg.begins_with("--tag="):
			_tag = arg.trim_prefix("--tag=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	root.child_entered_tree.connect(func(node: Node) -> void:
		if node is BwPopover:
			_popovers += 1)
	ShellPrefs.kept_by_a_check = true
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
	var library: PartLibrary = _main.get("_library")
	for _n: int in 900:
		if library.search_ready():
			break
		await process_frame
	var world: BrickWorld = _main.get("_world")
	for _n: int in 600:
		if world.brick_count() > 0:
			break
		await process_frame
	await _settle()
	var size: Vector2i = DisplayServer.window_get_size()
	var tag: String = _tag if not _tag.is_empty() else "%dx%d" % [size.x, size.y]
	print("allcolours: a %d x %d window" % [size.x, size.y])
	var dock: PartsDock = _main.call("parts_dock")
	_check("the parts browser holds no colours panel of its own that no one could open",
		dock.find_child("Colours", true, false) == null and dock.find_child("AllColours", true, false) == null)
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		print("\n%s" % ("dark" if dark else "light"))
		await _paths(tag + ("_dark" if dark else "_light"))
	BwTheme.set_dark(self, true)
	await _settle()
	await _by_name(tag)
	_finish()


## A colour by its name or number, typed (handbuild_probe's until reds18,
## re-homed in reds20): with a part in hand, Shift+C puts the keys in the
## colours' search, the words name the colour first, and Enter takes it into
## hand, the field emptied and the keys given back; each time again from
## Shift+C, as a builder reading a parts list does. The old greys (7 Light
## Grey, 8 Dark Grey), all over older sets, are not in Common and look like
## the bluish greys beside them: the CAD task test put 3 parts of 8 in the
## wrong colour for want of them.
func _by_name(tag: String) -> void:
	print("\na colour by its name, typed")
	var builder: Builder = _main.get("_builder")
	var dock: PartsDock = _main.call("parts_dock")
	builder.clear_selection()
	dock.search_for("3001")
	for _n: int in 600:
		if dock.answered_for == "3001" and not dock.searching():
			break
		await process_frame
	dock.take_first()
	await _settle()
	var n: int = 0
	for asked: Array in [["light grey", 7], ["dark gray", 8], ["71", 71], ["Light Bluish", 71], ["light grey", 7]]:
		n += 1
		await _key(KEY_C, true)
		await _settle()
		var picker: ColourPicker = dock.docked_picker()
		var field: LineEdit = picker.search_field() if picker != null else null
		_check("Shift+C puts the keys in the colours' search (%s; it says \"%s\")" % [root.gui_get_focus_owner(),
			field.text if field != null else ""], field != null and field.is_visible_in_tree() and field.has_focus())
		if field == null:
			break
		await _type(str(asked[0]))
		await _frames(6)
		var listed: Array[int] = picker.listed()
		_check("  \"%s\" names %d first (%s)" % [asked[0], asked[1], str(listed.slice(0, 3))],
			not listed.is_empty() and listed[0] == int(asked[1]))
		if n == 1:
			await _shot(tag + "_8_by_name")
		await _key(KEY_ENTER)
		await _settle()
		_check("  Enter: %d in hand (%d), the field emptied (\"%s\") and the keys given back (%s)" % [asked[1],
			builder.held_color, field.text, root.gui_get_focus_owner()], builder.held_color == int(asked[1])
			and field.text.is_empty() and not field.has_focus())
	dock.colours_split().reset()
	builder.empty_hand()
	await _settle()


func _key(code: Key, shift: bool = false) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.shift_pressed = shift
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame
	await _frames(3)


## Words as a keyboard types them, a character a key.
func _type(text: String) -> void:
	for letter: String in text:
		for down: bool in [true, false]:
			var key := InputEventKey.new()
			key.keycode = OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE
			key.unicode = letter.unicode_at(0)
			key.pressed = down
			Input.parse_input_event(key)
			Input.flush_buffered_events()
			await process_frame


func _paths(tag: String) -> void:
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var shell: Shell = _main.get("_shell")
	var dock: PartsDock = _main.call("parts_dock")
	var library: PartLibrary = _main.get("_library")
	builder.clear_selection()
	# 1. A part in hand (3001), its "All N colours" at the left panel's foot.
	dock.search_for("3001")
	for _n: int in 600:
		if dock.answered_for == "3001" and not dock.searching():
			break
		await process_frame
	dock.take_first()
	await _settle()
	var link: Button = dock.controls_by_name().get("parts_all_colours")
	_check("\"%s\" is in sight at the left panel's foot, %s in hand" % [link.text if link != null else "",
		builder.held_part], link != null and link.is_visible_in_tree() and _inside(link.get_global_rect()))
	if link == null:
		return
	var part: String = PartsBin.said_name(library.parts.get(builder.held_part))
	await _click(link)
	var to: int = 1 if builder.held_color != 1 else 14
	# Where the panel is docked, its colours grow in place into the picker
	# (splitpanel): no popover; All colours again puts them back.
	await _judge_docked("the parts' \"%s\"" % link.text, dock, tag + "_1_parts_all", part, to)
	if dock.docked_picker() != null:
		await _click(link)
		await _settle()
		_check("  \"%s\" again: the colours back as they were" % link.text, dock.docked_picker() == null)
	builder.empty_hand()
	await _folds(tag, dock, link)
	# Selected as a person selects, with Select (a colour picked with Place on
	# is the next part's, Main._swatch_paints).
	shell.run("mode_select")
	await _settle()
	# 2. A part selected, the inspector's "All colours".
	var chosen: BrickWorld.Brick = null
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		if brick is BrickWorld.Brick and str((brick as BrickWorld.Brick).part_id).begins_with("3004"):
			chosen = brick
			break
	if chosen != null:
		builder.select_brick(chosen.id, false)
		await _settle()
		var card: Control = _main.get("_selection_card")
		var all: Button = card.call("controls_by_name").get("inspect_all_colours") if card != null else null
		# Where the layout folds the inspector (1280 x 720), opened as a person
		# opens it: Properties.
		if all != null and not all.is_visible_in_tree():
			shell.run("show_properties")
			await _settle()
		_check("the inspector's \"All colours\" is in sight with a part selected", all != null
			and all.is_visible_in_tree() and _inside(all.get_global_rect()))
		if all != null:
			var was: int = chosen.color_code
			var open_all := func() -> void: await _click(all)
			await open_all.call()
			var paint: int = 14 if was != 14 else 2
			var selected: String = PartsBin.said_name(library.parts.get(chosen.part_id))
			var painted := func() -> bool:
				var now: BrickWorld.Brick = world.get_brick(chosen.id)
				return now != null and now.color_code == paint
			await _judge("the inspector's \"All colours\"", all, tag + "_2_inspector_all", selected, paint,
				painted, open_all)
			if world.get_brick(chosen.id) != null and world.get_brick(chosen.id).color_code != was:
				builder.undo()
			await _settle()
		builder.clear_selection()
		await _settle()
	# 3. The colours' command, nothing in hand or selected: Shift+C, Help's
	# row, the ring's All colours. It hangs from the parts' link.
	shell.run("find_colour")
	await _settle()
	var then: int = 4 if builder.held_color != 4 else 1
	await _judge_docked("the colours' command (Shift+C, the ring's All colours)", dock, tag + "_3_command", "",
		then)
	dock.colours_split().reset()
	builder.empty_hand()
	await _settle()


## All colours grown in the Parts panel folds back as a popover goes
## (uxaudit8 #10: it stood over two thirds of the panel for the rest of the
## session, Escape did nothing, one row of parts left): Escape, a press on the
## model, and the selection it was opened over going each put the colours
## back as they were and the parts grid has its room again; Escape does
## nothing else, and the grown height is never kept as the colours' own.
func _folds(tag: String, dock: PartsDock, link: Button) -> void:
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var shell: Shell = _main.get("_shell")
	var grid: Control = dock.find_child("Grid", true, false) as Control
	var split: BwSplit = dock.colours_split()
	if grid == null or split == null:
		_check("the parts grid and the colours' split are there", false)
		return
	shell.run("mode_select")
	await _settle()
	var tall_before: float = grid.size.y
	var kept_before: Variant = (ShellPrefs.value(BwSplit.KEPT) as Dictionary).duplicate() \
		if ShellPrefs.value(BwSplit.KEPT) is Dictionary else null
	var some: BrickWorld.Brick = null
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		if brick is BrickWorld.Brick:
			some = brick
			break
	for way: String in ["Escape", "a press on the model", "the selection going"]:
		if way == "the selection going" and some != null:
			builder.select_brick(some.id, false)
			await _settle()
		var selected: int = builder.selection.size()
		await _click(link)
		await _settle()
		_check("%s: All colours grows the colours over the parts (grid %d of %d high)" % [way, roundi(grid.size.y),
			roundi(tall_before)], dock.all_colours_grown() and grid.size.y < tall_before - 40.0)
		if way == "Escape":
			await _shot(tag + "_4_grown")
		var parts: int = world.brick_count()
		match way:
			"Escape":
				for down: bool in [true, false]:
					var key := InputEventKey.new()
					key.keycode = KEY_ESCAPE
					key.physical_keycode = KEY_ESCAPE
					key.pressed = down
					root.push_input(key)
					await process_frame
			"a press on the model":
				var room: Rect2 = _main.call("_model_rect")
				await _click_at(room.position + room.size * Vector2(0.5, 0.85))
			_:
				builder.clear_selection()
		await _settle()
		_check("  %s folds them back, the parts grid as tall as before (%d, %d before)" % [way,
			roundi(grid.size.y), roundi(tall_before)], not dock.all_colours_grown()
			and dock.docked_picker() == null and absf(grid.size.y - tall_before) <= 2.0)
		if way == "Escape":
			_check("  and does nothing else (%d selected, %d before; %d parts, %d before)" % [
				builder.selection.size(), selected, world.brick_count(), parts],
				builder.selection.size() == selected and world.brick_count() == parts)
			await _shot(tag + "_5_folded")
	var kept_now: Variant = ShellPrefs.value(BwSplit.KEPT)
	_check("the grown height was never kept as the colours' own", str(kept_now) == str(kept_before))
	builder.clear_selection()
	await _settle()


## The colours grown in place after [param how] (splitpanel): the one
## picker in the Parts panel's colours, no popover, wholly in the window, its
## search with the keys, [param part]'s own colours first where one is
## named; a click on [param code] takes it and the picker stays, lit on it.
func _judge_docked(how: String, dock: PartsDock, picture: String, part: String, code: int) -> void:
	await _settle()
	var picker: ColourPicker = dock.docked_picker()
	_check("%s grows the Parts panel's colours into the picker in place, no popover" % how,
		picker != null and picker.is_visible_in_tree() and BwPopover.current() == null)
	await _shot(picture)
	if picker == null:
		return
	_check("  wholly inside the window and the panel", _inside(picker.get_global_rect())
		and dock.get_global_rect().grow(1.0).encloses(picker.get_global_rect()))
	var field: LineEdit = picker.search_field()
	_check("  its search, with the keys (%s)" % [root.gui_get_focus_owner()], field != null
		and field.is_visible_in_tree() and root.gui_get_focus_owner() == field)
	_check("  the picker in sight for the keys is it", _main.get("_colour_picker") == picker)
	if not part.is_empty():
		var heading: Label = picker.find_child("PartColoursTitle", true, false) as Label
		_check("  \"%s\" first" % (heading.text if heading != null else ""), heading != null
			and heading.text == tr("%s comes in") % part)
	var swatch: Control = _swatch(picker, code)
	if swatch != null:
		var scroll: ScrollContainer = picker.find_child("colour_scroll", true, false) as ScrollContainer
		if scroll != null:
			scroll.ensure_control_visible(swatch)
			await _frames(4)
		var heard: int = await _click(swatch)
		await _settle()
		_check("  colour %d's swatch hears the click, and is taken (%d)" % [code,
			int(_main.get("_builder").held_color)], heard == 2 and int(_main.get("_builder").held_color) == code)
	_check("  the picker stays, lit on it", dock.docked_picker() == picker and picker.chosen == code)


## The picker open after [param how], hanging from [param anchor]: where it
## is, what it holds ([param part]'s own colours first, when one is named),
## that a click on [param code]'s swatch is taken ([param taken]) and puts it
## away; then opened again by [param again] and put away by Escape, its ×
## and a click beside it.
func _judge(how: String, anchor: Control, picture: String, part: String, code: int, taken: Callable,
		again: Callable) -> void:
	await _settle()
	var popover: BwPopover = BwPopover.current()
	_check("%s opens the colour picker" % how, popover != null)
	await _shot(picture)
	if popover == null:
		return
	var panel: Control = popover.get("_panel")
	var at: Rect2 = popover.panel_rect()
	var window: Rect2 = root.get_visible_rect()
	var from: Rect2 = anchor.get_global_rect()
	print("    the picker at %s in a %s window, from %s at %s" % [at, window.size, anchor.name, from])
	_check("  wholly inside the window", _inside(at))
	_check("  hanging from what was pressed (beside it, over its width)",
		at.position.x <= from.end.x and at.end.x >= from.position.x
		and (absf(at.end.y + BwPopover.GAP - from.position.y) < 1.5 or absf(at.position.y - BwPopover.GAP
		- from.end.y) < 1.5 or at.intersects(from)))
	var face: StyleBoxFlat = panel.get_theme_stylebox(&"panel") as StyleBoxFlat
	_check("  in the menu look: rounded, one shadow (%s)" % [face],
		face != null and face.corner_radius_top_left > 0 and face.shadow_size > 0)
	var above: Array[String] = []
	for layer: Node in root.find_children("*", "CanvasLayer", true, false):
		var canvas := layer as CanvasLayer
		if canvas == popover or not canvas.visible or canvas.layer < popover.layer:
			continue
		for child: Node in canvas.get_children():
			var control := child as Control
			if control != null and control.is_visible_in_tree() and control.mouse_filter != Control.MOUSE_FILTER_IGNORE \
					and control.get_global_rect().intersects(at):
				above.append("%s/%s (layer %d)" % [canvas.name, control.name, canvas.layer])
	_check("  no layer over it (%s)" % ", ".join(above), above.is_empty())
	var title: Label = panel.find_child("Title", true, false) as Label
	var shut: Button = popover.close_button()
	_check("  titled \"%s\" with a ×" % (title.text if title != null else ""), title != null
		and title.is_visible_in_tree() and shut != null and shut.is_visible_in_tree()
		and at.encloses(shut.get_global_rect()))
	var field: LineEdit = null
	for edit: Node in panel.find_children("*", "LineEdit", true, false):
		if (edit as Control).is_visible_in_tree():
			field = edit
			break
	_check("  its search field in it (%s)" % (field.placeholder_text if field != null else ""),
		field != null and at.encloses(field.get_global_rect()))
	var scroll: ScrollContainer = null
	for one: Node in panel.find_children("*", "ScrollContainer", true, false):
		if (one as Control).is_visible_in_tree():
			scroll = one
			break
	_check("  its colours scroll inside it (%s tall)" % (scroll.size.y if scroll != null else 0.0),
		scroll != null and at.encloses(scroll.get_global_rect()) and scroll.size.y >= 120.0
		and scroll.get_v_scroll_bar().max_value > scroll.size.y)
	# The one picker (ColourPicker, uxfixD), not the hidden bin's grid lent.
	_check("  the one colour picker (ColourPicker) in it",
		panel.find_children("*", "ColourPicker", true, false).size() == 1)
	if not part.is_empty():
		var heading: Label = panel.find_child("PartColoursTitle", true, false) as Label
		var flow: Control = panel.find_child("PartColours", true, false) as Control
		var counts: Array[String] = []
		if flow != null:
			for cell: Node in flow.get_children():
				if not str(cell.get("sub")).is_empty():
					counts.append(str(cell.get("sub")))
		# First after the app's Common colours, which every picker leads with
		# (uxaudit6 item 8, uxfixL; uxfixd_probe reads it so too).
		var common: Label = panel.find_child("CommonTitle", true, false) as Label
		_check("  \"%s\" first after Common, each colour with its count (%s)" % [
			heading.text if heading != null else "", ", ".join(counts.slice(0, 4))], heading != null
			and heading.text == tr("%s comes in") % part and common != null and common.get_index() == 0
			and flow != null and flow.get_index() == heading.get_index() + 1 and heading.get_index() == 2
			and not counts.is_empty() and counts[0].ends_with(" sets"))
		# Every swatch of that grid with its count, and the colours no set has
		# under "Also made in" with none: a blank among counts read as a fault,
		# and so did a row of "0 sets" (polish4).
		var uncounted: Array[String] = []
		var zero: Array[String] = []
		for cell: Node in flow.get_children() if flow != null else []:
			var said: String = str(cell.get("sub")).strip_edges()
			if said.is_empty():
				uncounted.append(str(cell.name))
			elif said.begins_with("0 "):
				zero.append(str(cell.name))
		var also: Control = panel.find_child("PartColoursAlso", true, false) as Control
		var also_counted: int = 0
		for cell: Node in also.get_children() if also != null else []:
			also_counted += 1 if not str(cell.get("sub")).is_empty() else 0
		_check("  every colour there says its count (%d of %d), none \"0 sets\"; %d more under Also made in, none counted"
			% [flow.get_child_count() - uncounted.size() if flow != null else 0,
			flow.get_child_count() if flow != null else 0, also.get_child_count() if also != null else 0],
			flow != null and uncounted.is_empty() and zero.is_empty() and also_counted == 0)
	# Lit wherever it is (the part's row and its group), and nothing else lit.
	var lit: int = int(_main.call("_colour_in_use"))
	var marked: int = 0
	var wrong: Array[String] = []
	for button: Node in panel.find_children("*", "BaseButton", true, false):
		if not button is ColourPicker.Tile or not (button as Control).is_visible_in_tree():
			continue
		var each: int = (button as ColourPicker.Tile).colour.code
		if (button as ColourPicker.Tile).lit != (each == lit):
			wrong.append("%d %s" % [each, "lit" if each != lit else "unlit"])
		elif each == lit:
			marked += 1
	_check("  the colour in use (%d) lit in each place it is, %d, and no other (%s)" % [lit, marked,
		", ".join(wrong)], marked > 0 and wrong.is_empty())
	var swatch: Control = _swatch(panel, code)
	_check("  colour %d's swatch is in it" % code, swatch != null)
	if swatch == null:
		popover.close()
		await _settle()
		return
	if scroll != null:
		scroll.ensure_control_visible(swatch)
		await _frames(4)
	_check("  colour %d's swatch is in sight in it" % code, at.encloses(swatch.get_global_rect())
		and _inside(swatch.get_global_rect()))
	var heard: int = await _click(swatch)
	await _settle()
	_check("  colour %d's swatch hears the click (nothing over it)" % code, heard == 2)
	_check("  a click on colour %d takes it" % code, taken.call())
	_check("  and puts the picker away", BwPopover.current() == null)
	BwPopover.close_any()
	await _settle()
	# Put away by Escape, its ×, and a click beside it; and nothing else done
	# by them (the click beside it put the part in hand down, once).
	var world: BrickWorld = _main.get("_world")
	for way: String in ["Escape", "its ×", "a click beside it"]:
		var parts: int = world.brick_count()
		await again.call()
		await _settle()
		var open: BwPopover = BwPopover.current()
		if open == null:
			_check("  opened again for %s" % way, false)
			continue
		match way:
			"Escape":
				for down: bool in [true, false]:
					var key := InputEventKey.new()
					key.keycode = KEY_ESCAPE
					key.physical_keycode = KEY_ESCAPE
					key.pressed = down
					root.push_input(key)
					await process_frame
			"its ×":
				await _click(open.close_button())
			_:
				var room: Rect2 = open.panel_rect()
				var beside := Vector2(window.size.x * 0.6, window.size.y * 0.3)
				if room.has_point(beside):
					beside = Vector2(window.size.x * 0.9, window.size.y * 0.5)
				await _click_at(beside)
		await _settle()
		_check("  %s puts it away, and does nothing else (%d parts, %d before)" % [way, world.brick_count(),
			parts], BwPopover.current() == null and world.brick_count() == parts)
		BwPopover.close_any()
		await _settle()


func _swatch(panel: Control, code: int) -> Control:
	for button: Node in panel.find_children("*", "BaseButton", true, false):
		if button is ColourPicker.Tile and (button as ColourPicker.Tile).colour.code == code \
				and (button as Control).is_visible_in_tree():
			return button
	return null


func _inside(at: Rect2) -> bool:
	return root.get_visible_rect().grow(0.5).encloses(at) and at.size.x > 0.0 and at.size.y > 0.0


## A click on [param control]'s middle, as the mouse gives it: the pointer
## moved over it first (a button counts a press only while hovered), then
## down and up. How many of the two it heard: 0 when something else took them.
func _click(control: Control) -> int:
	var heard: Array[int] = [0]
	var hear := func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			heard[0] += 1
	control.gui_input.connect(hear)
	await _click_at(control.get_global_rect().get_center())
	if is_instance_valid(control) and control.gui_input.is_connected(hear):
		control.gui_input.disconnect(hear)
	if heard[0] < 2:
		print("    %s heard %d of the click's 2 (the pointer over %s)" % [control.name, heard[0], _hovered])
	return heard[0]


## What the pointer was over as the last click went down.
var _hovered: String = ""


func _click_at(at: Vector2) -> void:
	# The window's own pointer moved there too: under Xvfb it is outside the
	# window, the window takes no hover from a pushed motion alone, and a
	# button counts a press only while hovered (BaseButton), so every button
	# heard its click and did nothing.
	Input.warp_mouse(at)
	await _frames(3)
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move)
	await _frames(2)
	var over: Control = root.gui_get_hovered_control()
	_hovered = str(over.name) if over != null else "nothing"
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = at
		press.global_position = at
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(press)
		await process_frame


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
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


func _finish() -> void:
	print("")
	if _failures == 0:
		print("allcolours probe: every way to the colours opens one picker, in sight, on top, that takes a colour and goes")
	else:
		print("allcolours probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
