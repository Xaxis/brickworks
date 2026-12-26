## While a sub-assembly is being edited: where you are, as a path, "Orrery ›
## Gear trains", each level above a way back to it, then Done (uxaudit6 item
## 5: inside a sub-model only the status line's 12 px "Editing Gear trains —
## Esc when done" said so, and Esc was the only way out). Never over the
## model: it sat over the model's top middle once, where a click on a part
## landed on it. On a phone and in Simple it is a line of the notices' strip
## (Main._notices), in the theme's Notice role; under the studio's frame
## that strip is the bell's, so Main puts it at the head of the model's
## column as a bar of its own, in the strip's FrameNotices role ([method
## as_bar]).
class_name AssemblyBanner
extends PanelContainer

var assemblies: Assemblies
## The model's name, the path's first step (ModelBar.model_name).
var model_name: Callable = func() -> String: return tr("Model")

## A level as wide as its words, up to this: a long model's name ends in
## "…" rather than pushing Done off a phone. Clipped with no width of their
## own, the levels were drawn nothing wide.
const STEP_MOST := 240.0

var _path: HBoxContainer
var _path_view: ScrollContainer
var _copies: Label
var _done: Button
## "…" at the path's start where the levels nearest the model have no room:
## a way back to the level above the first one shown ([method _fit_path]).
var _more: Button
## Each level's path, the model's "" first, as the path shows them.
var _levels: PackedStringArray = []
var _more_to: String = ""
## Whether the copies' words have something to say (copies follow the level
## being edited); shown only where they fit whole ([method _fit_path]).
var _copies_wanted: bool = false
## Room the copies' words are given over their own width, in units.
const COPIES_SLACK := 4.0


func _ready() -> void:
	# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
	set_meta(&"notice_title", "Sub-assembly")
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A line of the strip in the theme's Notice role, light or dark as the
	# app is, its Done the system's (themefaces): it drew a blue face of its
	# own, dark in light, and Done was the engine's grey.
	theme = BwTheme.theme()
	if theme_type_variation.is_empty():
		theme_type_variation = &"Notice"
	size_flags_horizontal = Control.SIZE_FILL
	# The row in a room that asks for no width: the bar is never wider than
	# the column it heads. In a 390 window with the parts panel open the
	# model's column is 90 across, and the bar's Done and its margins asked
	# 98, so the column, the app bar and the status bar stood past the
	# window's edge (room_steady, reds12). That narrow, the row's end is cut
	# rather than the window's.
	var room := ScrollContainer.new()
	room.name = "AssemblyRoom"
	room.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	room.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	room.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(room)
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_child(row)
	# The path takes the room Done leaves and gives way at its right, the
	# level being edited scrolled into sight: Done is never pushed off, at
	# 150% on a phone either (wingreview3 F5: 264 units in a window of 232).
	_path_view = ScrollContainer.new()
	_path_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_path_view.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_path_view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_path_view.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(_path_view)
	_path = HBoxContainer.new()
	_path.name = "AssemblyPath"
	_path.theme_type_variation = &"ButtonRow"
	# The row's height, its levels' words centred in it beside the copies'
	# line and Done, each way-back button at its own height in the middle. A
	# scroller lays a child that does not expand at its top: with the
	# levels' buttons gone behind "…", "Wing" alone stood high (reds7).
	_path.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_path_view.add_child(_path)
	# Its room is the row's less Done and the copies' words, whatever the
	# path holds (a scroller takes no width from what it scrolls), so fitting
	# the path to it never changes it.
	_path_view.resized.connect(_fit_path)
	_copies = Label.new()
	_copies.theme_type_variation = &"StatusText"
	_copies.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_copies.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_copies.mouse_filter = Control.MOUSE_FILTER_PASS
	# Its words ask the row for no width (clipped): they take what the path
	# leaves, shown whole or not at all, the tooltip saying them either way
	# (_fit_path). Asked for in full they held the model's column 485 wide in
	# a 390 window with the parts panel open beside it, the app bar and the
	# status bar past the window's edge (room_steady, reds12).
	_copies.clip_text = true
	_copies.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_copies.size_flags_stretch_ratio = 0.0
	row.add_child(_copies)
	_done = Look.strip_button("Done", false)
	_done.name = "AssemblyDone"
	_done.tooltip_text = "Stop editing inside it   Esc"
	_done.focus_mode = Control.FOCUS_ACCESSIBILITY
	_done.pressed.connect(func() -> void: assemblies.leave())
	row.add_child(_done)
	assemblies.entered_changed.connect(_show)
	assemblies.changed.connect(func() -> void: _show(assemblies.entered))
	_show(assemblies.entered)


