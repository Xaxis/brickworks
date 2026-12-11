## The Wall and Roof tools (wallroof, 12-10; bench/results/beatall-2026-12-10/
## AHEAD.md, change 3): a house drawn, not stacked a brick at a time.
##
## Wall: drag along the plate (or along the top of what is built) for a line;
## take the drag round a corner for an L; Shift-drag a box for a room. Let go
## and the wall is laid in a running bond, its corners woven, as HouseKit
## lays it, in the look chosen in its panel (a timber frame on a stone plinth,
## brick in the colour in hand, or stone). A drag that starts at the end of
## the wall just drawn carries it on round the next corner, and one that ends
## where it began closes it into a room. Its height is in bricks: the wheel
## while dragging, a number typed, or the panel's − and +; until one is
## chosen a wall is a storey high and the first room as high as its
## footprint has it (HouseKit.courses_for), the house's from then on. A
## click on a wall it laid puts a window in that bay (low down, a door): the courses are cut
## round it and a lintel laid over it. A click on a window or door there
## takes it out again.
##
## Roof: a click on a room's wall lays a roof over it (HouseKit.roof: a
## pantile, slate or thatch roof stepped up its pitch, an overhang at the
## eaves and gables, a ridge, the gables built up under it). Drag a box over
## the tops of walls for a roof over those. Its look and pitch are the
## panel's, and choosing another lays the roof just laid again in it; a click
## on a roof it laid lays that one again as the panel says.
##
## Every act is one step to undo. What it laid is kept here, by the bricks'
## ids, so a click knows the wall it is on; a wall changed by an undo is
## known again as it was. While it is on, it has the left button, the wheel
## during a drag and the digits; the view turns with the other buttons, and
## two fingers on a screen.
class_name HouseTool
extends Node3D

## The model changed: something was laid.
signal changed()

const GHOST_SHADER := preload("res://src/render/ghost.gdshader")
## A press that moves less than this is a click (px).
const CLICK_SLOP := 6.0
## Typed digits run together within this long (ms).
const TYPED_MS := 1500

var world: BrickWorld
var builder: Builder
var library: PartLibrary
var camera: CadCamera
var verbs: EditVerbs
## Where the status line is.
var say: Callable = func(_words: String) -> void: pass

## Its panel in the tools' column: Main seats it.
var panel: PanelContainer
## "wall", "roof", or "" while another tool is in use.
var tool: String = ""
## The wall's style (HouseKit.LOOKS: brick in the colour in hand, unless
## another was chosen before on this device) and height in bricks.
var look: String = "brick"
var courses: int = HouseKit.ONE_STOREY
## Whether [member courses] is the person's (the − and +, the wheel, a
## number). Until it is, and while no room of this tool's stands in the model
## (a first room, or the first after New), a room is as high as its footprint
## has it (HouseKit.courses_for), and that is the house's height after it.
var _height_chosen: bool = false
## The last line said of an act, for a browser check (page_state).
var _said_last: String = ""
## The roof's look (HouseKit.ROOF_ORDER) and its pitch: low, medium, steep.
var roof_look: String = "pantile"
var rise: int = 2

## Where the last choices are kept on this device (ShellPrefs).
const KEPT_STYLE := "wall_style"
const KEPT_ROOF := "roof_style"
const KEPT_PITCH := "roof_pitch"

## What was laid, newest last: walls {kind, path, base, courses, look,
## colour, openings, seed, toward, ids} and roofs {kind, low, high, y, look,
## rise, ids}. The one in the model is the newest whose bricks all stand.
var laid: Array = []
## Why the last act laid nothing ("" when it laid).
var refused: String = ""

var _press_at := Vector2.INF
var _press: Dictionary = {}
var _dragging: bool = false
var _first_axis: int = -1
var _path: Array = []
var _base: int = 0
var _shift: bool = false
var _busy: bool = false
var _typed: String = ""
var _typed_at: int = 0
var _ghosts: Array[MeshInstance3D] = []

var _title: Label
var _wall_box: VBoxContainer
var _roof_box: VBoxContainer
var _looks: Array[Button] = []
var _roof_looks: Array[Button] = []
var _rises: Array[Button] = []
var _height: Label
var _told: Label
## The height's − and +.
var _steps: Array[Button] = []


func _ready() -> void:
	var kept: Variant = ShellPrefs.value(KEPT_STYLE)
	if kept != null and HouseKit.LOOKS.has(str(kept)):
		look = str(kept)
	kept = ShellPrefs.value(KEPT_ROOF)
	if kept != null and HouseKit.ROOFS.has(str(kept)):
		roof_look = str(kept)
	kept = ShellPrefs.value(KEPT_PITCH)
	if kept != null and HouseKit.RISES.has(int(kept)):
		rise = int(kept)
	_build_panel()
	panel.visible = false


# -- in and out ---------------------------------------------------------------


## The tool chosen ([param mode], EditVerbs' mode): on for "wall" and "roof",
## off for any other.
func set_tool(mode: String) -> void:
	var to: String = mode if mode in ["wall", "roof"] else ""
	if to == tool:
		return
	tool = to
	_cancel_drag()
	panel.visible = not tool.is_empty()
	if tool.is_empty():
		return
	builder.hide_preview()
	_size_steps()
	_title.text = tr("Wall") if tool == "wall" else tr("Roof")
	_wall_box.visible = tool == "wall"
	_roof_box.visible = tool == "roof"
	_show_height()
	_tell(_hint())


func active() -> bool:
	return not tool.is_empty()


## Whether a press of the tool's is down now: a finger drawing a wall on a
## phone is the tool's, and the view does not turn under it (CadCamera.finger_taken).
func has_finger() -> bool:
	return active() and _press_at != Vector2.INF


func _hint() -> String:
	if tool == "wall" and Phone.on():
		# A finger has no Shift, wheel or keys: its room is the L carried on
		# round, its height the − and + (uxaudit9 #1: "round a corner for an
		# L, Two fingers for a room", and two fingers turn the view).
		return tr("Drag on the plate to draw a wall, round a corner for an L, then from its end on round to where "
			+ "it began for a room. Tap a wall for a window in that bay, low down for a door. − and + set its height.")
	if tool == "wall":
		return tr("Drag on the plate to draw a wall; round a corner for an L, Shift-drag for a room. "
			+ "Click a wall for a window in that bay, low down for a door. The wheel or a number sets its height.")
	return tr("Click a room's wall to lay a roof over it, or drag a box over the tops of walls. "
		+ "Choose its tiles and pitch here: the roof just laid takes them.")


