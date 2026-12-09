## One model's tab on the app bar's strip (DocTabs, documents step 5), as
## desk.png draws it: the design system's DocTab role round its words (the
## panel's ground and the accent's line at its foot while it is the model
## shown, the line's ground under the pointer, words alone at rest), the dot
## while the model has changes not saved, and × to close it.
##
## The tab shown holds the model bar's name field in place of its words
## (DocTabs.hold_name), so naming a model works as it always has. Any other
## tab draws its title itself, cut at 18 letters (DocTabs.cut_title).
##
## A press picks it, the middle button or its × closes it, and a drag moves it
## along the strip (DocTabs.moved). No class_name: preloaded by DocTabs, so the
## class list a checkout was imported with stays its own.
extends Container

## Pressed (let go of the left button over it): the window shows its model.
signal picked
## × pressed, or the middle button let go over it.
signal close_pressed
## Another tab dragged onto this one and let go: put [param before] it or
## after it. [param from] is where the dragged one stood.
signal dropped_on(from: int, before: bool)

## What a drag of a tab carries: {DRAG: its place along the strip}.
const DRAG := "doc_tab"

## The model's whole title (its tooltip and what a screen reader says).
var title: String = ""
## Where it stands along the strip.
var at: int = 0
## The model shown: the panel's ground, the name field in it.
var shown: bool = false
## Its model has changes not saved: the dot.
var dirty: bool = false

## Its dot, its ×, and the row they stand in after the words.
var row: HBoxContainer
var dot: Label
var close: Button
## The room the words are drawn in, on a tab not shown.
var _words: Control
var _hovered: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	focus_mode = Control.FOCUS_ACCESSIBILITY
	row = HBoxContainer.new()
	row.theme_type_variation = &"ToolRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_words = Control.new()
	_words.name = "words"
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_words)
	# The dot as words the size of a letter, in the site's yellow for a mark,
	# as the shown tab's always was: the bar's Save there (DocTabs), a mark here.
	dot = Label.new()
	dot.name = "unsaved"
	dot.theme_type_variation = &"StatusText"
	dot.self_modulate = Color(1.0, 0.95, 0.35)
	dot.text = "●"
	dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = false
	row.add_child(dot)
	close = Button.new()
	close.name = "doc_close"
	# The scale's 24 inside the tab: an IconButton's 32 stood the app bar 46 (lookrules).
	close.theme_type_variation = &"TabClose"
	# A picture, never the glyph as its words: a screen reader read the
	# words after the name, "Close Car: ×" (uxaudit6 #9).
	Icons.glyph_button(close, "close", "Close this model")
	close.tooltip_text = "Close this model"
	FocusGuard.by_keyboard(close)
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void: close_pressed.emit())
	row.add_child(close)


## As the window's tabs stand ([param shown] the model shown): its title, its
## dot, the names it is pressed and heard by.
func show_as(words: String, place: int, is_shown: bool, has_changes: bool) -> void:
	title = words
	at = place
	shown = is_shown
	dirty = has_changes
	_words.visible = not shown
	if not shown:
		_words.custom_minimum_size = Vector2(_words_across(), 0)
	# The shown tab's dot is the bar's Save (DocTabs._dot): its own dot here
	# marks another tab's changes.
	dot.visible = dirty and not shown
	tooltip_text = "" if shown else title
	accessibility_name = title + (" (not saved)" if dirty else "")
	accessibility_description = "The model shown" if shown else "A model open in another tab"
	close.accessibility_name = "Close %s" % title
	close.tooltip_text = "Close this model" if shown else "Close %s" % title
	update_minimum_size()
	queue_sort()
	queue_redraw()


## Its title as the tab draws it: at most 18 letters, and fewer with "…"
## where the strip has squeezed it ([method squeeze]).
func cut() -> String:
	var whole: String = title if title.length() <= 18 else title.left(17).rstrip(" ,;:-") + "…"
	if _most >= INF or _text_width(whole) <= _most:
		return whole
	var low: int = 0
	var high: int = whole.length()
	while low < high:
		var mid: int = (low + high + 1) >> 1
		if _text_width(whole.left(mid).rstrip(" ,;:-–—·") + "…") <= _most:
			low = mid
		else:
			high = mid - 1
	return whole.left(low).rstrip(" ,;:-–—·") + "…"


## The most its words may take, units: INF for all of them (at most 18
## letters), less where the strip has more tabs than room (DocTabs._lay).
var _most: float = INF


## Its words given at most [param most] units ([method cut]); INF, all.
func squeeze(most: float) -> void:
	if is_equal_approx(most, _most):
		return
	_most = most
	if not shown:
		_words.custom_minimum_size = Vector2(_words_across(), 0)
		update_minimum_size()
		queue_redraw()


## Across its words, as [method cut] gives them.
func _words_across() -> float:
	return ceilf(_text_width(cut()))


## Across with its words whole (at most 18 letters), squeezed or not.
func natural_width() -> float:
	if shown:
		return get_combined_minimum_size().x
	var whole: String = title if title.length() <= 18 else title.left(17).rstrip(" ,;:-") + "…"
	return get_combined_minimum_size().x - _words.custom_minimum_size.x + ceilf(_text_width(whole))


