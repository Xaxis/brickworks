## On a phone the Parts sheet's search is whole, a fingertip tall, nothing
## drawn over it, and a tap on it types in it, as the sheet opens and after
## its list is scrolled, at every size; and the list shows a whole row of
## parts as the sheet opens (binsearch150, 2026-12-04).
##
##   godot --path . --resolution 932x932 --script src/dev/binsearch_phone_probe.gd -- --pictures=DIR
##   tools/probe.sh binsearch_phone_probe --pictures=DIR
##
## binphone's own picture of a 390 x 844 phone at 150% showed the search cut
## in half under the sheet's Done row, and at 375 x 667 and 150% it was gone
## above the chips: it stood in the list, over the shelves, and scrolled away
## with them, where every phone's parts app keeps its search in reach.
##
## Laid out as binshelf_phone_probe lays the studio out (a browser of each
## size, Interface size chosen as Settings chooses it), at 375 x 667, 390 x
## 844, 430 x 932, 844 x 390 and 667 x 375, each at 100, 130 and 150%, the
## Parts sheet opened by its button, and then its list scrolled by a wheel
## over it as far as a view's height (as bin_flow's wheel and a finger
## scroll it). Each time the search:
## - whole: not cut by the list or any other window round it, nor the screen;
## - a fingertip tall: 44 points;
## - nothing drawn over it: no button, word, picture or panel drawn after it
##   that crosses it;
## - tapped by a finger at its middle, it is typed in.
## As the sheet opens, the first row of parts whole in the list, and the
## eight shelves each whole in sight or folded behind a More chip that is
## (binsearch151). Each time, one scroller in the sheet: no window in it but
## the list shows a scroll bar (binsearch150's chips scrolled their own rows
## in a window of their own at 150%, its bar beside the list's).
## Counts at the end: searches cut, short, under something, not typed in;
## sheets opened with no whole row, with a shelf out of sight, with more
## than one scroller.
## Pictures in --pictures=DIR (open_WxH_S, scrolled_WxH_S), else
## user://binsearch.
extends SceneTree

const AppHeader := preload("res://src/ui/app_header.gd")
const SIZES: Array[Vector2i] = [Vector2i(375, 667), Vector2i(390, 844), Vector2i(430, 932),
	Vector2i(844, 390), Vector2i(667, 375)]
const SCALES: Array[float] = [1.0, 1.3, 1.5]

var _failures: int = 0
var _checks: int = 0
var _main: Node
var _phone: PhoneShell
var _pictures: String = "user://binsearch"
var _at := Vector2.ZERO
var _counts: Dictionary = {"cut": 0, "short": 0, "under": 0, "untyped": 0, "no row": 0, "shelves": 0,
	"scrollers": 0}
const SHELVES: Array[String] = ["All", "Recent", "Favourites", "Palettes", "New", "Techniques",
	"Fits", "Like this"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("binsearch_phone_probe: needs a window")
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
	await _turn_keeps_words()
	_finish()


## Words typed in the search kept as the phone turns and back: the turn lays
## the studio out again and frees the sheet the search stands in, which puts
## it back in the bin first (PhoneShell._rebuild); it then stands in the new
## sheet's head, whole, with the words in it and the parts they found.
func _turn_keeps_words() -> void:
	var bin: PartsBin = _phone.bin
	for size: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(390, 844)]:
		await _lay(size, 1.5)
		await _open_parts()
		var search: LineEdit = bin.get("_search")
		var label: String = "turned to %dx%d at 150%%" % [size.x, size.y]
		if size == Vector2i(390, 844) and search.text.is_empty():
			search.grab_focus()
			search.text = "2x4"
			search.text_changed.emit("2x4")
			await _frames(90)
			search.release_focus()
			await _frames(20)
			continue
		var head: Control = _phone.get("_parts").get("handle")
		var row: Control = _first_row(bin)
		var list: ScrollContainer = bin.get("_scroll")
		var shown: Rect2 = _shown(search)
		var whole: bool = search.is_visible_in_tree() and shown.size.x >= search.size.x - 1.0 \
			and shown.size.y >= search.size.y - 1.0
		_ok(search.text == "2x4" and head != null and head.is_ancestor_of(search) and whole,
			"%s: the search keeps \"2x4\" (\"%s\"), whole in the sheet's head" % [label, search.text])
		_ok(row != null and _whole_in(list, row), "%s: the first part it found whole in the list (%s)" % [
			label, _r(row.get_global_rect()) if row != null else "none"])
		await _picture("turned_%dx%d" % [size.x, size.y])
		await _close_parts()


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