func _tell(words: String) -> void:
	_told.text = words


## Whether the panel says what to do with the tool, in sight: a phone's line
## under its sheet then keeps to the facts (PhoneShell.hint; uxaudit10: the
## Wall sheet's how-to and the line under it said the same thing).
func telling() -> bool:
	return active() and _told != null and _told.is_visible_in_tree() and not _told.text.is_empty()


# -- the pointer -------------------------------------------------------------------


## Whether a pointer event is the tool's, handling it if so.
func takes(event: InputEvent) -> bool:
	if not active() or _busy:
		return false
	if event is InputEventMouseMotion:
		var moved: InputEventMouseMotion = event
		if _press_at != Vector2.INF:
			if not _dragging and _press_at.distance_to(moved.position) >= CLICK_SLOP:
				_dragging = true
				_press = _end_held(_press)
			if _dragging:
				_shift = moved.shift_pressed
				_drag_to(moved.position)
			return true
		return false
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] \
				and _dragging and tool == "wall":
			set_courses(courses + (1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -1))
			_drag_to(button.position)
			return true
		if button.button_index == MOUSE_BUTTON_RIGHT and button.pressed and _press_at != Vector2.INF:
			_cancel_drag()
			_tell(_hint())
			return true
		if button.button_index != MOUSE_BUTTON_LEFT:
			return false
		if button.pressed:
			_press_at = button.position
			_press = _point(button.position)
			_dragging = false
			_first_axis = -1
			_shift = button.shift_pressed
			return true
		if _press_at == Vector2.INF:
			return true
		var was_drag: bool = _dragging
		var at: Vector2 = button.position
		if was_drag:
			_shift = button.shift_pressed
			_drag_to(at)
			var path: Array = _path.duplicate()
			var base: int = _base
			var low_high: Array = _box_cells()
			_cancel_drag()
			# Not awaited: the event is answered now, the laying goes on.
			if tool == "wall":
				lay_wall(path, base)
			elif not low_high.is_empty():
				lay_roof(low_high[0], low_high[1], base)
		else:
			var pressed: Dictionary = _press
			_cancel_drag()
			click(pressed)
		return true
	return false


func _input(event: InputEvent) -> void:
	if not active() or not (event is InputEventKey) or not event.is_pressed():
		return
	var key: InputEventKey = event
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return
	if key.keycode == KEY_ESCAPE and not key.echo:
		if _press_at != Vector2.INF:
			_cancel_drag()
			_tell(_hint())
		else:
			verbs.set_mode("select")
		get_viewport().set_input_as_handled()
		return
	# A height typed, in bricks: "12" is twelve, the digits run together.
	if tool == "wall" and not key.ctrl_pressed and not key.alt_pressed and not key.meta_pressed:
		var digit: int = -1
		if key.keycode >= KEY_0 and key.keycode <= KEY_9:
			digit = key.keycode - KEY_0
		elif key.keycode >= KEY_KP_0 and key.keycode <= KEY_KP_9:
			digit = key.keycode - KEY_KP_0
		if digit >= 0 and not key.shift_pressed:
			var now: int = Time.get_ticks_msec()
			if now - _typed_at > TYPED_MS or _typed.length() >= 2:
				_typed = ""
			_typed += str(digit)
			_typed_at = now
			var asked: int = int(_typed)
			if asked >= HouseKit.LEAST_COURSES:
				set_courses(asked)
			else:
				say.call(tr("Height: %s…") % _typed)
			if _dragging:
				_drag_to(get_viewport().get_mouse_position())
			get_viewport().set_input_as_handled()


## Where a press at [param at] is: {cell: Vector2i, base: plates, brick: id
## (0 on the plate), point: Vector3}, or {} off the plate.
func _point(at: Vector2) -> Dictionary:
	var origin: Vector3 = camera.ray_origin(at)
	var direction: Vector3 = camera.ray_normal(at)
	var hit: BrickLattice.Hit = builder.lattice.raycast(origin, direction)
	if hit.is_valid():
		var point: Vector3 = origin + direction.normalized() * hit.distance
		var inside: Vector3 = BrickLattice.to_ldu(hit.cell) + Vector3.ONE * BrickLattice.CELL * 0.5
		var cell := Vector2i(floori(inside.x / HouseKit.STUD), floori(inside.z / HouseKit.STUD))
		# The top it was pressed on, in plates: what a wall drawn from there stands on.
		var top: int = maxi(0, roundi(point.y / HouseKit.PLATE)) if hit.normal == Vector3i(0, 1, 0) \
			else maxi(0, floori(inside.y / HouseKit.PLATE) + 1)
		if point.y <= 0.5:
			return {"cell": cell, "base": 0, "brick": 0, "point": point}
		return {"cell": cell, "base": top, "brick": hit.brick_id, "point": point,
			"plate": floori(inside.y / HouseKit.PLATE)}
	var ground := Plane(Vector3.UP, 0.0)
	var landing: Variant = ground.intersects_ray(origin, direction)
	if landing == null:
		return {}
	var p: Vector3 = landing
	return {"cell": Vector2i(floori(p.x / HouseKit.STUD), floori(p.z / HouseKit.STUD)), "base": 0, "brick": 0,
		"point": p}


## The cell under [param at] on the level a drag began on.
func _cell_on_level(at: Vector2, base: int) -> Variant:
	var origin: Vector3 = camera.ray_origin(at)
	var direction: Vector3 = camera.ray_normal(at)
	var level := Plane(Vector3.UP, base * HouseKit.PLATE)
	var landing: Variant = level.intersects_ray(origin, direction)
	if landing == null:
		return null
	var p: Vector3 = landing
	return Vector2i(floori(p.x / HouseKit.STUD), floori(p.z / HouseKit.STUD))


