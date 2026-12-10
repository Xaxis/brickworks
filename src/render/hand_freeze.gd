## While a section lifted off the model is dragged on a slow device, the
## model drawn once and only what moves drawn each frame (bigdrag).
##
## In a browser drawing in software (SwiftShader, which is what a weak device
## is here) a frame of the corner shop's 797 parts is the model's triangles,
## 0.2 to 0.9 s of them, whatever moved; FrameBudget has cut what it can
## cut, and what is left is the model itself (docs/SLOW_DEVICES.md,
## perfmap). A drag moves the hand and nothing else, so the model standing
## still is drawn once, into [member _still], and each frame of the drag
## draws only the hand, into [member _live]: the parts carried (Carry's
## ghost), the marks round the hand (JointMarks) and the turning point
## (Main's pivot mark), all on [constant HAND_LAYER] or SplitView.MAIN_ONLY.
## The window's own 3D is off meanwhile, and the two pictures stand in its
## place under the interface, the hand's laid over the model's.
##
## What it gives up while the hand moves: the hand is drawn over the model,
## not behind a wall in front of it. So the moment the pointer rests
## ([member rest_ms]) the model is drawn whole again, the hand behind what is
## in front of it, and frozen again once the pointer moves on: the picture a
## builder stops to look at is right. The model is drawn whole again too when
## the view moves, when the model changes under the hand (a session's or a
## builder's part), when the window or what FrameBudget cuts changes, and once
## the hand is put down or back, so nothing it shows is ever older than the
## frame it is drawn in.
##
## Only where FrameBudget has judged the device slow (it cut something): a
## device that draws a frame in time draws it as it always did, so a
## graphics card's frames are not changed at all. [member always] turns it
## on regardless, for a check.
class_name HandFreeze
extends Node

## The layer the hand is drawn on: the Carry's ghost and the marks round
## the hand are on it alone, so the model's picture leaves them out.
const HAND_LAYER := 1 << 17
## The layers the main view's camera sees.
const ALL_LAYERS := 0xFFFFF

## How long the pointer rests, ms, before the model is drawn whole under the
## hand (the class note).
const REST_MS := 120

## Frozen whatever the device: a check's switch.
static var always: bool = false
## [constant REST_MS], or longer for a check that holds the frozen picture.
var rest_ms: int = REST_MS
## How many times a rest drew the model whole (the page's state).
var rests: int = 0
## When the pointer (or a finger) last moved, whether it has since the last
## frame, and how many frames running it has not: a rest is two frames
## without a move as well as REST_MS, since where a frame takes longer than
## REST_MS a hand moving steadily can bring no move to every other one.
var _moved_ms: int = 0
var _moved: bool = false
var _still_frames: int = 0

var camera: Camera3D
var world: BrickWorld
var builder: Builder
var budget: FrameBudget
## The layers drawn with the hand as well as HAND_LAYER (Main's pivot mark).
var hand_layers: int = HAND_LAYER

## Whether the model is drawn as a picture now, and how many times it has
## been drawn so (the page's state, for a check).
var frozen: bool = false
var stills: int = 0

var _still: SubViewport
var _still_eye: Camera3D
var _live: SubViewport
var _live_eye: Camera3D
var _sheet: CanvasLayer
var _still_picture: TextureRect
var _live_picture: TextureRect
## What the model's picture was drawn for: the view, the window, the model.
var _drawn_for: Array = []
## The pose the view had last frame: frozen only once it stands still.
var _last_pose: Array = []


func _input(event: InputEvent) -> void:
	# From the events, not the window's pointer: a check's moves are events,
	# and a finger has no pointer.
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		_moved_ms = Time.get_ticks_msec()
		_moved = true


func _process(_delta: float) -> void:
	_still_frames = 0 if _moved else _still_frames + 1
	_moved = false
	if not _wanted():
		if frozen:
			_thaw()
		_last_pose = []
		return
	var pose: Array = _pose()
	var still: bool = pose == _last_pose
	_last_pose = pose
	if not still:
		# The view moving: drawn whole until it stands still again.
		if frozen:
			_thaw()
		return
	var wanted: Array = pose + [world.revision, budget.cuts.size() if budget != null else 0]
	if _still_frames >= 2 and Time.get_ticks_msec() - _moved_ms >= rest_ms:
		# The pointer resting: drawn whole, the hand behind what is in front
		# of it, the model's picture kept for when it moves on.
		if frozen:
			rests += 1
			_show(false)
		return
	if wanted != _drawn_for:
		_freeze(wanted)
	elif not frozen:
		_show(true)


## Whether the model should be a picture now: a section lifted off it is in
## hand, on a device that draws slowly.
func _wanted() -> bool:
	if camera == null or world == null or builder == null or not is_inside_tree():
		return false
	if not always and (budget == null or budget.cuts.is_empty()):
		return false
	return not world.hand().is_empty() and builder.is_carrying() and builder.carrying.lifted


