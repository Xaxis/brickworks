## A first visit's first part, in hand (funnel, 2026-12-10).
##
## The first visit's Welcome (FirstWelcome) put away without the door that
## builds with the person (its ×, Escape, or Start from a blank plate) left a
## stranger on a bare green plate beside 10,466 parts, the one thing to do
## said in grey at the status line's far corner, under "Select: click lets
## go of the selection" at its other end. Of the 17 studio visits since the
## new studio that came up, 13 put no part down, 8 of them gone within 10 s
## of it coming up (bench/results/funnel-2026-12-10/FUNNEL.md).
##
## So a Brick 2×4 is put in their hand, as pressing its tile in Parts puts
## it (Main._on_part_chosen: the Place tool, the colour in hand), and one
## card over the plate's middle says what a click does: the first build's
## own card ([FirstBuild.Callout]), its tail at the middle of the plate, so
## the brick under the pointer and the words beside it say the same thing.
## The card names Parts for every other part, and its × ("Not now") puts the
## brick back and the Select tool in hand.
##
## Gone at the first part put down, however it went down; when the hand is
## no longer a part's (Escape, another tool); when another model is opened
## or the first build begins; and at its ×. Offered by Main only in Full
## (Simple has its own tray of big bricks), only over a bare plate, and only
## as the Welcome is answered, so a returning builder never meets it.
##
## Counted (web/tally.js): the panel first_part while the card is up, its ×
## as the press first_part_close, and the first part put down as the
## studio's first_part milestone, as any is.
class_name FirstPart
extends Node

## The part put in hand: the brick a first build starts with too.
const PART := "3001"
const TAG := "Your first part"
const SAY_MOUSE := "A Brick 2×4 is in your hand: click the baseplate to put it down. Parts has every other part."
const SAY_FINGER := "A Brick 2×4 is in your hand: tap the baseplate to put it down. Parts has every other part."
## The plate's middle the tail points at, as a box this many LDU across: a
## brick's own size, so the card stands beside where the brick goes.
const AIM := 40.0

var shell: Shell
var _callout: FirstBuild.Callout
var _close: Button
var _shown: bool = false
## The box on the screen the tail points at, and the frames that placed the card.
var _aim: Rect2 = Rect2()
var _placed: int = 0


func _ready() -> void:
	name = "FirstPart"
	_callout = FirstBuild.Callout.new()
	_callout.name = "FirstPartCallout"
	_callout.card.name = "first_part_card"
	_callout.visible = false
	_callout.tag.text = TAG
	_close = BwDialog.close_control(put_away, "Not now")
	_close.name = "first_part_close"
	_close.tooltip_text = "Put the brick back"
	# Its × in the middle of a finger's square ([method _place_card]).
	_close.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout.hold(_close)
	shell.app.get_node("HUD").add_child(_callout)
	# A part of the person's put down; never the baseplate a new model lays.
	shell.builder.placed.connect(func(id: int, _part: String) -> void:
		if not shell.store.scenery.has(id):
			_end())
	shell.bar.opened.connect(func(_bricks: int) -> void: _end())
	set_process(false)


## The brick in hand and the card over the plate.
func offer() -> void:
	# By a finger, its ghost at the plate's middle, where the card points,
	# until the first touch (Main._pointer): it stood where the Welcome's ×
	# was tapped, half off the plate (uxaudit9 #7).
	if _touch():
		shell.app.set("_aim_plate", true)
	shell.app.call("_on_part_chosen", PART)
	_callout.tag.text = atr(TAG)
	_callout.words.text = atr(SAY_FINGER if _touch() else SAY_MOUSE)
	_callout.side = ""
	_shown = true
	set_process(true)


## Not now: the card goes, and the brick with it: the Select tool, as
## Escape leaves the Place tool (the Place tool keeps the part for its next
## use, as it does for anybody's).
func put_away() -> void:
	if not _shown:
		return
	_end()
	if shell.verbs != null:
		shell.verbs.set_mode("select")


func is_shown() -> bool:
	return _shown


## What a check reads: whether it is up, the card's box and side, the box on
## the screen its tail points at, and how many frames placed it.
func page_state() -> Dictionary:
	return {"shown": _shown, "visible": _callout.visible, "card": _callout.drawn_rect(), "side": _callout.side,
		"squeezed": _callout.squeezed, "aim": _aim, "placed": _placed, "processing": is_processing()}


## Its × while it is up, for a check and the counter.
func controls_by_name() -> Dictionary:
	return {"first_part_close": _close} if _shown and _close.is_visible_in_tree() else {}


func _end() -> void:
	_shown = false
	_callout.visible = false
	shell.app.set("_aim_plate", false)
	set_process(false)


## Where a finger's first part waits on the screen: the plate's middle the
## card points at, or null where that is behind the camera.
func aim_point() -> Variant:
	var camera: Camera3D = shell.camera
	if camera == null or not camera.is_inside_tree():
		return null
	var middle: Vector3 = _plate_top()
	if camera.is_position_behind(middle):
		return null
	return camera.unproject_position(middle)


func _process(_delta: float) -> void:
	var guide: FirstBuild = shell.first_build
	if shell.verbs == null or shell.verbs.mode != "place" or shell.builder.held_part.is_empty() \
			or (guide != null and guide.is_running()):
		_end()
		return
	_place_card()


## The card beside the plate's middle, inside the model's room; hidden where
## the middle is behind the camera.
func _place_card() -> void:
	var camera: Camera3D = shell.camera
	if camera == null or not camera.is_inside_tree():
		_callout.visible = false
		return
	var middle: Vector3 = _plate_top()
	var box := AABB(middle - Vector3(AIM, 0.0, AIM) * 0.5, Vector3(AIM, 0.0, AIM))
	var screen := Rect2()
	var any: bool = false
	for corner: int in 8:
		var point: Vector3 = box.get_endpoint(corner)
		if camera.is_position_behind(point):
			continue
		var at: Vector2 = camera.unproject_position(point)
		screen = Rect2(at, Vector2.ZERO) if not any else screen.expand(at)
		any = true
	if not any:
		_callout.visible = false
		return
	_aim = screen
	_placed += 1
	# For a finger the × is a fingertip square, as a dialog's is (BwDialog):
	# the touch theme the card is dressed in pads its height to 44 and it
	# stood 30 wide (phone_flow at 390 and 430, 12-17). At a desk, its own.
	var least: Vector2 = Vector2.ONE * BwTokens.CONTROL_TOUCH if BwTheme.touch or BwTheme.surface_touch \
		else Vector2.ZERO
	if _close.custom_minimum_size != least:
		_close.custom_minimum_size = least
	_callout.place(screen, shell.app.call("_model_rect"))


## The middle of the plate's top: the baseplate the model stands on, else
## the ground's middle.
func _plate_top() -> Vector3:
	var library: PartLibrary = shell.builder.library
	for brick: BrickWorld.Brick in shell.world.bricks():
		if shell.store.scenery.has(brick.id):
			var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
			if part != null:
				var plate: AABB = brick.transform * part.bounds
				var centre: Vector3 = plate.get_center()
				# Up is +Y in the world (FirstBuild._plan's top is end.y).
				return Vector3(centre.x, plate.end.y, centre.z)
	return Vector3.ZERO


## A finger's words on a phone or a tablet, a mouse's at a desk.
func _touch() -> bool:
	return shell.app.get("_phone") != null or DisplayServer.is_touchscreen_available()
