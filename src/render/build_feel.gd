## How putting a part down feels: as near as a screen gets to snapping a real
## brick on (docs/NEXTGEN.md, "Direct, physical, forgiving").
##
## - The ghost eases onto the place it snaps to, in BwTokens' "snap" (75 ms),
##   rather than jumping a stud at a time: the hand nears a place and the part
##   is drawn onto it, as a magnet would. Quicker than any control, so it
##   never trails the pointer: a finger's ghost, aimed over the finger
##   (SimpleLayer.lift_points), stays over it.
## - The studs it goes on light up, or the pin or hole it goes onto, before
##   it is let go ([method light]).
## - Where it cannot go, what is in its way is outlined red ([method
##   outline]), so why is plain without a word.
## - Put down, it settles: a press of a few pixels onto its studs and back,
##   in BwTokens' "settle" (110 ms), and a quiet click when Settings, Sound
##   when a part goes on asks for one ([method settle]). Undo takes the part
##   off at once, unmoved ([method stop]).
##
## The picture only. Where a part lands, what the model holds and what is
## written are the Builder's, never touched here: the ghost's own pose
## (Builder.ghost_transform) is where a click puts the part whatever the
## eased one shows, and the settle moves a part's picture alone
## (BrickWorld.set_drawn), as Simulate does. Nothing moves under reduced
## motion (BwTheme.duration), so a headless check sees what it always saw.
class_name BuildFeel
extends Node3D

## How far a part put down presses onto its studs, in pixels on the screen,
## whatever the zoom; and the least and most that is in LDU.
const PRESS_PX := 2.5
const PRESS_LEAST := 0.3
const PRESS_MOST := 4.0
## The share of the settle spent going down; the rest comes back up.
const DOWN_SHARE := 0.35
## The furthest the drawn ghost trails where it goes, in pixels on the
## screen: the magnet pulls it in over the last of a jump.
const LAG_PX := 24.0
## How wide the line round what is in the way is, in pixels.
const OUTLINE_PX := 3.5
## A lit stud's ring, LDU: on the stud's top (STUD_TOP over its foot, where
## JointMarks' quiet ring would be, which leaves it to this), a little larger
## and stronger than that ring, a thin line RING_PX wide at any zoom in the
## theme's focus blue (deep_on), no fill and no dark edge, so the stud and
## the ghost over it show (studmarks, 12-07: a yellow band in a dark edge
## round each stud's foot, which the stud itself broke into dashes). A
## hole's or a pin's the same, at its mouth.
const RING_R := 3.6
const RING_PX := 2.25
const RING_ALPHA := 0.95
## The quad the ring is drawn in, LDU each side of its middle: room for the
## line at the furthest zoom out.
const RING_HALF := 8.0
## How far a stud's top stands over its foot, LDU (JointMarks.STUD_TALL).
const STUD_TOP := 4.0

const RING_SHADER := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 colour : source_color = vec4(0.49, 0.72, 1.0, 0.95);
uniform float radius = 3.6;
uniform float half_size = 8.0;
uniform float line_px = 2.25;
void vertex() {
	// Drawn a little toward the eye, so the face it lies on never covers it.
	vec4 at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	at.xyz += normalize(-at.xyz) * 1.2;
	POSITION = PROJECTION_MATRIX * at;
}
void fragment() {
	// A thin ring [line_px] wide whatever the zoom; gone where it would be
	// a blot of a few pixels.
	float r = length(UV - vec2(0.5)) * 2.0 * half_size;
	float px = max(fwidth(r), 0.0001);
	float line = clamp(0.5 - (abs(r - radius) / px - line_px * 0.5), 0.0, 1.0);
	float shown = colour.a * line * smoothstep(1.5, 3.5, radius / px);
	if (shown <= 0.004) {
		discard;
	}
	ALBEDO = colour.rgb;
	ALPHA = shown;
}
"""

## Round the part in the way: its shape drawn again a few pixels bigger,
## its back faces only, so only the rim past its own faces shows.
const OUTLINE_SHADER := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_front, shadows_disabled;
uniform vec4 colour : source_color = vec4(0.94, 0.48, 0.45, 1.0);
uniform float width_px = 3.0;
uniform vec3 middle = vec3(0.0);
void vertex() {
	// Out from the part's middle on the screen itself, width_px pixels: a
	// push along the eye's line shows nothing, and one in the model's units
	// shrinks with the zoom.
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec4 mid = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(middle, 1.0));
	vec2 way = (clip.xy / clip.w - mid.xy / mid.w) * VIEWPORT_SIZE;
	if (length(way) > 0.0001) {
		clip.xy += normalize(way) / VIEWPORT_SIZE * 2.0 * width_px * clip.w;
	}
	POSITION = clip;
}
void fragment() {
	ALBEDO = colour.rgb;
	ALPHA = colour.a;
}
"""

