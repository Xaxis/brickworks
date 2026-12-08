## Text fields give the keys back.
##
## The owner: "When the user names a build (renames it), the text input
## never loses focus and can't control the CAD controls." Godot keeps a
## field focused after Enter, and a click on the 3D view lands on no
## control, so nothing took the focus away: every shortcut and every view
## key went into the field until something else was clicked — and the
## app's own key handler stands aside for a focused field, as it must
## while somebody is typing.
##
## So, for every field in the app, the model's name, the part search, the
## assistant's brief, the properties' numbers, the minifigure's name and
## any added later: Enter (where a field has nothing else to do with it),
## Tab, Escape and a press anywhere outside the field end the typing.
## Escape also puts back what the field said when the typing began, or what
## Enter last kept, in a field marked for it (``revert_on_escape``), which
## the model's name is; and a search marked [constant CLEAR_ON_ESCAPE] it
## empties first, the keys kept there.
##
## And the controls Tab reaches that are not fields (the toolbar, the bin's
## tiles and colours, the view cube: [method by_keyboard]) have the keys only
## while Tab or the arrows put them there. A click on one does what it does
## and leaves the keys with the model, as before: a tile kept after a click
## walked its arrows round the grid, and Right never reached the timeline
## (the CAD task test, 2026-10-16); a button kept took the space bar.
class_name FocusGuard
extends Node

## Marks a control that Tab and the arrows reach, and a click does not keep.
const BY_KEYBOARD := &"by_keyboard"
## The group of what lies over the frame and has the keys while it shows: the
## sign-in screen, and every dialog Main insets over the model. Tab and F6 go
## into the one showing rather than the frame behind it, and Tab in one of
## its fields goes on to its next control: there is no model to give the
## keys back to there.
const OVER := &"over_the_frame"
## Marks a search field whose Escape clears what was typed and keeps the
## keys there for the next words; Escape in it empty leaves it as in any
## field (LibraryDialog's search).
const CLEAR_ON_ESCAPE := &"clear_on_escape"
## Marks a row or a grid whose Left and Right walk its controls in order,
## round from the last to the first ([method along]).
const ALONG := &"keys_along"


## [param container]'s controls walked by Left and Right in their order,
## round its end: a palette's swatches, where the engine's nearest control
## to the right of the row's first was a part's tile above it (toolcolumn).
static func along(container: Control) -> void:
	container.set_meta(ALONG, true)


## [param control] in the keyboard's order: Tab and the arrows reach it, and
## a press of Return or the space bar there is a click. A click still leaves
## the keys with the model.
static func by_keyboard(control: Control) -> void:
	control.focus_mode = Control.FOCUS_ALL
	control.set_meta(BY_KEYBOARD, true)


## The ring round a control the keys are on, drawn only when Tab or the
## arrows put them there (a control a click reached draws no focus).
static func ring(corner: int = 5) -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Look.ACCENT
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(corner)
	ring.set_expand_margin_all(1)
	return ring


## Whether the keys are with a control a person moved to with Tab or the
## arrows, or is typing in: then they are its, and not the model's.
static func keys_with_a_control(viewport: Viewport) -> bool:
	var focused: Control = viewport.gui_get_focus_owner()
	if focused == null:
		return false
	return focused is LineEdit or focused is TextEdit or focused.has_focus(true)

## What a field said when it took the focus, for Escape.
var _before: Dictionary = {}     ## instance id -> String


func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_on_focus)


## A keyboard control a click gave the keys to, to give them back to the
## model once the click is over. Let go while the button was still down,
## the click was no click: a button cancels a press when it loses the keys
## (BaseButton, NOTIFICATION_FOCUS_EXIT), and the bin's tabs did nothing
## (bin_techniques_probe).
var _clicked: Control


