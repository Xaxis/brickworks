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


## Every rounded box drawn smooth, the theme's and every control's own
## (lookrules, 12-07; the owner: "all the curved borders around everything
## aren't antialiased"). A StyleBoxFlat draws a corner as corner_detail
## straight sides (the theme had 6), which show as facets on a big round at
## 2x and 3x; it softens its edge over anti_aliasing_size divided by the
## window's oversampling, a pixel; and a line it softens no wider than its
## softening, or a fill whose edge a see-through line was to hide, draws as
## dots and steps. Smoothed: as many sides as keep each within a tenth of a
## pixel of the round (at least 8), softened over exactly one pixel, every
## line at least a pixel wide (a thinner one widened and its colour thinned
## as much, so it weighs the same, the room inside it kept), and a fill under
## a see-through line blended into it so its own edge is smooth.
## SimpleLayer's faces were the first drawn so (11-29); since 12-07 it is the
## theme's own: [method follow] smooths every theme and every control's own
## box at the window's density, again whenever it changes.
## [param thin] is the least density the box is drawn at, where a line is
## thinnest (a box the frame and a surface drawn larger share), [param dense]
## by default.
static func smooth(face: StyleBoxFlat, dense: float, thin: float = -1.0) -> StyleBoxFlat:
	if thin <= 0.0:
		thin = dense
	var radius: int = maxi(maxi(face.corner_radius_top_left, face.corner_radius_top_right),
		maxi(face.corner_radius_bottom_left, face.corner_radius_bottom_right))
	if radius == 0:
		return face
	# Each time from the box as it was made, so a new density is never laid
	# on the last one's widened line; a box changed since it was smoothed (a
	# copy given a colour of its own) is taken as made anew.
	var now: Array = _edges(face)
	var base: Array = face.get_meta(&"bw_smooth_base", [])
	if base.is_empty() or now != face.get_meta(&"bw_smooth_out", []):
		base = now
		face.set_meta(&"bw_smooth_base", base)
	elif face.get_meta(&"bw_smooth_at", Vector2.ZERO).is_equal_approx(Vector2(dense, thin)) \
			and face.get_meta(&"bw_smooth_fill", Color.TRANSPARENT) == face.bg_color:
		return face
	face.set_meta(&"bw_smooth_at", Vector2(dense, thin))
	# The fill its line was laid on (a state's tint given after).
	face.set_meta(&"bw_smooth_fill", face.bg_color)
	# Each property set says the box changed, and each saying redraws (and
	# smooths again) every control that draws it: one saying, at the end.
	var held: bool = face.is_blocking_signals()
	face.set_block_signals(true)
	_smooth_from(face, base, radius, dense, thin)
	face.set_meta(&"bw_smooth_out", _edges(face))
	face.set_block_signals(held)
	if not held:
		face.emit_changed()
	return face


## [param face] as it was before it was smoothed, and no longer followed:
## for a copy that is to be sized again before it is smoothed (SimpleLook).
static func plain(face: StyleBoxFlat) -> void:
	var base: Array = face.get_meta(&"bw_smooth_base", [])
	if not base.is_empty() and _edges(face) == face.get_meta(&"bw_smooth_out", []):
		_put_edges(face, base)
	for key: StringName in [&"bw_smooth_base", &"bw_smooth_out", &"bw_smooth_at", &"bw_smooth_fill"]:
		if face.has_meta(key):
			face.remove_meta(key)


## What [method smooth] changes of a box: its lines' widths, colour and blend,
## the room inside it.
static func _edges(face: StyleBoxFlat) -> Array:
	return [face.border_width_left, face.border_width_top, face.border_width_right, face.border_width_bottom,
		face.border_color, face.border_blend, face.content_margin_left, face.content_margin_top,
		face.content_margin_right, face.content_margin_bottom, face.corner_detail, face.anti_aliasing_size]


