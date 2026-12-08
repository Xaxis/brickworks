## The view cube in the corner, and the arrows round it: navigating with
## nothing but a left button.
##
## Asked for by the owner: "there should be a way to use the mouse to move
## and navigate the view and pan and not placing bricks." A trackpad has no
## middle button and a right drag on one is awkward, so the view has to be
## reachable by clicking and dragging things that say what they do, as
## Mecabricks and every CAD program's view cube do.
##
## The cube turns with the view. A click on a face looks at the model from
## that side, on an edge from between the two faces, on a corner from
## between three. A drag on it turns the view. Round it, four arrows turn
## the view a step a click (held, they keep turning; dragged, they follow
## the pointer). Under it: a pad that slides the view (drag it, or click an
## arrow on it), zoom out and in, and fit.
##
## The cube is drawn in 2D, square on: a projected cube is six
## parallelograms, and a second viewport with its own meshes and lights
## would be a great deal of machinery for that.
class_name ViewCube
extends Control

const StudioLook := preload("res://src/ui/studio/studio_look.gd")
const CUBE := 84.0
const TOUCH_CUBE := 116.0
## The row under it: four of the system's small icon buttons (24 at a desk,
## the size scale's chip; 40 for a finger), a gap between each, on one
## panel. They were four 28-unit discs on an 84-unit row, each over the
## next (uxaudit3 item 10: "a blob").
const ROW := 24.0
const TOUCH_ROW := 40.0
const ROW_GAP := 4.0
const ROW_ROOM := 4.0

## The six faces: the direction each looks from (towards the eye) and its
## name. +z is the front: CadCamera's "front" stands at +z.
const FACES: Array[Dictionary] = [
	{"normal": Vector3(0, 0, 1), "name": "FRONT", "u": Vector3(1, 0, 0), "v": Vector3(0, 1, 0)},
	{"normal": Vector3(0, 0, -1), "name": "BACK", "u": Vector3(-1, 0, 0), "v": Vector3(0, 1, 0)},
	{"normal": Vector3(1, 0, 0), "name": "RIGHT", "u": Vector3(0, 0, -1), "v": Vector3(0, 1, 0)},
	{"normal": Vector3(-1, 0, 0), "name": "LEFT", "u": Vector3(0, 0, 1), "v": Vector3(0, 1, 0)},
	{"normal": Vector3(0, 1, 0), "name": "TOP", "u": Vector3(1, 0, 0), "v": Vector3(0, 0, -1)},
	{"normal": Vector3(0, -1, 0), "name": "BOTTOM", "u": Vector3(1, 0, 0), "v": Vector3(0, 0, 1)},
]

## How much of a face, from its edge in, is the edge or the corner rather
## than the face itself.
const RIM := 0.62

var camera: CadCamera
## Fit: the selection, or the whole model.
var fit: Callable = Callable()

var _font: Font
var _hover: Vector3 = Vector3.ZERO
var _pressed_at: Vector2 = Vector2.INF
var _dragged: bool = false
var _arrows: Dictionary = {}     ## name -> NavButton


static func cube_size() -> float:
	return TOUCH_CUBE if DisplayServer.is_touchscreen_available() else CUBE


static func row_size() -> float:
	return TOUCH_ROW if DisplayServer.is_touchscreen_available() else ROW


## The row's width: four buttons, the gaps between, its panel's room.
static func row_wide() -> float:
	return 4.0 * row_size() + 3.0 * ROW_GAP + 2.0 * ROW_ROOM


## The room it takes: the cube, and the row under it.
static func size_for() -> Vector2:
	return Vector2(maxf(cube_size(), row_wide()), cube_size() + 6.0 + row_size() + 2.0 * ROW_ROOM)


## Where the cube's square starts across: centred over the row.
static func cube_left() -> float:
	return (size_for().x - cube_size()) * 0.5


