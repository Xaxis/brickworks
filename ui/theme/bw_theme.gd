## The app's two themes and its motion, as the components use them.
##
## The themes are resources made from the tokens (ui/theme/make_themes.gd,
## BwTokens): light and dark, each with a type variation for every role a
## control plays (docs/APP_DESIGN_SYSTEM.md "Roles"). A control takes a role
## by its theme_type_variation, never by overriding a colour or a box of
## its own (tools/check.sh counts those, and the count may only fall).
##
## Until the app is moved onto them (the project's gui/theme/custom), a
## surface that floats over the app (BwDialog, BwSheet, BwPopover, BwToast)
## is given the theme of the moment here as it opens, and everything else
## takes it from what holds it.
class_name BwTheme
extends RefCounted

const LIGHT_PATH := "res://ui/theme/brickworks_light.tres"
const DARK_PATH := "res://ui/theme/brickworks_dark.tres"
## The canvas layer the floating surfaces open on: over the app's panels
## (its highest is 10, the drag ghost's) and under nothing of the app's.
const OVERLAY_LAYER: int = 64

## Which of the two is the app's now: dark, as the app has always been.
static var dark: bool = true
## Reduced motion as the system asks (-1), or held off (0) or on (1): a
## check timing the animations holds it off, as a headless run asks for it.
static var reduce_override: int = -1


## The theme for [param is_dark], loaded once and kept.
static func theme(is_dark: bool = dark) -> Theme:
	return load(DARK_PATH if is_dark else LIGHT_PATH) as Theme


## [param name] of BwTokens.MOTION in seconds, or none at all when the
## system asks for reduced motion: nothing then moves, it is just there.
static func duration(name: String) -> float:
	if reduce_motion():
		return 0.0
	return float(BwTokens.MOTION[name])


static func reduce_motion() -> bool:
	if reduce_override >= 0:
		return reduce_override == 1
	return DisplayServer.accessibility_should_reduce_animation()


## The site's --ease, cubic-bezier(0.2, 0.7, 0.2, 1), at [param t] of the
## way (0 to 1): the curve's x solved for t by Newton's method, its y read.
## A tween's custom interpolator ([method eased]).
static func site_ease(t: float) -> float:
	if t <= 0.0:
		return 0.0
	if t >= 1.0:
		return 1.0
	var p: Vector4 = BwTokens.EASE
	var s: float = t
	for _i: int in 8:
		var x: float = _bezier(s, p.x, p.z) - t
		var slope: float = _bezier_slope(s, p.x, p.z)
		if absf(x) < 0.0001 or absf(slope) < 0.000001:
			break
		s = clampf(s - x / slope, 0.0, 1.0)
	return _bezier(s, p.y, p.w)


## A tween on [param node], its tweeners run together: add them with
## [method eased], which follows [method site_ease].
static func tween(node: Node) -> Tween:
	var made: Tween = node.create_tween()
	made.set_parallel(true)
	return made


## [param property] of [param target] to [param to] over [param seconds] on
## [param on], the site's easing; nothing moves when seconds is 0.
static func eased(on: Tween, target: Object, property: NodePath, to: Variant, seconds: float) -> PropertyTweener:
	return on.tween_property(target, property, to, maxf(seconds, 0.0001)) \
		.set_custom_interpolator(BwTheme.site_ease)


## Made ready before a person first opens anything, a step a frame so no
## frame is long: the theme, the floating surfaces' scenes, and the type's
## everyday glyphs drawn once in each weight off the screen. A glyph of a
## distance-field font is made the first time it is drawn, so a dialog's
## first opening made a dozen of them in the frame it opened in (the first
## ask took 70 ms, a later one 2; ui_gallery_probe). Called once the app is
## up and idle (it is the migration's to wire in: nothing calls it yet).
static func warm(host: Node) -> void:
	var warmer := Warmer.new()
	host.add_child(warmer)


## Whether a window this wide (in units) is a phone's: a dialog is then a
## sheet from its foot, and rows of buttons stack.
static func narrow(width: float) -> bool:
	return width < BwTokens.PHONE_WIDTH


static func _bezier(s: float, a: float, b: float) -> float:
	var r: float = 1.0 - s
	return 3.0 * r * r * s * a + 3.0 * r * s * s * b + s * s * s


static func _bezier_slope(s: float, a: float, b: float) -> float:
	var r: float = 1.0 - s
	return 3.0 * r * r * a + 6.0 * r * s * (b - a) + 3.0 * s * s * (1.0 - b)


## [method warm]'s steps, one a frame, then gone.
class Warmer extends Control:

	const GLYPHS := " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~×·—–’“”…"
	const SCENES: Array[String] = ["res://ui/components/bw_dialog.tscn", "res://ui/components/bw_sheet.tscn",
		"res://ui/components/bw_popover.tscn", "res://ui/components/bw_toast.tscn"]

	## Glyphs made a frame: each costs some 3 to 4.5 ms (a distance field at
	## 48 units; four took 17.6 ms), and all of one weight in one frame took
	## 324 ms. Three keep a step inside a 16 ms frame.
	const PER_FRAME := 3

	## Its slowest step, what it was and how long it took: what a check
	## reads to say where a long frame came from.
	static var slowest: Dictionary = {"ms": 0.0, "what": ""}

	var _step: int = 0
	var _font: Font
	var _chunk: String = ""

	func _ready() -> void:
		top_level = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(-8000.0, -8000.0)
		size = Vector2(4000.0, 64.0)

	func _process(_delta: float) -> void:
		var weights: Array = BwTokens.WEIGHT.keys()
		var chunks: int = ceili(GLYPHS.length() / float(PER_FRAME))
		var began: int = Time.get_ticks_usec()
		if _step == 0:
			theme = BwTheme.theme()
			_timed(began, "the theme")
		elif _step <= SCENES.size():
			BwDialog.scene(SCENES[_step - 1])
			_timed(began, SCENES[_step - 1].get_file())
		elif _step <= SCENES.size() + weights.size() * chunks:
			var at: int = _step - SCENES.size() - 1
			_font = theme.get_font(&"font", {"text": &"Label", "medium": &"PrimaryButton",
				"strong": &"DialogTitle"}[weights[at / chunks]])
			_chunk = GLYPHS.substr((at % chunks) * PER_FRAME, PER_FRAME)
			queue_redraw()
		else:
			queue_free()
		_step += 1

	func _draw() -> void:
		if _font != null and not _chunk.is_empty():
			var began: int = Time.get_ticks_usec()
			draw_string(_font, Vector2(0.0, 32.0), _chunk, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			_timed(began, "glyphs \"%s\"" % _chunk)

	static func _timed(began: int, what: String) -> void:
		var ms: float = (Time.get_ticks_usec() - began) / 1000.0
		if ms > float(slowest["ms"]):
			slowest = {"ms": ms, "what": what}
