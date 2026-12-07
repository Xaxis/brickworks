## The open models as tabs along the top bar (studioshell, 12-06), as every
## modern editor has them: the model's name, a dot while it has changes not
## saved, and × to close it; + for a new one. One tab today; the doctabs unit
## gives it a model of tabs and sub-model tabs, and this strip draws them.
##
## The name is the model bar's own field, held in the tab (hold_name), so
## naming a model works as it always has: a click takes the whole name, Enter
## keeps it, Escape puts it back.
extends HBoxContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

signal new_wanted
signal close_wanted
## The dot pressed: the model saved, as File › Save and Ctrl+S save it.
signal save_wanted

var _tab: PanelContainer
var _row: HBoxContainer
## The unsaved dot, which is the bar's Save (the lead, 12-06): no Save button
## on the top bar; while the model has changes not saved the dot is there, a
## button that says "Save (Ctrl+S)" under the pointer and saves when pressed.
var _dot: Label
var _close: Button
var _new: Button
var _name: LineEdit


func _init() -> void:
	name = "DocTabs"
	theme = StudioLook.header_theme()
	theme_type_variation = &"ToolRow"
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS
	# The tab: the design system's panel (PanelContainer's own face) round
	# the name, its dot and ×.
	_tab = PanelContainer.new()
	_tab.name = "doc_tab"
	_tab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_tab)
	_row = HBoxContainer.new()
	_row.theme_type_variation = &"ToolRow"
	_tab.add_child(_row)
	# The dot as the words it always was, the size of a letter: as a button
	# it took the button's height, and at 150% the bar's row grew past its
	# slot and the mark stood above the window (app_a11y). A press on it, or
	# Return with the keys on it, saves.
	_dot = Label.new()
	_dot.name = "unsaved"
	_dot.theme_type_variation = &"StatusText"
	# The accent over the status words' grey: the site's yellow for a mark.
	_dot.self_modulate = Color(1.0, 0.95, 0.35)
	_dot.text = "●"
	_dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# "Save (Ctrl+S)", the key as the person's keymap has it.
	_dot.tooltip_text = tr("Save (%s)") % Keymap.said("save") if not Keymap.said("save").is_empty() \
		else tr("Save")
	_dot.accessibility_name = "Save"
	_dot.accessibility_description = "Changed since it was saved"
	_dot.focus_mode = Control.FOCUS_ACCESSIBILITY
	_dot.mouse_filter = Control.MOUSE_FILTER_STOP
	_dot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_dot.gui_input.connect(_dot_input)
	_dot.visible = false
	_close = Button.new()
	_close.name = "doc_close"
	_close.theme_type_variation = &"IconButton"
	_close.text = "×"
	_close.tooltip_text = "Close this model"
	_close.accessibility_name = "Close this model"
	FocusGuard.by_keyboard(_close)
	_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close.pressed.connect(func() -> void: close_wanted.emit())
	_new = Button.new()
	_new.name = "doc_new"
	_new.theme_type_variation = &"IconButton"
	_new.text = "+"
	_new.tooltip_text = "New model"
	_new.accessibility_name = "New model"
	FocusGuard.by_keyboard(_new)
	_new.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_new.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_new.pressed.connect(func() -> void: new_wanted.emit())
	add_child(_new)


## Another tab pressed, by its place along the strip ([method show_tabs]):
## the window shows its model (DocumentManager.show_view).
signal tab_picked(index: int)

## The other models' tabs, as [method show_tabs] laid them.
var _others: Array[Button] = []


