## An orbit camera for looking at a model rather than standing in one.
##
## What moves it:
##
##   turn    middle-drag · right-drag · two fingers
##           · two fingers turned about each other (round the up)
##   slide   shift-middle-drag · shift and two fingers
##   zoom    wheel · pinch
##   fit     F for the selection, shift-F or Home for all of it
##
## The left button is not in that list and must not be. It places,
## removes and selects, and a camera that also claims it with a modifier
## takes a share of the one button the app is about. It used to claim it
## twice — alt to turn and space to slide — and space is also the key
## that presses whatever button was last clicked, so sliding the view
## after touching the toolbar fired Clear and took the model and its
## undo history with it.
##
## Three things make it feel like a CAD viewport rather than a camera
## that happens to orbit, and all three are about keeping the point you
## are pointing at where it is:
##
##   Turning goes around whatever is under the cursor when the drag
##   starts, not around the world origin and not around wherever the
##   focus happened to be left. Falling back to the middle of the model
##   when the cursor is over nothing.
##
##   Sliding is worked out at the depth of that same point, so the brick
##   you grabbed stays under the pointer for the whole drag rather than
##   drifting because the focus plane is somewhere else.
##
##   Zooming goes towards the pointer. Point at the corner you want a
##   closer look at and it stays put instead of sliding off the edge.
##
## It is a turntable, not a trackball: up stays up, and the pitch stops
## just short of straight down. A model sitting on a baseplate has an
## obvious up, and a free rotation that can roll it is a rotation
## nobody asked for. Build it asks for one: where a step's booklet page
## turns the model over, the turntable turns with it ([method look_from]'s
## up), and turns back when the step is left.
##
## Distances are in LDU, because everything here is. A 2x4 brick is 80
## wide and a big model runs to a few thousand, so the sensible viewing
## range covers three orders of magnitude and the zoom is geometric.
##
## The view is centred on the part of the window the model is seen in
## ([member seen]: between the columns, under the bars), not on the
## window, by shifting the lens: the frustum's offset in perspective, the
## camera slid in its own plane when straight-on, where sliding is the
## same thing. The window still draws all of it, so nothing moves but the
## picture. Godot's [method Camera3D.project_ray_normal] and
## [method Camera3D.project_position] assume a frustum centred on the
## window and are wrong for this one (0.09 rad out at the 168 units one
## column moves the middle; camera_probe): a ray from the screen is
## [method ray_origin] and [method ray_normal], which invert the
## projection the view is drawn with. [method Camera3D.unproject_position]
## is exact as it is. tests/test_lens.py keeps the engine's two out of src/.
class_name CadCamera
extends Camera3D

## Where the camera looks and orbits around, in LDU.
@export var focus: Vector3 = Vector3.ZERO
## How far back it sits, in LDU.
@export var distance: float = 400.0
@export var min_distance: float = 8.0
@export var max_distance: float = 40000.0

@export_group("Feel")
@export var orbit_speed: float = 0.6
@export var pan_speed: float = 1.0
@export var zoom_step: float = 1.12
## How quickly the view catches up with the input, per second.
##
## Smoothing is what stops a wheel's discrete clicks reading as jerks.
## It is also what makes a drag feel like it is on elastic, so this is
## fast enough to be invisible while dragging and slow enough to round
## off a wheel click: about a twentieth of a second to close the gap.
@export var smoothing: float = 34.0

# Positive pitch puts the camera above the model looking down, which is
# how you look at a build sitting on a table. Negative would show it from
# underneath — all studs and tube cavities.
const _DEFAULT_YAW := deg_to_rad(-35.0)
const _DEFAULT_PITCH := deg_to_rad(26.0)

var _yaw: float = _DEFAULT_YAW
var _pitch: float = _DEFAULT_PITCH
## Where the camera is going. Sent anywhere, it is woken to go there: at
## rest it sleeps (Wake), and the view is sent by keys, the connector, a
## Together peer and the app's own fits as well as by a drag.
var _target_yaw: float = _DEFAULT_YAW:
	set(value):
		_target_yaw = value
		set_process(true)
var _target_pitch: float = _DEFAULT_PITCH:
	set(value):
		_target_pitch = value
		set_process(true)
var _target_distance: float = 400.0:
	set(value):
		_target_distance = value
		set_process(true)
var _target_focus: Vector3 = Vector3.ZERO:
	set(value):
		_target_focus = value
		set_process(true)
## How the turntable is turned ([method look_from]'s up): the camera stands
## where its yaw and pitch put it, turned about the focus by this. Build it
## turns it where a step's booklet page turns the model, so a step whose
## parts go on from below is seen from under the model, its underside up on
## the screen, and a drag turns the model about its own turned up. The
## identity, the model's own up, everywhere else.
var _frame: Basis = Basis.IDENTITY
var _target_frame: Basis = Basis.IDENTITY:
	set(value):
		_target_frame = value
		set_process(true)
## The frame last told ([signal frame_turned]).
var _frame_told: Basis = Basis.IDENTITY

## What a drag is doing, and which button it belongs to.
##
## Kept as one state rather than two flags, and cleared by the button
## rather than by the modifier. Reading the modifier again at release
## was the bug: let go of alt before the button and neither arm of the
## release ran, so the camera stayed turning with nothing held and every
## later mouse move spun the view. The probe passed because it built a
## synthetic release with the modifier still down — the one sequence
## fingers do not perform.
enum Doing { NOTHING, ORBIT, SLIDE, ZOOM }

## Where a zooming drag began, which it zooms towards.
var _zoom_from: Vector2 = Vector2.ZERO
## Shift as the right button went down: it decides whether the drag that
## follows turns or slides.
var _right_shift: bool = false

var _doing: Doing = Doing.NOTHING
var _doing_with: int = 0
## The drag under way began over the second view (View, Split), and moves
## it rather than this one.
var _second_drag: bool = false
## A right button held down that has not yet moved far enough to count
## as a turn rather than a click.
var _dragging_right: bool = false
var _right_travel: float = 0.0
## How far away the thing being dragged is, so sliding keeps pace with
## it rather than with the focus plane.
var _grab_depth: float = 0.0

## Ask what is under a point on the screen. Set by whoever owns the
## scene; it takes a screen position and returns a Vector3 in the world
## or null. Without it the pivot falls back to the middle of the model,
## which is where this camera always turned.
var pick: Callable = Callable()

## Ask whether a point on the screen is over the interface rather than
## the model. Set by whoever owns the scene; it takes a screen position
## and returns a bool. Nothing that begins there is the camera's: see
## [method _begins_over_interface].
var over_interface: Callable = Callable()

## The same question for a wheel, a swipe or a pinch, which only a control
## that scrolls keeps: over the model's room the view cube, Simple's round
## buttons and the rest that float there let it through (Main._wheel_kept).
## The cube kept every wheel and pinch until zoomfix (12-09).
var wheel_kept: Callable = Callable()

## What turning is going around, and whether there is one. Apart from
## the focus: see [method _pivot_on].
var _pivot: Vector3 = Vector3.ZERO
var _has_pivot: bool = false

## Whether to draw a mark on the pivot. True only while turning.
var pivot_shown: bool = false

## The part of the window the model is seen in, in the viewport's own
## units (a control's global rect, an event's position). Set by whoever
## owns the scene; it takes nothing and returns a Rect2. The view is
## centred on it and framed to fill it. Without it, the whole window.
var seen: Callable = Callable()

## What lies over [member seen]'s rect, in the same units: an Array of
## Rect2 (Simple's bars and round buttons, Full's notices strip). Set by
## whoever owns the scene; it takes nothing. A framing fits the model into
## the part of the seen rect none of them lies over ([method clear_rect]),
## the lens still centred on the whole rect, so a bar coming or going never
## slides the model by itself. Framed to the whole, a stack of eleven bricks
## opened under First steps and the month's challenge had its top under them
## (drawn, nightreds 2026-11-24), and on an iPad in Simple a house's top
## bricks lay under the challenge's line (framefit, 2026-12-04).
var over: Callable = Callable()

## What floats over [member seen]'s rect, as [member over]'s: an Array of
## Rect2 (Simple's round buttons, its line of what a finger does next, the
## empty plate's offers). Unlike [member over]'s bars, they never take the
## model's size: a framing by corners keeps the model clear of them only where
## that draws it no smaller than its box framed in the seen rect (as Simple
## framed it before framefit2), or as large as it goes in the room [member
## over] leaves where that is less. Where the room is too short
## for that, the model keeps that size, as near the part clear of them as the
## room lets it, and they lie over its edge ([method _round_floats]). Kept
## clear at any cost, at 390 x 844 with text at 130% the empty plate was
## drawn a third of the width across, under the hint, Start from a picture
## and Undo and Redo stacked up the room, and a walk's ten drags all missed it
## (framefit3).
var floats: Callable = Callable()

## Whether the last framing by corners kept the model at its least size with
## what [member floats] lying over its edge, the part clear of them too small
## ([method _round_floats]); false where it is clear of them. framefit's
## probe judges the middle only where it is clear.
var kept_size: bool = false

## Where the middle of the lens is on the screen, from the middle of the
## window, in the viewport's units. It eases to the middle of
## [method seen_rect], and holds still while a button or a finger is down
## so a column folding mid-drag cannot pull the model from under the
## pointer.
var _shift: Vector2 = Vector2.ZERO
## Whether the lens has been put on a real seen rect yet: the first one is
## taken at once rather than eased into, or the model would slide in from
## the window's middle as the app opened.
var _shift_known: bool = false
## The lens as last put on the camera, so a lens at rest sets nothing.
var _lensed: Array = []

## The lens moved on with nothing held: what is under a still pointer is
## not what was.
signal lens_moved
## The view framed a box (a model opened, Fit, the usual view), about
## [param focus]: the second view's own place comes along (SplitView).
signal framed(focus: Vector3)
## The turntable turned to [param frame] on its way to [method look_from]'s
## up, each frame it moves: what lights the model turns with it (main.gd),
## so a model seen turned over is lit on the side that is up on the screen.
signal frame_turned(frame: Basis)


## Where the mark goes.
func pivot() -> Vector3:
	return _pivot if _has_pivot else focus


## A drag is turning the view.
func is_turning() -> bool:
	return _doing == Doing.ORBIT


## A drag is sliding it.
func is_sliding() -> bool:
	return _doing == Doing.SLIDE


## A button is holding the view: turning, sliding or zooming it.
func is_dragging() -> bool:
	return _doing != Doing.NOTHING


## The view is on the move: held by a drag or two fingers, or posed anew
## in this frame or the last. What is worked out from where it looks for a
## page or another tab, never drawn, can wait until it rests: on a phone
## turning a frame every 400 ms, "twice a second" was every frame
## (idleframes).
func is_moving() -> bool:
	return _doing != Doing.NOTHING or _touches.size() >= 2 \
		or Engine.get_process_frames() - _posed_frame <= 1


## The process frame the pose was last put on the camera in.
var _posed_frame: int = -10


## The right button is down and has not moved far enough to be a turn,
## so letting go now is a click and takes a brick off.
func right_pending() -> bool:
	return _dragging_right and _doing == Doing.NOTHING


## How long the pointer goes on saying what a wheel notch, a swipe or a
## key did, in milliseconds. Each of those is over in an instant, and a
## cursor that changed for one frame would be a flicker rather than an
## answer; this is long enough to read and short enough that it is gone
## by the time the hand moves on.
const MOMENT_MS := 350

var _moment: String = ""
var _moment_until: int = 0


## What the view did a moment ago without a button held — "orbit",
## "slide", "zoom_in", "zoom_out" — or "" once that has passed. Drags
## are not in it: they are [method is_turning] and [method is_sliding]
## for exactly as long as they last, and a turn that went on claiming
## the pointer after its button came up would be a stale cursor.
func moment() -> String:
	return _moment if Time.get_ticks_msec() < _moment_until else ""


