## The radial menu: the most used commands for what is under the hand, in a
## ring round the pointer (docs/NEXTGEN.md 2 and 3b). The menus stay the
## full index of every command; this is a shortcut on top of them, as
## Maya's marking menus and Blender's pies are.
##
##   var ring: BwRadialMenu = BwRadialMenu.make(viewport)
##   ring.press(at, BwRadialMenu.By.MOUSE, func() -> Array: return items)
##   ring.chosen.connect(func(id: String) -> void: ...)
##
## A press held still is the menu's: [constant ARM_MS] in, the view no
## longer turns with it ([signal armed]); at [constant SHOW_MS] the ring is
## drawn round where the press began, in that frame. Moving toward an item
## lights it and letting go chooses it; let go in the hole in the middle,
## or Escape, and nothing is done. A button let go where it was pressed
## before the ring shows is a plain click, left to whoever has clicks (the
## full menu on a part). A quick flick out of the hole after the arm and
## before the ring shows chooses by its way alone, the ring never drawn (a
## mark). An item with a chevron opens a second ring: rest on it, or carry
## on out past it; let go on it at once and its own choice is made
## ([member Item.then]).
##
## Fixed places: an item's way ([member Item.dir]) is its own, and an empty
## way is left empty, so a command is always where the hand learnt it.
##
## A finger: bigger items, slide and lift, a tick on the haptics where the
## platform has them; lifted without leaving the hole the ring stays up for
## a tap. Keys: opened by [method open_by_key] it stays up; the arrows step
## round toward their way, 1 to 8 choose clockwise from the top, the
## keypad's digits by the compass they stand in, Tab goes round, Return
## chooses, Backspace goes back a ring and Escape closes. Held while the
## pointer aims, the key chooses as it is let go. A screen reader hears a
## menu of named items (AccessKit's menu and menu item roles), each focused
## as the keys light it.
##
## Its look is the theme's type RadialMenu (ui/theme/, BwTokens); it opens
## and closes within BwTokens.MOTION's quick, and at once under reduced
## motion.
class_name BwRadialMenu
extends CanvasLayer

## An item was chosen: its [member Item.id].
signal chosen(id: String)
## Put away with nothing chosen.
signal cancelled
## The item lit changed: its id, "" for none. For a live preview.
signal hovered(id: String)
## The press is the menu's from now: whoever turns the view or takes the
## part under a finger lets it go.
signal armed
## A chosen item that cannot run now: its id, for the reason to be said.
signal refused(id: String)

const SCENE_PATH := "res://ui/components/bw_radial_menu.tscn"
const THEME_TYPE := &"RadialMenu"

## The eight ways, clockwise from the top: an item's [member Item.dir].
const DIRS: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

enum By { MOUSE, TOUCH, KEY }

## How long a press must be held still, ms, by [enum By]: to be the menu's,
## and for the ring to be drawn. Between the two a flick chooses unseen.
const ARM_MS: Array[int] = [110, 260, 0]
const SHOW_MS: Array[int] = [230, 420, 0]
## How far a press may wander before it is the view's drag: the camera's
## own (CadCamera.DRAG_SLOP for a button, TAP_SLOP for a finger).
const SLOP: Array[float] = [4.0, 14.0, 0.0]
## A mark: out of the hole and let go within this, at least this far.
const MARK_MS := 220
const FLICK_PX: Array[float] = [26.0, 40.0, 26.0]
## Resting on an item with a second ring opens it.
const SUB_DWELL_MS := 400
## Round the point a press began nothing is lit until the pointer has left
## it once: a ring moved in from the window's edge has its hole elsewhere.
const DEAD := 10.0

## One item of a ring.
class Item extends RefCounted:
	var id: String = ""
	## Its words on the ring: one or two short words.
	var words: String = ""
	## Its whole name, for a screen reader and the line under the ring.
	var name: String = ""
	## Its key, as the menus write it; "" for none.
	var key: String = ""
	var icon: Texture2D
	## A colour's swatch in place of an icon and words; alpha 0 for none.
	var swatch: Color = Color(0, 0, 0, 0)
	## Its way: an index of [constant DIRS].
	var dir: int = 0
	var enabled: bool = true
	## -1 not a setting, 0 off, 1 on.
	var ticked: int = -1
	## The ring it opens, made as it opens: () -> Array of Item. Not valid for
	## an item that is chosen.
	var sub: Callable = Callable()
	## What letting go on it before its ring opens chooses; "" opens it.
	var then: String = ""

	func opens() -> bool:
		return sub.is_valid()


enum Phase { IDLE, PRESSED, ARMED, OPEN, CLOSING }

var phase: Phase = Phase.IDLE
var by: By = By.MOUSE
## The button, finger index or key held: what letting go of ends it.
var held: int = MOUSE_BUTTON_RIGHT
## A ring that stays up when the hand lets go, chosen from by a click, a
## tap or a key.
var sticky: bool = false
## What the ring is for, said to a screen reader: "2 x 4 Brick".
var title: String = ""
## Where the ring is kept inside, in the window's units: the view it opens
## over, clear of the bars round it. The whole window when not set.
var room := Rect2()
## How long the finger of index [code]held[/code] was down by its own clock,
## ms, once it has lifted (the page's times: Main.touch_held_ms), -1 when not
## known. A loaded page hands a press and its lift over in one frame, so the
## frames never see the hold: held that long, the lift is the one a finger
## makes between the arm and the ring, and the ring comes up for a tap
## (walk5 F1, appwalk3 F6: holds of a second did nothing 2 times in 3).
var finger_held: Callable = Callable()

