## A dialog on a phone: the same question, from the foot of the window, the
## width of it, its buttons stacked under the thumb with the primary first
## and the secondary under it (as a phone's own sheets, and the site's ask on
## a phone). Everything else is BwDialog's: its API, its answers, its rules.
## BwDialog.create gives one wherever the window is narrower than
## BwTokens.PHONE_WIDTH; nobody makes one by name.
##
## It slides up from below its own height, and a drag down on its handle
## puts it away (DISMISSED) once past a third of it, as a flick does; short
## of that it settles back. Everything in it is a finger's size: it takes
## the touch form of the theme, as a panel held in it (Share, Settings) is
## worked with a finger too.
class_name BwSheet
extends BwDialog

## How far down, as a share of its height, a drag puts it away.
const LET_GO := 0.33

var _drag_from: float = -1.0

@onready var _grip: Control = %Grip


func _ready() -> void:
	super._ready()
	_grip.gui_input.connect(_on_grip)
	for button: Button in [_primary, _secondary]:
		button.custom_minimum_size.y = BwTokens.CONTROL_TOUCH


## The width of the window, always; a panel's height as a dialog's.
func _lay_out() -> void:
	_fit_height(get_viewport().get_visible_rect().size)


func _theme() -> Theme:
	return BwTheme.theme(BwTheme.dark, true)


func _grip_height() -> float:
	return _grip.get_combined_minimum_size().y if _grip != null else 12.0


func _rise() -> float:
	var tall: float = _panel.get_combined_minimum_size().y
	return maxf(tall, 160.0) + 24.0


func _on_grip(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	var drag := event as InputEventMouseMotion
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		if press.pressed:
			_drag_from = press.global_position.y
			if _tween != null:
				_tween.kill()
		elif _drag_from >= 0.0:
			var down: float = maxf(press.global_position.y - _drag_from, 0.0)
			_drag_from = -1.0
			if down > _panel.size.y * LET_GO:
				close(Result.DISMISSED)
			else:
				_tween = BwTheme.tween(self)
				BwTheme.eased(_tween, _frame, ^"position:y", 0.0, BwTheme.duration("control"))
	elif drag != null and _drag_from >= 0.0:
		_frame.position.y = maxf(drag.global_position.y - _drag_from, 0.0)
