## uxfixL (uxaudit6 items 2, 5 and 8): the build surfaces.
##
##   godot --path . --resolution 1440x900 --script src/dev/uxfixl_probe.gd -- --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/uxfixl_probe.gd -- --touch --pictures=DIR
##   tools/probe.sh uxfixl_probe -- --pictures=@out   (a window: pictures and the lights need one)
##
## At a desk, dark then light, the house: "2x4" under Brick lists names whole
## or cut in their middle, never at both ends, each in its two lines; a "+N"
## said in words to a screen reader and on hover, and the count line its
## legend ("+N prints and versions inside"); More… holds only the kinds the
## strip has not; a part's sketch (its stand-in while its picture comes) in
## the picture's own light, each face within 0.1 of the picture's (red,
## white, dark bluish grey, blue, yellow). A red part selected: the
## inspector's Colour row and the Parts panel's colours one set in one order
## (PartsBin.common_row); Paint the selection with its colour in hand
## already opens the one picker, and a colour picked there paints it; a
## Connect click on a grey part leaves the colour and part in hand as they
## were. The orrery: inside a sub-assembly its path at the head of the
## model's column, above the model, "Orrery… › Gear trains", the model's
## step a way back, then Done; out, the path gone. In Simple the orrery's
## every part left alone: one line why and Open in Full, which goes to Full,
## offered and never asked: a toast, with no question holding the window
## (sharefix: the question's dim took Share's press at 1280).
## Under a finger (--touch): the Parts sheet's half stop with two rows of
## parts on a 390 x 844 phone, no colours' line in it; names cut as at a
## desk; Simple's colours the app's one order. --pictures=DIR keeps each.
extends SceneTree

var _failures: int = 0
var _main: Node
var _out: String = ""
var _touch: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_out = arg.trim_prefix("--pictures=")
		elif arg == "--touch":
			_touch = true
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ShellPrefs.kept_by_a_check = true
	Account.where = "user://probe_session.json"
	Account._clear()
	SimpleTray.clear()
	if _touch:
		var window: Vector2i = DisplayServer.window_get_size()
		Phone._on = 1
		Phone._wide = mini(window.x, window.y) >= int(Phone.NARROW)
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
	(_main.get("_store") as ModelStore).keeps = false
	if _touch:
		var phone: PhoneShell = _main.get("_phone") as PhoneShell
		if phone != null:
			phone.holds_scale = true
			for link: Dictionary in root.size_changed.get_connections():
				var call: Callable = link["callable"]
				if call.get_method() == &"_match_screen_density":
					root.size_changed.disconnect(call)
			var main_script: GDScript = _main.get_script()
			root.content_scale_factor = main_script.sized_factor(Room.across(), Room.down(), true, 1.0, true)
			if Phone.wide():
				root.content_scale_factor = Phone.tablet_factor(Room.across(), Room.down())
	elif _main.call("controls_layer") != &"full":
		_main.call("use_controls", &"full")
	var library: PartLibrary = _main.get("_library")
	for _n: int in 900:
		if library.search_ready():
			break
		await process_frame
	_main.call("_open", "res://models/house.ldr")
	await _settle()
	print("uxfixl: a %s window, %d parts, %s" % [DisplayServer.window_get_size(),
		(_main.get("_world") as BrickWorld).brick_count(), "touch" if _touch else "desk"])
	for dark: bool in [true, false]:
		BwTheme.set_dark(self, dark)
		await _settle()
		var theme: String = "dark" if dark else "light"
		print("\n%s" % theme)
		if _touch:
			await _phone_sheet(theme)
		else:
			await _tiles(theme)
			if dark:
				await _one_light()
			await _palette(theme)
	if not _touch:
		BwTheme.set_dark(self, true)
		await _submodel()
	_finish()


# -- item 2: the parts tiles -------------------------------------------------------


