## A row of tool groups (BwToolGroup), a line between each, that never runs
## out of the window: what has no room goes into a More menu at its end, a
## group at a time from the last, each under its group's name, and comes
## back as the window widens. Each tool in the menu is the tool: choosing
## it presses the button (a toggle is shown ticked and toggles), and a tool
## that cannot be used now is greyed there too.
##
## Put BwToolGroup scenes in it as children, in order. A screen reader
## hears a region named [member toolbar_name], its groups by their names.
class_name BwToolbar
extends Container

@export var toolbar_name: String = "Tools"
## The room between a group and the line beside it.
@export var gap: float = 8.0

var _more: MenuButton
var _overflowed: Array[BwToolGroup] = []
var _lines: PackedFloat32Array = []
var _menu_tools: Array[Button] = []


func _ready() -> void:
	_more = MenuButton.new()
	_more.theme_type_variation = &"IconButton"
	_more.flat = false
	_more.focus_mode = Control.FOCUS_ALL
	_more.tooltip_text = "More"
	_more.accessibility_name = "More tools"
	_more.icon = get_theme_icon(&"more", &"BwIcons")
	_more.get_popup().theme_type_variation = &"Menu"
	_more.get_popup().id_pressed.connect(_on_menu)
	_more.about_to_popup.connect(_fill_menu)
	add_child(_more, false, Node.INTERNAL_MODE_BACK)
	accessibility_name = toolbar_name


## Its groups, in order.
func groups() -> Array[BwToolGroup]:
	var out: Array[BwToolGroup] = []
	for child: Node in get_children():
		if child is BwToolGroup:
			out.append(child)
	return out


## The groups that are in the More menu now.
func overflowed() -> Array[BwToolGroup]:
	return _overflowed.duplicate()


func _get_minimum_size() -> Vector2:
	var tall: float = 0.0
	for group: BwToolGroup in groups():
		tall = maxf(tall, group.get_combined_minimum_size().y)
	if _more != null:
		tall = maxf(tall, _more.get_combined_minimum_size().y)
		return Vector2(_more.get_combined_minimum_size().x, tall)
	return Vector2(0.0, tall)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_lay_out()
	elif what == NOTIFICATION_ACCESSIBILITY_UPDATE:
		var element: RID = get_accessibility_element()
		if element.is_valid():
			DisplayServer.accessibility_update_set_role(element, DisplayServer.ROLE_REGION)
			DisplayServer.accessibility_update_set_name(element, toolbar_name)


## The groups left to right while they fit, keeping room for More once one
## does not; the rest hidden and listed in More.
func _lay_out() -> void:
	if _more == null:
		return
	var all: Array[BwToolGroup] = groups()
	var widths: Array[float] = []
	var need: float = 0.0
	for index: int in all.size():
		var wide: float = all[index].get_combined_minimum_size().x
		widths.append(wide)
		need += wide + (gap * 2.0 + 1.0 if index > 0 else 0.0)
	var more_wide: float = _more.get_combined_minimum_size().x
	var room: float = size.x
	var fits: int = all.size()
	if need > room:
		room -= more_wide + gap
		fits = 0
		var used: float = 0.0
		for index: int in all.size():
			var step: float = widths[index] + (gap * 2.0 + 1.0 if index > 0 else 0.0)
			if used + step > room:
				break
			used += step
			fits += 1
	var x: float = 0.0
	_lines = PackedFloat32Array()
	var was: Array[BwToolGroup] = _overflowed.duplicate()
	_overflowed.clear()
	for index: int in all.size():
		var group: BwToolGroup = all[index]
		if index < fits:
			if index > 0:
				_lines.append(x + gap)
				x += gap * 2.0 + 1.0
			group.visible = true
			fit_child_in_rect(group, Rect2(x, 0.0, widths[index], size.y))
			x += widths[index]
		else:
			group.visible = false
			_overflowed.append(group)
	_more.visible = not _overflowed.is_empty()
	if _more.visible:
		var tall: float = _more.get_combined_minimum_size().y
		fit_child_in_rect(_more, Rect2(size.x - more_wide, (size.y - tall) * 0.5, more_wide, tall))
	if was != _overflowed:
		queue_accessibility_update()
	queue_redraw()


## A line between each group, the separator's.
func _draw() -> void:
	var line: StyleBox = get_theme_stylebox(&"separator", &"VSeparator")
	for at: float in _lines:
		line.draw(get_canvas_item(), Rect2(at, 6.0, 1.0, size.y - 12.0))


## The overflowed tools, a group at a time under its name, as they are now.
func _fill_menu() -> void:
	var menu: PopupMenu = _more.get_popup()
	menu.clear()
	_menu_tools.clear()
	for group: BwToolGroup in _overflowed:
		menu.add_separator(group.label)
		for tool: Button in group.tools():
			var words: String = str(tool.get_meta(&"words", tool.accessibility_name))
			var id: int = _menu_tools.size()
			if tool.toggle_mode:
				menu.add_check_item(words, id)
				menu.set_item_checked(menu.get_item_index(id), tool.button_pressed)
			else:
				menu.add_item(words, id)
			if tool.icon != null:
				menu.set_item_icon(menu.get_item_index(id), tool.icon)
			menu.set_item_disabled(menu.get_item_index(id), tool.disabled)
			_menu_tools.append(tool)


func _on_menu(id: int) -> void:
	if id < 0 or id >= _menu_tools.size():
		return
	var tool: Button = _menu_tools[id]
	if not is_instance_valid(tool) or tool.disabled:
		return
	if tool.toggle_mode:
		tool.button_pressed = not tool.button_pressed
	tool.pressed.emit()
