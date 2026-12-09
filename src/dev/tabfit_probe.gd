## tabfit: the top bar fits its row once a change settles, never in a loop
## (apphunt2, 12-07), in a window: headless has no window across, so no search
## to give the tabs room (ModelBar._fit_mark) and nothing here would run.
##
##   godot --path . --resolution 1920x1080 --script src/dev/tabfit_probe.gd -- [--pictures=DIR]
##
## The docs' saving-tabs window (Car, Boat and House at 1400 x 900) ran the
## message queue out of memory in ModelBar._fit_mark: giving the tabs the
## search's room also put the History's chevron away, the fit counted only
## the search's room back, so the tabs that fitted with both gave, fitted,
## took it back and gave again, two more fits queued each turn.
##
## Car, Boat and House opened: the window made each width, four units apart,
## round the one where they stop standing whole beside the search at its
## full 300 (read at 1400 from the room they have to spare: 2 units, so the
## docs' window, Car's dot shown, was in the band), the old rule's band
## within the History chevron's width below it among them; then six tabs at
## widths 1200 to 1920; the shown tab renamed a letter at a time,
## longer and shorter; a tab closed with its × and another by the middle
## button's way; a tab dragged past two. After each: no frame fitted the row
## more than ModelBar.FITS_A_FRAME times or sorted it more than SORTS_A_FRAME,
## and then QUIET frames with no fit, no sort, and the search's giving and the
## app bar's folds as they were: the row settled. On pre261 the band's first
## width ran the message queue out of memory and the window aborted.
##
## The fold table's side of the same row (src/ui/studio/folds.gd, narrowfit;
## ahmerge, 12-08): its measure of the row (ModelBar.row_needs) one number at
## every width of the three tabs' sweep, the search giving the tabs its room or
## not, as it asks as if not given; and the six tabs from 1240 down to 760 and
## back up, each width settled, the app bar's folds as many or more as the
## window narrows and the same at a width reached from either side, and each
## width laid out a unit a point (foldsfix: the window's scale was kept while
## it moved by under 1%, so 1307 was laid out 1311 units across going
## narrower and the folds followed the width it came from).
## With --pictures=DIR the bar at 1400 x 900 with Car, Boat and House:
## DIR/tabfit_1400x900.png.
extends "res://src/dev/doctabs_probe.gd"

## The frame's one table of folds (narrowfit).
const Folds := preload("res://src/ui/studio/folds.gd")

## The row's sorts one frame may take: a fit's own and the tabs' laying, a
## few each.
const SORTS_A_FRAME := 12
## Frames with nothing changing, in which a settled row neither fits nor sorts.
const QUIET := 12

var _row: Container
var _sorts: int = 0
var _seen_sorts: int = 0
var _seen_fits: int = 0
var _worst_sorts: int = 0
var _worst_fits: int = 0


func _initialize() -> void:
	_cases = PackedStringArray(["fit"])
	super()


func _fits() -> int:
	var made: Variant = _bar.get("fits")
	return int(made) if made != null else 0


func _counted() -> void:
	_sorts += 1


## Each frame, the fits and sorts the frame before took.
func _tick() -> void:
	var fits: int = _fits()
	_worst_sorts = maxi(_worst_sorts, _sorts - _seen_sorts)
	_worst_fits = maxi(_worst_fits, fits - _seen_fits)
	_seen_sorts = _sorts
	_seen_fits = fits


