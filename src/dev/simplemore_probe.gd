## simplemore: Simple's sheets of every part and every colour (docs/SIMPLE_MORE.md,
## rungs 1 and 2), as a person uses them: the More at a tray row's end, a part
## found by the words a newcomer knows and taken by a tap or dragged out onto
## the plate, a part Simple cannot stand on studs shown and refused with its
## reason, a colour from every colour, the tray's rows after, kept across a
## restart, and the model saved in Simple and opened in Full as Full writes it.
##
##   PROBE_SIZE=390x844 tools/probe.sh simplemore_probe -- --pictures=DIR
##   PROBE_SIZE=1280x800 tools/probe.sh simplemore_probe -- --desktop --pictures=DIR
##   godot --path . --resolution 390x844 --script src/dev/simplemore_probe.gd
##   godot --headless --path . --script src/dev/simplemore_probe.gd -- --headless-ok
##
## --case= timing, tray, parts, refuse, colours, keys, save (all when not said;
## timing only in a window, keys only with --desktop), or again;
## --tray=FILE the tray's own file: a new one, or with again the one an
## earlier run left (the restart).
##   timing   the first open of every brick (its order not made yet) and of
##            every colour: each frame timed, on a CPU and in all
##   tray     each tray row ends in its More, the colours in theirs, every one
##            on the screen and a fingertip's size
##   parts    every brick, most used first; tabs while it is up; words that
##            find (2x4, 2 x 4, a number) and words that find nothing; a part
##            taken by a tap, then put from its row; one dragged out of the
##            sheet onto the plate; one let go over the tray
##   refuse   a part no stud can hold: shown dimmed, a tap and a drag take
##            nothing and say why
##   colours  every colour by name; one taken into hand and the row, a part
##            put in it; a colour from the sheet painting the part chosen,
##            one Undo back
##   keys     / and Shift+C open the sheets with their search in the keys'
##            hands; typing and Enter, arrows and Space; Escape shuts the
##            sheet and only the sheet
##   save     parts and a colour from the sheets saved in Simple, opened in
##            Full: the same parts, and Full's own save of it byte for byte
##   again    (a second run) the rows begin with what the first run took
## Exits non-zero when a check fails.
extends "res://src/dev/simplereview3_probe.gd"

## In no row of the tray: Brick 1 x 6, Brick 1 x 8; Sand Green, Dark Red.
const TAKEN := "3009"
const DRAGGED := "3008"
const SAND_GREEN := 378
const DARK_RED := 320

var _tray_file: String = ""


func _run() -> void:
	if not await _start("timing,tray,parts,refuse,colours,keys,save"):
		return
	for one: String in ["timing", "tray", "parts", "refuse", "colours", "keys", "save", "again"]:
		if not _cases.has(one):
			continue
		if one == "timing" and DisplayServer.get_name() == "headless":
			print("\n== timing: a window's (headless frames are paced, not timed)")
			continue
		if one == "keys" and not _desktop:
			continue
		print("\n== %s" % one)
		match one:
			"timing":
				await _case_timing()
			"tray":
				await _case_tray()
			"parts":
				await _case_parts()
			"refuse":
				await _case_refuse()
			"colours":
				await _case_colours()
			"keys":
				await _case_keys()
			"save":
				await _case_save()
			"again":
				await _case_again()
	if not _cases.has("again"):
		_keep_wanted()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _probe_name() -> String:
	return "simplemore_probe"


## The tray's own file pointed at this run's (a probe keeps none of its own
## otherwise), emptied first unless this is the run after a restart.
func _start(cases: String) -> bool:
	var again: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tray="):
			_tray_file = arg.get_slice("=", 1)
		elif arg == "--case=again":
			again = true
	if _tray_file.is_empty():
		_tray_file = OS.get_user_data_dir().path_join("simplemore_tray.cfg")
	if not again and FileAccess.file_exists(_tray_file):
		DirAccess.remove_absolute(_tray_file)
	SimpleTray.file = _tray_file
	SimpleTray.keeps = true
	SimpleTray.reread()
	if _pictures == "res://shots/simplep1/":
		_pictures = "user://simplemore/"
	return await super(cases)


# -- the sheet's helpers --------------------------------------------------------------


func _sheet() -> SimpleMore:
	return _simple.call("more")


func _control(name: String) -> Control:
	return (_simple.call("controls_by_name") as Dictionary).get(name)


## [param control] pressed as a person does: a tap on a phone, a click on a
## desktop, its own signal headless (where no touch reaches a control).
func _hit_control(control: Control) -> bool:
	if control == null or not control.is_visible_in_tree():
		return false
	if DisplayServer.get_name() == "headless":
		(control as BaseButton).pressed.emit()
	elif _desktop:
		await _click(control.get_global_rect().get_center())
	else:
		await _tap_at(control.get_global_rect().get_center())
	await _frames(3)
	return true


func _hit(name: String) -> bool:
	var control: Control = _control(name)
	if control == null:
		_note2("%s: not there" % name)
		return false
	return await _hit_control(control)


func _await_order() -> bool:
	var from: int = Time.get_ticks_msec()
	while not SimpleMore.ordered() and Time.get_ticks_msec() - from < 90000:
		await process_frame
	await _frames(3)
	return SimpleMore.ordered()


## The parts row shown, in order.
func _row() -> Array:
	var out: Array = []
	var more: Control = _simple.get("_more_parts")
	if more == null or not is_instance_valid(more):
		return out
	for child: Node in more.get_parent().get_children():
		if child.has_meta("part"):
			out.append(str(child.get_meta("part")))
	return out