var _source: Callable
var _hole_source: Callable
var _press_at := Vector2.ZERO
var _press_ms: int = 0
var _press_frame: int = 0
var _travel: float = 0.0
var _pointer := Vector2.ZERO
var _items: Array = []
## The rings a second ring opened from: [items, centre, hole, lit].
var _stack: Array = []
var _centre := Vector2.ZERO
var _hole: float = 0.0
var _active: int = -1
var _shown: bool = false
var _out_ms: int = -1
var _left_dead: bool = false
var _left_hole: bool = false
var _lit_ms: int = 0
var _open_t: float = 0.0
var _focus_before: Control
## Where each item of the ring up is drawn, round its middle: Rect2, the
## icon's middle in the window, and which side its words run (1 right, -1
## left).
var _rects: Array[Rect2] = []
var _anchors: Array[Vector2] = []
var _sides: Array[int] = []
var _reach: float = 0.0
var _nodes: Array[Control] = []
var _shown_ms: int = -1
## A mouse button whose next release is the ring's, whatever comes first:
## the click that chose from a ring that stayed up. -1 none.
var _eat_release: int = -1
## A finger's ring ended: the mouse events emulation raises from it are the
## ring's until the click it raises is let go.
var _eat_emulated: bool = false
var _ring: Ring11y
## Over the ring at rest, the item lit (_draw_lit): a move of the pointer
## draws this alone again, one item and a line, not all eight.
var _lit_layer: Control
## Each item's words shaped (TextLine), and the line under the ring for the
## item lit ([member _hint_for]): its name, and its key.
var _lines: Array[TextLine] = []
var _hint_for: int = -1
var _hint_name := TextLine.new()
var _hint_key := TextLine.new()
var _face := StyleBoxFlat.new()
var _tag := StyleBoxFlat.new()
## The longest one drawing of the ring took since it last showed, µs: what
## a check reads of its own cost.
var cost_usec: int = 0


## A ring for [param viewport], made once and kept by whoever mounts it.
static func make(viewport: Viewport) -> BwRadialMenu:
	var made: BwRadialMenu = (load(SCENE_PATH) as PackedScene).instantiate() as BwRadialMenu
	viewport.add_child(made)
	return made


func _ready() -> void:
	add_to_group(BwTheme.FOLLOWS)
	layer = BwTheme.OVERLAY_LAYER + 2
	_ring = Ring11y.new()
	_ring.name = "Ring"
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.focus_mode = Control.FOCUS_ALL
	_ring.theme_type_variation = THEME_TYPE
	_ring.theme = BwTheme.theme()
	_ring.visible = false
	_ring.draw.connect(_draw_ring)
	add_child(_ring)
	_lit_layer = Control.new()
	_lit_layer.name = "Lit"
	_lit_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lit_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lit_layer.draw.connect(_draw_lit)
	_ring.add_child(_lit_layer)
	set_process(false)


## Light or dark changed for everything at once (BwTheme.set_dark).
func retheme() -> void:
	restyle()


## The theme of the moment again (BwTheme.dark changed): light or dark.
func restyle() -> void:
	_ring.theme = BwTheme.theme()
	_redraw()


## The ring at rest and the item lit, both drawn again: a new ring, a theme.
func _redraw() -> void:
	_ring.queue_redraw()
	_lit_layer.queue_redraw()


## Armed or drawn: the pointer and the keys are the ring's.
func is_open() -> bool:
	return phase == Phase.OPEN or phase == Phase.ARMED


## Its items while it is drawn, by "ring_" and the item's id, each where it is
## drawn (its screen reader's node): what a browser check taps. A finger held
## on a part opens the ring, More on it the part's whole sheet; drawn, not
## made of buttons, the ring was never told the page, and the phone and
## tablet checks found no actions at all (rel-m385).
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	if phase != Phase.OPEN:
		return out
	for n: int in mini(_nodes.size(), _items.size()):
		if is_instance_valid(_nodes[n]):
			out["ring_" + (_items[n] as Item).id] = _nodes[n]
	return out


## Whether the ring is drawn now.
func is_shown() -> bool:
	return _shown and phase == Phase.OPEN


## A press began at [param at] (the window's units) by a button or a finger
## ([param button]: its index or the finger's): watched, and the menu's if
## held still. [param source] makes the ring's items as it arms; given the
## point, [param hole_source] says how big the hole is: what is under the
## pointer, so the ring never covers it.
func press(at: Vector2, how: By, source: Callable, hole_source: Callable = Callable(),
		button: int = MOUSE_BUTTON_RIGHT) -> void:
	if is_open():
		return
	_reset()
	by = how
	held = button
	_source = source
	_hole_source = hole_source
	_press_at = at
	_pointer = at
	_press_ms = Time.get_ticks_msec()
	_press_frame = Engine.get_process_frames()
	phase = Phase.PRESSED
	set_process(true)


## Up at once at [param at] for the keys (the pointer over the view, or the
## selection's middle), held by [param key]: it stays up when the key is
## tapped, and chooses what the pointer aims at when it is held and let go.
func open_by_key(at: Vector2, source: Callable, hole_source: Callable = Callable(),
		key: int = KEY_MENU) -> void:
	if phase == Phase.OPEN:
		return
	_reset()
	by = By.KEY
	held = key
	_source = source
	_hole_source = hole_source
	_press_at = at
	_pointer = at
	_press_ms = Time.get_ticks_msec()
	_press_frame = Engine.get_process_frames()
	_focus_before = get_viewport().gui_get_focus_owner()
	_arm()
	if phase != Phase.ARMED:
		return
	_show()
	_ring.grab_focus()
	set_process(true)