## The strip as the window's models stand, with document tabs on
## (DocumentManager.tabs_on): one tab each, [param titles] in their order,
## the one at [param shown] the tab holding the name, its dot and ×; each other
## a press away (a plain switcher until the strip is whole, docmodel.md step 5).
func show_tabs(titles: PackedStringArray, shown: int) -> void:
	# × closes a tab once closing asks what a dirty one asks (step 5); until
	# then it is offered on the one tab alone, where it starts a new model in
	# its place, asking first, as it always has.
	_close.visible = titles.size() <= 1
	for other: Button in _others:
		other.queue_free()
	_others.clear()
	var at: int = 0
	for n: int in titles.size():
		if n == shown:
			move_child(_tab, at)
		else:
			var other := Button.new()
			other.name = "doc_tab_%d" % n
			# Quieter than the tab shown, which has the panel's face round
			# its name: words alone, dimmed, a press away.
			other.flat = true
			other.modulate = Color(1, 1, 1, 0.72)
			other.text = cut_title(titles[n])
			other.tooltip_text = titles[n]
			other.accessibility_name = titles[n]
			other.focus_mode = Control.FOCUS_NONE
			other.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			other.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			other.pressed.connect(func() -> void: tab_picked.emit(n))
			add_child(other)
			move_child(other, at)
			_others.append(other)
		at += 1
	move_child(_new, get_child_count() - 1)


## A model's title short enough for a tab of its own: at most 18 letters.
static func cut_title(title: String) -> String:
	return title if title.length() <= 18 else title.left(17).rstrip(" ,;:-") + "…"


## The tab pressed at [param n] along the strip, as a person's press does: a
## probe's way in.
func pick(n: int) -> void:
	tab_picked.emit(n)


## The model bar's name field, in the tab between the dot and ×.
##
## Its width is the bar's to give (ModelBar._fit_mark, PhoneShell._share_top),
## never its words': a field that grew to its text (expand_to_text_length)
## was as wide as the longest name, and at 390 a 25-letter name put the
## phone's Menu past the screen's edge, at 600 and 768 the studio's row
## onto a second line (phonebar, 12-06). Past its room the name is cut
## with "…" ([method show_name]), the whole of it in its tooltip and in the
## field once it is tapped to rename.
func hold_name(field: LineEdit) -> void:
	_name = field
	if field.get_parent() != null:
		field.get_parent().remove_child(field)
	field.theme = StudioLook.header_theme()
	# Words on the tab until it is clicked to rename, then a field.
	field.flat = true
	field.custom_minimum_size = Vector2(NAME_LEAST, 0)
	_row.add_child(field)
	_row.add_child(_dot)
	_row.add_child(_close)
	dress_name()


## The least a name's field is across, in units: "Untitled" a tab no
## narrower than it was when the field grew to its words.
const NAME_LEAST := 48.0


## The width the name wants, in its field's units: its words and the
## field's margins, a unit for the caret.
func name_wants() -> float:
	var font: Font = _name.get_theme_font("font")
	var words: float = font.get_string_size(_name.atr(_name.text), HORIZONTAL_ALIGNMENT_LEFT, -1,
		_name.get_theme_font_size("font_size")).x
	return ceilf(words + _name.get_theme_stylebox("normal").get_minimum_size().x + 1.0)


## The model's name drawn over its field while nobody types in it: cut at a
## word with "…" where the field is narrower than the name, as a label is,
## and in the language ("Unbenannt"). A field draws its text as it is from
## its start, cut wherever its edge falls: at 320 the bar read "Wide pr"
## (wide150), and "Untitled" in every language. Typing shows the field's
## own. Dressed again whenever the field's look changes (PhoneShell sets a
## finger's size).
func dress_name() -> void:
	var shown: Label = _name.get_node_or_null(^"shown_name") as Label
	if shown == null:
		shown = Label.new()
		shown.name = "shown_name"
		shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name.add_child(shown)
		shown.resized.connect(show_name)
		_name.text_changed.connect(show_name.unbind(1))
		_name.focus_entered.connect(show_name)
		_name.focus_exited.connect(show_name)
	# The field's colour as its theme gives it, never as the field has it at
	# the moment: show_name makes the field's own words transparent while the
	# label shows them, and a read that met that drew the title blank, once
	# after the label's resize and again as Take the tour put the example
	# car away for "My first house" (firstbuild4: the tab stood empty, its
	# dot and × alone, until the next dressing).
	_name.remove_theme_color_override("font_color")
	var drawn: Color = _name.get_theme_color("font_color")
	if _name.theme != null and _name.theme.has_color(&"font_color", &"LineEdit"):
		drawn = _name.theme.get_color(&"font_color", &"LineEdit")
	shown.add_theme_color_override("font_color", drawn)
	shown.add_theme_font_override("font", _name.get_theme_font("font"))
	shown.add_theme_font_size_override("font_size", _name.get_theme_font_size("font_size"))
	var face: StyleBox = _name.get_theme_stylebox("normal")
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Where the typed words start, and on to the field's edge: the margin at
	# its end is the caret's, and nobody types while the name is drawn.
	shown.offset_left = face.get_margin(SIDE_LEFT)
	shown.offset_right = 0.0
	show_name()