static func _put_edges(face: StyleBoxFlat, edges: Array) -> void:
	var sides: Array[int] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
	for n: int in 4:
		face.set_border_width(sides[n], int(edges[n]))
		face.set_content_margin(sides[n], float(edges[6 + n]))
	face.border_color = edges[4]
	face.border_blend = bool(edges[5])
	face.corner_detail = int(edges[10])
	face.anti_aliasing_size = float(edges[11])


static func _smooth_from(face: StyleBoxFlat, base: Array, radius: int, dense: float, thin: float) -> void:
	_put_edges(face, base)
	var sides: Array[int] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
	face.corner_detail = corner_sides(float(radius), dense)
	face.anti_aliasing = true
	face.anti_aliasing_size = soft_pixels(dense)
	var widths: int = 0
	var least: int = least_line(thin)
	var thinnest: int = least
	for side: int in sides:
		var width: int = face.get_border_width(side)
		widths += width
		if width > 0:
			thinnest = mini(thinnest, width)
	if widths == 0 or face.border_color.a <= 0.0:
		return
	if thinnest < least:
		for side: int in sides:
			face.set_content_margin(side, face.get_margin(side))
			if face.get_border_width(side) > 0:
				face.set_border_width(side, maxi(face.get_border_width(side), least))
		face.border_color.a *= float(thinnest) / float(least)
	# A fill ends hard where its line begins, the line's own softening hiding
	# the steps; a see-through line hid nothing, and a colour's circle in its
	# hairline showed every step (corners_probe). Over a solid fill the line
	# is laid on the fill once here, as it is drawn, so it is solid and its
	# softening is the fill's edge; over a see-through fill it is blended in.
	var filled: bool = face.draw_center and face.bg_color.a > 0.0
	if filled and face.bg_color.a >= 1.0 and face.border_color.a < 1.0:
		face.border_color = face.bg_color.blend(face.border_color)
	elif filled and (face.border_color.a < 1.0 or face.bg_color.a < 1.0):
		face.border_blend = true


## How many straight sides a corner of [param radius] units is drawn with at
## [param dense] pixels to a unit: each within a tenth of a pixel of the
## round, 8 at the least and 20 at the most.
static func corner_sides(radius: float, dense: float) -> int:
	return clampi(ceili(1.76 * sqrt(maxf(radius, 0.0) * dense)), 8, 20)


## How many pixels a round's edge is softened over: one. The engine divides
## it by the window's oversampling, so it is a pixel at every scale.
static func soft_pixels(_dense: float, _point: float = 1.0) -> float:
	return 1.0


## The fewest units a line is drawn with to be a pixel wide, as wide as its
## softening: a thinner one is drawn as dots.
static func least_line(dense: float, _point: float = 1.0) -> int:
	return maxi(1, ceili(soft_pixels(dense) / maxf(dense, 0.01) - 0.001))


## Every rounded box of [param theme] smoothed at [param dense] ([param thin]
## as [method smooth]'s).
static func smooth_theme(theme: Theme, dense: float, thin: float = -1.0) -> void:
	if theme == null:
		return
	# One saying that the theme changed, not one a box: each re-laid every
	# control under it.
	var held: bool = theme.is_blocking_signals()
	theme.set_block_signals(true)
	for type: StringName in theme.get_type_list():
		var worded: bool = _a_button(theme, type)
		for name: StringName in theme.get_stylebox_list(type):
			var flat := theme.get_stylebox(name, type) as StyleBoxFlat
			if flat != null:
				smooth(flat, dense, thin)
				if worded and WORDED_BOXES.has(str(name)):
					centre_words(flat, dense)
	theme.set_block_signals(held)
	if not held:
		theme.emit_changed()


## A button's faces that hold its words (not its focus ring, drawn over).
const WORDED_BOXES: Array[String] = ["normal", "hover", "pressed", "disabled", "hover_pressed", "normal_mirrored",
	"hover_mirrored", "pressed_mirrored", "disabled_mirrored", "hover_pressed_mirrored"]