func _drag_to(at: Vector2) -> void:
	if _press.is_empty():
		return
	var start: Vector2i = _press["cell"]
	_base = int(_press["base"])
	var got: Variant = _cell_on_level(at, _base)
	if got == null:
		return
	var end: Vector2i = got
	var d: Vector2i = end - start
	if _first_axis < 0 and (absi(d.x) >= 1 or absi(d.y) >= 1):
		_first_axis = 0 if absi(d.x) >= absi(d.y) else 1
	if tool == "roof":
		_path = [start, Vector2i(end.x, start.y), end, Vector2i(start.x, end.y), start]
		_draw_box(_box_cells())
		var size: Vector2i = (_box_cells()[1] as Vector2i) - (_box_cells()[0] as Vector2i) + Vector2i.ONE
		say.call(tr("Roof over %d x %d studs: let go to lay it") % [size.x, size.y])
		return
	var path: Array
	if _shift and absi(d.x) >= 2 and absi(d.y) >= 2:
		path = [start, Vector2i(end.x, start.y), end, Vector2i(start.x, end.y), start]
	elif absi(d.x) >= 2 and absi(d.y) >= 2:
		var corner: Vector2i = Vector2i(end.x, start.y) if _first_axis == 0 else Vector2i(start.x, end.y)
		path = [start, corner, end]
	elif absi(d.x) >= absi(d.y):
		path = [start, Vector2i(end.x, start.y)]
	else:
		path = [start, Vector2i(start.x, end.y)]
	_path = _tidy(path)
	# Drawn on from the end of the wall just drawn: that wall, longer.
	var shown: Array = _carried(_path, _base)[0]
	_draw_path(shown, _base)
	var legs: Array = HouseKit.legs_of(shown)
	var lengths := PackedStringArray()
	for leg: Array in legs:
		lengths.append(str(int(leg[3])))
	if Phone.on():
		say.call(tr("Wall %s studs, %d bricks high: let go to lay it") % [", ".join(lengths), _courses_for(shown)])
		return
	say.call(tr("Wall %s studs, %d bricks high: let go to lay it. Shift for a room; the wheel or a number for its height")
		% [", ".join(lengths), _courses_for(shown)])


## How high a wall along [param path] is laid: the height in the panel (the
## person's, or the house's once a room stands), else a first room's from its
## footprint (HouseKit.courses_for).
func _courses_for(path: Array) -> int:
	if _height_chosen or not HouseKit.closed(path) or _a_room_stands():
		return courses
	var box: Array = _bounds(path)
	return HouseKit.courses_for(box[0], box[1])


## Whether a room this tool laid stands in the model.
func _a_room_stands() -> bool:
	for one: Dictionary in laid:
		if str(one["kind"]) == "wall" and HouseKit.closed(one["path"]) and _standing(one):
			return true
	return false


## A path with no leg of no length, and no bend that goes straight on.
static func _tidy(path: Array) -> Array:
	var out: Array = []
	for p: Vector2i in path:
		if not out.is_empty() and out[out.size() - 1] == p:
			continue
		if out.size() >= 2:
			var a: Vector2i = out[out.size() - 2]
			var b: Vector2i = out[out.size() - 1]
			if (a.x == b.x and b.x == p.x) or (a.y == b.y and b.y == p.y):
				out[out.size() - 1] = p
				continue
		out.append(p)
	return out


## [param path] carried on from the end of the wall it starts at, if one:
## [the whole path, that wall's record or {}].
func _carried(path: Array, base: int) -> Array:
	if path.is_empty():
		return [path, {}]
	var chain: Dictionary = _chain_from(path[0], base)
	if chain.is_empty():
		return [path, {}]
	var whole: Array = (chain["path"] as Array).duplicate()
	whole.append_array(path.slice(1))
	return [_tidy(whole), chain]


## A drag begun on the open end of a wall this tool laid begins at that end,
## on the wall's own level, so it carries the wall on (_chain_from). The
## press's ray meets the wall standing there, its top or its side, not the
## plate under it: a drag from an L's end began a new wall up its side, and
## was refused with the plinth in the way (house_flow, an L carried round on
## a phone). A click there is still a click on the wall.
func _end_held(press: Dictionary) -> Dictionary:
	if tool != "wall" or int(press.get("brick", 0)) == 0:
		return press
	var record: Dictionary = record_of(int(press["brick"]))
	if record.is_empty() or str(record["kind"]) != "wall" or HouseKit.closed(record["path"]):
		return press
	var path: Array = record["path"]
	if press["cell"] != path[path.size() - 1]:
		return press
	return {"cell": press["cell"], "base": int(record["base"]), "brick": 0, "point": press["point"]}


## The wall a drag from [param start] carries on: the newest open one ending
## there on that level, or {}.
func _chain_from(start: Vector2i, base: int) -> Dictionary:
	for i: int in range(laid.size() - 1, -1, -1):
		var one: Dictionary = laid[i]
		if str(one["kind"]) != "wall" or not _standing(one):
			continue
		var path: Array = one["path"]
		if HouseKit.closed(path) or int(one["base"]) != base:
			continue
		if path[path.size() - 1] == start:
			return one
		return {}
	return {}


func _box_cells() -> Array:
	if _path.size() < 3:
		return []
	var a: Vector2i = _path[0]
	var b: Vector2i = _path[2]
	return [Vector2i(mini(a.x, b.x), mini(a.y, b.y)), Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))]


func _cancel_drag() -> void:
	_press_at = Vector2.INF
	_press = {}
	_dragging = false
	_path = []
	for ghost: MeshInstance3D in _ghosts:
		ghost.visible = false


# -- a click ----------------------------------------------------------------------


## A click where [param pressed] says (_point's): on a wall laid here, a
## window or door in it, or out again; with the Roof tool, a roof over the
## room it is in, or the roof clicked laid again.
func click(pressed: Dictionary) -> void:
	refused = ""
	if pressed.is_empty() or int(pressed.get("brick", 0)) == 0:
		_tell(_hint())
		return
	var brick_id: int = pressed["brick"]
	var record: Dictionary = record_of(brick_id)
	if tool == "roof":
		if not record.is_empty() and str(record["kind"]) == "roof":
			await lay_roof(record["low"], record["high"], int(record["y"]), record)
			return
		if not record.is_empty() and str(record["kind"]) == "wall":
			var path: Array = record["path"]
			if not HouseKit.closed(path):
				_refuse(tr("A roof goes over a room: carry the wall round to where it began first"))
				return
			var box: Array = _bounds(path)
			await lay_roof(box[0], box[1], int(record["base"]) + HouseKit.COURSE * int(record["courses"]),
				_roof_over(box[0], box[1]), _gable_colour(record))
			return
		_refuse(tr("Click a room's wall laid with the Wall tool, or drag a box over the tops of walls"))
		return
	if record.is_empty() or str(record["kind"]) != "wall":
		_refuse(tr("Click a wall laid with the Wall tool to put a window or door in it"))
		return
	await opening_at(record, brick_id, pressed)


