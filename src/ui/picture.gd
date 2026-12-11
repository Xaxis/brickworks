## A picture of the model to keep: large, sharp, on a clear background.
##
## Studio has a renderer for this and Mecabricks a Blender add-on; here
## the only picture of a model was a screenshot with the panels round it,
## or the command line's --shot, which nobody using the app would find.
## So Export offers one: the model alone — no baseplate, no ghost, no
## outline, no grid — seen from where the view is looking, framed to fill
## the picture, at several times the screen's size, with nothing behind it
## so it sits on any page. A baseplate is in it only when it is part of the
## model (ModelFloor), as Studio's and LEGO's own pictures have it: a car
## on the plate the view stands it on is a car, not a car parked on a lawn.
##
## Drawn by a viewport of its own looking at the same world as the app's,
## with the scene's lights and a copy of its environment that clears to
## nothing instead of drawing the sky.
class_name Picture
extends Node

## The picture's size, in pixels. Three to two, the shape of a print.
const SIZE := Vector2i(2400, 1600)

var world: BrickWorld
var camera: Camera3D
var scenery: Dictionary = {}
## Everything drawn in the world that is not the model: the ghost, the
## turning mark. Hidden while the picture is taken and shown again after.
## (The selection's outline is drawn over the window, not in the world, so
## a picture never sees it.)
var aside: Array[Node3D] = []
## Called after the picture, to put back whatever else hides bricks.
var shown_again: Callable = func() -> void: pass


## Whether a picture can be taken at all: a headless run draws no frame,
## and [method take] waits for two to be drawn.
static func possible() -> bool:
	return DisplayServer.get_name() != "headless"


## Draw the model and return the picture, or null if there is nothing to
## draw or nothing can be drawn ([method possible]). Takes a few frames.
## With [param room] (a share of the picture's height), framed on what is
## drawn, not on the parts' boxes: a small first picture says where the
## model's own pixels are, and the lens is narrowed to them with that room
## round them on every side ([method _fit_drawn]). A link's picture is
## framed so (SharePanel, uxfixZ): framed on the boxes, a roof's slopes and
## a car's round wheels left it a fifth empty.
func take(size: Vector2i = SIZE, room: float = -1.0) -> Image:
	if not possible():
		return null
	var corners: PackedVector3Array = await _corners()
	if corners.is_empty():
		return null
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.world_3d = get_viewport().world_3d
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)

	var lens := Camera3D.new()
	lens.fov = camera.fov
	lens.near = camera.near
	lens.far = camera.far
	# Perspective or straight-on. Not the view's lens, which is shifted to
	# the middle of the model's column (CadCamera): this picture has a lens
	# of its own, shifted to the middle of what it draws (_frame).
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL \
		if camera.projection == Camera3D.PROJECTION_ORTHOGONAL \
		else Camera3D.PROJECTION_PERSPECTIVE
	var environment: Environment = _clear_environment()
	if environment != null:
		lens.environment = environment
	view.add_child(lens)
	_frame(lens, corners, float(size.x) / float(size.y))
	lens.current = true

	# The model alone.
	var keep: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id) and not brick.hidden:
			keep[brick.id] = true
	world.show_only(keep)
	# The parts in their own colours: View, Weak joints' tint is the
	# studio's, never the picture's.
	var weak: Dictionary = world.weak_ids()
	if not weak.is_empty():
		world.set_weak({})
	var was_visible: Array[bool] = []
	for node: Node3D in aside:
		was_visible.append(node.visible)
		node.visible = false

	if room >= 0.0:
		view.size = Vector2i(maxi(size.x / FIRST_LOOK, 64), maxi(size.y / FIRST_LOOK, 32))
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		_fit_drawn(lens, view.get_texture().get_image(), float(size.x) / float(size.y), room)
		view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()

	for n: int in aside.size():
		aside[n].visible = was_visible[n]
	# Back as they were, unless a weighing meanwhile set its own.
	if not weak.is_empty() and world.weak_ids().is_empty():
		world.set_weak(weak)
	world.show_only({})
	shown_again.call()
	view.queue_free()
	return image


## Save it where a person will find it: the browser's downloads, or
## [param into] (the folder they chose, or Downloads). Returns a line to
## tell them.
static func keep(image: Image, file_name: String, into: String = "") -> String:
	return Download.give_bytes(image.save_png_to_buffer(), file_name, "image/png", into)