## Whether [param type] of [param theme] is a Button's, or a variation of one.
static func _a_button(theme: Theme, type: StringName) -> bool:
	var at: StringName = type
	for _i: int in 8:
		if at in [&"Button", &"MenuButton", &"OptionButton", &"CheckBox", &"CheckButton", &"LinkButton"]:
			return true
		at = theme.get_type_variation_base(at)
		if at == &"":
			return false
	return false


## A button's words a pixel lower where a unit is two pixels or more
## (lookrules2, 12-07; the owner: "minute spacing between tops and bottoms of
## buttons"). The engine lays a line's box in the middle of the face, but
## draws its glyphs a pixel high once the window is drawn at 2x or 3x:
## padding_probe read every role's capital 1 px nearer its top than its foot
## there (142 of 154 at 2x), and within a pixel at 1x. The face's room above
## is made a pixel more and its room below a pixel less, from the box as it
## was made, at [param dense] pixels a unit; its height is the same.
static func centre_words(face: StyleBoxFlat, dense: float) -> void:
	var now := Vector2(face.content_margin_top, face.content_margin_bottom)
	var base: Vector2 = face.get_meta(&"bw_words_base", now)
	if not now.is_equal_approx(face.get_meta(&"bw_words_out", now)):
		base = now
	face.set_meta(&"bw_words_base", base)
	if base.x < 0.0 or base.y < 0.0:
		return
	var nudge: float = 1.0 / dense if dense >= 1.5 else 0.0
	# A face with no room below (a tool's, a stepper's end) takes it all
	# above: its height is its control's least, never its words' line.
	var out := Vector2(base.x + nudge, maxf(base.y - nudge, 0.0))
	face.set_meta(&"bw_words_out", out)
	if now.is_equal_approx(out):
		return
	face.content_margin_top = out.x
	face.content_margin_bottom = out.y


## The boxes a control of each kind draws, by item: what [method follow]
## smooths of a control's own.
const OWN_BOXES: Dictionary = {
	"Button": ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed", "normal_mirrored",
		"hover_mirrored", "pressed_mirrored", "disabled_mirrored", "hover_pressed_mirrored"],
	"LineEdit": ["normal", "focus", "read_only"],
	"TextEdit": ["normal", "focus", "read_only"],
	"PanelContainer": ["panel"],
	"Panel": ["panel"],
	"Label": ["normal"],
	"ProgressBar": ["background", "fill"],
	"TabContainer": ["panel", "tab_selected", "tab_unselected", "tab_hovered", "tab_focus"],
	"TabBar": ["tab_selected", "tab_unselected", "tab_hovered", "tab_focus"],
	"ItemList": ["panel", "selected", "selected_focus", "hovered", "cursor", "focus"],
	"Tree": ["panel", "selected", "selected_focus", "hovered", "cursor", "focus"],
	"ScrollBar": ["scroll", "grabber", "grabber_highlight", "grabber_pressed"],
	"RichTextLabel": ["normal", "focus"],
}


## Every rounded box of the app drawn smooth at [param window]'s density from
## now on: the four themes (and the default theme they were merged into), and
## every control's own box, as it is given one and again whenever the
## window's scale changes. Returns the node that keeps it so (a child of the
## window; freed, it stops).
static func follow(window: Window) -> Node:
	var smoother := Smoother.new()
	smoother.name = "BwSmoother"
	window.add_child(smoother)
	return smoother


## A control's own boxes smoothed at [param dense] ([param thin] as
## [method smooth]'s).
static func smooth_own(control: Control, dense: float, thin: float = -1.0) -> void:
	var items: Array = []
	for kind: String in OWN_BOXES:
		if control.is_class(kind):
			items = OWN_BOXES[kind]
			break
	for item: String in items:
		if control.has_theme_stylebox_override(item):
			var flat := control.get_theme_stylebox(item) as StyleBoxFlat
			if flat != null:
				lined(flat, item == "focus" or item == "tab_focus")
				smooth(flat, dense, thin)
				if control is Button and WORDED_BOXES.has(item):
					centre_words(flat, dense)


