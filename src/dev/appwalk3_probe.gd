## appwalk3: what tripped the first-timer's house in Simple (bench/results/
## appwalk3-2026-11-30/WALK.md), each at its cause. Built on smrev's probe (its
## scenes and fingers; headless a finger is Simple's own press and let-go).
##
##   godot --headless --path . --script src/dev/appwalk3_probe.gd -- --headless-ok
##   tools/probe.sh appwalk3_probe -- --headless-ok
##   PROBE_SIZE=390x844 tools/probe.sh appwalk3_probe -- --pictures=DIR
##
## --case= (all when not said):
##   roof   "roof" typed: the parts search, and Simple's every slope, answer
##          with the slopes LEGO calls roof tiles, most used first, not the
##          Roof 6 x 8 x 9 Half Pyramid that answered before
##   tabs   a part chosen on one tab's row is let go of when another tab is
##          shown: a tap on a brick then picks the brick and puts nothing
##          down (the walk's slope stood on a wall tapped on Bricks); a
##          choice on the tab still shown is kept; and the sibling, a roof
##          dragged out of Bricks' More onto the model turns the tray to
##          Slopes, where the 2 x 4 chosen before has no tile: let go of
## Exits non-zero when a check fails.
extends "res://src/dev/smrev_probe.gd"


func _probe_name() -> String:
	return "appwalk3_probe"


