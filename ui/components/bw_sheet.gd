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
	for button: Button in [_primary, _secondary, _extra]:
		button.custom_minimum_size.y = BwTokens.CONTROL_TOUCH
	_frame.minimum_size_changed.connect(_lay_out)


## Stacked under the thumb: the primary, the third answer, Cancel last.
func _place_extra() -> void:
	_buttons.move_child(_primary, 0)
	_buttons.move_child(_extra, 1)
	_buttons.move_child(_secondary, -1)


## The width of the window, always: its frame back at the window's edges
## whenever what it holds asks for less. It entered the tree holding a
## desk's content (Send feedback 492 units, Page setup 478) and grew past
## both edges to fit it; narrowed for the phone a moment later, the frame
## kept the width it had grown to (a Control never shrinks back to its
## anchors), and the title, the × and the answers stood 34 units off each
## side of a 390 window (questions_look_probe, 12-06). A panel's height as
## a dialog's.
func _lay_out() -> void:
	if _frame != null:
		_frame.offset_left = 0.0
		_frame.offset_right = 0.0
	_answers_in_a_row(room_size().y < SHORT and _answers_wide() <= body_across())
	_fit_height(room_size())


## The answers' width side by side: each as wide as its words, and the gaps.
func _answers_wide() -> float:
	if _buttons == null:
		return INF
	var wide: float = 0.0
	var shown: int = 0
	for button: Button in [_primary, _secondary, _extra]:
		if button.visible:
			wide += button.get_combined_minimum_size().x
			shown += 1
	return wide + float(_buttons.get_theme_constant("separation")) * maxf(shown - 1, 0)


## A sheet in a window shorter than this, in its points (a phone on its side
## at Interface size 150%: 260), has its answers side by side where they fit
## across it (375 x 667 at 150% is 218 points across: stacked there).
const SHORT := 500.0


## Its answers side by side ([param row]) or stacked under the thumb. Stacked
## in 260 points of height, Missing and moved parts' two answers and its title
## left its list no room, and the sheet stood past the window's top (sheetsibs).
func _answers_in_a_row(row: bool) -> void:
	var box := _buttons as BoxContainer
	if box == null or box.vertical != row:
		return
	# A BoxContainer in the scene (a VBoxContainer's orientation is fixed).
	box.vertical = not row
	box.theme_type_variation = &"ButtonRow" if row else &"ButtonStack"
	for button: Button in [_primary, _secondary, _extra]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## How wide what it holds may be, in its own units: the window's width, less
## the sheet's own margins either side. A panel it holds is fitted to it
## (TouchSizing.fit_sheet), or it stands past the window's edge.
func body_across() -> float:
	var face: StyleBox = _panel.get_theme_stylebox(&"panel") if _panel != null else null
	var sides: float = face.get_margin(SIDE_LEFT) + face.get_margin(SIDE_RIGHT) if face != null else 32.0
	return room_size().x - sides


## A sheet is a finger's, whatever the layout says; drawn by the point whole,
## as every floating surface is, with its pictures at their own size
## (BwTheme.surface_form): drawn by the point again, its × was 30 points.
func _theme() -> Theme:
	return BwTheme.surface_form(BwTheme.theme(BwTheme.dark, true))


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