## The newest record standing whose bricks include [param brick_id], or {}.
func record_of(brick_id: int) -> Dictionary:
	for i: int in range(laid.size() - 1, -1, -1):
		var one: Dictionary = laid[i]
		if (one["ids"] as PackedInt64Array).has(brick_id) and _standing(one):
			return one
	return {}


## Whether every brick [param record] laid is still in the model.
func _standing(record: Dictionary) -> bool:
	for id: int in record["ids"]:
		if world.get_brick(id) == null:
			return false
	return true


static func _bounds(path: Array) -> Array:
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := -lo
	for p: Vector2i in path:
		lo = Vector2i(mini(lo.x, p.x), mini(lo.y, p.y))
		hi = Vector2i(maxi(hi.x, p.x), maxi(hi.y, p.y))
	return [lo, hi]


## A roof standing over [param low]..[param high], or {}.
func _roof_over(low: Vector2i, high: Vector2i) -> Dictionary:
	for i: int in range(laid.size() - 1, -1, -1):
		var one: Dictionary = laid[i]
		if str(one["kind"]) == "roof" and one["low"] == low and one["high"] == high and _standing(one):
			return one
	return {}


## The window or door the click on [param brick_id] in [param record]'s wall
## asks for, by its height as on a bare wall (low down a door, higher a
## window): on an opening of that kind, it out again; on a door asked for a
## window, a window over the door in its bay, or why there is none, the door
## kept; else one put in that bay. Any click on a door's frame took it out: a
## first room's door fills its bay, so the window the panel offers there, a
## click higher up, took the door out instead (uxaudit10 #5).
func opening_at(record: Dictionary, brick_id: int, pressed: Dictionary) -> void:
	var path: Array = record["path"]
	var legs: Array = HouseKit.legs_of(path)
	var cell: Vector2i = pressed["cell"]
	var course: int = floori((int(pressed.get("plate", 0)) - int(record["base"])) / float(HouseKit.COURSE))
	var openings: Array = (record["openings"] as Array).duplicate(true)
	var kind: String = "door" if course <= HouseKit.PLINTH else "window"
	var over_door: Dictionary = {}
	var brick: BrickWorld.Brick = world.get_brick(brick_id)
	if brick != null and brick.part_id in ["60594", "60607", "60596", "60623"]:
		for o: Dictionary in openings:
			if not _opening_has(legs, o, cell):
				continue
			if str(o["kind"]) == kind:
				openings.erase(o)
				await _relay_wall(record, openings, "took out a %s" % kind)
				return
			if str(o["kind"]) == "door":
				# Over the door, on the first storey whose window clears its
				# lintel; opening_near keeps it under the wall's top.
				over_door = o
				course = int(o["base"]) + HouseKit.DOOR_TALL + 1
			break
	var leg: int = -1
	var along: int = 0
	for i: int in legs.size():
		var a: Vector2i = legs[i][0]
		var step: Vector2i = legs[i][2]
		var n: int = legs[i][3]
		for k: int in n:
			if a + step * k == cell:
				leg = i
				along = k
				break
		if leg >= 0:
			break
	var why: Array = []
	var o: Dictionary = HouseKit.opening_near(path, str(record["look"]), int(record["courses"]), leg, along, course,
		kind, why)
	if not over_door.is_empty() and (o.is_empty() or HouseKit.clash(o, over_door)):
		_refuse((tr("No room for a window over the door: that needs a wall %d bricks high. Tap low on the door "
			+ "to take it out") if Phone.on() else tr("No room for a window over the door: that needs a wall %d "
			+ "bricks high. Click low on the door to take it out")) % _over_door_needs(over_door))
		return
	if o.is_empty():
		_refuse(tr("No %s here: %s") % [tr(kind, "opening"), _said(why)])
		return
	for other: Dictionary in openings:
		if HouseKit.clash(o, other):
			_refuse(tr("No %s here: a %s is there already") % [tr(kind, "opening"), tr(str(other["kind"]), "opening")])
			return
	openings.append(o)
	await _relay_wall(record, openings, "put in a %s" % kind)


## How many bricks high a wall stands with a window over [param door]: the
## first storey's window clear of its lintel, and a course over that.
static func _over_door_needs(door: Dictionary) -> int:
	var base: int = HouseKit.PLINTH + 1
	while base <= int(door["base"]) + HouseKit.DOOR_TALL:
		base += HouseKit.STOREY
	return base + HouseKit.WINDOW_TALL + 1


static func _opening_has(legs: Array, o: Dictionary, cell: Vector2i) -> bool:
	var i: int = o["leg"]
	if i < 0 or i >= legs.size():
		return false
	var a: Vector2i = legs[i][0]
	var step: Vector2i = legs[i][2]
	for k: int in HouseKit.OPENING_WIDE:
		if a + step * (int(o["at"]) + k) == cell:
			return true
	return false


# -- laying -----------------------------------------------------------------------


## Lay a wall along [param path] on [param base] plates as the panel says:
## one step to undo. A path carrying on from the wall just laid lays that
## wall again, longer. Its ids, or none with why in [member refused].
func lay_wall(path: Array, base: int) -> PackedInt64Array:
	refused = ""
	var tidy: Array = _tidy(path)
	if HouseKit.legs_of(tidy).is_empty() or not HouseKit.square(tidy):
		_refuse(tr("Drag further to draw a wall"))
		return PackedInt64Array()
	var carried: Array = _carried(tidy, base)
	tidy = carried[0]
	var chain: Dictionary = carried[1]
	var high: int = _courses_for(tidy)
	var record: Dictionary = {"kind": "wall", "path": tidy, "base": base, "courses": high, "look": look,
		"colour": _brick_colour(), "openings": (chain.get("openings", []) as Array).duplicate(true),
		"seed": int(chain.get("seed", 1 + laid.size())), "toward": _toward(), "ids": PackedInt64Array()}
	var words: String = "drew a room" if HouseKit.closed(tidy) else "drew a wall"
	var made: PackedInt64Array = await _lay(record, chain.get("ids", PackedInt64Array()), words)
	# The first room's height, from its footprint, is the house's: the walls
	# drawn on from it stand as high, and the panel says so.
	if not made.is_empty() and HouseKit.closed(tidy) and not _height_chosen and courses != high:
		courses = high
		_show_height()
	return made