func _run() -> void:
	if not await _start("roof,tabs"):
		return
	for one: String in ["roof", "tabs"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"roof":
				await _case_roof()
			"tabs":
				await _case_tabs()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


## [param part]'s tile on the row shown tapped: headless its own tap
## (_tile_input's), a tile being no button; in a window a finger or a click.
func _tile(part: String) -> void:
	var tile: Control = _control("simple_brick_" + part)
	if tile == null:
		_note2("simple_brick_%s: not on the row shown" % part)
		return
	if _headless():
		_simple.call("_tap_tile", part)
		await _frames(3)
	elif _desktop:
		await _click(tile.get_global_rect().get_center())
	else:
		await _tap_at(tile.get_global_rect().get_center())
	await _frames(3)


## Whether [param part] is a slope with an angle, as LEGO's Roof Tiles are.
func _roof_tile(part: String) -> bool:
	var info: PartLibrary.PartInfo = (_main.get("_library") as PartLibrary).parts.get(part)
	var name: String = info.name if info != null else ""
	return name.begins_with("Slope Brick ") and name.substr(12, 1).is_valid_int()


func _case_roof() -> void:
	var library: PartLibrary = _main.get("_library")
	var found: Array[PartLibrary.PartInfo] = library.search("roof", 6)
	var said: Array = []
	for info: PartLibrary.PartInfo in found:
		said.append("%s %s" % [info.id, info.name.strip_edges()])
	_note2("the search's first six for \"roof\": %s" % ", ".join(said))
	_check("the parts search answers \"roof\" with a roof tile, a slope (%s)" % (said[0] if not said.is_empty() else "none"),
		not found.is_empty() and _roof_tile(found[0].id))
	var staples: Array = found.filter(func(info: PartLibrary.PartInfo) -> bool:
		return info.id in ["3039", "3037", "3038", "3040b", "3298"])
	_check("the slopes every house is roofed with among the first six (%d of 3039, 3037, 3038, 3040b, 3298)"
		% staples.size(), staples.size() >= 2)
	var named: Array[PartLibrary.PartInfo] = library.search("roof 6 x 8 x 9", 3)
	_check("a part named Roof is still found by its name (%s)" % (named[0].name.strip_edges() if not named.is_empty() else "none"),
		not named.is_empty() and named[0].id == "33215")
	# Simple's every slope, as the walk typed it.
	await _fresh()
	await _hit("simple_group_slopes")
	await _hit("simple_more_slopes")
	var sheet: SimpleMore = _sheet()
	if not _check("Slopes' More opens every slope", sheet.is_open() and sheet.kind == 2):
		return
	await _await_order()
	sheet.find("roof")
	await _searched()
	var first: Array = []
	for part: Variant in sheet.listed.slice(0, 6):
		first.append("%s %s" % [part, _name_of(str(part))])
	_note2("every slope, \"roof\": %s (%s)" % [", ".join(first), sheet.line_said()])
	_check("Simple's every slope answers \"roof\" with a roof tile first (%s)" % (first[0] if not first.is_empty() else "none"),
		not sheet.listed.is_empty() and _roof_tile(str(sheet.listed[0])))
	_check("not the Roof 6 x 8 x 9 Half Pyramid first", sheet.listed.is_empty() or str(sheet.listed[0]) != "33215")
	await _shot("roof_found")
	sheet.close()
	await _frames(3)


func _case_tabs() -> void:
	if not await _base("3001"):
		return
	var wall: int = _lay("3001", 4, 0.0, 0.0)
	await _laid()
	var at: Vector2 = _point_on_part(wall)
	if not _check("a 2 x 4 on the plate, a point on it", wall != 0 and at != Vector2.INF):
		return
	# The tray's 2 x 4 chosen, then the Slopes tab: let go of.
	await _hit("simple_group_bricks")
	await _tile("3001")
	_check("the 2 x 4's tile chosen: in hand (%s, %s)" % [_simple.call("chosen_brick"), _verbs.mode],
		str(_simple.call("chosen_brick")) == "3001" and _verbs.mode == "place")
	await _hit("simple_group_slopes")
	_check("Slopes shown: the 2 x 4 out of sight is let go of (chosen \"%s\", %s)" % [_simple.call("chosen_brick"),
		_verbs.mode], str(_simple.call("chosen_brick")).is_empty() and _verbs.mode == "select")
	# A slope chosen on Slopes is kept while Slopes is shown.
	var slope: String = str((_simple.call("row_parts", 2) as Array)[0])
	await _tile(slope)
	await _hit("simple_group_slopes")
	_check("a slope chosen on Slopes, Slopes pressed again: still chosen (%s)" % _simple.call("chosen_brick"),
		str(_simple.call("chosen_brick")) == slope)
	# The walk's own: a part taken from every slope, put down, Bricks shown,
	# the wall tapped to pick it.
	await _hit("simple_more_slopes")
	var sheet: SimpleMore = _sheet()
	await _await_order()
	sheet.find("roof")
	await _searched()
	var roof: String = str(sheet.listed[0]) if not sheet.listed.is_empty() else ""
	if not _check("a roof found to take (%s)" % roof, not roof.is_empty()):
		return
	await _hit("simple_more_part_" + roof)
	_check("taken from the sheet: chosen on Slopes (%s, tab %d)" % [_simple.call("chosen_brick"), _simple.call("shown_group")],
		str(_simple.call("chosen_brick")) == roof and int(_simple.call("shown_group")) == 2)
	await _hit("simple_group_bricks")
	_check("Bricks shown: the slope out of sight is let go of (chosen \"%s\", %s, hint \"%s\")" % [
		_simple.call("chosen_brick"), _verbs.mode, _simple.call("hint")],
		str(_simple.call("chosen_brick")).is_empty() and _verbs.mode == "select")
	var parts: int = _world.brick_count()
	await _down(at)
	await _up(at)
	await _frames(4)
	var picked: Array = _simple.call("acts_on")
	_check("a tap on the wall picks it (%s) and puts nothing down (%d parts, %d before)" % [str(picked),
		_world.brick_count(), parts], picked == [wall] and _world.brick_count() == parts)
	var builder: Builder = _main.get("_builder")
	_check("no ghost of the slope on it", not builder.has_preview())
	await _shot("bricks_after_roof")
	# The sibling: the 2 x 4 chosen on Bricks, a roof found by words in
	# Bricks' own More and dragged out onto the plate; the tray turns to
	# Slopes, where the 2 x 4 has no tile, so it is let go of too.
	var second: int = _lay("3001", 4, 0.0, 0.0, 60.0)
	await _laid()
	var plate_at: Vector2 = _point_on_part(second)
	await _tile("3001")
	_check("the 2 x 4 chosen again (%s, %s)" % [_simple.call("chosen_brick"), _verbs.mode],
		str(_simple.call("chosen_brick")) == "3001")
	await _hit("simple_more_bricks")
	sheet = _sheet()
	await _await_order()
	sheet.find("roof")
	await _searched()
	var found: String = ""
	for one: Variant in sheet.listed:
		if _kind_of(str(one)) == 2:
			found = str(one)
			break
	parts = _world.brick_count()
	var put: int = await _drag_out(found, plate_at) if not found.is_empty() and plate_at != Vector2.INF else 0
	await _frames(4)
	_check("a roof dragged out of Bricks' More put down (%s, %d parts, %d before)" % [found, _world.brick_count(), parts],
		put != 0 and _world.brick_count() == parts + 1)
	_check("the tray turned to Slopes and let the 2 x 4 go (tab %d, chosen \"%s\", %s)" % [
		_simple.call("shown_group"), _simple.call("chosen_brick"), _verbs.mode],
		int(_simple.call("shown_group")) == 2 and str(_simple.call("chosen_brick")).is_empty() \
			and _verbs.mode == "select")
	await _shot("roof_dragged_from_bricks")
