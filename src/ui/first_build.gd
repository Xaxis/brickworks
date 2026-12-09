## Build your first model: a small house of eight parts, built with the person
## in the studio's own places (firstbuild4, docs/STUDIO_LAYOUT.md). Nothing
## of it stands over the model: the status line's left says the one next
## thing to do, the control that does it is ringed where it lives (a part's
## tile in Parts, a colour at the panel's foot, Rotate on the tool bar, Undo,
## the tab's Save; a phone's dock, Simple's tray and tools), and a ghost in
## the scene glows where the part goes, as a gizmo is drawn in it.
##
## Along the way it teaches what every model needs by doing it: take a part
## from Parts, colour it, put it down, turn one, take one back with Undo,
## and save. Tinkercad's Let's Learn guides a newcomer inside its editor with
## outlines where each shape goes; no LEGO tool guided a first build here.
## The first visit's welcome (FirstWelcome) offers it as its first door,
## Help, Take the tour again.
##
## What it reads is the model and the hand, never the input: a step is done
## when a part of its kind and colour stands where its ghost is, however it
## got there (a click, a tap, a drag out of the tray, a key), and Undo taking
## a part back takes the step back with it. What the hand lacks is the step:
## the part not in hand, Parts' tile of it is ringed; the hand's colour not
## the ghost's, that colour; its turn not the ghost's, the Rotate tool. While
## the pointer is over the ghost the part in hand is drawn onto it
## ([member Builder.magnet]), in the turn the hand has, so a click or a tap
## anywhere on the glowing part puts it there.
##
## Skip on the line ends it in one press and it is never offered again
## ("first_build" in ShellPrefs: "skipped" or "done"). At the end the house is
## the person's own model, saved under [constant MODEL_NAME] by their own
## press of Save, with Share ringed and Done on the line.
##
## firstbuild2 (12-06) built the house and its proofs on the old panels: a
## line in the strip over the model's top, its own Turn and Undo buttons, and
## a frame drawn round controls that no longer exist.
class_name FirstBuild
extends Node

## What the model is called, a number after it where a saved one has it
## already (ModelStore.begin).
const MODEL_NAME := "My first house"
const WHITE := 15
const RED := 4
## The house, a part a step: [part, colour, quarter turns about up, the
## corner nearest the origin in studs across, courses up and studs back].
## A 2 x 4 brick's quarter turns are counted in twos (its half turn is the
## same brick); a slope's row is found from its studs ([method _plan]), and
## its x the place along the ridge. Two bricks side by side, two across them
## (the turn), and a red roof of four 2 x 2 slopes back to back: two as they
## come, two turned round. Every part is in Simple's tray as well as Full's
## Parts (SimpleLayer.GROUPS): a 2 x 4 slope is not, and Simple's house
## stopped at its roof.
const HOUSE: Array = [
	["3001", WHITE, 0, Vector3i(0, 0, 0)],
	["3001", WHITE, 0, Vector3i(0, 0, 2)],
	["3001", WHITE, 1, Vector3i(0, 1, 0)],
	["3001", WHITE, 1, Vector3i(2, 1, 0)],
	["3039", RED, 0, Vector3i(0, 2, 0)],
	["3039", RED, 0, Vector3i(2, 2, 0)],
	["3039", RED, 2, Vector3i(0, 2, 2)],
	["3039", RED, 2, Vector3i(2, 2, 2)],
]
## The roof's slope.
const SLOPE := "3039"
## What each part's step says once the hand is ready, by index, and after
## which part Undo is taught.
const TEACH: Array[String] = ["put", "again", "across", "same", "roof", "roof", "round", "round"]
const UNDO_AFTER := 3
## LDU: a stud's pitch, a brick's course, a stud's height over its top.
const STUD := 20.0
const COURSE := 24.0
const STUD_TALL := 4.0
## How far round a ghost, in LDU, the pointer draws the hand onto it.
const PULL := 6.0
## How many studs round the house the view keeps as the build starts.
const AROUND := 3.0
## How far over its place a part still being seated may be, in LDU: Simple
## seats one from SimpleLayer.SEAT_LDU (14) over, named here, not read from
## it, so the first screen does not compile all of Simple.
const SEATING := 15.0
## Under this many units across, the line's step tag goes and its words
## wrap: a phone's.
const NARROW := 600.0
## The ghost's glow: its least and most, and one breath in ms.
const GLOW_LOW := 0.28
const GLOW_HIGH := 0.62
const BREATH_MS := 1400.0
## How long the end stays on the line by itself, in ms, before it goes.
const END_STAYS_MS := 20000

## Kept for the probes that set it: nothing is offered by itself now, the
## welcome is the one offer.
static var offered_for_probe: bool = false