func _tiles(theme: String) -> void:
	var dock: PartsDock = _main.call("parts_dock")
	dock.search_for("2x4")
	await _answered(dock, "2x4")
	dock.show_kind("Brick")
	await _settle()
	_judge_names(dock, "\"2x4\" under Brick")
	var status: Label = dock.get("_status")
	_check("the count line is the \"+N\" legend (\"%s\"), its hover says what +N counts" % status.text,
		status.text.contains("+") and status.tooltip_text.contains("+N"))
	var badged: PartsDock.Cell = null
	for cell: PartsDock.Cell in _cells(dock):
		if cell.badge.visible:
			badged = cell
			break
	if _check("a tile with a \"+N\" in sight", badged != null):
		_check("its +N said in words: \"%s\"; on hover \"%s\"" % [badged.badge.accessibility_name,
			badged.badge.tooltip_text], not badged.badge.accessibility_name.begins_with("+")
			and badged.badge.accessibility_name.contains(str(badged.versions))
			and badged.badge.tooltip_text.contains(PartsBin.said_name(badged.info)))
	await _shot(theme + "_2_tiles_2x4_brick")
	dock.show_kind("")
	dock.search_for("gear 24")
	await _answered(dock, "gear 24")
	await _settle()
	_judge_names(dock, "\"gear 24\"")
	await _shot(theme + "_2_tiles_gear24")
	dock.search_for("")
	await _settle()
	# More…: only what the strip has not.
	var more: Button = dock.get("_more_kinds")
	more.button_pressed = true
	await _settle()
	var on_strip: Array[String] = []
	for kind: String in dock.get("_kind_chips"):
		if ((dock.get("_kind_chips") as Dictionary)[kind] as Control).visible:
			on_strip.append(kind)
	var twice: Array[String] = []
	var under: int = 0
	for chip: Node in (dock.get("_kinds_flow") as Node).get_children():
		if (chip as Control).visible:
			under += 1
			if on_strip.has(str(chip.get_meta(&"kind", ""))):
				twice.append(str(chip.get_meta(&"kind", "")))
	_check("More… holds %d kinds, none of the strip's %s twice (%s)" % [under, str(on_strip), str(twice)],
		twice.is_empty() and under > 0 and not on_strip.is_empty())
	await _shot(theme + "_2_more_kinds")
	more.button_pressed = false
	await _settle()


func _cells(dock: PartsDock) -> Array[PartsDock.Cell]:
	var out: Array[PartsDock.Cell] = []
	var grid: Control = dock.get("_grid")
	for node: Node in grid.get_children():
		if node is PartsDock.Cell and (node as Control).visible and (node as PartsDock.Cell).info != null:
			out.append(node)
	return out


## Every name in sight: whole, or cut in its middle or at its start, never at
## both ends; in its lines; told apart wherever the full names are.
func _judge_names(dock: PartsDock, asked: String) -> void:
	var both: Array[String] = []
	var over: Array[String] = []
	var alike: Array[String] = []
	var shown_as: Dictionary = {}
	var cells: Array[PartsDock.Cell] = _cells(dock)
	for cell: PartsDock.Cell in cells:
		var label: Label = cell.name_label
		var text: String = label.text
		if text.begins_with("…") and text.ends_with("…"):
			both.append(text)
		var font: Font = label.get_theme_font("font")
		var lines: int = 1 if cell.listed else 2
		if font != null and PartsDock._lines_of(text, label.size.x, font, label.get_theme_font_size("font_size")) > lines:
			over.append(text)
		var said: String = PartsBin.said_name(cell.info)
		if shown_as.has(text) and str(shown_as[text]) != said:
			alike.append(text)
		shown_as[text] = said
	print("    names: %s" % ", ".join(cells.slice(0, 9).map(func(c: PartsDock.Cell) -> String:
		return c.name_label.text.replace("\n", " "))))
	_check("%s: %d names in sight, none cut at both ends %s, none past its lines %s, none alike %s"
		% [asked, cells.size(), str(both), str(over), str(alike)],
		cells.size() >= 6 and both.is_empty() and over.is_empty() and alike.is_empty())