## The wall of [param record] laid again with [param openings].
func _relay_wall(record: Dictionary, openings: Array, words: String) -> void:
	var again: Dictionary = record.duplicate(true)
	again["openings"] = openings
	again["ids"] = PackedInt64Array()
	await _lay(again, record["ids"], words)


## A roof over walls whose outer corners are [param low] and [param high],
## their tops at [param y] plates, as the panel says; [param over] the roof
## it lays again, if one.
func lay_roof(low: Vector2i, high: Vector2i, y: int, over: Dictionary = {}, gable: int = -1) -> PackedInt64Array:
	refused = ""
	var record: Dictionary = {"kind": "roof", "low": low, "high": high, "y": y, "look": roof_look, "rise": rise,
		"gable": gable if gable >= 0 else int(over.get("gable", HouseKit.WHITE)),
		"seed": int(over.get("seed", 1 + laid.size())), "ids": PackedInt64Array()}
	return await _lay(record, over.get("ids", PackedInt64Array()),
		"laid a roof" if over.is_empty() else "laid the roof again")


## The parts [param record] says, laid in place of [param replacing]'s: one
## step to undo, called [param words]. Their ids, or none with why said.
func _lay(record: Dictionary, replacing: PackedInt64Array, words: String) -> PackedInt64Array:
	var made := PackedInt64Array()
	var parts: Array = _layout(record)
	if parts.is_empty():
		return made
	_busy = true
	var by: Builder.Intent = Builder.carry()
	var wanted: Dictionary = {}
	for one: Dictionary in parts:
		wanted[str(one["part"])] = true
	if not await _fetch(wanted.keys()):
		_busy = false
		_refuse(tr("Could not fetch the parts for it; try again"))
		return made
	var skip: Dictionary = {}
	for id: int in replacing:
		skip[id] = true
	var own: Dictionary = {}
	if str(record["kind"]) == "roof":
		for one: Dictionary in laid:
			if str(one["kind"]) == "wall" and _standing(one) and _bounds(one["path"]) == [record["low"], record["high"]]:
				for id: int in one["ids"]:
					own[id] = true
	var why: String = _room(parts, skip, own)
	if not why.is_empty():
		_busy = false
		_refuse(why)
		return made
	var path: String = builder.place_group
	var step: int = int(builder.place_step.call(path)) if builder.place_step.is_valid() else -1
	var adds: Array = []
	for one: Dictionary in parts:
		adds.append({"part": one["part"], "color": one["color"], "at": one["at"], "path": path, "step": step})
	var swapped: Variant = Builder.by(by, builder.swap_bricks.bind(replacing, adds))
	_busy = false
	if swapped == null:
		_refuse(ModelDocument.last_refusal)
		return made
	Builder.by(by, builder.record.bind(swapped, words))
	for one: Dictionary in swapped:
		if str(one.get("undo", "")) == "remove":
			made.append(int(one["brick"]))
	record["ids"] = made
	laid.append(record)
	builder.clear_selection()
	var said: String = _in_words(words)
	# A room just drawn: what comes next said with it, in the bar and the
	# panel (uxaudit9 #5: "Drew a room: 62 parts, 11 bricks high" and then
	# nothing on screen said a click on a wall makes a window).
	var room: bool = words == "drew a room" and _opens(record)
	if room and Phone.on():
		# A phone's line holds one short sentence: the act, the room's height
		# being in the panel above it: the line with both was cut mid-act.
		said = tr("Click a wall for a window, low down for a door")
	elif room:
		said = tr("%s: %d parts, %d bricks high. Click a wall for a window, low down for a door") \
			% [said, made.size(), int(record["courses"])]
	elif str(record["kind"]) == "wall":
		said = tr("%s: %d parts, %d bricks high") % [said, made.size(), int(record["courses"])]
	else:
		said = tr("%s: %d parts") % [said, made.size()]
	_said_last = said[0].to_upper() + said.substr(1)
	say.call(_said_last)
	_tell(tr("Click a wall for a window in that bay, low down for a door. Then Roof lays a roof over the room.")
		if room else _hint())
	changed.emit()
	return made


## Whether a wall of [param record] has a leg long enough for a window or a
## door (HouseKit.opening_near: four studs and one each side).
static func _opens(record: Dictionary) -> bool:
	for leg: Array in HouseKit.legs_of(record["path"]):
		if int(leg[3]) >= HouseKit.OPENING_WIDE + 2:
			return int(record["courses"]) > HouseKit.DOOR_TALL
	return false


## [param record]'s parts as HouseKit lays them; [] with why said.
func _layout(record: Dictionary) -> Array:
	if str(record["kind"]) == "wall":
		var out: Dictionary = HouseKit.wall(library, record["path"], int(record["base"]), int(record["courses"]),
			str(record["look"]), int(record["colour"]), record["openings"], record["toward"], int(record["seed"]))
		return out["parts"]
	var why: Array = []
	var roof: Dictionary = HouseKit.roof(library, record["low"], record["high"], int(record["y"]),
		str(record["look"]), int(record["rise"]), why, int(record["seed"]), 1, int(record.get("gable", HouseKit.WHITE)))
	if roof.is_empty():
		_refuse(_said(why) if not why.is_empty() else tr("No roof fits there"))
		return []
	return roof["parts"]


## Why [param parts] cannot go down ("" when they can): each against the
## model, bar [param skip], and the ones before it, by the rule a part put
## down meets (Builder.room_for, as Pattern.check asks it). A pane in its
## frame and a door in its own are their frame's. A hinged roof's tipped
## panels lap each other, ride their hinges and lean over their own room's
## walls and gables as their sets build them (lib2.hinged_roof, held to the
## audit), which the lattice's rounded-out covers of a turned part read as
## clashes: they are asked last, against everything bar those and
## [param own], the room under them.
func _room(parts: Array, skip: Dictionary, own: Dictionary = {}) -> String:
	var standing: Array[int] = []
	var number: int = -1
	var why: String = ""
	var tipped: Array = []
	var joins: String = builder.joins_section(builder.place_group)
	for one: Dictionary in parts:
		var mesh: Lbm.PartMesh = library.mesh_for(str(one["part"]))
		if mesh == null:
			why = tr("%s has no shape here") % str(one["part"])
			break
		if not BrickLattice.is_square_to_grid((one["at"] as Transform3D).basis):
			tipped.append(one)
			continue
		if not bool(one.get("in", false)) and not builder.room_for(str(one["part"]), one["at"], true, false, 0,
				skip, true, joins):
			why = _blocked()
			break
		builder.lattice.occupy_boxes(number, builder.boxes_for(mesh, one["at"]))
		standing.append(number)
		number -= 1
	if why.is_empty() and not tipped.is_empty():
		var past: Dictionary = skip.merged(own)
		for id: int in standing:
			past[id] = true
		for one: Dictionary in tipped:
			if not builder.room_for(str(one["part"]), one["at"], true, false, 0, past, true, joins):
				why = _blocked()
				break
	for id: int in standing:
		builder.lattice.release(id)
	return why


