## A press heard and its work going (docs/APP_DESIGN_SYSTEM.md "Loading"): a
## ring turning inside the button that was pressed, before its words, which
## stay as they were; the button busy, so it cannot be pressed twice. Only
## ever inside its button, never floating over a surface.
##
##   BwSpinner.busy(send, true)      # "Email me a code" with a ring before it
##   var got := await account.send_code(...)
##   BwSpinner.busy(send, false)
##
## The button keeps its look while it is busy (not the faded disabled one: it
## is working, not unavailable), and its size where the ring has room beside
## the words; where it has not, it widens both ways by the ring's room, so the
## words stay where they were. Still under Reduce motion.
class_name BwSpinner
extends Control

## The ring's turn, in seconds (the site's .spinner).
const TURN := 0.8
## The ring's size against the words' height, and the room after it.
const RING := 0.85
const GAP := 6.0

var _button: Button
var _angle: float = 0.0


## [param button] busy with a ring before its words ([param on]), or back as
## it was. Busy twice is busy once.
static func busy(button: Button, on: bool) -> void:
	if button == null:
		return
	var ring: BwSpinner = button.get_node_or_null(^"BwSpinner") as BwSpinner
	if on == (ring != null):
		return
	if on:
		button.set_meta(&"bw_busy_was", [button.disabled, button.custom_minimum_size,
			button.mouse_default_cursor_shape])
		# Its own look kept while it cannot be pressed.
		for state: StringName in [&"disabled"]:
			button.add_theme_stylebox_override(state, button.get_theme_stylebox(&"normal"))
		button.add_theme_color_override(&"font_disabled_color", button.get_theme_color(&"font_color"))
		button.add_theme_color_override(&"icon_disabled_color", button.get_theme_color(&"icon_normal_color"))
		button.disabled = true
		button.mouse_default_cursor_shape = Control.CURSOR_BUSY
		ring = BwSpinner.new()
		ring.name = "BwSpinner"
		ring._button = button
		button.add_child(ring)
		ring._place()
		# Placed again as the button is laid out or its words change.
		button.resized.connect(ring._place)
		button.draw.connect(ring._place)
		return
	var was: Array = button.get_meta(&"bw_busy_was", [false, button.custom_minimum_size,
		button.mouse_default_cursor_shape])
	button.remove_meta(&"bw_busy_was")
	button.remove_theme_stylebox_override(&"disabled")
	button.remove_theme_color_override(&"font_disabled_color")
	button.remove_theme_color_override(&"icon_disabled_color")
	button.disabled = bool(was[0])
	button.custom_minimum_size = was[1]
	button.mouse_default_cursor_shape = was[2]
	button.resized.disconnect(ring._place)
	button.draw.disconnect(ring._place)
	button.remove_child(ring)
	ring.queue_free()


## Whether [param button] is busy now.
static func is_busy(button: Button) -> bool:
	return button != null and button.get_node_or_null(^"BwSpinner") != null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	set_process(not BwTheme.reduce_motion())


func _process(delta: float) -> void:
	_angle = fmod(_angle + delta * TAU / TURN, TAU)
	queue_redraw()


## Before the words, in the middle of the button's height; the button widened
## both ways where the room left of its words is too little for the ring.
func _place() -> void:
	if _button == null:
		return
	var font: Font = _button.get_theme_font(&"font")
	var font_size: int = _button.get_theme_font_size(&"font_size")
	var words: float = font.get_string_size(_button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var across: float = roundf(font.get_height(font_size) * RING)
	var face: StyleBox = _button.get_theme_stylebox(&"normal")
	var margin: float = face.get_margin(SIDE_LEFT) if face != null else 0.0
	var wanted: float = across + GAP
	var room: float = (_button.size.x - words) * 0.5 - margin
	if room < wanted and not _button.text.is_empty():
		var grow: float = ceilf((wanted - room) * 2.0)
		var least: Vector2 = _button.custom_minimum_size
		_button.custom_minimum_size = Vector2(maxf(least.x, _button.size.x + grow), least.y)
		room += grow * 0.5
	var left: float = (_button.size.x - words) * 0.5 - wanted if not _button.text.is_empty() \
		else (_button.size.x - across) * 0.5
	position = Vector2(roundf(left), roundf((_button.size.y - across) * 0.5))
	size = Vector2(across, across)
	queue_redraw()


func _draw() -> void:
	if _button == null:
		return
	var colour: Color = _button.get_theme_color(&"font_color")
	var middle: Vector2 = size * 0.5
	var width: float = maxf(1.5, size.x * 0.13)
	var radius: float = size.x * 0.5 - width * 0.5
	draw_arc(middle, radius, 0.0, TAU, 32, Color(colour, 0.25), width, true)
	draw_arc(middle, radius, _angle, _angle + TAU * 0.7, 24, colour, width, true)
