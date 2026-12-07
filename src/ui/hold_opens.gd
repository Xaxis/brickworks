## A button's second act: held down a moment, or clicked with the right
## button, it runs [param held] instead of its press. A browser's Back and
## Forward open their history so, and Word's Undo its list: the app bar's
## Undo and Redo, the phone's, and Simple's big Undo open the History
## (HistoryTimeline) this way, and a press as quick as ever is still one Undo.
##
## The press a hold turns into is taken back before the button is let go
## (BaseButton forgets a press it was attempting once it is disabled), so the
## release under the finger does not also undo. A button greyed for want of
## anything to take back still opens it on a right click.
class_name HoldOpens
extends RefCounted

## How long a press is held before it is a hold, seconds: under a long-press's
## half second on a phone, over a click's.
const HOLD := 0.42


## [param button] held, or right-clicked, runs [param held].
static func attach(button: BaseButton, held: Callable) -> void:
	button.set_meta(&"hold_opens", 0)
	button.button_down.connect(func() -> void:
		var token: int = int(button.get_meta(&"hold_opens", 0)) + 1
		button.set_meta(&"hold_opens", token)
		button.get_tree().create_timer(HOLD).timeout.connect(func() -> void:
			if not is_instance_valid(button) or int(button.get_meta(&"hold_opens", 0)) != token:
				return
			if not button.is_pressed() or not button.is_visible_in_tree():
				return
			_take_back_press(button)
			held.call()))
	button.button_up.connect(func() -> void:
		button.set_meta(&"hold_opens", int(button.get_meta(&"hold_opens", 0)) + 1))
	button.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
			button.accept_event()
			held.call())


## The press under way forgotten: let go, the button says nothing.
static func _take_back_press(button: BaseButton) -> void:
	var was: bool = button.disabled
	button.disabled = true
	button.disabled = was
