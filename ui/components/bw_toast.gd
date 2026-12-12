## A line that says what just happened ("Saved", "Copied 12 parts"), at the
## foot of the window, read out by a screen reader as it comes, gone in a
## moment; with an act when one undoes it ("Undo"). The site's toast
## (web/kit.js), in the app.
##
##   BwToast.say(self, "Model saved")
##   BwToast.say(self, "3 parts removed", "Undo", _undo_remove)
##
## Never more than three at once, the newest at the foot, the others moving
## up; each stays BwTokens.MOTION.toast seconds, longer while the pointer or
## the keys are on it, and rises and fades in and out. It never takes the
## keys from what the person was doing: Tab reaches its act like any other
## control. It is not a question: anything that must be answered is a
## BwDialog.
class_name BwToast
extends CanvasLayer

## Its act was pressed.
signal acted

const SCENE_PATH := "res://ui/components/bw_toast.tscn"
const MOST := 3
## Its distance from the window's foot, and between two.
const FOOT := 24.0
const BETWEEN := 8.0
const RISE := 12.0

static var _shown: Array[BwToast] = []
## Where the toasts' foot stands, in the window's units: the top of what
## the layout keeps at the window's foot (the status line, Simple's tray,
## the phone's bars), so a toast never lies over a control a finger or the
## pointer is about to press. Set by the layout that has such a foot;
## Callable() -> float, the window's height when not set.
static var keep_clear: Callable = Callable()

var words: String = ""
var act_words: String = ""
var _act: Callable
var _left: float = 0.0
var _held: bool = false
## A mouse is resting on it (_input).
var _pointer_over: bool = false
var _going: bool = false
var _tween: Tween
## How far it is from its place as it comes and goes, and where it stands
## in the stack (from the window's foot) and is going to.
var _lift: float = 0.0
var _stack: float = FOOT
var _stack_to: float = -1.0

@onready var _root: Control = %Root
@onready var _panel: BwSurface = %Panel
@onready var _text: Label = %Text
@onready var _action: Button = %Action


## [param said] at the foot of [param host]'s window; [param act] is
## called if [param act_name] is pressed.
static func say(host: Node, said: String, act_name: String = "", act: Callable = Callable()) -> BwToast:
	# The same words again while they show (Save pressed twice, a refusal
	# repeated): that toast stays its full time, no second one under it.
	if not _shown.is_empty():
		var newest: BwToast = _shown.back()
		if newest.words == said and newest.act_words == act_name and not newest._going:
			newest._left = float(BwTokens.MOTION["toast"])
			newest._act = act
			return newest
	var made: BwToast = BwDialog.scene(SCENE_PATH).instantiate() as BwToast
	made.words = said
	made.act_words = act_name
	made._act = act
	made.layer = BwTheme.OVERLAY_LAYER + 8
	host.get_viewport().add_child(made)
	return made


## The toasts up now, the newest last.
static func shown() -> Array[BwToast]:
	return _shown.duplicate()


## Its words changed in place, its time begun again: what a drag says as it
## goes ("turned 30° · stands") is one toast whose words follow the drag,
## not a toast a frame.
func reword(said: String, act_name: String = "", act: Callable = Callable()) -> void:
	if _going:
		return
	words = said
	act_words = act_name
	_act = act
	_left = float(BwTokens.MOTION["toast"])
	if not is_node_ready():
		return
	if _text.text != said:
		_text.text = said
		_panel.accessibility_name = said
	_action.text = act_name
	_action.visible = not act_name.is_empty()


## Whether it is up and staying (not on its way out).
func staying() -> bool:
	return not _going and is_inside_tree()


## Its act's button ([member act_words]), what a check presses as a person
## would; hidden when it has none.
func act_button() -> Button:
	return _action if _action != null else get_node_or_null(^"%Action") as Button