## The Parts sheet at this size: its search as it opens and after a scroll.
func _sheet(size: Vector2i, scale: float) -> void:
	var label: String = "%dx%d at %d%%" % [size.x, size.y, roundi(scale * 100.0)]
	var tag: String = "%dx%d_%d" % [size.x, size.y, roundi(scale * 100.0)]
	var bin: PartsBin = _phone.bin
	await _open_parts()
	# A new list, as the shelf All pressed makes one: held where a new list
	# is, not where the last size's scroll left the last.
	bin.show_category("All")
	await _frames(120)
	var list: ScrollContainer = bin.get("_scroll")
	var k: float = Phone.per_point(root)
	print("\n%s: the bin %d points tall, %s; the list %s" % [label, roundi(bin.size.y / k),
		"short" if bool(bin.get("short")) else "whole", _r(list.get_global_rect())])
	await _picture("open_" + tag)
	var row: Control = _first_row(bin)
	var grid: Control = bin.get("_grid")
	var chips: Control = bin.get("_category_scroll")
	# Where a new list is held, as this bin works it out (pre261's has no
	# _list_top_row: -1).
	print("  --    %s: the list at %d of %d, held %s at %d (its top row %d), the first row %s in the page, the chips %s %s" % [
		label, list.scroll_vertical, roundi(list.get_v_scroll_bar().max_value - list.size.y),
		bool(bin.get("_at_search")), roundi(float(bin.call("_search_top"))),
		roundi(float(bin.call("_list_top_row"))) if bin.has_method("_list_top_row") else -1,
		"%d+%d" % [roundi(grid.position.y + row.position.y), roundi(row.size.y)] if row != null and grid.get_parent() != list else "none",
		"over the list" if chips.get_parent() == list.get_parent() else "in it", _r(Rect2(chips.position, chips.size))])
	await _search_ok(bin, "%s, the sheet opened" % label)
	var whole: bool = row != null and _whole_in(list, row)
	if not whole:
		_counts["no row"] += 1
	_ok(whole, "%s, the sheet opened: the first row of parts whole in the list (%s in %s)" % [label,
		_r(row.get_global_rect()) if row != null else "none", _r(list.get_global_rect())])
	_shelves_ok(bin, "%s, the sheet opened" % label)
	_one_scroller("%s, the sheet opened" % label)
	if not whole:
		var focus: Control = root.gui_get_focus_owner()
		var was_at: int = list.scroll_vertical
		bin.call("_hold_at_search")
		await _frames(2)
		print("  --    %s: focus on %s; held again by hand, %d to %d" % [label,
			str(focus.get_path()).get_slice("/", -1) if focus != null else "none", was_at, list.scroll_vertical])
	# The list scrolled as a wheel or a finger scrolls it, a view's height
	# or as far as it goes.
	var from: int = list.scroll_vertical
	var want: float = list.size.y
	for _n: int in 40:
		if list.scroll_vertical - from >= want:
			break
		var was: int = list.scroll_vertical
		await _wheel(list)
		if list.scroll_vertical == was:
			break
	print("  --    %s: the list scrolled %d to %d (a view is %d)" % [label, from, list.scroll_vertical,
		roundi(want)])
	await _frames(10)
	await _picture("scrolled_" + tag)
	await _search_ok(bin, "%s, the list scrolled %d" % [label, list.scroll_vertical - from])
	_one_scroller("%s, the list scrolled" % label)
	await _close_parts()