## A button or a field short of a step of the size scale (BwTokens.HEIGHTS)
## made that step, the next one up: its words are centred in it, as much room
## above as below. A control given words a size smaller than the theme's (12
## for 13: 243 such in src/) came out 31 for 32, 30 for 32, 27 for 28; one with
## a face of its own and no room above or below its words 19 or 20 for 24, the
## timeline's (lookrules_probe). Never more than 5 units: a control further
## off is left as it is and lookrules_probe names it. A swatch (no words, no
## picture) keeps its own size.
static func on_scale(control: Control) -> void:
	var button := control as Button
	if button != null and button.text.is_empty() and button.icon == null:
		return
	if button == null and not (control is LineEdit):
		return
	var tall: float = control.get_combined_minimum_size().y
	for step: int in [24, 28, 32, 40, 44, 48]:
		var short: float = float(step) - tall
		if short < -0.01:
			continue
		if short > 0.01 and short <= 5.01:
			control.custom_minimum_size.y = float(step)
		return


## A container's own room put on the 4-unit grid, the nearest step and a
## half-way room the smaller (2 to 0, 6 to 4, 10 to 8), so nothing grows:
## rooms of 2, 3, 6, 9, 10, 14 and 18 a control set for itself stood beside
## the theme's 4, 8 and 16 (lookrules_probe). The room the theme's roles give
## is on the grid already.
static func on_grid(control: Control) -> void:
	var items: Array[StringName] = []
	if control is BoxContainer:
		items = [&"separation"]
	elif control is GridContainer or control is FlowContainer:
		items = [&"h_separation", &"v_separation"]
	for item: StringName in items:
		if control.has_theme_constant_override(item):
			var room: int = control.get_theme_constant(item)
			var on: int = 4 * roundi((float(room) - 0.01) / 4.0)
			if room > 1 and on != room:
				control.add_theme_constant_override(item, on)


## A control's own box given the one line role (lookrules, 12-07; the owner:
## "too stupid to understand what color borders should be"): an outline of
## see-through white or ink (a grey of a control's own, 6% to 35%) drawn as
## the line role, white 10% on a dark face and ink 12% on a light one; a
## focus ring the focus colour. A coloured edge (the accent on the chosen, a
## swatch's rim, the bad colour) and a solid one (a ring that marks the one
## chosen) are kept: they say something. The theme's own boxes are the line
## role already (BwThemeBuilder).
static func lined(face: StyleBoxFlat, focus: bool = false) -> void:
	if face.border_width_left + face.border_width_top + face.border_width_right + face.border_width_bottom == 0:
		return
	# Once: a box this has smoothed holds its line laid on its fill.
	if face.has_meta(&"bw_smooth_out") and _edges(face) == face.get_meta(&"bw_smooth_out"):
		return
	var edge: Color = face.border_color
	if edge.a <= 0.0:
		return
	var grey: bool = maxf(edge.r, maxf(edge.g, edge.b)) - minf(edge.r, minf(edge.g, edge.b)) < 0.08
	var want: Color = edge
	if focus:
		want = BwTokens.colour("focus", dark)
	elif grey and edge.a <= 0.5:
		want = BwTokens.colour("line", (edge.r + edge.g + edge.b) / 3.0 > 0.5)
	if not want.is_equal_approx(edge):
		face.border_color = want


