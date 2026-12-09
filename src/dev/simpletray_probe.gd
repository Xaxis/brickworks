## simpletray: Simple's tray and its sheet of more on the parts browser's own
## pieces (simpletray, 12-06), a phone's layout: the colours its swatches
## (SwatchButton, a dot of the colour, the chosen one pressed), the kinds a
## BwSegmented whose choice moves with a press while the tray around it stays,
## the parts its tiles (CardButton round a ThumbTile, the chosen one pressed),
## each row's More pressed while its sheet is up, and the sheet of more the
## design system's sheet (Sheet) with the browser's tiles, its grip putting
## it away when dragged down past a third of it. Then twenty parts put down
## from the tray, each kind and colour chosen on it, and the model's file
## written: its sha256 compared with pre261's by the caller (--tray-bytes=
## FILE). On a tree with the old tray (pre261) only the bytes are made.
##
##   tools/probe.sh simpletray_probe -- --headless-ok [--desktop] [--tray-bytes=FILE]
##   godot --headless --path . --script src/dev/simpletray_probe.gd -- --headless-ok
extends "res://src/dev/simplereview3_probe.gd"

var _bytes: String = ""


func _probe_name() -> String:
	return "simpletray_probe"


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tray-bytes="):
			_bytes = arg.get_slice("=", 1)
	if not await _start("tray,more,bytes"):
		return
	var new_tray: bool = _simple.get("_segments") != null
	print("simpletray: %s tray" % ("the new" if new_tray else "the old"))
	if new_tray and _cases.has("tray"):
		print("\n== tray")
		await _case_tray()
	if new_tray and _cases.has("more"):
		print("\n== more")
		await _case_more()
	if _cases.has("bytes"):
		print("\n== bytes")
		await _case_bytes()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _named() -> Dictionary:
	return _simple.call("controls_by_name")


func _case_tray() -> void:
	var foot: Control = _simple.get("_foot")
	var segments: Array = _simple.get("_segments")
	_check("the tray is the design system's sheet (%s over Sheet)" % foot.theme_type_variation,
		String(foot.theme_type_variation).begins_with("SimpleTray") and foot.theme != null
		and foot.theme.get_stylebox("panel", foot.theme_type_variation) != null)
	var groups: int = SimpleLayer.GROUPS.size()
	var counted: int = 0
	var all_segmented: bool = not segments.is_empty()
	for segmented: Variant in segments:
		all_segmented = all_segmented and segmented is BwSegmented
		if segmented is BwSegmented:
			counted += (segmented as BwSegmented).options.size()
	_check("the kinds are a BwSegmented (%d tracks, %d kinds)" % [segments.size(), counted],
		all_segmented and counted == groups)
	var named: Dictionary = _named()
	for group: Array in SimpleLayer.GROUPS:
		var tab: Control = named.get("simple_group_%s" % str(group[0]).to_lower())
		if not _check("its kind %s by its name" % group[0], tab is Button and tab.is_visible_in_tree()):
			return
	# The swatches: the browser's, the chosen one pressed, none set by hand.
	var swatches: Array = _simple.get("_swatches")
	var chosen: int = int(_simple.call("chosen_colour"))
	var bad: Array = []
	for swatch: Button in swatches:
		var code: int = int(swatch.get_meta("colour"))
		if swatch.theme_type_variation != &"SwatchButton" or swatch.icon == null \
				or swatch.button_pressed != (code == chosen) or swatch.has_theme_stylebox_override("normal"):
			bad.append(code)
	_check("%d swatches the browser's (SwatchButton, a dot), the chosen %d alone pressed, none drawn by hand %s"
		% [swatches.size(), chosen, str(bad)], not swatches.is_empty() and bad.is_empty())
	var more_colours: Button = named.get("simple_colour_more")
	_check("the colours' More the theme's icon button, or folded a swatch of the chosen colour (%s)"
		% (more_colours.theme_type_variation if more_colours != null else &"none"), more_colours != null
		and more_colours.theme_type_variation == (&"SwatchButton" if bool(_simple.get("_colours_folded"))
			else &"IconButton"))
	# The tiles: the browser's, a ThumbTile in a CardButton.
	var tiles: Array = _simple.get("_tiles")
	var odd: Array = []
	for tile: Control in tiles:
		var picture: Node = tile.get_child(0) if tile.get_child_count() > 0 else null
		if not tile is Button or tile.theme_type_variation != &"CardButton" or not picture is ThumbTile:
			odd.append(tile.name)
	_check("%d tiles the browser's (CardButton round a ThumbTile) %s" % [tiles.size(), str(odd)],
		not tiles.is_empty() and odd.is_empty())
	# A tap on a tile chooses it: pressed, the others not.
	var first: String = str((tiles[0] as Control).get_meta("part"))
	_simple.call("_tap_tile", first)
	await _frames(3)
	var lit: Array = tiles.filter(func(tile: Control) -> bool: return (tile as Button).button_pressed)
	_check("a tapped tile chosen and pressed, alone (%d)" % lit.size(),
		str(_simple.call("chosen_brick")) == first and lit.size() == 1 and lit[0] == tiles[0])
	_simple.call("_tap_tile", first)
	await _frames(3)
	# A kind pressed: its parts in the row, the track's choice moved to it,
	# the tray around it the same nodes.
	var swatch_before: Control = swatches[0]
	var plates: Button = named.get("simple_group_plates")
	plates.pressed.emit()
	await _frames(5)
	var row: Array = _row()
	var want: Array = (_simple.call("row_parts", 1) as Array).slice(0, row.size())
	_check("Plates pressed: its parts in the row (%s)" % str(row), int(_simple.call("shown_group")) == 1
		and row == want and not row.is_empty())
	_check("...the tray kept round it (the same swatches)", is_instance_valid(swatch_before)
		and swatch_before.is_inside_tree() and _simple.get("_foot") == foot)
	var picked: Array = []
	for segmented: BwSegmented in segments:
		for segment: Button in segmented.buttons():
			if segment.button_pressed:
				picked.append(String(segment.name))
	_check("...and Plates alone chosen in the kinds' tracks (%s)" % str(picked), picked == ["simple_group_plates"])
	var bricks: Button = _named().get("simple_group_bricks")
	bricks.pressed.emit()
	await _frames(5)
	_check("Bricks pressed back", int(_simple.call("shown_group")) == 0)
	# A colour pressed: pressed alone, the tiles pictured in it.
	var now: Array = _simple.get("_swatches")
	var other: Button = now[1] if now.size() > 1 else null
	if _check("a second swatch there", other != null):
		var code: int = int(other.get_meta("colour"))
		other.pressed.emit()
		await _frames(5)
		var pressed: Array = (_simple.get("_swatches") as Array).filter(func(swatch: Button) -> bool:
			return swatch.button_pressed)
		var pictures: Array = _simple.get("_pictures")
		_check("colour %d pressed alone, the tiles in it (%d pressed)" % [code, pressed.size()],
			pressed.size() == 1 and pressed[0] == other and (pictures[0] as ThumbTile).color_code == code)
		(now[0] as Button).pressed.emit()
		await _frames(5)