## A bar of the studio's frame at the head of the model's column, in the
## notices strip's own role (FrameNotices), not a card in it.
func as_bar() -> void:
	theme_type_variation = &"FrameNotices"


## The path to [param path] from the model: a quiet button for each level
## above it, which goes back to it, "›" between, the level being edited
## last in words; how many copies follow its changes; Done.
func _show(path: String) -> void:
	visible = not path.is_empty()
	if not visible or _path == null:
		return
	for child: Node in _path.get_children():
		_path.remove_child(child)
		child.queue_free()
	_more = Button.new()
	_more.name = "AssemblyMore"
	_more.theme_type_variation = &"QuietButton"
	_more.text = "…"
	_more.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_more.focus_mode = Control.FOCUS_ACCESSIBILITY
	_more.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_more.visible = false
	_more.pressed.connect(func() -> void: assemblies.leave_to(_more_to))
	_path.add_child(_more)
	_levels = [""]
	var top: String = str(model_name.call()).strip_edges()
	_step(top if not top.is_empty() else tr("Model"), "", false)
	var at: String = ""
	for segment: String in Assemblies.segments(path):
		at = Assemblies.join(at, segment)
		_levels.append(at)
		_divider()
		# Each step by the Model tab's name for it, the path saying where.
		_step(assemblies.said(at, true), at, at == path)
	var copies: int = assemblies.copies_of(path).size()
	# Whole lines, each with an entry in every language (langsweep).
	_copies.text = "" if copies == 0 else ("its copy follows" if copies == 1 else "%d copies follow" % copies)
	# Shown once the path is fitted and they fit whole beside it (_fit_path):
	# shown here first, with no room of their own yet, they were a word cut to
	# one unit (wide150).
	_copies.visible = false
	_copies_wanted = copies > 0
	tooltip_text = ("What you put down goes into it, and a click takes one part of it. "
		+ "Every other copy is changed with it, mirrored where it is mirrored. "
		+ "Esc or Done when finished.")
	_fit_path.call_deferred()


## The path inside its room, every level shown whole: where the levels do
## not all fit, those nearest the model give way to "…" at its start, a way
## back to the level above the first one shown (as a file path or a
## breadcrumb is cut), and with no room for that, the level being edited
## stands alone. Scrolled to its end instead, the room's edge fell
## inside a level: at 150% on a phone only a sliver of the "›" after the
## model's name stood before "Wing", and the model's way back was out of
## sight (wide150, reds7). Decided from the levels' least widths and the
## room, which hiding a level never changes, so it settles at once.
func _fit_path() -> void:
	if _path == null or not is_instance_valid(_more) or _path_view.size.x <= 0.0:
		return
	# The room the path and the copies' words share: both ask the row for no
	# width, so it is the bar's less Done's, whatever either shows.
	var row_gap: float = float((_path_view.get_parent() as Control).get_theme_constant(&"separation"))
	var room: float = _path_view.size.x + (_copies.size.x + row_gap if _copies.visible else 0.0)
	var gap: float = float(_path.get_theme_constant(&"separation"))
	# The levels and the "›" before each, as _show laid them: [level, "›",
	# level, …], after "…".
	var drawn: Array[Control] = []
	for child: Node in _path.get_children():
		if child != _more and not child.is_queued_for_deletion():
			drawn.append(child as Control)
	var widths: Array[float] = []
	var whole: float = -gap
	for control: Control in drawn:
		widths.append(control.get_combined_minimum_size().x)
		whole += widths[-1] + gap
	# Hide the first [hidden] levels: what is left starts with the "›"
	# after the last of them, after "…". Where even "… › Wing" has no room
	# (a phone at 150%, beside "its copy follows" and Done: 2 units shown of
	# the "›"), the level being edited stands alone; Done goes back up.
	var hidden: int = 0
	var alone: bool = false
	var shown: float = whole
	var more_wide: float = _more.get_combined_minimum_size().x + gap
	while shown > room + 0.5 and not alone:
		if hidden < _levels.size() - 1:
			hidden += 1
			shown = more_wide - gap
			for n: int in range(2 * hidden - 1, drawn.size()):
				shown += widths[n] + gap
		else:
			alone = true
	for n: int in drawn.size():
		if alone:
			drawn[n].visible = n == drawn.size() - 1
		else:
			drawn[n].visible = n >= 2 * hidden - 1 if hidden > 0 else true
	_more.visible = hidden > 0 and not alone
	if hidden > 0:
		_more_to = _levels[hidden - 1]
		var above: String = assemblies.said(_more_to, true) if not _more_to.is_empty() \
			else str(model_name.call()).strip_edges()
		_more.tooltip_text = tr("Back to %s") % (above if not above.is_empty() else tr("Model"))
	# The copies' words in what the path leaves, whole or not at all: the
	# path's room and theirs set by the row's stretch, which asks for no
	# width, so the bar is never wider than the model's column (reds12).
	var path_wide: float = -gap
	for n: int in drawn.size():
		if drawn[n].visible:
			path_wide += widths[n] + gap
	if _more.visible:
		path_wide += more_wide
	var font: Font = _copies.get_theme_font(&"font")
	var words: float = ceilf(font.get_string_size(tr(_copies.text), HORIZONTAL_ALIGNMENT_LEFT, -1,
		_copies.get_theme_font_size(&"font_size")).x) if font != null else 0.0
	# A few units over their own width, so the row's rounding never trims the
	# last letter to an ellipsis.
	words += COPIES_SLACK
	var fits: bool = _copies_wanted and room - maxf(path_wide, 0.0) - row_gap >= words
	_copies.visible = fits
	var for_words: float = roundf(words) if fits else 0.0
	_copies.size_flags_stretch_ratio = for_words
	_path_view.size_flags_stretch_ratio = maxf(roundf(room - row_gap - for_words), 1.0) if fits else 1.0
	_to_end.call_deferred()


