## What a panel of the app holds, asked in a BwDialog (a BwSheet on a phone)
## each time it opens and kept between openings: its fields keep what was
## typed, its lists their rows, and its probes and browser checks the same
## names. Versions, Comments, Build together, Pattern and Send feedback were
## the engine's own dialog window: a grey window of another program's look, a ×
## in its title bar and a Close or OK at its foot, Escape doing what each
## one's own code said. Here each is the design system's dialog
## (docs/APP_DESIGN_SYSTEM.md, "Closing"): one ×, Escape, the answers at the
## foot, the primary a verb, and from the window's foot on a phone.
##
## Between openings it waits, hidden, where its opener put it (add_child).
## [member visible] is whether it is up, and hide() closes its dialog, as
## they did the window it was.
class_name DialogContent
extends VBoxContainer

## The primary was pressed while [member holds_primary]: the content says
## whether its dialog closes ([method close]).
signal primary_pressed
## Its dialog closed, with the answer.
signal closed(answer: BwDialog.Result)

## Its dialog while it is up, else null.
var dialog: BwDialog
## Its title, in the dialog's title row; changed while it is up, there too.
var title: String = "":
	set(value):
		title = value
		if dialog != null:
			(dialog.get_node(^"%Title") as Label).text = value
			(dialog.get_node(^"%Panel") as Control).accessibility_name = value
## The primary answer's words ("" for none: a panel that only shows, closed
## by its ×), and whether it may be pressed.
var primary_words: String = "":
	set(value):
		primary_words = value
		if dialog != null:
			dialog.primary_button().text = value
			dialog.primary_button().visible = not value.is_empty()
var primary_disabled: bool = false:
	set(value):
		primary_disabled = value
		if dialog != null:
			dialog.primary_button().disabled = value
## The secondary's ("" for none).
var secondary_words: String = "":
	set(value):
		secondary_words = value
		if dialog != null:
			dialog.secondary_button().text = value
			dialog.secondary_button().visible = not value.is_empty()
## The primary keeps the dialog up: [signal primary_pressed] says it was
## pressed (or Return given in a field), and the content closes it when it
## is done (Send feedback, kept up to say what is missing, then thanks).
var holds_primary: bool = false
## Its width at most, in units (BwDialog.width).
var width: float = 440.0
## Beside the model at the right, the model undimmed, rather than in the
## middle over a dim: for a panel whose answer is drawn in the model as it
## is chosen (Pattern's copies). Never on a phone, whose sheet is the foot.
var beside: bool = false

## Where it waits between openings.
var _home: Node
var _giving_back: bool = false


func _init() -> void:
	visible = false
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theme_type_variation = &"DialogColumn"
	visibility_changed.connect(_on_visibility)


## Up in its dialog over the window of the node it waits in, until it is
## answered: the answer. Already up, it stays up and waits for that.
func ask_in_dialog() -> BwDialog.Result:
	if dialog != null:
		return await closed
	if _home == null:
		_home = get_parent()
	var host: Node = _home
	assert(host != null and host.is_inside_tree(), "DialogContent: add it to the tree before it opens")
	dialog = BwDialog.create(host, title, "", primary_words, secondary_words)
	dialog.width = width
	dialog.close_on_outside = false
	if get_parent() != null:
		get_parent().remove_child(self)
	dialog.body().add_child(self)
	_giving_back = true
	visible = true
	_giving_back = false
	dialog.ready.connect(_dialog_ready.bind(dialog), CONNECT_ONE_SHOT)
	dialog.answered.connect(_given_back, CONNECT_ONE_SHOT)
	return await dialog.ask(host)


## Close its dialog with [param answer], as a press of that answer would.
func close(answer: BwDialog.Result = BwDialog.Result.DISMISSED) -> void:
	if dialog != null:
		dialog.close(answer)


## Whether it is up now.
func is_up() -> bool:
	return dialog != null


## The dialog's × (for a check to press).
func close_button() -> Button:
	return dialog.get_node(^"%Close") as Button if dialog != null else null