## A tile's sketch beside the picture it stands in for: the same light.
func _one_light() -> void:
	var library: PartLibrary = _main.get("_library")
	var thumbs: PartThumbnails = _main.get("_thumbnails")
	var strip := HBoxContainer.new()
	strip.position = Vector2(300, 120)
	strip.z_index = 100
	var back := ColorRect.new()
	back.color = BwTokens.colour("panel", true)
	back.position = Vector2(290, 110)
	back.size = Vector2(5 * 2 * 100 + 30, 130)
	back.z_index = 99
	root.add_child(back)
	root.add_child(strip)
	var worst: float = 0.0
	var said: Array[String] = []
	var info: PartLibrary.PartInfo = library.parts.get("3001")
	for code: int in [4, 15, 72, 1, 14]:
		var colour: Color = library.color(code).shown
		var sketch := ThumbTile.new("3001", code)
		sketch.custom_minimum_size = Vector2(96, 96)
		sketch.sketch = info
		sketch.sketch_colour = colour
		strip.add_child(sketch)
		var drawn := ThumbTile.new("3001", code)
		drawn.custom_minimum_size = Vector2(96, 96)
		strip.add_child(drawn)
		var picture: ImageTexture = thumbs.request("3001", code)
		for _n: int in 300:
			if picture != null:
				break
			await process_frame
			picture = thumbs.peek("3001", code)
		if picture == null:
			said.append("%d: no picture" % code)
			worst = INF
			continue
		drawn.show_picture(picture, false)
		var image: Image = picture.get_image()
		var off: float = 0.0
		for face: PartThumbnails.Face in [PartThumbnails.Face.TOP, PartThumbnails.Face.LEFT,
				PartThumbnails.Face.RIGHT]:
			off = maxf(off, _nearest(image, PartThumbnails.lit(colour, face)))
		worst = maxf(worst, off)
		said.append("%s %.3f" % [library.color(code).name, off])
	await _settle()
	await _shot("dark_2_one_light_sketch_then_picture")
	_check("each sketch's faces are colours its picture has (red, white, dark grey, blue, yellow): %s"
		% ", ".join(said), worst < 0.1)
	strip.queue_free()
	back.queue_free()
	await _frames(4)


## How far [param wanted] is from the nearest colour of the opaque pixels of
## [param image], the largest of its channels' differences.
static func _nearest(image: Image, wanted: Color) -> float:
	var best: float = INF
	for y: int in range(0, image.get_height(), 2):
		for x: int in range(0, image.get_width(), 2):
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a < 0.95:
				continue
			best = minf(best, maxf(absf(pixel.r - wanted.r), maxf(absf(pixel.g - wanted.g),
				absf(pixel.b - wanted.b))))
	return best


# -- item 8: one palette -----------------------------------------------------------