## The ghost the Builder aims (Builder._ghost), eased here.
var ghost: MeshInstance3D
## The model, whose parts' pictures a settle moves.
var world: BrickWorld

var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY
var _ease_from_us: int = 0
var _ease_us: int = 0
var _easing: bool = false

var _rings: MultiMeshInstance3D
var _ring_material: ShaderMaterial
## What the rings were last lit for, so an aim to the same place lights none
## again.
var _lit_key: Array = []

var _outline: MeshInstance3D
var _outline_material: ShaderMaterial
var _outlined: int = 0

## The part settling, where it stands, when it began, how far it presses
## and what was handed the world to draw it (to know it is still ours).
var _settling: int = 0
var _settle_at := Transform3D.IDENTITY
var _settle_from_us: int = 0
var _settle_us: int = 0
var _press: float = 0.0
var _drew: Dictionary = {}

## How many settles began, for the probes.
var settles: int = 0


func _ready() -> void:
	_ring_material = ShaderMaterial.new()
	_ring_material.shader = _shader(RING_SHADER)
	_ring_material.set_shader_parameter("radius", RING_R)
	_ring_material.set_shader_parameter("half_size", RING_HALF)
	_ring_material.set_shader_parameter("line_px", RING_PX)
	# Over the ghost, which draws without depth: the ghost never hides the
	# studs it goes on, what stands in front of them still does.
	_ring_material.render_priority = 1
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * RING_HALF * 2.0
	var rings := MultiMesh.new()
	rings.transform_format = MultiMesh.TRANSFORM_3D
	rings.mesh = quad
	_rings = MultiMeshInstance3D.new()
	_rings.name = "LitStuds"
	_rings.multimesh = rings
	_rings.material_override = _ring_material
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rings.visible = false
	add_child(_rings)

	_outline_material = ShaderMaterial.new()
	_outline_material.shader = _shader(OUTLINE_SHADER)
	_outline_material.set_shader_parameter("width_px", OUTLINE_PX)
	_outline_material.render_priority = 1
	_outline = MeshInstance3D.new()
	_outline.name = "InTheWay"
	_outline.material_override = _outline_material
	_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outline.visible = false
	add_child(_outline)
	_recolour()
	set_process(false)


## One shader per kind for the app: every BuildFeel shares it.
static var _shaders: Dictionary = {}


static func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var made := Shader.new()
		made.code = code
		_shaders[code] = made
	return _shaders[code]


## The lit studs in the theme's focus blue, for the ghost over them
## ([method _shade]), and the line in the way in the red the refused ghost
## is striped with (ghost.gdshader), so the two read as one: the theme's own
## "bad" is a soft red made for words on a panel, and on a blue or a red
## brick in the model it hardly showed.
func _recolour() -> void:
	_shade()
	_outline_material.set_shader_parameter("colour", REFUSED)


## ghost.gdshader's refused red.
const REFUSED := Color(0.95, 0.16, 0.14)

## The ring's colour as last set, so an unchanged one is not written again
## (a value written again draws a frame, IdleDraw).
var _ring_colour := Color(0, 0, 0, 0)


## The lit rings deep blue over a light ghost, pale over a dark one: what
## lies behind them is the ghost, in the colour in hand.
func _shade() -> void:
	var tint: Color = Color(0.5, 0.5, 0.5)
	var made: ShaderMaterial = ghost.material_override as ShaderMaterial if ghost != null else null
	var got: Variant = made.get_shader_parameter("tint") if made != null else null
	if got is Color:
		tint = got
	var colour := Color(ink(deep_on(tint)), RING_ALPHA)
	if colour != _ring_colour:
		_ring_colour = colour
		_ring_material.set_shader_parameter("colour", colour)


## The theme's focus blue for a mark over the model: its light theme's deep
## shade when [param deep], its dark theme's pale one else. The model's
## parts are the same colours in either theme, so the shade is chosen by
## the part under the mark ([method deep_on]), not by the theme.
static func ink(deep: bool) -> Color:
	return BwTokens.colour("focus", not deep)