func _ready() -> void:
	custom_minimum_size = size_for()
	size = size_for()
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Pressed, not read: the pointing hand, as its arrows have. It is not a
	# button, so Cursors._point_at passes it by.
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Click a face, an edge or a corner to look from there; drag to turn the view"
	accessibility_name = "View cube"
	Keymap.tell(self, "{view_front}, {view_back}, {view_left}, {view_right}, {view_top}, {view_bottom} and "
		+ "{view_iso} look from the front, back, left, right, top, bottom and a corner", &"accessibility_description")
	_font = ThemeDB.fallback_font
	add_to_group(BwTheme.FOLLOWS)
	var cube: float = cube_size()
	var left: float = cube_left()
	var arrow: float = 16.0 if cube < 100.0 else 22.0
	# Round the cube: turn the view a step left, right, up, down.
	for entry: Array in [["cube_turn_left", Vector2(-1, 0), Vector2(0, (cube - arrow) * 0.5)],
			["cube_turn_right", Vector2(1, 0), Vector2(cube - arrow, (cube - arrow) * 0.5)],
			["cube_turn_up", Vector2(0, 1), Vector2((cube - arrow) * 0.5, 0)],
			["cube_turn_down", Vector2(0, -1), Vector2((cube - arrow) * 0.5, cube - arrow)]]:
		var made := NavButton.new()
		made.camera = camera
		made.kind = "turn"
		made.way = entry[1]
		made.position = entry[2] + Vector2(left, 0.0)
		made.size = Vector2(arrow, arrow)
		var towards: String = {"cube_turn_left": "left", "cube_turn_right": "right",
			"cube_turn_up": "up", "cube_turn_down": "down"}[entry[0]]
		made.tooltip_text = "Turn the view %s — click for a step, hold to keep turning, or drag" \
			% towards
		made.accessibility_name = "Turn the view %s" % towards
		add_child(made)
		_arrows[entry[0]] = made
	# Under it: slide, zoom out, zoom in, fit, on their panel (drawn here).
	var row: float = row_size()
	var row_left: float = (size_for().x - row_wide()) * 0.5 + ROW_ROOM
	var kinds: Array = [["cube_pan", "pan", "Slide the view — drag this, or click one of its arrows",
			"Slide the view: {nudge_forward}, {nudge_left}, {nudge_back} and {nudge_right}"],
		["cube_zoom_out", "zoom_out", "Zoom out — click, hold, or drag up and down", "Zoom out, {zoom_out}"],
		["cube_zoom_in", "zoom_in", "Zoom in — click, hold, or drag up and down", "Zoom in, {zoom_in}"],
		["cube_fit", "fit", "Fit the selection, or the whole model   {fit}", "Fit, {fit}"]]
	for n: int in kinds.size():
		var made := NavButton.new()
		made.camera = camera
		made.kind = kinds[n][1]
		made.fit = func() -> void:
			if fit.is_valid():
				fit.call()
		made.position = Vector2(row_left + n * (row + ROW_GAP), cube + 6.0 + ROW_ROOM)
		made.size = Vector2(row, row)
		Keymap.tell(made, kinds[n][2])
		Keymap.tell(made, kinds[n][3], &"accessibility_name")
		add_child(made)
		_arrows[kinds[n][0]] = made
	set_process(true)


## The way the camera faced when this was last drawn.
var _drawn_facing: Basis = Basis()


func _process(_delta: float) -> void:
	# Redrawn whenever the camera turned, because it follows the camera,
	# which eases. Not every frame: a redraw is a frame drawn (IdleDraw).
	if camera == null:
		return
	var facing: Basis = camera.global_transform.basis
	if facing != _drawn_facing:
		_drawn_facing = facing
		queue_redraw()
	else:
		# Asleep while the camera is still (Wake): a turn is drawn, and a
		# drawn frame wakes it.
		Wake.rest(self)


## What the page is told is here, for a browser check to press: the cube,
## each face that faces the viewer, and the buttons round it.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for name: String in _arrows:
		out[name] = _arrows[name]
	return out


## Where on the page each visible face's middle is, for the same check.
func face_points() -> Dictionary:
	var out: Dictionary = {}
	for face: Dictionary in FACES:
		var seen: Vector3 = _seen(face["normal"])
		if seen.z > 0.3:
			out["cube_" + str(face["name"]).to_lower()] = global_position + _to_screen(face["normal"])
	return out


# -- the cube ------------------------------------------------------------------