## The ground a link's picture is on (SharePanel), lighter at the top: the
## studio's warm light, as the gallery's cards (CardPhoto's desk) and the
## link's turning clip (web/turntable-clip.js BACKDROP) have it. It was a
## cold blue-white, the model small in it (uxaudit10's de1024_34).
const GROUND_TOP := Color(0.957, 0.941, 0.914)
const GROUND_FOOT := Color(0.859, 0.824, 0.769)
## The shadow under a link's picture's model: a warm dark, at most this
## opaque where it is darkest.
const SHADOW_INK := Color(0.24, 0.19, 0.14)
const SHADOW_MOST := 0.42
## The room a link's picture keeps round the model on every side, a share of
## its height (SharePanel.CARD: 32 of 630).
const CARD_ROOM := 0.05
## The first picture [method take] frames a link's picture by, this many
## times smaller each way.
const FIRST_LOOK := 3


## [param shot], a picture with nothing behind it, on a soft ground lighter
## at the top, so the model reads on a page of any colour and with a viewer
## that shows no transparency: a link's preview on another site, and a
## model shown to a session (GalleryTool). No transparency left in it.
## With [param shadow], a soft shadow on the ground under the model's foot,
## as a lamp over a table lays one (a link's picture, [method card_of]).
static func on_ground(shot: Image, shadow: bool = false) -> Image:
	var size: Vector2i = shot.get_size()
	var card := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y: int in size.y:
		var t: float = float(y) / float(maxi(size.y - 1, 1))
		card.fill_rect(Rect2i(0, y, size.x, 1), GROUND_TOP.lerp(GROUND_FOOT, t))
	var model: Image = shot
	if model.get_format() != Image.FORMAT_RGBA8:
		model = shot.duplicate()
		model.convert(Image.FORMAT_RGBA8)
	if shadow:
		var drawn: Rect2i = model.get_used_rect()
		if drawn.size.x > 1 and drawn.size.y > 1:
			_shadow(card, drawn)
	card.blend_rect(model, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	card.convert(Image.FORMAT_RGB8)
	return card


## A link's picture of [param shot], the model with nothing behind it framed
## with room round it ([method take] with [constant CARD_ROOM]): on the
## warm ground, a soft shadow under it. Opaque.
static func card_of(shot: Image) -> Image:
	return on_ground(shot, true)


## [param image] cut round the model in it to [param size]'s shape, with
## [param room] (a share of the height) kept round the model on every side,
## and scaled to [param size]: a Hero picture as a link's picture (SharePanel).
## Render frames its Hero to fill 70% of a 16:9 picture
## (RenderSettings.HERO_FRAMING), and cut to the card round its middle it was
## the house small in a white field (uxaudit10's de1024_34). The model is
## found as what is unlike the backdrop: in a picture with a clear backdrop,
## its opaque pixels; on a backdrop of its own, the pixels unlike their row's
## two ends (a sweep is lighter at the top, alike across), looked for in a
## copy at most [constant LOOKED_AT] wide. Opaque: a clear one goes on the
## ground with a shadow ([method on_ground]).
static func cut_to_model(image: Image, size: Vector2i, room: float = CARD_ROOM) -> Image:
	var whole: Image = image
	if whole.get_format() != Image.FORMAT_RGBA8:
		whole = image.duplicate()
		whole.convert(Image.FORMAT_RGBA8)
	var clear: bool = whole.detect_alpha() != Image.ALPHA_NONE and whole.get_pixel(0, 0).a < 0.5
	var model: Rect2i = whole.get_used_rect() if clear else _unlike_backdrop(whole)
	var wide: float = float(size.x) / float(size.y)
	var cut := Rect2i(Vector2i.ZERO, whole.get_size())
	if model.size.x > 1 and model.size.y > 1:
		var tall: float = maxf(model.size.y / (1.0 - 2.0 * room), model.size.x / (wide - 2.0 * room))
		# Never more than the picture has: a model filling it whole keeps less room.
		tall = minf(tall, minf(whole.get_height(), whole.get_width() / wide))
		var across: float = tall * wide
		var middle: Vector2 = Vector2(model.position) + Vector2(model.size) * 0.5
		var at := Vector2(clampf(middle.x - across * 0.5, 0.0, whole.get_width() - across),
			clampf(middle.y - tall * 0.5, 0.0, whole.get_height() - tall))
		cut = Rect2i(Vector2i(roundi(at.x), roundi(at.y)), Vector2i(roundi(across), roundi(tall)))
		cut = cut.intersection(Rect2i(Vector2i.ZERO, whole.get_size()))
	var out: Image = whole.get_region(cut)
	out.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	if clear:
		return on_ground(out, true)
	out.convert(Image.FORMAT_RGB8)
	return out


## The widest copy [method cut_to_model] looks for a model in.
const LOOKED_AT := 320
## How unlike its row's ends a pixel is to be the model's, in any channel:
## more than the sweep's own shading and the floor's soft shadow.
const UNLIKE := 0.12


## The box round [param image]'s pixels unlike its backdrop, in [param
## image]'s own pixels; empty where there are none.
static func _unlike_backdrop(image: Image) -> Rect2i:
	var step: int = maxi(1, ceili(float(image.get_width()) / LOOKED_AT))
	var small: Image = image.duplicate()
	small.resize(maxi(image.get_width() / step, 2), maxi(image.get_height() / step, 2), Image.INTERPOLATE_BILINEAR)
	var w: int = small.get_width()
	var low := Vector2i(w, small.get_height())
	var high := Vector2i(-1, -1)
	for y: int in small.get_height():
		var left: Color = small.get_pixel(0, y)
		var right: Color = small.get_pixel(w - 1, y)
		for x: int in w:
			var seen: Color = small.get_pixel(x, y)
			var ground: Color = left.lerp(right, float(x) / float(w - 1))
			if maxf(maxf(absf(seen.r - ground.r), absf(seen.g - ground.g)), absf(seen.b - ground.b)) > UNLIKE:
				low = low.min(Vector2i(x, y))
				high = high.max(Vector2i(x, y))
	if high.x < 0:
		return Rect2i()
	var scale: Vector2 = Vector2(image.get_size()) / Vector2(small.get_size())
	return Rect2i(Vector2i(Vector2(low) * scale), Vector2i(Vector2(high - low + Vector2i.ONE) * scale))


## A soft shadow on [param card] under [param model], the box round the
## model's pixels: an oval as wide as the model nearly, its middle a little
## above the model's foot, so a lamp's soft edge shows round the foot.
static func _shadow(card: Image, model: Rect2i) -> void:
	var w: int = maxi(roundi(model.size.x * 0.94), 8)
	var h: int = clampi(roundi(model.size.x * 0.17), 6, maxi(roundi(card.get_height() * 0.16), 6))
	var blob := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	for y: int in 32:
		for x: int in 64:
			var far: float = Vector2((x + 0.5) / 32.0 - 1.0, (y + 0.5) / 16.0 - 1.0).length()
			blob.set_pixel(x, y, Color(SHADOW_INK, SHADOW_MOST * pow(clampf(1.0 - far, 0.0, 1.0), 1.5)))
	blob.resize(w, h, Image.INTERPOLATE_BILINEAR)
	card.blend_rect(blob, Rect2i(Vector2i.ZERO, Vector2i(w, h)),
		Vector2i(model.get_center().x - w / 2, model.end.y - roundi(h * 0.72)))


## [param lens] narrowed to what [param first] (a picture it drew, smaller)
## shows of the model, with [param room] round it, for a picture [param
## wide] times as wide as tall. Perspective, the near plane's window moved
## and shrunk (set_frustum), which from one eye is the same picture moved and
## enlarged; straight-on, the lens slid in its plane and its size shrunk.
func _fit_drawn(lens: Camera3D, first: Image, wide: float, room: float) -> void:
	if first == null or first.is_empty():
		return
	if first.get_format() != Image.FORMAT_RGBA8:
		first.convert(Image.FORMAT_RGBA8)
	var drawn: Rect2i = first.get_used_rect()
	if drawn.size.x < 2 or drawn.size.y < 2:
		return
	var w: float = first.get_width()
	var h: float = first.get_height()
	# Its window, as tall as the lens's size and as wide as the first picture's
	# shape makes it, and the model's part of it (across, up from its middle).
	var tall: float = lens.size
	var middle: Vector2 = lens.frustum_offset if lens.projection == Camera3D.PROJECTION_FRUSTUM else Vector2.ZERO
	var left: float = middle.x + (drawn.position.x / w - 0.5) * tall * w / h
	var right: float = middle.x + (drawn.end.x / w - 0.5) * tall * w / h
	var top: float = middle.y + (0.5 - drawn.position.y / h) * tall
	var foot: float = middle.y + (0.5 - drawn.end.y / h) * tall
	var model := Vector2((left + right) * 0.5, (top + foot) * 0.5)
	var needed: float = maxf((top - foot) / (1.0 - 2.0 * room), (right - left) / (wide - 2.0 * room))
	if lens.projection == Camera3D.PROJECTION_FRUSTUM:
		lens.set_frustum(needed, model, lens.near, lens.far)
	elif lens.projection == Camera3D.PROJECTION_ORTHOGONAL:
		var axes: Basis = lens.global_transform.basis
		lens.global_transform.origin += axes.x * model.x + axes.y * model.y
		lens.size = needed


## The scene's own environment, clearing to nothing instead of the sky.
## The sky is still what the plastic reflects and what lights it.
func _clear_environment() -> Environment:
	var scene: Environment = get_viewport().world_3d.environment
	if scene == null and camera.environment != null:
		scene = camera.environment
	if scene == null:
		return null
	var copy: Environment = scene.duplicate()
	copy.background_mode = Environment.BG_CLEAR_COLOR
	return copy


## How much of the picture's narrower way the model fills: a twentieth
## clear on each side.
const FILL := 0.9


## From the direction the view is looking, framed on what is drawn: every
## corner of every part, as the lens sees it, in the middle of the picture
## and filling it.
##
## This framed the box round the model, from its middle, and what is drawn
## is not the box: in perspective the near half of a model is drawn larger
## than the far half, and a model that is not a box leaves much of its box
## empty. The example car sat 5% low in its own picture and filled 64% of
## it; an L of bricks sat 9% low and 8% to one side and filled 44%
## (centring_probe).
##
## The eye stays where it was, as far back as takes in a ball round the
## model, so the picture is in no stronger perspective than before: put
## close enough to fill the picture with the view's own lens, an L's near
## end loomed over the rest. The lens is then shifted and narrowed to what
## that eye sees, which from one eye is the same picture moved and enlarged,
## so it is exactly in the middle both ways. Straight-on, the lens is slid
## in its plane, which is the same thing.
func _frame(lens: Camera3D, corners: PackedVector3Array, aspect: float) -> void:
	var axes: Basis = camera.global_transform.basis.orthonormalized()
	var across: Vector3 = axes.x
	var up: Vector3 = axes.y
	var ahead: Vector3 = -axes.z
	# The corners in the view's own axes: across, up and ahead.
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	for point: Vector3 in corners:
		var at := Vector3(point.dot(across), point.dot(up), point.dot(ahead))
		low = low.min(at)
		high = high.max(at)
	var middle: Vector3 = (low + high) * 0.5
	if lens.projection == Camera3D.PROJECTION_ORTHOGONAL:
		lens.global_transform = Transform3D(axes,
			across * middle.x + up * middle.y + ahead * (low.z - 100.0))
		lens.size = maxf(high.y - low.y, (high.x - low.x) / aspect) / FILL
		lens.far = maxf(camera.far, high.z - low.z + 200.0)
		return

	var radius: float = (high - low).length() * 0.5
	var half_tall: float = deg_to_rad(lens.fov) * 0.5
	var half_wide: float = atan(tan(half_tall) * aspect)
	var back: float = radius / sin(minf(half_tall, half_wide)) * 1.05
	var eye: Vector3 = across * middle.x + up * middle.y + ahead * (middle.z - back)

	# What that eye sees, as the slope of a ray from it: across and up over
	# the distance ahead.
	var seen_low := Vector2(INF, INF)
	var seen_high := Vector2(-INF, -INF)
	var nearest: float = INF
	var farthest: float = 0.0
	for point: Vector3 in corners:
		var from_eye: Vector3 = point - eye
		var deep: float = from_eye.dot(ahead)
		var at := Vector2(from_eye.dot(across), from_eye.dot(up)) / deep
		seen_low = seen_low.min(at)
		seen_high = seen_high.max(at)
		nearest = minf(nearest, deep)
		farthest = maxf(farthest, deep)
	var tall: float = maxf(seen_high.y - seen_low.y, (seen_high.x - seen_low.x) / aspect) / FILL
	lens.global_transform = Transform3D(axes, eye)
	lens.near = clampf(nearest * 0.5, 0.05, camera.near)
	lens.far = maxf(camera.far, farthest * 1.5)
	lens.set_frustum(lens.near * tall, (seen_low + seen_high) * 0.5 * lens.near,
		lens.near, lens.far)


## The corners of every part shown, each part's box turned with the part.
## What is drawn lies inside them and reaches them nearly everywhere. A
## slice of the model a frame (FramePace): Orthanc is 9,429 parts.
func _corners() -> PackedVector3Array:
	var corners := PackedVector3Array()
	var pace := FramePace.new()
	for brick: BrickWorld.Brick in world.bricks():
		if pace.due():
			await pace.next()
		if scenery.has(brick.id) or brick.hidden:
			continue
		var part: Lbm.PartMesh = world.library.mesh_for(brick.part_id)
		if part != null:
			add_corners(corners, brick.transform, part.bounds)
	return corners


## A box's eight corners, placed: what a picture is framed on. ModelShot's
## too.
static func add_corners(into: PackedVector3Array, at: Transform3D, box: AABB) -> void:
	for n: int in 8:
		into.append(at * (box.position + box.size * Vector3(
			float(n & 1), float((n >> 1) & 1), float((n >> 2) & 1))))
