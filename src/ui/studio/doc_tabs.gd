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

var _tab: PanelContainer
var _row: HBoxContainer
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
	_dot = Label.new()
	_dot.name = "unsaved"
	_dot.theme_type_variation = &"StatusText"
	# The accent over the status words' grey: the site's yellow for a mark.
	_dot.self_modulate = Color(1.0, 0.95, 0.35)
	_dot.text = "●"
	_dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dot.tooltip_text = "Changed since it was saved"
	_dot.mouse_filter = Control.MOUSE_FILTER_PASS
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


## The model bar's name field, in the tab between the dot and ×.
func hold_name(field: LineEdit) -> void:
	_name = field
	if field.get_parent() != null:
		field.get_parent().remove_child(field)
	field.theme = StudioLook.header_theme()
	# Words on the tab until it is clicked to rename, then a field.
	field.flat = true
	field.expand_to_text_length = true
	field.custom_minimum_size = Vector2(48, 0)
	_row.add_child(field)
	_row.add_child(_dot)
	_row.add_child(_close)


## The dot, while the model has changes not saved.
func show_unsaved(unsaved: bool) -> void:
	if _dot.visible != unsaved:
		_dot.visible = unsaved
		_dot.accessibility_name = "Not saved" if unsaved else ""


func is_unsaved_shown() -> bool:
	return _dot.visible


## The tab's controls by the names a browser check presses them by.
func controls_by_name() -> Dictionary:
	return {"doc_tab": _tab, "doc_close": _close, "doc_new": _new}
