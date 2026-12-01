## A list thrown by a finger glides as far as a phone's does, and no further.
##
##   godot --headless --path . --script src/dev/fling_probe.gd
##
## fling272 (2026-10-25): first258 saw a medium 434-point drag on More's
## list, lifted while it was moving, glide 8,500 points, the whole list end
## to end. Godot's ScrollContainer slows a throw by a fixed 1,000 units a
## second every second, so its glide grows as the square of the speed it
## was thrown at; a thumb expects a phone's, which grows with the speed:
## iOS's UIScrollView slows a throw by 0.2% a millisecond ("normal"
## deceleration, 0.998 a ms), so it glides as far as about 500 ms of the
## speed it was thrown at.
##
## Here a list in a ScrollContainer, as every list and panel the app scrolls
## is one, is dragged by a finger as the web build hears one (each move
## twice: a touch's handed on as a mouse's, and the page's pointermove read
## as a mouse's own, which on ada7c2aa moved a list twice as far as the
## finger) at 0.5, 1, 2 and 4 points a millisecond and lifted
## while moving, with a point as many units as a phone's (720 across 390
## points) and as a tablet's (720 across 768). Each glide must be within 25%
## of iOS's for that speed; a slow drag must keep under the finger, a point
## for a point; and a drag held still 200 ms before it lifts must not glide.
## Then again at 8 frames a second, as a browser drawing in software draws:
## the moves a frame hears came in while the frame before it drew, and
## half the throws lift in the frame of their last move. A list that grows
## as it is scrolled (the parts bin) glides on into what it grew. A tap on
## a row still taps it, and once a glide ends nothing is looked at a frame.
## With the app's own handling of a throw (FlingScroll) where the build has
## it: on a build without, Godot's glide is measured.
extends SceneTree

## How fast each throw is, points a millisecond.
const SPEEDS: Array[float] = [0.5, 1.0, 2.0, 4.0]
## iOS's normal deceleration, a millisecond.
const IOS := 0.998
const SLACK := 0.25
## How many units a point is: a phone's, and a tablet's.
const SCALES: Dictionary = {"phone": 720.0 / 390.0, "tablet": 720.0 / 768.0}
## How long each drag moves before it lifts, ms, at the most: a fast one
## for as long as its 1,400 units of room take.
const DRAG_MS := 240.0

var _failures: int = 0
var _scroll: ScrollContainer
var _fling: Node
var _at := Vector2(200, 300)
var _tapped: int = 0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for _n: int in count:
		await process_frame


