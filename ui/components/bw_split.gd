## Two regions of a panel, one over the other, and one handle between them
## (splitpanel, 12-09; docs/APP_DESIGN_SYSTEM.md "Splits"). The owner: a
## panel whose colours below its parts could not be made taller was "bad,
## inconsistent ui/ux". Figma, Blender, Fusion 360, Studio and VS Code all
## split a panel's stacked regions with a line that drags.
##
##   var split := BwSplit.make("parts_colours", grid_region, colours_region, 96.0)
##   split.least_first = 180.0        # the parts keep their search and a row
##   split.least_second = 60.0        # the colours keep one row
##   split.fold_tall = 34.0           # folded, the colours' header alone
##   header.add_child(split.fold_button())
##
## The second region (the one under the handle) keeps its height; the first
## takes the rest, as a panel's foot holds while the panel grows. The handle:
##   - a hairline in the line role (SplitHandle), the one line between the
##     two, a little stronger under the pointer and while dragged, with the
##     cursor for sizing a row; taken hold of a few units either side of it;
##   - dragged, the second region as tall as it is pulled, each region kept
##     at its least; pulled under the second's least, it folds to its header
##     and pulled up again it opens;
##   - a double-click puts it back at its height out of the box, opened;
##   - Tab reaches it; Up and Down move it 16 (Page Up and Down 64), Home
##     and End to its tallest and its least, Return folds and opens it;
##   - a splitter to a screen reader, named "Resize <title>", with the
##     second region's height as its value.
## Its height and its fold are remembered under [member split_id] (ShellPrefs
## "splits"), from one run of the app to the next. A region that has more
## than its room scrolls it, or shows less (the parts' colours show fewer
## rows): never drawn past the handle.
class_name BwSplit
extends Container

## The second region's height changed by a person: once a drag is let go,
## at a key, a double-click or a fold.
signal moved(tall: float)
## The second region folded to its header, or opened.
signal folded(is_folded: bool)
## The second region laid out at a new height, as it happens (during a drag
## too): what it shows follows it.
signal laid(tall: float)

## How far the arrow keys move it, and Page Up and Down.
const STEP := 16.0
const PAGE := 64.0
## The room the line takes between the regions.
const LINE := 1.0
## ShellPrefs' key for every split's height and fold.
const KEPT := "splits"

## Where its height and fold are kept ("" keeps nothing).
var split_id: String = ""
## What the handle resizes, for a screen reader and its tooltip ("Colours"):
## in English, as every control is given its words. Given translated, it
## stayed in the language it was made in ("Colours einklappen").
var title: String = ""
## The second region's height out of the box, and after a double-click.
var default_tall: float = 120.0
## The least of each region; the second's while it is open.
var least_first: float = 80.0
var least_second: float = 40.0
## The second region folded: its header's height.
var fold_tall: float = 32.0

var _first: Control
var _second: Control
var _handle: Handle
var _fold: Button
## The second region's height as asked (the person's, else the default).
var _tall: float = -1.0
var _folded: bool = false
## Its height as laid out last.
var _laid: float = -1.0


## [param first] over [param second], split by a handle, the second
## [param tall] high out of the box, remembered under [param id].
static func make(id: String, first: Control, second: Control, tall: float, words: String = "") -> BwSplit:
	var split := BwSplit.new()
	split.name = "Split_" + id if not id.is_empty() else "Split"
	split.split_id = id
	split.title = words
	split.default_tall = tall
	split.set_regions(first, second)
	return split


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	_handle = Handle.new()
	_handle.split = self
	add_child(_handle, false, Node.INTERNAL_MODE_BACK)


func _ready() -> void:
	_recall()
	_name_it()


## The two regions, the first over the second (each taken from where it was).
func set_regions(first: Control, second: Control) -> void:
	for region: Control in [first, second]:
		if region.get_parent() != null and region.get_parent() != self:
			region.get_parent().remove_child(region)
		if region.get_parent() == null:
			add_child(region)
		# Never drawn past the line: what has more than its room is cut there
		# (a region scrolls, or shows less, before it comes to that).
		region.clip_contents = true
	_first = first
	_second = second
	move_child(first, 0)
	move_child(second, 1)
	queue_sort()


func first() -> Control:
	return _first


func second() -> Control:
	return _second


## The handle (for a check, and the keys).
func handle() -> Control:
	return _handle


## The second region's height as laid out now (its header's when folded).
func second_tall() -> float:
	return _laid if _laid >= 0.0 else (fold_tall if _folded else asked_tall())


## The height asked of the second region when open: the person's, else the
## default.
func asked_tall() -> float:
	return _tall if _tall >= 0.0 else default_tall


## The tallest the second region can be here: all but the first's least.
func most_second() -> float:
	return maxf(size.y - LINE - least_first, least_second)


func is_folded() -> bool:
	return _folded