## [method follow]'s keeper: the window's density read at each change of its
## size or scale, every theme and every control smoothed at it.
class Smoother extends Node:
	## The most pixels to a unit anything is drawn at (a surface drawn larger
	## than the frame, BwTheme.surface_scale) and the fewest.
	var dense: float = 0.0
	var thin: float = 0.0
	var _window: Window

	func _ready() -> void:
		# A run with no window draws nothing, and its window's scale (a 64-unit
		# stand-in) would widen every line to dozens of units for nothing.
		if DisplayServer.get_name() == "headless":
			set_process(false)
			return
		_window = get_window()
		_window.size_changed.connect(_check)
		get_tree().node_added.connect(_added)
		_check()

	func _exit_tree() -> void:
		if _window != null and _window.size_changed.is_connected(_check):
			_window.size_changed.disconnect(_check)
		if get_tree().node_added.is_connected(_added):
			get_tree().node_added.disconnect(_added)

	func _process(_delta: float) -> void:
		# A content scale set with the window's size unchanged (Settings,
		# Interface size; a phone's browser that tells its width late).
		var window: float = _window_density()
		if not is_equal_approx(window * maxf(BwTheme.surface_scale, 1.0), dense) \
				or not is_equal_approx(window * minf(BwTheme.surface_scale, 1.0), thin):
			_check()

	func _window_density() -> float:
		return maxf(absf(_window.get_final_transform().get_scale().y), 0.01)

	func _check() -> void:
		var window: float = _window_density()
		var most: float = window * maxf(BwTheme.surface_scale, 1.0)
		var least: float = window * minf(BwTheme.surface_scale, 1.0)
		if is_equal_approx(most, dense) and is_equal_approx(least, thin):
			return
		dense = most
		thin = least
		_themes.clear()
		for is_dark: bool in [true, false]:
			for is_touch: bool in [false, true]:
				if ResourceLoader.exists(BwTheme.path(is_dark, is_touch)):
					_theme_once(BwTheme.theme(is_dark, is_touch))
		_theme_once(ThemeDB.get_default_theme())
		var walk: Array[Node] = [get_tree().root]
		while not walk.is_empty():
			var node: Node = walk.pop_back()
			for n: int in node.get_child_count(true):
				walk.append(node.get_child(n, true))
			if node is Control:
				_follow_control(node as Control)
				_settle(node as Control)

	## Each theme a control holds (the frame's, Simple's at its scale, the
	## parts browser's) smoothed once at this density, by its id.
	var _themes: Dictionary = {}

	func _theme_once(theme: Theme) -> void:
		if theme == null or _themes.get(theme.get_instance_id(), Vector2.ZERO) == Vector2(dense, thin):
			return
		_themes[theme.get_instance_id()] = Vector2(dense, thin)
		BwTheme.smooth_theme(theme, dense, thin)

	func _added(node: Node) -> void:
		if node is Control:
			_follow_control(node as Control)
			# After the code that made it has given it its boxes and theme.
			_settle.call_deferred(node)

	func _settle(control: Control) -> void:
		if is_instance_valid(control):
			BwTheme.smooth_own(control, dense, thin)
			_theme_once(control.theme)
			BwTheme.on_scale(control)
			BwTheme.on_grid(control)

	## A control's boxes smoothed again whenever it is given one (its theme
	## changed): a chosen swatch's ring, a state's own face; a button's
	## height put on the scale again when its words or its font change it.
	func _follow_control(control: Control) -> void:
		if not control.has_meta(&"bw_smooth_follows"):
			control.set_meta(&"bw_smooth_follows", true)
			control.theme_changed.connect(_settle.bind(control))
			if control is Button or control is LineEdit:
				control.minimum_size_changed.connect(BwTheme.on_scale.bind(control))


## The theme's words role nearest ink faded to [param alpha]: the ink
## itself (&"", a plain Label's), its soft (StatusText's) or its faint
## (PanelNote's), each at least 4.5:1 on the theme's surfaces, light and dark.
## The tool column's panels quietened words by a fade of their modulate,
## which over a light ground read grey on white at 4:1 (toolcolumn, 12-07).
static func words_role(alpha: float) -> StringName:
	if alpha >= 0.95:
		return &""
	return &"StatusText" if alpha >= 0.7 else &"PanelNote"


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
