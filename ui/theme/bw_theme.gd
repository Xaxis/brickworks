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
## Whether a finger is what the app is used with now (the phone's layouts).
static var touch: bool = false
## The window's units to a point for the surfaces that float over the app
## (BwDialog, BwSheet, BwToast): 1 at a desk. A phone's browser lays the
## app out in more units than it has points (735 across 390), so a dialog
## drawn in units there had 17-point buttons and 7-point words (questions,
## dialogs_flow at 390, 12-06); the app's TouchSizing sets this where it
## sizes its own panels by the point, and each surface is drawn that much
## larger, laid out in points.
static var surface_scale: float = 1.0
## Where the app reads that scale now (TouchSizing: Phone.per_point), asked
## as a surface opens and as the window changes: a browser tells the page's
## width only once it has laid the page out, after the app's first frames,
## so a scale read at the start alone stayed 1 (dialogs_flow at 390).
static var surface_scale_of: Callable = Callable()


## The floating surfaces take the touch theme (a finger's 44 units to every
## target) while the app is laid out for a finger, whatever [member touch]
## says for the rest: set with [member surface_scale_of] by TouchSizing.
static var surface_touch: bool = false


## The theme a dialog, a sheet or a toast is dressed in now.
static func surface_theme() -> Theme:
	return theme(dark, touch or surface_touch)


## [member surface_scale] as the app has it now.
static func surface_scale_now() -> float:
	if surface_scale_of.is_valid():
		surface_scale = maxf(float(surface_scale_of.call()), 0.01)
	return maxf(surface_scale, 0.01)
## Reduced motion as the system asks (-1), or held off (0) or on (1): a
## check timing the animations holds it off, as a headless run asks for it.
static var reduce_override: int = -1


## The theme for [param is_dark], its touch form for [param is_touch]
## (every target a finger's 44 units: the phone's and a tablet's layouts
## take it), loaded once and kept.
static func theme(is_dark: bool = dark, is_touch: bool = touch) -> Theme:
	return load(path(is_dark, is_touch)) as Theme


## Where that theme is: brickworks_light, _dark, _light_touch, _dark_touch.
static func path(is_dark: bool, is_touch: bool = false) -> String:
	var base: String = DARK_PATH if is_dark else LIGHT_PATH
	return base.replace(".tres", "_touch.tres") if is_touch else base


## What follows light and dark: each node in it has a method retheme(),
## called as [method set_dark] changes them (the studio's frame, the parts
## browser, Simple, the radial menu).
const FOLLOWS := &"bw_theme_follows"


## The system's theme as the one every control falls back to (the
## migration's first step, uxaudit 12-07): every control with no theme of
## its own above it (the HUD's panels and bars, the timeline, the tool
## column, the engine's own windows) takes the system's type, controls and
## roles. They took the engine's: its grey buttons edged by hand
## (Look.buttons), its fields, its Open Sans at 16 beside the frame's Inter
## at 13, so one screen showed two products. A surface that brings its own
## theme (the frame, the dialogs, Simple) keeps it.
## Merged into the engine's default theme, not set on the root window: a
## control under a CanvasLayer (the whole HUD) finds no theme owner above
## its layer, and falls back to the default theme alone.
## The dark one, whatever light or dark says: the HUD's surfaces that are
## not yet the system's draw their own dark faces by hand (the timeline,
## the editors over the view), and the light theme's ink on them read
## dark on dark (the uxaudit pictures of the timeline in light). What
## follows light and dark brings its own theme (the frame, the dialogs,
## sheets and popovers, Simple, the parts browser, Brickify).
static func dress_window(_tree: SceneTree = null) -> void:
	ThemeDB.get_default_theme().merge_with(theme(true, false))


## Light or dark for every surface at once (ngint, 12-06): before it, the
## studio's frame was dark whatever [member dark] said while Simple, the
## parts browser and the ring each followed it in their own way, so a light
## Simple sat in a dark frame.
static func set_dark(tree: SceneTree, is_dark: bool) -> void:
	if dark == is_dark:
		return
	dark = is_dark
	# Every menu (the engine's PopupMenu) in the Menu look of the new theme.
	BwMenu.follow_theme()
	if tree != null:
		tree.call_group(FOLLOWS, &"retheme")


## Every control under [param from] dressed in one of the themes (light or
## dark, either form), in the same form of the theme of the moment again;
## nothing else is touched, nor anything under [param keep] (a bar that is
## dark in both).
static func redress(from: Node, keep: Array = []) -> void:
	var to: Dictionary = {}  ## a theme -> the same form in light or dark now
	for is_dark: bool in [true, false]:
		for is_touch: bool in [false, true]:
			if ResourceLoader.exists(path(is_dark, is_touch)):
				to[theme(is_dark, is_touch)] = theme(dark, is_touch)
	_redress(from, to, keep)


static func _redress(node: Node, to: Dictionary, keep: Array) -> void:
	if keep.has(node):
		return
	var control := node as Control
	if control != null and control.theme != null and to.has(control.theme) \
			and control.theme != to[control.theme]:
		control.theme = to[control.theme]
	for child: Node in node.get_children():
		_redress(child, to, keep)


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

	## The time a frame gives it, in microseconds. A glyph costs 3 to 10 ms
	## (a distance field at 48 units; the box's load decides): all of one
	## weight in a frame took 324 ms, and three at a time 10 to 30 ms. So it
	## makes glyphs one by one while its frame's time lasts, never more than
	## one past it.
	const BUDGET_US := 5000

	## Its slowest step, what it was and how long it took: what a check
	## reads to say where a long frame came from.
	static var slowest: Dictionary = {"ms": 0.0, "what": ""}

	var _step: int = 0
	var _weight: int = 0
	var _glyph: int = 0

	func _ready() -> void:
		top_level = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(-8000.0, -8000.0)
		size = Vector2(4000.0, 64.0)

	func _process(_delta: float) -> void:
		var began: int = Time.get_ticks_usec()
		if _step == 0:
			theme = BwTheme.theme()
			_timed(began, "the theme")
		elif _step <= SCENES.size():
			BwDialog.scene(SCENES[_step - 1])
			_timed(began, SCENES[_step - 1].get_file())
		elif _weight < BwTokens.WEIGHT.size():
			queue_redraw()
		else:
			queue_free()
		_step += 1

	func _draw() -> void:
		if _step <= SCENES.size() or _weight >= BwTokens.WEIGHT.size():
			return
		var began: int = Time.get_ticks_usec()
		var made: String = ""
		while _weight < BwTokens.WEIGHT.size() and Time.get_ticks_usec() - began < BUDGET_US:
			var font: Font = theme.get_font(&"font", [&"Label", &"PrimaryButton", &"DialogTitle"][_weight])
			var glyph: String = GLYPHS[_glyph]
			draw_string(font, Vector2(16.0 * _glyph, 32.0), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			made += glyph
			_glyph += 1
			if _glyph >= GLYPHS.length():
				_glyph = 0
				_weight += 1
		_timed(began, "glyphs \"%s\"" % made)

	static func _timed(began: int, what: String) -> void:
		var ms: float = (Time.get_ticks_usec() - began) / 1000.0
		if ms > float(slowest["ms"]):
			slowest = {"ms": ms, "what": what}