## What the model's picture depends on of the view and the window.
func _pose() -> Array:
	var root: Viewport = get_viewport()
	return [camera.global_transform, camera.projection, camera.fov, camera.size, camera.near,
		camera.far, camera.h_offset, camera.v_offset, camera.keep_aspect, camera.frustum_offset,
		camera.cull_mask, root.size, root.scaling_3d_scale, root.msaa_3d]


func _freeze(drawn_for: Array) -> void:
	if _still == null:
		_make()
	var root: Viewport = get_viewport()
	for view: SubViewport in [_still, _live]:
		view.size = root.size
		view.scaling_3d_mode = root.scaling_3d_mode
		view.scaling_3d_scale = root.scaling_3d_scale
		view.msaa_3d = root.msaa_3d
		view.screen_space_aa = root.screen_space_aa
		view.use_debanding = root.use_debanding
	_follow(_still_eye, camera.cull_mask & ~hand_layers)
	_follow(_live_eye, hand_layers)
	_live_eye.environment = _hand_environment()
	# Drawn once, before the window's frame that shows it (a viewport is
	# drawn before the one it is shown in).
	_still.render_target_update_mode = SubViewport.UPDATE_ONCE
	var rect: Vector2 = root.get_visible_rect().size
	for picture: TextureRect in [_still_picture, _live_picture]:
		picture.position = Vector2.ZERO
		picture.size = rect
	_drawn_for = drawn_for
	stills += 1
	_show(true)


## The model's picture and the hand's over it, or the window's own 3D:
## the picture kept either way (UPDATE_ONCE leaves it drawn).
func _show(pictured: bool) -> void:
	frozen = pictured
	get_viewport().disable_3d = pictured
	if _sheet != null:
		_sheet.visible = pictured
		_live.render_target_update_mode = SubViewport.UPDATE_ALWAYS if pictured \
			else SubViewport.UPDATE_DISABLED


func _thaw() -> void:
	_drawn_for = []
	_show(false)
	if _still != null:
		_still.render_target_update_mode = SubViewport.UPDATE_DISABLED


## [param eye] where the view's camera is, seeing [param layers].
func _follow(eye: Camera3D, layers: int) -> void:
	eye.global_transform = camera.global_transform
	eye.projection = camera.projection
	eye.fov = camera.fov
	eye.size = camera.size
	eye.near = camera.near
	eye.far = camera.far
	eye.h_offset = camera.h_offset
	eye.v_offset = camera.v_offset
	eye.keep_aspect = camera.keep_aspect
	eye.frustum_offset = camera.frustum_offset
	eye.environment = camera.environment
	eye.attributes = camera.attributes
	eye.cull_mask = layers


## The hand's picture's look: the world's, its light and tone as the
## window's, with nothing behind it.
func _hand_environment() -> Environment:
	var shared: Environment = camera.environment if camera.environment != null \
		else get_viewport().find_world_3d().environment
	if shared == null:
		shared = get_viewport().find_world_3d().fallback_environment
	var own: Environment = shared.duplicate() if shared != null else Environment.new()
	own.background_mode = Environment.BG_CLEAR_COLOR
	own.background_color = Color(0, 0, 0, 0)
	return own


func _make() -> void:
	var world_3d: World3D = get_viewport().find_world_3d()
	_still = SubViewport.new()
	_still.name = "HandFreezeStill"
	_still_eye = Camera3D.new()
	_live = SubViewport.new()
	_live.name = "HandFreezeLive"
	_live.transparent_bg = true
	_live_eye = Camera3D.new()
	for pair: Array in [[_still, _still_eye], [_live, _live_eye]]:
		var view: SubViewport = pair[0]
		var eye: Camera3D = pair[1]
		view.world_3d = world_3d
		view.gui_disable_input = true
		view.audio_listener_enable_3d = false
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(view)
		eye.current = true
		view.add_child(eye)
	# Under the whole interface, where the window's own 3D was.
	_sheet = CanvasLayer.new()
	_sheet.name = "HandFreezeSheet"
	_sheet.layer = -100
	_sheet.visible = false
	add_child(_sheet)
	_still_picture = TextureRect.new()
	_still_picture.texture = _still.get_texture()
	_live_picture = TextureRect.new()
	_live_picture.texture = _live.get_texture()
	# The hand's picture is drawn over nothing, so its colours are already
	# times its cover: laid over the model's as such.
	var over := CanvasItemMaterial.new()
	over.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_live_picture.material = over
	for picture: TextureRect in [_still_picture, _live_picture]:
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheet.add_child(picture)


func _exit_tree() -> void:
	if frozen:
		_thaw()


## For the page (Main's state): whether a drag draws the model as a picture,
## and how many times it has drawn it so.
func page_state() -> Dictionary:
	return {"frozen": frozen, "stills": stills, "rests": rests}