func _blocked() -> String:
	var blocker: BrickWorld.Brick = world.get_brick(builder.room_blocker) if builder.room_blocker > 0 else null
	return tr("Not laid: %s is in the way") % (_name_of(blocker.part_id) if blocker != null
		else tr("the ground or what it lays"))


func _name_of(part_id: String) -> String:
	var info: PartLibrary.PartInfo = library.parts.get(part_id)
	return "the " + PartWords.english(info.name) if info != null else part_id


func _fetch(parts: Array) -> bool:
	var waiting: Dictionary = {}
	for part: Variant in parts:
		var id: String = str(part)
		if library.mesh_for(id) == null and not library.is_resident(id):
			if library.request_mesh(id, true):
				waiting[id] = true
	var until: int = Time.get_ticks_msec() + 30000
	while not waiting.is_empty() and Time.get_ticks_msec() < until:
		say.call(tr("Fetching %d parts…") % waiting.size())
		await get_tree().process_frame
		for id: String in waiting.keys():
			if library.is_resident(id):
				waiting.erase(id)
	return waiting.is_empty()


## An act's words (kept in the history in English) in the person's language.
func _in_words(words: String) -> String:
	for head: String in ["put in a ", "took out a "]:
		if words.begins_with(head):
			return tr(head + "%s") % tr(words.trim_prefix(head), "opening")
	return tr(words)


## HouseKit's why ([English pattern, its values]) in the person's language.
func _said(why: Array) -> String:
	if why.is_empty():
		return ""
	var one: Variant = why[0]
	if not one is Array:
		return tr(str(one))
	var values: Array = []
	for value: Variant in (one as Array)[1]:
		values.append(tr(value, "opening") if value is String else value)
	return tr(str((one as Array)[0])) % values


func _refuse(why: String) -> void:
	refused = why
	_tell(why)
	say.call(why)


## The brick look's colour: the one in hand, where a 1 x 4 brick is made in
## it, else red.
func _brick_colour() -> int:
	var held: int = builder.held_color
	return held if HouseKit.made_in(library, "3010", held) else HouseKit.RED


## What a browser check is told of the tools (Main's page state): the tool
## on, the walls and roofs standing, the newest wall's openings, the parts
## they hold, and why the last act laid nothing.
func page_state() -> Dictionary:
	var walls: int = 0
	var roofs: int = 0
	var parts: int = 0
	var openings: int = 0
	var newest_wall: bool = false
	var closed: bool = false
	# The newest wall's height and its footprint in studs (uxaudit9 #5: a
	# first room's proportion, which no check read).
	var high: int = 0
	var across: Array = []
	for i: int in range(laid.size() - 1, -1, -1):
		var one: Dictionary = laid[i]
		if not _standing(one):
			continue
		if str(one["kind"]) == "wall":
			# A wall laid again replaced the one before it: counted once.
			if newest_wall:
				continue
			newest_wall = true
			walls += 1
			openings = (one["openings"] as Array).size()
			closed = HouseKit.closed(one["path"])
			high = int(one["courses"])
			var box: Array = _bounds(one["path"])
			var size: Vector2i = (box[1] as Vector2i) - (box[0] as Vector2i) + Vector2i.ONE
			across = [size.x, size.y]
		else:
			roofs += 1
		parts += (one["ids"] as PackedInt64Array).size()
	return {"tool": tool, "walls": walls, "closed": closed, "roofs": roofs, "openings": openings,
		"parts": parts, "refused": refused, "courses": courses, "busy": _busy, "high": high, "across": across,
		"said": _said_last, "told": _told.text if _told != null else ""}


## Where a browser check's pointer goes, as it asks (window.brickworksAskHouse):
## {cells: [[x, z], ...]} the middle of each cell of the plate, and {faces:
## [[stud, course], ...]} the middle of that stud and course on the face of the
## newest wall's leg most facing the eye; each in the page's pixels through
## [param to_window] and [param per_css], and that leg as "front".
func page_spots(asked: Dictionary, to_window: Transform2D, per_css: float) -> Dictionary:
	var out: Dictionary = {"cells": [], "faces": [], "front": -1}
	for cell: Variant in asked.get("cells", []):
		var at := Vector3((float(cell[0]) + 0.5) * HouseKit.STUD, 0.0, (float(cell[1]) + 0.5) * HouseKit.STUD)
		var p: Vector2 = to_window * camera.screen_of(at) / per_css
		(out["cells"] as Array).append([roundi(p.x), roundi(p.y)])
	var wall: Dictionary = {}
	for i: int in range(laid.size() - 1, -1, -1):
		if str((laid[i] as Dictionary)["kind"]) == "wall" and _standing(laid[i]):
			wall = laid[i]
			break
	if wall.is_empty():
		return out
	var legs: Array = HouseKit.legs_of(wall["path"])
	var outs: Array = HouseKit.outsides(wall["path"], _toward())
	var front: int = _front(wall)
	out["front"] = front
	out["posts"] = HouseKit.posts(int(legs[front][3]))
	var start: Vector2i = legs[front][0]
	var step: Vector2i = legs[front][2]
	var side: Vector2i = outs[front]
	for face: Variant in asked.get("faces", []):
		var cell: Vector2i = start + step * int(face[0])
		var y: float = (int(wall["base"]) + HouseKit.COURSE * int(face[1]) + 1.5) * HouseKit.PLATE
		var at := Vector3((cell.x + 0.5 + side.x * 0.5) * HouseKit.STUD, y,
			(cell.y + 0.5 + side.y * 0.5) * HouseKit.STUD)
		var p: Vector2 = to_window * camera.screen_of(at) / per_css
		(out["faces"] as Array).append([roundi(p.x), roundi(p.y)])
	return out