func _palette(theme: String) -> void:
	var builder: Builder = _main.get("_builder")
	var world: BrickWorld = _main.get("_world")
	var dock: PartsDock = _main.call("parts_dock")
	var red: int = 0
	for brick: BrickWorld.Brick in world.bricks():
		if brick.color_code == 4:
			red = brick.id
			break
	if not _check("a red part in the house", red != 0):
		return
	builder.empty_hand()
	(_main.get("_shell") as Shell).run("mode_select")
	builder.clear_selection()
	builder.select_brick(red, false)
	builder.held_color = 4
	await _settle()
	var card: Control = _main.get("_selection_card")
	var row: Array = []
	for child: Node in (card.get("_swatches") as Node).get_children():
		if (child as Control).visible:
			row.append(int(child.get_meta("code", -1)))
	var foot: Array = []
	for child: Node in (dock.get("_hand_colours") as Node).get_children():
		foot.append(int(str(child.name).trim_prefix("Colour")))
	var lit: Array = []
	for child: Node in (card.get("_swatches") as Node).get_children():
		if (child as Control).visible and (child as BaseButton).button_pressed:
			lit.append(int(child.get_meta("code", -1)))
	_check("the inspector's Colour row %s is the panel's colours' order %s, red ringed (%s)" % [str(row),
		str(foot.slice(0, row.size())), str(lit)], row.size() >= 6 and row == foot.slice(0, row.size())
		and row == PartsBin.common_row(4, row.size()) and lit == [4])
	await _shot(theme + "_8_one_palette")
	# Paint the selection with its own colour in hand: the one picker opens.
	var verbs: EditVerbs = _main.get("_verbs")
	await verbs.press("paint")
	await _settle()
	var popover: BwPopover = BwPopover.current()
	var picker: ColourPicker = _main.get("_colour_picker")
	_check("Paint the selection, red in hand on a red part, opens the one picker (%s)" % [popover],
		popover != null and picker != null and picker.is_visible_in_tree())
	if picker != null and picker.is_visible_in_tree():
		var common: Label = picker.find_child("CommonTitle", true, false) as Label
		_check("...its Common colours first (\"%s\")" % (common.text if common != null else ""), common != null
			and common.get_index() == 0)
		await _shot(theme + "_8_paint_opens_picker")
		var blue: Control = picker.swatch(1)
		if blue != null:
			await _click(blue)
			await _settle()
		var now: BrickWorld.Brick = world.get_brick(red)
		_check("...and Blue picked there paints it (%d)" % (now.color_code if now != null else -1),
			now != null and now.color_code == 1)
		builder.undo()
		await _settle()
	if BwPopover.current() != null:
		BwPopover.close_any()
	# Connect on a grey part: the colour in hand stays.
	builder.clear_selection()
	builder.held_part = "3001"
	builder.held_color = 4
	await _settle()
	# A grey part of the house itself: not the plate it stands on (the
	# model's scenery, which Connect leaves alone) nor one locked.
	var grey: int = 0
	var scenery: Dictionary = (_main.get("_store") as ModelStore).scenery
	for brick: BrickWorld.Brick in world.bricks():
		if brick.color_code in [71, 72, 7, 8] and not scenery.has(brick.id) and not builder.is_locked(brick.id) \
				and builder.figure_of(brick.id).is_empty():
			grey = brick.id
			break
	# The tool is made as Connect is first chosen.
	verbs.set_mode("connect")
	await _settle()
	var tool: Node = verbs.get("connect_tool")
	if _check("a grey part (%d) and the Connect tool (%s)" % [grey, tool], grey != 0 and tool != null):
		# Waiting for a part of the model, as a click with nothing aimed
		# leaves it (ConnectTool.begin), then the click on the grey part.
		tool.call("end")
		tool.call("begin", false)
		print("    connect: stage %s, part %d (%s)" % [tool.get("stage"), grey,
			world.get_brick(grey).part_id if world.get_brick(grey) != null else "none"])
		var took: bool = bool(tool.call("take", grey))
		var during: int = builder.held_color
		await _settle()
		tool.call("end")
		await _settle()
		# The walk's own case: the house's grey Tile 2×2 with Groove has no
		# point to go on by, so Connect lifts it, says so and puts it back
		# (taken false); lifted, it was in hand, and its grey stayed the
		# colour for new parts (uxaudit6 item 8).
		_check("a Connect click on a grey part (taken %s, %d in hand after the click) leaves red and 3001 in hand after (%d, %s)"
			% [took, during, builder.held_color, builder.held_part], during == 4 and builder.held_color == 4
			and builder.held_part == "3001")
		await _shot(theme + "_8_connect_keeps_colour")
		(_main.get("_shell") as Shell).run("mode_select")
		await _settle()


# -- item 5: inside a sub-model, and Simple on it ------------------------------------