func _note(kind: String) -> void:
	_moment = kind
	_moment_until = Time.get_ticks_msec() + MOMENT_MS


## Fingers currently down, by the index the system gives each one.
##
## Tracked here rather than relying on the engine's mouse emulation,
## which turns one finger into a left button and so cannot tell a drag
## meant to turn the model from a tap meant to place a brick — it would
## do both, and place a brick wherever the turn happened to end.
var _touches: Dictionary = {}
## How far apart two fingers were last frame, for the pinch.
var _spread: float = 0.0

# Just under a right angle: letting the camera reach straight down makes
# the yaw axis degenerate and the view spin unpredictably.
const _PITCH_LIMIT := deg_to_rad(89.0)

## The plane the model stands on, y in LDU (Main gives the floor's, 0), or
## NAN where there is none: a picture's camera, a probe's own. While the
## model is the right way up its floor shows, and no drag, finger, wheel,
## key or Fit takes the eye from over it to under it: seen from under the
## floor the baseplate covers the model, the grid and the shadow are drawn
## from behind. A phone's hundred random two-finger gestures left the eye
## under the floor 46-56 times, and Fit kept the tilt and left it there; a
## mouse's right drag 800 px down put it 832 LDU under the car at 89°
## (viewfloor_probe, 2026-11-19). A view chosen from below (the view
## cube's Bottom, a saved view, the owner's in Together) stays as chosen,
## and a drag from there comes up through the floor but goes no further
## down; turned over (Build's steps from below, [method look_from]) the
## floor is put aside and the view goes anywhere.
var floor_at: float = NAN
## The box round what is built, for [method _keep_near_model]. Set by
## whoever owns the scene; it takes nothing and returns an AABB, an empty
## one when there is nothing. Read once a gesture.
var bounds: Callable = Callable()
var _box: AABB = AABB()
var _box_used: int = -1000
## How far over the floor's plane the eye is held: a baseplate's studs
## stand 4 LDU over it (FloorLayer.STUD_HIGH), and a plate's height more
## keeps the near plane off them.
const FLOOR_CLEAR := 8.0


func _ready() -> void:
	# A brick is 24 units tall, so the near plane has to be far tighter
	# than the engine default or resting the camera on a stud clips it.
	near = 1.0
	far = 60000.0
	fov = 45.0
	_target_distance = distance
	_target_focus = focus
	_apply(1.0)


## How far a finger may move and still count as a tap rather than a
## drag, in pixels. Generous, because a finger on glass is never still
## and a tap that is read as a tiny orbit feels like the app ignoring
## you.
const TAP_SLOP := 14.0

## How far the pointer may move with a button down and still count as a
## click rather than a drag, in pixels. Smaller than TAP_SLOP: a mouse
## does not wobble the way a finger does.
const DRAG_SLOP := 4.0

## Trackpad pan deltas arrive in scroll units rather than pixels, and a
## comfortable swipe is a few units. This turns one into the pixel
## movement that would have felt the same.
const TRACKPAD_PAN := 14.0

## How far one wheel click slides the view when shift is held, in
## pixels. A wheel click is a coarse thing, so this is larger than a
## trackpad swipe of the same nominal size.
const WHEEL_PAN := 36.0


## True when the last touch was a tap rather than a drag, so whoever
## handles placing can ask instead of guessing.
func last_touch_was_a_tap() -> bool:
	return _was_tap


## How many fingers are down, as this has seen them come and go.
func fingers() -> int:
	return _touches.size()


## How long after a gesture the click it produces should be ignored, in
## milliseconds. Mouse emulation raises a click from the same finger
## that just turned the model, and it arrives after the touch does.
const SWALLOW_MS := 350


## True while the click raised by a finger that was dragging — or held —
## should be thrown away rather than acted on.
##
## Emulation cannot be turned off to avoid this: without it no text
## field in the app can be focused by tapping. So both kinds of event
## arrive, the touch decides what the gesture meant, and this says
## whether the click that follows means anything.
func swallowing_click() -> bool:
	return Time.get_ticks_msec() < _swallow_until


var _swallow_until: int = 0

## Whether the right button's release ends a turn rather than a click.
##
## Separate from the window above, which it used to share, and the
## sharing was wrong in a way that only showed up as flakiness. That
## window exists because an emulated click arrives *after* the touch
## that caused it, so it has to be a span of time. A right-drag has no
## such delay: the release that matters is the very next one. Sharing
## one window meant a turn also threw away any left click that landed
## within a third of a second of it — so orbiting and then immediately
## placing a brick placed nothing, sometimes, depending on how fast the
## machine was drawing.
var _turned_not_clicked: bool = false


## True when the right release that is happening now ends a turn.
## Reading it answers for that release and no other.
func turned_rather_than_clicked() -> bool:
	var was: bool = _turned_not_clicked
	_turned_not_clicked = false
	return was


## Called when a gesture was something other than a tap.
func swallow_next_click() -> void:
	_swallow_until = Time.get_ticks_msec() + SWALLOW_MS


var _was_tap: bool = false
var _touch_started: Vector2 = Vector2.ZERO
var _touch_travel: float = 0.0

## Fingers that came down together and lifted as a tap does, short and
## still: two undo and three redo on a phone (PhoneShell), as iPhone apps
## that edit do (Procreate; Brick Creator 3D since 19 November). Said once
## the last of them is up.
signal tapped_with(fingers: int)
## One finger tapped twice in one place: a part's turn on a phone
## (PhoneShell). Said as the second tap lifts.
signal double_tapped(at: Vector2)

## The most a tap of one, two or three fingers takes, the first finger down
## to the last up, in milliseconds. A tap is over before a hold begins: iOS
## holds at 0.5 s (UILongPressGestureRecognizer's documented default), and
## a finger held here is a part's actions at 480 ms (Main.HOLD_MS), so a
## tap ends sooner than either, and a hand that lands unevenly still taps.
const TAP_MS := 400
## How far each finger of a tap may go from where it came down, in points
## on the glass: UIKit's allowable movement before a press is no longer
## one, 10 points. A turn or a pinch goes further than that before it is
## over (phonefingers_probe prints the least of its 100).
const TAP_POINTS := 10.0
## A double tap: the second tap comes down within this of the first one
## lifting, in milliseconds (Android's DOUBLE_TAP_TIMEOUT, and about iOS's),
## and within [constant DOUBLE_TAP_POINTS] of where it was.
const DOUBLE_TAP_MS := 300
const DOUBLE_TAP_POINTS := 30.0

## This gesture, from a first finger down with none down to the last up:
## when it began, the most fingers down at once, where each came down, and
## whether every one has stayed within [constant TAP_POINTS] of it.
var _gesture_ms: int = 0
var _gesture_most: int = 0
var _gesture_from: Dictionary = {}
var _gesture_still: bool = false
## The last one-finger tap's lift and place, for a double tap.
var _tap_up_ms: int = -1000000
var _tap_up_at: Vector2 = Vector2.INF
## How many of each the camera has said ([signal tapped_with],
## [signal double_tapped]), for a check that counts false ones.
var taps_said: Dictionary = {"two": 0, "three": 0, "double": 0}


## A tap's reach in the window's units: points on the glass, whatever the
## interface size (Phone.per_point counts that in).
func _tap_reach(points: float) -> float:
	return points * Phone.per_point(get_viewport()) / maxf(ShellPrefs.interface_size(), 0.01)