## The leg of [param wall] most facing the eye and long enough for an opening.
func _front(wall: Dictionary) -> int:
	var legs: Array = HouseKit.legs_of(wall["path"])
	var outs: Array = HouseKit.outsides(wall["path"], _toward())
	var eye: Vector2 = _toward()
	var front: int = 0
	var best: float = -INF
	for i: int in legs.size():
		var a: Vector2i = legs[i][0]
		var dot: float = (eye - Vector2(a)).normalized().dot(Vector2(outs[i] as Vector2i))
		if dot > best and int(legs[i][3]) >= HouseKit.OPENING_WIDE + 2:
			best = dot
			front = i
	return front


func _newest_wall() -> Dictionary:
	for i: int in range(laid.size() - 1, -1, -1):
		if str((laid[i] as Dictionary)["kind"]) == "wall" and _standing(laid[i]):
			return laid[i]
	return {}


# -- by script: the docs' pictures (docs-site/pictures), each one act as a
# person's drag or click makes it ------------------------------------------------


## A room from cell ([param x0], [param z0]) to ([param x1], [param z1]) on
## the plate, as a Shift-drag between them lays it.
func draw_room(x0: int, z0: int, x1: int, z1: int) -> void:
	await lay_wall([Vector2i(x0, z0), Vector2i(x1, z0), Vector2i(x1, z1), Vector2i(x0, z1), Vector2i(x0, z0)], 0)


## A window or door in bay [param bay] (from 0) and course [param course] of
## the newest wall's front, as a click there puts it.
func open_at(bay: int, course: int) -> void:
	var wall: Dictionary = _newest_wall()
	if wall.is_empty():
		return
	var leg: Array = HouseKit.legs_of(wall["path"])[_front(wall)]
	var p: Array = HouseKit.posts(int(leg[3]))
	var b: int = clampi(bay, 0, p.size() - 2)
	var along: int = (int(p[b]) + int(p[b + 1])) / 2
	var cell: Vector2i = (leg[0] as Vector2i) + (leg[2] as Vector2i) * along
	await opening_at(wall, 0, {"cell": cell, "plate": int(wall["base"]) + HouseKit.COURSE * course + 1})


## A roof over the newest room, as a click on its wall lays it.
func roof_room() -> void:
	var wall: Dictionary = _newest_wall()
	if wall.is_empty() or not HouseKit.closed(wall["path"]):
		return
	var box: Array = _bounds(wall["path"])
	await lay_roof(box[0], box[1], int(wall["base"]) + HouseKit.COURSE * int(wall["courses"]),
		_roof_over(box[0], box[1]), _gable_colour(wall))


## Where the wall is seen from, in studs across the plate.
func _toward() -> Vector2:
	var from: Vector3 = camera.ray_origin(get_viewport().get_visible_rect().size * 0.5)
	return Vector2(from.x / HouseKit.STUD, from.z / HouseKit.STUD)


# -- the panel's choices ------------------------------------------------------------


## The wall's height, in bricks.
func set_courses(to: int) -> void:
	courses = clampi(to, HouseKit.LEAST_COURSES, HouseKit.MOST_COURSES)
	_height_chosen = true
	_show_height()
	say.call(tr("Walls %d bricks high") % courses)


## The wall's style, kept on this device for the next wall.
func choose_look(to: String) -> void:
	if HouseKit.LOOKS.has(to):
		look = to
		ShellPrefs.put(KEPT_STYLE, to)
		for i: int in _looks.size():
			_looks[i].set_pressed_no_signal(HouseKit.LOOKS[i] == look)


## The roof's look: the roof just laid, still standing, laid again in it.
func choose_roof(to: String) -> void:
	if not HouseKit.ROOFS.has(to):
		return
	roof_look = to
	ShellPrefs.put(KEPT_ROOF, to)
	for i: int in _roof_looks.size():
		_roof_looks[i].set_pressed_no_signal(HouseKit.ROOF_ORDER[i] == roof_look)
	await _relay_last_roof()


## The roof's pitch, low, medium or steep: the roof just laid laid again at it.
func choose_rise(to: int) -> void:
	rise = clampi(to, 1, 3)
	ShellPrefs.put(KEPT_PITCH, rise)
	for i: int in _rises.size():
		_rises[i].set_pressed_no_signal(HouseKit.RISES[i] == rise)
	await _relay_last_roof()


## A roof's gables in its walls' own: the brick's colour, the timber frame's
## plaster, the stone's grey.
static func _gable_colour(wall: Dictionary) -> int:
	match str(wall.get("look", "brick")):
		"timber":
			return HouseKit.WHITE
		"stone":
			return HouseKit.LBG
	return int(wall.get("colour", HouseKit.RED))


func _relay_last_roof() -> void:
	for i: int in range(laid.size() - 1, -1, -1):
		var one: Dictionary = laid[i]
		if str(one["kind"]) == "roof" and _standing(one):
			if str(one["look"]) != roof_look or int(one["rise"]) != rise:
				await lay_roof(one["low"], one["high"], int(one["y"]), one)
			return


func _show_height() -> void:
	if _height != null:
		_height.text = tr("%d bricks high") % courses