func _run() -> void:
	await process_frame
	Engine.max_fps = 60
	# A finger, as the web build's touches are: a ScrollContainer drags only
	# where the screen is touched.
	Input.emulate_touch_from_mouse = true
	# Each move heard on its own, as the web build hears a touch's beside
	# the page's pointermove (they come in turn, so neither is added to the
	# other as two of one kind in a row are).
	Input.use_accumulated_input = false
	print("── a list thrown by a finger (touch %s) ──" % ("on" if DisplayServer.is_touchscreen_available()
		else "OFF"))
	var fling_path := "res://src/ui/fling_scroll.gd"
	if ResourceLoader.exists(fling_path):
		_fling = (load(fling_path) as GDScript).new()
		root.add_child(_fling)
		print("    with the app's FlingScroll")
	else:
		print("    with Godot's own glide: this build has no FlingScroll")
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2.ZERO
	_scroll.size = Vector2(400, 1600)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(list)
	for n: int in 700:
		var row := Button.new()
		row.text = "Row %d" % n
		row.custom_minimum_size = Vector2(380, 100)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.pressed.connect(func() -> void: _tapped += 1)
		list.add_child(row)
	root.add_child(_scroll)
	await _frames(10)
	_check("the list is longer than its room: %d units of %d" % [int(list.size.y), int(_scroll.size.y)],
		list.size.y > 40000.0)
	for named: String in SCALES:
		await _scale(named, SCALES[named], SPEEDS)
	# A browser drawing in software: 8 frames a second.
	Engine.max_fps = 8
	await _scale("phone, 8 frames a second", SCALES["phone"], [0.5, 1.0, 2.0])
	Engine.max_fps = 60

	# A list that grows as it is scrolled, as the parts bin adds a page of
	# tiles as its foot comes near: a glide goes on into what it grew.
	var growing := ScrollContainer.new()
	growing.size = _scroll.size
	growing.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grown := VBoxContainer.new()
	growing.add_child(grown)
	_rows(grown, 70)
	var grower := Grower.new()
	grower.scroll = growing
	grower.grow = _rows.bind(grown, 20)
	growing.add_child(grower)
	_scroll.visible = false
	root.add_child(growing)
	var kept: ScrollContainer = _scroll
	_scroll = growing
	await _frames(10)
	var k: float = SCALES["phone"]
	var got: Dictionary = await _throw(2.0 * k, 0.0, false)
	var glide: float = float(got["glide"]) / k
	var ios: float = 2.0 / -log(IOS)
	_check("a list that grows as it is scrolled, thrown at 2.0 pt/ms: glides %d points, iOS %d (%+d%%), its foot met at %d units" % [
		roundi(glide), roundi(ios), roundi((glide / ios - 1.0) * 100.0), 70 * 104 - 1600],
		absf(glide / ios - 1.0) <= SLACK)
	_scroll = kept
	_scroll.visible = true
	growing.queue_free()
	await _frames(5)

	# A tap on a row taps it, and moves nothing.
	_scroll.scroll_vertical = 4000
	await _frames(10)
	_tapped = 0
	_at = Vector2(200, 800)
	_mouse(true)
	await _frames(3)
	_mouse(false)
	await _frames(10)
	_check("a tap on a row taps it (%d tapped) and the list stays (at %d)" % [_tapped, _scroll.scroll_vertical],
		_tapped == 1 and _scroll.scroll_vertical == 4000)
	if _fling != null:
		_check("once the glides end, nothing is looked at a frame (processing: %s)" % _fling.is_processing(),
			not _fling.is_processing())
	print("fling probe: %s" % ("a throw glides as a phone's does" if _failures == 0
		else "%d checks failed" % _failures))
	quit(1 if _failures > 0 else 0)


## Throws at each of [param speeds], points a ms, a point [param k] units.
func _scale(named: String, k: float, speeds: Array) -> void:
	print("── %s: a point is %.2f units ──" % [named, k])
	var n: int = 0
	for speed: float in speeds:
		n += 1
		var got: Dictionary = await _throw(speed * k, 0.0, n % 2 == 0)
		var glide: float = float(got["glide"]) / k
		var ios: float = speed / -log(IOS)
		var off: float = glide / ios - 1.0
		_check("thrown at %.1f pt/ms%s: glides %d points, iOS %d (%+d%%); under the finger %.2f a point" % [
			speed, ", lifted with its last move" if n % 2 == 0 else "", roundi(glide), roundi(ios),
			roundi(off * 100.0), float(got["tracked"])],
			absf(off) <= SLACK and absf(float(got["tracked"]) - 1.0) <= 0.05)
	var held: Dictionary = await _throw(2.0 * k, 200.0, false)
	_check("held still 200 ms before it lifts: glides %.1f points" % (float(held["glide"]) / k),
		float(held["glide"]) / k < 1.0)


## [param count] rows a finger can drag the list by, added to [param box].
func _rows(box: VBoxContainer, count: int) -> void:
	for n: int in count:
		var row := Button.new()
		row.custom_minimum_size = Vector2(380, 100)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		box.add_child(row)