## The gesture ended with the last finger up: a tap of two or three said,
## or a one-finger tap kept for the next, and a second that follows the
## first closely said as a double.
func _gesture_ended(at: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	# Stillness and time alone: a finger on a part is the app's from its
	# first wobble (finger_taken), and a real finger wobbles a point or two,
	# so a tap begun on a part would never be one. A finger that carried a
	# part or turned the view went past the reach.
	var tap: bool = _gesture_still and now - _gesture_ms <= TAP_MS
	if tap and (_gesture_most == 2 or _gesture_most == 3):
		_tap_up_ms = -1000000
		taps_said["two" if _gesture_most == 2 else "three"] += 1
		tapped_with.emit(_gesture_most)
		return
	if not tap or _gesture_most != 1:
		_tap_up_ms = -1000000
		return
	if _gesture_ms - _tap_up_ms <= DOUBLE_TAP_MS \
			and at.distance_to(_tap_up_at) <= _tap_reach(DOUBLE_TAP_POINTS):
		# A third tap is the first of another pair, not a second double.
		_tap_up_ms = -1000000
		taps_said["double"] += 1
		double_tapped.emit(at)
		return
	_tap_up_ms = now
	_tap_up_at = at

## The phone's gestures (PhoneShell): two fingers turn the view and pinch
## zooms it, and a finger the app has taken (finger_taken) is left to it.
var phone: bool = false
## Whether the app has the finger that is dragging now (a part being moved
## by it): asked at its first drag, on a phone.
var finger_taken: Callable = Callable()
## Whether a finger that comes down here is on the interface (a sheet, a
## bar): such a finger is not the camera's, on a phone.
var touch_over: Callable = Callable()
var _not_mine: Dictionary = {}
var _left_to_app: int = 0


## The fingers down now are no longer the camera's: whatever they began (a
## turn, a pinch, a two- or three-finger tap) ends here, and their lift does
## nothing. For controls swapped under them (SimpleLayer.reset): two fingers
## put down in Simple and lifted in Full were Full's two-finger tap, and
## undid the last brick (simplereview2 S5).
func let_go_of_fingers() -> void:
	if _touches.is_empty():
		return
	for index: int in _touches:
		_not_mine[index] = true
	_touches.clear()
	_end(_doing_with)
	_gesture_most = 0
	_gesture_still = false
	_was_tap = false
	_spread = 0.0
	_tap_up_ms = -1000000
	_fingers_changed()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if phone and touch.pressed and _touches.is_empty() and touch_over.is_valid() \
				and bool(touch_over.call(touch.position)):
			_not_mine[touch.index] = true
			# A tap on a bar between two on the model is not a double tap.
			_tap_up_ms = -1000000
			return
		# A finger of a number let go of whose lift went elsewhere: the new
		# one is a new finger, the camera's.
		if touch.pressed:
			_not_mine.erase(touch.index)
		elif _not_mine.has(touch.index):
			_not_mine.erase(touch.index)
			return
		if touch.pressed:
			if _touches.is_empty():
				_left_to_app = 0
				_gesture_ms = Time.get_ticks_msec()
				_gesture_most = 0
				_gesture_from.clear()
				_gesture_still = true
			_touches[touch.index] = touch.position
			_gesture_from[touch.index] = touch.position
			_gesture_most = maxi(_gesture_most, _touches.size())
			if _touches.size() == 1:
				_touch_started = touch.position
				_touch_travel = 0.0
				_was_tap = false
			elif _touches.size() == 2:
				# A second finger cancels any tap the first was making:
				# nobody pinches meaning to place a brick.
				_was_tap = false
				_spread = _distance_between()
		else:
			var tapped: bool = _touches.size() == 1 and _touch_travel <= TAP_SLOP
			_was_tap = tapped
			# A drag or a pinch raises a click on release just as a tap
			# does. Only a tap should reach whoever places bricks — or a
			# drag the app had, whose release is its own.
			if not tapped and _left_to_app != 1:
				swallow_next_click()
			_touches.erase(touch.index)
			_spread = 0.0
			if _touches.is_empty():
				_end(_doing_with)
				_gesture_ended(touch.position)
		_fingers_changed()
		return

	if event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if _not_mine.has(drag.index):
			return
		# How far this finger went since it was seen last, by where, for a
		# phone's turns. On the web a finger's first relative could be its
		# whole position (596, 492 for a move of 11, 0), and later ones
		# were measured from the other finger now and then: two fingers
		# drawn level across the model turned it to look from under the
		# baseplate (tablet247). A finger not seen coming down has not moved.
		var moved: Vector2 = drag.position - (_touches.get(drag.index, drag.position) as Vector2)
		var unseen: bool = not _touches.has(drag.index)
		_touches[drag.index] = drag.position
		_touch_travel += drag.relative.length()
		# A finger gone past a tap's reach, or one not seen coming down, is
		# no tap: a turn or a pinch never undoes.
		if not _gesture_from.has(drag.index) or drag.position.distance_to(
				_gesture_from[drag.index] as Vector2) > _tap_reach(TAP_POINTS):
			_gesture_still = false
		if unseen:
			_fingers_changed()

		if _touches.size() == 1 and phone:
			if _left_to_app == 0:
				_left_to_app = 1 if finger_taken.is_valid() and bool(finger_taken.call()) else -1
			if _left_to_app == 1:
				return
		if _touches.size() == 1:
			# One finger turns the model. It is what people try first,
			# and on a build sitting on a table it is what you do.
			#
			# Around what is under the finger, like the mouse: the
			# first drag event of a gesture anchors it.
			if _doing != Doing.ORBIT:
				_begin(Doing.ORBIT, MOUSE_BUTTON_LEFT, drag.position)
			_turn_by(moved if phone else drag.relative, 0.006)
			return

		if _touches.size() >= 2:
			# Two fingers move the model and, by the distance between
			# them, how close it is. Both at once, because separating
			# them would mean choosing one and being wrong half the time.
			var now: float = _distance_between()
			var on_second: bool = _second_drag or view_at(_between()) == SECOND
			if _spread > 0.0 and now > 0.0:
				var change: float = _spread / now
				if on_second:
					second.zoom_by(change, _between())
				else:
					var line: float = _floor_line()
					_target_distance = clampf(
						_target_distance * change, min_distance, max_distance)
					_keep_near_model(line)
			_spread = now

			# On a phone two fingers turn it, about the point between
			# them, and one finger is for building: as the point between
			# them moves, once a frame (_two_fingers).
			if phone:
				if _doing != Doing.ORBIT:
					_begin(Doing.ORBIT, MOUSE_BUTTON_LEFT, _between())
				return

			# Halved: with two fingers down each contributes a drag
			# event, so the motion would otherwise be applied twice.
			#
			# Worked out from the field of view like every other pan,
			# rather than from the eyeballed constant the mouse was
			# fixed away from — which on a phone in portrait ran the
			# model at about three times the finger.
			if on_second:
				second.slide_by(drag.relative * 0.5)
			else:
				_slide_by(drag.relative * 0.5)
		return

	if _begins_over_interface(event):
		return

	# A trackpad, which is what most people are on.
	#
	# macOS sends two-finger scrolling as a pan gesture and pinching as
	# a magnify gesture, not as wheel clicks — so a camera that listens
	# only for the wheel and a middle button is a camera with no working
	# controls at all on a laptop. That is what this was.
	if event is InputEventPanGesture:
		var swipe: InputEventPanGesture = event
		# The second view cannot turn: two fingers slide it.
		if view_at(swipe.position) == SECOND:
			second.slide_by(swipe.delta * TRACKPAD_PAN)
			return
		# Turning, because turning is what a viewport is mostly for and
		# it should be the gesture that needs nothing held. Sliding
		# takes shift, which is where every tool that has both puts it.
		if swipe.shift_pressed:
			_slide_by(swipe.delta * TRACKPAD_PAN)
			_note("slide")
		else:
			_turn_by(swipe.delta * TRACKPAD_PAN, 0.004)
			_note("orbit")
		return

	if event is InputEventMagnifyGesture:
		var pinch: InputEventMagnifyGesture = event
		if pinch.factor > 0.0:
			var factor: float = pinch.factor
			if ViewPrefs.invert_zoom:
				factor = 1.0 / factor
			if view_at(pinch.position) == SECOND:
				second.zoom_by(1.0 / factor, pinch.position)
			else:
				_zoom_by(1.0 / factor, pinch.position)
		return

	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		match button.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if button.pressed:
					_wheel(button)
			MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT:
				# Sideways scrolling is a trackpad swipe every time; no
				# mouse wheel goes that way.
				if button.pressed:
					var sideways := Vector2(WHEEL_PAN * (
						-1.0 if button.button_index == MOUSE_BUTTON_WHEEL_LEFT
						else 1.0), 0.0)
					if view_at(button.position) == SECOND:
						second.slide_by(sideways)
					else:
						_slide_by(sideways)
						_note("slide")
			MOUSE_BUTTON_MIDDLE:
				# The CAD convention: middle turns it, shift-middle
				# slides it — or the other way round, for the people who
				# came from a tool that does it the other way round.
				# Shift always gives the one the plain drag does not, so
				# neither gesture is lost whichever way this is set.
				if button.double_click:
					# Put the turning point where you are looking.
					#
					# Turning about whatever happens to be under the
					# cursor is right while a drag is happening and
					# wrong as a lasting choice: the model drifts out of
					# the middle of the screen over a few turns, and the
					# only way back is to frame the whole thing and lose
					# your place. This re-centres on the point you name
					# without changing how far away you are.
					if view_at(button.position) == SECOND:
						var under: Variant = pick.call(button.position) if pick.is_valid() \
							else null
						if under is Vector3:
							second.centre_on(under)
					else:
						_centre_on(button.position)
				elif button.pressed:
					# What the preset says the middle button does
					# (ViewPrefs.drag_verb); shift gives the other.
					begin_drag(MOUSE_BUTTON_MIDDLE, button.position,
						ViewPrefs.drag_verb(MOUSE_BUTTON_MIDDLE, button.shift_pressed))
				else:
					_end(MOUSE_BUTTON_MIDDLE)
			MOUSE_BUTTON_RIGHT:
				# Right-drag turns the model; a right click lets go of
				# the part in hand. Which of the two it was is decided by
				# whether the pointer moved, the same way a tap is told
				# from a drag on glass — so nothing has to be chosen in
				# advance and neither gesture is lost.
				if button.pressed:
					_dragging_right = true
					_right_travel = 0.0
					_right_shift = button.shift_pressed
					# A fresh press decides afresh. Without this, a
					# release that never reached the app — let go over a
					# panel, say — would leave the answer set for the
					# next one.
					_turned_not_clicked = false
				else:
					_dragging_right = false
					_end(MOUSE_BUTTON_RIGHT)
			# The left button is the app's, not the camera's.

	elif event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		# The pointer the engine raises from the first of two fingers. Two
		# are read as two (_two_fingers), and the first one's own way is
		# not the view's: turned by it as well, a twist swung the view as
		# far as that finger went round, under the model and away from
		# the fingers (74° and to straight down for a quarter turn on a
		# phone), and a pinch turned it as far as the finger spread.
		if motion.device == InputEvent.DEVICE_ID_EMULATION and _touches.size() >= 2:
			return
		if _dragging_right and _doing == Doing.NOTHING:
			_right_travel += motion.relative.length()
			if _right_travel > DRAG_SLOP:
				# It is a turn, not a click, so the release must not
				# also take a brick off.
				_turned_not_clicked = true
				# Turns, or with shift slides, as Studio's does — or
				# whatever the preset says the right button does.
				begin_drag(MOUSE_BUTTON_RIGHT, motion.position,
					ViewPrefs.drag_verb(MOUSE_BUTTON_RIGHT, _right_shift))
		match _doing:
			Doing.ORBIT: _turn_by(motion.relative, 0.01)
			Doing.SLIDE: _slide_by(motion.relative)
			Doing.ZOOM: _zoom_by(exp(motion.relative.y * 0.01), _zoom_from)


## Whether this event would start something over the interface: a
## wheel notch, a swipe, a pinch, or the right or middle button going
## down. Releases and movement are not asked about, so a drag begun over
## the model still ends wherever it is let go.
##
## Asked for by the owner: "when i'm scrolling within a modal or control
## panel ... it continues to move and effect the model in the main window
## behind it". Godot hands a wheel event on through any control that does
## not use it — a list already at its end, a dialog with nothing to scroll
## (mouse_force_pass_scroll_events is on by default) — and a swipe or a
## pinch is not stopped by a control at all. The side panels pass every
## event on by design, so a right drag begun in the parts bin turned the
## model too. Every one of those arrived here as if over the model.
func _begins_over_interface(event: InputEvent) -> bool:
	if not over_interface.is_valid():
		return false
	var at: Vector2
	var wheel: bool = false
	if event is InputEventGesture:
		at = (event as InputEventGesture).position
		wheel = true
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if not button.pressed or button.button_index == MOUSE_BUTTON_LEFT:
			return false
		at = button.position
		wheel = button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN,
			MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
	else:
		return false
	if wheel and wheel_kept.is_valid():
		return bool(wheel_kept.call(at))
	return bool(over_interface.call(at))


## Look at this point, from where you already are.
##
## The focus moves and the distance does not, so the model swings to the
## middle of the screen rather than jumping closer.
func _centre_on(at: Vector2) -> void:
	var aim: Vector3 = _under(at)
	var line: float = _floor_line()
	_target_focus = aim
	_keep_near_model(line)
	_pivot_on(aim)
	pivot_shown = true


## A wheel click, which in a browser might be a finger.
##
## A desktop build knows: a trackpad sends pan and magnify gestures and
## only a real wheel sends wheel clicks. A browser sends wheel events
## for both, so the shape of the event has to be read instead — small,
## often fractional deltas in a dense stream are a trackpad, and a pinch
## comes through with ctrl held, which nothing else does.
func _wheel(button: InputEventMouseButton) -> void:
	var up: bool = button.button_index == MOUSE_BUTTON_WHEEL_UP
	if ViewPrefs.invert_zoom:
		up = not up
	var kind: int = WheelKind.last()
	# As far as the wheel went: a notch a step, a pinch by its pixels
	# (WheelKind.zoom_factor). A step an event zoomed a pinch five times as
	# far as the fingers went.
	var factor: float = WheelKind.zoom_factor(kind, up, WheelKind.size(), zoom_step)
	if view_at(button.position) == SECOND:
		# The second view's own: a notch or a pinch zooms it, two fingers or
		# Shift slide it, since it cannot turn.
		if kind & WheelKind.TRACKPAD and not kind & WheelKind.PINCH:
			second.slide_by(Vector2(0.0, WHEEL_PAN if up else -WHEEL_PAN))
		elif button.shift_pressed and not kind & WheelKind.PINCH:
			second.slide_by(Vector2(0.0, WHEEL_PAN if up else -WHEEL_PAN))
		else:
			second.zoom_by(factor, button.position)
		return

	if kind & WheelKind.PINCH:
		_zoom_by(factor, button.position)
		return
	if kind & WheelKind.TRACKPAD:
		# Two fingers, which turn the model, or slide it with shift.
		var by := Vector2(0.0, -WHEEL_PAN if up else WHEEL_PAN)
		if button.shift_pressed:
			_slide_by(-by)
			_note("slide")
		else:
			_turn_by(by, 0.004)
			_note("orbit")
		return
	if button.shift_pressed:
		_slide_by(Vector2(0.0, WHEEL_PAN if up else -WHEEL_PAN))
		_note("slide")
		return
	_zoom_by(factor, button.position)


# -- a drag, from the button that owns it --------------------------------


## Start turning or sliding, and anchor it on what is under the cursor.
func _begin(doing: Doing, with_button: int, at: Vector2) -> void:
	_doing = doing
	_doing_with = with_button
	# Over the second view, which is square on and cannot turn: the drag
	# slides it (a zoom zooms it), and this view stays as it is.
	_second_drag = view_at(at) == SECOND
	if _second_drag:
		return
	var aim: Vector3 = _under(at)
	_grab_depth = maxf((aim - global_position).dot(
		-global_transform.basis.z), 1.0)
	if doing == Doing.ORBIT:
		_pivot_on(_pivot_near(aim))
		pivot_shown = true


## Begin moving the view with a button held: "turn", "slide" or "zoom".
## Public for the left button, which the app owns and lends to the view
## only in the Mecabricks preset, on empty space.
func begin_drag(with_button: int, at: Vector2, verb: String) -> void:
	# A right drag over the second view does nothing: it is the turning
	# button out of the box, and that view stays square on.
	if with_button == MOUSE_BUTTON_RIGHT and view_at(at) == SECOND:
		return
	match verb:
		"turn":
			_begin(Doing.ORBIT, with_button, at)
		"slide":
			_begin(Doing.SLIDE, with_button, at)
		"zoom":
			_zoom_from = at
			_begin(Doing.ZOOM, with_button, at)


## The end of a drag begun with begin_drag.
func end_drag(with_button: int) -> void:
	_end(with_button)


## Stop, if this is the button that started it.
func _end(with_button: int) -> void:
	if _doing == Doing.NOTHING or with_button != _doing_with:
		return
	_doing = Doing.NOTHING
	_doing_with = 0
	pivot_shown = false
	_has_pivot = false
	_second_drag = false


## Where the pointer is aiming, in the world.
##
## Whatever is under it, if anything is; otherwise the point on the
## plane through the focus, which is where a model mostly is.
func _under(at: Vector2) -> Vector3:
	if pick.is_valid():
		var hit: Variant = pick.call(at)
		if hit is Vector3:
			return hit
	return _on_focus_plane(at)


## What a turn begun at [param aim] turns about: that point, or the focus
## when it is farther from it than the eye is. With nothing under the
## pointer the ray is met by the ground, and at a low tilt that is far away
## (thousands of LDU past the car at 1°): a turn or a twist about it threw
## the model off the screen. A right turn begun at the room's corner, 1800
## px across, left the focus 2981 LDU off a car 265 across with none of it
## on the screen (viewfloor_probe, 2026-11-19). Turned about a point of the
## model, or about the middle of the view, the focus keeps its distance
## from the model, and the model stays on the screen.
func _pivot_near(aim: Vector3) -> Vector3:
	return aim if aim.distance_to(_target_focus) <= _target_distance else _target_focus


## Turn around a point without moving the camera.
##
## The pivot is kept apart from the focus on purpose. The focus is what
## the camera points at; the pivot is what it swings around. Setting
## the focus to the grabbed point instead looks like the same thing and
## is not: the camera would re-aim at it the instant the button went
## down, so the view jumped before the drag had begun.
##
## Keeping them separate means taking hold changes nothing at all, and
## the drag then rotates the camera and its focus together about the
## pivot — which leaves the grabbed point exactly where it was and
## swings everything else around it.
func _pivot_on(point: Vector3) -> void:
	_pivot = point
	_has_pivot = true


func _turn_by(by: Vector2, rate: float) -> void:
	if _second_drag:
		second.slide_by(by)
		return
	var around_up: float = -by.x * rate * orbit_speed
	var was: float = _target_pitch
	# The delta that can actually be applied, which at the poles is less
	# than the one asked for — using the asked-for one would slide the
	# pivot sideways every time somebody drags past straight down. And
	# over the floor, less again: the tilt stops where the eye meets it.
	var around_right: float = clampf(was - by.y * rate * orbit_speed,
		-_PITCH_LIMIT, _PITCH_LIMIT) - was
	var swings: bool = _has_pivot and not _target_focus.is_equal_approx(_pivot)
	# Swing the focus about the pivot by the same rotation the camera
	# makes, so their offset keeps the direction the angles say it has and
	# the pivot stays where it is on screen. Round the turntable's up,
	# which a model turned over has turned with it.
	var right: Vector3 = global_transform.basis.x
	var swung := func(tilt: float) -> Vector3:
		if not swings:
			return _target_focus
		var turn: Basis = Basis(_target_frame * Vector3.UP, around_up) * Basis(right, tilt)
		return _pivot + turn * (_target_focus - _pivot)
	var line: float = _floor_line()
	if line > -INF and _eye_at(was + around_right, _target_distance, swung.call(around_right)).y < line:
		# As much of the tilt as keeps the eye over the line: the eye's
		# height goes one way with the tilt across the few degrees one move
		# makes. Either way of tilting: about a pivot far down the screen,
		# tilting up swings the eye down with the focus.
		var lo: float = 0.0
		var hi: float = 1.0
		for _n: int in 20:
			var mid: float = (lo + hi) * 0.5
			if _eye_at(was + around_right * mid, _target_distance,
					swung.call(around_right * mid)).y >= line:
				lo = mid
			else:
				hi = mid
		around_right *= lo
	_target_pitch = was + around_right
	_target_focus = swung.call(around_right)
	_target_yaw += around_up
	_keep_near_model(line)


## Where the eye stands for the view's turn and [param pitch], [param far]
## from [param at]: as [method _apply] puts it, at the targets.
func _eye_at(pitch: float, far: float, at: Vector3) -> Vector3:
	return at + _target_frame * (Vector3(cos(pitch) * sin(_target_yaw), sin(pitch),
		cos(pitch) * cos(_target_yaw)) * far)


## The lowest the eye may go from where it is going now ([member
## floor_at]): the floor's plane and [constant FLOOR_CLEAR] over it, or as
## low as it is when it is lower and still over the floor; -INF with no
## floor to keep, the model turned over (its floor put aside), or the eye
## under the floor already, in a view chosen from there.
func _floor_line() -> float:
	if is_nan(floor_at) or _target_frame != Basis.IDENTITY:
		return -INF
	var now: float = _eye_at(_target_pitch, _target_distance, _target_focus).y
	if now < floor_at:
		return -INF
	return minf(floor_at + FLOOR_CLEAR, now)


## After the distance or the focus has gone to where [param line] (a
## [method _floor_line] read before) would have it under: the focus out of
## the floor first, then the view tilted down about it just so far that the
## eye is on the line, as a camera on a boom rides up over a table it was
## pulled back along.
func _keep_over_floor(line: float) -> void:
	if line == -INF or _eye_at(_target_pitch, _target_distance, _target_focus).y >= line:
		return
	_target_focus.y = maxf(_target_focus.y, floor_at)
	var rise: float = (line - _target_focus.y) / maxf(_target_distance, 0.001)
	_target_pitch = clampf(maxf(_target_pitch, asin(clampf(rise, -1.0, 1.0))),
		-_PITCH_LIMIT, _PITCH_LIMIT)


## Slide the view in its own plane, by a movement in screen pixels.
##
## At the depth of whatever was grabbed, not at the depth of the focus.
## Those are the same thing only when you happen to grab the middle of
## the model; grab a chimney standing well in front of it and a pan
## worked out at the focus plane moves the world slower than your hand,
## so the chimney drifts out from under the pointer over the drag.
##
## The scale itself is worked out from the field of view and the height
## of the window rather than guessed, so a hundred pixels of drag is a
## hundred pixels of movement.
func _slide_by(by: Vector2) -> void:
	if _second_drag:
		second.slide_by(by)
		return
	var depth: float = _grab_depth if _doing == Doing.SLIDE \
		else _target_distance
	var scale: float = _ldu_per_pixel(depth) * pan_speed
	_slide_focus(global_transform.basis.y * by.y * scale - global_transform.basis.x * by.x * scale)


## The focus, and the eye with it, moved [param by], as far as the floor
## lets the eye go ([method _floor_line]): a slide that would take it under
## stops where it meets the line, the rest of the way along the floor kept.
func _slide_focus(by: Vector3) -> void:
	var line: float = _floor_line()
	var eye_y: float = _eye_at(_target_pitch, _target_distance, _target_focus).y
	if line > -INF and by.y < 0.0 and eye_y + by.y < line:
		by.y = minf(line - eye_y, 0.0)
	_target_focus += by
	_keep_near_model(line)


## Where a point on the screen lands on the plane through the focus.
func _on_focus_plane(at: Vector2) -> Vector3:
	if not is_inside_tree():
		return focus
	var forward: Vector3 = -global_transform.basis.z
	var origin: Vector3 = ray_origin(at, MAIN)
	var towards: Vector3 = ray_normal(at, MAIN)
	var facing: float = towards.dot(forward)
	if absf(facing) < 0.0001:
		return focus
	return origin + towards * ((focus - origin).dot(forward) / facing)


## World units to one pixel, at the plane the focus sits in.
func _ldu_per_pixel(at_depth: float = -1.0) -> float:
	var height: float = 900.0
	if is_inside_tree():
		height = maxf(get_viewport().get_visible_rect().size.y, 1.0)
	var depth: float = at_depth if at_depth > 0.0 else _target_distance
	if projection == Camera3D.PROJECTION_ORTHOGONAL:
		return size / height
	return 2.0 * depth * tan(deg_to_rad(fov) * 0.5) / height


## Move in or out, towards whatever is under the pointer.
##
## Zooming towards the middle of the screen is the thing that makes a
## viewport feel wrong without anyone being able to say why: you point
## at the corner of the model you want a closer look at, zoom, and it
## slides off the edge, so every zoom costs a pan to put right.
##
## Keeping the point under the pointer still is what every CAD viewport
## does, and for an orbit camera it is one line: the focus moves towards
## that point by the same proportion the distance shrinks.
func _zoom_by(factor: float, at_screen: Vector2 = Vector2.INF) -> void:
	if _second_drag:
		second.zoom_by(factor, at_screen)
		return
	# Every caller is a wheel, a pinch or a key, none of them a drag, so
	# this is the one place to say so.
	if not is_equal_approx(factor, 1.0):
		_note("zoom_in" if factor < 1.0 else "zoom_out")
	var line: float = _floor_line()
	_zoom_towards(factor, at_screen)
	_keep_over_floor(line)


## Keep the middle of the view near enough the model that some of it is
## always on the screen: the focus no farther from the model's box than
## a quarter of the view across, so the box's nearest point is drawn
## inside the middle half of the view whatever its depth. After a pinch
## and a turn too, though neither moves the focus: a pinch in shrinks the
## view round a focus off to the side, and an iPhone's walk lost the car
## so (phonewalk view_floor, 1 of 200, 2026-11-19). With nothing in
## the way a slide went on for ever and a zoom out moved the focus away
## from the pointer: a mouse's middle drag of 3000 px left nothing of the
## car on the screen, and a phone's hundred random gestures lost the
## model 72-94 times (viewfloor_probe, 2026-11-19), with no way back but
## Fit for someone who did not know it. A part of the room beside the
## model can still be put in the middle, zoomed out. Then over the floor
## by [param line] ([method _floor_line], read before the move), as the
## focus may have come down.
func _keep_near_model(line: float) -> void:
	_keep_near_box()
	_keep_over_floor(line)


func _keep_near_box() -> void:
	if not bounds.is_valid():
		return
	var now: int = Engine.get_process_frames()
	if now - _box_used > 10:
		_box = bounds.call()
	_box_used = now
	if _box.size.length_squared() <= 0.0:
		return
	var nearest: Vector3 = _target_focus.clamp(_box.position, _box.end)
	var off: Vector3 = _target_focus - nearest
	var room: Vector2 = seen_rect().size
	var reach: float = minf(room.x, room.y) * 0.25 * _ldu_per_pixel(_target_distance)
	if off.length() > reach:
		_target_focus = nearest + off.normalized() * reach


## [method _zoom_by]'s move itself, before the floor is kept.
func _zoom_towards(factor: float, at_screen: Vector2) -> void:
	var was: float = _target_distance
	_target_distance = clampf(was * factor, min_distance, max_distance)
	if projection == Camera3D.PROJECTION_ORTHOGONAL:
		# Moving an orthographic camera changes nothing on screen, so
		# the view itself has to grow and shrink.
		size = clampf(size * factor, 1.0, 40000.0)
	if at_screen.x == INF or not is_inside_tree():
		return
	var actual: float = _target_distance / was
	if is_equal_approx(actual, 1.0):
		return

	# Where the pointer is aiming, on the plane the focus sits in.
	var forward: Vector3 = (focus - global_position)
	if forward.length_squared() <= 0.0:
		return
	forward = forward.normalized()
	var origin: Vector3 = ray_origin(at_screen, MAIN)
	var towards: Vector3 = ray_normal(at_screen, MAIN)
	var facing: float = towards.dot(forward)
	if absf(facing) < 0.0001:
		return
	var aim: Vector3 = origin + towards * (
		(focus - origin).dot(forward) / facing)
	_target_focus = aim + (_target_focus - aim) * actual
	_keep_near_box()


# -- from the keyboard -----------------------------------------------------
#
# Asked for by the owner: "why can't I use standard + and - for zoom?" The
# view moved only with a mouse, a trackpad or fingers, which is three ways
# and none of them on the keys every other viewer answers to. A tap is one
# step, the size a wheel notch is; holding keeps it going, smoothly, at a
# rate per second rather than per key repeat, so it is the same on a fast
# machine and a slow one and does not stutter at the repeat rate.

## Degrees a tap of an arrow turns the view, and how many a held one turns
## each second.
const KEY_TURN_STEP := 10.0
const KEY_TURN_PER_SECOND := 90.0
## A tap's share of the view slid, and a held key's each second.
const KEY_SLIDE_STEP := 0.08
const KEY_SLIDE_PER_SECOND := 0.6
## How much a held zoom key closes in each second: to a third.
const KEY_ZOOM_PER_SECOND := 3.0


## A drag's worth of turning, sliding or zooming from something that is
## not a held button the camera saw go down: the view cube's arrows and
## its pan and zoom pads (ViewCube). In screen pixels, as a drag is.
func turn_by_drag(by: Vector2) -> void:
	_note("orbit")
	_turn_by(by, 0.01)


func slide_by_drag(by: Vector2) -> void:
	_note("slide")
	_slide_by(by)


func zoom_by_drag(by: float, at: Vector2 = Vector2.INF) -> void:
	_zoom_by(exp(by * 0.01), at)


## Look at the focus from a direction, from the focus towards the eye: the
## view cube's faces, edges and corners. Straight up and down stop at the
## same limit a drag does.
##
## With [param up] the way up on the screen: the model's own up unless Build
## it turns it (BuildSteps.view), as its booklet page does, over or rolled.
## The turntable then turns about [param up], so a drag turns a model turned
## over about its own turned up, and the screen's up is [param up] made
## square to the view, as [method Node3D.look_at]'s is. Until the next call
## with the model's own up, [method set_view] or [method upright].
func look_from(direction: Vector3, up: Vector3 = Vector3.UP) -> void:
	if direction.length_squared() < 0.0001:
		return
	var way: Vector3 = direction.normalized()
	_target_frame = _frame_for(up, way)
	way = _target_frame.transposed() * way
	_target_pitch = clampf(asin(clampf(way.y, -1.0, 1.0)), -_PITCH_LIMIT, _PITCH_LIMIT)
	if Vector2(way.x, way.z).length() > 0.001:
		# The nearest turn to the one already taken, so the view swings
		# the short way round rather than spinning back through zero.
		var aim: float = atan2(way.x, way.z)
		_target_yaw = aim + TAU * roundf((_target_yaw - aim) / TAU)


## The turn that takes the model's up to [param up], seen along [param
## way]: none for the model's own up, so every view the right way up is the
## turntable it always was. Otherwise the least turn there is, which for a
## roll is a turn about the roll's own axis. Upside down, a half turn about
## any level line does it; the one taken keeps the view's turn round where
## it is, so a page turned over from the page before rolls over in front of
## the eye instead of swinging round as it rolls.
func _frame_for(up: Vector3, way: Vector3) -> Basis:
	if up.length_squared() < 0.0001:
		return Basis.IDENTITY
	var to: Vector3 = up.normalized()
	var along: float = Vector3.UP.dot(to)
	if along > 0.99999:
		return Basis.IDENTITY
	if along > -0.99999:
		return Basis(Vector3.UP.cross(to).normalized(), acos(clampf(along, -1.0, 1.0)))
	# A half turn about the level line at phi takes a view round by alpha to
	# 2 phi - alpha; phi halfway between the way's alpha and the yaw taken
	# leaves the yaw as it is.
	var alpha: float = atan2(way.x, way.z) if Vector2(way.x, way.z).length() > 0.001 \
		else _target_yaw
	var phi: float = (alpha + _target_yaw) * 0.5
	return Basis(Vector3(sin(phi), 0.0, cos(phi)), PI)


## The model the right way up again, seen from the same side of it: what
## leaving a step Build it turned leaves (main._unlight_step).
func upright() -> void:
	_target_frame = Basis.IDENTITY


## The view turned once round [param pivot] about up in [param seconds],
## eased in and out, and left where it began: a first house finished
## (FirstBuild, yourhouse). The whole view turns about the pivot, so a model
## framed off the focus (beside a card) turns where it stands, never swinging
## across the screen round the focus. Never under reduced motion (Settings',
## else the OS's: BwTheme.reduce_motion); a drag or two fingers take over at
## once, the turn ended where it is.
func turn_round(seconds: float, pivot: Vector3 = Vector3.INF) -> void:
	if BwTheme.reduce_motion() or seconds <= 0.0:
		return
	_round_from = _target_yaw
	_round_focus = _target_focus
	_round_pivot = pivot if pivot.is_finite() else _target_focus
	_round_long_ms = seconds * 1000.0
	_round_at = Time.get_ticks_msec()
	set_process(true)


## How far the turn round has gone, 0 to 1, or -1 while none is going.
func round_share() -> float:
	if _round_at < 0:
		return -1.0
	return clampf(float(Time.get_ticks_msec() - _round_at) / maxf(_round_long_ms, 1.0), 0.0, 1.0)


## The turn round ([method turn_round]): its yaw at the start, how long it
## takes, and when it began (-1 for none going).
var _round_from: float = 0.0
var _round_long_ms: float = 0.0
var _round_at: int = -1
## Where the view looked as the turn began, and what it turns about.
var _round_focus: Vector3 = Vector3.ZERO
var _round_pivot: Vector3 = Vector3.ZERO


## The yaw the turn round puts the view at now, both where it is and where
## it is going, so it turns at the turn's own pace; ended at the start's yaw
## once the turn is done, or by a drag or two fingers.
func _round_now() -> void:
	if _round_at < 0:
		return
	var share: float = round_share()
	if _doing != Doing.NOTHING or _touches.size() > 0 or share >= 1.0:
		_round_at = -1
		if share >= 1.0:
			_yaw = _round_from
			_target_yaw = _round_from
			focus = _round_focus
			_target_focus = _round_focus
		return
	# The eye stands at the focus plus Basis(up, yaw) of its offset
	# (_eye_at): the focus turned about the pivot by the same angle as the
	# yaw keeps the pivot where it is on the screen.
	var angle: float = TAU * (0.5 - 0.5 * cos(PI * share))
	_yaw = _round_from + angle
	_target_yaw = _yaw
	focus = _round_pivot + Basis(Vector3.UP, angle) * (_round_focus - _round_pivot)
	_target_focus = focus


## Whether the turntable is turned ([method look_from]'s up): the model seen
## other than its own way up.
func is_turned() -> bool:
	return _target_frame != Basis.IDENTITY


## Which way up the view is going to: the model's own up, or the up of a
## turn Build it gave it ([method look_from]).
func up_now() -> Vector3:
	return _target_frame * Vector3.UP


## How far the view has turned round in all, in radians, without wrapping:
## a browser check turning it "all the way round" reads it.
func yaw_turned() -> float:
	return _target_yaw


func pitch_now() -> float:
	return _target_pitch


func distance_now() -> float:
	return _target_distance


func focus_now() -> Vector3:
	return _target_focus


## Where the view is going, as words another copy of the app can be given:
## its turn, tilt, distance and focus, and its size when orthographic
## (Together gives the owner's to whoever joins). Turned (Build it's turned
## steps, [method look_from]'s up), the turn as a quaternion, "frame":
## without it, the same turn and tilt would be a view of the model upright.
func aim() -> Dictionary:
	var out: Dictionary = {"yaw": _target_yaw, "pitch": _target_pitch, "distance": _target_distance,
		"focus": [_target_focus.x, _target_focus.y, _target_focus.z],
		"size": size if projection == Camera3D.PROJECTION_ORTHOGONAL else 0.0}
	if is_turned():
		var turn := Quaternion(_target_frame)
		out["frame"] = [turn.x, turn.y, turn.z, turn.w]
	return out


## The view turned to [param given], [method aim]'s words from another copy
## of the app. False, and the view left as it is, for anything that is not
## them: they come over the network.
func aim_at(given: Variant) -> bool:
	if not given is Dictionary:
		return false
	var view: Dictionary = given
	var focus: Variant = view.get("focus")
	var numbers: Array = [view.get("yaw"), view.get("pitch"), view.get("distance")]
	if focus is Array and (focus as Array).size() == 3:
		numbers.append_array(focus as Array)
	else:
		return false
	for number: Variant in numbers:
		if not (number is float or number is int) or not is_finite(float(number)) \
				or absf(float(number)) > 1e7:
			return false
	# Turned, or upright when it says no turn (a copy of the app from before
	# Build it turned the view says none).
	var turn: Variant = view.get("frame")
	var frame: Basis = Basis.IDENTITY
	if turn is Array and (turn as Array).size() == 4 and (turn as Array).all(
			func(n: Variant) -> bool: return (n is float or n is int) and is_finite(float(n))):
		var q := Quaternion(float(turn[0]), float(turn[1]), float(turn[2]), float(turn[3]))
		if q.length() > 0.5:
			frame = Basis(q.normalized())
	_target_frame = frame
	_target_yaw = float(view["yaw"])
	_target_pitch = clampf(float(view["pitch"]), -_PITCH_LIMIT, _PITCH_LIMIT)
	_target_distance = clampf(float(view["distance"]), min_distance, max_distance)
	_target_focus = Vector3(float(focus[0]), float(focus[1]), float(focus[2]))
	var across: Variant = view.get("size", 0.0)
	if projection == Camera3D.PROJECTION_ORTHOGONAL and (across is float or across is int) \
			and is_finite(float(across)) and float(across) > 0.0:
		size = clampf(float(across), 1.0, 1e6)
	return true


## Where the view is going, as a tab keeps it while another is shown
## (DocView.camera): a saved view's words without its name (SavedViews.of_camera),
## straight-on or not with them, so [method put_state] puts back all of it.
func state() -> Dictionary:
	var kept: Dictionary = SavedViews.of_camera(self, "")
	kept.erase("name")
	return kept


## The view sent back to [param kept] ([method state]'s), eased to as the
## window eases to any view (SavedViews.look_from).
func put_state(kept: Dictionary) -> void:
	SavedViews.look_from(self, kept)


## A view the camera is held at, [focus, yaw, pitch, distance], while a
## motion's camera keys play (camerakeys, PosePanel); empty when it is not.
var _held: Array = []
## What a person is told when they turn, slide or zoom a held view.
var held_words: String = ""
## A person tried to move a held view ([method hold_at]): the words to say.
signal held_back(words: String)


## The camera put at [param view] ([focus, yaw, pitch, distance, fov], the
## window's coordinates, radians: MotionPlayer.camera_view) at once, with no
## easing, upright and in perspective (straight-on is left), and held there: a turn, slide or zoom
## by a person, by any hand, key or finger, is put back and [signal
## held_back] says [param words]. [method let_go] lets it move again.
func hold_at(view: Array, words: String) -> void:
	_held_moved()
	_target_frame = Basis.IDENTITY
	_frame = Basis.IDENTITY
	_target_focus = view[0]
	_target_yaw = float(view[1])
	_target_pitch = clampf(float(view[2]), -_PITCH_LIMIT, _PITCH_LIMIT)
	_target_distance = clampf(float(view[3]), min_distance, max_distance)
	focus = _target_focus
	_yaw = _target_yaw
	_pitch = _target_pitch
	distance = _target_distance
	if projection == Camera3D.PROJECTION_ORTHOGONAL:
		projection = Camera3D.PROJECTION_PERSPECTIVE
	fov = float(view[4])
	_held = [_target_focus, _target_yaw, _target_pitch, _target_distance]
	held_words = words
	_apply(1.0)


func is_held() -> bool:
	return not _held.is_empty()


## A held view let go: a person's hand moves it again.
func let_go() -> void:
	_held = []
	held_words = ""


## A held view a hand has moved since it was held put back, and said.
func _held_moved() -> void:
	if _held.is_empty():
		return
	if _target_focus == _held[0] and _target_yaw == float(_held[1]) and _target_pitch == float(_held[2]) \
			and _target_distance == float(_held[3]) and _target_frame == Basis.IDENTITY:
		return
	_target_focus = _held[0]
	_target_yaw = float(_held[1])
	_target_pitch = float(_held[2])
	_target_distance = float(_held[3])
	_target_frame = Basis.IDENTITY
	held_back.emit(held_words)


## One step in or out, as a wheel notch is, towards the middle of the view.
func key_zoom(steps: int) -> void:
	if steps == 0:
		return
	_zoom_by(1.0 / zoom_step if steps > 0 else zoom_step)


## One step of turning: +x round to the right, +y tilting up.
func key_turn(direction: Vector2) -> void:
	_turn_degrees(direction * KEY_TURN_STEP)


## One step of sliding the view the way asked: +x right, +y up.
func key_slide(direction: Vector2) -> void:
	_slide_share(direction * KEY_SLIDE_STEP)


## Keys being held, a frame's worth: zoom +1 in or -1 out, and a direction
## to turn and to slide in.
func key_hold(delta: float, zoom: int, turn: Vector2, slide: Vector2) -> void:
	if zoom != 0:
		_zoom_by(pow(KEY_ZOOM_PER_SECOND, -float(zoom) * delta))
	if turn != Vector2.ZERO:
		_turn_degrees(turn * KEY_TURN_PER_SECOND * delta)
	if slide != Vector2.ZERO:
		_slide_share(slide * KEY_SLIDE_PER_SECOND * delta)


## Turn by degrees round the up axis and about the view's own right, the
## way a drag the same way would: right turns as dragging right does, up
## as dragging up.
func _turn_degrees(by: Vector2) -> void:
	_note("orbit")
	_target_yaw -= deg_to_rad(by.x)
	var line: float = _floor_line()
	var was: float = _target_pitch
	_target_pitch = clampf(_target_pitch + deg_to_rad(by.y), -_PITCH_LIMIT,
		_PITCH_LIMIT)
	# Tilted about the focus: the eye's height is the focus's and the
	# tilt's sine, so the lowest tilt over the floor is read straight off.
	if line > -INF and _target_pitch < was and _eye_at(_target_pitch, _target_distance, _target_focus).y < line:
		_target_pitch = minf(was, asin(clampf((line - _target_focus.y) / maxf(_target_distance, 0.001),
			-1.0, 1.0)))


## Slide by a share of what the view shows, so a step is the same on
## screen at any zoom.
func _slide_share(by: Vector2) -> void:
	_note("slide")
	var across: float = _ldu_per_pixel() * (get_viewport().get_visible_rect().size.y
		if is_inside_tree() else 900.0)
	_slide_focus(global_transform.basis.x * by.x * across + global_transform.basis.y * by.y * across)


## The point halfway between the first two fingers.
func _between() -> Vector2:
	var points: Array = _touches.values()
	if points.size() < 2:
		return points[0] if not points.is_empty() else Vector2.ZERO
	return ((points[0] as Vector2) + (points[1] as Vector2)) * 0.5


## How far apart the first two fingers are.
func _distance_between() -> float:
	var points: Array = _touches.values()
	if points.size() < 2:
		return 0.0
	return (points[0] as Vector2).distance_to(points[1] as Vector2)


# -- two fingers, a frame at a time -------------------------------------------


## How far two fingers must turn about each other before the view turns
## with them. A pinch and a slide turn the line between real fingers by a
## few degrees, and a model that turned under a zoom would be a turn nobody
## asked for; a map waits the same way. Each finger must also have gone
## [constant TAP_SLOP] round, so fingers close together, whose line a
## tremor turns a long way, are not read as turning.
const TWIST_START := deg_to_rad(10.0)

## How far two fingers moved together turn a phone's view, a share of the
## way the point between them goes: what the pair turned it before the
## twist. The fingers' own turn (0.006) and the mouse's (0.01), which the
## pointer the engine raises from the first finger added at its every move
## until it was left out (_unhandled_input), so a slide is as quick as it
## was. One finger keeps both, as it always had.
const TWO_FINGER_TURN := 0.016

## Where the point between the first two fingers was last frame, for a
## phone's turn; not finite with fewer than two down.
var _middle_was: Vector2 = Vector2.INF
## Which way the line from the first finger to the second pointed last
## frame, in radians on the screen; NAN with fewer than two down.
var _twist_was: float = NAN
## How far it has turned since the fingers came down, before it is a twist.
var _twist_total: float = 0.0
var _twisting: bool = false
## What the view turns round: what was between the fingers as they began
## to turn, so it stays between them, as a map's place does.
var _twist_about: Vector3 = Vector3.ZERO
## +1 seen from above, -1 from below: the model turns the way the fingers
## do on the screen either way.
var _twist_way: float = 1.0


## A finger came down or lifted: what two fingers do is measured from here.
func _fingers_changed() -> void:
	var two: bool = _touches.size() >= 2
	_middle_was = _between() if two else Vector2.INF
	_twist_was = _line_between() if two else NAN
	_twist_total = 0.0
	_twisting = false


## Which way the first finger to the second points on the screen.
func _line_between() -> float:
	var points: Array = _touches.values()
	return ((points[1] as Vector2) - (points[0] as Vector2)).angle()


## What two fingers do together, once a frame from where both are, rather
## than at each finger's event: one finger moved before the other has moved
## the point between them by half its way, and turned the line between them
## by as much as the fingers are quick. Applied a finger at a time, a
## phone's turn tipped a view from straight above that the fingers only
## twisted: the half that would tip it past straight down was stopped there,
## and the half that tipped it back was not. The pinch is a ratio, the same
## whichever finger comes first, and stays with the events.
func _two_fingers() -> void:
	var middle: Vector2 = _between()
	if phone and _doing == Doing.ORBIT and _middle_was.is_finite():
		_turn_by(middle - _middle_was, TWO_FINGER_TURN)
	_middle_was = middle
	_twist()


## Two fingers turned about each other turn the view round the up, by as
## much as they turned: the turntable turned by hand. The pinch and the
## turn the fingers make together go on beside it, as a map's do.
func _twist() -> void:
	if is_nan(_twist_was):
		return
	var now: float = _line_between()
	var by: float = angle_difference(_twist_was, now)
	_twist_was = now
	# The second view is square on and cannot turn.
	if by == 0.0 or _second_drag or view_at(_between()) == SECOND:
		return
	if not _twisting:
		_twist_total += by
		if absf(_twist_total) < TWIST_START \
				or absf(_twist_total) * _distance_between() * 0.5 < TAP_SLOP:
			return
		# All of the turn so far, so the model is as far round as the
		# fingers are: two fingers turned a quarter turn the model a quarter.
		_twisting = true
		by = _twist_total
		_twist_about = _pivot_near(_under(_between()))
		_twist_way = 1.0 if _target_pitch >= 0.0 else -1.0
	var angle: float = by * _twist_way
	var line: float = _floor_line()
	_target_yaw += angle
	_target_focus = _twist_about + Basis(_target_frame * Vector3.UP, angle) \
		* (_target_focus - _twist_about)
	_keep_near_model(line)


func _process(delta: float) -> void:
	# A drag ends when its button comes up, and sometimes that never
	# happens: let go outside the window, or over something that
	# swallowed the release, and the press is the last event there is.
	# Without this the camera keeps turning with nothing held, which is
	# the same symptom the modifier bug had and is just as hard to
	# explain to whoever is looking at it.
	if _doing != Doing.NOTHING and _touches.is_empty() \
			and not Input.is_mouse_button_pressed(_doing_with):
		_end(_doing_with)
	if _dragging_right and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_dragging_right = false
	if _touches.size() >= 2:
		_two_fingers()
	_held_moved()
	_round_now()

	# An exponential approach, framerate independent: the same fraction of
	# the remaining distance per second whatever the frame time. Under
	# reduced motion (Settings', else the OS's: BwTheme.reduce_motion), no
	# approach: the view is where it was sent.
	_apply(1.0 if BwTheme.reduce_motion() else 1.0 - exp(-smoothing * delta))
	# At rest, asleep (Wake): nothing held, the pose where it was sent and
	# put on the camera two frames ago, and the lens in the middle of the
	# seen rect. A column folding is drawn, and a drawn frame wakes it.
	if _doing == Doing.NOTHING and _touches.is_empty() and not _dragging_right \
			and Engine.get_process_frames() - _posed_frame > 2 and _at_target():
		Wake.rest(self)


## Whether the pose and the lens are where they were sent.
func _at_target() -> bool:
	return _yaw == _target_yaw and _pitch == _target_pitch and distance == _target_distance \
		and focus == _target_focus and _frame == _target_frame \
		and (not _shift_known or _shift == seen_rect().get_center() - _room() * 0.5)


## The pose last put on the camera, and the transform it came to. A camera
## at rest sets nothing: a transform set again unchanged is still a frame
## drawn (IdleDraw), and setting it every frame drew sixty a second of a
## model nobody moved. Moved by anything else, it is put back as before.
var _posed: Array = []
var _posed_at: Transform3D = Transform3D()

## Closer than this to where it is going, it is there: about a hundredth of
## a pixel, as a share of the distance or in radians. An exponential
## approach never arrives by itself, and a camera a hair from its target
## moved, and was drawn, for ever.
const ARRIVED := 0.00001


func _apply(weight: float) -> void:
	_yaw = lerp_angle(_yaw, _target_yaw, weight)
	_pitch = lerp_angle(_pitch, _target_pitch, weight)
	distance = lerpf(distance, _target_distance, weight)
	focus = focus.lerp(_target_focus, weight)
	if absf(angle_difference(_yaw, _target_yaw)) < ARRIVED:
		_yaw = _target_yaw
	if absf(angle_difference(_pitch, _target_pitch)) < ARRIVED:
		_pitch = _target_pitch
	var hair: float = maxf(_target_distance, 1.0) * ARRIVED
	if absf(distance - _target_distance) < hair:
		distance = _target_distance
	if focus.distance_to(_target_focus) < hair:
		focus = _target_focus
	# Turned over by the shortest way round, as a hand turns a model over.
	if _frame != _target_frame:
		var was := Quaternion(_frame)
		var going := Quaternion(_target_frame)
		_frame = _target_frame if was.angle_to(going) < ARRIVED \
			else Basis(was.slerp(going, weight))
	var lens_eased: bool = _ease_lens(weight)
	var pose: Array = [_yaw, _pitch, distance, focus, _frame]
	if pose != _posed or global_transform != _posed_at:
		_posed = pose
		_posed_frame = Engine.get_process_frames()
		var offset := Vector3(
			cos(_pitch) * sin(_yaw),
			sin(_pitch),
			cos(_pitch) * cos(_yaw)) * distance
		global_position = focus + _frame * offset
		look_at(focus, _frame * Vector3.UP)
		_posed_at = global_transform
		if _frame != _frame_told:
			_frame_told = _frame
			frame_turned.emit(_frame)

		# Clip planes that follow the distance.
		#
		# A fixed near plane has to be tight enough for the closest anyone
		# will ever get, and a tight near plane against a far plane sixty
		# thousand units away spends the whole depth buffer on the first
		# stud — so a model seen from across the baseplate gets its faces
		# fighting each other. Scaling both with the distance keeps the
		# ratio sane at every zoom.
		near = clampf(distance * 0.02, 0.5, 40.0)
		far = clampf(distance * 12.0, 2000.0, 80000.0)
	_put_lens()
	# Told once the lens is on the camera: told as it eased, a ghost aimed
	# again for it went through the lens a step behind, and after the last
	# step it rested where none of the camera's rays now was. At 390 x 844 a
	# red message moved the lens 10 pixels; the ghost stayed a stud from
	# where the click then put the part, and a click on red put it down
	# (wingfin).
	if lens_eased:
		lens_moved.emit()


# -- the lens, centred on the part of the window the model is seen in -------


## The window, in the viewport's own units.
func _room() -> Vector2:
	if not is_inside_tree():
		return Vector2(1600.0, 900.0)
	var room: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(maxf(room.x, 1.0), maxf(room.y, 1.0))


## The part of the window the model is seen in: [member seen]'s answer,
## inside the window, or the whole window when there is none or it is too
## small to look at anything through.
func seen_rect() -> Rect2:
	var window := Rect2(Vector2.ZERO, _room())
	if seen.is_valid():
		var rect: Rect2 = (seen.call() as Rect2).intersection(window)
		if rect.size.x >= 32.0 and rect.size.y >= 32.0:
			return rect
	return window


## Whether anything is holding the view still: a drag, a finger, or a
## button down anywhere — over a panel too, since a part being dragged
## from the bin is aimed by where the model is under the pointer.
func _lens_held() -> bool:
	if _doing != Doing.NOTHING or not _touches.is_empty():
		return true
	for button: int in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		if Input.is_mouse_button_pressed(button):
			return true
	return false


## Bring the lens towards the middle of the seen rect, as the pose is
## brought towards its target. A column folding, unfolding or sliding is
## followed frame by frame, so the model glides to the new middle. Whether
## it moved: [method _apply] tells [signal lens_moved] once it is put on.
func _ease_lens(weight: float) -> bool:
	var aim: Vector2 = seen_rect().get_center() - _room() * 0.5
	if not _shift_known:
		if not seen.is_valid() or not is_inside_tree():
			return false
		_shift_known = true
		_shift = aim
		return false
	if _shift == aim or _lens_held():
		return false
	_shift = _shift.lerp(aim, weight)
	if _shift.distance_to(aim) < 0.01:
		_shift = aim
	return true


## Put the lens on the camera, if it is not on already: a value set again
## unchanged is a frame drawn (IdleDraw).
##
## Perspective is a frustum, so its middle can be off the window's: the
## same field of view across the window's height as before, at the near
## plane, offset by the shift. Straight-on, the camera slides in its own
## plane instead, which for parallel lines is exactly the same picture.
func _put_lens() -> void:
	var room: Vector2 = _room()
	var now: Array = [_shift, room, projection, size, fov, near, far, h_offset, v_offset]
	if now == _lensed:
		return
	if projection == Camera3D.PROJECTION_ORTHOGONAL:
		var per: float = size / room.y
		h_offset = -_shift.x * per
		v_offset = _shift.y * per
	else:
		h_offset = 0.0
		v_offset = 0.0
		var tall: float = 2.0 * near * tan(deg_to_rad(fov) * 0.5)
		set_frustum(tall, Vector2(-_shift.x, _shift.y) * tall / room.y, near, far)
	_lensed = [_shift, room, projection, size, fov, near, far, h_offset, v_offset]


## The views a point of the window can be over: this camera's, and the
## second view's beside it (View, Split).
const MAIN := 0
const SECOND := 1

## The second view beside this one (SplitView), or null. A point over its
## picture is that view's: a ray through it, and where a point of the model
## is drawn, are its camera's, so a click, a box, a handle or a Connect point
## there acts through it, and a wheel or a drag over it moves it, never this.
var second: SplitView


## Which view a point of the window is over: [constant SECOND] over the
## second view's picture, else [constant MAIN].
func view_at(at: Vector2) -> int:
	return SECOND if second != null and second.has_point(at) else MAIN


## Whether [param view] is the second view, and it is showing. A drag begun
## in it says so for every point after, wherever the pointer goes.
func _in_second(at: Vector2, view: int) -> bool:
	if second == null or not second.is_showing() or second.pose().is_empty():
		return false
	return view == SECOND or (view < 0 and second.has_point(at))


## Where a point of the model is drawn in [param view], in the window's units.
func screen_of(point: Vector3, view: int = MAIN) -> Vector2:
	if view == SECOND and _in_second(Vector2.ZERO, view):
		return second.on_screen(point)
	return unproject_position(point)


## Whether a point of the model is behind [param view]'s eye.
func behind(point: Vector3, view: int = MAIN) -> bool:
	if view == SECOND and _in_second(Vector2.ZERO, view):
		return second.behind(point)
	return is_position_behind(point)


## The way [param view]'s eye faces: x to the right, y up, z towards it.
func eye_basis(view: int = MAIN) -> Basis:
	if view == SECOND and _in_second(Vector2.ZERO, view):
		return second.eye().global_transform.basis.orthonormalized()
	return global_transform.basis.orthonormalized()


## [param view]'s camera, and a point of the window as it measures the
## screen, for what takes a Camera3D (Grab.follow).
func eye_of(view: int) -> Camera3D:
	return second.eye() if view == SECOND and _in_second(Vector2.ZERO, view) else self


func on_eye(at: Vector2, view: int) -> Vector2:
	return second.in_picture(at) if view == SECOND and _in_second(at, view) else at


## Where a ray through a point on the screen starts: the eye, or straight-on
## the point on the near plane. In the viewport's units, as an event's
## position is. In the view the point is over, or [param view]'s.
func ray_origin(at: Vector2, view: int = -1) -> Vector3:
	if _in_second(at, view):
		return second.ray_through(at)[0]
	if not is_inside_tree():
		return global_position
	var eye: Transform3D = get_camera_transform()
	if projection != Camera3D.PROJECTION_ORTHOGONAL:
		return eye.origin
	return eye * _through_lens(at)


## Which way a ray through a point on the screen goes, through the lens the
## view is drawn with.
func ray_normal(at: Vector2, view: int = -1) -> Vector3:
	if _in_second(at, view):
		return second.ray_through(at)[1]
	if not is_inside_tree():
		return -global_transform.basis.z
	var eye: Transform3D = get_camera_transform()
	if projection == Camera3D.PROJECTION_ORTHOGONAL:
		return -eye.basis.z.normalized()
	return (eye.basis * _through_lens(at)).normalized()


## A point on the screen, on the near plane, in the camera's own space: the
## projection the view is drawn with, run backwards.
func _through_lens(at: Vector2) -> Vector3:
	var room: Vector2 = _room()
	var clip := Vector4(at.x / room.x * 2.0 - 1.0, 1.0 - at.y / room.y * 2.0, -1.0, 1.0)
	var back: Vector4 = get_camera_projection().inverse() * clip
	return Vector3(back.x, back.y, back.z) / back.w


## Perspective or straight-on.
##
## Orthographic is how a CAD drawing is read: parallel edges stay
## parallel, so two walls that are the same length measure the same on
## screen and a straight-on view is actually straight on. Perspective is
## how the thing will look on a table. Both are wanted, at different
## moments.
##
## Zoom scales the view rather than moving the camera when it is
## straight-on, because moving an orthographic camera changes nothing
## at all — which reads as the zoom being broken.
func square_on(yes: bool) -> void:
	if yes == (projection == Camera3D.PROJECTION_ORTHOGONAL):
		return
	projection = (Camera3D.PROJECTION_ORTHOGONAL if yes
		else Camera3D.PROJECTION_PERSPECTIVE)
	# Matched so the switch does not change how big the model looks.
	if yes:
		size = 2.0 * _target_distance * tan(deg_to_rad(fov) * 0.5)
	else:
		_target_distance = clampf(
			size * 0.5 / tan(deg_to_rad(fov) * 0.5),
			min_distance, max_distance)
	_put_lens()


func is_square_on() -> bool:
	return projection == Camera3D.PROJECTION_ORTHOGONAL


## Whether a framing that asks no margin of its own (Fit, an open, New, the
## whole model or the selection shown) fits the box by its corners
## ([method frame_corners]) rather than by the ball round it: the studio's
## view on a phone (Main, with PhoneShell). Framed by the ball, Full on a
## 390 x 844 phone drew a new model's plate 37% across its room and smaller
## than Simple had just drawn it (phonewalk, 2026-12-04). A framing with its
## own margin (a saved view, a section, a comparison) keeps the ball's.
var fits_by_corners: bool = false

## The room a fit by the corners leaves round them, as Simple's.
const CORNER_FIT := 1.08


## Frame a box so it fills the view with a little room around it: by the
## ball round it, with [param margin] to spare, or with none given by
## [member fits_by_corners]'s way where that is on.
func frame(box: AABB, margin: float = 0.0) -> void:
	if margin <= 0.0:
		if fits_by_corners:
			frame_corners(box, CORNER_FIT)
			return
		margin = 1.25
	_frame_ball(box, margin)


func _frame_ball(box: AABB, margin: float) -> void:
	if box.size.length_squared() <= 0.0:
		return
	var line: float = _floor_line()
	_target_focus = box.get_center()
	var radius: float = maxf(box.size.length() * 0.5, min_distance)
	# The distance at which a sphere of this radius fits the narrower of
	# the two fields of view. The vertical one alone is the narrower only
	# on a window wider than it is tall: a phone held upright framed the
	# model to its height and cut off both its sides.
	#
	# Of the part of the window the model is seen in, not of the window:
	# the field of view spans the window's height, and the seen rect is
	# less than that across and down. Framed to the window, the ball round
	# a model took 92% of the room a 1280 x 720 window gives it, where the
	# margin means it to take 76% (centring_probe).
	#
	# And of the part of that nothing lies over ([member over]): the ball in
	# the clear part with the most room each way, drawn at its middle.
	var clear: Rect2 = clear_rect(Vector2.ONE)
	var share: float = minf(clear.size.x, clear.size.y) / _room().y
	var half: float = atan(tan(deg_to_rad(fov) * 0.5) * share)
	_target_distance = clampf(
		radius / sin(half) * margin, min_distance, max_distance)
	if projection == Camera3D.PROJECTION_ORTHOGONAL:
		size = radius * 2.0 * margin / share
	var off: Vector2 = clear.get_center() - seen_rect().get_center()
	var axes: Array = _view_axes()
	if off != Vector2.ZERO and not axes.is_empty():
		# The focus moved the other way in the view's plane, so the middle
		# is drawn that far off the lens's: at its distance, a point's
		# place on the screen moves this many LDU a unit.
		var across: float = size if projection == Camera3D.PROJECTION_ORTHOGONAL \
			else 2.0 * tan(deg_to_rad(fov) * 0.5) * _target_distance
		var per: float = across / _room().y
		_target_focus += ((axes[0] as Vector3) * -off.x + (axes[1] as Vector3) * off.y) * per
	_keep_over_floor(line)
	framed.emit(_target_focus)


## The view's own axes where it is going, as look_at makes them: [right, up,
## back], or [] looking straight along the up it turns about.
func _view_axes() -> Array:
	var back: Vector3 = _eye_at(_target_pitch, 1.0, Vector3.ZERO).normalized()
	var right: Vector3 = (_target_frame * Vector3.UP).cross(back)
	if right.length_squared() < 0.000001:
		return []
	right = right.normalized()
	return [right, back.cross(right), back]


## The part of [method seen_rect] a framing fits the model into, for a
## picture of the model [param picture] across to down: of the rects that
## nothing in [member over] lies over, the one that picture is drawn largest
## in, the one nearest the middle of those it is as large in. The whole seen
## rect where nothing lies over it, or where nothing a finger could use is
## left clear.
func clear_rect(picture: Vector2) -> Rect2:
	var whole: Rect2 = seen_rect()
	if not over.is_valid():
		return whole
	return clear_in(whole, over.call() as Array, picture)


## Of the rects inside [param whole] that none of [param covers] lies over
## ([method free_rects]), the one a picture of [param picture]'s shape is
## drawn largest in, the one nearest the middle of [param whole] of those it
## is as large in; [param whole] where nothing a finger could use is clear.
static func clear_in(whole: Rect2, covers: Array, picture: Vector2) -> Rect2:
	var free: Array[Rect2] = free_rects(whole, covers, LEAST_CLEAR)
	if free.is_empty():
		return whole
	var wide: float = maxf(picture.x, 0.000001)
	var tall: float = maxf(picture.y, 0.000001)
	var scales: Array[float] = []
	var most: float = 0.0
	for rect: Rect2 in free:
		scales.append(minf(rect.size.x / wide, rect.size.y / tall))
		most = maxf(most, scales[-1])
	var middle: Vector2 = whole.get_center()
	var best: Rect2 = free[0]
	var nearest: float = INF
	for n: int in free.size():
		if scales[n] < most * 0.98:
			continue
		var away: float = free[n].get_center().distance_to(middle)
		if away < nearest:
			nearest = away
			best = free[n]
	return best


## The least a clear part is across and down, in the viewport's units: a
## fingertip's; under that a model framed into it is too small to build on.
const LEAST_CLEAR := 44.0


## The rects inside [param room] that no rect of [param covers] lies over,
## at least [param least] each way: for each band between a top (the room's,
## or the foot of something over it) and a bottom (the room's, or the top of
## something), the stretches across that nothing in the band lies over. Every
## rect as large as it can be is among them (its top, bottom and sides each
## meet a cover or the room's edge), with some smaller ones, which the
## choice of one passes over (a few hundred for Simple's dozen controls).
static func free_rects(room: Rect2, covers: Array, least: float = 1.0) -> Array[Rect2]:
	var inside: Array[Rect2] = []
	for found: Variant in covers:
		if not found is Rect2:
			continue
		var cut: Rect2 = (found as Rect2).intersection(room)
		if cut.size.x > 0.0 and cut.size.y > 0.0:
			inside.append(cut)
	var out: Array[Rect2] = []
	if inside.is_empty():
		out.append(room)
		return out
	var tops: Array[float] = [room.position.y]
	var bottoms: Array[float] = [room.end.y]
	for cover: Rect2 in inside:
		tops.append(cover.end.y)
		bottoms.append(cover.position.y)
	for top: float in tops:
		for bottom: float in bottoms:
			if bottom - top < least:
				continue
			var spans: Array[Vector2] = []
			for cover: Rect2 in inside:
				if cover.position.y < bottom and cover.end.y > top:
					spans.append(Vector2(cover.position.x, cover.end.x))
			spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
			var from: float = room.position.x
			spans.append(Vector2(room.end.x, room.end.x))
			for span: Vector2 in spans:
				if span.x - from >= least:
					out.append(Rect2(from, top, span.x - from, bottom - top))
				from = maxf(from, span.y)
	return out


## Frame [param box] by its corners as the view's direction sees them, not by
## the ball round it: a flat plate seen from above is far less tall than its
## ball, and framed by the ball Simple's new 16 x 16 plate took 43% of a
## 1280 x 800 window's room. Each corner kept inside the part of the window
## the model is seen in, with [param margin] to spare, as [method frame]'s.
##
## With [param shape], points round what of the box is drawn (the corners of
## its parts, a few hundred: SimpleLayer's), those instead of the box's
## eight: the box of a house on its base plate is as tall as its aerial all
## the way across the plate, and framed by it the house was drawn low and
## small, a quarter of the room empty over it (framefit2).
func frame_corners(box: AABB, margin: float = 1.05, shape: PackedVector3Array = PackedVector3Array()) -> void:
	var line: float = _floor_line()
	_frame_ball(box, margin)
	if box.size.length_squared() <= 0.0 or projection == Camera3D.PROJECTION_ORTHOGONAL:
		return
	var axes: Array = _view_axes()
	if axes.is_empty():
		return
	var right: Vector3 = axes[0]
	var up: Vector3 = axes[1]
	var back: Vector3 = axes[2]
	# Each corner across, up and toward the eye from the focus.
	var corners: Array[Vector3] = []
	if shape.is_empty():
		for n: int in 8:
			shape.append(box.get_endpoint(n))
	for point: Vector3 in shape:
		var from_focus: Vector3 = point - _target_focus
		corners.append(Vector3(from_focus.dot(right), from_focus.dot(up), from_focus.dot(back)))
	# Fitted to the whole seen rect first, for the picture's shape; then, where
	# something lies over the rect, into the clear part that shape is drawn
	# largest in ([method clear_rect]); then round what floats over that.
	var whole: Rect2 = seen_rect()
	var fit: Array = _fit_corners(corners, whole, margin)
	var clear: Rect2 = clear_rect(fit[2])
	if clear != whole:
		fit = _fit_corners(corners, clear, margin)
	kept_size = false
	if floats.is_valid():
		var eight: Array[Vector3] = []
		for n: int in 8:
			var from_focus: Vector3 = box.get_endpoint(n) - _target_focus
			eight.append(Vector3(from_focus.dot(right), from_focus.dot(up), from_focus.dot(back)))
		fit = _round_floats(corners, eight, clear, fit, margin)
	var shift: Vector2 = fit[1]
	_target_focus += right * shift.x + up * shift.y
	_target_distance = clampf(float(fit[0]), min_distance, max_distance)
	_keep_over_floor(line)


## [param fit] ([method _fit_corners]: [param corners] drawn as large as they
## go in [param room], the part of the seen rect the bars leave) kept clear of
## what [member floats] over it where that costs no more than the least size:
## the box's [param eight] corners framed in the whole seen rect, the size
## Simple drew a model at before framefit2, or where the bars leave too little
## room for that, as large as the model goes in [param room]. Where the part
## clear of them is too small for that, at that size, as near that part as
## [param room] lets it: the floating controls lie over the model's edge, its
## middle clear of them.
func _round_floats(corners: Array[Vector3], eight: Array[Vector3], room: Rect2, fit: Array,
		margin: float) -> Array:
	var clear: Rect2 = clear_in(room, floats.call() as Array, fit[2])
	if clear == room:
		return fit
	var round_fit: Array = _fit_corners(corners, clear, margin)
	var least: float = maxf(float(_fit_corners(eight, seen_rect(), margin)[0]), float(fit[0]))
	if float(round_fit[0]) <= least:
		return round_fit
	# The clear part grown about its middle until the picture in it is of the
	# least size, slid back inside the room: a picture grows as its distance
	# falls, the clear part's limiting side with it. Again once, for the
	# picture's depth.
	var held: Array = round_fit
	var part: Rect2 = clear
	for _again: int in 2:
		var grow: float = float(held[0]) / least
		if grow <= 1.001:
			break
		var size: Vector2 = (part.size * grow).min(room.size)
		var at: Vector2 = (part.get_center() - size * 0.5).clamp(room.position, room.end - size)
		part = Rect2(at, size)
		held = _fit_corners(corners, part, margin)
	kept_size = true
	return held if float(held[0]) <= least * 1.01 else fit


## How far back, and how far across and up the focus moves in the view's
## plane, for [param corners] (each across, up and toward the eye from the
## focus) to be drawn as large as they go inside [param clear], a part of
## the seen rect, with [param margin] to spare, their picture's middle at its
## middle: [distance, Vector2 slide, Vector2 the picture's size in lens units].
##
## The box's middle is not its picture's: its near side is drawn larger than
## its far side, and fitted about the middle a plate seen from above left a
## third of a 1280 x 800 room empty over it. The focus is moved in the view's
## plane until the picture is as far from each side of the room as from the
## other, the distance found again each time.
func _fit_corners(corners: Array[Vector3], clear: Rect2, margin: float) -> Array:
	# How far off the middle a point may be, for each unit it is away: the
	# lens spans the window's height (Camera3D keeps the height), and the
	# focus is in the middle of the seen part (_put_lens).
	var per: float = tan(deg_to_rad(fov) * 0.5) / _room().y
	var wide: float = per * clear.size.x
	var tall: float = per * clear.size.y
	# Where the clear part's middle is off the lens's, in the same units (up
	# is up). A corner drawn there is one leaned by its depth from the focus,
	# so the fit is the centred one of the corners leaned so: the slide found
	# for them is the focus's slide and the middle's lean at that distance.
	var middle: Vector2 = clear.get_center() - seen_rect().get_center()
	var off := Vector2(middle.x, -middle.y) * 2.0 * per
	var leaned: Array[Vector3] = []
	for corner: Vector3 in corners:
		leaned.append(Vector3(corner.x + off.x * corner.z, corner.y + off.y * corner.z, corner.z))
	var shift := Vector2.ZERO
	var far: float = 0.0
	var low := Vector2.ZERO
	var high := Vector2.ZERO
	for _again: int in 4:
		far = 0.0
		for corner: Vector3 in leaned:
			far = maxf(far, corner.z + absf(corner.x - shift.x) / wide)
			far = maxf(far, corner.z + absf(corner.y - shift.y) / tall)
		far *= margin
		low = Vector2(INF, INF)
		high = Vector2(-INF, -INF)
		for corner: Vector3 in leaned:
			var depth: float = maxf(far - corner.z, 0.001)
			var drawn := Vector2((corner.x - shift.x) / depth, (corner.y - shift.y) / depth)
			low = low.min(drawn)
			high = high.max(drawn)
		shift += (low + high) * 0.5 * far
	return [far, shift - off * far, high - low]


## Point the camera from a named direction, keeping the focus: of the model
## the right way up.
func set_view(view: String) -> void:
	_target_frame = Basis.IDENTITY
	match view:
		"front": _target_yaw = 0.0; _target_pitch = 0.0
		"back": _target_yaw = PI; _target_pitch = 0.0
		"left": _target_yaw = -PI * 0.5; _target_pitch = 0.0
		"right": _target_yaw = PI * 0.5; _target_pitch = 0.0
		"top": _target_yaw = 0.0; _target_pitch = _PITCH_LIMIT
		"bottom": _target_yaw = 0.0; _target_pitch = -_PITCH_LIMIT
		"isometric":
			_target_yaw = deg_to_rad(-45.0)
			_target_pitch = atan(1.0 / sqrt(2.0))
		_: _target_yaw = _DEFAULT_YAW; _target_pitch = _DEFAULT_PITCH