var shell: Shell

## Where it is: -1 not running, a part's index, HOUSE.size() for Save, and
## HOUSE.size() + 1 at the end.
var _at: int = -1
## Undo's lesson: 0 not yet, 1 asked, 2 taken back (put it back), 3 done.
var _undo: int = 0
## Each step's [part, colour, Transform3D, AABB, turns that count]; made
## once the plate is there.
var _targets: Array = []
## Which of the house's parts stand where their ghosts are.
var _standing: Array[bool] = []
## A part on the plate where no ghost is.
var _astray: bool = false
## Begun asked File, New for a baseplate of its own; begun when it is.
var _waiting_for_new: bool = false
## Saved since the Save step began.
var _saved: bool = false
var _tick: int = 0
## When it began and ended, in ticks, for a check: -1 till then.
var began_ms: int = -1
var ended_ms: int = -1
## What the line says now, and the lesson it is ("pick", "colour", "turn",
## "put", "undo", "save", "end"...), for a check.
var lesson: String = ""
## The control ringed now, or null, and the lesson it was found for.
var lit: Control = null
var _lit_for: String = ""

## The line in the status bar's left: the step, the words, Skip or Done.
var _line: HBoxContainer
var _tag: Label
var _words: Label
var _skip: Button
var _done: Button
var _ring: Ring
var _ghost: MeshInstance3D
var _glow: ShaderMaterial


## The ring round the control a step names: drawn over the frame, at that
## control alone, taking no click. Never over the model: every control it
## rings lives in a zone of the frame.
class Ring extends Control:
	var rect: Rect2 = Rect2()
	var colour: Color = Color("#f2c230")
	var breath: float = 1.0

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func light(at: Rect2, now: float) -> void:
		if at.is_equal_approx(rect) and is_equal_approx(now, breath):
			return
		rect = at
		breath = now
		queue_redraw()

	func _draw() -> void:
		if not rect.has_area():
			return
		var halo := StyleBoxFlat.new()
		halo.draw_center = false
		halo.border_color = Color(colour, 0.22 * breath)
		halo.set_border_width_all(4)
		halo.set_corner_radius_all(10)
		draw_style_box(halo, rect.grow(3.0))
		var edge := StyleBoxFlat.new()
		edge.bg_color = Color(colour, 0.08)
		edge.border_color = Color(colour, 0.65 + 0.35 * breath)
		edge.set_border_width_all(2)
		edge.set_corner_radius_all(8)
		draw_style_box(edge, rect)