## Grows its list by a page as its foot comes near, as PartsBin does.
class Grower extends Node:
	var scroll: ScrollContainer
	var grow: Callable

	func _process(_delta: float) -> void:
		var bar: VScrollBar = scroll.get_v_scroll_bar()
		if bar.max_value > 0.0 and bar.max_value - bar.value - bar.page < 260.0:
			grow.call()


## A finger's press or lift, as Godot hands a touch on to the window as a
## mouse's (DEVICE_ID_EMULATION).
func _mouse(pressed: bool) -> void:
	var press := InputEventMouseButton.new()
	press.device = InputEvent.DEVICE_ID_EMULATION
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = pressed
	press.position = _window() * _at
	press.global_position = press.position
	press.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	_send(press)


## A finger's move, as the web build hears it: as a touch's, handed on as a
## mouse's (DEVICE_ID_EMULATION), and again as the page's pointermove of
## type touch, which Godot's web input reads as a mouse's own (device 0).
func _move(by: Vector2) -> void:
	_at += by
	for device: int in [InputEvent.DEVICE_ID_EMULATION, 0]:
		var motion := InputEventMouseMotion.new()
		motion.device = device
		motion.position = _window() * _at
		motion.global_position = motion.position
		motion.relative = _window().basis_xform(by)
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		_send(motion)


## [param event] to the window, as the web build's input comes: heard by
## the window first, and by the controls at the start of the next frame.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)


## From the window's own units to its pixels: a headless window is 64
## pixels and drawn 1,600 units across.
func _window() -> Transform2D:
	return root.get_final_transform()


## A finger down on the list, dragged up at [param speed] units a ms for
## DRAG_MS, held still [param still] ms, and lifted, in the frame of its
## last move when [param with_last]: {glide: how far the list went on after
## it lifted, units; tracked: how far the list went for each unit the
## finger went while it was down}.
func _throw(speed: float, still: float, with_last: bool) -> Dictionary:
	_scroll.scroll_vertical = 4000
	await _frames(20)
	_at = Vector2(200, 1550)
	_mouse(true)
	await _frames(2)
	var from: float = _scroll.scroll_vertical
	var moved: float = 0.0
	var tracked: float = 0.0
	var last: int = Time.get_ticks_usec()
	var began: int = last
	# No further than the room it has: a finger stays on the screen.
	var drag_ms: float = minf(DRAG_MS, 1400.0 / speed)
	# And over two frames at least: the list's pace under the finger is read
	# in the frame after a move. At 8 frames a second on a loaded box one
	# frame took the whole 240 ms, the drag ended with nothing read, and the
	# list was said to go 0.00 a point under the finger (rel-m372).
	var frames: int = 0
	while (Time.get_ticks_usec() - began) / 1000.0 < drag_ms or (frames < 2 and moved < 1400.0):
		await process_frame
		frames += 1
		# The moves sent before this frame, heard.
		if moved > 0.0:
			tracked = (_scroll.scroll_vertical - from) / moved
		var now: int = Time.get_ticks_usec()
		var step: float = speed * (now - last) / 1000.0
		last = now
		# The finger goes up the screen: the list's content comes with it.
		_move(Vector2(0, -step))
		moved += step
	# Where the list was as the finger lifted: all its moves heard, at the
	# pace it went under the finger.
	var lifted: float = from + moved * tracked
	if not with_last:
		await process_frame
		lifted = _scroll.scroll_vertical
		var still_from: int = Time.get_ticks_usec()
		while still > 0.0 and (Time.get_ticks_usec() - still_from) / 1000.0 < still:
			await process_frame
	_mouse(false)
	await process_frame
	var was: int = _scroll.scroll_vertical
	var same: int = 0
	var waited: int = Time.get_ticks_msec()
	while same < 30 and Time.get_ticks_msec() - waited < 20000:
		await process_frame
		same = same + 1 if _scroll.scroll_vertical == was else 0
		was = _scroll.scroll_vertical
	return {"glide": absf(_scroll.scroll_vertical - lifted), "tracked": tracked}