## The second region [param tall] high (opened), inside its least and its
## most; [param by_person] keeps it and says so.
func set_second_tall(tall: float, by_person: bool = true) -> void:
	_tall = clampf(tall, least_second, maxf(most_second(), least_second))
	var was_folded: bool = _folded
	_folded = false
	_settle(by_person, was_folded)


## Folded to its header, or opened at the height it had.
func fold(fold_it: bool, by_person: bool = true) -> void:
	if fold_it == _folded:
		return
	_folded = fold_it
	_settle(by_person, true)


## Back as it was out of the box: the default height, opened.
func reset(by_person: bool = true) -> void:
	_tall = -1.0
	var was_folded: bool = _folded
	_folded = false
	_settle(by_person, was_folded)


## The second region as tall as the panel lets it be (All colours).
func grow_full(by_person: bool = true) -> void:
	set_second_tall(most_second(), by_person)


func _settle(by_person: bool, fold_changed: bool) -> void:
	queue_sort()
	_show_fold()
	_handle.queue_accessibility_update()
	if by_person:
		_keep()
		moved.emit(asked_tall() if not _folded else fold_tall)
	if fold_changed:
		folded.emit(_folded)


## The chevron that folds the second region to its header and opens it, for
## the host to put in that header (at its right, as a section's).
func fold_button() -> Button:
	if _fold != null:
		return _fold
	_fold = Button.new()
	_fold.name = "Fold_" + split_id
	_fold.theme_type_variation = &"IconButton"
	_fold.flat = true
	_fold.focus_mode = Control.FOCUS_ALL
	_fold.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_fold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fold.pressed.connect(func() -> void: fold(not _folded))
	_show_fold()
	return _fold


func _show_fold() -> void:
	if _fold == null:
		return
	_fold.icon = get_theme_icon(&"chevron_right" if _folded else &"chevron_down", &"BwIcons") \
		if is_inside_tree() else null
	# One verb for folding, the panels' chevrons' (FoldRail): "Hide Colours",
	# "Show Colours"; it was Collapse here and Hide beside it (uxaudit6 #9).
	# A tooltip keeps the English it is given and is drawn in the language,
	# the title's place too ("Farben ausblenden"); given tr()'s German, it had
	# no entry and stayed German after the language changed (reds5). A screen
	# reader is told the words as they are, so its name is said in the
	# language here.
	var fold_words: String = "Show %s" if _folded else "Hide %s"
	_fold.tooltip_text = fold_words % title
	_fold.accessibility_name = tr(fold_words) % tr(title)


func _name_it() -> void:
	_handle.tooltip_text = "Drag to resize, double-click for the usual size"
	_handle.accessibility_name = tr("Resize %s") % tr(title)
	_show_fold()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_lay()
	elif what == NOTIFICATION_THEME_CHANGED:
		_show_fold()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_name_it()


## The regions laid out: the second at its height inside both leasts, the
## line over it, the first in the rest. A function of the panel's height and
## what was asked only, never of what a region shows, so a region that
## changes what it shows by its height cannot move it again.
func _lay() -> void:
	if _first == null or _second == null:
		return
	# One region put away by its host (the inspector's selection with nothing
	# selected): the other has the whole, and there is nothing to drag.
	var alone: Control = _second if not _first.visible else (_first if not _second.visible else null)
	_handle.visible = alone == null
	if _fold != null:
		_fold.visible = alone == null
	if alone != null:
		fit_child_in_rect(alone, Rect2(Vector2.ZERO, size))
		return
	var tall: float = size.y
	var second_h: float = fold_tall if _folded \
		else clampf(asked_tall(), minf(least_second, most_second()), most_second())
	second_h = clampf(second_h, 0.0, maxf(tall - LINE, 0.0))
	var first_h: float = maxf(tall - LINE - second_h, 0.0)
	fit_child_in_rect(_first, Rect2(0.0, 0.0, size.x, first_h))
	fit_child_in_rect(_second, Rect2(0.0, first_h + LINE, size.x, second_h))
	fit_child_in_rect(_handle, Rect2(0.0, first_h, size.x, LINE))
	if not is_equal_approx(second_h, _laid):
		_laid = second_h
		_handle.queue_accessibility_update()
		laid.emit(second_h)


## Its least: each region's least across, and their leasts down, so a panel
## never squeezes them past those.
func _get_minimum_size() -> Vector2:
	var wide: float = 0.0
	for region: Control in [_first, _second]:
		if region != null and region.visible:
			wide = maxf(wide, region.get_combined_minimum_size().x)
	return Vector2(wide, least_first + LINE + (fold_tall if _folded else minf(least_second, fold_tall)))


func _recall() -> void:
	if split_id.is_empty():
		return
	var kept: Variant = (ShellPrefs.value(KEPT) as Dictionary).get(split_id)
	if kept is Array and (kept as Array).size() >= 2:
		_tall = float(kept[0])
		_folded = bool(kept[1])
		queue_sort()