## Whether a mark over plastic of [param plastic] (as shown, sRGB) is deep
## blue rather than pale: whichever has the more contrast with it (WCAG's
## ratio of luminances), so a mark reads on a white part and a black one,
## a yellow one and a blue one, with no dark edge round it.
static func deep_on(plastic: Color) -> bool:
	var under: float = plastic.srgb_to_linear().get_luminance() + 0.05
	var pale: float = ink(false).srgb_to_linear().get_luminance() + 0.05
	var deep: float = ink(true).srgb_to_linear().get_luminance() + 0.05
	return under / deep > pale / under


# -- the ghost ------------------------------------------------------------------


## Draw the ghost at [param to], eased there from where it is drawn now; at
## once when [param fresh] (it was not showing, or shows another part), or
## when nothing moves (reduced motion, a headless run).
func ease_ghost(to: Transform3D, fresh: bool) -> void:
	if ghost == null:
		return
	var seconds: float = BwTheme.duration("snap")
	# A mirror's turn cannot be eased into a plain one: it is put there.
	var flips: bool = signf(ghost.transform.basis.determinant()) != signf(to.basis.determinant())
	if fresh or seconds <= 0.0 or flips:
		_easing = false
		ghost.transform = to
		return
	if _easing and to.is_equal_approx(_to):
		return
	if not _easing and ghost.transform.is_equal_approx(to):
		return
	_from = ghost.transform
	# Never more than LAG_PX behind on the screen: a long jump goes most of
	# the way at once and eases in over the last of it, so a hand moving
	# fast keeps its ghost with it, and a finger's stays over the finger
	# (a 1,500-point-a-second sweep drew it 29 points under the finger with
	# the whole jump eased).
	var behind: Vector3 = _from.origin - to.origin
	var most: float = LAG_PX * _per_pixel(to.origin)
	if behind.length() > most:
		_from.origin = to.origin + behind.normalized() * most
	_to = to
	_ease_from_us = Time.get_ticks_usec()
	_ease_us = int(seconds * 1000000.0)
	_easing = true
	set_process(true)


## Where the ghost is aimed while it eases: the Builder's own pose.
func easing() -> bool:
	return _easing


# -- the studs it goes on --------------------------------------------------------


## Light [param points], [place, the way out of the face it is on] each: the
## studs or the joint the ghost goes on. [param key] says what they are of,
## so the same aim lights nothing again. Empty puts them out.
func light(points: Array, key: Array = []) -> void:
	if not points.is_empty():
		_shade()
	if not key.is_empty() and key == _lit_key and _rings.visible == not points.is_empty():
		return
	_lit_key = key
	if points.is_empty():
		_rings.visible = false
		return
	var rings: MultiMesh = _rings.multimesh
	rings.instance_count = points.size()
	for n: int in points.size():
		var at: Vector3 = points[n][0]
		var way: Vector3 = (points[n][1] as Vector3).normalized()
		rings.set_instance_transform(n, Transform3D(_facing(way), at + way * 0.25))
	_rings.visible = true
	set_process(true)


## A quad's turn that lays it flat on a face whose way out is [param way].
static func _facing(way: Vector3) -> Basis:
	var side: Vector3 = Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.FORWARD
	var x: Vector3 = side.cross(way).normalized()
	var y: Vector3 = way.cross(x).normalized()
	# A QuadMesh faces +Z: its z is the face's way out.
	return Basis(x, y, way)


func lit_count() -> int:
	return _rings.multimesh.instance_count if _rings.visible else 0


# -- what is in the way -----------------------------------------------------------


## Outline [param brick] red, as [param mesh] at [param at]: the part in the
## ghost's way. 0 puts the line away.
func outline(brick: int, mesh: Mesh = null, at: Transform3D = Transform3D.IDENTITY) -> void:
	if brick == 0 or mesh == null:
		_outlined = 0
		_outline.visible = false
		return
	if brick == _outlined and _outline.visible and _outline.transform == at:
		return
	_outlined = brick
	_outline.mesh = mesh
	_outline.transform = at
	_outline_material.set_shader_parameter("middle", mesh.get_aabb().get_center())
	_outline.visible = true
	set_process(true)