## The frames after a change: the most fits and sorts one took, then whether
## the row stood still for QUIET frames. "" when both held, else why not.
func _after(frames: int) -> String:
	_worst_sorts = 0
	_worst_fits = 0
	await _frames(frames)
	var busy: String = ""
	var most_fits: int = int(_bar.get("FITS_A_FRAME")) if _bar.get("FITS_A_FRAME") != null else 1 << 30
	if _worst_fits > most_fits or _worst_sorts > SORTS_A_FRAME:
		busy = "a frame fitted %d and sorted %d" % [_worst_fits, _worst_sorts]
	var sorts: int = _sorts
	var fits: int = _fits()
	var gives: Variant = _bar.get("_finder_gives")
	var folds: PackedStringArray = _app_folds()
	await _frames(QUIET)
	if _sorts != sorts or _fits() != fits or _bar.get("_finder_gives") != gives:
		busy += ("; " if not busy.is_empty() else "") + "never settled (%d fits, %d sorts in %d quiet frames)" \
			% [_fits() - fits, _sorts - sorts, QUIET]
	if _app_folds() != folds:
		busy += ("; " if not busy.is_empty() else "") + "the folds went from %s to %s in %d quiet frames" \
			% [",".join(folds), ",".join(_app_folds()), QUIET]
	return busy


## The app bar's folds holding now, in the table's order.
func _app_folds() -> PackedStringArray:
	var out: PackedStringArray = []
	for row: Array in Folds.TABLE:
		if row[1] == &"app" and Folds.on(row[0]):
			out.append(str(row[0]))
	return out


## Every width from [param from] to [param to] in steps of [param step], the
## widths whose frames did not hold listed with why.
func _sweep(what: String, from: int, to: int, step: int) -> void:
	var bad := PackedStringArray()
	var gave := PackedInt32Array()
	var widths: int = 0
	var began: int = Time.get_ticks_msec()
	# The fold table's measure of the row at each width, by the folds holding
	# and whether the search gave: {folds: {gives: [least, most]}}.
	var needs: Dictionary = {}
	for across: int in range(from, to + 1, step):
		root.size = Vector2i(across, 900)
		var why: String = await _after(4)
		widths += 1
		if not why.is_empty():
			bad.append("%d: %s" % [across, why])
		var gives: bool = bool(_bar.get("_finder_gives"))
		if gives:
			gave.append(across)
		var need: float = float(_bar.call("row_needs"))
		var folds: String = ",".join(_app_folds())
		var by: Dictionary = needs.get(folds, {})
		var span: Array = by.get(gives, [need, need])
		by[gives] = [minf(float(span[0]), need), maxf(float(span[1]), need)]
		needs[folds] = by
	_check("%s: %d widths %d..%d in %d s, each fitted a few times a frame and then still (%s)" % [what, widths,
		from, to, (Time.get_ticks_msec() - began) / 1000,
		"; ".join(bad.slice(0, 4)) + (" and %d more" % (bad.size() - 4) if bad.size() > 4 else "")], bad.is_empty())
	print("  (the search gave the tabs its room at %d of them%s)" % [gave.size(),
		", %d..%d" % [gave[0], gave[gave.size() - 1]] if not gave.is_empty() else ""])
	# The fold table asks of the row as if the search kept its room, as the
	# tabs do (ModelBar._given): measured less while it gave, the table folded
	# less, and the row ran wider than the window when the tabs gave it back.
	var said := PackedStringArray()
	var one: bool = true
	for folds: String in needs:
		var least: float = INF
		var most: float = -INF
		var parts := PackedStringArray()
		for gives: bool in needs[folds]:
			var span: Array = needs[folds][gives]
			least = minf(least, float(span[0]))
			most = maxf(most, float(span[1]))
			parts.append("%s %d..%d" % ["giving" if gives else "keeping", span[0], span[1]])
		# Within a unit: the words' measures are fractions (⌄ "⌄ 2" or "⌄ 3").
		one = one and most - least < 1.0
		said.append("%s: %s" % [folds if not folds.is_empty() else "no folds", ", ".join(parts)])
	_check("%s: the fold table's measure of the row the same at every width, the search giving or not (%s)"
		% [what, "; ".join(said)], one)


