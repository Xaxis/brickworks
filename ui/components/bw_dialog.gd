## A question or a short task over the app: its title row with a close
## button, its words or its fields, then the secondary answer on the left
## and the primary on the right. One way to ask, everywhere: the app had
## 222 places building the engine's AcceptDialog and ConfirmationDialog,
## grey windows from another program beside its own panels.
##
##   var dialog: BwDialog = BwDialog.create(self, "Delete this model?",
##       "It goes from this computer for good.", "Delete", "Cancel")
##   dialog.danger = true
##   if await dialog.ask() == BwDialog.Result.PRIMARY:
##       ...
##
## [method create] gives a BwSheet instead, the same in every way, where
## the window is a phone's (narrower than BwTokens.PHONE_WIDTH).
##
## The rules, the same for every dialog (docs/APP_DESIGN_SYSTEM.md):
## - It holds the window: nothing behind it takes a click, a key or the
##   wheel, and the keyboard's Tab goes round inside it.
## - Escape and the close button answer DISMISSED, which is never the
##   primary act. A click on the dim beside it does too, unless
##   [member close_on_outside] is off, or the dialog has a field to type in
##   or a danger answer: those keep it, whatever close_on_outside says, so
##   a stray click never throws away words or the way back.
## - The primary button has the focus as it opens (the first field, if it
##   has fields), and the focus goes back where it was when it closes.
## - It rises and fades in over BwTokens.MOTION.open and out over close;
##   with reduced motion it is simply there. Its first frame is the next
##   frame drawn after [method ask]: nothing is loaded or built late.
## - A screen reader hears a modal dialog named by its title, its words as
##   its description (BwSurface).
##
## A panel over the model (Share, Settings, Account, the Library) is the
## same dialog holding a body of its own that outlives it closing: made
## with [method panel], [member kept] on, so closing hides it and the next
## [method ask] shows it again with what was typed and chosen still there.
## Its answers are its body's (a panel's one primary is in its own foot), so
## the dialog's own buttons are hidden; it is [member height] tall where the
## window has room, its body scrolling inside. BwPanel keeps one for a
## Control and shows it as that Control is shown.
class_name BwDialog
extends CanvasLayer

enum Result { DISMISSED, PRIMARY, SECONDARY }

## Answered once, as the dialog starts to close.
signal answered(result: Result)

const SCENE_PATH := "res://ui/components/bw_dialog.tscn"
const SHEET_PATH := "res://ui/components/bw_sheet.tscn"

@export var title: String = ""
@export_multiline var message: String = ""
@export var primary_text: String = "OK"
## Empty: no secondary button.
@export var secondary_text: String = ""
## The primary act cannot be taken back: drawn as a DangerButton.
@export var danger: bool = false
@export var close_on_outside: bool = true
## Its width at most, in units; a narrower window gets 16 units each side.
@export var width: float = 440.0:
	set(value):
		width = value
		if is_node_ready():
			_lay_out()
## Its height, in units, for a body that scrolls inside it (0: as tall as
## what it holds); a shorter window gets 16 units above and below.
@export var height: float = 0.0:
	set(value):
		height = value
		if is_node_ready():
			_lay_out()
## Closing hides it, and [method ask] shows it again: a panel kept with its
## body (Share, Settings), rather than a question freed once answered.
@export var kept: bool = false

static var _scenes: Dictionary = {}
static var _open: Array[BwDialog] = []

var result: Result = Result.DISMISSED
var _host: Node
var _focus_before: Control
var _closing: bool = false
## It has a field to type in: a click beside it never closes it.
var _typed_in: bool = false
var _tween: Tween
## Put in the window by [method ask], not by [method panel].
var _asking: bool = false

@onready var _root: Control = %Root
@onready var _scrim: Control = %Scrim
@onready var _frame: Control = %Frame
@onready var _panel: BwSurface = %Panel
@onready var _title: Label = %Title
@onready var _close: Button = %Close
@onready var _body: VBoxContainer = %Body
@onready var _message: Label = %Message
@onready var _primary: Button = %Primary
@onready var _secondary: Button = %Secondary


## A dialog for [param host]'s window, or a sheet where that window is a
## phone's. Not yet shown: set it up, then [method ask].
static func create(host: Node, title_words: String, message_words: String = "",
		primary_words: String = "OK", secondary_words: String = "") -> BwDialog:
	var narrow: bool = BwTheme.narrow(host.get_viewport().get_visible_rect().size.x)
	var made: BwDialog = scene(SHEET_PATH if narrow else SCENE_PATH).instantiate() as BwDialog
	made._host = host
	made.title = title_words
	made.message = message_words
	made.primary_text = primary_words
	made.secondary_text = secondary_words
	return made


## A panel over [param host]'s window holding [param content] (a sheet on a
## phone): kept, with no answers of its own, [param wide] wide at most and
## [param tall] tall (0: as tall as content). In the window at once and
## hidden, so its content is in the tree before it is first shown, as the
## panels it replaces were; [method ask] shows it.
static func panel(host: Node, title_words: String, content: Control, wide: float = 520.0,
		tall: float = 0.0) -> BwDialog:
	var made: BwDialog = create(host, title_words, "", "", "")
	made.kept = true
	made.width = wide
	made.height = tall
	# A panel is a form or a list a person works in: a stray click beside it
	# never throws that away. Escape and its × close it.
	made.close_on_outside = false
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	made.body().add_child(content)
	host.get_viewport().add_child(made)
	return made