## The lit studs and the line drawn once, a thousandth of their size at
## [param at], too small to cover a pixel, so their shaders' programs are
## made before the first part is in hand (Builder.warm_ghost): a browser
## makes a program as it first draws it, a stall in the frame. Put away again
## at the next aim's, or by the ghost hidden with them.
func warm(mesh: Mesh, at: Vector3) -> void:
	if _rings.visible or _outline.visible or mesh == null:
		return
	var tiny := Transform3D(Basis().scaled(Vector3.ONE * 0.001), at)
	_rings.multimesh.instance_count = 1
	_rings.multimesh.set_instance_transform(0, tiny)
	_rings.visible = true
	_outline.mesh = mesh
	_outline.transform = tiny
	_outline.visible = true
	_lit_key = []
	_outlined = 0
	await RenderingServer.frame_post_draw
	if _outlined == 0 and _lit_key.is_empty():
		_rings.visible = false
		_outline.visible = false


## The lights and the line put away, the ghost gone: whatever hid it (an
## aim at nothing, a carry, Escape) hides them with it.
func put_away() -> void:
	_lit_key = []
	_rings.visible = false
	_outline.visible = false
	_outlined = 0


func outlined() -> int:
	return _outlined if _outline.visible else 0


# -- the settle -------------------------------------------------------------------


## [param brick], just put down, drawn pressing onto its studs and back, on
## the seat FeelAudio snaps on (Main._settle_on_seat). Nothing moves when
## another moves the model's picture already (Simulate, a handle's drag,
## Simple's own seat), or under reduced motion.
func settle(brick: int) -> void:
	stop()
	var seconds: float = BwTheme.duration("settle")
	var placed: BrickWorld.Brick = world.get_brick(brick) if world != null else null
	if placed == null or seconds <= 0.0 or ShellPrefs.reduce_motion() \
			or not world.drawn_ids().is_empty():
		return
	_settling = brick
	_settle_at = placed.transform
	_settle_from_us = Time.get_ticks_usec()
	_settle_us = int(seconds * 1000000.0)
	_press = _press_ldu(placed.transform.origin)
	settles += 1
	set_process(true)
	_settle_frame()


## The part's picture back where it stands, at once: an undo, another put
## down, a model opened. Only what this drew is put back.
func stop() -> void:
	if _settling == 0:
		return
	_settling = 0
	if world != null and world.drawn_ids() == _drew:
		world.set_drawn({})
	_drew = {}


func settling() -> int:
	return _settling


## [constant PRESS_PX] in LDU where [param at] is seen: the view's own lens.
func _press_ldu(at: Vector3) -> float:
	return clampf(PRESS_PX * _per_pixel(at), PRESS_LEAST, PRESS_MOST)


## How many LDU a pixel of the window is where [param at] is seen, through
## the view's own lens; 1 with no view (a check's).
func _per_pixel(at: Vector3) -> float:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var tall: float = get_viewport().get_visible_rect().size.y if is_inside_tree() else 0.0
	if camera == null or tall <= 0.0:
		return 1.0
	var across: float
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		across = camera.size
	else:
		var far: float = maxf(camera.global_position.distance_to(at), 1.0)
		across = 2.0 * far * tan(deg_to_rad(camera.fov) * 0.5)
	return across / tall


func _settle_frame() -> void:
	if _settling == 0:
		return
	# Something else moved the picture meanwhile, or the part went (an
	# undo): it is theirs now, or nothing's.
	if world.get_brick(_settling) == null or (not _drew.is_empty() and world.drawn_ids() != _drew):
		_settling = 0
		_drew = {}
		return
	var t: float = float(Time.get_ticks_usec() - _settle_from_us) / float(_settle_us)
	if t >= 1.0:
		stop()
		return
	var down: float
	if t < DOWN_SHARE:
		down = BwTheme.site_ease(t / DOWN_SHARE)
	else:
		down = 1.0 - BwTheme.site_ease((t - DOWN_SHARE) / (1.0 - DOWN_SHARE))
	var at: Transform3D = _settle_at
	at.origin -= _settle_at.basis.y.normalized() * _press * down
	_drew = {_settling: at}
	world.set_drawn(_drew)


func _process(_delta: float) -> void:
	if _easing:
		var t: float = float(Time.get_ticks_usec() - _ease_from_us) / float(maxi(_ease_us, 1))
		if ghost == null or not ghost.visible or t >= 1.0:
			_easing = false
			if ghost != null:
				ghost.transform = _to
		else:
			ghost.transform = _from.interpolate_with(_to, BwTheme.site_ease(t))
	var marks: bool = _rings.visible or _outline.visible
	if marks and (ghost == null or not ghost.is_visible_in_tree()):
		put_away()
		marks = false
	_settle_frame()
	if not _easing and _settling == 0 and not marks:
		set_process(false)