func _keep() -> void:
	if split_id.is_empty():
		return
	var all: Dictionary = (ShellPrefs.value(KEPT) as Dictionary).duplicate()
	all[split_id] = [_tall, _folded]
	ShellPrefs.put(KEPT, all)


## The line between the two regions: dragged, double-clicked, or moved by the
## keys. Its room is the line's; it is taken hold of [code]reach[/code]
## either side of it.
class Handle extends Control:

	var split: BwSplit
	var _from: float = -1.0
	var _tall_from: float = 0.0
	var _lit: bool = false

	func _init() -> void:
		name = "SplitHandle"
		theme_type_variation = &"SplitHandle"
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_VSIZE
		FocusGuard.by_keyboard(self)
		mouse_entered.connect(func() -> void:
			_lit = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			_lit = _from >= 0.0
			queue_redraw())

	## Whether it is lit: under the pointer or dragged.
	func lit() -> bool:
		return _lit or _from >= 0.0

	func _reach() -> float:
		return float(get_theme_constant(&"reach", &"SplitHandle")) if has_theme_constant(&"reach", &"SplitHandle") \
			else 4.0

	func _has_point(point: Vector2) -> bool:
		var reach: float = _reach()
		return point.x >= 0.0 and point.x <= size.x and point.y >= -reach and point.y <= size.y + reach

	func _gui_input(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		var motion := event as InputEventMouseMotion
		if press != null and press.button_index == MOUSE_BUTTON_LEFT:
			if press.double_click:
				_from = -1.0
				split.reset()
			elif press.pressed:
				_from = press.global_position.y
				_tall_from = split.second_tall()
			elif _from >= 0.0:
				_from = -1.0
				_lit = get_rect().grow_individual(0, _reach(), 0, _reach()).has_point(press.position)
				split._settle(true, false)
			queue_redraw()
			accept_event()
		elif motion != null and _from >= 0.0:
			_drag(_tall_from - (motion.global_position.y - _from))
			accept_event()
		elif event is InputEventKey and event.is_pressed():
			var key: Key = (event as InputEventKey).keycode
			var now: float = split.second_tall()
			match key:
				KEY_UP:
					split.set_second_tall(now + BwSplit.STEP)
				KEY_DOWN:
					_key_down(now - BwSplit.STEP)
				KEY_PAGEUP:
					split.set_second_tall(now + BwSplit.PAGE)
				KEY_PAGEDOWN:
					_key_down(now - BwSplit.PAGE)
				KEY_HOME:
					split.grow_full()
				KEY_END:
					split.set_second_tall(split.least_second)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					split.fold(not split.is_folded())
				_:
					return
			accept_event()

	## A drag to [param tall]: under the second's least by more than half the
	## way to its header it folds; above it, opened at the height pulled to.
	func _drag(tall: float) -> void:
		var fold_under: float = split.fold_tall + (split.least_second - split.fold_tall) * 0.5
		if tall < fold_under:
			if not split.is_folded():
				split.fold(true, false)
			return
		split.set_second_tall(tall, false)

	## Down by the keys: at its least, a step more folds it.
	func _key_down(tall: float) -> void:
		if split.is_folded():
			return
		if split.second_tall() <= split.least_second + 0.5:
			split.fold(true)
		else:
			split.set_second_tall(tall)

	## Its grip, a short bar in the middle of the line (the theme's grip_wide
	## by grip_tall), where the eye finds something to take hold of.
	func grip_rect() -> Rect2:
		var grip := Vector2(float(get_theme_constant(&"grip_wide", &"SplitHandle")),
			float(get_theme_constant(&"grip_tall", &"SplitHandle")))
		return Rect2(roundf((size.x - grip.x) * 0.5), roundf(size.y * 0.5 - grip.y * 0.5), grip.x, grip.y)

	func _draw() -> void:
		var tint: Color = get_theme_color(&"line_hover" if lit() else &"line", &"SplitHandle")
		var wide: float = 2.0 if lit() else 1.0
		draw_rect(Rect2(0.0, (size.y - wide) * 0.5, size.x, wide), tint)
		if has_focus() and FocusGuard.keys_with_a_control(get_viewport()):
			draw_rect(Rect2(0.0, size.y * 0.5 - 1.0, size.x, 2.0), get_theme_color(&"focus", &"SplitHandle"))
		var grip: StyleBox = get_theme_stylebox(&"grip_hover" if lit() else &"grip", &"SplitHandle")
		if grip != null:
			grip.draw(get_canvas_item(), grip_rect())

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
			queue_redraw()
		elif what == NOTIFICATION_ACCESSIBILITY_UPDATE and split != null:
			var element: RID = get_accessibility_element()
			if not element.is_valid():
				return
			DisplayServer.accessibility_update_set_role(element, DisplayServer.ROLE_SPLITTER)
			DisplayServer.accessibility_update_set_num_value(element, split.second_tall())
			DisplayServer.accessibility_update_set_num_range(element, split.fold_tall, split.most_second())
			DisplayServer.accessibility_update_set_num_step(element, BwSplit.STEP)