## The colours' row shown, in order.
func _colour_row() -> Array:
	var out: Array = []
	var more: Control = _control("simple_colour_more")
	if more == null:
		return out
	for cell: Node in more.get_parent().get_parent().get_children():
		for swatch: Node in cell.get_children():
			if swatch.has_meta("colour"):
				out.append(int(swatch.get_meta("colour")))
	return out


func _kind_of(part: String) -> int:
	var info: PartLibrary.PartInfo = _library.parts.get(part)
	return SimpleMore.kind_of(info) if info != null else -1


func _name_of(part: String) -> String:
	var info: PartLibrary.PartInfo = _library.parts.get(part)
	return PartsBin.said_name(info) if info != null else part


## A point over the plate's middle, [param step] places of 50 points across.
## The plate's own middle on the screen (simplep1's _base_point), not the
## room's: Simple frames the empty plate clear of what floats at the room's
## foot (SimpleLayer.floats_view), and 30 points under the room's middle was
## the plate's front edge at 390 x 844, where a 1 x 8 rightly stood off it.
func _plate_spot(step: int = 0) -> Vector2:
	return _base_point(0.0, 0.0) + Vector2(Phone.px(root, -50.0 + 50.0 * step), 0.0)


## A placed part tapped, as a finger does (headless: the layer's own press).
func _tap_part(at: Vector2) -> void:
	if DisplayServer.get_name() == "headless":
		_simple.call("_press", at, 0)
		_simple.call("_release", at)
		await _frames(3)
		return
	if _desktop:
		await _click(at)
	else:
		await _tap_at(at)
	await _frames(3)