## A world direction in the view's space: x right, y up, z towards the eye.
func _seen(world: Vector3) -> Vector3:
	if camera == null:
		return world
	return camera.global_transform.basis.orthonormalized().transposed() * world


func _half() -> float:
	return cube_size() * 0.25


## A point of the unit cube (each axis -1 to 1) on this control.
func _to_screen(point: Vector3) -> Vector2:
	var seen: Vector3 = _seen(point)
	return Vector2(cube_left() + cube_size() * 0.5, cube_size() * 0.5) + Vector2(seen.x, -seen.y) * _half()


## Light or dark changed (BwTheme.set_dark): the row's panel and its
## buttons drawn in the theme of now.
func retheme() -> void:
	queue_redraw()
	for child: Node in get_children():
		(child as CanvasItem).queue_redraw()


func _draw() -> void:
	# The row's panel: the system's bar that floats over the view
	# (FloatingBar), the four buttons on it.
	var row_box := Rect2(Vector2((size.x - row_wide()) * 0.5, cube_size() + 6.0),
		Vector2(row_wide(), row_size() + 2.0 * ROW_ROOM))
	draw_style_box(BwTheme.theme().get_stylebox(&"panel", &"FloatingBar"), row_box)
	if camera == null:
		return
	var middle := Vector2(cube_left() + cube_size() * 0.5, cube_size() * 0.5)
	draw_circle(middle, cube_size() * 0.5 - 1.0, Color(0.11, 0.12, 0.14, 0.55))
	var faces: Array = FACES.duplicate()
	faces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _seen(a["normal"]).z < _seen(b["normal"]).z)
	for face: Dictionary in faces:
		var facing: float = _seen(face["normal"]).z
		if facing <= 0.02:
			continue
		var n: Vector3 = face["normal"]
		var u: Vector3 = face["u"]
		var v: Vector3 = face["v"]
		var corners := PackedVector2Array([_to_screen(n - u - v), _to_screen(n + u - v),
			_to_screen(n + u + v), _to_screen(n - u + v)])
		var lit: bool = _hover == n
		var shade := Color(0.80, 0.83, 0.88).darkened(0.55 - 0.45 * facing)
		if lit:
			shade = Color(0.36, 0.6, 1.0)
		draw_colored_polygon(corners, shade)
		var outline := corners.duplicate()
		outline.append(corners[0])
		draw_polyline(outline, Color(0.08, 0.09, 0.11, 0.9), 1.2, true)
		if facing > 0.35:
			# In the interface's language (Language), smaller where its word
			# is wider than the face: IZQUIERDA.
			var words: String = atr(face["name"])
			var points: int = 9 if cube_size() < 100.0 else 12
			var wide: float = _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
			var across: float = (corners[1] - corners[0]).length() * 0.9
			while wide > across and points > 6:
				points -= 1
				wide = _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
			draw_string(_font, _to_screen(n) + Vector2(-wide * 0.5, points * 0.35), words,
				HORIZONTAL_ALIGNMENT_LEFT, -1, points,
				Color(1, 1, 1, facing) if lit else Color(0.08, 0.09, 0.11, facing))
	# An edge or a corner under the pointer: a dot where it is.
	if _hover != Vector3.ZERO and _hover.abs().x + _hover.abs().y + _hover.abs().z > 1.5:
		draw_circle(_to_screen(_hover), 4.5, Color(0.36, 0.6, 1.0))


