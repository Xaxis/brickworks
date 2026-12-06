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
class_name BwDialog
extends CanvasLayer

enum Result { DISMISSED, PRIMARY, SECONDARY, EXTRA }

## Answered once, as the dialog starts to close.
signal answered(result: Result)

const SCENE_PATH := "res://ui/components/bw_dialog.tscn"
const SHEET_PATH := "res://ui/components/bw_sheet.tscn"

@export var title: String = ""
@export_multiline var message: String = ""
## Empty: no primary button, for a dialog that only shows something and
## closes by its × (About, a licence's text).
@export var primary_text: String = "OK"
## Empty: no secondary button.
@export var secondary_text: String = ""
## A third answer, apart from the other two at the row's far left (a phone
## stacks it under the primary): "Don't save" beside Cancel and Save, as
## the desktops' own save questions place it. Answers EXTRA. Empty: none.
@export var extra_text: String = ""
## The third answer cannot be taken back ("Don't save", "Start new without
## saving"): drawn as a DangerButton, never the primary's colour.
@export var extra_danger: bool = false
## The primary act cannot be taken back: drawn as a DangerButton.
@export var danger: bool = false
@export var close_on_outside: bool = true
## Its width at most, in units; a narrower window gets 16 units each side.
@export var width: float = 440.0

static var _scenes: Dictionary = {}
static var _open: Array[BwDialog] = []

var result: Result = Result.DISMISSED
var _host: Node
var _focus_before: Control
var _closing: bool = false
## What was put away to fit over the keyboard (_above_keyboard).
var _squeezed: Array[Control] = []
## The frame it came up in, and how many after it Escape closes it.
var _up_frame: int = 0
const ESCAPE_AFTER_FRAMES := 2
## It has a field to type in: a click beside it never closes it.
var _typed_in: bool = false
var _tween: Tween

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
@onready var _extra: Button = %Extra
@onready var _buttons: Container = %Buttons


## A dialog for [param host]'s window, or a sheet where that window is a
## phone's. Not yet shown: set it up, then [method ask].
static func create(host: Node, title_words: String, message_words: String = "",
		primary_words: String = "OK", secondary_words: String = "") -> BwDialog:
	var narrow: bool = BwTheme.narrow(host.get_viewport().get_visible_rect().size.x
		/ BwTheme.surface_scale_now())
	var made: BwDialog = scene(SHEET_PATH if narrow else SCENE_PATH).instantiate() as BwDialog
	made._host = host
	made.title = title_words
	made.message = message_words
	made.primary_text = primary_words
	made.secondary_text = secondary_words
	return made


## The scene at [param path], loaded once: opening a dialog loads nothing.
static func scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path] as PackedScene


## Every dialog and sheet up now, the newest last.
static func open_now() -> Array[BwDialog]:
	return _open.duplicate()


## The dialog up now that hears Escape (the newest), or null.
static func newest() -> BwDialog:
	return null if _open.is_empty() else _open.back()


## A yes-or-no question, asked: true for [param yes]; false for
## [param no], Escape, the × or a click beside it. [param danger] when
## [param yes] cannot be taken back (Delete, Clear it): the keys start on
## [param no], and a stray click beside it does nothing.
static func confirm(host: Node, title_words: String, message_words: String, yes: String,
		no: String = "Cancel", is_danger: bool = false) -> bool:
	var dialog: BwDialog = create(host, title_words, message_words, yes, no)
	dialog.danger = is_danger
	return await dialog.ask() == Result.PRIMARY


## Words and a × only, nothing to answer: About, a section's report.
static func show_words(host: Node, title_words: String, message_words: String) -> BwDialog:
	var dialog: BwDialog = create(host, title_words, message_words, "")
	dialog.ask()
	return dialog


## Show it over [param host]'s window (the one given to [method create] if
## none), and wait for the answer.
func ask(host: Node = null) -> Result:
	if host != null:
		_host = host
	assert(_host != null and _host.is_inside_tree(), "BwDialog.ask: no host in the tree")
	_focus_before = _host.get_viewport().gui_get_focus_owner()
	# One surface at a time: a popover open beside a control goes first.
	BwPopover.close_any()
	layer = BwTheme.OVERLAY_LAYER + _open.size()
	_host.get_viewport().add_child(self)
	var said: Result = await answered
	return said


## The column under the words, for fields and anything else the dialog
## asks for: before [method ask] as well as after.
func body() -> VBoxContainer:
	return _body if _body != null else get_node(^"%Body") as VBoxContainer


## The primary button, to disable while a field is not filled in, say.
func primary_button() -> Button:
	return _primary if _primary != null else get_node(^"%Primary") as Button


## The secondary button (Cancel, as a rule).
func secondary_button() -> Button:
	return _secondary if _secondary != null else get_node(^"%Secondary") as Button


## The third answer's button ([member extra_text]).
func extra_button() -> Button:
	return _extra if _extra != null else get_node(^"%Extra") as Button