## The eight shelves as the sheet opens: each whole where a person sees it
## (the screen and every window round it that cuts what it holds), or
## folded behind More where More is so (binsearch151). New is not offered
## by a catalogue that says no part's year.
func _shelves_ok(bin: PartsBin, label: String) -> void:
	var more := bin.get("_more_chip") as Control
	var more_seen: bool = more != null and _seen(more)
	var seen: Array[String] = []
	var folded: Array[String] = []
	var out: Array[String] = []
	for shelf: String in SHELVES:
		var chip: Button = null
		for child: Node in (bin.get("_category_row") as Node).get_children():
			if str(child.get_meta("category", "")) == shelf and not child.is_queued_for_deletion():
				chip = child as Button
		if chip == null:
			out.append("%s none" % shelf)
		elif chip.is_visible_in_tree():
			if _seen(chip):
				seen.append(shelf)
			else:
				out.append("%s at %s, shown %s" % [shelf, _r(chip.get_global_rect()), _r(_shown(chip))])
		elif bool(chip.get_meta("folded", false)):
			if more_seen:
				folded.append(shelf)
			else:
				out.append("%s folded, More out of sight" % shelf)
		elif bool(chip.get_meta("offered", true)) or shelf != "New":
			out.append("%s hidden" % shelf)
	if not out.is_empty():
		_counts["shelves"] += 1
	_ok(out.is_empty(), "%s: the shelves in sight (%s), folded behind More in sight (%s)%s" % [label,
		", ".join(seen) if not seen.is_empty() else "none", ", ".join(folded) if not folded.is_empty()
		else "none", "" if out.is_empty() else "; out of sight: " + "; ".join(out)])


## Whole where a person sees it: on the screen and inside every window
## round it that cuts what it holds.
func _seen(control: Control) -> bool:
	if not control.is_visible_in_tree():
		return false
	var at: Rect2 = control.get_global_rect()
	var shown: Rect2 = _shown(control)
	return shown.size.x >= at.size.x - 1.0 and shown.size.y >= at.size.y - 1.0


## One scroller in the Parts sheet: no window in it shows a scroll bar but
## the list.
func _one_scroller(label: String) -> void:
	var sheet: Node = _phone.get("_parts")
	var list: Control = _phone.bin.get("_scroll")
	var barred: Array[String] = []
	var others: Array[String] = []
	for node: Node in sheet.find_children("*", "ScrollContainer", true, false):
		var scroller := node as ScrollContainer
		if not scroller.is_visible_in_tree():
			continue
		var bars: bool = scroller.get_v_scroll_bar().is_visible_in_tree() \
			or scroller.get_h_scroll_bar().is_visible_in_tree()
		if bars:
			barred.append("%s %s" % [scroller.name, _r(scroller.get_global_rect())])
			if scroller != list:
				others.append(str(scroller.name))
	if not others.is_empty():
		_counts["scrollers"] += 1
	_ok(others.is_empty(), "%s: one scroller in the sheet, the list (with a bar: %s)" % [label,
		", ".join(barred) if not barred.is_empty() else "none"])


## The search whole, a fingertip tall, nothing over it, and typed in when
## tapped at its middle.
func _search_ok(bin: PartsBin, label: String) -> void:
	var search: LineEdit = bin.get("_search")
	var k: float = Phone.per_point(root)
	var at: Rect2 = search.get_global_rect()
	var shown: Rect2 = _shown(search)
	var whole: bool = search.is_visible_in_tree() and shown.size.x >= at.size.x - 1.0 \
		and shown.size.y >= at.size.y - 1.0
	var tall: bool = at.size.y / k >= Phone.TARGET - 0.5
	var over: Array[String] = _drawn_over(search)
	var typed: bool = false
	if shown.size.x > 1.0 and shown.size.y > 1.0:
		search.release_focus()
		await process_frame
		var middle: Vector2 = shown.get_center() - at.position
		_touch_at(root.get_final_transform() * (search.get_screen_transform() * middle), true)
		await _frames(3)
		_touch_at(_at, false)
		await _frames(6)
		typed = search.has_focus()
		search.release_focus()
		await _frames(6)
	for what: Array in [["cut", whole], ["short", tall], ["under", over.is_empty()], ["untyped", typed]]:
		if not bool(what[1]):
			_counts[what[0]] += 1
	_ok(whole and tall and over.is_empty() and typed,
		"%s: the search whole (%s of %s), %d points tall, nothing over it%s, a tap on it types in it (%s)"
		% [label, _r(shown), _r(at), roundi(at.size.y / k),
			"" if over.is_empty() else " (under " + ", ".join(over) + ")", "yes" if typed else "no"])


## What of [param control] is drawn: its rect inside every window round it
## that cuts what it holds, and the screen.
func _shown(control: Control) -> Rect2:
	var at: Rect2 = control.get_global_rect().intersection(root.get_visible_rect())
	var up: Node = control.get_parent()
	while up != null:
		var holder := up as Control
		if holder != null and holder.clip_contents:
			at = at.intersection(holder.get_global_rect())
		up = up.get_parent()
	return at