## The face, edge or corner under a point, as the direction to look from:
## a face's normal, or the sum of two or three of them. Zero for none.
func _region(at: Vector2) -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var best_facing: float = 0.0
	for face: Dictionary in FACES:
		var facing: float = _seen(face["normal"]).z
		if facing <= 0.02:
			continue
		var n: Vector3 = face["normal"]
		var u: Vector3 = face["u"]
		var v: Vector3 = face["v"]
		# The face is a parallelogram: its middle plus a*U + b*V on the
		# screen. Solve for a and b.
		var origin: Vector2 = _to_screen(n)
		var across: Vector2 = _to_screen(n + u) - origin
		var up: Vector2 = _to_screen(n + v) - origin
		var det: float = across.x * up.y - across.y * up.x
		if absf(det) < 0.0001:
			continue
		var d: Vector2 = at - origin
		var a: float = (d.x * up.y - d.y * up.x) / det
		var b: float = (across.x * d.y - across.y * d.x) / det
		if absf(a) > 1.0 or absf(b) > 1.0 or facing < best_facing:
			continue
		best_facing = facing
		best = n
		if absf(a) > RIM:
			best += u * signf(a)
		if absf(b) > RIM:
			best += v * signf(b)
	return best


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if _pressed_at != Vector2.INF and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			if _dragged or motion.position.distance_to(_pressed_at) > 4.0:
				_dragged = true
				if camera != null:
					camera.turn_by_drag(motion.relative)
				accept_event()
				return
		var was: Vector3 = _hover
		_hover = _region(motion.position)
		if was != _hover:
			queue_redraw()
		return
	if not (event is InputEventMouseButton):
		return
	var button: InputEventMouseButton = event
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if button.pressed:
		_pressed_at = button.position
		_dragged = false
		return
	var was_drag: bool = _dragged
	_pressed_at = Vector2.INF
	_dragged = false
	if was_drag or camera == null:
		return
	var from: Vector3 = _region(button.position)
	if from != Vector3.ZERO:
		camera.look_from(from)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover != Vector3.ZERO:
		_hover = Vector3.ZERO
		queue_redraw()
	elif what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()
	elif what == NOTIFICATION_ACCESSIBILITY_UPDATE:
		# The view's own controls, as a screen reader finds them in the view:
		# a plain Control is a container AccessKit passes by, its name
		# unheard, so the view had nothing in it to reach (a11ytree).
		AccessibilityServer.update_set_role(get_accessibility_element(), AccessibilityServer.ROLE_PANEL)