## Put away, with nothing chosen. [param handed_back]: the press was the
## app's all along (a finger that took a part, on a page too slow for the
## ring's own watch to see it move, Main._radial_armed), so what that hand
## does next is the app's: its moves and its lift are not eaten as a ring's
## ended by a key are.
func cancel(handed_back: bool = false) -> void:
	if phase == Phase.IDLE or phase == Phase.CLOSING:
		return
	var was: Phase = phase
	_close(handed_back)
	if was != Phase.PRESSED:
		cancelled.emit()


## What a probe or a check reads: the phase, whether drawn, the ring's
## items, which is lit, and where.
func state() -> Dictionary:
	var items: Array = []
	for n: int in _items.size():
		var item: Item = _items[n]
		items.append({"id": item.id, "dir": DIRS[item.dir], "enabled": item.enabled,
			"opens": item.opens(), "then": item.then, "words": item.words, "name": item.name,
			"key": item.key, "at": _anchors[n] if n < _anchors.size() else Vector2(-1, -1)})
	return {"phase": Phase.keys()[phase], "shown": is_shown(), "items": items,
		"lit": (_items[_active] as Item).id if _active >= 0 else "", "centre": _centre,
		"hole": _hole, "sticky": sticky, "depth": _stack.size(), "by": By.keys()[by],
		"press_ms": _press_ms, "shown_ms": _shown_ms, "reach": _reach}


## Where the item [param id] of the ring up is drawn, in the window's units:
## the middle of its icon. Vector2(-1, -1) when it is not up.
func item_point(id: String) -> Vector2:
	for n: int in _items.size():
		if (_items[n] as Item).id == id and n < _anchors.size():
			return _anchors[n]
	return Vector2(-1, -1)


func _reset() -> void:
	sticky = false
	_items = []
	_stack = []
	_active = -1
	_shown = false
	_out_ms = -1
	_left_dead = false
	_left_hole = false
	_travel = 0.0
	_open_t = 0.0
	_shown_ms = -1
	_rects = []
	_anchors = []
	_sides = []
	_clear_nodes()


func _process(delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	match phase:
		Phase.PRESSED:
			# The frame that handled the press is no hold (PressHold): on a
			# slow page a press and its drag a frame apart read as held.
			if Engine.get_process_frames() == _press_frame:
				return
			if now - _press_ms >= ARM_MS[by]:
				_arm()
		Phase.ARMED:
			if _out_ms < 0 and now - _press_ms >= SHOW_MS[by]:
				_show()
			elif _out_ms >= 0 and now - _out_ms >= MARK_MS:
				# Out of the hole and still held: no flick, so show what
				# letting go would choose.
				_show()
		Phase.OPEN:
			var dur: float = BwTheme.duration("quick")
			if _open_t < 1.0:
				_open_t = 1.0 if dur <= 0.0 else minf(1.0, _open_t + delta / dur)
				_apply_open()
			if _active >= 0 and not sticky and now - _lit_ms >= SUB_DWELL_MS:
				var item: Item = _items[_active]
				if item.opens() and item.enabled:
					_open_sub(_active)
		Phase.CLOSING:
			var dur: float = BwTheme.duration("quick")
			_open_t = 0.0 if dur <= 0.0 else maxf(0.0, _open_t - delta / dur)
			_apply_open()
			if _open_t <= 0.0:
				_ring.visible = false
				phase = Phase.IDLE
				set_process(false)
		_:
			set_process(false)


func _arm() -> void:
	var items: Variant = _source.call() if _source.is_valid() else []
	if not items is Array or (items as Array).is_empty():
		phase = Phase.IDLE
		set_process(false)
		return
	_items = items
	_hole = float(_hole_source.call(_press_at)) if _hole_source.is_valid() else 0.0
	phase = Phase.ARMED
	armed.emit()


func _show() -> void:
	phase = Phase.OPEN
	_shown = true
	_shown_ms = Time.get_ticks_msec()
	cost_usec = 0
	_open_t = 0.0 if BwTheme.duration("quick") > 0.0 else 1.0
	_lay_out(_press_at)
	_apply_open()
	_ring.visible = true
	_redraw()
	_haptic()
	_light(_hit(_pointer))


# -- input ------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	# What the ring ended leaves: the button it was held by, let go after
	# Escape or a key chose, would be a right click (the part's menu); the
	# clicks a finger's emulation raises after it, a click on the model.
	if _eat_release >= 0 and event is InputEventMouseButton \
			and not (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == _eat_release:
		_eat_release = -1
		get_viewport().set_input_as_handled()
		return
	if _eat_emulated and event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION \
			and phase != Phase.ARMED and phase != Phase.OPEN:
		get_viewport().set_input_as_handled()
		if event is InputEventMouseButton and not (event as InputEventMouseButton).pressed:
			_eat_emulated = false
		return
	if phase == Phase.IDLE or phase == Phase.CLOSING:
		return
	if phase == Phase.PRESSED:
		_watch(event)
		return
	# Armed or up: the pointer and the keys are the ring's.
	if event is InputEventKey:
		if _key(event as InputEventKey):
			get_viewport().set_input_as_handled()
		return
	var at: Variant = _point_of(event)
	if at == null:
		return
	_pointer = at
	# A button let go where it went down before the ring showed is a plain
	# click, its own: Studio's menu on a part.
	if phase == Phase.ARMED and by == By.MOUSE and _lets_go(event) and _out_ms < 0:
		_close()
		return
	# A finger's lift goes on to the app as well, which counts its fingers by
	# it (Main._input; CadCamera let go of it as the ring armed).
	var lift: bool = event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed
	if not lift:
		get_viewport().set_input_as_handled()
	if _moves(event):
		_moved()
	elif _lets_go(event):
		_let_go()
	elif _presses(event) and sticky:
		var button := event as InputEventMouseButton
		if button != null:
			_eat_release = button.button_index
		_click()


## Before the arm: a press that travels is the view's, one let go is a
## click, and another button is something else: each left to whoever has it.
func _watch(event: InputEvent) -> void:
	var at: Variant = _point_of(event)
	if at == null:
		return
	if _moves(event):
		_travel = maxf(_travel, (at as Vector2).distance_to(_press_at))
		if _travel > SLOP[by]:
			_close()
	elif _lets_go(event) and by == By.TOUCH and finger_held.is_valid() \
			and int(finger_held.call(held)) >= ARM_MS[by]:
		# Held past the arm by the finger's own clock, the frames too slow
		# to see it: as a finger lifted between the arm and the ring.
		_arm()
		if phase == Phase.ARMED:
			_show()
			sticky = true
	elif _lets_go(event) or (_presses(event) and not event is InputEventMouseButton) \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed
				and (event as InputEventMouseButton).device != InputEvent.DEVICE_ID_EMULATION):
		_close()


func _point_of(event: InputEvent) -> Variant:
	if event is InputEventMouse:
		# A finger raises a mouse's events too (emulation): with the finger's
		# ring, those are swallowed as the finger's own speak for it.
		if by == By.TOUCH and event.device != InputEvent.DEVICE_ID_EMULATION \
				and event is InputEventMouseButton:
			return null
		return (event as InputEventMouse).position
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).position
	if event is InputEventScreenDrag:
		return (event as InputEventScreenDrag).position
	return null