## Its title and words changed while it is up: a question whose state moves
## on as it waits (an update's "Keeping this tab's model first…").
func reword(title_words: String, message_words: String) -> void:
	title = title_words
	message = message_words
	if not is_node_ready():
		return
	_title.text = title
	_panel.accessibility_name = title
	_panel.accessibility_description = message
	_message.text = message
	_message.visible = not message.is_empty()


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
	_open.append(self)
	_up_frame = Engine.get_process_frames()
	_root.theme = BwTheme.surface_theme()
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
	_extra.text = extra_text
	_extra.visible = not extra_text.is_empty()
	_extra.theme_type_variation = &"DangerButton" if extra_danger else &"SecondaryButton"
	# With a third answer the other two stand together at the right, Cancel
	# beside the primary (a sheet stacks them: primary, third, Cancel).
	if _extra.visible:
		_place_extra()
	_buttons.visible = _primary.visible or _secondary.visible or _extra.visible
	_close.icon = _close.get_theme_icon(&"close", &"BwIcons")
	# For a finger the × is a fingertip square: the touch theme pads its
	# height to 44, and it stood 30 wide (dialogs_flow at 390).
	if BwTheme.touch or BwTheme.surface_touch:
		_close.custom_minimum_size = Vector2.ONE * BwTokens.CONTROL_TOUCH
	_primary.pressed.connect(close.bind(Result.PRIMARY))
	_secondary.pressed.connect(close.bind(Result.SECONDARY))
	_extra.pressed.connect(close.bind(Result.EXTRA))
	_close.pressed.connect(close.bind(Result.DISMISSED))
	_root.gui_input.connect(_on_outside)
	refit()
	get_viewport().size_changed.connect(refit)
	_trap_focus.call_deferred()
	_animate(true)
	# Above the on-screen keyboard while a field in it is typed in: the
	# app's TouchSizing (found by its group, so the component needs none of
	# the app) says how much of the window the keyboard covers. Under it, a
	# name typed into Save on a phone went on out of sight (phonewalk2).
	var sizing: Node = get_tree().get_first_node_in_group(&"touch_sizing")
	if sizing != null and sizing.has_signal(&"keyboard_moved"):
		sizing.connect(&"keyboard_moved", _above_keyboard.bind(sizing))
		_above_keyboard.call_deferred(sizing)


## The row with a third answer: it at the far left, then the room, then
## the secondary and the primary.
func _place_extra() -> void:
	_buttons.move_child(_extra, 0)
	_buttons.move_child(_secondary, -1)
	_buttons.move_child(_primary, -1)


## Laid out in the room above the keyboard ([param sizing]'s keyboard_over:
## 0 while it is down or typed in elsewhere): a dialog centred there, a
## sheet standing on it. Where that room is shorter than the dialog (a
## phone on its side, its keyboard half the screen), the words over the
## fields go, then the fields' labels, so the title, the field typed in and
## the answers stay in sight; all back once the keyboard goes.
func _above_keyboard(sizing: Node) -> void:
	if not is_instance_valid(sizing) or _closing:
		return
	var under: float = float(sizing.call(&"keyboard_over", self)) / maxf(BwTheme.surface_scale, 0.01)
	_frame.offset_bottom = _frame.offset_top - under
	if under <= 0.0:
		for put_away: Control in _squeezed:
			if is_instance_valid(put_away):
				put_away.visible = true
		_squeezed.clear()
		return
	# Measured once as the keyboard comes; kept so while it stays up.
	if not _squeezed.is_empty():
		return
	var room: float = room_size().y - under - 16.0
	var tall: float = _panel.get_combined_minimum_size().y
	if tall <= room:
		return
	if _message.visible:
		_message.visible = false
		_squeezed.append(_message)
		tall -= _message.size.y + float(_body.get_theme_constant(&"separation"))
	if tall <= room:
		return
	var walk: Array[Node] = [_body]
	while not walk.is_empty():
		var node: Node = walk.pop_back()
		walk.append_array(node.get_children())
		var label := node as Label
		if label != null and label.visible and label.theme_type_variation == &"FieldLabel":
			label.visible = false
			_squeezed.append(label)


## The window's room in the surface's own units: its points where the app
## draws the floating surfaces larger (BwTheme.surface_scale).
func room_size() -> Vector2:
	return get_viewport().get_visible_rect().size / maxf(BwTheme.surface_scale, 0.01)


## The window came or changed: the layer drawn at the surfaces' scale, its
## root the window's room in those units (a layer's scale does not reach a
## control's anchors, so the root is sized here, not anchored), then laid
## out. Public for the app, which calls it when BwTheme.surface_scale moves.
func refit() -> void:
	var k: float = BwTheme.surface_scale_now()
	scale = Vector2(k, k)
	_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_root.position = Vector2.ZERO
	_root.size = room_size()
	_lay_out()


## Its width for the window it is in.
func _lay_out() -> void:
	var across: float = room_size().x
	_panel.custom_minimum_size.x = minf(width, across - 32.0)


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
	# A danger answer of either kind keeps it: "Don't save" beside Save is
	# as final as a red primary (the stock dialogs ignored a click beside).
	# The press where the root (at the layer's origin) has it: the panel's
	# rect is in the layer's units, which a phone draws larger.
	if close_on_outside and not danger and not extra_danger and not _typed_in \
			and not _panel.get_global_rect().has_point(press.position):
		close(Result.DISMISSED)


## Escape answers DISMISSED. Only the newest dialog hears it.
## Not in its first frames: the Escape that put a menu away, read again
## the frame the question that menu opened came up, closed the question
## before it was seen (the stock dialogs waited two frames, m164).
func _input(event: InputEvent) -> void:
	if _closing or _open.is_empty() or _open.back() != self:
		return
	if event.is_action_pressed(&"ui_cancel", false, true):
		get_viewport().set_input_as_handled()
		if Engine.get_process_frames() - _up_frame >= ESCAPE_AFTER_FRAMES:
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
	BwTheme.eased(_tween, _frame, ^"modulate:a", 1.0 if opening else 0.0, seconds)
	BwTheme.eased(_tween, _frame, ^"position:y", 0.0 if opening else rise * 0.5, seconds)
	if not opening:
		_tween.chain().tween_callback(queue_free)
	_tween.custom_step(1.0 / 60.0 if seconds > 0.0 else 1.0)


## How far it rises as it opens: a sheet overrides this.
func _rise() -> float:
	return BwTokens.RISE
