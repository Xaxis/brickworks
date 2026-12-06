## A group of tools in a BwToolbar under one name ("Build", "View",
## "Colour"): the tools in a row, the name small under them. The name is
## what a screen reader hears the group as, and what heads its part of the
## More menu when the toolbar has no room for it.
##
## Tools are ToolButtons: made with [method add_tool], or Buttons put in
## %Tools in a scene. Each has its name (its accessibility_name, its
## tooltip) even where only its picture shows.
class_name BwToolGroup
extends VBoxContainer

@export var label: String = "":
	set(value):
		label = value
		if is_node_ready():
			_name_it()
## The name shown under the tools; always heard, and always heading the
## More menu.
@export var show_label: bool = true:
	set(value):
		show_label = value
		if is_node_ready():
			_label.visible = show_label

@onready var _tools: HBoxContainer = %Tools
@onready var _label: Label = %Label


func _ready() -> void:
	_name_it()
	_label.visible = show_label


## A tool: [param picture] (or [param words] where it has none), named
## [param words], its key [param key] said in its tooltip; a toggle when
## [param toggle].
func add_tool(words: String, picture: Texture2D = null, key: String = "", toggle: bool = false) -> Button:
	var tool := Button.new()
	tool.theme_type_variation = &"ToolButton"
	tool.icon = picture
	tool.text = "" if picture != null else words
	tool.accessibility_name = words
	tool.tooltip_text = words if key.is_empty() else "%s (%s)" % [words, key]
	tool.toggle_mode = toggle
	tool.focus_mode = Control.FOCUS_ALL
	tool.set_meta(&"words", words)
	_row().add_child(tool)
	return tool


## Its tools, in order.
func tools() -> Array[Button]:
	var out: Array[Button] = []
	for child: Node in _row().get_children():
		if child is Button:
			out.append(child)
	return out


## The row of tools, before the group is in the tree too: a toolbar is
## filled as it is made.
func _row() -> HBoxContainer:
	return _tools if _tools != null else get_node(^"%Tools") as HBoxContainer


func _name_it() -> void:
	_label.text = label
	queue_accessibility_update()


func _notification(what: int) -> void:
	if what != NOTIFICATION_ACCESSIBILITY_UPDATE:
		return
	var element: RID = get_accessibility_element()
	if element.is_valid():
		DisplayServer.accessibility_update_set_role(element, DisplayServer.ROLE_CONTAINER)
		DisplayServer.accessibility_update_set_name(element, label)