func _moves(event: InputEvent) -> bool:
	if by == By.TOUCH:
		return event is InputEventScreenDrag and (event as InputEventScreenDrag).index == held
	return event is InputEventMouseMotion


func _lets_go(event: InputEvent) -> bool:
	if by == By.TOUCH:
		var touch := event as InputEventScreenTouch
		return touch != null and not touch.pressed and touch.index == held
	var button := event as InputEventMouseButton
	if button == null or button.pressed:
		return false
	return by == By.MOUSE and button.button_index == held


func _presses(event: InputEvent) -> bool:
	var touch := event as InputEventScreenTouch
	if touch != null:
		return touch.pressed
	var button := event as InputEventMouseButton
	return button != null and button.pressed and button.device != InputEvent.DEVICE_ID_EMULATION \
		and button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]


func _moved() -> void:
	if not _left_dead and _pointer.distance_to(_press_at) > DEAD:
		_left_dead = true
	if phase == Phase.ARMED:
		# Not drawn yet: a mark is under way once it leaves the hole.
		if _out_ms < 0 and _pointer.distance_to(_press_at) > maxf(_hole, FLICK_PX[by] * 0.5):
			_out_ms = Time.get_ticks_msec()
		return
	var lit: int = _hit(_pointer, sticky)
	if lit >= 0:
		_left_hole = true
	_light(lit)
	# Carried on out past an item with a ring of its own: that ring.
	if lit >= 0 and not sticky and _pointer.distance_to(_centre) > _reach:
		var item: Item = _items[lit]
		if item.opens() and item.enabled:
			_open_sub(lit)


func _let_go() -> void:
	if phase == Phase.ARMED:
		# Let go before the ring was drawn: a flick by its way, or nothing.
		var way: Vector2 = _pointer - _press_at
		if _out_ms >= 0 and way.length() >= FLICK_PX[by]:
			var n: int = _index_at(_dir_of(way))
			if n >= 0:
				_choose(n, true)
				return
		if by == By.TOUCH and _out_ms < 0:
			# A finger lifted between the arm and the ring: up, for a tap.
			_show()
			sticky = true
			return
		cancel()
		return
	if sticky:
		return
	if _active >= 0:
		_choose(_active)
		return
	# Lifted in the hole: a finger that never left it keeps the ring up to be
	# tapped; a hand that went out and came back means no.
	if by == By.TOUCH and not _left_hole:
		sticky = true
		return
	cancel()


## A press on a ring that stayed up: the item under it, else put away.
func _click() -> void:
	var lit: int = _hit(_pointer, true)
	if lit >= 0:
		_light(lit)
		_choose(lit)
	else:
		cancel()


func _key(key: InputEventKey) -> bool:
	if not key.pressed:
		# The key that opened it let go: held while the pointer aimed, the
		# item aimed at; tapped, the ring stays up for the keys.
		if by == By.KEY and key.keycode == held and not sticky:
			if _left_hole and _active >= 0:
				_choose(_active)
			else:
				sticky = true
		return phase == Phase.OPEN
	if key.echo and key.keycode not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB]:
		return true
	match key.keycode:
		KEY_ESCAPE:
			cancel()
		KEY_BACKSPACE:
			if not _back():
				cancel()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_keys_took()
			if _active >= 0:
				_choose(_active)
		KEY_UP:
			_step_toward(0)
		KEY_RIGHT:
			_step_toward(2)
		KEY_DOWN:
			_step_toward(4)
		KEY_LEFT:
			_step_toward(6)
		KEY_TAB:
			_step_round(-1 if key.shift_pressed else 1)
		KEY_MENU:
			# The menu key again: the whole menu, where the ring has it.
			var more: int = _index_of("more")
			if more >= 0:
				_choose(more)
		_:
			var way: int = _digit_way(key)
			if way < 0:
				# Any other key while the ring is drawn is the ring's, so a
				# letter does not reach the model under it.
				return phase == Phase.OPEN
			var n: int = _index_at(way)
			if n >= 0:
				_keys_took()
				_light(n)
				_choose(n)
	return true


