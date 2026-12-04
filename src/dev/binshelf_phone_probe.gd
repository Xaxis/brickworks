## On a phone, the Parts sheet's shelves are within a finger's reach at every
## size, a tap on one shows its list, and the first row of parts is whole
## above the sheet's foot (binphone, 2026-12-04).
##
##   godot --path . --resolution 932x932 --script src/dev/binshelf_phone_probe.gd -- --pictures=DIR
##   tools/probe.sh binshelf_phone_probe --pictures=DIR
##
## rel-m374 was held on bin_flow at 390 x 844: Techniques "cut off by its
## list at 557, 502", past the screen's right edge, and its tap showed
## nothing. dfc79318a gave the bin its short layout whenever its own room
## was under 400 points, so the half-high Parts sheet of every phone held
## upright took it, and that layout put the chips in one line beside the
## search that a finger slid sideways: a 390 phone had room there for All,
## Recent and half of Favourites. A phone on its side had had it since
## d45891e0b, with Techniques, Fits and Like this past the panel's edge.
##
## Laid out here as a browser of each size lays the studio out (railfit's
## way: the window sized inside Xvfb's larger screen, the browser's scale
## set, Interface size chosen as Settings chooses it), at 375 x 667, 390 x
## 844, 430 x 932, 844 x 390 and 667 x 375, each at 100, 130 and 150%, the
## Parts sheet opened by its button:
## - each shelf, All, Recent, Favourites, Palettes, New, Techniques, Fits
##   and Like this, whole inside the chips' window, unscrolled, and brought
##   whole into sight by a drag of the sheet's own list, as bin_flow's wheel
##   and a finger bring it. Which are out of sight as the sheet opens is said
##   ("--"): at 130% and 150% a phone on its side gives the bin 130 to 180
##   points, under a search, eight shelves and a row of parts;
## - the sheet's head on the screen, its buttons one height (d26ca9d72);
## - Techniques tapped by a finger where it sees it: it is the shelf shown,
##   and its first construction is whole in the list ("window in a wall"
##   among them);
## - All tapped back, and "2x4" searched: the first row of parts whole in
##   the list, above the sheet's foot (dfc79318a's whole parts).
## And at 375 x 667 and 390 x 844 (100%) the search tapped with the keyboard
## up (40% of the screen, as dialogs_flow has it): "2x4" typed, the first
## row of parts whole above the keyboard.
## Pictures of each in --pictures=DIR (parts_WxH_S, techniques_WxH_S,
## keyboard_WxH), else user://binshelf.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
const SHELVES: Array[String] = ["All", "Recent", "Favourites", "Palettes", "New", "Techniques",
	"Fits", "Like this"]
const SIZES: Array[Vector2i] = [Vector2i(375, 667), Vector2i(390, 844), Vector2i(430, 932),
	Vector2i(844, 390), Vector2i(667, 375)]
