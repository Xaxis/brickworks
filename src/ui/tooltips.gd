## Tooltips that never take a click meant for what is under them.
##
## Account's "Open in Claude" link had its tooltip open over "Disconnect
## Claude" below it, and the click went to the tooltip, every time
## (oauth_flow, 2026-10-15). A Godot tooltip is a little window of its own,
## embedded in the app's: its mouse_passthrough flag is honoured for input
## but not for which window the pointer is over. The pointer that lands on
## it leaves the button underneath unhovered, and a button that is not
## hovered ignores a press. A plain tooltip does close when the pointer
## enters it, but only at the end of the frame: a move and a click in one
## frame (Playwright's, or a quick hand on the web, where a frame's input
## comes in one batch) still found it there. And a press on a tooltip over
## a dialog or a menu took the window's focus away from it, which closes a
## menu.
##
## So it goes before the window routes the event: every press closes it,
## and so does a pointer moving onto it. Hidden, it is out of the window's
## list at once; freed after.
##
## And the control pressed keeps its tooltip down until the pointer leaves
## it. Pressed, Claude Code says "Copied." under itself, and the pointer
## resting there put its tooltip back up over those words (connect3,
## 2026-10-31).
class_name Tooltips
extends RefCounted


static var _windows: Dictionary = {}
## The control the last press landed on, and its window, while the pointer
## has not left it; 0 when it has. Ids, which go stale with the objects.
static var _pressed: int = 0
static var _pressed_in: int = 0


## For every event [param window] is given, ahead of the window itself.
static func let_clicks_through(window: Window) -> void:
	if _windows.has(window.get_instance_id()):
		return
	_windows[window.get_instance_id()] = true
	window.window_input.connect(func(event: InputEvent) -> void: Tooltips._before(event, window))


static func _before(event: InputEvent, window: Window) -> void:
	var pointer: InputEventMouse = event as InputEventMouse
	var pressed: bool = (event is InputEventMouseButton or event is InputEventScreenTouch) \
		and event.is_pressed()
	if pointer == null and not pressed:
		return
	# What the pointer is over, before this event moves it: on the press,
	# what it lands on; on a move off it, what it left, so it is let go a
	# move later.
	var over: Control = window.gui_get_hovered_control()
	var over_id: int = over.get_instance_id() if over != null else 0
	if pressed:
		_pressed = over_id
		_pressed_in = window.get_instance_id()
	elif window.get_instance_id() == _pressed_in and over_id != _pressed:
		_pressed = 0
	# The window's units, which its embedded windows are placed in: the
	# event comes in the screen's.
	var at: Vector2 = Vector2(-1, -1)
	if pointer != null:
		at = window.get_final_transform().affine_inverse() * pointer.position
	for sub: Window in window.get_embedded_subwindows():
		if not is_tooltip(sub) or not sub.visible:
			continue
		if pressed or Rect2(Vector2(sub.position), Vector2(sub.size)).has_point(at):
			sub.hide()
			sub.queue_free()


## And every tooltip put up in [param window] kept inside it: one longer
## than [constant WIDEST] is laid out as lines that wide, or the window's
## width where that is less. Godot draws a tooltip's text as it is, one
## line a line, where it goes past the window's edge: a technique's ran
## off the window at 1280 (walk256 TQ1).
static func keep_inside(window: Window) -> void:
	var tree: SceneTree = window.get_tree()
	# Not by a finger: a phone's or a tablet's layout puts every tooltip away
	# as it comes (PhoneShell), and one fitted first was drawn twice for
	# nothing, again each time Godot put it up.
	if tree == null or Phone.on() or tree.node_added.is_connected(_added):
		return
	tree.node_added.connect(_added)


## The widest a tooltip's line is, in the window's units, and how far it
## keeps from the window's edges.
const WIDEST := 480.0
const EDGE := 8.0


static func _added(node: Node) -> void:
	if node is Window and is_tooltip(node as Window):
		# Once Godot has sized and placed it, which it does after adding it.
		_fit.call_deferred(node)