func _submodel() -> void:
	_main.call("_open", "res://models/orrery.ldr")
	await _settle()
	await _frames(60)
	var shell: Shell = _main.get("_shell")
	var tree: Assemblies = shell.assemblies
	var paths: PackedStringArray = tree.paths()
	var path: String = ""
	# The gear trains, as the walk entered them; else the first at the top.
	for one: String in paths:
		if not one.contains("/") and (path.is_empty() or one.begins_with("Gear")):
			path = one
	if not _check("the orrery has sub-assemblies (%d)" % paths.size(), not path.is_empty()):
		return
	shell.run("fit_model")
	await _settle()
	tree.enter(path)
	await _settle()
	var banner: AssemblyBanner = shell.banner
	var room: Control = _main.get("_over_model")
	var words: PackedStringArray = banner.path_words()
	_check("inside \"%s\": its path at the head of the model's column, above the model (%s; its foot %.0f, the model's room from %.0f)"
		% [Assemblies.label(path), " › ".join(words), banner.get_global_rect().end.y, room.get_global_rect().position.y],
		banner.is_visible_in_tree() and words.size() == 2 and words[1] == Assemblies.label(path)
		and banner.get_global_rect().end.y <= room.get_global_rect().position.y + 0.5
		and banner.get_parent() == room.get_parent())
	var named: Dictionary = banner.controls_by_name()
	_check("...its model's step a way back (\"%s\") and Done" % (named["assembly_back"] as Button).text
		if named.has("assembly_back") else "none", named.has("assembly_back") and named.has("assembly_done"))
	# The Inspector's facts are the sub-assembly's own, under its name.
	var panel: Object = (_main.get("_frame") as Object).get("inspector") if _main.get("_frame") != null else null
	var head: Label = panel.get("_model_head") as Label if panel != null else null
	var facts: Dictionary = panel.get("_fact_values") if panel != null else {}
	var whole: int = (_main.get("_world") as BrickWorld).brick_count()
	var parts_said: String = (facts.get("Parts") as Label).text if facts.has("Parts") else ""
	var counted: int = parts_said.get_slice(" ", 0).replace(",", "").to_int()
	_check("...the Inspector names it (\"%s\") and gives its own parts (\"%s\" of the file's %d), size (\"%s\"), weight (\"%s\")"
		% [head.text if head != null else "", parts_said, whole, (facts.get("Size") as Label).text if facts.has("Size")
		else "", (facts.get("Weight") as Label).text if facts.has("Weight") else ""],
		head != null and head.text == Assemblies.label(path) and counted > 0 and counted < whole)
	await _shot("dark_5_inside_submodel")
	BwTheme.set_dark(self, false)
	await _settle()
	await _shot("light_5_inside_submodel")
	BwTheme.set_dark(self, true)
	await _settle()
	if named.has("assembly_back"):
		await _click(named["assembly_back"])
		await _settle()
	_check("the model's step goes back out (\"%s\"), the path gone" % tree.entered, tree.entered.is_empty()
		and not banner.is_visible_in_tree())
	await _shot("dark_5_back_out")
	# Simple on the orrery: one line why, and Full offered, never asked: a
	# toast with Open in Full, and no question holding the window.
	_main.call("use_controls", &"simple")
	var offer: BwToast = null
	for _n: int in 900:
		await process_frame
		for toast: BwToast in BwToast.shown():
			if toast.act_words == "Open in Full":
				offer = toast
		if offer != null:
			break
	var act: Button = offer.find_child("Action", true, false) as Button if offer != null else null
	# The pointer rests on it, as a person's reading it does, so it stays.
	if act != null:
		var over: Vector2 = act.get_screen_transform() * (act.size * 0.5)
		Input.warp_mouse(over)
		var rest := InputEventMouseMotion.new()
		rest.position = over
		rest.global_position = over
		root.push_input(rest)
	await _settle()
	_check("Simple on the orrery says why in one line and offers Full (%s)" % (offer.words if offer != null
		else "no offer"), offer != null and offer.staying() and offer.words.contains("sub-assemblies")
		and act != null and act.is_visible_in_tree())
	_check("...offered, with no question holding the window (%d up)" % BwDialog.open_now().size(),
		BwDialog.open_now().is_empty())
	await _shot("dark_5_simple_offers_full")
	BwTheme.set_dark(self, false)
	await _settle()
	await _shot("light_5_simple_offers_full")
	BwTheme.set_dark(self, true)
	await _settle()
	if act != null and is_instance_valid(act) and act.is_visible_in_tree():
		var at: Vector2 = act.get_screen_transform() * (act.size * 0.5)
		for down: bool in [true, false]:
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.pressed = down
			press.position = at
			press.global_position = at
			root.push_input(press)
			await _frames(2)
		await _settle()
	_check("Open in Full goes to Full (%s)" % _main.call("controls_layer"), _main.call("controls_layer") == &"full")


# -- under a finger ----------------------------------------------------------------