func _on_focus(control: Control) -> void:
	# Taken by a click (its focus hidden), a keyboard control lets go again
	# when the button comes up.
	if control.has_meta(BY_KEYBOARD) and not control.has_focus(true):
		_clicked = control
		# A menu's or a chooser's popup is a window of its own and takes the
		# button's release, so this frame never saw the click end: after the
		# Tools menu or the snap chooser the keys stayed with the button,
		# and the arrows stopped moving the selection (handbuild_probe in
		# m168's suite). It lets go when its popup does.
		var popup: PopupMenu = null
		if control is MenuButton:
			popup = (control as MenuButton).get_popup()
		elif control is OptionButton:
			popup = (control as OptionButton).get_popup()
		if popup != null and not popup.popup_hide.is_connected(_let_go.bind(control)):
			popup.popup_hide.connect(_let_go.bind(control), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return
	var field: LineEdit = control as LineEdit
	if field == null:
		return
	_before[field.get_instance_id()] = field.text
	# Enter keeps what was typed, at once.
	if not field.text_submitted.is_connected(_kept.bind(field)):
		field.text_submitted.connect(_kept.bind(field))
	# Enter ends a one-line field's typing, after the field has done what
	# Enter does there (renamed, searched, moved a part).
	if not field.text_submitted.is_connected(_submitted.bind(field)):
		field.text_submitted.connect(_submitted.bind(field), CONNECT_DEFERRED)


## What Enter kept is what an Escape after it puts back.
##
## The engine hands over every key that came since the last frame at the
## start of the next, in order, and the field lets go after Enter only at the
## end of that frame. A busy tab's frame is longer than half a second, so a
## name typed, Enter, and Escape a moment later to give the keys back came in
## one frame: the Escape found the field still typing and put back the name
## the typing began with. The name was typed and entered, and then lost (a
## release check's rename, tools/web/tabs_flow.mjs, at a load of 40 to 60).
func _kept(text: String, field: LineEdit) -> void:
	_before[field.get_instance_id()] = text


func _submitted(_text: String, field: LineEdit) -> void:
	if is_instance_valid(field) and field.has_focus() \
			and not bool(field.get_meta("keep_focus_on_enter", false)):
		field.release_focus()


func _let_go(control: Control) -> void:
	if is_instance_valid(control) and control.has_focus() and not control.has_focus(true):
		control.release_focus()


func _input(event: InputEvent) -> void:
	# The click that gave a keyboard control the keys is over once its button
	# comes up, and that release is the control's first.
	var up: InputEventMouseButton = event as InputEventMouseButton
	if up != null and not up.pressed and is_instance_valid(_clicked):
		_let_go.call_deferred(_clicked)
		_clicked = null
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null:
		_tab_in(event)
		return
	if _walk(focused, event):
		return
	# F6, the key every desktop app and browser moves between its panes
	# with: from a control the keys go back to the model, and the next F6
	# comes back to where they were.
	var key_pressed: InputEventKey = event as InputEventKey
	if key_pressed != null and key_pressed.pressed and not key_pressed.echo \
			and key_pressed.keycode == KEY_F6 \
			and (focused.has_meta(BY_KEYBOARD) or focused is LineEdit or focused is TextEdit):
		_back_to = focused
		focused.release_focus()
		get_viewport().set_input_as_handled()
		return
	if focused.has_meta(BY_KEYBOARD):
		# A press of the pointer anywhere gives the keys back to the model.
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed:
			focused.release_focus()
		return
	if not (focused is LineEdit or focused is TextEdit):
		return
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press != null and press.pressed:
		# Anywhere else: the 3D view, a panel, another button. The press
		# goes on to whatever it landed on.
		if not focused.get_global_rect().has_point(press.position):
			focused.release_focus()
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			var field: LineEdit = focused as LineEdit
			if field != null and field.has_meta(CLEAR_ON_ESCAPE) and not field.text.is_empty():
				# Said as typing is (clear() sends text_changed).
				field.clear()
				get_viewport().set_input_as_handled()
				return
			focused.release_focus()
			if field != null and bool(field.get_meta("revert_on_escape", false)):
				var was: Variant = _before.get(field.get_instance_id())
				if was != null and field.text != str(was):
					field.text = str(was)
					field.text_changed.emit(field.text)
				# The name put back is all this Escape was for.
				get_viewport().set_input_as_handled()
			# Anywhere else it goes on, to close the dialog the field is in
			# (the minifigure builder's search) as it always did.
		KEY_TAB:
			# A field of more than one line may want Tab; a one-line field
			# never does here. The keys go back to the model, which is the
			# stop after the field: the next Tab goes on from it.
			if focused is LineEdit and _over(focused) == null:
				_left = focused
				focused.release_focus()
				get_viewport().set_input_as_handled()


## Into the interface with nothing focused, as it is from launch and after a
## click on the model: at its first control (with Shift, its last), or on
## from the control the keys last left. The window's own Tab starts from a
## control at its top, and the app's top is the 3D scene, so it did nothing.
##
## F6 does it always. Tab does it while a screen reader is running
## (AccessKit active), and while a dialog shows over the frame, whose
## controls are the only place the keys can go: otherwise Tab is the app's
## own key while the model has the keys, the panels folded and brought back
## (Main._tab_columns, Focus the model). Tab on a control moves on from it,
## the window's own, and never reaches the panels (stepsbar, 12-07: a Tab
## in a dialog with nothing focused folded the panels behind it).
func _tab_in(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_left = null
		_back_to = null
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo \
			or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	if not (key.keycode == KEY_F6 or (key.keycode == KEY_TAB
			and (get_tree().is_accessibility_enabled() or _showing_over() != null))):
		return
	var back: Control = _back_to if is_instance_valid(_back_to) else null
	_back_to = null
	var showing: Control = _showing_over()
	if back != null and back.is_visible_in_tree() and back.focus_mode != Control.FOCUS_NONE \
			and _over(back) == showing:
		back.grab_focus()
		_left = null
		get_viewport().set_input_as_handled()
		return
	var from: Control = showing if showing != null else interface_top
	if is_instance_valid(_left) and _left.is_visible_in_tree() and _over(_left) == showing:
		from = _left
	_left = null
	if from == null or not from.is_visible_in_tree():
		return
	var next: Control = _next_from(from, key.shift_pressed)
	if next != null:
		next.grab_focus()
		get_viewport().set_input_as_handled()


## The frame's zones in the order Tab walks them, as they are drawn: the app
## bar, the tool bar, the left panel and the tools' column, the model's own
## controls, the right column, the timeline (Main gives them, as an answer
## asked at each press, so a zone made later is in it). The engine's own
## order is the tree's, where the timeline under the model comes before the
## right column beside it.
var zones: Callable = Callable()
## The zones whose arrows walk along them, end to end and round: the app bar
## and the tool bar (a toolbar's arrows, as every desktop app's).
var bars: Callable = Callable()


## Tab and Shift+Tab on a control of the frame on to the next of [member
## zones]' controls, or the one before, round from the last to the first;
## Left and Right along a bar ([member bars]). Not in a field (Tab gives the
## keys back to the model there, the owner's ask) nor over the frame (a
## dialog keeps its own Tab): whether it was done.
func _walk(focused: Control, event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	if focused is LineEdit or focused is TextEdit or _over(focused) != null:
		return false
	var step: int = 0
	var roots: Array = []
	if key.keycode == KEY_TAB:
		step = -1 if key.shift_pressed else 1
		roots = zones.call() if zones.is_valid() else []
	elif key.keycode == KEY_LEFT or key.keycode == KEY_RIGHT:
		step = -1 if key.keycode == KEY_LEFT else 1
		for bar: Variant in (bars.call() if bars.is_valid() else []):
			if bar is Control and is_instance_valid(bar) and (bar as Control).is_ancestor_of(focused):
				roots = [bar]
		# A row or a grid marked to be walked so ([method along]).
		var up: Node = focused.get_parent()
		while roots.is_empty() and up != null:
			if up is Control and up.has_meta(ALONG):
				roots = [up]
			up = up.get_parent()
	if step == 0 or roots.is_empty():
		return false
	var stops: Array[Control] = stops_of(roots)
	var at: int = stops.find(focused)
	if at < 0:
		return false
	var next: Control = stops[posmod(at + step, stops.size())]
	next.grab_focus()
	get_viewport().set_input_as_handled()
	return true


## The control after [param from] (before it, [param back]) in the frame's
## order where it is one of the frame's, or the interface's top (the first
## or the last of them); in the engine's order anywhere else (a dialog).
func _next_from(from: Control, back: bool) -> Control:
	if _over(from) == null and zones.is_valid():
		var stops: Array[Control] = stops_of(zones.call())
		if not stops.is_empty():
			var at: int = stops.find(from)
			if at >= 0:
				return stops[posmod(at + (-1 if back else 1), stops.size())]
			if from == interface_top:
				return stops[-1] if back else stops[0]
	return from.find_prev_valid_focus() if back else from.find_next_valid_focus()


## The controls Tab reaches under [param roots], in their order and each
## root's tree order, once each: shown, taking the keys (by Tab, or by a screen
## reader where it is running), not greyed.
func stops_of(roots: Array) -> Array[Control]:
	var out: Array[Control] = []
	var seen: Dictionary = {}
	var reader: bool = get_tree().is_accessibility_enabled()
	for at: Variant in roots:
		if at is Control and is_instance_valid(at) and (at as Control).is_visible_in_tree():
			_gather(at, out, seen, reader)
	return out


func _gather(node: Node, out: Array[Control], seen: Dictionary, reader: bool) -> void:
	if node is Window or (node is CanvasItem and not (node as CanvasItem).visible):
		return
	var control: Control = node as Control
	if control != null and not seen.has(control) and (control.focus_mode == Control.FOCUS_ALL
			or reader and control.focus_mode == Control.FOCUS_ACCESSIBILITY) \
			and not (control is BaseButton and (control as BaseButton).disabled):
		seen[control] = true
		out.append(control)
	for child: Node in node.get_children():
		_gather(child, out, seen, reader)


## What lies over the frame and shows, the last made of them: or null.
func _showing_over() -> Control:
	var showing: Control = null
	for node: Node in get_tree().get_nodes_in_group(OVER):
		if node is Control and (node as Control).is_visible_in_tree():
			showing = node
	return showing


## The holder over the frame [param control] is in, or null.
static func _over(control: Control) -> Control:
	var up: Node = control
	while up != null:
		if up is Control and up.is_in_group(OVER):
			return up
		up = up.get_parent()
	return null


## Where Tab goes in from: the interface's outermost control (Shell).
var interface_top: Control
## The field Tab gave the keys back from, for the next Tab to go on from.
var _left: Control
## The control F6 took the keys from, for the next F6 to give them back to.
var _back_to: Control