func _case_fit() -> void:
	if DisplayServer.get_name() == "headless":
		_check("a window to fit (headless has none across)", false)
		return
	# Frames as fast as they come: under Xvfb a frame waited on vsync took a
	# second, and the widths took an hour.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_row = _bar.brand.get_parent()
	_row.sort_children.connect(_counted)
	process_frame.connect(_tick)
	for model: String in ["car", "boat", "house"]:
		await _open("res://models/%s.ldr" % model)
	_check("Car, Boat and House in tabs (%s)" % ", ".join(_titles()), _titles().size() == 3)
	root.size = Vector2i(1400, 900)
	var why: String = await _after(30)
	_check("1400 x 900 with the three, the docs' window: fitted a few times a frame and then still%s"
		% ("" if why.is_empty() else " (%s)" % why), why.is_empty())
	await _picture("tabfit")
	var edge: int = _turning_edge()
	_check("three tabs stop standing whole beside the search at its 300 below %d across" % edge,
		edge > 1200 + 48 and edge < 1920)
	await _sweep("three tabs, round that width", maxi(edge - 48, 1200), mini(edge + 8, 1920), 4)
	for model: String in ["tabs_a", "tabs_b", "tabs_more_0"]:
		await _open(MODELS + model + ".ldr")
	_check("six tabs (%s)" % ", ".join(_titles()), _titles().size() == 6)
	await _sweep("six tabs", 1200, 1920, 120)
	await _fold_sweep("six tabs", 1400, 760, 4)
	# Renamed as typed.
	var field: LineEdit = _bar.get("_name")
	for across: int in [1400]:
		root.size = Vector2i(across, 900)
		await _after(10)
		var bad := PackedStringArray()
		for name: String in ["The harbour master's long house", "H", "House on the hill"]:
			for n: int in range(1, name.length() + 1):
				field.text = name.left(n)
				field.text_changed.emit(field.text)
				await process_frame
			why = await _after(4)
			if not why.is_empty():
				bad.append("%s: %s" % [name, why])
		_check("at %d, the shown tab renamed a letter at a time, three names: each settled (%s)"
			% [across, "; ".join(bad)], bad.is_empty())
	# Closed: the shown tab's ×, then another's.
	root.size = Vector2i(1400, 900)
	await _after(10)
	var count: int = _titles().size()
	_bar.close_tab()
	await _until(func() -> bool: return _titles().size() == count - 1)
	why = await _after(6)
	_check("the shown tab closed (%d tabs): settled%s" % [_titles().size(), "" if why.is_empty() else " (%s)" % why],
		_titles().size() == count - 1 and why.is_empty())
	_bar.tabs.tab_close_wanted.emit(0)
	await _until(func() -> bool: return _titles().size() == count - 2)
	why = await _after(6)
	_check("another closed (%d tabs): settled%s" % [_titles().size(), "" if why.is_empty() else " (%s)" % why],
		_titles().size() == count - 2 and why.is_empty())
	# Dragged: the first let go on the third's far half.
	var was: PackedStringArray = _titles()
	var tabs: Array = _bar.tabs.get("_tabs")
	(tabs[2] as Control).emit_signal("dropped_on", 0, false)
	why = await _after(6)
	_check("the first tab dragged past two (%s -> %s): settled%s" % [", ".join(was), ", ".join(_titles()),
		"" if why.is_empty() else " (%s)" % why], _titles() != was and why.is_empty())
	await _sweep("four tabs after", 1200, 1920, 120)
	process_frame.disconnect(_tick)


