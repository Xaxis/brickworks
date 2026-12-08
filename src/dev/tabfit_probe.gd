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
## and then QUIET frames with no fit, no sort, and the search's giving as it
## was: the row settled. On pre261 the band's first width ran the message
## queue out of memory and the window aborted.
## With --pictures=DIR the bar at 1400 x 900 with Car, Boat and House:
## DIR/tabfit_1400x900.png.
extends "res://src/dev/doctabs_probe.gd"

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
	await _frames(QUIET)
	if _sorts != sorts or _fits() != fits or _bar.get("_finder_gives") != gives:
		busy += ("; " if not busy.is_empty() else "") + "never settled (%d fits, %d sorts in %d quiet frames)" \
			% [_fits() - fits, _sorts - sorts, QUIET]
	return busy


## Every width from [param from] to [param to] in steps of [param step], the
## widths whose frames did not hold listed with why.
func _sweep(what: String, from: int, to: int, step: int) -> void:
	var bad := PackedStringArray()
	var gave := PackedInt32Array()
	var widths: int = 0
	var began: int = Time.get_ticks_msec()
	for across: int in range(from, to + 1, step):
		root.size = Vector2i(across, 900)
		var why: String = await _after(4)
		widths += 1
		if not why.is_empty():
			bad.append("%d: %s" % [across, why])
		if bool(_bar.get("_finder_gives")):
			gave.append(across)
	_check("%s: %d widths %d..%d in %d s, each fitted a few times a frame and then still (%s)" % [what, widths,
		from, to, (Time.get_ticks_msec() - began) / 1000,
		"; ".join(bad.slice(0, 4)) + (" and %d more" % (bad.size() - 4) if bad.size() > 4 else "")], bad.is_empty())
	print("  (the search gave the tabs its room at %d of them%s)" % [gave.size(),
		", %d..%d" % [gave[0], gave[gave.size() - 1]] if not gave.is_empty() else ""])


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
	var spare: float = float(tabs.call("room")) - whole
	print("  (at 1400 the three take %d of %d units, the search %s)" % [whole, float(tabs.call("room")),
		"giving" if bool(_bar.get("_finder_gives")) else "whole"])
	return 1400 - int(floorf(spare))