## The scene at [param path], loaded once: opening a dialog loads nothing.
static func scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path] as PackedScene


## Every dialog and sheet up now, the newest last.
static func open_now() -> Array[BwDialog]:
	return _open.duplicate()


## Show it over [param host]'s window (the one given to [method create] if
## none), and wait for the answer.
func ask(host: Node = null) -> Result:
	if host != null:
		_host = host
	assert(_host != null and _host.is_inside_tree(), "BwDialog.ask: no host in the tree")
	_focus_before = _host.get_viewport().gui_get_focus_owner()
	# One surface at a time: a popover open beside a control goes first.
	BwPopover.close_any()
	if is_inside_tree():
		# A kept panel shown again: as it opened the first time.
		if is_shown():
			return await answered
		_open.erase(self)
		layer = BwTheme.OVERLAY_LAYER + _open.size()
		_open.append(self)
		_closing = false
		result = Result.DISMISSED
		visible = true
		_root.mouse_filter = Control.MOUSE_FILTER_STOP
		_root.theme = _theme()
		# Kept hidden since the window was last resized or rescaled, its
		# ground and frame kept the size they had (a hidden layer's controls
		# follow nothing): made the window's again, then laid out and placed
		# for it before its first frame. Account, made as the app starts,
		# stood 2,200 units down a 870-unit window, the Library 360 low.
		_lay_out()
		_refit()
		# And again once its body is laid out at its width: words that wrap
		# were a letter a line while hidden, and the frame stayed that tall.
		_refit_soon()
		_trap_focus.call_deferred()
		_animate(true)
	else:
		layer = BwTheme.OVERLAY_LAYER + _open.size()
		_asking = true
		_host.get_viewport().add_child(self)
	var said: Result = await answered
	return said


## Whether it is up: asked and not yet closing.
func is_shown() -> bool:
	return is_inside_tree() and visible and not _closing


## The title row's words, while it shows as well as before.
func set_title(words: String) -> void:
	title = words
	if is_node_ready():
		_title.text = words
		_panel.accessibility_name = words


## The column under the words, for fields and anything else the dialog
## asks for: before [method ask] as well as after.
func body() -> VBoxContainer:
	return _body if _body != null else get_node(^"%Body") as VBoxContainer


## The primary button, to disable while a field is not filled in, say.
func primary_button() -> Button:
	return _primary if _primary != null else get_node(^"%Primary") as Button


## Its × in the title row: what a check presses to close it as a person would.
func close_button() -> Button:
	return _close if _close != null else get_node(^"%Close") as Button


## The height of everything but its body: the title row, the room between,
## its face's margins. A panel's body that wants [code]n[/code] units asks
## for a dialog n + this tall.
func chrome_height() -> float:
	var face: StyleBox = _panel.get_theme_stylebox(&"panel")
	var row: Control = _title.get_parent() as Control
	var gap: int = (_body.get_parent() as Control).get_theme_constant(&"separation")
	var rows: float = row.get_combined_minimum_size().y + gap
	if _grip_height() > 0.0:
		rows += _grip_height() + gap
	return (face.get_minimum_size().y if face != null else 0.0) + rows


## A sheet's handle row above its title (none on a dialog).
func _grip_height() -> float:
	return 0.0


## Close it with [param answer], as a press of that button would.
func close(answer: Result) -> void:
	if _closing:
		return
	_closing = true
	result = answer
	_open.erase(self)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	answered.emit(answer)
	if is_instance_valid(_focus_before) and _focus_before.is_inside_tree() and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus(true)
	_animate(false)


func _ready() -> void:
	_root.theme = _theme()
	_title.text = title
	_panel.accessibility_name = title
	_panel.accessibility_description = message
	_message.text = message
	_message.visible = not message.is_empty()
	_primary.text = primary_text
	_primary.visible = not primary_text.is_empty()
	_primary.theme_type_variation = &"DangerButton" if danger else &"PrimaryButton"
	_secondary.text = secondary_text
	_secondary.visible = not secondary_text.is_empty()
	# A panel's answers are its body's own: no empty row at its foot.
	(_primary.get_parent() as Control).visible = _primary.visible or _secondary.visible
	_close.icon = _close.get_theme_icon(&"close", &"BwIcons")
	_primary.pressed.connect(close.bind(Result.PRIMARY))
	_secondary.pressed.connect(close.bind(Result.SECONDARY))
	_close.pressed.connect(close.bind(Result.DISMISSED))
	_root.gui_input.connect(_on_outside)
	add_to_group(BwTheme.FOLLOWS)
	get_viewport().size_changed.connect(_lay_out)
	if kept and not _asking:
		# Made by [method panel]: in the window, hidden, until asked.
		_closing = true
		visible = false
		_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lay_out()
		return
	_open.append(self)
	_lay_out()
	_trap_focus.call_deferred()
	_animate(true)


