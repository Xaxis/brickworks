## uxfixD (uxaudit4 items 1 and 10): one colour picker that paints, part
## names that differ, the count line that fits, Simple's phone bar.
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixd_probe.gd -- --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/uxfixd_probe.gd -- --phone --pictures=DIR
##   tools/probe.sh uxfixd_probe --pictures=@out ; PROBE_SIZE=390x844 tools/probe.sh uxfixd_probe --phone
##
## At a desk, dark then light: the car (61 parts in 7 colours) selected and
## Blue pressed in the left palette paints all 61, one Undo puts all back;
## nothing selected, Red pressed is the colour in hand and paints nothing;
## the inspector's Colour row for the mixed selection says "7 colours" and
## shows those seven, none ringed, never one empty square; the inspector's
## All colours opens the one picker (ColourPicker) titled All colours, with
## its search, named swatches by kind and Recent, and a swatch in it paints
## the 61; Simple's All colours is the same picker under that name, no grip
## at a desk; "gear 24" lists tiles whose names in sight differ wherever the
## full names do ("…Gear 24 Clutch"), "2x4" too; the count line with nothing
## asked fits its panel, the rest on hover. On a phone (--phone, 390 x 844 at
## a browser's scale): the Colour sheet is the same picker, named swatches;
## Simple's bar keeps the model's name and Share's word, Full alone its way
## back, inside the window. --pictures=DIR keeps each.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = ""
var _phone_run: bool = false


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--phone":
			_phone_run = true
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	Account._clear()
	if _phone_run:
		Phone._on = 1
		Phone._wide = false
		Input.emulate_touch_from_mouse = true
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
	if _phone_run:
		var phone: PhoneShell = _main.get("_phone") as PhoneShell
		if phone != null:
			phone.holds_scale = true
			for link: Dictionary in root.size_changed.get_connections():
				var call: Callable = link["callable"]
				if call.get_method() == &"_match_screen_density":
					root.size_changed.disconnect(call)
			var main_script: GDScript = _main.get_script()
			root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true,
				ShellPrefs.interface_size(), true)
	elif _main.call("controls_layer") != &"full":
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
	print("uxfixd: a %s window, %d parts" % [DisplayServer.window_get_size(), world.brick_count()])
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		var theme: String = "dark" if dark else "light"
		print("\n%s" % theme)
		if _phone_run:
			await _phone(theme)
		else:
			await _desk(theme)
	BwTheme.set_dark(self, true)
	_finish()


# -- at a desk ----------------------------------------------------------------------