## The height it may have, in the window's units: the window's, less the
## dialog's title row, its answers and its margins, and an edge above and
## below; a sheet's less its handle too.
func room() -> float:
	var window: float = get_viewport().get_visible_rect().size.y if is_inside_tree() else 0.0
	if dialog == null:
		return window
	var panel: Control = dialog.get_node(^"%Panel") as Control
	var around: float = panel.get_combined_minimum_size().y - get_combined_minimum_size().y
	return window - around - 32.0


## The primary's button while it is up, else null.
func primary_button() -> Button:
	return dialog.primary_button() if dialog != null else null


## The secondary's button while it is up, else null.
func secondary_button() -> Button:
	return dialog.secondary_button() if dialog != null else null


func _dialog_ready(asked: BwDialog) -> void:
	var primary: Button = asked.primary_button()
	primary.disabled = primary_disabled
	# A width it was given for a desktop is never wider than the window it
	# is in: a phone's sheet is the window's width. Its own too: Comments'
	# 460 stood its sheet 34 units past each side of a 390 window. In the
	# dialog's own units (room_size), which a phone draws larger: in the
	# window's, 735 on a 390 phone, Versions' 420 and Build together's 440
	# passed and ran their sheets off the screen (uxaudit2, as H2 in BwPanel).
	var most: float = asked.room_size().x - 64.0
	if custom_minimum_size.x > most:
		custom_minimum_size.x = maxf(most, 120.0)
	_narrow(self, most)
	if holds_primary:
		for connection: Dictionary in primary.pressed.get_connections():
			var call: Callable = connection["callable"]
			if call.get_object() == asked:
				primary.pressed.disconnect(call)
		primary.pressed.connect(func() -> void: primary_pressed.emit())
		# Return in a field, which the dialog answers as the primary, once
		# it has found its fields (its _trap_focus, the frame after).
		_hold_return.call_deferred(asked)
	if beside and not asked is BwSheet:
		(asked.get_node(^"%Scrim") as CanvasItem).self_modulate.a = 0.0
		var frame: Control = asked.get_node(^"%Frame") as Control
		var wide: float = minf(width, asked.get_viewport().get_visible_rect().size.x - 32.0) + 32.0
		frame.anchor_left = 1.0
		frame.anchor_right = 1.0
		frame.offset_left = -wide - 8.0
		frame.offset_right = -8.0


func _hold_return(asked: BwDialog) -> void:
	if dialog != asked:
		return
	for box: Node in find_children("*", "LineEdit", true, false):
		var line := box as LineEdit
		for connection: Dictionary in line.text_submitted.get_connections():
			var call: Callable = connection["callable"]
			if call.get_object() == asked:
				line.text_submitted.disconnect(call)
				line.text_submitted.connect(func(_text: String) -> void:
					if dialog == asked and not asked.primary_button().disabled:
						primary_pressed.emit())


static func _narrow(node: Node, most: float) -> void:
	for child: Node in node.get_children():
		var control := child as Control
		if control == null:
			continue
		if control.custom_minimum_size.x > most:
			control.custom_minimum_size.x = maxf(most, 120.0)
		_narrow(control, most)


## Answered: kept in sight, at its size, as the dialog fades, then back
## where it waits, hidden.
func _given_back(answer: BwDialog.Result) -> void:
	var body: Node = get_parent()
	if body != null:
		var hold := Control.new()
		hold.custom_minimum_size = size
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(hold)
	dialog = null
	_giving_back = true
	visible = false
	_giving_back = false
	_go_home.call_deferred()
	closed.emit(answer)


func _go_home() -> void:
	if dialog != null:
		return
	var parent: Node = get_parent()
	if parent == _home:
		return
	if parent != null:
		parent.remove_child(self)
	if is_instance_valid(_home):
		_home.add_child(self)


## hide() while it is up closes its dialog, as it closed the window.
func _on_visibility() -> void:
	if not _giving_back and not visible and dialog != null:
		dialog.close(BwDialog.Result.DISMISSED)