func _case_more() -> void:
	var sheet: SimpleMore = _simple.call("more")
	var more_parts: Button = _simple.get("_more_parts")
	more_parts.pressed.emit()
	await _frames(10)
	_check("More at the row's end opens the sheet of every brick", sheet.is_open() and sheet.kind == 0)
	var face: StyleBoxFlat = sheet.get_theme_stylebox("panel", sheet.theme_type_variation) as StyleBoxFlat
	var core: StyleBoxFlat = sheet.get_theme_stylebox("panel", "Sheet") as StyleBoxFlat
	_check("...the design system's sheet (%s: Sheet's ground and corners, its shadow up)" % sheet.theme_type_variation,
		face != null and core != null and face.bg_color == core.bg_color
		and face.corner_radius_top_left == core.corner_radius_top_left and face.shadow_offset.y <= 0.0)
	_check("...More pressed while it is up", (_simple.get("_more_parts") as Button).button_pressed)
	var grid: GridContainer = sheet.get("_grid")
	var cells: Array = grid.get_children() if grid != null else []
	var odd: Array = []
	for cell: Node in cells.slice(0, 12):
		var tile: Variant = cell.get_meta("tile") if cell.has_meta("tile") else null
		if not cell is Button or (cell as Button).theme_type_variation != &"CardButton" or not tile is ThumbTile:
			odd.append(cell.name)
	_check("...its tiles the browser's (%d made, odd %s)" % [cells.size(), str(odd)],
		not cells.is_empty() and odd.is_empty())
	var title: Label = sheet.get("_title")
	var search: LineEdit = sheet.get("_search")
	var close: Button = sheet.get("_close")
	_check("...its title, search and close the theme's (DialogTitle, Field, IconButton)",
		title.theme_type_variation == &"DialogTitle" and search.theme_type_variation == &"Field"
		and close.theme_type_variation == &"IconButton")
	# Its grip dragged down a little settles back; past a third, it goes.
	var grip: Control = sheet.get("_grip")
	var top: float = sheet.position.y
	var at: Vector2 = grip.get_global_rect().get_center()
	_grip_drag(grip, at, at + Vector2(0, sheet.size.y * 0.1))
	await _frames(3)
	_check("its grip dragged a tenth down: still up, back where it was (%.0f, %.0f)" % [sheet.position.y, top],
		sheet.is_open() and is_equal_approx(sheet.position.y, top))
	_grip_drag(grip, at, at + Vector2(0, sheet.size.y * 0.5))
	await _frames(5)
	_check("...dragged half way down: put away, More no longer pressed", not sheet.is_open()
		and not (_simple.get("_more_parts") as Button).button_pressed)
	# Every colour: the chosen one's tile pressed.
	(_named().get("simple_colour_more") as Button).pressed.emit()
	await _frames(10)
	var chosen: int = int(_simple.call("chosen_colour"))
	var lit: Array = []
	# The one picker's swatches (ColourPicker, uxfixD): the chosen colour lit,
	# in Recent as in its kind, and no other.
	for cell: Node in sheet.find_children("swatch_*", "", true, false):
		if cell is ColourPicker.Tile and (cell as ColourPicker.Tile).lit \
				and not lit.has((cell as ColourPicker.Tile).colour.code):
			lit.append((cell as ColourPicker.Tile).colour.code)
	_check("every colour: the sheet up, the chosen colour's tile lit alone (%s)" % str(lit),
		sheet.is_open() and sheet.kind == SimpleMore.COLOUR_SHEET and lit == [chosen])
	sheet.close()
	await _frames(5)
	# The light theme chosen: the sheet in it too (it kept the dark one it was
	# made in, pre261 as well).
	BwTheme.dark = false
	_simple.call("_rebuild")
	await _frames(5)
	(_simple.get("_more_parts") as Button).pressed.emit()
	await _frames(5)
	_check("light chosen: the sheet drawn by the light theme", sheet.is_open() and sheet.theme == _simple.get("_look")
		and (sheet.get_theme_stylebox("panel", sheet.theme_type_variation) as StyleBoxFlat).bg_color
		== BwTokens.colour("panel", false))
	sheet.close()
	BwTheme.dark = true
	_simple.call("_rebuild")
	await _frames(5)


