## A short menu of rows opened from a button (BwPopover), as the account
## menu's are: each row a ListRow, lit under the pointer, a line between
## groups. Its rows are made once and kept, so a check finds each by its
## name whether it is open or not, and a press of one is a press, which a
## browser's file chooser needs (TextFilePicker): the column is moved into
## the popover as it opens and home again as it shuts.
##
##   var menu := MenuRows.new()
##   add_child(menu)                         # its home while shut, hidden
##   menu.row("Parts list (.csv)", "A spreadsheet", func() -> void: ...)
##   button.pressed.connect(func() -> void: menu.open_at(button, "Buy or export"))
##
## My collection's Bring in from… and the parts list's and What do I need?'s
## Buy or export (ShopMenu) are each one of these.
class_name MenuRows
extends VBoxContainer

## The popover it is in while open; null while shut.
var _popover: BwPopover = null
var _home: Node = null


func _init() -> void:
	theme_type_variation = &"PopoverColumn"
	visible = false


## A row: [param words], [param tip], and what a press does, after the menu
## is put away. Returned, for its caller to name or hide.
func row(words: String, tip: String, pressed: Callable) -> Button:
	var made := Button.new()
	made.text = words
	made.tooltip_text = tip
	made.theme_type_variation = &"ListRow"
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	made.pressed.connect(func() -> void:
		close()
		pressed.call())
	add_child(made)
	return made


## A line between the menu's groups (FrameLine, the one line role).
func rule() -> HSeparator:
	var line := HSeparator.new()
	line.theme_type_variation = &"FrameLine"
	add_child(line)
	return line


## Open under [param anchor], or shut when it is open.
func open_at(anchor: Control, title: String) -> void:
	if is_open():
		close()
		return
	_home = get_parent()
	if _home != null:
		_home.remove_child(self)
	visible = true
	_popover = BwPopover.open_at(anchor, self, title)
	_popover.closed.connect(_back)


func is_open() -> bool:
	return is_instance_valid(_popover)


func close() -> void:
	if is_instance_valid(_popover):
		_popover.close()


## The popover shut: home before it frees what it holds as it goes.
func _back() -> void:
	_popover = null
	visible = false
	if get_parent() != null:
		get_parent().remove_child(self)
	if is_instance_valid(_home):
		_home.add_child(self)