## The fold table (src/ui/studio/folds.gd) taking the app bar's next fold
## until the row fits, with the tabs wanting the search's room: the window
## from [param wide] down to [param narrow] and back up, through the widths
## [param step] either side of each width an app bar's fold of the table holds
## under, and of each width the row's own measure takes the next fold at
## (ModelBar.row_needs, read at each width on the way down with the folds
## holding there). At each width the row settled (_after: no fold changing in the
## quiet frames either), the folds as many or more than at the width before it
## on the way down and as many or fewer on the way up, and the same at a width
## whichever side it was reached from.
func _fold_sweep(what: String, wide: int, narrow: int, step: int) -> void:
	var ahead: Dictionary = {narrow: true}
	for row: Array in Folds.TABLE:
		for each: int in [int(row[2]) + step, int(row[2]) - step]:
			if row[1] == &"app" and each < wide and each > narrow:
				ahead[each] = true
	var bad := PackedStringArray()
	var held: Dictionary = {}
	var down: Array[int] = []
	var began: int = Time.get_ticks_msec()
	var before: PackedStringArray = _app_folds()
	var across: int = wide
	while across > 0:
		down.append(across)
		var now: PackedStringArray = await _fold_at(across, bad)
		for fold: String in before:
			if not now.has(fold):
				bad.append("%d down: %s unfolded narrower (%s to %s)" % [across, fold, ",".join(before), ",".join(now)])
		held[across] = now
		before = now
		# Narrower than the row needs with these folds, the table takes the next.
		var need: float = float(_bar.call("row_needs"))
		for each: int in [ceili(need) + step, floori(need) - step]:
			if each < across and each > narrow:
				ahead[each] = true
		var next: int = 0
		for each: int in ahead:
			if each < across and each > next:
				next = each
		across = next
	var up: Array[int] = down.duplicate()
	up.reverse()
	for width: int in up.slice(1):
		var now: PackedStringArray = await _fold_at(width, bad)
		for fold: String in now:
			if not before.has(fold):
				bad.append("%d up: %s folded wider (%s to %s)" % [width, fold, ",".join(before), ",".join(now)])
		if held[width] != now:
			bad.append("%d: %s on the way down, %s on the way up" % [width, ",".join(held[width]), ",".join(now)])
		before = now
	var points := PackedStringArray()
	var last: String = "-"
	for width: int in down:
		var folds: String = ",".join(held[width])
		if folds != last:
			points.append("%d %s" % [width, folds if not folds.is_empty() else "none"])
			last = folds
	_check("%s: %d widths %d down to %d and back in %d s, each settled, the folds as many or more as it narrows and the same either way (%s)%s"
		% [what, down.size() * 2 - 1, wide, narrow, (Time.get_ticks_msec() - began) / 1000, "; ".join(points),
		"" if bad.is_empty() else ": " + "; ".join(bad.slice(0, 4)) + (" and %d more" % (bad.size() - 4)
			if bad.size() > 4 else "")], bad.is_empty())
	root.size = Vector2i(1400, 900)
	await _after(6)


## The window [param across] wide, the row settled (else why, into [param bad]):
## the app bar's folds holding then.
func _fold_at(across: int, bad: PackedStringArray) -> PackedStringArray:
	root.size = Vector2i(across, 900)
	var why: String = await _after(4)
	if not why.is_empty():
		bad.append("%d: %s" % [across, why])
	# Laid out a unit a point, whichever side the window came from: its scale
	# (Main._match_screen_density) was kept while it moved by under 1%, the
	# window's units held at the width before (1307 laid out 1311 across) and
	# the folds followed where it came from (foldsfix).
	var units: float = root.get_visible_rect().size.x
	if absf(units - float(across)) > 0.5:
		bad.append("%d: laid out %.1f units across" % [across, units])
	return _app_folds()


## The window's width below which the three tabs no longer stand whole beside
## the search at its full 300, read at 1400 where they do: the tabs' room grows
## a unit with each unit of window, so it is 1400 less the room they have to
## spare. Within the History chevron's width below it, the old rule gave the
## tabs the search's room, took it back and gave it again.
func _turning_edge() -> int:
	var tabs: Control = _bar.tabs
	var gap: float = float(tabs.get_theme_constant(&"separation"))
	var whole: float = 0.0
	var each: Array = tabs.get("_tabs")
	for n: int in each.size():
		whole += float((each[n] as Control).call("natural_width")) + (gap if n > 0 else 0.0)
	# The room as if the search kept its 300 (ModelBar._given): the tabs' room
	# while it gives is the History's chevron and 100 more, and an edge read
	# from it fell 123 below the true one, the band unswept (ahmerge).
	var given: float = float(_bar.call("_given")) if _bar.has_method("_given") else 0.0
	var spare: float = float(tabs.call("room")) - given - whole
	print("  (at 1400 the three take %d of %d units, the search %s)" % [whole, float(tabs.call("room")),
		"giving" if bool(_bar.get("_finder_gives")) else "whole"])
	return 1400 - int(floorf(spare))