## Across with its words at [param most] units.
func width_with(most: float) -> float:
	if shown:
		return get_combined_minimum_size().x
	return get_combined_minimum_size().x - _words.custom_minimum_size.x + minf(most, natural_words())


func natural_words() -> float:
	var whole: String = title if title.length() <= 18 else title.left(17).rstrip(" ,;:-") + "…"
	return ceilf(_text_width(whole))


func _face() -> StyleBox:
	return get_theme_stylebox(&"pressed" if shown else (&"hover" if _hovered else &"normal"), &"DocTab")


func _text_width(words: String) -> float:
	return get_theme_font(&"font", &"DocTab").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1,
		get_theme_font_size(&"font_size", &"DocTab")).x


func _get_minimum_size() -> Vector2:
	return row.get_combined_minimum_size() + _face().get_minimum_size()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_SORT_CHILDREN:
			var face: StyleBox = _face()
			fit_child_in_rect(row, Rect2(Vector2(face.get_margin(SIDE_LEFT), face.get_margin(SIDE_TOP)),
				size - face.get_minimum_size()))
		NOTIFICATION_DRAW:
			draw_style_box(_face(), Rect2(Vector2.ZERO, size))
			if not shown:
				_draw_words()
		NOTIFICATION_MOUSE_ENTER, NOTIFICATION_MOUSE_EXIT:
			_hovered = what == NOTIFICATION_MOUSE_ENTER
			queue_redraw()
		NOTIFICATION_THEME_CHANGED:
			if not shown and not title.is_empty():
				_words.custom_minimum_size = Vector2(_words_across(), 0)
			update_minimum_size()
		NOTIFICATION_ACCESSIBILITY_UPDATE:
			AccessibilityServer.update_set_role(get_accessibility_element(), AccessibilityServer.ROLE_TAB)


## Its words, as wide as the row keeps room for them, in the role's colour for its state.
##
## On the tab's own line box (its size within its face's margins), as the name
## field the tab shown holds is centred on the same box: never on where the row
## last laid its words' room. The row is sorted a beat after the tab is laid,
## and the tab that had just given the name field to a new one drew its words
## on the field's taller room, 3 px low, until something drew it again
## (tabfix, 12-07: "Car" under "Untitled" right after +).
func _draw_words() -> void:
	var font: Font = get_theme_font(&"font", &"DocTab")
	var tall: int = get_theme_font_size(&"font_size", &"DocTab")
	var line: Rect2 = line_box()
	# The strip's one line, where the shown tab's name stands (DocTabs
	# .words_line), else its own.
	var strip: Node = get_parent().get_parent() if get_parent() != null else null
	var on: float = float(strip.call("words_line")) if strip != null and strip.has_method(&"words_line") else NAN
	var base: float = words_baseline() if is_nan(on) else on - global_position.y
	draw_string(font, Vector2(line.position.x, base), cut(), HORIZONTAL_ALIGNMENT_LEFT,
		_words.custom_minimum_size.x, tall, get_theme_color(&"font_hover_color" if _hovered else &"font_color",
		&"DocTab"))


## Its line box: within its face's margins, from its own size.
func line_box() -> Rect2:
	var face: StyleBox = _face()
	return Rect2(Vector2(face.get_margin(SIDE_LEFT), face.get_margin(SIDE_TOP)), size - face.get_minimum_size())


## Where its words stand, in its own units: centred on its line box, the half
## of what is left over taken down to a whole unit as a Label takes it, so the
## words stand on the line the shown tab's name (a Label centred on the same
## line) stands on. Rounded, they stood a unit lower (the strip's pixels).
func words_baseline() -> float:
	var font: Font = get_theme_font(&"font", &"DocTab")
	var tall: int = get_theme_font_size(&"font_size", &"DocTab")
	var line: Rect2 = line_box()
	return roundf(line.position.y + floorf((line.size.y - font.get_height(tall)) * 0.5) + font.get_ascent(tall))


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null:
		return
	# Picked as the button goes down, as a browser's tabs are: a drag begun on
	# it then carries the tab shown.
	if press.button_index == MOUSE_BUTTON_LEFT and press.pressed:
		accept_event()
		picked.emit()
	elif press.button_index == MOUSE_BUTTON_MIDDLE and not press.pressed:
		accept_event()
		close_pressed.emit()


func _get_drag_data(_where: Vector2) -> Variant:
	set_drag_preview(preview_of(self))
	return drag_of(self)


## What a drag of [param tab] carries.
static func drag_of(tab: Control) -> Dictionary:
	return {DRAG: int(tab.get("at"))}


## Its words beside the pointer as it goes: set in a drag Godot begins, or
## given to force_drag, which a preview set before it began never reached
## (an error, and the label left in no tree).
static func preview_of(tab: Control) -> Control:
	var seen := Label.new()
	seen.text = str(tab.get("title"))
	return seen


func _can_drop_data(_where: Vector2, data: Variant) -> bool:
	return data is Dictionary and (data as Dictionary).has(DRAG)


func _drop_data(where: Vector2, data: Variant) -> void:
	dropped_on.emit(int((data as Dictionary)[DRAG]), where.x < size.x * 0.5)