## The name as it is now, cut where it must be: ModelBar calls it as the
## name changes (model_named), which a field's text set in code does not
## tell its text_changed.
func show_name() -> void:
	var shown: Label = _name.get_node_or_null(^"shown_name") as Label
	if shown == null:
		return
	var typing: bool = _name.has_focus()
	# Against the field's room, not the label's size, which grows to its
	# words.
	var room: float = _name.size.x - shown.offset_left + shown.offset_right
	var whole: String = shown.atr(_name.text)
	var cut: bool = _wide(shown, whole) > room
	# Cut by us, at the last letter that leaves room for "…", the one
	# character, right after it: Godot's own cut at a word gave up most of
	# the room ("The H ..." in 118 points at 390, a space and three dots).
	shown.text = cut_to(shown, whole, room) if cut else _name.text
	# The whole name where the tab shows less of it; what the field is for
	# where it shows all.
	# Untranslated: the tooltip says it in the language of the moment it shows,
	# and a translated one kept the last language's words (studio_words: "Wie
	# dieses Modell heißt" in the French walk).
	_name.tooltip_text = _name.text if cut else "What this model is called"
	shown.visible = not typing
	if typing:
		_name.remove_theme_color_override("font_color")
	else:
		_name.add_theme_color_override("font_color", Color(0, 0, 0, 0))


## [param words] as wide as [param shown] draws them.
static func _wide(shown: Label, words: String) -> float:
	return shown.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1,
		shown.get_theme_font_size("font_size")).x


## The most of [param words] that fits [param room] with "…" after it, no
## space or comma left before the "…"; "…" alone where not a letter fits.
static func cut_to(shown: Label, words: String, room: float) -> String:
	var low: int = 0
	var high: int = words.length()
	while low < high:
		var mid: int = (low + high + 1) >> 1
		if _wide(shown, _ended(words.left(mid))) <= room:
			low = mid
		else:
			high = mid - 1
	return _ended(words.left(low))


static func _ended(kept: String) -> String:
	return kept.rstrip(" ,;:-–—·") + "…"


## The dot, the bar's Save, while the model has changes not saved.
func show_unsaved(unsaved: bool) -> void:
	if _dot.visible != unsaved:
		_dot.visible = unsaved


func is_unsaved_shown() -> bool:
	return _dot.visible


## A click on the dot (let go over it), a finger's tap, or Return with the keys
## on it: Save.
func _dot_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT and not press.pressed:
		_dot.accept_event()
		save_wanted.emit()
	elif event.is_action_pressed(&"ui_accept"):
		_dot.accept_event()
		save_wanted.emit()


## Its tooltip with the key as this keyboard writes it: "Save (Ctrl+S)".
func tell_save_tip(words: String) -> void:
	_dot.tooltip_text = words


## The tab's controls by the names a browser check presses them by; the dot
## as the save control while it shows (tabs and firstminute press it).
func controls_by_name() -> Dictionary:
	var out: Dictionary = {"doc_tab": _tab, "doc_close": _close, "doc_new": _new}
	for other: Button in _others:
		if not other.is_queued_for_deletion():
			out[String(other.name)] = other
	if _dot.visible:
		out["save"] = _dot
	return out