## The ghost's look: the part in its colour, see-through and breathing, drawn
## over what is there so a ghost behind a wall still shows where it goes.
const GLOW_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, depth_test_disabled, cull_back, unshaded;
uniform vec3 tint : source_color = vec3(1.0);
uniform float glow = 0.5;
void fragment() {
	vec3 normal = normalize(NORMAL);
	float lit = clamp(dot(normal, normalize(vec3(-0.35, 0.8, 0.5))), 0.0, 1.0);
	float rim = pow(1.0 - abs(dot(normal, vec3(0.0, 0.0, 1.0))), 2.0);
	ALBEDO = mix(tint * (0.7 + 0.3 * lit), vec3(1.0, 0.86, 0.3), 0.25 + 0.35 * rim);
	ALPHA = glow * (0.75 + 0.25 * rim);
}
"""


func _ready() -> void:
	name = "FirstBuild"
	_line = HBoxContainer.new()
	_line.name = "first_build_line"
	_line.visible = false
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_line.add_theme_constant_override("separation", 10)
	_tag = Label.new()
	_tag.name = "first_build_step"
	_tag.theme_type_variation = &"StatusText"
	_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tag.add_theme_color_override("font_color", Color("#f2c230"))
	_line.add_child(_tag)
	_words = Label.new()
	_words.name = "first_build_words"
	_words.theme_type_variation = &"StatusText"
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.clip_text = true
	_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_words.custom_minimum_size = Vector2(80, 0)
	# Read out as it changes, as the status line's own words are.
	_words.accessibility_name = "Next step"
	_words.accessibility_live = AccessibilityServer.LIVE_POLITE
	_line.add_child(_words)
	_done = _button("Done", "End the first model here: it is yours")
	_done.pressed.connect(func() -> void: stop("done"))
	_line.add_child(_done)
	_skip = _button("Skip", "End it here. Help, Take the tour brings it back.")
	_skip.pressed.connect(func() -> void: stop("skipped"))
	_line.add_child(_skip)
	shell.status.set_guide(_line)
	_ring = Ring.new()
	_ring.name = "FirstBuildRing"
	_ring.visible = false
	shell.app.get_node("HUD").add_child(_ring)
	_glow = ShaderMaterial.new()
	_glow.shader = Shader.new()
	_glow.shader.code = GLOW_SHADER
	_ghost = MeshInstance3D.new()
	_ghost.name = "FirstBuildGhost"
	_ghost.material_override = _glow
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	shell.builder.add_child(_ghost)
	# Another model opened under it (File, Open, a file picked or dropped, a
	# session's open_model): the house is not that model's, and it ends
	# there, kept as skipped, never laid over somebody's model.
	shell.bar.opened.connect(func(_bricks: int) -> void:
		if is_running():
			stop("skipped"))
	shell.bar.started_new.connect(func() -> void:
		if _waiting_for_new:
			_waiting_for_new = false
			_room_made())
	shell.store.saved.connect(func(_name: String) -> void: _saved = true)
	# The end goes once the person builds on: their house now.
	shell.builder.placed.connect(func(_id: int, _part: String) -> void:
		if _at > HOUSE.size():
			stop("done"))
	set_process(false)


## The ghost's look drawn once at no size where the camera looks (LookWarm):
## a browser links its shader the frame it is first drawn, and that frame
## was the press of the welcome's first door.
func warm(mesh: Mesh, at: Vector3) -> void:
	if is_running() or mesh == null:
		return
	_ghost.mesh = mesh
	_ghost.transform = Transform3D(Basis().scaled(Vector3.ONE * 0.001), at)
	_ghost.visible = true
	await RenderingServer.frame_post_draw
	if not is_running():
		_ghost.visible = false


## The line's quiet buttons, the status line's own (its Show in folder).
func _button(words: String, tip: String) -> Button:
	var button := Button.new()
	button.text = words
	button.name = "first_build_" + words.to_lower()
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.theme_type_variation = &"QuietButton"
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.visible = false
	return button


# -- begun, ended ---------------------------------------------------------------------

## Whether the welcome may offer it: never once it was done or skipped, and
## never in a window that only looks.
func offerable() -> bool:
	var kept: String = str(ShellPrefs.value("first_build"))
	return not shell.read_only and kept != "done" and kept != "skipped"


## Help, Take the tour, and the welcome's first door: the house begun on a
## plate of its own, in the controls in use. Under way already, it carries
## on.
func start() -> void:
	begin()


func begin() -> void:
	if is_running() or _waiting_for_new:
		return
	# A plate of its own: the example car of a first visit, untouched, comes
	# off (Main._make_room); somebody's model stays, and File, New asks first
	# when it is not saved as it is.
	if _room_here():
		_room_made()
		return
	_waiting_for_new = true
	shell.bar.ask_for_new()


func stop(how: String = "skipped") -> void:
	_waiting_for_new = false
	if is_running():
		_put_away()
	ShellPrefs.put("first_build", how)


## Kept for Main, which put the old offer away: ends it without a mark.
func _withdraw() -> void:
	_waiting_for_new = false
	if is_running():
		_put_away()


func _put_away() -> void:
	_at = -1
	lesson = ""
	_line.visible = false
	_ring.visible = false
	lit = null
	_ghost.visible = false
	set_process(false)
	if shell.builder.magnet == _magnet:
		shell.builder.magnet = Callable()


func is_running() -> bool:
	return _at >= 0


## Where it is, for a check: the lesson on the line ("pick", "colour",
## "turn", "put", "again", "undo", "back", "save", "end"...), or "" when it
## is not running.
func step_name() -> String:
	return lesson if _at >= 0 else ""


## Which part it is at, 0 to 5, 6 at Save, 7 at the end, -1 when not running.
func step_index() -> int:
	return _at


## Where the ghost of [param at] stands and what it is, for a check:
## {part, colour, at (Transform3D), box (AABB)}; {} before the plate is read.
func target(at: int) -> Dictionary:
	if at < 0 or at >= _targets.size():
		return {}
	var t: Array = _targets[at]
	return {"part": t[0], "colour": t[1], "at": t[2], "box": t[3]}


## The house's parts that stand where their ghosts are.
func standing() -> int:
	return _standing.count(true)


## What the line says now, for a check: {step, words, lesson, lit (the ringed
## control's name or "")}.
func said() -> Dictionary:
	return {"step": _tag.text if _tag.visible else "", "words": _words.text, "lesson": lesson,
		"lit": str(lit.name) if lit != null else ""}


## Every line it can say, for a check of its words: each lesson with a
## finger's words and a mouse's, and the end.
func cards() -> Array:
	var out: Array = []
	for touch: bool in [true, false]:
		for one: String in ["pick", "colour", "turn", "undo", "back", "astray", "save"] + TEACH:
			out.append([_title_for(0), _say(one, touch, "3001", WHITE)])
	out.append([_end_title(), _end_words()])
	return out


## Its buttons, for a check to press them as a person does.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	for button: Button in [_skip, _done]:
		if button.is_visible_in_tree():
			out[button.name] = button
	return out


## Whether the baseplate holds nothing of the person's.
func _room_here() -> bool:
	if bool(shell.app.call("car_untouched")):
		return true
	return _model().is_empty() and shell.store.title == ModelStore.UNTITLED


func _room_made() -> void:
	shell.app.call("_make_room", MODEL_NAME)
	_at = 0
	_undo = 0
	_saved = false
	_targets.clear()
	_standing.clear()
	_astray = false
	began_ms = Time.get_ticks_msec()
	ended_ms = -1
	_line.visible = true
	shell.builder.magnet = _magnet
	# Parts in sight, where the window shows its left panel or its dock.
	_show_parts()
	set_process(true)
	_read()
	_follow()


# -- the house on the plate ---------------------------------------------------------

## Each step's place, worked out once the plate is there: the house in the
## middle of it, on its studs.
func _plan() -> bool:
	var plate: AABB = _plate()
	if plate.size == Vector3.ZERO:
		return false
	var library: PartLibrary = shell.builder.library
	var top: float = plate.end.y - STUD_TALL
	# The house's corner on the plate's stud grid, the house in its middle.
	var across: float = plate.position.x + roundf((plate.size.x * 0.5 - 2.0 * STUD) / STUD) * STUD
	var back: float = plate.position.z + roundf((plate.size.z * 0.5 - 2.0 * STUD) / STUD) * STUD
	# The roof: slopes back to back, the ridge along the house's middle as
	# the slope comes into the hand, so the first row needs no turn and the
	# second is turned round. Which way a slope goes down is read off its
	# studs, along x or z: a square slope's box does not say.
	var high: float = 1.0
	var deep_on_x: bool = false
	for step: Array in HOUSE:
		var part: Lbm.PartMesh = library.mesh_for(str(step[0]))
		if part == null:
			return false
		if str(step[0]) == SLOPE:
			var on_x: float = _high_side(part, true)
			var on_z: float = _high_side(part, false)
			deep_on_x = absf(on_x) > absf(on_z)
			high = on_x if deep_on_x else on_z
	_targets.clear()
	for n: int in HOUSE.size():
		var step: Array = HOUSE[n]
		var id: String = step[0]
		var part: Lbm.PartMesh = library.mesh_for(id)
		var turns: int = int(step[2])
		var cell: Vector3i = step[3]
		var counting: Array = [posmod(turns, 4)]
		if id == SLOPE:
			# Its high side at the ridge, the house's middle: those as they
			# come on the side their high side looks away from, those turned
			# round on the other; along the ridge by the step's x.
			var low_half: int = 0 if (high > 0.0) == (turns == 0) else 2
			if deep_on_x:
				cell = Vector3i(low_half, cell.y, cell.x)
			else:
				cell = Vector3i(cell.x, cell.y, low_half)
		else:
			counting.append(posmod(turns + 2, 4))
		var basis: Basis = BrickLattice.basis_for("up", turns)
		var turned: AABB = Transform3D(basis, Vector3.ZERO) * part.bounds
		var corner := Vector3(across + cell.x * STUD, top + cell.y * COURSE, back + cell.z * STUD)
		var at := Transform3D(basis, corner - turned.position)
		_targets.append([id, int(step[1]), at, at * part.bounds, counting])
	return true


## Which way a slope's high side is along its depth (x where [param on_x],
## else z), as its top studs against its middle: a slope's studs are along
## its high side.
static func _high_side(part: Lbm.PartMesh, on_x: bool) -> float:
	var top: float = -INF
	for connector: Lbm.Connector in part.connectors:
		if connector.axis.y > 0.9:
			top = maxf(top, connector.position.y)
	var sum: float = 0.0
	var counted: int = 0
	for connector: Lbm.Connector in part.connectors:
		if connector.axis.y > 0.9 and absf(connector.position.y - top) < 0.5:
			sum += connector.position.x if on_x else connector.position.z
			counted += 1
	var middle: Vector3 = part.bounds.get_center()
	return sum / maxf(1.0, counted) - (middle.x if on_x else middle.z)


## The baseplate's box in the world: the model's scenery.
func _plate() -> AABB:
	var library: PartLibrary = shell.builder.library
	for brick: BrickWorld.Brick in shell.world.bricks():
		if shell.store.scenery.has(brick.id):
			var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
			if part != null:
				return brick.transform * part.bounds
	return AABB()


## The model's parts as they are: id -> [part, colour, place], the
## baseplate it stands on left out.
func _model() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in shell.world.bricks():
		if not shell.store.scenery.has(brick.id):
			out[brick.id] = [brick.part_id, brick.color_code, brick.transform]
	return out


## The quarter turn about up of [param basis], 0 to 3, as
## BrickLattice.basis_for makes it; -1 for one tipped.
static func _quarters(basis: Basis) -> int:
	if basis.y.dot(Vector3.UP) < 0.9:
		return -1
	for n: int in 4:
		if BrickLattice.basis_for("up", n).x.dot(basis.x) > 0.9:
			return n
	return -1


## The view on the house's footprint, [constant AROUND] studs round it, as
## its plan is first made: on a phone the whole 48-stud plate left the house
## a speck at its middle (the lead, 12-07, 390_dark_07_turn_2). The same rule
## at every size.
func _frame_house() -> void:
	if _targets.is_empty() or shell.camera == null:
		return
	var box: AABB = _targets[0][3]
	for t: Array in _targets:
		box = box.merge(t[3])
	shell.camera.frame(box.grow(AROUND * STUD))


## Which parts of the house stand where their ghosts are, and whether a part
## is on the plate where none is.
func _read() -> void:
	if _targets.is_empty():
		if not _plan():
			return
		_frame_house()
	var model: Dictionary = _model()
	var used: Dictionary = {}
	_standing.resize(HOUSE.size())
	for n: int in _targets.size():
		_standing[n] = false
		var t: Array = _targets[n]
		for id: int in model:
			if used.has(id):
				continue
			var part: Array = model[id]
			if str(part[0]) != str(t[0]) or int(part[1]) != int(t[1]):
				continue
			var at: Transform3D = part[2]
			if at.origin.distance_to((t[2] as Transform3D).origin) > 1.0:
				continue
			if not (t[4] as Array).has(_quarters(at.basis)):
				continue
			_standing[n] = true
			used[id] = true
			break
	# Astray: a part standing where no ghost is. One still coming down onto
	# its studs (Simple seats a part from SEATING LDU over 160 ms) is not.
	_astray = false
	for id: int in model:
		if used.has(id):
			continue
		var at: Vector3 = (model[id][2] as Transform3D).origin
		var seating: bool = _targets.any(func(t: Array) -> bool:
			var goes: Vector3 = (t[2] as Transform3D).origin
			return Vector2(at.x - goes.x, at.z - goes.z).length() <= 1.0 and at.y - goes.y > -1.0 \
				and at.y - goes.y <= SEATING)
		if not seating:
			_astray = true
			break


# -- each frame -----------------------------------------------------------------------

func _process(_delta: float) -> void:
	if not is_running():
		set_process(false)
		return
	if _at < HOUSE.size():
		var breath: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / BREATH_MS * TAU)
		_glow.set_shader_parameter("glow", lerpf(GLOW_LOW, GLOW_HIGH, breath))
	elif _at > HOUSE.size() and Time.get_ticks_msec() - ended_ms > END_STAYS_MS:
		stop("done")
		return
	_tick += 1
	if _tick % 4 == 0:
		_step()
	_follow()


## Where the house is now, from the model: the first part not standing where
## it goes, Undo's lesson once the fourth is down, Save when all are, the end
## once saved.
func _step() -> void:
	if _at > HOUSE.size():
		return
	if _at == HOUSE.size():
		if _saved and not shell.store.has_unsaved_work():
			_end()
		return
	_read()
	if _standing.is_empty():
		return
	var first: int = _standing.find(false)
	if first < 0:
		first = HOUSE.size()
	match _undo:
		0:
			if first > UNDO_AFTER:
				_undo = 1
		1:
			if not _standing[UNDO_AFTER]:
				_undo = 2
		2:
			if _standing[UNDO_AFTER]:
				_undo = 3
	if _undo == 1:
		first = UNDO_AFTER + 1
	if first != _at:
		_at = first
		if _at >= HOUSE.size():
			_all_standing()


## Every part where it goes: the hand emptied, and Save the step.
func _all_standing() -> void:
	_ghost.visible = false
	if shell.builder.magnet == _magnet:
		shell.builder.magnet = Callable()
	var simple: Node = _simple()
	if simple != null:
		simple.call("choose", "", -1)
	elif shell.verbs != null:
		shell.verbs.set_mode("select")
	_saved = false


func _end() -> void:
	_at = HOUSE.size() + 1
	ended_ms = Time.get_ticks_msec()
	ShellPrefs.put("first_build", "done")


## The part in hand now: Simple's tray choice, or Full's.
func _held() -> String:
	var simple: Node = _simple()
	if simple != null:
		return str(simple.call("chosen_brick"))
	if shell.builder.is_carrying():
		return ""
	var verbs: EditVerbs = shell.verbs
	if verbs == null or not verbs.shows_ghost():
		return ""
	return shell.builder.held_part


## The colour the hand puts parts down in: Simple's chosen, or Full's.
func _held_colour() -> int:
	var simple: Node = _simple()
	if simple != null:
		return int(simple.call("chosen_colour"))
	return shell.builder.held_color


func _simple() -> Node:
	if StringName(shell.app.call("controls_layer")) != &"simple":
		return null
	return shell.app.get("_simple")


func _phone() -> Node:
	return shell.app.get("_phone")


## The hand drawn onto the step's ghost while the pointer is over it, in the
## hand's own turn: [member Builder.magnet]. Null leaves the aim as it is.
func _magnet(origin: Vector3, direction: Vector3, part: String, basis: Basis) -> Variant:
	if _at < 0 or _at >= _targets.size() or _undo == 1:
		return null
	var t: Array = _targets[_at]
	if part != str(t[0]):
		return null
	if (t[3] as AABB).grow(PULL).intersects_ray(origin, direction) == null:
		return null
	return Transform3D(basis, (t[2] as Transform3D).origin)


## Whether a press at [param at] on the screen is on the step's ghost with its
## part in hand: Simple puts it down at once there (SimpleLayer._release),
## where elsewhere a finger's first tap shows its ghost.
func catches(at: Vector2, part: String) -> bool:
	if _at < 0 or _at >= _targets.size() or _undo == 1 or part != str(_targets[_at][0]):
		return false
	var camera: CadCamera = shell.camera
	return (_targets[_at][3] as AABB).grow(PULL).intersects_ray(
		camera.ray_origin(at), camera.ray_normal(at)) != null


# -- what it says, and rings ----------------------------------------------------------

## The lesson the line is at, from the house and the hand.
func _lesson() -> String:
	if _at > HOUSE.size():
		return "end"
	if _at == HOUSE.size():
		return "save"
	if _undo == 1:
		return "undo"
	if _astray:
		return "astray"
	var t: Array = _targets[_at] if _at < _targets.size() else HOUSE[_at]
	if _held() != str(t[0]):
		return "pick"
	if _held_colour() != int(t[1]):
		return "colour"
	if _at < _targets.size() and _turned_wrong():
		return "turn"
	if _undo == 2 and _at == UNDO_AFTER:
		return "back"
	return TEACH[_at]


func _follow() -> void:
	if _at < 0:
		return
	lesson = _lesson()
	var ending: bool = lesson == "end"
	var touch: bool = _touch()
	var part: String = str(HOUSE[mini(_at, HOUSE.size() - 1)][0])
	var colour: int = int(HOUSE[mini(_at, HOUSE.size() - 1)][1])
	var tag: String = _end_title() if ending else (atr("Save") if lesson == "save" else _title_for(_at))
	var words: String = _end_words() if ending else _say(lesson, touch, part, colour)
	if _tag.text != tag:
		_tag.text = tag
	if _words.text != words:
		_words.text = words
		_words.tooltip_text = words
	var narrow: bool = shell.app.get_viewport().get_visible_rect().size.x < NARROW
	_tag.visible = not narrow or ending
	# Wrapped on a phone, over two lines: cut, "Tap Parts, then Brick 2×4"
	# lost the part.
	var wrap: int = TextServer.AUTOWRAP_WORD_SMART if narrow else TextServer.AUTOWRAP_OFF
	if _words.autowrap_mode != wrap:
		_words.autowrap_mode = wrap
		_words.clip_text = not narrow
		# Wrapped, every line said: trimmed to the line's height, the words
		# went whole and the phone's line said nothing but Skip.
		_words.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if narrow \
			else TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_done.visible = ending
	_skip.visible = not ending
	# The ghost of the step, in its colour, where it goes.
	var showing: bool = _at < HOUSE.size() and _undo != 1 and _at < _targets.size()
	_ghost.visible = showing
	if showing:
		var t: Array = _targets[_at]
		var mesh: Lbm.PartMesh = shell.builder.library.mesh_for(str(t[0]))
		if mesh != null and _ghost.mesh != mesh.surfaces[0]:
			_ghost.mesh = mesh.surfaces[0]
		_ghost.transform = t[2]
		_glow.set_shader_parameter("tint", shell.builder.library.color(int(t[1])).shown)
	# What to ring, looked for a few times a second (every control by name is
	# a walk of the window); where it stands, every frame.
	if _tick % 6 == 0 or lesson != _lit_for:
		_lit_for = lesson
		lit = _target(lesson, part, colour)
	var ringed: bool = is_instance_valid(lit) and lit.is_visible_in_tree()
	_ring.visible = ringed
	if ringed:
		var inverse: Transform2D = _ring.get_global_transform().affine_inverse()
		var breath: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / BREATH_MS * TAU)
		_ring.light((inverse * lit.get_global_rect()).grow(2.0), breath)
	else:
		lit = null


## A finger's words where the controls are Simple's or a phone's, a mouse's
## in Full on a desktop.
func _touch() -> bool:
	return _phone() != null or (_simple() != null and DisplayServer.is_touchscreen_available())


func _title_for(at: int) -> String:
	return atr("Part %d of %d") % [mini(at, HOUSE.size() - 1) + 1, HOUSE.size()]


## One line for [param said], with a finger's words or a mouse's: [param part]
## and [param colour] the step's. Every control is named as it names itself:
## a command by the registry's word for its button (Commands: its short word,
## as a phone's row, Simple's bar and the tool bar say it), a part as its tile
## says it (PartsBin.said_name), so a button renamed is said renamed (the
## audit's D1: Turn becomes Rotate everywhere).
func _say(said: String, touch: bool, part: String, _colour: int) -> String:
	var phone_full: bool = _phone() != null and _simple() == null
	var white: bool = _colour == WHITE
	var parts: String = _named("panel_parts")
	var piece: String = _part_said(part)
	match said:
		"pick":
			if phone_full:
				return atr("Tap %s, then %s.") % [parts, piece]
			return (atr("Tap %s in %s.") if touch else atr("Click %s in %s.")) % [piece, parts]
		"colour":
			if phone_full:
				var colour: String = _named("panel_colour")
				return (atr("Make it white: tap %s, then white.") if white
					else atr("The roof is red: tap %s, then red.")) % colour
			if touch:
				return atr("Make it white: tap white under the parts.") if white \
					else atr("The roof is red: tap red under the parts.")
			return atr("Make it white: click white under the parts.") if white \
				else atr("The roof is red: click red under the parts.")
		"turn":
			# The control rung (_target): a phone's or Simple's Turn, else the
			# tool bar's Rotate.
			if touch or _simple() != null:
				return (atr("Turn it to match the glow: tap %s.") if touch
					else atr("Turn it to match the glow: click %s.")) % _named("rotate_held")
			var key: String = Keymap.written("rotate_held")
			if key.is_empty():
				return atr("Turn it to match the glow: click %s.") % _named("mode_rotate")
			return atr("Turn it to match the glow: click %s, or press %s.") % [_named("mode_rotate"), key]
		"put":
			return atr("Tap the glowing brick to put yours there.") if touch \
				else atr("Click the glowing brick to put yours there.")
		"again":
			return atr("And one more beside it: tap the glowing brick.") if touch \
				else atr("And one more beside it: click the glowing brick.")
		"across", "same":
			return atr("The next one goes across: tap the glowing brick.") if touch \
				else atr("The next one goes across: click the glowing brick.")
		"roof", "round":
			return atr("Now the roof: tap the glowing slope.") if touch \
				else atr("Now the roof: click the glowing slope.")
		"undo":
			var undo: String = _named("undo")
			var undo_key: String = Keymap.written("undo")
			if touch:
				return atr("%s takes back what you did last: tap %s.") % [undo, undo]
			if undo_key.is_empty():
				return atr("%s takes back what you did last: click %s.") % [undo, undo]
			return atr("%s takes back what you did last: click %s, or press %s.") % [undo, undo, undo_key]
		"back":
			return atr("Gone, and just as easy to put back: tap the glowing brick.") if touch \
				else atr("Gone, and just as easy to put back: click the glowing brick.")
		"astray":
			return (atr("Not quite where the glow is: tap %s to take it back.") if touch
				else atr("Not quite where the glow is: click %s to take it back.")) % _named("undo")
		"save":
			var save: String = _named("save")
			if phone_full:
				# More, then the menu Save is in (File), then Save (_target).
				return atr("Every part is in. Save your house: tap %s, then %s, then %s.") \
					% [atr(Commands.MORE), _menu_of("save"), save]
			var save_key: String = Keymap.written("save")
			if touch:
				return atr("Every part is in. Save your house: tap %s.") % save
			if save_key.is_empty():
				return atr("Every part is in. Save your house: click the dot on its tab.")
			return atr("Every part is in. Save your house: click the dot on its tab, or press %s.") % save_key
	return ""


func _end_title() -> String:
	return atr("Your first house is built")


func _end_words() -> String:
	return atr("Saved as yours. Share it with %s, or keep building.") % _named("share")


## A command's word as its button says it, in the person's language: the
## registry's short word where it has one, else its words, as the tool bar
## labels a tool (CommandsAdapter.label). Its own name where the registry has
## none.
func _named(command: String) -> String:
	var found: Commands.Command = shell.command(command)
	if found == null:
		return command
	return atr(found.bar_label()).trim_suffix(" tool")


## The menu [param command] is in, as its title reads ("File"), for More's
## folded sections on a phone.
func _menu_of(command: String) -> String:
	for menu: Array in Commands.MENUS:
		if (menu[1] as Array).has(command):
			return atr(str(menu[0]))
	return ""


## A part's name as its tile says it (PartsBin.said_name), in the person's
## language.
func _part_said(part: String) -> String:
	var info: PartLibrary.PartInfo = shell.builder.library.parts.get(part)
	return PartsBin.said_name(info) if info != null else part


## The control [param said] names, where it lives in the controls in use.
func _target(said: String, part: String, colour: int) -> Control:
	var simple: Node = _simple()
	var phone: Node = _phone()
	# Every control by the name a check presses it by (Main._page_controls):
	# the frame's, the parts browser's, a phone's, Simple's.
	var named: Dictionary = shell.app.call("_page_controls")
	match said:
		"pick":
			if simple != null:
				return simple.call("tile_of", part)
			# A phone's Parts: its button, then the part's tile in its sheet.
			if phone != null and not named.has("phone_sheet_parts"):
				return named.get("phone_parts")
			# The parts finder the person sees (Main.parts_finder: the
			# browser in the left panel or a phone's sheet, or the old bin
			# where a phone's sheet still holds it): the part's tile scrolled
			# into sight, else its search.
			var finder: Node = shell.app.call("parts_finder")
			if finder != null and finder.has_method("show_part"):
				var shown: Variant = finder.call("show_part", part)
				if shown is Control:
					return shown
			return named.get("parts_search", named.get("part search"))
		"colour":
			if simple != null:
				return named.get("simple_colour_%d" % colour)
			if phone != null:
				# The part in hand's own colour first: its sheet lists what
				# the part comes in at the top, and the same colour among the
				# kinds lay under the sheet's foot, ringed where no one saw
				# it (tabpaint).
				var swatch: Control = named.get("phone_part_colour_%d" % colour,
					named.get("phone_swatch_%d" % colour))
				return swatch if swatch != null else named.get("phone_colour")
			return named.get("parts_hand_colour%d" % colour)
		"turn":
			if simple != null:
				return named.get("simple_tool_rotate_held", named.get("simple_turn"))
			if phone != null:
				return named.get("phone_turn")
			return named.get("tool_mode_rotate")
		"undo", "astray":
			if phone != null and simple == null:
				return named.get("phone_undo")
			return named.get("tool_undo", named.get("simple_undo"))
		"save":
			if phone != null and simple == null:
				# More, then its File (its menus open folded), then Save.
				if not named.has("phone_sheet_more"):
					return named.get("phone_more")
				var row: Control = named.get("phone_row_save")
				if row != null and row.is_visible_in_tree():
					return row
				return named.get("phone_section_file", named.get("phone_more"))
			return named.get("save", named.get("simple_save"))
		"end":
			return named.get("tool_share", named.get("phone_share", named.get("simple_share")))
	return null


## Whether the part in hand is the step's and turned so it would not stand
## as its ghost does.
func _turned_wrong() -> bool:
	if _at < 0 or _at >= _targets.size():
		return false
	# Simple's hand is the builder's too (SimpleLayer._take).
	var basis: Basis = BrickLattice.basis_for(shell.builder.held_face, shell.builder.held_rotation)
	return not (_targets[_at][4] as Array).has(_quarters(basis))


## Parts in sight for the first part: the left panel on its Parts tab where
## it was on another, and out where it was put away for the assistant or the
## inspector (a laptop's window, where the columns take turns: View, Parts,
## as a person would). Its first step rang a tile out of sight behind the
## assistant (columns_probe, redprobes 12-07).
func _show_parts() -> void:
	var frame: Node = shell.app.get("_frame")
	var left: Variant = frame.get("left") if frame != null else null
	if left is Control and (left as Control).has_method("choose"):
		(left as Control).call("choose", "Parts")
	# Full's desk alone: Simple has its own tray, and a phone its Parts sheet.
	var dock: Variant = shell.app.get("_bin_dock") if frame != null else null
	if dock is SideDock and not (dock as SideDock).is_open() and _simple() == null and _phone() == null:
		shell.run("panel_parts")