func _mouse_drag(at: Vector2, by: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _as_event(at)
	move.global_position = _as_event(at)
	move.relative = by
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(move)
	_flush()


## [param part] lifted out of the open sheet and let go at [param to] (where
## its ghost is aimed): a mouse's drag, a finger held still and then moved,
## or headless the sheet's and the layer's own calls. The id put, or 0. A
## [param refused] part is checked to stay in the sheet instead of riding.
func _drag_out(part: String, to: Vector2, refused: bool = false) -> int:
	var sheet: SimpleMore = _sheet()
	var cell: Control = _control("simple_more_part_" + part)
	if cell == null:
		_note2("no tile for %s in the sheet" % part)
		return 0
	_simple.set("last_drop", {})
	var from: Vector2 = cell.get_global_rect().get_center()
	var view_was: Transform3D = _camera.global_transform
	var riding: bool = false
	var faded: bool = false
	var finger: Vector2 = to + Vector2(0, Phone.px(root, float(_simple.get("lift_points")))) \
		if not _desktop else to
	if DisplayServer.get_name() == "headless":
		sheet.lift(part, from)
		_simple.call("more_carry_to", from.lerp(finger, 0.5))
		await _frames(2)
		riding = sheet.carrying
		faded = sheet.modulate.a < 0.05
		_simple.call("more_carry_to", finger)
		await _frames(2)
		_simple.call("more_drop", finger)
	elif _desktop:
		_mouse_move(from)
		await process_frame
		_mouse(from, true)
		await process_frame
		var was: Vector2 = from
		for n: int in 16:
			var now: Vector2 = from.lerp(finger, smoothstep(0.0, 1.0, float(n + 1) / 16.0))
			_mouse_drag(now, now - was)
			was = now
			await process_frame
			if n == 8:
				riding = sheet.carrying
				faded = sheet.modulate.a < 0.05
		_mouse(finger, false)
	else:
		_touch(0, from, true)
		var held: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - held < SimpleMore.HOLD_MS + 120:
			await process_frame
		riding = sheet.carrying
		await _drag_along(0, from, finger, 16)
		faded = sheet.modulate.a < 0.05
		_touch(0, finger, false)
	await _frames(4)
	await _seat_done()
	var put: Array = (_simple.get("last_drop") as Dictionary).get("put", [])
	_note2("%s out of the sheet to %s: riding %s, the sheet %s; the view %s; put %s (%s)" % [part, str(to.round()),
		str(riding), "see-through" if faded else "SHOWN", "moved" if _view_moved(view_was) else "still", str(put),
		str((_simple.get("last_drop") as Dictionary).get("why", ""))])
	if refused:
		_check("%s: refused, never rode out of the sheet" % part, not riding)
	elif not riding:
		_check("%s: rode the pointer out of the sheet" % part, false)
	return int(put[0]) if not put.is_empty() else 0


# -- timing ---------------------------------------------------------------------------


func _case_timing() -> void:
	await _fresh()
	await _frames(20)
	_check("nothing ordered before the first open", not SimpleMore.ordered())
	var sheet: SimpleMore = _sheet()
	for one: Array in [["every brick, the first open", "simple_more_bricks", 300],
			["every colour", "simple_colour_more", 60], ["every brick again", "simple_more_bricks", 60]]:
		var button: Button = _control(str(one[1]))
		await _frames(10)
		var from_us: int = Time.get_ticks_usec()
		var from_cpu: int = _cpu_us()
		button.pressed.emit()
		var timed: Array = await _timed_frames(int(one[2]), from_us, from_cpu)
		print("    %s: %d frames, the most %.1f ms in all (frame %d), %.1f ms on a CPU; over 50 ms: %d in all, %d on a CPU; load %s; %d tiles" % [
			one[0], one[2], timed[0], timed[4], timed[1], timed[2], timed[3], _load(), sheet.made])
		_check("%s: no frame over 50 ms on a CPU (most %.1f ms)" % [one[0], timed[1]], int(timed[3]) == 0)
		if str(one[1]) == "simple_more_bricks" and not SimpleMore.ordered():
			await _await_order()
		sheet.close()
		await _frames(4)
	_check("its order made", SimpleMore.ordered())
	await _hit("simple_more_bricks")
	for words: String in ["2x4", "slope", "3001"]:
		var from: int = Time.get_ticks_usec()
		sheet.find(words)
		var took: float = (Time.get_ticks_usec() - from) / 1000.0
		await _frames(2)
		print("    \"%s\" found %d in %.1f ms (load %s)" % [words, sheet.listed.size(), took, _load()])
	sheet.close()
	await _frames(4)


# -- tray -----------------------------------------------------------------------------


func _case_tray() -> void:
	await _fresh()
	var window: Rect2 = root.get_visible_rect()
	for n: int in SimpleLayer.GROUPS.size():
		var group: String = str(SimpleLayer.GROUPS[n][0]).to_lower()
		await _hit("simple_group_%s" % group)
		var more: Control = _control("simple_more_%s" % group)
		if not _check("%s: the row has a More" % group, more != null and more.is_visible_in_tree()):
			continue
		var row: Node = more.get_parent()
		var tiles: int = row.get_children().filter(func(c: Node) -> bool: return c.has_meta("part")).size()
		_check("%s: six parts, then the More at the row's end (%d, at %d of %d)" % [group, tiles, more.get_index(),
			row.get_child_count()], tiles == 6 and more.get_index() == row.get_child_count() - 1)
		_check("%s: the More on the screen, a fingertip's size (%s)" % [group, str(more.get_global_rect().size.round())],
			window.encloses(more.get_global_rect()) and more.size.x >= Phone.px(root, 44.0) - 1.0
			and more.size.y >= Phone.px(root, 44.0) - 1.0)
	await _hit("simple_group_bricks")
	var colours: Control = _control("simple_colour_more")
	_check("the colours end in their More, on the screen (%s)" % str(colours.get_global_rect() if colours else null),
		colours != null and colours.is_visible_in_tree() and window.encloses(colours.get_global_rect()))
	_check("twelve colours and the More (%d)" % _colour_row().size(), _colour_row().size() == 12)
	var strip: Rect2 = colours.get_parent().get_parent().get_global_rect() if colours else Rect2()
	_check("the colours' rows inside the window (%s)" % str(strip), window.encloses(strip))
	await _shot("tray")
	await _note_whole(window, [strip, (_control("simple_more_bricks").get_parent() as Control).get_global_rect()])


## Simple's longest line, its note on the parts it leaves alone, read whole
## in each language where Simple's words show ([method _said_shown]): every
## word of what is shown in sight, none cut, on the screen and clear of the
## tray (cut at two lines, a 390 phone lost its end). On a phone that is the
## status line over the tray (4f1f2b692: nothing over the model), one line
## that drops a line's last " · " parts where they do not fit: the note says
## what Full does first and why after one.
func _note_whole(window: Rect2, tray: Array) -> void:
	var layer: Control = _sheet().layer
	for code: String in ["en", "de", "fr", "es"]:
		Language.apply(code)
		var note: String = layer.atr("Simple leaves %d parts alone: Full changes them"
			+ " · in sub-assemblies, locked, tilted or bendy") % 2
		layer.call("_say", note, 6000)
		await _frames(3)
		var shown: Array = _said_shown()
		var words: Label = shown[0]
		var box: Rect2 = shown[1]
		var text: String = words.text if words != null else ""
		var clear: bool = tray.all(func(r: Variant) -> bool: return not (r as Rect2).intersects(box))
		_check("%s: the note on parts left alone reads whole (\"%s\" on %s, %s, %s, clear of the tray %s)"
			% [code, text, shown[2], str(box.size.round()), "every word in sight" if _uncut(words)
				else "CUT", clear], text.contains("2") and text.contains(layer.atr("Full"))
			and (note == text or note.begins_with(text + " · ")) and _uncut(words)
			and window.encloses(box) and clear)
		if code == "de":
			await _shot("note_de")
	Language.apply("en")
	layer.call("_say", "", 0)
	await _frames(2)


## Where what Simple just said shows: [its words' label, the box it stands
## in, which]. On a phone the status line over the tray (PhoneShell's, while
## the phone's bar is Simple's); in the frame the status bar's line; else a
## toast (BwToast).
func _said_shown() -> Array:
	var phone: Control = _main.get("_phone")
	if phone != null:
		var strip: Control = phone.get("_strip")
		return [phone.get("_strip_words"), strip.get_global_rect() if strip.is_visible_in_tree() else Rect2(),
			"the status line"]
	if bool(_simple.call("framed")):
		var status: Control = (_main.get("_shell") as Shell).status
		var line: Label = status.get("_hint")
		return [line, line.get_global_rect(), "the status bar"]
	var toasts: Array[BwToast] = BwToast.shown()
	if toasts.is_empty():
		return [null, Rect2(), "nowhere"]
	var toast: BwToast = toasts.back()
	return [toast.get_node(^"%Text"), (toast.get_node(^"%Panel") as Control).get_global_rect(), "a toast"]


## Whether [param words] shows all it holds: every line of a label that
## wraps, and a one-line label's text no wider than its room (one that clips
## or trims keeps its whole text, drawn cut).
func _uncut(words: Label) -> bool:
	if words == null or not words.is_visible_in_tree() or words.text.is_empty():
		return false
	if words.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return words.get_visible_line_count() == words.get_line_count()
	var font: Font = words.get_theme_font("font")
	var size: int = words.get_theme_font_size("font_size")
	var room: float = words.size.x - words.get_theme_stylebox("normal").get_minimum_size().x
	return font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room + 0.5


# -- every part -----------------------------------------------------------------------


func _case_parts() -> void:
	await _fresh()
	await _hit("simple_group_bricks")
	var sheet: SimpleMore = _sheet()
	await _hit("simple_more_bricks")
	_check("the Bricks row's More opens every brick (\"%s\")" % (sheet.get("_title") as Label).text,
		sheet.is_open() and sheet.kind == 0)
	var room: Rect2 = _simple.call("model_room", root.get_visible_rect())
	_check("the sheet over the model, under the header and over the tray (%s in %s)" % [
		str(sheet.get_global_rect()), str(room)], room.grow(1.0).encloses(sheet.get_global_rect()))
	_check("the tray stays under it", _control("simple_foot").is_visible_in_tree())
	if not _check("every brick's order made", await _await_order()):
		return
	var listed: Array = sheet.listed
	var first: Array = []
	for part: Variant in listed.slice(0, 12):
		first.append("%s %s" % [part, _name_of(str(part))])
	_note2("the first twelve: %s" % ", ".join(first))
	_check("hundreds of bricks (%d)" % listed.size(), listed.size() >= 200)
	var not_bricks: Array = listed.filter(func(p: Variant) -> bool: return _kind_of(str(p)) != 0)
	_check("every one a brick (%d not: %s)" % [not_bricks.size(), str(not_bricks.slice(0, 5))], not_bricks.is_empty())
	var staples: int = 0
	for part: String in SimpleLayer.GROUPS[0][1]:
		if listed.slice(0, 12).has(part):
			staples += 1
	_check("the most used first: %d of the tray's six bricks among the first twelve" % staples, staples >= 4)
	_check("its tiles made a page at a time (%d of %d)" % [sheet.made, listed.size()],
		sheet.made >= SimpleMore.PAGE and sheet.made < listed.size())
	if DisplayServer.get_name() != "headless":
		var from: int = Time.get_ticks_msec()
		var drawn: int = 0
		while Time.get_ticks_msec() - from < 20000:
			drawn = 0
			for cell: Node in (sheet.get("_grid") as Node).get_children():
				var tile: ThumbTile = cell.get_meta("tile") if cell.has_meta("tile") else null
				if tile != null and tile.texture != null:
					drawn += 1
			if drawn >= mini(12, sheet.made):
				break
			await process_frame
		_check("the first tiles pictured (%d in %d ms)" % [drawn, Time.get_ticks_msec() - from], drawn >= mini(12, sheet.made))
	await _shot("bricks_sheet")
	var scroll: ScrollContainer = sheet.get("_scroll")
	var was_made: int = sheet.made
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await _frames(8)
	_check("scrolled to its end: more made (%d, %d before)" % [sheet.made, was_made], sheet.made > was_made)
	await _hit("simple_group_plates")
	_check("the Plates tab while it is up: every plate (%d, kind %d)" % [sheet.listed.size(), sheet.kind],
		sheet.is_open() and sheet.kind == 1 and _kind_of(str(sheet.listed[0])) == 1)
	await _hit("simple_group_bricks")
	_check("back to Bricks: every brick", sheet.is_open() and sheet.kind == 0)
	# A pasted no-break space and a zero-width one find what typed words do.
	var pasted: String = "2" + String.chr(0xA0) + "x" + String.chr(0x200B) + String.chr(0xA0) + "4"
	for asked: Array in [["2x4", "3001"], ["2 x 4", "3001"], [pasted, "3001"], ["3001", "3001"], ["1x6", TAKEN],
			["brick 1x8", DRAGGED]]:
		sheet.find(str(asked[0]))
		await _frames(2)
		var at: int = sheet.listed.find(asked[1])
		_check("\"%s\" finds %s %s among the first four (at %d of %d)" % [asked[0], asked[1], _name_of(str(asked[1])),
			at, sheet.listed.size()], at >= 0 and at < 4)
	sheet.find("2x4")
	await _frames(4)
	await _shot("bricks_found_2x4")
	await _size_only(sheet)
	sheet.find("1x2")
	await _frames(2)
	var kinds: Array = sheet.listed.map(func(p: Variant) -> int: return _kind_of(str(p)))
	var last_brick: int = kinds.rfind(0)
	var first_other: int = -1
	for n: int in kinds.size():
		if kinds[n] != 0:
			first_other = n
			break
	_check("\"1x2\" finds every kind, the bricks first (%d found; last brick %d, first other %d)" % [kinds.size(),
		last_brick, first_other], first_other > 0 and last_brick < first_other)
	sheet.find("zzqx")
	await _frames(2)
	_check("words that find nothing say what to try (\"%s\")" % sheet.line_said(),
		sheet.listed.is_empty() and sheet.line_said().begins_with("Nothing found"))
	# Taken by a tap, then put from its row.
	sheet.find("1x6")
	await _frames(3)
	await _hit("simple_more_part_" + TAKEN)
	_check("a tap on %s takes it: the sheet shut" % _name_of(TAKEN), not sheet.is_open())
	_check("the tray's choice (%s)" % str(_simple.call("chosen_brick")), str(_simple.call("chosen_brick")) == TAKEN)
	_check("first in the Bricks row (%s)" % str(_row()), not _row().is_empty() and _row()[0] == TAKEN)
	_check("kept as the tray's own (%s)" % str(SimpleTray.parts()), SimpleTray.parts().has(TAKEN)
		and SimpleTray.parts()[0] == TAKEN)
	var id1: int = await _put(TAKEN, 4, _plate_spot(0))
	await _seat_done()
	var brick1: BrickWorld.Brick = _world.get_brick(id1)
	_check("put on the plate from its row (%d, %s)" % [id1, brick1.part_id if brick1 else "none"],
		brick1 != null and brick1.part_id == TAKEN)
	await _tap_at(_empty_point())
	_builder.clear_selection()
	# Dragged out of the sheet onto the plate.
	await _hit("simple_more_bricks")
	sheet.find("1x8")
	await _frames(3)
	var id2: int = await _drag_out(DRAGGED, _plate_spot(2))
	var brick2: BrickWorld.Brick = _world.get_brick(id2)
	_check("%s dragged out of the sheet and let go over the plate: put (%d)" % [_name_of(DRAGGED), id2],
		brick2 != null and brick2.part_id == DRAGGED)
	_check("the sheet shut after", not sheet.is_open())
	_check("the row after: 1 x 8, then 1 x 6, then the tray's own (%s)" % str(_row()),
		_row().size() == 6 and _row()[0] == DRAGGED and _row()[1] == TAKEN)
	await _shot("tray_after_bricks")
	# Let go over the tray: nothing put.
	await _hit("simple_more_bricks")
	sheet.find("2x4")
	await _frames(3)
	var count: int = _world.brick_count()
	await _drag_out("3001", _control("simple_foot").get_global_rect().get_center())
	_check("dragged out and let go over the tray: nothing put (%d parts, %d before; %s)" % [_world.brick_count(), count,
		str((_simple.get("last_drop") as Dictionary).get("why", ""))], _world.brick_count() == count)
	_check("and not taken into the row (%s)" % str(_row()), _row()[0] == DRAGGED)


# -- refused --------------------------------------------------------------------------


## A size asked finds only parts of that size, either way round, the plain
## one first; and each cell names its part without the word the sheet's
## title says, in two whole lines.
func _size_only(sheet: SimpleMore) -> void:
	var twos: Array = sheet.listed.duplicate()
	var wrong: Array = twos.filter(func(p: Variant) -> bool:
		return SimpleMore.size_fit(_info(str(p)).name, [2, 4]) < 0)
	_check("\"2x4\" lists only 2 x 4 parts, the plain brick first (%d found, %s first; not that size: %s)" % [twos.size(),
		str(twos[0]) if not twos.is_empty() else "none", str(wrong.slice(0, 4))],
		not twos.is_empty() and wrong.is_empty() and str(twos[0]) == "3001")
	var others: Array = twos.slice(0, 6).filter(func(p: Variant) -> bool:
		return SimpleMore.size_fit(_info(str(p)).name, [2, 4]) == 0)
	_check("the first row holds no other system's (Duplo, Quatro: %s)" % str(others), others.is_empty())
	var line: String = (sheet.get("_line") as Label).text
	_check("its count is theirs (\"%s\")" % line, line.contains(str(twos.size())))
	sheet.find("4x2")
	await _frames(2)
	var fours: Array = sheet.listed.duplicate()
	fours.sort()
	var sorted: Array = twos.duplicate()
	sorted.sort()
	_check("\"4x2\" lists the same parts (%d)" % fours.size(), fours == sorted and str(sheet.listed[0]) == "3001")
	sheet.find("2x4")
	await _frames(4)
	var cells: Array = sheet.get("_grid").get_children().slice(0, 12)
	var names: Array = []
	var shown: Array = []
	var cut: Array = []
	var worded: Array = []
	for cell: Node in cells:
		var label: Label = cell.find_children("*", "Label", true, false)[0] as Label
		names.append(label.text)
		var lines: String = _two_lines(label)
		shown.append(lines)
		if lines != label.text:
			cut.append(lines)
		if label.text.begins_with("Brick "):
			worded.append(label.text)
	print("    the first names: %s" % " | ".join(names))
	print("    cut at two lines: %s" % str(cut))
	var alike: Array = shown.filter(func(n: Variant) -> bool: return shown.count(n) > 1)
	_check("the first 12 names leave off the title's Brick (%s)" % str(worded), worded.is_empty())
	_check("and no two of them read the same in their two lines (alike: %s; %d of 12 whole)" % [str(alike),
		12 - cut.size()], alike.is_empty())
	var said: String = str(cells[0].get("accessibility_name")) if not cells.is_empty() else ""
	_check("a reader still hears the whole name (\"%s\")" % said, said.begins_with(_name_of("3001")))


## What [param label]'s first two lines show, broken as it breaks them.
func _two_lines(label: Label) -> String:
	var para := TextParagraph.new()
	para.width = label.size.x
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	para.add_string(label.text, label.get_theme_font("font"), label.get_theme_font_size("font_size"))
	if para.get_line_count() <= 2:
		return label.text
	return label.text.substr(0, para.get_line_range(1).y).strip_edges()


func _info(part: String) -> PartLibrary.PartInfo:
	var library: PartLibrary = _sheet().library
	return library.parts.get(part) if library != null else null


func _case_refuse() -> void:
	await _fresh()
	await _hit("simple_group_specials")
	await _hit("simple_more_specials")
	var sheet: SimpleMore = _sheet()
	await _await_order()
	var refused: Dictionary = {}
	for kind: int in 5:
		var none: int = 0
		for part: String in sheet.parts_of(kind):
			if not str(_simple.call("refuses", part)).is_empty():
				none += 1
		refused[SimpleMore.title_of(kind)] = "%d of %d" % [none, sheet.parts_of(kind).size()]
	_note2("refused, by kind: %s" % str(refused))
	var part: String = ""
	for one: String in sheet.parts_of(4):
		if not str(_simple.call("refuses", one)).is_empty():
			part = one
			break
	var why: String = str(_simple.call("refuses", part))
	if not _check("a part of Specials Simple cannot stand on studs is listed (%s %s: %s)" % [part, _name_of(part), why],
			not part.is_empty()):
		return
	sheet.find(part)
	await _frames(3)
	var cell: Control = _control("simple_more_part_" + part)
	var tile: ThumbTile = cell.get_meta("tile") if cell != null and cell.has_meta("tile") else null
	_check("shown, dimmed (%s)" % (str(tile.modulate.a) if tile else "no tile"), tile != null and tile.modulate.a < 0.5)
	var count: int = _world.brick_count()
	var chosen: String = str(_simple.call("chosen_brick"))
	await _hit_control(cell)
	_check("a tap on it takes nothing: the sheet up, nothing chosen, said why (\"%s\")" % sheet.line_said(),
		sheet.is_open() and str(_simple.call("chosen_brick")) == chosen and sheet.line_said() == why)
	await _shot("refused")
	var put: int = await _drag_out(part, _plate_spot(1), true) if sheet.is_open() else 0
	_check("a drag of it takes nothing (%d parts, %d before; put %d; carrying %s)" % [_world.brick_count(), count, put,
		str(sheet.carrying)], _world.brick_count() == count and put == 0 and not sheet.carrying)
	_check("nor joins the row (%s)" % str(SimpleTray.parts()), not SimpleTray.parts().has(part))
	sheet.close()
	await _frames(3)


# -- every colour ---------------------------------------------------------------------


func _case_colours() -> void:
	await _fresh()
	var sheet: SimpleMore = _sheet()
	await _hit("simple_colour_more")
	_check("the colours' More opens every colour (\"%s\")" % (sheet.get("_title") as Label).text,
		sheet.is_open() and sheet.kind == SimpleMore.COLOUR_SHEET)
	var listed: Array = sheet.listed
	_check("every colour (%d)" % listed.size(), listed.size() >= 60)
	var missing: Array = Array(SimpleLayer.COLOURS).filter(func(c: int) -> bool: return not listed.has(c))
	_check("the row's twelve among them (%s missing)" % str(missing), missing.is_empty())
	var clear_first: int = -1
	for n: int in mini(24, listed.size()):
		if _library.color(int(listed[n])).is_transparent():
			clear_first = n
			break
	_check("solid colours first (the first see-through at %d)" % clear_first, clear_first == -1 or clear_first >= 20)
	var named: int = 0
	var wrong: Array = []
	# The one picker's swatches (ColourPicker, uxfixD), each by the app's name.
	for cell: Node in sheet.find_children("swatch_*", "", true, false):
		var code: int = int(cell.get_meta("code"))
		if (cell as Control).accessibility_name == PartWords.colour_shown(_library.color(code)):
			named += 1
		else:
			wrong.append(code)
	_check("each by its plain name (%d named, %s not)" % [named, str(wrong)], wrong.is_empty() and named > 0)
	await _shot("colour_sheet")
	sheet.find("sand green")
	await _frames(2)
	_check("\"sand green\" finds Sand Green first (%s)" % str(sheet.listed.slice(0, 3)),
		not sheet.listed.is_empty() and int(sheet.listed[0]) == SAND_GREEN)
	await _hit("simple_more_colour_%d" % SAND_GREEN)
	_check("a tap on Sand Green: in hand, the sheet shut (%d)" % _builder.held_color,
		_builder.held_color == SAND_GREEN and int(_simple.call("chosen_colour")) == SAND_GREEN and not sheet.is_open())
	_check("first in the colours' row, twelve still (%s)" % str(_colour_row()),
		_colour_row().size() == 12 and _colour_row()[0] == SAND_GREEN)
	_check("kept as the tray's own (%s)" % str(SimpleTray.colours()), SimpleTray.colours()[0] == SAND_GREEN)
	# A brick the Bricks row still shows after the parts case's two took the
	# row's front (a window's put drags it from its tile).
	# Behind the parts case's two (a 390 window's _plate_spot(1) lands on the
	# side of its Brick 1 x 6, where Simple rightly puts nothing): halfway
	# from the plate's middle to its far edge, whichever way that is on the
	# screen (70 points over its middle was past the edge once the drags
	# aimed at the plate's own middle).
	var one_way: Vector2 = _base_point(0.0, 0.5)
	var other_way: Vector2 = _base_point(0.0, -0.5)
	var spot: Vector2 = one_way if one_way.y < other_way.y else other_way
	# Back to Bricks by its tab, as a person goes (the refuse case left
	# Specials up): _put's own switch hands back a tile not yet laid out,
	# and its drag began at the tray's corner.
	await _hit("simple_group_bricks")
	await _frames(3)
	var id: int = await _put("3004", SAND_GREEN, spot)
	if id == 0:
		_note2("nothing put at %s: %s" % [str(spot), str(_simple.get("last_drop"))])
	await _seat_done()
	var brick: BrickWorld.Brick = _world.get_brick(id)
	_check("Brick 1 x 2 put in Sand Green (%d)" % (brick.color_code if brick else -1),
		brick != null and brick.color_code == SAND_GREEN)
	if brick == null:
		return
	await _tap_part(_point_on(id))
	_check("it chosen (%s)" % str(_simple.call("acts_on")), (_simple.call("acts_on") as Array).has(id))
	await _hit("simple_colour_more")
	sheet.find("dark red")
	await _frames(2)
	await _hit("simple_more_colour_%d" % DARK_RED)
	_check("Dark Red from the sheet paints the part chosen (%d)" % _world.get_brick(id).color_code,
		_world.get_brick(id).color_code == DARK_RED)
	await _shot("colours_after")
	await _press_button("undo")
	await _frames(3)
	_check("one Undo takes the paint back (%d)" % _world.get_brick(id).color_code,
		_world.get_brick(id).color_code == SAND_GREEN)


# -- keys -----------------------------------------------------------------------------


## A key pressed and let go as a keyboard sends it (simplereview_probe's).
func _keypress(code: Key, text: String = "", shift: bool = false) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.shift_pressed = shift
		if not text.is_empty():
			key.unicode = text.unicode_at(0)
		key.pressed = down
		Input.parse_input_event(key)
		_flush()
		await process_frame
	await process_frame


func _type(text: String) -> void:
	for c: String in text:
		await _keypress(KEY_SPACE if c == " " else OS.find_keycode_from_string(c.to_upper()), c)


func _focus_said() -> String:
	var owner: Control = root.gui_get_focus_owner()
	if owner == null:
		return "nothing"
	return "%s %s (%s)" % [owner.get_class(), owner.name, "shown" if owner.is_visible_in_tree() else "HIDDEN"]


## Until the sheet has read what was typed: its search waits a moment
## (SEARCH_DEBOUNCE) after the last key, which headless is many frames.
func _searched() -> void:
	var timer: Timer = _sheet().get("_debounce")
	var from: int = Time.get_ticks_msec()
	while timer != null and not timer.is_stopped() and Time.get_ticks_msec() - from < 3000:
		await process_frame
	await _frames(2)


func _case_keys() -> void:
	await _fresh()
	var sheet: SimpleMore = _sheet()
	await _hit("simple_group_bricks")
	await _keypress(KEY_SLASH, "/")
	await _frames(3)
	_check("/ in Simple opens every brick, its search in the keys' hands (%s)" % _focus_said(),
		sheet.is_open() and sheet.kind == 0 and root.gui_get_focus_owner() == sheet.search_field())
	await _type("1x6")
	await _searched()
	_check("\"1x6\" typed: %s among the first three (%s)" % [_name_of(TAKEN), str(sheet.listed.slice(0, 3))],
		sheet.listed.slice(0, 3).has(TAKEN))
	await _keypress(KEY_ENTER)
	await _frames(3)
	_check("Enter takes the first: the sheet shut, %s chosen (%s)" % [str(sheet.listed[0]) if not sheet.listed.is_empty()
		else "-", str(_simple.call("chosen_brick"))], not sheet.is_open()
		and str(_simple.call("chosen_brick")) == str(sheet.listed[0]))
	await _keypress(KEY_SLASH, "/")
	await _frames(3)
	await _keypress(KEY_DOWN)
	var first: Control = root.gui_get_focus_owner()
	_check("Down: the first tile has the keys (%s)" % _focus_said(),
		first != null and str(first.name).begins_with("simple_more_part_"))
	await _keypress(KEY_RIGHT)
	var second: Control = root.gui_get_focus_owner()
	_check("Right: the next tile (%s)" % _focus_said(), second != null and second != first
		and str(second.name).begins_with("simple_more_part_"))
	var meant: String = str(second.get_meta("part", "")) if second != null else ""
	await _keypress(KEY_SPACE, " ")
	await _frames(3)
	_check("Space takes it (%s, %s)" % [meant, str(_simple.call("chosen_brick"))],
		not sheet.is_open() and str(_simple.call("chosen_brick")) == meant)
	await _keypress(KEY_SLASH, "/")
	await _frames(3)
	var chosen: String = str(_simple.call("chosen_brick"))
	await _keypress(KEY_ESCAPE)
	_check("Escape shuts the sheet and only the sheet (%s still chosen)" % str(_simple.call("chosen_brick")),
		not sheet.is_open() and str(_simple.call("chosen_brick")) == chosen and not chosen.is_empty())
	await _keypress(KEY_ESCAPE)
	_check("a second Escape lets go of the choice (%s)" % str(_simple.call("chosen_brick")),
		str(_simple.call("chosen_brick")).is_empty())
	await _keypress(KEY_C, "C", true)
	await _frames(3)
	_check("Shift+C opens every colour, its search in the keys' hands (%s)" % _focus_said(),
		sheet.is_open() and sheet.kind == SimpleMore.COLOUR_SHEET and root.gui_get_focus_owner() == sheet.search_field())
	await _type("olive")
	await _searched()
	var found: int = int(sheet.listed[0]) if not sheet.listed.is_empty() else -1
	await _keypress(KEY_ENTER)
	await _frames(3)
	_check("\"olive\" and Enter: %s in hand (%d)" % [_library.color(found).name if found >= 0 else "none",
		_builder.held_color], found >= 0 and _builder.held_color == found and not sheet.is_open())
	var owner: Control = root.gui_get_focus_owner()
	_check("the keys go nowhere a person cannot see after (%s)" % _focus_said(),
		owner == null or owner.is_visible_in_tree())


# -- save -----------------------------------------------------------------------------


func _case_save() -> void:
	await _fresh()
	var sheet: SimpleMore = _sheet()
	await _hit("simple_group_bricks")
	await _hit("simple_more_bricks")
	await _await_order()
	sheet.find("1x6")
	await _frames(3)
	await _hit("simple_more_part_" + TAKEN)
	var a: int = await _put(TAKEN, 4, _plate_spot(0))
	await _seat_done()
	await _tap_at(_empty_point())
	_builder.clear_selection()
	await _hit("simple_colour_more")
	sheet.find("sand green")
	await _frames(2)
	await _hit("simple_more_colour_%d" % SAND_GREEN)
	await _hit("simple_more_bricks")
	sheet.find("1x8")
	await _frames(3)
	var b: int = await _drag_out(DRAGGED, _plate_spot(2))
	_builder.clear_selection()
	var made: Array = [a, b].filter(func(id: int) -> bool: return _world.get_brick(id) != null)
	if not _check("two parts from the sheets on the plate (%s)" % str(made), made.size() == 2):
		return
	_check("the second in Sand Green (%d)" % _world.get_brick(b).color_code, _world.get_brick(b).color_code == SAND_GREEN)
	var in_simple: Array = _said_parts()
	var simple_file: String = ProjectSettings.globalize_path("user://simplemore_simple.ldr")
	_check("saved in Simple", bool(_main.call("save_model", simple_file)))
	var simple_text: String = FileAccess.get_file_as_string(simple_file)
	_check("its lines name both: %s in 4, %s in %d" % [TAKEN, DRAGGED, SAND_GREEN],
		_has_line(simple_text, 4, TAKEN) and _has_line(simple_text, SAND_GREEN, DRAGGED))
	_main.call("use_controls", &"full")
	await _frames(6)
	await _open(simple_file)
	var in_full: Array = _said_parts()
	if not _check("opened in Full: the same parts, colours and places (%d, %d in Simple)" % [in_full.size(),
			in_simple.size()], in_full == in_simple):
		_note2("in Simple: %s" % str(in_simple))
		_note2("in Full:   %s" % str(in_full))
	var full_file: String = ProjectSettings.globalize_path("user://simplemore_full.ldr")
	_check("saved again in Full", bool(_main.call("save_model", full_file)))
	var full_text: String = FileAccess.get_file_as_string(full_file)
	_check("Full's save of it byte for byte Simple's (%d and %d bytes)" % [full_text.length(), simple_text.length()],
		full_text == simple_text)
	_main.call("use_controls", &"simple")
	await _frames(6)


## Every part as its part, colour and place, sorted: ids are not kept by a
## save and an open.
func _said_parts() -> Array:
	var out: Array = []
	for brick: BrickWorld.Brick in _world.bricks():
		if _store.scenery.has(brick.id):
			continue
		var t: Transform3D = brick.transform
		out.append("%s %d %s %s %s %s" % [brick.part_id, brick.color_code, str(t.origin.round()),
			str(t.basis.x.round()), str(t.basis.y.round()), str(t.basis.z.round())])
	out.sort()
	return out


func _has_line(text: String, colour: int, part: String) -> bool:
	for line: String in text.split("\n"):
		var words: PackedStringArray = line.strip_edges().split(" ", false)
		if words.size() >= 15 and words[0] == "1" and words[1] == str(colour) \
				and words[14].to_lower() == part + ".dat":
			return true
	return false


# -- kept across a restart ------------------------------------------------------------


## What the rows should begin with after a restart, beside the tray's file
## for the run after.
func _keep_wanted() -> void:
	var wanted := ConfigFile.new()
	wanted.set_value("rows", "bricks", _simple.call("row_parts", 0))
	wanted.set_value("rows", "colours", _simple.call("colour_row"))
	wanted.save(_tray_file + ".wanted")
	_check("the tray's own kept on disk (%s: parts %s, colours %s)" % [_tray_file.get_file(),
		str(SimpleTray.parts().slice(0, 4)), str(SimpleTray.colours().slice(0, 4))],
		FileAccess.file_exists(_tray_file) or (SimpleTray.parts().is_empty() and SimpleTray.colours().is_empty()))


func _case_again() -> void:
	var wanted := ConfigFile.new()
	if not _check("the first run's rows to hold to (%s.wanted)" % _tray_file.get_file(),
			wanted.load(_tray_file + ".wanted") == OK):
		return
	var bricks: Array = wanted.get_value("rows", "bricks", [])
	var colours: Array = wanted.get_value("rows", "colours", [])
	await _hit("simple_group_bricks")
	_check("after a restart the Bricks row is the one left (%s; %s before)" % [str(_row()), str(bricks)],
		_row() == bricks and bricks != Array(SimpleLayer.GROUPS[0][1]))
	_check("and the colours' (%s; %s before)" % [str(_colour_row()), str(colours)],
		_colour_row() == colours and colours != Array(SimpleLayer.COLOURS))
	await _shot("tray_after_restart")