## 1 to 8 clockwise from the top; the keypad's digits by where they stand.
static func _digit_way(key: InputEventKey) -> int:
	const ROW: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]
	const PAD: Dictionary = {KEY_KP_8: 0, KEY_KP_9: 1, KEY_KP_6: 2, KEY_KP_3: 3, KEY_KP_2: 4,
		KEY_KP_1: 5, KEY_KP_4: 6, KEY_KP_7: 7}
	if PAD.has(key.keycode):
		return int(PAD[key.keycode])
	return ROW.find(key.keycode)


## One item round toward [param way], past empty ways; to it when none is lit.
func _step_toward(way: int) -> void:
	_keys_took()
	if _active < 0:
		var near: int = _nearest(way)
		if near >= 0:
			_light(near)
		return
	var from: int = (_items[_active] as Item).dir
	if from == way:
		return
	var turn: int = posmod(way - from, 8)
	var step: int = 1 if turn <= 4 else -1
	var at: int = from
	for _i: int in (turn if step == 1 else 8 - turn):
		at = posmod(at + step, 8)
		var n: int = _index_at(at)
		if n >= 0:
			_light(n)
			return


func _step_round(step: int) -> void:
	_keys_took()
	var order: Array[int] = _by_way()
	if order.is_empty():
		return
	var at: int = order.find(_active)
	_light(order[posmod(at + step, order.size())] if at >= 0 else order[0])


## The keys have the ring: it stays up, drawn.
func _keys_took() -> void:
	sticky = true
	if phase == Phase.ARMED:
		_show()


func _nearest(way: int) -> int:
	for off: int in [0, 1, -1, 2, -2, 3, -3, 4]:
		var n: int = _index_at(posmod(way + off, 8))
		if n >= 0:
			return n
	return -1


func _by_way() -> Array[int]:
	var order: Array[int] = []
	for way: int in 8:
		var n: int = _index_at(way)
		if n >= 0:
			order.append(n)
	return order


func _index_at(way: int) -> int:
	for n: int in _items.size():
		if (_items[n] as Item).dir == way:
			return n
	return -1


func _index_of(id: String) -> int:
	for n: int in _items.size():
		if (_items[n] as Item).id == id:
			return n
	return -1


static func _dir_of(way: Vector2) -> int:
	return posmod(roundi(atan2(way.x, -way.y) / (PI / 4.0)), 8)


## The item the pointer is on: over the item itself (a wide one's end can
## lean into its neighbour's way), else past the hole in an item's way;
## with [param near], no further out than the ring reaches (a click well
## beside a ring that stayed up is a no).
func _hit(at: Vector2, near: bool = false) -> int:
	if not _shown:
		return -1
	var from: Vector2 = at - _centre
	if from.length() < _hole or (not _left_dead and at.distance_to(_press_at) <= DEAD):
		return -1
	for n: int in _rects.size():
		if _rects[n].has_point(from):
			return n
	if near and from.length() > _reach + 28.0:
		return -1
	return _index_at(_dir_of(from))


func _light(n: int) -> void:
	if n == _active:
		return
	_active = n
	_lit_ms = Time.get_ticks_msec()
	_lit_layer.queue_redraw()
	if n >= 0:
		_haptic()
		if n < _nodes.size() and (by == By.KEY or sticky):
			_nodes[n].grab_focus()
	hovered.emit((_items[n] as Item).id if n >= 0 else "")


## [param n] chosen: its second ring opened, or its command; [param marked]
## by a flick, unseen.
func _choose(n: int, marked: bool = false) -> void:
	var item: Item = _items[n]
	if item.opens() and (item.then.is_empty() or (sticky and not marked)):
		_open_sub(n)
		return
	var id: String = item.then if item.opens() else item.id
	_close()
	if item.enabled:
		chosen.emit(id)
	else:
		refused.emit(id)


## The second ring of item [param n], in place of the first: round the same
## hole, so what it is for stays in sight, its items laid from the way the
## hand was going (a colour ring opened toward the top right starts there).
## The pointer still on the way it came lights the item there at once: rest
## on Colour and let go, and it is the first colour, the last one chosen.
func _open_sub(n: int) -> void:
	var item: Item = _items[n]
	var made: Variant = item.sub.call()
	if not made is Array or (made as Array).is_empty():
		return
	if not _shown:
		_show()
	_stack.append([_items, _centre, _hole, n])
	_items = made
	_active = -1
	_left_hole = false
	_left_dead = not (sticky or by == By.KEY)
	_press_at = _centre if sticky or by == By.KEY else _pointer
	_open_t = 0.0 if BwTheme.duration("quick") > 0.0 else 1.0
	_lay_out(_centre)
	_haptic()
	_apply_open()
	_redraw()
	hovered.emit("")
	if by == By.KEY:
		_light(_by_way()[0])
	elif not sticky:
		_light(_hit(_pointer))


## Back to the ring a second ring opened from.
func _back() -> bool:
	if _stack.is_empty():
		return false
	var was: Array = _stack.pop_back()
	_items = was[0]
	_hole = float(was[2])
	_lay_out(was[1], true)
	_redraw()
	_active = -1
	_light(int(was[3]))
	return true