## What is drawn after [param target] and crosses it: buttons, words,
## fields, pictures and panels that draw a face, not the windows round it
## nor what it holds itself.
func _drawn_over(target: Control) -> Array[String]:
	var order: Array[Control] = []
	_drawn(root, order)
	var from: int = order.find(target)
	var box: Rect2 = _shown(target)
	var out: Array[String] = []
	if from < 0 or box.get_area() <= 0.0:
		return out
	for n: int in range(from + 1, order.size()):
		var item: Control = order[n]
		if target.is_ancestor_of(item) or not _draws(item):
			continue
		var hit: Rect2 = _shown(item).intersection(box)
		if hit.size.x > 1.0 and hit.size.y > 1.0:
			out.append("%s %s at %s" % [item.get_class(), item.name, _r(hit)])
	return out


## The Controls in sight in the order they are drawn: a node, then what it
## holds; a CanvasLayer's after the window's own.
func _drawn(node: Node, out: Array[Control]) -> void:
	var layers: Array[CanvasLayer] = []
	_walk(node, out, layers)
	layers.sort_custom(func(a: CanvasLayer, b: CanvasLayer) -> bool: return a.layer < b.layer)
	for layer: CanvasLayer in layers:
		if layer.visible and layer.layer >= 0:
			for child: Node in layer.get_children():
				_walk(child, out, [])


func _walk(node: Node, out: Array[Control], layers: Array[CanvasLayer]) -> void:
	if node is CanvasLayer:
		layers.append(node as CanvasLayer)
		return
	if node is Window and node != root:
		return
	var item := node as CanvasItem
	if item != null and not item.visible:
		return
	if node is Control:
		out.append(node as Control)
	for child: Node in node.get_children():
		_walk(child, out, layers)


func _draws(item: Control) -> bool:
	if item.modulate.a < 0.05 or item.self_modulate.a < 0.05:
		return false
	if item is BaseButton or item is Label or item is LineEdit or item is TextEdit or item is RichTextLabel \
			or item is TextureRect or item is ColorRect or item is Panel or item is ScrollBar or item is Tree \
			or item is ItemList:
		return true
	if item is PanelContainer:
		return not item.get_theme_stylebox("panel") is StyleBoxEmpty
	return false


## The first of the list's constructions or part tiles, or null.
func _first_row(bin: PartsBin) -> Control:
	var grid: Node = bin.get("_grid")
	for child: Node in grid.get_children():
		if child is Control and (child as Control).visible and (child.has_meta("technique") or child.has_meta("tile")):
			return child as Control
	return null


func _whole_in(list: Control, control: Control) -> bool:
	return control.is_visible_in_tree() and list.get_global_rect().grow(0.5).encloses(control.get_global_rect()) \
		and root.get_visible_rect().grow(0.5).encloses(control.get_global_rect())


func _open_parts() -> void:
	if not bool(_phone.get("_parts").call("is_open")):
		_phone.call("_chose", "parts")
	await _frames(40)


func _close_parts() -> void:
	if bool(_phone.get("_parts").call("is_open")):
		_phone.call("_chose", "parts")
	await _frames(20)


## One turn of a wheel down near the foot of [param list], over its parts,
## in the window's input. Over its middle, a list with the chips' window in
## it turned the chips' own rows and not the list (pre261 at 150%: "the list
## scrolled 0").
func _wheel(list: Control) -> void:
	var at: Vector2 = root.get_final_transform() * (list.get_screen_transform() \
		* Vector2(list.size.x * 0.5, list.size.y - 12.0))
	for pressed: bool in [true, false]:
		var turn := InputEventMouseButton.new()
		turn.button_index = MOUSE_BUTTON_WHEEL_DOWN
		turn.position = at
		turn.global_position = at
		turn.pressed = pressed
		turn.factor = 1.0
		Input.parse_input_event(turn)
	await _frames(3)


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
	print("\nsearches: %d cut, %d short of a fingertip, %d under something, %d not typed in; %d opened with no whole row"
		% [_counts["cut"], _counts["short"], _counts["under"], _counts["untyped"], _counts["no row"]])
	print("sheets: %d opened with a shelf out of sight, %d with more than one scroller" % [_counts["shelves"],
		_counts["scrollers"]])
	print("binsearch probe: %d checks, %s" % [_checks, "the search whole and in reach at every size"
		if _failures == 0 else "%d FAILED" % _failures])
	quit(1 if _failures > 0 else 0)