## One of the buttons round the cube: turn, slide, zoom or fit. A click is a
## step; held, it keeps going; dragged, it follows the pointer.
class NavButton extends Control:
	var camera: CadCamera
	var kind: String = "turn"      ## turn, pan, zoom_in, zoom_out, fit
	var way: Vector2 = Vector2.ZERO
	var fit: Callable = Callable()

	const HOLD_MS := 280
	const PressHold := preload("res://src/ui/press_hold.gd")
	var _down_at: int = -1
	## How long the button has been held down: a click is quick by what the
	## frames saw (PressHold), not by the clock, so neither a slow frame
	## between the press and the release nor the press's own frame is a hold.
	var _hold := PressHold.new()
	var _pressed_at: Vector2 = Vector2.ZERO
	var _dragged: bool = false
	var _hover: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		# Tab and the arrows reach the ones a key press can do: a step of a
		# turn or a zoom, and fit. The pad slides by a drag, which W, A, S
		# and D do from the keyboard.
		if kind != "pan":
			FocusGuard.by_keyboard(self)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
		mouse_entered.connect(func() -> void:
			_hover = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			_hover = false
			queue_redraw())

	func _notification(what: int) -> void:
		if what != NOTIFICATION_ACCESSIBILITY_UPDATE:
			return
		# A button to a screen reader, pressed as Return presses it; the pad,
		# slid by a drag, the words that say its keys.
		var element: RID = get_accessibility_element()
		if kind == "pan":
			# Text is read by its value, as a Label's is.
			AccessibilityServer.update_set_role(element, AccessibilityServer.ROLE_STATIC_TEXT)
			AccessibilityServer.update_set_value(element, atr(accessibility_name))
			return
		AccessibilityServer.update_set_role(element, AccessibilityServer.ROLE_BUTTON)
		AccessibilityServer.update_add_action(element, AccessibilityServer.ACTION_CLICK, _pressed_by_reader)

	func _pressed_by_reader(_data: Variant) -> void:
		_step(Vector2.ZERO)

	func _process(delta: float) -> void:
		# Held without moving: keep going, at the keys' rate.
		if _down_at < 0 or _dragged or camera == null:
			return
		_hold.saw()
		if _hold.held_ms() < HOLD_MS:
			return
		match kind:
			"turn":
				camera.key_hold(delta, 0, way, Vector2.ZERO)
			"zoom_in":
				camera.key_hold(delta, 1, Vector2.ZERO, Vector2.ZERO)
			"zoom_out":
				camera.key_hold(delta, -1, Vector2.ZERO, Vector2.ZERO)

	func _gui_input(event: InputEvent) -> void:
		# Return or the space bar, with the keys here: a click's step.
		if event.is_action_pressed("ui_accept", false, true):
			accept_event()
			_step(Vector2.ZERO)
			return
		if event is InputEventMouseMotion:
			var motion: InputEventMouseMotion = event
			if _down_at < 0 or (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
				return
			if not _dragged and motion.position.distance_to(_pressed_at) <= 4.0:
				return
			_dragged = true
			accept_event()
			if camera == null:
				return
			match kind:
				"turn":
					camera.turn_by_drag(motion.relative)
				"pan":
					camera.slide_by_drag(motion.relative)
				"zoom_in", "zoom_out":
					camera.zoom_by_drag(motion.relative.y)
			return
		if not (event is InputEventMouseButton):
			return
		var button: InputEventMouseButton = event
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		accept_event()
		if button.pressed:
			_down_at = Time.get_ticks_msec()
			_hold.start()
			_pressed_at = button.position
			_dragged = false
			queue_redraw()
			return
		var quick: bool = _hold.held_ms() < HOLD_MS
		var was_drag: bool = _dragged
		_down_at = -1
		_dragged = false
		queue_redraw()
		if was_drag or not quick:
			return
		_step(button.position - size * 0.5)

	## One click's worth: [param from_middle] is where on the pad it was.
	func _step(from_middle: Vector2) -> void:
		if camera == null:
			return
		match kind:
			"turn":
				camera.key_turn(way)
			"zoom_in":
				camera.key_zoom(1)
			"zoom_out":
				camera.key_zoom(-1)
			"pan":
				# The arrow of the pad that was clicked: the way from its
				# middle to the click, to the nearest of four.
				var step := Vector2(signf(from_middle.x), 0.0) \
					if absf(from_middle.x) >= absf(from_middle.y) \
					else Vector2(0.0, -signf(from_middle.y))
				camera.key_slide(step)
			"fit":
				if fit.is_valid():
					fit.call()

	## The row's buttons' pictures: the tool bar's Pan and Fit, the line set's
	## zooms.
	const PICTURES: Dictionary = {"pan": "pan", "fit": "fit"}

	func _draw() -> void:
		var middle: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5
		var down: bool = _down_at >= 0
		if kind != "turn":
			# The system's small icon button (IconButton): no face at rest,
			# the line's fill under the pointer, the strong line's pressed,
			# its picture in the theme's icon ink.
			var theme: Theme = BwTheme.theme()
			var state: StringName = &"pressed" if down else &"hover" if _hover else &"normal"
			draw_style_box(theme.get_stylebox(state, &"IconButton"), Rect2(Vector2.ZERO, size))
			var tint: Color = theme.get_color(&"icon_hover_color" if _hover or down else &"icon_normal_color",
				&"IconButton")
			var tall: float = 16.0 if size.x < 32.0 else 20.0
			var picture: Texture2D = StudioLook.icon(PICTURES[kind], tall, self) if PICTURES.has(kind) \
				else theme.get_icon(StringName(kind), &"BwLineIcons")
			if picture != null:
				draw_texture_rect(picture, Rect2(middle - Vector2(tall, tall) * 0.5, Vector2(tall, tall)), false,
					tint)
			if has_focus(true):
				draw_style_box(theme.get_stylebox(&"focus", &"IconButton"), Rect2(Vector2.ZERO, size))
			return
		# A turn arrow: a triangle pointing the way it turns the view.
		var ink := Color(0.89, 0.9, 0.93) if not _hover else Color(0.56, 0.74, 1.0)
		var tip: Vector2 = middle + Vector2(way.x, -way.y) * r * 0.8
		var side := Vector2(-way.y, -way.x) * r * 0.6
		var back: Vector2 = middle - Vector2(way.x, -way.y) * r * 0.35
		var shade := ink if not down else Color(0.36, 0.6, 1.0)
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), shade)
		# The ring Tab and the arrows bring, as the toolbar's buttons have.
		if has_focus(true):
			draw_arc(middle, r + 1.0, 0.0, TAU, 32, Look.ACCENT, 2.0, true)