## A press on [param grip] at [param from], a drag to [param to] and a let go.
func _grip_drag(grip: Control, from: Vector2, to: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.global_position = from
	press.position = from
	grip.gui_input.emit(press)
	var move := InputEventMouseMotion.new()
	move.global_position = to
	move.position = to
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	grip.gui_input.emit(move)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.global_position = to
	up.position = to
	grip.gui_input.emit(up)


## Twenty parts put down from the tray: each its kind and colour pressed on
## the tray and a part of the row shown taken, in a grid on the plate; the
## file written and its sha256 said.
func _case_bytes() -> void:
	var floor: FloorLayer = _main.get("_floor")
	var centre: Vector3 = floor.area.get_center() if floor != null else Vector3.ZERO
	var colours: Array = [4, 1, 14, 2, 15, 0, 25, 10]
	var put: int = 0
	# Specials pressed and left: its parts (a window, a flower) are refused
	# headless on both trees alike, so the twenty come from the other four.
	var specials: Button = _named().get("simple_group_specials")
	if specials != null:
		specials.pressed.emit()
	await _frames(3)
	for n: int in 20:
		var group: Array = SimpleLayer.GROUPS[n % 4]
		var tab: Button = _named().get("simple_group_%s" % str(group[0]).to_lower())
		if tab != null:
			tab.pressed.emit()
		await _frames(2)
		var swatch: Button = _named().get("simple_colour_%d" % colours[n % colours.size()])
		if swatch != null:
			swatch.pressed.emit()
		await _frames(2)
		var row: Array = _row()
		if row.is_empty():
			continue
		var part: String = row[(n / 4) % row.size()]
		# Five across and four deep, inside the framed plate (a column at +120
		# put nothing down on either tree).
		var at3: Vector3 = centre + Vector3(-100.0 + (n % 5) * 50.0, 24.0, -90.0 + (n / 5) * 60.0)
		var at: Vector2 = _camera.unproject_position(at3)
		var before: int = _world.brick_count()
		_simple.call("_take", part)
		_simple.call("_drop_from_tray", at, at)
		await _frames(12)
		_simple.call("reset", false)
		if _world.brick_count() > before:
			put += 1
	await _frames(20)
	var path: String = _bytes if not _bytes.is_empty() else OS.get_user_data_dir().path_join("simpletray.ldr")
	var ok: bool = _store.save_file(path, "Tray")
	var text: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(text)
	print("bytes: %d put, %d bytes, sha256 %s" % [put, text.size(), hash.finish().hex_encode()])
	_check("twenty taken from the tray by its kinds and colours, %d put down, written to %s" % [put, path],
		ok and put == 20 and text.size() > 0)


## The parts row shown, in order.
func _row() -> Array:
	var out: Array = []
	var more: Control = _simple.get("_more_parts")
	if more == null or not is_instance_valid(more):
		return out
	for child: Node in more.get_parent().get_children():
		if child.has_meta("part") and not child.is_queued_for_deletion():
			out.append(str(child.get_meta("part")))
	return out