func _ready() -> void:
	_root.theme = BwTheme.surface_theme()
	_text.text = words
	_panel.accessibility_name = words
	_action.text = act_words
	_action.visible = not act_words.is_empty()
	_action.pressed.connect(_on_act)
	# A click on it goes to what is under it, but on its act: "opened House"
	# stood over the viewer's Build it at 390 for its four seconds, and a
	# press there did nothing (appchrome). The pointer over it still holds
	# it, read in _process rather than by the panel taking the mouse.
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_action.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_action.mouse_entered.connect(_hold.bind(true))
	_action.mouse_exited.connect(_hold.bind(false))
	_action.focus_entered.connect(_hold.bind(true))
	_action.focus_exited.connect(_hold.bind(false))
	# Wider than the window (a phone's, a long line in German): the words
	# wrap inside it rather than run past its edges.
	scale = Vector2.ONE * BwTheme.surface_scale_now()
	var room: float = _window().x - 32.0
	var natural: float = _panel.get_combined_minimum_size().x
	if natural > room:
		_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_text.custom_minimum_size.x = maxf(_text.get_combined_minimum_size().x - (natural - room), 80.0)
	# How long it stays is how long it takes to read, motion or none.
	_left = float(BwTokens.MOTION["toast"])
	_shown.append(self)
	while _shown.size() > MOST:
		_shown[0].go()
	_restack()
	_stack = _stack_to
	_panel.modulate.a = 0.0
	_lift = RISE
	_place()
	_tween = BwTheme.tween(self)
	BwTheme.eased(_tween, _panel, ^"modulate:a", 1.0, BwTheme.duration("open"))
	BwTheme.eased(_tween, self, ^"_lift", 0.0, BwTheme.duration("open"))
	_tween.custom_step(1.0 / 60.0 if BwTheme.duration("open") > 0.0 else 1.0)


func _process(delta: float) -> void:
	_place()
	if _going or _held:
		return
	if _pointer_over:
		return
	_left -= delta
	if _left <= 0.0:
		go()


## Put it away now.
func go() -> void:
	if _going:
		return
	_going = true
	_shown.erase(self)
	_restack()
	if _tween != null:
		_tween.kill()
	_tween = BwTheme.tween(self)
	BwTheme.eased(_tween, _panel, ^"modulate:a", 0.0, BwTheme.duration("close"))
	BwTheme.eased(_tween, self, ^"_lift", RISE * 0.5, BwTheme.duration("close"))
	_tween.chain().tween_callback(queue_free)
	_tween.custom_step(1.0 / 60.0 if BwTheme.duration("close") > 0.0 else 1.0)


func _exit_tree() -> void:
	_shown.erase(self)


func _on_act() -> void:
	acted.emit()
	if _act.is_valid():
		_act.call()
	go()


func _hold(on: bool) -> void:
	_held = on


## A mouse resting on it holds it, read from the pointer's own moves (the
## panel takes no clicks): a finger's last tap is never a pointer resting
## there, which would have held a toast for good where a tap had been.
func _input(event: InputEvent) -> void:
	var moved := event as InputEventMouseMotion
	if moved != null and moved.device != InputEvent.DEVICE_ID_EMULATION:
		_pointer_over = _panel.get_global_rect().has_point(moved.position / maxf(BwTheme.surface_scale, 0.01))
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		_pointer_over = false


## Each toast's place in the stack, from the foot up: one that has to move
## (another came or went) is eased to its new place.
static func _restack() -> void:
	var up: float = FOOT
	for index: int in range(_shown.size() - 1, -1, -1):
		var toast: BwToast = _shown[index]
		if not is_equal_approx(toast._stack_to, up):
			toast._stack_to = up
			if toast.is_node_ready():
				var move: Tween = BwTheme.tween(toast)
				BwTheme.eased(move, toast, ^"_stack", up, BwTheme.duration("control"))
		up += toast._panel.get_combined_minimum_size().y + BETWEEN if toast._panel != null else 0.0


## The window in the toast's own units: its points where the app draws the
## floating surfaces larger (BwTheme.surface_scale), as a dialog does.
func _window() -> Vector2:
	return get_viewport().get_visible_rect().size / maxf(BwTheme.surface_scale, 0.01)


## Centred at the foot of the window, as wide as its words up to the
## window less 16 units each side.
func _place() -> void:
	scale = Vector2.ONE * maxf(BwTheme.surface_scale, 0.01)
	var window: Vector2 = _window()
	var want: Vector2 = _panel.get_combined_minimum_size()
	want.x = minf(want.x, window.x - 32.0)
	_panel.size = want
	# Over a sheet, above it: never on its buttons.
	var foot: float = window.y
	if keep_clear.is_valid():
		# Told in the window's units, as the app lays itself out.
		foot = clampf(float(keep_clear.call()) / maxf(BwTheme.surface_scale, 0.01), window.y * 0.4, window.y)
	for dialog: BwDialog in BwDialog.open_now():
		if dialog is BwSheet and dialog.get_viewport() == get_viewport():
			foot = minf(foot, (dialog.get_node(^"%Panel") as Control).get_global_rect().position.y)
	var raised: float = (window.y - foot) if foot < window.y else 0.0
	_panel.position = Vector2(roundf((window.x - want.x) * 0.5), roundf(window.y - _stack - want.y + _lift - raised))