func _close(handed_back: bool = false) -> void:
	set_process(true)
	if _active >= 0:
		_active = -1
		hovered.emit("")
	# Ended with the hand still down (Escape, a key, a reader): its letting
	# go is the ring's too. Not from a watched press, which was never the
	# ring's, nor from the release itself (the button is up by then), nor when
	# the press is handed back to the app that took it: eaten, a finger's
	# carry never followed it and was never put down ("Tap where it goes"),
	# and a part it turned on its joint was never let go, the drag's balance
	# marks over the model for good (uxaudit14 #8).
	if (phase == Phase.ARMED or phase == Phase.OPEN) and not handed_back:
		if by == By.MOUSE and Input.is_mouse_button_pressed(held as MouseButton):
			_eat_release = held
		elif by == By.TOUCH:
			_eat_emulated = true
	if phase == Phase.OPEN and _shown:
		phase = Phase.CLOSING
	else:
		phase = Phase.IDLE
		_ring.visible = false
		set_process(false)
	_clear_nodes()
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	elif _ring.has_focus():
		_ring.release_focus()
	_focus_before = null


func _haptic() -> void:
	if by == By.TOUCH and (OS.has_feature("mobile") or OS.has_feature("web")):
		Input.vibrate_handheld(8, 0.3)


# -- layout and drawing ------------------------------------------------------

## A size of the theme's RadialMenu (ring, hole_least, icon), a finger's
## ([param name]_touch) where it has one for a finger's ring.
func _metric(name: String) -> float:
	var touch := StringName(name + "_touch")
	if by == By.TOUCH and _ring.has_theme_constant(touch, THEME_TYPE):
		return float(_ring.get_theme_constant(touch, THEME_TYPE))
	return float(_ring.get_theme_constant(StringName(name), THEME_TYPE))


## An item's height: a control's at a desk, a fingertip for a finger (BwTokens).
func _tall() -> float:
	return float(BwTokens.CONTROL_TOUCH if by == By.TOUCH else BwTokens.CONTROL)


## Its icon: the theme's, a fingertip's room's for a finger.
func _icon_size() -> float:
	return _metric("icon") * (1.2 if by == By.TOUCH else 1.0)


func _colour(name: StringName) -> Color:
	return _ring.get_theme_color(name, THEME_TYPE)


func _font() -> Font:
	return _ring.get_theme_font(&"font", THEME_TYPE)


## The theme's size for the words, a step up for a finger (BwTokens' body).
func _font_size() -> int:
	return BwTokens.size("body") if by == By.TOUCH else _ring.get_theme_font_size(&"font_size", THEME_TYPE)


## The most a hole is round what it is for: past this the ring would be
## too far for the hand, and the part's ends may run under it.
const HOLE_MOST := 150.0


## Where each item goes round [param at], the whole ring kept inside the
## room (unless [param keep_centre]); drawn in nearer where the room is
## narrower than the theme's ring (a phone's 390 points).
func _lay_out(at: Vector2, keep_centre: bool = false) -> void:
	var tall: float = _tall()
	var gap: float = float(BwTokens.space("s3"))
	_hole = clampf(_hole, _metric("hole_least"), HOLE_MOST)
	var inside: Rect2 = (room if room.has_area() else get_viewport().get_visible_rect()).grow(-8.0)
	var least: float = _hole + gap + tall * 0.5
	var reach: float = maxf(_metric("ring"), least)
	var bounds: Rect2 = _place_items(reach)
	if bounds.size.x > inside.size.x and reach > least:
		bounds = _place_items(maxf(least, reach - (bounds.size.x - inside.size.x) * 0.5))
	_reach = 0.0
	for rect: Rect2 in _rects:
		for corner: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y),
				Vector2(rect.end.x, rect.position.y)]:
			_reach = maxf(_reach, corner.length())
	# The lit item's name takes a line under the ring.
	bounds = bounds.merge(Rect2(Vector2(bounds.position.x, bounds.end.y), Vector2(1.0, tall + 8.0)))
	var centre: Vector2 = at
	if not keep_centre:
		centre.x = clampf(centre.x, inside.position.x - bounds.position.x,
			maxf(inside.position.x - bounds.position.x, inside.end.x - bounds.end.x))
		centre.y = clampf(centre.y, inside.position.y - bounds.position.y,
			maxf(inside.position.y - bounds.position.y, inside.end.y - bounds.end.y))
	_centre = centre
	for n: int in _anchors.size():
		_anchors[n] += _centre
	_make_nodes()


## Each item's place [param reach] out from the middle: its rect, its icon's
## middle and the side its words run, round the middle; their bounds.
func _place_items(reach: float) -> Rect2:
	var tall: float = _tall()
	var font: Font = _font()
	var size: int = _font_size()
	_rects = []
	_sides = []
	_lines = []
	_anchors = []
	_hint_for = -1
	var bounds := Rect2()
	for n: int in _items.size():
		var item: Item = _items[n]
		var way := Vector2(sin(item.dir * PI / 4.0), -cos(item.dir * PI / 4.0))
		# Top and foot a little further out, clear of the corners' items.
		var anchor: Vector2 = way * (reach + (tall * 0.45 if item.dir % 4 == 0 else 0.0))
		var wide: float = tall
		# Its words shaped once a ring, not each frame it is drawn.
		var line := TextLine.new()
		if item.swatch.a <= 0.0 and not item.words.is_empty():
			line.add_string(item.words, font, size)
			wide += line.get_size().x + tall * 0.42
		_lines.append(line)
		if item.opens():
			wide += tall * 0.32
		var rect := Rect2(Vector2.ZERO, Vector2(wide, tall))
		var side: int = 1
		if way.x > 0.3:
			rect.position = Vector2(anchor.x - tall * 0.5, anchor.y - tall * 0.5)
		elif way.x < -0.3:
			# On the left the icon is at the inner end, the words before it.
			rect.position = Vector2(anchor.x + tall * 0.5 - wide, anchor.y - tall * 0.5)
			side = -1
		else:
			rect.position = Vector2(anchor.x - wide * 0.5, anchor.y - tall * 0.5)
			anchor.x = rect.position.x + tall * 0.5
		_rects.append(rect)
		_sides.append(side)
		_anchors.append(anchor)
		bounds = rect if n == 0 else bounds.merge(rect)
	return bounds