func _phone_sheet(theme: String) -> void:
	var phone: PhoneShell = _main.get("_phone") as PhoneShell
	if not _check("a phone's or a tablet's layout", phone != null):
		return
	phone.open_parts()
	await _settle()
	var dock: PartsDock = phone.browser
	dock.search_for("2x4")
	await _answered(dock, "2x4")
	await _settle()
	var parts: Control = phone.get("_parts")
	var grid: Control = dock.get("_grid")
	var shown: Rect2 = grid.get_global_rect().intersection(parts.get_global_rect())
	var whole: int = 0
	for cell: PartsDock.Cell in _cells(dock):
		if shown.grow(0.5).encloses(cell.get_global_rect()):
			whole += 1
	var columns: int = int(grid.get("columns"))
	var rows: int = whole / maxi(columns, 1)
	var foot: Control = dock.find_child("Palette", true, false) as Control
	if phone.wide:
		_check("a tablet's panel: %d whole rows of %d" % [rows, columns], rows >= 2)
	else:
		_check("the Parts sheet's half stop shows %d whole rows of %d (two at least), no colours' line (%s)"
			% [rows, columns, foot.is_visible_in_tree() if foot != null else false], rows >= 2
			and (foot == null or not foot.is_visible_in_tree()))
	_judge_names(dock, "under a finger, \"2x4\"")
	# The theme's pictures by the point, as the words are: the search's clear
	# was a dot a quarter of the desk's × (BwTheme.icons_by_the_point).
	var search: LineEdit = dock.get("_search")
	var clear: Texture2D = search.get_theme_icon(&"clear") if search != null else null
	var k: float = Phone.per_point(root)
	var points: float = clear.get_width() / k if clear != null else 0.0
	_check("the search's clear × is the desk's size, %.1f points (the desk's 15 units, the one × drawn smaller)"
		% points, absf(points - 15.0) <= 1.0)
	# The top bar's Share: its picture held to its role's icon_max_width, by
	# the point too (it was 18 units, half its word).
	var share: Button = phone.controls_by_name().get("phone_share") as Button
	var share_points: float = 0.0
	if share != null and share.icon != null:
		share_points = minf(share.icon.get_width(), share.get_theme_constant(&"icon_max_width")) / k
	_check("Share's picture beside its word is %.1f points (18)" % share_points, absf(share_points - 18.0) <= 1.5)
	# The sheet's own × too; and a dialog, drawn by the point whole, keeps its
	# × the desk's 16, never that size twice.
	var sheet_close: Button = (phone.get("_parts") as Control).find_child("*Close*", true, false) as Button
	var asked: BwDialog = BwDialog.create(_main, "Check", "A question's words", "OK")
	asked.ask()
	await _settle()
	var dialog_close: Button = asked.close_button()
	var dialog_points: float = dialog_close.icon.get_width() * BwTheme.surface_scale_now() / k \
		if dialog_close != null and dialog_close.icon != null else 0.0
	var sheet_points: float = sheet_close.icon.get_width() / k if sheet_close != null and sheet_close.icon != null \
		else -1.0
	_check("a dialog's × is the desk's size, %.1f points (16), the sheet's %.1f" % [dialog_points, sheet_points],
		absf(dialog_points - 16.0) <= 1.5)
	await _shot(theme + "_2_dialog_close")
	asked.close(BwDialog.Result.SECONDARY)
	await _settle()
	await _shot(theme + "_2_sheet_2x4")
	dock.search_for("")
	await _settle()
	parts.call("close")
	await _settle()
	# Simple's colours: the app's one order.
	_main.call("use_controls", &"simple")
	await _settle()
	var simple: Node = _main.get("_simple")
	var row: Array = simple.call("colour_row")
	_check("Simple's colours are the app's one row %s" % str(row), row == PartsBin.common_row(-1, 12))
	await _shot(theme + "_8_simple_colours")
	_main.call("use_controls", &"full")
	await _settle()


# -- helpers -------------------------------------------------------------------------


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
		root.push_input(press)
		await _frames(2)


func _settle() -> void:
	await _frames(20)
	await create_timer(0.4).timeout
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
		print("uxfixl: passed")
	else:
		print("uxfixl: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
