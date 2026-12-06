## A panel that tells a screen reader what it is: a dialog, a region, a
## tooltip, a notice. The engine says a PanelContainer is a plain container
## and nothing more, so a dialog drawn as one was heard as a box of
## buttons, its title nowhere. This sets the role (and, for a dialog that
## holds the window, that it is modal; for a notice, that it is read out as
## it changes) after the engine has made its own update of the element.
##
## The name is the control's own accessibility_name: the dialog's title,
## the dock's, the tool group's label.
class_name BwSurface
extends PanelContainer

@export var role: DisplayServer.AccessibilityRole = DisplayServer.ROLE_REGION:
	set(value):
		role = value
		queue_accessibility_update()
@export var modal: bool = false:
	set(value):
		modal = value
		queue_accessibility_update()


func _notification(what: int) -> void:
	if what != NOTIFICATION_ACCESSIBILITY_UPDATE:
		return
	var element: RID = get_accessibility_element()
	if not element.is_valid():
		return
	DisplayServer.accessibility_update_set_role(element, role)
	if modal:
		DisplayServer.accessibility_update_set_flag(element, DisplayServer.FLAG_MODAL, true)