## The ring at rest: the hole and every item unlit, drawn once a ring (as it
## opens, a second ring, the theme changed). Its opening and closing move
## the ring's scale and fade, never draw it again.
func _draw_ring() -> void:
	if _items.is_empty() or not _shown:
		return
	var began: int = Time.get_ticks_usec()
	_ring.draw_set_transform(_centre)
	# The hole: a soft edge round what is under the pointer.
	_ring.draw_arc(Vector2.ZERO, _hole, 0.0, TAU, 48, Color(_colour(&"slice"), 0.55), 5.0, true)
	_ring.draw_arc(Vector2.ZERO, _hole, 0.0, TAU, 48, _colour(&"hole_edge"), 1.0, true)
	for n: int in _items.size():
		_draw_item(_ring, n, false)
	_ring.draw_set_transform(Vector2.ZERO)
	cost_usec = maxi(cost_usec, Time.get_ticks_usec() - began)


## The item lit, over the ring at rest: its way on the hole, the item in the
## accent, and under the ring its whole name and key. All a move of the
## pointer draws again.
func _draw_lit() -> void:
	if _active < 0 or _active >= _items.size() or not _shown:
		return
	var began: int = Time.get_ticks_usec()
	_lit_layer.draw_set_transform(_centre)
	var item: Item = _items[_active]
	var mid: float = item.dir * PI / 4.0 - PI / 2.0
	_lit_layer.draw_arc(Vector2.ZERO, _hole, mid - PI / 8.0, mid + PI / 8.0, 12,
		_colour(&"slice_hover"), 5.0, true)
	_draw_item(_lit_layer, _active, true)
	if not item.name.is_empty():
		_draw_hint(item)
	_lit_layer.draw_set_transform(Vector2.ZERO)
	cost_usec = maxi(cost_usec, Time.get_ticks_usec() - began)


## Item [param n] on [param on_to], lit or at rest, round the ring's middle.
func _draw_item(on_to: Control, n: int, on: bool) -> void:
	var item: Item = _items[n]
	var rect: Rect2 = _rects[n]
	var anchor: Vector2 = _anchors[n] - _centre
	var tall: float = _tall()
	var icon_size: float = _icon_size()
	var ink: Color = _colour(&"ink")
	# A colour lit keeps its own ground, ringed in the words' ink, and grows:
	# lit in the accent, yellow would be lost on yellow.
	var swatched: bool = item.swatch.a > 0.0
	var face: StyleBoxFlat = _face
	face.set_corner_radius_all(int(tall * 0.5))
	face.anti_aliasing = true
	face.shadow_size = 8
	face.shadow_offset = Vector2(0, 3)
	var edge: Color = _colour(&"edge")
	var shadow: Color = _colour(&"shadow")
	face.bg_color = _colour(&"slice_hover") if on and not swatched else _colour(&"slice")
	face.border_color = ink if on and swatched else edge
	face.set_border_width_all((2 if swatched else 0) if on else 1)
	face.shadow_color = Color(shadow, shadow.a * 0.6)
	on_to.draw_style_box(face, rect.grow(2.0 if on and swatched else 0.0))
	var words_ink: Color = _colour(&"ink_hover") if on and not swatched \
		else (ink if item.enabled else _colour(&"ink_faint"))
	words_ink.a *= 1.0 if item.enabled or on else 0.75
	if swatched:
		var disc: float = tall * (0.4 if on else 0.36)
		on_to.draw_circle(anchor, disc, item.swatch, true, -1.0, true)
		on_to.draw_arc(anchor, disc, 0.0, TAU, 24, Color(words_ink, 0.45), 1.0, true)
	elif item.icon != null:
		var box := Rect2(anchor - Vector2(icon_size, icon_size) * 0.5, Vector2(icon_size, icon_size))
		on_to.draw_texture_rect(item.icon, box, false, words_ink)
	else:
		# Three dots: the rest, in the full menu.
		for d: int in 3:
			on_to.draw_circle(anchor + Vector2((d - 1) * icon_size * 0.3, 0.0), icon_size * 0.1,
				words_ink, true, -1.0, true)
	var side: int = _sides[n]
	if not swatched and not item.words.is_empty():
		var text_x: float = anchor.x + tall * 0.5 if side > 0 \
			else rect.position.x + tall * 0.2 + (tall * 0.32 if item.opens() else 0.0)
		var line: TextLine = _lines[n]
		line.draw(on_to.get_canvas_item(), Vector2(text_x, rect.position.y + (tall - line.get_size().y) * 0.5),
			words_ink)
	if item.opens():
		# A chevron at the outer end: a second ring.
		var y: float = rect.get_center().y
		var tip := Vector2(rect.end.x - tall * 0.3, y) if side > 0 else Vector2(rect.position.x + tall * 0.3, y)
		var arm: float = tall * 0.12
		on_to.draw_polyline(PackedVector2Array([tip + Vector2(-arm * side, -arm), tip,
			tip + Vector2(-arm * side, arm)]), words_ink, 1.6, true)
	if item.ticked == 1:
		on_to.draw_circle(Vector2(rect.end.x - tall * 0.22, rect.position.y + tall * 0.22), 2.5,
			words_ink, true, -1.0, true)