static func _fit(popup: Window) -> void:
	if not is_instance_valid(popup) or not popup.is_inside_tree() or not popup.visible:
		return
	# Put away before it is drawn: this runs at the end of the frame it came.
	if _on_pressed():
		popup.hide()
		popup.queue_free()
		return
	var label: Label = null
	for child: Node in popup.get_children():
		if child is Label:
			label = child
			break
	# Placed in the window it is embedded in, the app's, a dialog's too.
	if label == null or not popup.is_embedded():
		return
	var room: Rect2 = popup.get_tree().root.get_visible_rect()
	var widest: float = minf(WIDEST, room.size.x - 2.0 * EDGE - (BwMenu.face_of(popup).size.x - label.size.x))
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var longest: float = 0.0
	# Its words as drawn, in the language in use (Language): German's are longer.
	for line: String in label.atr(label.text).split("\n"):
		longest = maxf(longest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	if longest > widest and widest > 0.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = widest
		# Its lines counted at that width, not at the one it had.
		label.size.x = widest
		popup.size = Vector2i(popup.get_contents_minimum_size().ceil())
	_inside(popup, room)
	# And again whenever it grows: a wrapped label settles its height after
	# its width, and the window grew down past the foot of the screen. Once
	# a tooltip, which is made anew each time it shows.
	popup.size_changed.connect(func() -> void: Tooltips._inside(popup, room))


## [param popup] moved inside [param room], its edges kept clear, and never
## over the pointer: one over it is the pointer's, and Godot takes it away.
## Placed by its face, the panel it draws (BwMenu.face_of): its window
## reaches past that by its shadow's room, and kept inside by the window a
## tooltip at the screen's edge stood its shadow's width further in.
static func _inside(popup: Window, room: Rect2) -> void:
	if not is_instance_valid(popup) or not popup.visible:
		return
	var face: Rect2 = BwMenu.face_of(popup)
	var lip: Vector2 = face.position - Vector2(popup.position)
	var size: Vector2 = face.size
	var at: Vector2 = _clamped(face.position, size, room)
	var pointer: Vector2 = popup.get_tree().root.get_mouse_position()
	# Its whole window kept off the pointer, its shadow's room too: the
	# window is what the pointer comes over.
	var whole: Vector2 = Vector2(popup.size)
	if Rect2(at - lip, whole).grow(2.0).has_point(pointer):
		# Above the pointer, as Godot puts it below; else beside it.
		var above: Vector2 = _clamped(Vector2(at.x, pointer.y - whole.y + lip.y - EDGE * 2.0), size, room)
		var beside: Vector2 = _clamped(Vector2(pointer.x + lip.x + EDGE * 2.0, at.y), size, room)
		if not Rect2(above - lip, whole).grow(2.0).has_point(pointer):
			at = above
		elif not Rect2(beside - lip, whole).grow(2.0).has_point(pointer):
			at = beside
		else:
			at = _clamped(Vector2(pointer.x - whole.x + lip.x - EDGE * 2.0, at.y), size, room)
	var place := Vector2i((at - lip).round())
	if place != popup.position:
		popup.position = place


static func _clamped(at: Vector2, size: Vector2, room: Rect2) -> Vector2:
	return Vector2(
		clampf(at.x, room.position.x + EDGE, maxf(room.position.x + EDGE, room.end.x - size.x - EDGE)),
		clampf(at.y, room.position.y + EDGE, maxf(room.position.y + EDGE, room.end.y - size.y - EDGE)))


## Whether the pointer is still on the control the last press landed on.
static func _on_pressed() -> bool:
	var window: Window = instance_from_id(_pressed_in) as Window if _pressed != 0 else null
	if window == null:
		return false
	var over: Control = window.gui_get_hovered_control()
	return over != null and over.get_instance_id() == _pressed


## Whether [param window] is a tooltip the engine put up.
static func is_tooltip(window: Window) -> bool:
	return window is PopupPanel and (window as PopupPanel).theme_type_variation == &"TooltipPanel"
