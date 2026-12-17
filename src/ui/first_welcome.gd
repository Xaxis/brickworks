## A first visit's welcome (firstbuild4): one dialog, a sheet on a phone
## (BwDialog.create), the same family as Welcome back, over the bare baseplate
## a first visit starts on (never the example car: Main._maybe_start).
## Three doors, building first, each one press:
##
##   Build your first model   a small house built with the person, the next
##                            step in the status line (FirstBuild); left out
##                            once it was done or skipped
##   Start from a blank plate an empty baseplate and every part
##   Open a file              a model from this computer (File, Open); from
##                            this phone, or this device on a tablet
##
## and at its foot the controls built with, Simple or Full, switched at once
## and kept (Main.use_controls), so a phone's first visit meets Simple where
## its top bar has no room for the switch. No AI on it: the assistant is
## turned on in Settings or Tools, never offered to somebody new (docs/
## NEXTGEN.md 6). Its × or Escape puts it away, the empty baseplate behind it
## ready to build on.
##
## It replaced Build your first model's line over the model's top on a
## desktop and a card of four ways in on a phone (firstbuild2), each its own
## look: one dialog now, every size.
class_name FirstWelcome
extends RefCounted

const TITLE := "Welcome to Brickworks"
const LEAD := "Pick a way in. Each one starts a model of your own."
## The doors: [what, picture, name, what it gives].
const DOORS: Array = [
	["guide", "build", "Build your first model", "A small house, one part at a time: the next step is always said"],
	["blank", "new", "Start from a blank plate", "An empty baseplate and every part"],
	["open", "open", "Open a file", "A model from this computer: Studio, LDraw or Brickworks"],
]
## Open a file's line where the device is not a computer (uxaudit14 #9: a
## phone's Welcome said "A model from this computer"): a phone's, a
## tablet's ([method open_line]).
const OPEN_ON := {
	"phone": "A model from this phone: Studio, LDraw or Brickworks",
	"tablet": "A model from this device: Studio, LDraw or Brickworks",
}
const SIMPLE_SAYS := "Simple: big bricks from a tray, by finger or mouse."
const FULL_SAYS := "Full: every part, colour and tool."

var dialog: BwDialog
## What each door does, by its name, and the controls' switch and reading
## (Main's): {guide, blank, open: Callable; controls(layer), controls_now()}.
var doors: Dictionary = {}
## The door chosen, for a check: "" until one is.
var chosen: String = ""
var _buttons: Dictionary = {}
var _choice: BwSegmented
var _choice_said: Label


## Shown over [param host]'s window with [param given]'s doors; a door whose
## Callable is not valid is left out.
func open(host: Node, given: Dictionary) -> void:
	doors = given
	dialog = BwDialog.create(host, TITLE, LEAD, "", "")
	dialog.width = 540.0
	dialog.close_on_outside = false
	var body: VBoxContainer = dialog.body()
	var column := VBoxContainer.new()
	column.name = "WelcomeDoors"
	column.add_theme_constant_override("separation", 10)
	body.add_child(column)
	var sheet: bool = dialog is BwSheet
	for door: Array in DOORS:
		var what: String = door[0]
		var call: Variant = doors.get(what)
		if not (call is Callable and (call as Callable).is_valid()):
			continue
		var line: String = open_line(device()) if what == "open" else str(door[3])
		var button: Button = _door(str(door[1]), str(door[2]), line, what == "guide", sheet)
		button.name = "welcome_" + what
		button.pressed.connect(_chose.bind(what))
		column.add_child(button)
		_buttons["welcome_" + what] = button
	# Simple or Full, at the foot: the same switch as the app bar's.
	var foot := HBoxContainer.new()
	foot.name = "WelcomeControls"
	foot.add_theme_constant_override("separation", 10)
	body.add_child(foot)
	var build_with := Label.new()
	build_with.text = "Build with"
	build_with.theme_type_variation = &"PanelNote"
	build_with.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(build_with)
	var simple: bool = _controls() == &"simple"
	_choice = BwSegmented.make(PackedStringArray(["Simple", "Full"]), 0 if simple else 1, "Build with")
	_choice.names = PackedStringArray(["start_simple", "start_full"])
	_choice.changed.connect(func(index: int) -> void:
		var layer: StringName = &"simple" if index == 0 else &"full"
		var switch: Variant = doors.get("controls")
		if switch is Callable and (switch as Callable).is_valid() and _controls() != layer:
			(switch as Callable).call(layer)
		_say_choice())
	foot.add_child(_choice)
	_choice_said = Label.new()
	_choice_said.name = "WelcomeControlsSaid"
	_choice_said.theme_type_variation = &"PanelNote"
	_choice_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_choice_said)
	_say_choice()
	# A model opened behind it, however (File, Open, a file dropped, a
	# session's open_model: the bar's opened): what the person came to, so
	# it goes, never left over that model saying the car is behind it.
	var opened: Variant = doors.get("opened")
	if opened is Signal:
		(opened as Signal).connect(func(_bricks: int) -> void: put_away(), CONNECT_ONE_SHOT)
	dialog.ask()