const SCALES: Array[float] = [1.0, 1.3, 1.5]
const WINDOW := "window in a wall"

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _phone: PhoneShell
var _pictures: String = "user://binshelf"
var _at := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("binshelf_phone_probe: needs a window")
		quit(1)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pictures="):
			_pictures = arg.trim_prefix("--pictures=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_pictures))
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:9")
	var first: Vector2i = SIZES[1]
	root.size = first
	await _frames(4)
	# As a browser of this size lays it out with a finger (railfit_probe).
	Phone._on = 1
	Phone._wide = false
	AppHeader.web_layout = true
	Input.emulate_touch_from_mouse = true
	Account.where = "user://probe_session.json"
	Account._clear()
	var main_script: GDScript = load("res://src/main.gd")
	main_script.set("scaled_as_web", true)
	root.content_scale_factor = _factor(first, 1.0)
	await process_frame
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
	_phone = _main.get("_phone") as PhoneShell
	if _phone == null or _phone.bin == null:
		_ok(false, "the phone's layout is made, with its parts bin")
		_finish()
		return
	_phone.holds_scale = true
	for link: Dictionary in root.size_changed.get_connections():
		var call: Callable = link["callable"]
		if call.get_method() == &"_match_screen_density":
			root.size_changed.disconnect(call)
	(_main.get("_store") as ModelStore).keeps = false
	(_main.get("_shell") as Shell).run("new")
	await _frames(20)
	for size: Vector2i in SIZES:
		for scale: float in SCALES:
			await _lay(size, scale)
			await _sheet(size, scale)
	for size: Vector2i in [SIZES[0], SIZES[1]]:
		await _lay(size, 1.0)
		await _keyboard(size)
	_finish()


## The window at [param size], at Interface size [param scale], laid out as
## a browser of that size lays it out.
func _lay(size: Vector2i, scale: float) -> void:
	ShellPrefs.put("interface_size", scale)
	root.size = size
	await _frames(2)
	root.content_scale_factor = _factor(size, scale)
	await _frames(40)


func _factor(size: Vector2i, scale: float) -> float:
	var main_script: GDScript = load("res://src/main.gd")
	return main_script.sized_factor(float(size.x), float(size.y), true, scale, true)


## The Parts sheet at this size: its shelves, its head, Techniques, and the
## first row of parts (the head of this file).
func _sheet(size: Vector2i, scale: float) -> void:
	var label: String = "%dx%d at %d%%" % [size.x, size.y, roundi(scale * 100.0)]
	var tag: String = "%dx%d_%d" % [size.x, size.y, roundi(scale * 100.0)]
	var bin: PartsBin = _phone.bin
	await _open_parts()
	var k: float = Phone.per_point(root)
	print("\n%s: the bin %d points tall, %s, laid out %s" % [label, roundi(bin.size.y / k),
		"on its side" if _phone.side else "upright", "short" if bin.short else "whole"])
	await _picture("parts_" + tag)
	var out: Array[String] = _shelves_out(bin)
	# Each in sight, or folded behind a More chip that is (binsearch151).
	var unseen: Array[String] = []
	for line: String in out:
		if not line.ends_with(" folded behind More"):
			unseen.append(line)
	_ok(unseen.is_empty(), "%s: as the sheet opens every shelf in sight or folded behind More in sight (%s)"
		% [label, ", ".join(out) if not out.is_empty() else "all eight in sight"])
	_head(label)
	# Those folded unfolded by More, as a finger taps it, for the rest.
	await _unfold(bin)
	var cut: Array[String] = await _shelves_cut(bin)
	_ok(cut.is_empty(), "%s: every shelf whole in the chips' window, unscrolled, and brought whole into sight by a drag of the sheet's list (%s)"
		% [label, ", ".join(cut) if not cut.is_empty() else "all eight"])
	# Techniques, tapped as a finger taps it, where a finger sees it.
	var chip: Button = _chip(bin, "Techniques")
	if chip == null or not chip.is_visible_in_tree() or not await _bring(bin, chip):
		_ok(false, "%s: a Techniques chip shown" % label)
	else:
		await _tap(chip)
		await _frames(30)
		var first: Control = _first_row(bin)
		var listed: bool = false
		for row: Node in (bin.get("_grid") as Node).get_children():
			if row.has_meta("technique") and str(row.get_meta("technique")).to_lower() == WINDOW:
				listed = true
		_ok(str(bin.get("_category")) == "Techniques" and listed and first != null and first.has_meta("technique")
			and _whole_in_list(bin, first),
			"%s: Techniques tapped lists its constructions, \"%s\" among them, the first whole in the list (%s)"
			% [label, WINDOW, _r(first.get_global_rect()) if first != null else "none"])
		await _picture("techniques_" + tag)
	# All again, and a search: the first row of parts whole above the foot.
	# A shelf chosen folds the rest again: where All went with them (no row
	# of chips over a row of parts, More in the head), More unfolds it.
	await _unfold(bin)
	chip = _chip(bin, "All")
	if chip != null and chip.is_visible_in_tree() and await _bring(bin, chip):
		await _tap(chip)
		await _frames(20)
	await _search(bin, "2x4")
	var tile: Control = _first_row(bin)
	_ok(str(bin.get("_category")) == "All" and tile != null and not tile.has_meta("technique")
		and _whole_in_list(bin, tile),
		"%s: All tapped back and \"2x4\" searched, the first row of parts whole above the sheet's foot (%s in %s)"
		% [label, _r(tile.get_global_rect()) if tile != null else "none",
			_r((bin.get("_scroll") as Control).get_global_rect())])
	await _search(bin, "")
	await _close_parts()


## At [param size], 100%, the search tapped and the keyboard up: what it
## finds whole above the keyboard.
func _keyboard(size: Vector2i) -> void:
	var label: String = "%dx%d, the keyboard up" % [size.x, size.y]
	var bin: PartsBin = _phone.bin
	var touch: TouchSizing = _main.get("_touch")
	await _open_parts()
	var search: LineEdit = bin.get("_search")
	await _tap(search)
	await _frames(8)
	var screen: Vector2 = root.get_visible_rect().size
	var keys: float = roundf(screen.y / Phone.per_point(root) * 0.4)
	var top: float = screen.y - keys * Phone.per_point(root)
	touch.keyboard_is(keys)
	await _frames(12)
	await _search(bin, "2x4")
	var tile: Control = _first_row(bin)
	var at: Rect2 = tile.get_global_rect() if tile != null else Rect2()
	_ok(search.has_focus() and tile != null and _whole_in_list(bin, tile) and at.end.y <= top + 1.0,
		"%s: the search typed in, \"2x4\" found, the first row of parts whole above the keyboard (%s, the keyboard's top at %d)"
		% [label, _r(at), roundi(top)])
	var out: Array[String] = _shelves_out(bin)
	print("  --    %s: shelves out of sight: %s" % [label, ", ".join(out) if not out.is_empty() else "none"])
	await _picture("keyboard_%dx%d" % [size.x, size.y])
	await _search(bin, "")
	search.release_focus()
	await process_frame
	touch.keyboard_is(0.0)
	await _frames(8)
	await _close_parts()


## The shelves not wholly in sight: off the window, outside the chips'
## window or scrolled in it, or outside the sheet's list, each with why.
func _shelves_out(bin: PartsBin) -> Array[String]:
	var out: Array[String] = []
	var screen: Rect2 = root.get_visible_rect().grow(0.5)
	var window: ScrollContainer = bin.get("_category_scroll")
	var list: Control = bin.get("_scroll")
	var rows: Rect2 = window.get_global_rect().grow(0.5)
	var page: Rect2 = list.get_global_rect().grow(0.5)
	var more := bin.get("_more_chip") as Control
	for shelf: String in SHELVES:
		var chip: Button = _chip(bin, shelf)
		if chip == null:
			out.append("%s none" % shelf)
			continue
		# Folded behind More (binsearch151): said so where More is in sight.
		if not chip.visible and bool(chip.get_meta("folded", false)):
			var more_at: Rect2 = more.get_global_rect() if more != null else Rect2()
			out.append("%s folded behind More" % shelf if more != null and more.is_visible_in_tree()
				and screen.encloses(more_at) and (not list.is_ancestor_of(more) or page.encloses(more_at))
				else "%s folded, More out of sight" % shelf)
			continue
		# A catalogue that says no part's year has no New.
		if not chip.visible:
			continue
		var at: Rect2 = chip.get_global_rect()
		var why: Array[String] = []
		if not chip.is_visible_in_tree():
			why.append("hidden")
		if not screen.encloses(at):
			why.append("off the window")
		if not rows.encloses(at):
			why.append("outside the chips' window")
		if window.scroll_horizontal != 0 or window.scroll_vertical != 0:
			why.append("the chips scrolled")
		# The chips over the list, kept in place, are in sight in the bin.
		if list.is_ancestor_of(chip) and not page.encloses(at):
			why.append("outside the list")
		elif not list.is_ancestor_of(chip) and not bin.get_global_rect().grow(0.5).encloses(at):
			why.append("outside the bin")
		if not why.is_empty():
			out.append("%s at %s %s" % [shelf, _r(at), " and ".join(why)])
	return out


## The shelves a finger cannot see whole: cut by the chips' window or with it
## scrolled, or not brought whole into sight by a drag of the sheet's list,
## each with why.
func _shelves_cut(bin: PartsBin) -> Array[String]:
	var out: Array[String] = []
	var window: ScrollContainer = bin.get("_category_scroll")
	var list: Control = bin.get("_scroll")
	for shelf: String in SHELVES:
		var chip: Button = _chip(bin, shelf)
		if chip == null:
			out.append("%s none" % shelf)
			continue
		# A catalogue that says no part's year has no New.
		if not chip.visible:
			continue
		var why: Array[String] = []
		if not window.get_global_rect().grow(0.5).encloses(chip.get_global_rect()):
			why.append("cut by the chips' window")
		if window.scroll_horizontal != 0 or window.scroll_vertical != 0:
			why.append("the chips scrolled")
		if not await _bring(bin, chip):
			why.append("not brought whole into sight (%s, the list %s)" % [_r(chip.get_global_rect()),
				_r(list.get_global_rect())])
		if not why.is_empty():
			out.append("%s %s" % [shelf, " and ".join(why)])
	return out


## Where shelves are folded behind More (binsearch151), More brought into
## sight and tapped as a finger taps it: every shelf and category unfolded
## in the list.
func _unfold(bin: PartsBin) -> void:
	var more := bin.get("_more_chip") as Button
	var folded: bool = false
	for shelf: String in SHELVES:
		var chip: Button = _chip(bin, shelf)
		folded = folded or (chip != null and bool(chip.get_meta("folded", false)))
	if not folded or more == null or not more.is_visible_in_tree() or bool(bin.get("_more_open")):
		return
	if (bin.get("_scroll") as Control).is_ancestor_of(more) and not await _bring(bin, more):
		return
	await _tap(more)
	await _frames(10)
	var still: Array[String] = []
	for shelf: String in SHELVES:
		var chip: Button = _chip(bin, shelf)
		if chip != null and bool(chip.get_meta("folded", false)):
			still.append(shelf)
	_ok(still.is_empty(), "More tapped: every shelf unfolded in the list (%s)" % (", ".join(still)
		if not still.is_empty() else "all eight"))


## [param chip] brought into sight as a finger's drag of the sheet's list
## brings it, which lets go of a new list's hold at its search
## (PartsBin._input): the list scrolled until the chip's middle is at the
## list's. Whether it is then whole in the list and on the screen.
func _bring(bin: PartsBin, chip: Control) -> bool:
	var list: ScrollContainer = bin.get("_scroll")
	if not _whole_in_list(bin, chip):
		bin.set("_at_search", false)
		list.scroll_vertical = roundi(list.scroll_vertical + chip.get_global_rect().get_center().y
			- list.get_global_rect().get_center().y)
		await _frames(6)
	return _whole_in_list(bin, chip)


## The sheet's head: on the screen, its buttons one height.
func _head(label: String) -> void:
	var sheet: Control = _phone.get("_parts")
	var head: Control = sheet.get("handle")
	var screen: Rect2 = root.get_visible_rect().grow(0.5)
	var heights: Dictionary = {}
	var said: Array[String] = []
	var off: Array[String] = []
	for child: Node in head.get_children():
		if child is BaseButton and (child as Control).is_visible_in_tree():
			var button := child as Control
			heights[roundf(button.size.y)] = true
			said.append("%s %d" % [(child as Button).text if child is Button else child.name, roundi(button.size.y)])
			if not screen.encloses(button.get_global_rect()):
				off.append(str(child.name))
	_ok(not said.is_empty() and heights.size() == 1 and off.is_empty(),
		"%s: the sheet's head on the screen, its buttons one height (%s%s)" % [label, ", ".join(said),
			"; off: " + ", ".join(off) if not off.is_empty() else ""])


func _chip(bin: PartsBin, shelf: String) -> Button:
	for child: Node in (bin.get("_category_row") as Node).get_children():
		if child is Button and str(child.get_meta("category", "")) == shelf and not child.is_queued_for_deletion():
			return child as Button
	return null


## The first of the list's constructions or part tiles (not a group's
## title), or null.
func _first_row(bin: PartsBin) -> Control:
	var grid: Node = bin.get("_grid")
	for child: Node in grid.get_children():
		if child is Control and (child as Control).visible and (child.has_meta("technique") or child.has_meta("tile")):
			return child as Control
	return null


## Whether [param control] is whole inside the sheet's list as it shows, or
## where it stands over the list (the chips, kept in place where they leave
## the list a whole row, binsearch150), whole in the bin.
func _whole_in_list(bin: PartsBin, control: Control) -> bool:
	var list: Control = bin.get("_scroll")
	var holder: Control = list if list.is_ancestor_of(control) else bin
	return control.is_visible_in_tree() and holder.get_global_rect().grow(0.5).encloses(control.get_global_rect()) \
		and root.get_visible_rect().grow(0.5).encloses(control.get_global_rect())


func _search(bin: PartsBin, words: String) -> void:
	var search: LineEdit = bin.get("_search")
	search.text = words
	search.text_changed.emit(words)
	# The search answers on a worker a few frames on; then its list is laid
	# out and held at the search.
	await _frames(120)


func _open_parts() -> void:
	if not bool(_phone.get("_parts").call("is_open")):
		_phone.call("_chose", "parts")
	await _frames(40)


func _close_parts() -> void:
	if bool(_phone.get("_parts").call("is_open")):
		_phone.call("_chose", "parts")
	await _frames(20)


## A finger's tap on the middle of [param control], in the window's input.
func _tap(control: Control) -> void:
	_touch_at(root.get_final_transform() * (control.get_screen_transform() * (control.size * 0.5)), true)
	await _frames(3)
	_touch_at(_at, false)
	await _frames(6)


func _touch_at(at: Vector2, pressed: bool) -> void:
	_at = at
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = at
	touch.pressed = pressed
	Input.parse_input_event(touch)


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image != null:
		image.save_png(ProjectSettings.globalize_path(_pictures).path_join(name + ".png"))


func _r(at: Rect2) -> String:
	return "%d,%d %dx%d" % [roundi(at.position.x), roundi(at.position.y), roundi(at.size.x), roundi(at.size.y)]


func _frames(n: int) -> void:
	for _i: int in n:
		await process_frame


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	print("  %s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		_failures += 1


func _finish() -> void:
	print("\nbinshelf probe: %d checks, %s" % [_checks, "every shelf in sight and its list shown at every size"
		if _failures == 0 else "%d FAILED" % _failures])
	quit(1 if _failures > 0 else 0)