func _desk(theme: String) -> void:
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var shell: Shell = _main.get("_shell")
	var dock: PartsDock = _main.call("parts_dock")
	var library: PartLibrary = _main.get("_library")
	builder.empty_hand()
	shell.run("mode_select")
	await _settle()
	# 1. Every part selected, Blue pressed in the palette.
	_select_all(builder, world)
	await _settle()
	var before: Dictionary = _colours_of(world)
	var kinds: int = _distinct(before)
	await _shot(theme + "_1_selected")
	var blue: Control = _palette_swatch(dock, 1)
	_check("the palette's Blue is in sight", blue != null and blue.is_visible_in_tree())
	if blue != null:
		await _click(blue)
		await _settle()
	var after: Dictionary = _colours_of(world)
	var painted: int = 0
	for id: int in after:
		painted += 1 if int(after[id]) == 1 else 0
	_check("%d selected in %d colours, Blue pressed in the palette: %d painted Blue" % [before.size(), kinds,
		painted], painted == before.size() and before.size() > 1)
	await _shot(theme + "_2_palette_blue_painted")
	builder.undo()
	await _settle()
	var undone: Dictionary = _colours_of(world)
	_check("one Undo puts every colour back", undone == before)
	# 2. The inspector's Colour row for the mixed selection.
	var card: Control = _main.get("_selection_card")
	var name_label: Label = card.get("_colour_name") if card != null else null
	var swatches: Control = card.get("_swatches") if card != null else null
	var shown: Array[int] = []
	if swatches != null:
		for child: Node in swatches.get_children():
			if (child as Control).visible:
				shown.append(int(child.get_meta("code", -1)))
	var lit: int = 0
	if swatches != null:
		for child: Node in swatches.get_children():
			lit += 1 if (child as BaseButton).button_pressed else 0
	# The app's one row of colours, as the Parts panel's (uxaudit6 item 8),
	# none ringed for several colours.
	_check("the inspector's Colour row says \"%s\" and shows the app's one row, none ringed (%s)"
		% [name_label.text if name_label != null else "", str(shown)],
		name_label != null and name_label.text == Counted.of(kinds, "colour") and shown.size() >= 5
		and Array(shown) == PartsBin.common_row(-1, shown.size()) and lit == 0)
	await _shot(theme + "_3_inspector_mixed")
	# 3. The inspector's All colours: the one picker, painting the 61.
	var all: Button = card.call("controls_by_name").get("inspect_all_colours") if card != null else null
	_check("the inspector's All colours is named with %d selected" % before.size(), all != null
		and all.is_visible_in_tree())
	if all != null and all.is_visible_in_tree():
		await _click(all)
		await _settle()
		var picker: ColourPicker = _main.get("_colour_picker")
		var popover: BwPopover = BwPopover.current()
		var title: Label = popover.get("_panel").find_child("Title", true, false) as Label if popover != null else null
		_check("the inspector's All colours opens the one picker titled \"%s\"" % (title.text if title != null else ""),
			popover != null and picker != null and picker.is_visible_in_tree() and title != null
			and title.text == tr("All colours"))
		if picker != null:
			_judge_picker(picker, "the desk's All colours")
			await _shot(theme + "_4_all_colours")
			var yellow: Control = picker.swatch(14)
			if yellow != null:
				(picker.get("_scroll") as ScrollContainer).ensure_control_visible(yellow)
				await _frames(4)
				await _click(yellow)
				await _settle()
				var yellowed: Dictionary = _colours_of(world)
				var all_yellow: bool = true
				for id: int in yellowed:
					all_yellow = all_yellow and int(yellowed[id]) == 14
				_check("Yellow in it paints all %d, and the picker goes" % yellowed.size(), all_yellow
					and BwPopover.current() == null)
				builder.undo()
				await _settle()
				_check("Recent leads with Yellow next time", SimpleTray.colours().size() > 0
					and SimpleTray.colours()[0] == 14)
		BwPopover.close_any()
		await _settle()
	# 4. Nothing selected: Red pressed is the colour in hand, nothing painted.
	builder.clear_selection()
	await _settle()
	var still: Dictionary = _colours_of(world)
	var red: Control = _palette_swatch(dock, 4)
	if red != null:
		await _click(red)
		await _settle()
	_check("nothing selected, Red pressed: Red in hand (%d), nothing painted" % builder.held_color,
		builder.held_color == 4 and _colours_of(world) == still)
	# 5. A part in hand, the palette's All colours: its own colours first.
	dock.search_for("3001")
	await _answered(dock, "3001")
	dock.take_first()
	await _settle()
	var link: Button = dock.controls_by_name().get("parts_all_colours")
	if link != null and link.is_visible_in_tree():
		await _click(link)
		await _settle()
		var picker: ColourPicker = _main.get("_colour_picker")
		var first: Label = picker.find_child("PartColoursTitle", true, false) as Label if picker != null else null
		var counted: int = 0
		var flow: Node = picker.find_child("PartColours", true, false) if picker != null else null
		for tile: Node in flow.get_children() if flow != null else []:
			counted += 1 if not str(tile.get("sub")).is_empty() else 0
		# Next after the app's Common colours, which every picker leads with
		# (uxaudit6 item 8).
		var common: Label = picker.find_child("CommonTitle", true, false) as Label if picker != null else null
		_check("with 3001 in hand, \"%s\" first after Common, %d of its colours with their sets" % [
			first.text if first != null else "", counted], first != null and common != null
			and common.get_index() == 0 and first.get_index() == 2 and counted > 0)
		await _shot(theme + "_5_all_colours_3001")
		BwPopover.close_any()
		# Grown in place in the Parts panel's colours (splitpanel): back.
		if dock.colours_split() != null:
			dock.colours_split().reset(false)
		await _settle()
	builder.empty_hand()
	await _settle()
	# 6. Names that differ: gear 24, 2x4.
	for asked: String in ["gear 24", "2x4"]:
		dock.search_for(asked)
		await _answered(dock, asked)
		await _settle()
		var same: Array[String] = []
		var full_names: Dictionary = {}
		var shown_names: Dictionary = {}
		var cut: int = 0
		var grid: Control = dock.get("_grid")
		for cell: Node in grid.get_children() if grid != null else []:
			if not cell is PartsDock.Cell or not (cell as Control).visible:
				continue
			var one: PartsDock.Cell = cell
			if one.info == null:
				continue
			var said: String = PartsBin.said_name(one.info)
			full_names[said] = true
			var name_shown: String = one.name_label.text
			if shown_names.has(name_shown) and str(shown_names[name_shown]) != said:
				same.append(name_shown)
			shown_names[name_shown] = said
			cut += 1 if name_shown.begins_with("…") else 0
		_check("\"%s\": %d names in sight, each as distinct as the parts' own (%d shortened at their start; alike: %s)"
			% [asked, shown_names.size(), cut, str(same)], same.is_empty() and shown_names.size() > 3)
		await _shot(theme + "_6_names_" + asked.replace(" ", "_"))
	dock.search_for("")
	await _settle()
	var status: Label = dock.get("_status")
	var font: Font = status.get_theme_font("font")
	var needs: float = font.get_string_size(status.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		status.get_theme_font_size("font_size")).x
	_check("the count line fits (\"%s\", %.0f of %.0f), the rest on hover (\"%s\")" % [status.text, needs,
		status.size.x, status.tooltip_text], needs <= status.size.x + 0.5 and status.tooltip_text.length()
		> status.text.length())
	await _shot(theme + "_7_count_line")
	# 7. Simple's All colours: the same picker.
	_main.call("use_controls", &"simple")
	await _settle()
	var simple: Control = _main.get("_simple")
	simple.call("open_more", SimpleMore.COLOUR_SHEET)
	await _settle()
	var sheet: SimpleMore = simple.call("more")
	var in_sheet: ColourPicker = sheet.find_child("simple_more_colours", true, false) as ColourPicker
	var grip: Control = sheet.get("_grip")
	_check("Simple's All colours: \"%s\", the one picker, no grip at a desk" % (sheet.get("_title") as Label).text,
		in_sheet != null and in_sheet.is_visible_in_tree() and (sheet.get("_title") as Label).text == tr("All colours")
		and not grip.visible)
	if in_sheet != null:
		_judge_picker(in_sheet, "Simple's")
	await _shot(theme + "_8_simple_all_colours")
	sheet.close()
	_main.call("use_controls", &"full")
	await _settle()