## Light or dark changed for every surface (BwTheme.set_dark).
func retheme() -> void:
	_root.theme = _theme()


## The theme of the moment: a desk's (a sheet's is a finger's).
func _theme() -> Theme:
	return BwTheme.theme()


## Its width for the window it is in, and a panel's height.
func _lay_out() -> void:
	var room: Vector2 = get_viewport().get_visible_rect().size
	_panel.custom_minimum_size.x = minf(width, room.x - 32.0)
	_fit_height(room)


## Its ground and frame the window's size again, the frame no taller than
## what it holds, and the face placed in it.
func _refit() -> void:
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.reset_size()
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(_frame as Container).queue_sort()


func _refit_soon() -> void:
	for _n: int in 2:
		await get_tree().process_frame
		if not is_shown():
			return
		_refit()


## A panel's height: [member height] where the window has it, its body
## taking what the title row leaves (a sheet overrides this).
func _fit_height(room: Vector2) -> void:
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL if height > 0.0 else Control.SIZE_FILL
	_panel.custom_minimum_size.y = minf(height, room.y - 32.0) if height > 0.0 else 0.0


## The first field, else the primary button, takes the keys; Tab and
## Shift+Tab go round the dialog's own controls and no further.
func _trap_focus() -> void:
	var stops: Array[Control] = []
	_focusable(_panel, stops)
	if stops.is_empty():
		return
	var first: Control = stops[0]
	var last: Control = stops[stops.size() - 1]
	last.focus_next = last.get_path_to(first)
	first.focus_previous = first.get_path_to(last)
	var field: Control = null
	for stop: Control in stops:
		if (stop is LineEdit or stop is TextEdit) and field == null:
			field = stop
		# Return in a one-line field answers as the primary button would,
		# once: the dialog is closing after the first.
		if stop is LineEdit and not (stop as LineEdit).text_submitted.is_connected(_submitted):
			(stop as LineEdit).text_submitted.connect(_submitted)
	_typed_in = field != null
	if field != null:
		field.grab_focus()
	elif danger and _secondary.visible:
		# What cannot be taken back is never what Return does first.
		_secondary.grab_focus(true)
	elif _primary.visible:
		_primary.grab_focus(true)


func _submitted(_text: String) -> void:
	if _primary.visible and not _primary.disabled:
		close(Result.PRIMARY)


static func _focusable(node: Node, into: Array[Control]) -> void:
	for child: Node in node.get_children():
		var control := child as Control
		if control == null or not control.visible:
			continue
		if control is SpinBox:
			into.append((control as SpinBox).get_line_edit())
			continue
		if control.focus_mode == Control.FOCUS_ALL and not (control is BaseButton and (control as BaseButton).disabled):
			into.append(control)
		_focusable(control, into)


func _exit_tree() -> void:
	_open.erase(self)


func _on_outside(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if close_on_outside and not danger and not _typed_in \
			and not _panel.get_global_rect().has_point(press.global_position):
		close(Result.DISMISSED)


## Escape answers DISMISSED. Only the newest dialog hears it.
func _input(event: InputEvent) -> void:
	if _closing or _open.is_empty() or _open.back() != self:
		return
	if event.is_action_pressed(&"ui_cancel", false, true):
		get_viewport().set_input_as_handled()
		close(Result.DISMISSED)


## Nothing behind it takes a key the dialog's controls did not.
func _shortcut_input(event: InputEvent) -> void:
	if not _closing and event is InputEventKey:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _closing and (event is InputEventKey or event is InputEventMouse or event is InputEventGesture):
		get_viewport().set_input_as_handled()


## In: the dim fades in and the panel rises into place; out: both fade and
## it is freed. The first step is taken at once, so the first frame drawn
## after ask() already shows it.
func _animate(opening: bool) -> void:
	if _tween != null:
		_tween.kill()
	var seconds: float = BwTheme.duration("open" if opening else "close")
	var rise: float = _rise()
	if opening:
		_scrim.modulate.a = 0.0
		_frame.modulate.a = 0.0
		_frame.position.y = rise
	_tween = BwTheme.tween(self)
	BwTheme.eased(_tween, _scrim, ^"modulate:a", 1.0 if opening else 0.0, seconds)
	if opening or not kept:
		BwTheme.eased(_tween, _frame, ^"modulate:a", 1.0 if opening else 0.0, seconds)
		BwTheme.eased(_tween, _frame, ^"position:y", 0.0 if opening else rise * 0.5, seconds)
	else:
		# A kept panel's body is hidden the moment it closes (what is shown
		# is what is open, to the app and its checks): its face goes with
		# it, and only the dim lifts.
		_frame.modulate.a = 0.0
	if not opening:
		_tween.chain().tween_callback(_put_away)
	_tween.custom_step(1.0 / 60.0 if seconds > 0.0 else 1.0)


## Gone once closed: freed, or a kept panel hidden until asked again.
func _put_away() -> void:
	if not kept:
		queue_free()
		return
	visible = false
	_frame.position.y = 0.0


## How far it rises as it opens: a sheet overrides this.
func _rise() -> float:
	return BwTokens.RISE