## The level being edited in sight where the path is wider than its room.
func _to_end() -> void:
	if _path_view != null and is_instance_valid(_path_view):
		_path_view.scroll_horizontal = int(_path.size.x)


## One level of the path: the one being edited in words, any other a button
## back to it ([param to]: "" the model itself).
func _step(words: String, to: String, here: bool) -> void:
	if here:
		var label := Label.new()
		label.name = "AssemblyHere"
		label.theme_type_variation = &"PanelTitle"
		label.text = words
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		label.tooltip_text = tr("Editing %s") % words
		_path.add_child(label)
		_cap(label, words)
		return
	var back := Button.new()
	back.name = "AssemblyBack" if to.is_empty() else "AssemblyUp"
	back.theme_type_variation = &"QuietButton"
	back.text = words
	back.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	back.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	back.clip_text = true
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.focus_mode = Control.FOCUS_ACCESSIBILITY
	back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back.tooltip_text = tr("Back to %s") % words
	back.pressed.connect(func() -> void: assemblies.leave_to(to))
	_path.add_child(back)
	_cap(back, words)


func _cap(step: Control, words: String) -> void:
	var font: Font = step.get_theme_font(&"font")
	if font == null:
		return
	var face: StyleBox = step.get_theme_stylebox(&"normal") if step is Button else null
	var pad: float = face.get_minimum_size().x if face != null else 0.0
	var wide: float = ceilf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1,
		step.get_theme_font_size(&"font_size")).x + pad)
	step.custom_minimum_size.x = minf(wide, STEP_MOST)


func _divider() -> void:
	var mark := Label.new()
	mark.theme_type_variation = &"StatusText"
	mark.text = "›"
	mark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path.add_child(mark)


## The path's levels in words, the model first: what a check reads.
func path_words() -> PackedStringArray:
	var out := PackedStringArray()
	if _path == null:
		return out
	for child: Node in _path.get_children():
		if child.is_queued_for_deletion() or child == _more:
			continue
		if child is Button:
			out.append((child as Button).text)
		elif child is Label and (child as Label).text != "›":
			out.append((child as Label).text)
	return out


func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	# Done, the model's step and the level just above the one being edited;
	# "…" where the levels nearest the model gave way to it (_fit_path).
	var out: Dictionary = {"assembly_done": _done}
	for child: Node in _path.get_children():
		if not child is Button or child.is_queued_for_deletion() or not (child as Button).visible:
			continue
		if child == _more:
			out["assembly_more"] = child
		else:
			out["assembly_back" if child.name == &"AssemblyBack" else "assembly_up"] = child
	return out