## What every host's picker holds: named swatches by kind, drawn so.
func _judge_picker(picker: ColourPicker, where: String) -> void:
	var headings: Array[String] = []
	for label: Node in picker.find_children("*", "Label", true, false):
		headings.append((label as Label).text)
	var tiles: Array[Node] = picker.find_children("swatch_*", "", true, false)
	var named: int = 0
	for tile: Node in tiles:
		named += 1 if not str((tile as Control).accessibility_name).is_empty() else 0
	_check("%s: kinds %s, %d named swatches" % [where, str(headings.slice(0, 6)), named],
		headings.has(tr("Solid")) and headings.has(tr("Transparent")) and named >= 60 and named == tiles.size())


# -- on a phone ---------------------------------------------------------------------


func _phone(theme: String) -> void:
	var phone: PhoneShell = _main.get("_phone") as PhoneShell
	if not _check("a phone's layout", phone != null):
		return
	var named: Dictionary = phone.controls_by_name()
	await _tap(named.get("phone_colour"))
	await _settle()
	named = phone.controls_by_name()
	var swatch: Control = named.get("phone_swatch_1")
	var picker: ColourPicker = phone.find_child("ColourPicker", true, false) as ColourPicker
	_check("the Colour sheet holds the one picker, its swatches named (%s)" % [
		swatch.accessibility_name if swatch != null else ""], picker != null and swatch != null
		and not str(swatch.accessibility_name).is_empty())
	if picker != null:
		_judge_picker(picker, "the phone's Colour sheet")
	await _shot(theme + "_p1_colour_sheet")
	await _tap(named.get("phone_sheet_colour_done"))
	await _settle()
	_main.call("use_controls", &"simple")
	await _settle()
	named = phone.controls_by_name()
	var model_name: Control = named.get("phone_name")
	var share: Button = phone.get("_share")
	var full: Control = named.get("controls_full")
	var window: Rect2 = root.get_visible_rect()
	var inside: bool = true
	for one: Control in [model_name, share, full]:
		inside = inside and one != null and one.is_visible_in_tree() and window.grow(0.5).encloses(one.get_global_rect())
	_check("Simple on a phone: the name (\"%s\"), Share with its word (\"%s\") and Full, inside the window" % [
		str(model_name.get("text")) if model_name != null else "", share.text if share != null else ""],
		inside and share != null and not share.text.is_empty())
	await _shot(theme + "_p2_simple_bar")
	_main.call("use_controls", &"full")
	await _settle()