## The key said beside [param name]: none where it is the same word. Delete's
## key is Delete, and the hint under the lit slice read "Delete Delete"
## (ngint, 12-06).
static func key_beside(name: String, key: String) -> String:
	return "" if key.strip_edges().to_lower() == name.strip_edges().to_lower() else key


## Under the ring, the lit item's whole name and, fainter, its key.
func _draw_hint(item: Item) -> void:
	var font: Font = _font()
	var small: int = maxi(_font_size() - 1, 10)
	var key: String = key_beside(item.name, item.key)
	if _hint_for != _active:
		_hint_for = _active
		_hint_name.clear()
		_hint_name.add_string(item.name, font, small)
		_hint_key.clear()
		if not key.is_empty():
			_hint_key.add_string(key, font, small)
	var gap: float = 10.0 if not key.is_empty() else 0.0
	var wide: float = _hint_name.get_size().x + gap + _hint_key.get_size().x
	var bottom: float = 0.0
	for rect: Rect2 in _rects:
		bottom = maxf(bottom, rect.end.y)
	var tag := Rect2(Vector2(-wide * 0.5 - 10.0, bottom + 8.0), Vector2(wide + 20.0, _tall() * 0.8))
	_tag.set_corner_radius_all(int(tag.size.y * 0.5))
	_tag.bg_color = Color(_colour(&"slice"), 0.94)
	_tag.anti_aliasing = true
	_lit_layer.draw_style_box(_tag, tag)
	var canvas: RID = _lit_layer.get_canvas_item()
	var top: float = tag.position.y + (tag.size.y - _hint_name.get_size().y) * 0.5
	_hint_name.draw(canvas, Vector2(tag.position.x + 10.0, top), _colour(&"ink"))
	_hint_key.draw(canvas, Vector2(tag.position.x + 10.0 + _hint_name.get_size().x + gap, top),
		_colour(&"ink_faint"))


## Opening and closing: the ring's scale about its middle and its fade, from
## [member _open_t]: nothing drawn again.
func _apply_open() -> void:
	var t: float = BwTheme.site_ease(_open_t)
	_ring.pivot_offset = _centre
	var grown: float = lerpf(0.9, 1.0, t)
	_ring.scale = Vector2(grown, grown)
	_ring.modulate.a = lerpf(0.5, 1.0, t) if phase != Phase.CLOSING else t


# -- a screen reader's menu --------------------------------------------------

## A node an item, over where it is drawn: AccessKit's menu item, named,
## focused as the keys light it, chosen by a reader's click.
func _make_nodes() -> void:
	_clear_nodes()
	_ring.accessibility_name = title if not title.is_empty() else "Quick menu"
	for n: int in _items.size():
		var item: Item = _items[n]
		var node := Item11y.new()
		node.menu = self
		node.index = n
		node.accessibility_name = item.name if not item.name.is_empty() else item.words
		node.accessibility_description = item.key
		node.disabled = not item.enabled
		node.position = _rects[n].position + _centre
		node.size = _rects[n].size
		node.focus_mode = Control.FOCUS_ALL
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ring.add_child(node)
		_nodes.append(node)


func _clear_nodes() -> void:
	for node: Control in _nodes:
		if is_instance_valid(node):
			node.queue_free()
	_nodes = []


## Chosen by a screen reader: its click on the item.
func _chosen_by_reader(n: int) -> void:
	if n >= 0 and n < _items.size() and phase == Phase.OPEN:
		sticky = true
		_light(n)
		_choose(n)


## An item, to a screen reader.
class Item11y extends Control:
	var menu: BwRadialMenu
	var index: int = 0
	var disabled: bool = false

	func _notification(what: int) -> void:
		if what != NOTIFICATION_ACCESSIBILITY_UPDATE:
			return
		var element: RID = get_accessibility_element()
		if not element.is_valid():
			return
		AccessibilityServer.update_set_role(element, AccessibilityServer.ROLE_MENU_ITEM)
		if disabled:
			AccessibilityServer.update_set_flag(element, AccessibilityServer.FLAG_DISABLED, true)
		AccessibilityServer.update_add_action(element, AccessibilityServer.ACTION_CLICK, _click)

	func _click(_data: Variant) -> void:
		menu._chosen_by_reader(index)

	func _draw() -> void:
		# The focus ring, for the keys.
		if has_focus():
			var ring := StyleBoxFlat.new()
			ring.draw_center = false
			ring.set_border_width_all(BwTokens.FOCUS_WIDTH)
			ring.set_corner_radius_all(int(size.y * 0.5) + BwTokens.FOCUS_OFFSET)
			ring.border_color = menu._colour(&"focus")
			ring.anti_aliasing = true
			draw_style_box(ring, Rect2(Vector2.ZERO, size).grow(BwTokens.FOCUS_OFFSET))

	func _ready() -> void:
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)


## The ring: a menu, to a screen reader.
class Ring11y extends Control:
	func _notification(what: int) -> void:
		if what != NOTIFICATION_ACCESSIBILITY_UPDATE:
			return
		var element: RID = get_accessibility_element()
		if element.is_valid():
			AccessibilityServer.update_set_role(element, AccessibilityServer.ROLE_MENU)