func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.name = "HousePanel"
	panel.theme_type_variation = &"ToolPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var column := VBoxContainer.new()
	column.theme_type_variation = &"FieldColumn"
	panel.add_child(column)
	_title = Label.new()
	_title.theme_type_variation = &"PanelTitle"
	_title.text = tr("Wall")
	column.add_child(_title)

	_wall_box = VBoxContainer.new()
	_wall_box.theme_type_variation = &"FieldColumn"
	column.add_child(_wall_box)
	var look_label := Label.new()
	look_label.theme_type_variation = &"FieldLabel"
	look_label.text = tr("Style")
	_wall_box.add_child(look_label)
	var words: Array = HouseKit.LOOKS.map(func(one: String) -> String:
		return tr(str(HouseKit.LOOK_WORDS[one]), HouseKit.LOOK_CONTEXT))
	_looks = BwSegmented.row_of(_wall_box, words, HouseKit.LOOKS.find(look))
	for i: int in _looks.size():
		var chosen: String = HouseKit.LOOKS[i]
		_looks[i].name = "wall_look_" + chosen
		_looks[i].pressed.connect(func() -> void: choose_look(chosen))
	var height_label := Label.new()
	height_label.theme_type_variation = &"FieldLabel"
	height_label.text = tr("Height")
	_wall_box.add_child(height_label)
	var stepper := PanelContainer.new()
	stepper.theme_type_variation = &"Stepper"
	_wall_box.add_child(stepper)
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ToolRow"
	stepper.add_child(row)
	_steps.append(_step_button("wall_lower", "minus", tr("A brick lower"), func() -> void: set_courses(courses - 1)))
	row.add_child(_steps[0])
	_height = Label.new()
	_height.name = "wall_height"
	_height.theme_type_variation = &"StepperText"
	_height.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_height.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_height.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_height)
	_steps.append(_step_button("wall_higher", "plus", tr("A brick higher"), func() -> void: set_courses(courses + 1)))
	row.add_child(_steps[1])
	_show_height()

	_roof_box = VBoxContainer.new()
	_roof_box.theme_type_variation = &"FieldColumn"
	column.add_child(_roof_box)
	var tiles_label := Label.new()
	tiles_label.theme_type_variation = &"FieldLabel"
	tiles_label.text = tr("Tiles", "roof")
	_roof_box.add_child(tiles_label)
	var roof_words: Array = HouseKit.ROOF_ORDER.map(func(one: String) -> String:
		return tr(str(HouseKit.ROOF_WORDS[one])))
	_roof_looks = BwSegmented.row_of(_roof_box, roof_words, HouseKit.ROOF_ORDER.find(roof_look))
	for i: int in _roof_looks.size():
		var chosen: String = HouseKit.ROOF_ORDER[i]
		_roof_looks[i].name = "roof_look_" + chosen
		_roof_looks[i].pressed.connect(func() -> void: choose_roof(chosen))
	var pitch_label := Label.new()
	pitch_label.theme_type_variation = &"FieldLabel"
	pitch_label.text = tr("Pitch")
	_roof_box.add_child(pitch_label)
	var pitch_words: Array = HouseKit.RISE_WORDS.map(func(one: String) -> String: return tr(one))
	_rises = BwSegmented.row_of(_roof_box, pitch_words, HouseKit.RISES.find(rise))
	for i: int in _rises.size():
		var chosen: int = HouseKit.RISES[i]
		_rises[i].name = "roof_pitch_%d" % chosen
		_rises[i].pressed.connect(func() -> void: choose_rise(chosen))

	_told = Label.new()
	_told.name = "house_told"
	_told.theme_type_variation = &"FieldHelp"
	_told.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_told.custom_minimum_size = Vector2(200, 0)
	column.add_child(_told)


## Where each control of its panel is, by the name a browser check presses it
## by, while a tool is on (Main._page_controls tells those in sight): its
## looks, the height and its steps, the tiles and pitches, and its line on
## how to draw. Nothing named it, so no check could see the panel was never
## shown at a desk (uxaudit8 #2).
func controls_by_name() -> Dictionary:
	if not active() or panel == null:
		return {}
	var out: Dictionary = {"house_told": _told, "wall_height": _height}
	for button: Button in _looks + _roof_looks + _rises + _steps:
		out[str(button.name)] = button
	return out


## The − and + drawn a fingertip's size on a touch screen, as their targets
## are: sized for a finger, the buttons were 44 points with a 6-point glyph in
## each (uxaudit9 #1). Asked as the tool comes on: a browser tells its points
## only after the first frames.
func _size_steps() -> void:
	var tall: float = Phone.px(get_viewport(), STEP_POINTS) if Phone.on() and is_inside_tree() else 12.0
	for i: int in _steps.size():
		Icons.glyph_button(_steps[i], str(_steps[i].get_meta(&"glyph", "")), _steps[i].tooltip_text, tall)


## How tall the − and + are on a touch screen, in points.
const STEP_POINTS := 16.0


func _step_button(named: String, glyph: String, words: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = named
	button.theme_type_variation = &"StepperButton"
	button.custom_minimum_size = Vector2(32, BwTokens.CONTROL_SMALL)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = words
	Icons.glyph_button(button, glyph, words)
	button.pressed.connect(action)
	return button


# -- the ghost ----------------------------------------------------------------------


## The wall a drag would lay, drawn as a see-through slab a leg, in the
## colour it would be.
func _draw_path(path: Array, base: int) -> void:
	var boxes: Array = []
	var tall: float = _courses_for(path) * HouseKit.COURSE * HouseKit.PLATE
	for leg: Array in HouseKit.legs_of(path):
		var a: Vector2i = leg[0]
		var b: Vector2i = leg[1]
		var lo := Vector3(mini(a.x, b.x) * HouseKit.STUD, base * HouseKit.PLATE, mini(a.y, b.y) * HouseKit.STUD)
		var hi := Vector3((maxi(a.x, b.x) + 1) * HouseKit.STUD, base * HouseKit.PLATE + tall,
			(maxi(a.y, b.y) + 1) * HouseKit.STUD)
		boxes.append(AABB(lo, hi - lo))
	var colour: int = HouseKit.WHITE if look == "timber" else (HouseKit.LBG if look == "stone" else _brick_colour())
	_draw_boxes(boxes, colour)


func _draw_box(cells: Array) -> void:
	if cells.is_empty():
		return
	var lo: Vector2i = cells[0]
	var hi: Vector2i = cells[1]
	var y: float = _base * HouseKit.PLATE
	var a := Vector3((lo.x - 1) * HouseKit.STUD, y, (lo.y - 1) * HouseKit.STUD)
	var b := Vector3((hi.x + 2) * HouseKit.STUD, y + 4.0 * HouseKit.PLATE, (hi.y + 2) * HouseKit.STUD)
	_draw_boxes([AABB(a, b - a)], int(HouseKit.ROOFS[roof_look]["ridge_colour"]))


func _draw_boxes(boxes: Array, colour: int) -> void:
	while _ghosts.size() < boxes.size():
		var ghost := MeshInstance3D.new()
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.mesh = BoxMesh.new()
		var material := ShaderMaterial.new()
		material.shader = GHOST_SHADER
		material.set_shader_parameter("valid", true)
		ghost.material_override = material
		add_child(ghost)
		_ghosts.append(ghost)
	for k: int in _ghosts.size():
		var ghost: MeshInstance3D = _ghosts[k]
		ghost.visible = k < boxes.size()
		if not ghost.visible:
			continue
		var box: AABB = boxes[k]
		(ghost.mesh as BoxMesh).size = box.size
		ghost.transform = Transform3D(Basis.IDENTITY, box.get_center())
		(ghost.material_override as ShaderMaterial).set_shader_parameter("tint", library.color(colour).shown)