# -- helpers ------------------------------------------------------------------------


func _select_all(builder: Builder, world: BrickWorld) -> void:
	builder.clear_selection()
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		if brick is BrickWorld.Brick:
			builder.selection[(brick as BrickWorld.Brick).id] = true
	builder.selection_changed.emit(builder.selection.size())


func _colours_of(world: BrickWorld) -> Dictionary:
	var out: Dictionary = {}
	for brick: Variant in (world.get("_bricks") as Dictionary).values():
		if brick is BrickWorld.Brick:
			out[(brick as BrickWorld.Brick).id] = (brick as BrickWorld.Brick).color_code
	return out


func _distinct(colours: Dictionary) -> int:
	var seen: Dictionary = {}
	for code: Variant in colours.values():
		seen[code] = true
	return seen.size()


func _palette_swatch(dock: PartsDock, code: int) -> Control:
	return dock.find_child("Colour%d" % code, true, false) as Control


func _answered(dock: PartsDock, asked: String) -> void:
	for _n: int in 600:
		if dock.answered_for == asked and not dock.searching():
			return
		await process_frame


func _click(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	Input.warp_mouse(at)
	await _frames(3)
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move)
	await _frames(2)
	for down: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = down
		press.position = at
		press.global_position = at
		press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(press)
		await process_frame


func _tap(control: Control) -> void:
	if control == null:
		_check("a control to tap", false)
		return
	var at: Vector2 = root.get_final_transform() * (control.get_screen_transform() * (control.size * 0.5))
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = at
		touch.pressed = down
		Input.parse_input_event(touch)
		await _frames(4)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.3).timeout
	await _frames(10)


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var size: Vector2i = DisplayServer.window_get_size()
	var path: String = ProjectSettings.globalize_path(_out.path_join("%dx%d_%s.png" % [size.x, size.y, name]))
	if image != null and image.save_png(path) == OK:
		print("    picture: %s" % path)


func _finish() -> void:
	print("")
	if _failures == 0:
		print("uxfixd probe: one colour picker that paints, names that differ, a count line that fits")
	else:
		print("uxfixd probe: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