func is_open() -> bool:
	return dialog != null and is_instance_valid(dialog) and dialog.is_shown()


## What the window is on: "phone" where the phone shell is up, "tablet"
## where it is laid out wide, else "computer". [member doors]' "device" says
## it for a check, which has no phone's browser to ask.
func device() -> String:
	var said: String = str(doors.get("device", ""))
	if said in ["phone", "tablet", "computer"]:
		return said
	return ("tablet" if Phone.wide() else "phone") if Phone.on() else "computer"


## Open a file's line on [param on] ("phone", "tablet" or "computer").
static func open_line(on: String) -> String:
	return str(OPEN_ON.get(on, DOORS[2][3]))


## Put away unanswered: a model opened behind it (File, Open, a file
## dropped, a session's open_model) is what the person came to.
func put_away() -> void:
	if is_open():
		dialog.close(BwDialog.Result.DISMISSED)


## A door pressed: put away, then the door's own call, inside the press (a
## browser opens its file chooser only then).
func _chose(what: String) -> void:
	chosen = what
	var call: Variant = doors.get(what)
	dialog.close(BwDialog.Result.PRIMARY)
	if call is Callable and (call as Callable).is_valid():
		(call as Callable).call()


func _controls() -> StringName:
	var now: Variant = doors.get("controls_now")
	return StringName((now as Callable).call()) if now is Callable and (now as Callable).is_valid() else &"full"


func _say_choice() -> void:
	_choice_said.text = SIMPLE_SAYS if _controls() == &"simple" else FULL_SAYS


## A door: its picture, its name and what it gives, the whole of it one
## button, a card of the theme's. The first, building, has its picture in
## the accent.
func _door(picture: String, title: String, line: String, first: bool, sheet: bool) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"CardButton"
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 72 if sheet else 64)
	button.accessibility_name = title
	button.accessibility_description = line
	button.tooltip_text = line
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	for side: String in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	button.add_child(pad)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	pad.add_child(row)
	var icon := TextureRect.new()
	icon.texture = Icons.icon_for("res://assets/ui/tools/%s.svg" % picture, 24.0, Icons.density(button))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size = Vector2(28, 28)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The pictures are drawn white: tinted the theme's ink, so they read on a
	# light card too (white on white at 390 light), the first door's in the
	# accent.
	icon.self_modulate = BwTokens.colour("accent" if first else "ink_soft", BwTheme.dark)
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	var name_label := Label.new()
	name_label.text = title
	name_label.theme_type_variation = &"PanelTitle"
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(name_label)
	var line_label := Label.new()
	line_label.text = line
	line_label.theme_type_variation = &"PanelNote"
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(line_label)
	# Tall enough for its words where they wrap (a phone, a long language),
	# as they are laid at the door's width: before that a wrapping line is a
	# letter wide and asks for the window's height, so the door follows its
	# words down as well as up.
	var least: float = button.custom_minimum_size.y
	pad.minimum_size_changed.connect(func() -> void:
		var wants: float = maxf(least, pad.get_combined_minimum_size().y)
		if not is_equal_approx(button.custom_minimum_size.y, wants):
			button.custom_minimum_size.y = wants)
	return button


## Its doors, its close and Simple | Full, while it is up.
func controls_by_name() -> Dictionary:
	if not is_open():
		return {}
	# Each door by its name, said here so the counter keeps its press
	# (tools/insights_names.py reads this body): named only where they are
	# made, welcome_guide, welcome_blank and welcome_open were dropped as
	# unknown, so nobody could tell which door a first visit took (funnel).
	var out: Dictionary = {}
	for door: Array in DOORS:
		var key: String = "welcome_" + str(door[0])
		if _buttons.has(key):
			out[key] = _buttons[key]
	out["welcome_close"] = dialog.close_button()
	for button: Button in _choice.buttons():
		out[str(button.name)] = button
	return out
