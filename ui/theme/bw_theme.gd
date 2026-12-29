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
## The sign-in screen's layer (SignInGate): over every dialog however many
## are stacked (OVERLAY_LAYER and up, one a dialog), the popovers and the
## radial menu, under the toasts. While it is up nothing else answers, so
## nothing else may draw over it: in the HUD's layer it stood under the
## Share dialog a new account's age question had come up behind (uxaudit7 #1).
const GATE_LAYER: int = OVERLAY_LAYER + 7
## A booklet callout's pale card and its edge: the ground part pictures stand
## on, in dark and light alike, as black parts and white ones both read on it
## (Build it's callout, the steps bar's pictures).
const CALLOUT_GROUND := Color(0.82, 0.88, 0.95)
const CALLOUT_EDGE := Color(0.55, 0.66, 0.80)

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
	return surface_form(theme(dark, touch or surface_touch))


## Copies of the themes for the floating surfaces, by theme and scale.
static var _in_units: Dictionary = {}


## [param from] with its pictures at their own size in units: a floating
## surface (a dialog, a sheet, a toast) is drawn [member surface_scale] times
## larger whole, so a picture drawn by the point already ([method
## icons_by_the_point]) would be that much again, a dialog's × twice the
## desk's. Its boxes and everything else are [param from]'s own.
static func surface_form(from: Theme) -> Theme:
	if is_equal_approx(icon_scale, 1.0) or from == null:
		return from
	var key: String = "%d@%f" % [from.get_instance_id(), icon_scale]
	var made: Theme = _in_units.get(key) as Theme
	if made != null:
		return made
	made = from.duplicate() as Theme
	var copies: Dictionary = {}
	for type: StringName in made.get_icon_type_list():
		for icon_name: StringName in made.get_icon_list(type):
			var picture := made.get_icon(icon_name, type) as DPITexture
			if picture == null or not picture.has_meta(&"bw_base_scale"):
				continue
			var own: DPITexture = copies.get(picture.get_instance_id())
			if own == null:
				own = picture.duplicate() as DPITexture
				own.base_scale = float(picture.get_meta(&"bw_base_scale"))
				copies[picture.get_instance_id()] = own
			made.set_icon(icon_name, type, own)
	var widths: Dictionary = _icon_widths(from)
	for type: StringName in widths:
		made.set_constant(&"icon_max_width", type, int(widths[type]))
	_in_units[key] = made
	return made


## [member surface_scale] as the app has it now.
static func surface_scale_now() -> float:
	if surface_scale_of.is_valid():
		surface_scale = maxf(float(surface_scale_of.call()), 0.01)
	return maxf(surface_scale, 0.01)
## Reduced motion as the system asks (-1), or held off (0) or on (1) in the
## system's place ([method reduce_motion]): a check timing the animations
## holds it off, as a headless run keeps still.
static var reduce_override: int = -1


## The theme for [param is_dark], its touch form for [param is_touch]
## (every target a finger's 44 units: the phone's and a tablet's layouts
## take it), loaded once and kept, its pictures by the point as the app's are
## now ([method icons_by_the_point]).
static func theme(is_dark: bool = dark, is_touch: bool = touch) -> Theme:
	var made: Theme = _loaded(is_dark, is_touch)
	if not is_equal_approx(float(made.get_meta(&"bw_icon_scale", 1.0)), icon_scale):
		_scale_icons([made])
	return made


static func _loaded(is_dark: bool, is_touch: bool) -> Theme:
	var at: String = path(is_dark, is_touch)
	var made: Theme = _held.get(at) as Theme
	if made == null:
		made = load(at) as Theme
		_held[at] = made
	return made


## Each theme loaded, held: one nothing held was freed and loaded again
## fresh, its pictures back at their own size after [method
## icons_by_the_point] (the light theme on a phone, uxfixL).
static var _held: Dictionary = {}


## Where that theme is: brickworks_light, _dark, _light_touch, _dark_touch.
static func path(is_dark: bool, is_touch: bool = false) -> String:
	var base: String = DARK_PATH if is_dark else LIGHT_PATH
	return base.replace(".tres", "_touch.tres") if is_touch else base


## How many times their own size the themes' pictures are drawn ([method
## icons_by_the_point]).
static var icon_scale: float = 1.0


## Every picture of the themes (a field's clear ×, a sheet's close, a
## choice's arrow, a box's tick, a switch) drawn [param per_point] times its
## size in units, as a phone's or a tablet's controls are laid out in points
## (Phone.per_point units to the point, PhoneShell): their words and targets
## were the desk's size and their pictures, made in units, half of it, the
## search's clear a dot beside its camera, a sheet's × and a choice's arrow
## specks (the lead, 12-09, uxfixL and uxfixK's phone sheets). The desk's are
## 1. Each picture keeps its own first scale (a slider's knob is 1.5 on
## touch); the themes then say they changed, so every control takes the new
## size. The default theme shares the desk theme's pictures (dress_window).
## The themes in use now, light or dark as the app is, and the default
## theme: the others as [method theme] next hands them out. All four were
## drawn again at each turn of a phone, two of them never shown (turnframe).
static func icons_by_the_point(per_point: float) -> void:
	var factor: float = maxf(per_point, 0.25)
	if is_equal_approx(factor, icon_scale):
		return
	var began: int = Time.get_ticks_usec()
	icon_scale = factor
	var themes: Array[Theme] = []
	for is_touch: bool in [false, true]:
		if ResourceLoader.exists(path(dark, is_touch)):
			themes.append(_loaded(dark, is_touch))
	themes.append(ThemeDB.get_default_theme())
	_scale_icons(themes)
	FrameLaps.add(&"theme.icons", began)


## [param themes]' pictures and their roles' icon widths at [member
## icon_scale], each theme saying it changed once, after.
static func _scale_icons(themes: Array) -> void:
	# One change a theme, said once everything is set: each picture's scale
	# and each role's width set was a theme change of its own, told to every
	# control, several hundred in one frame, and a control that does work on
	# each (SignInForm's faces) did it several hundred times (reds11). A
	# picture is shared by more than one theme, so all of them hold their
	# word until the last is set.
	for each: Theme in themes:
		each.set_block_signals(true)
	var done: Dictionary = {}
	for each: Theme in themes:
		each.set_meta(&"bw_icon_scale", icon_scale)
		for type: StringName in each.get_icon_type_list():
			for icon_name: StringName in each.get_icon_list(type):
				var picture := each.get_icon(icon_name, type) as DPITexture
				if picture == null or done.has(picture.get_instance_id()):
					continue
				done[picture.get_instance_id()] = true
				if not picture.has_meta(&"bw_base_scale"):
					picture.set_meta(&"bw_base_scale", picture.base_scale)
				# Drawn again only at a new size: one shared with a theme drawn
				# at this scale already is left as it is. Saying nothing itself:
				# a theme that merged these pictures into its own (the parts
				# browser's, PartsDockLook) told each of its controls once for
				# every picture, a frame later, 28,875 times in a phone's turn
				# with the browser put away (turnframe's --whence). The theme
				# told below tells every control.
				var want: float = float(picture.get_meta(&"bw_base_scale")) * icon_scale
				if not is_equal_approx(picture.base_scale, want):
					picture.set_block_signals(true)
					picture.base_scale = want
					picture.set_block_signals(false)
		# A button's picture is held to its role's icon_max_width, in units
		# too: the phone's Share, its picture made 18 points, was held to 18
		# units, half its word's height (the lead, 12-09).
		var widths: Dictionary = _icon_widths(each)
		for type: StringName in widths:
			each.set_constant(&"icon_max_width", type, roundi(int(widths[type]) * icon_scale))
	# The default theme's change is told to every control at once, whatever
	# theme it holds (Godot 4.7, measured): told it alone where it is one of
	# them. Each other theme told its own holders again a frame later, each
	# control under a theme of its own once for every holder above it, 31,000
	# times in a phone's turn (turnframe's --whence).
	var told: Theme = ThemeDB.get_default_theme()
	for each: Theme in themes:
		each.set_block_signals(false)
	for each: Theme in themes:
		if not themes.has(told) or each == told:
			each.emit_changed()


## Each role's own icon_max_width in [param of], as the theme was made: kept
## on the theme the first time it is drawn by the point.
static func _icon_widths(of: Theme) -> Dictionary:
	if of.has_meta(&"bw_icon_widths"):
		return of.get_meta(&"bw_icon_widths")
	var widths: Dictionary = {}
	for type: StringName in of.get_constant_type_list():
		if of.has_constant(&"icon_max_width", type):
			widths[type] = of.get_constant(&"icon_max_width", type)
	of.set_meta(&"bw_icon_widths", widths)
	return widths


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


## [param control] and what it holds dressed again at each turn of light
## and dark ([method redress]), wherever it stands. The studio's frame
## redresses the app at a desk, but nothing did under a tablet's or a
## phone's layout, and a surface given one of the themes stayed in the one
## it was made in: the strip over the model and the busy line stayed dark
## in light (themefaces). Once a control; it goes with the control.
static func follows(control: Control) -> void:
	if control.has_node(^"BwThemeFollows"):
		return
	var keeper := Follower.new()
	keeper.name = "BwThemeFollows"
	control.add_child(keeper, false, Node.INTERNAL_MODE_BACK)


## [method follows]'s keeper: in the FOLLOWS group, its parent redressed.
class Follower extends Node:
	func _ready() -> void:
		add_to_group(BwTheme.FOLLOWS)

	func retheme() -> void:
		var parent: Node = get_parent()
		if parent != null:
			BwTheme.redress(parent)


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
	if not _smooth_due(face, dense, thin):
		return face
	var radius: int = _radius(face)
	# Each time from the box as it was made, so a new density is never laid
	# on the last one's widened line; a box changed since it was smoothed (a
	# copy given a colour of its own) is taken as made anew.
	var now: Array = _edges(face)
	var base: Array = face.get_meta(&"bw_smooth_base", [])
	var out: Array = face.get_meta(&"bw_smooth_out", [])
	if base.is_empty() or now != out:
		# A copy given room or corners of its own, its line still the one laid
		# here, keeps the line it was made with: it took the line laid on its
		# fill (an opaque grey) as its colour for good, an edge of no role
		# (lookrules3: the parts browser's search, Simple's tray and tiles).
		if not base.is_empty() and out.size() == now.size() and now.slice(0, 6) == out.slice(0, 6):
			base = base.slice(0, 6) + now.slice(6)
		else:
			base = now
		face.set_meta(&"bw_smooth_base", base)
	face.set_meta(&"bw_smooth_at", smooth_key(dense, thin))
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
		at_once(face, func() -> void: _put_edges(face, base))
	for key: StringName in [&"bw_smooth_base", &"bw_smooth_out", &"bw_smooth_at", &"bw_smooth_fill"]:
		if face.has_meta(key):
			face.remove_meta(key)


## [param change] made to [param face] as one change: the box says it
## changed once, after, never between two values that belong together. Each
## property set says so on its own, and a control drawing the box hears it
## at once: lookrules2's centre_words set a face's top room and then its
## bottom room, the theme's follower answered the first with the bottom not
## yet moved, and nudged that half-made face for ever (the 2x and 3x start
## hang, startfix 12-07). Two rooms, two lines' widths, a fill and its line
## on a box already drawn are set through here.
static func at_once(face: StyleBox, change: Callable) -> void:
	var held: bool = face.is_blocking_signals()
	face.set_block_signals(true)
	change.call()
	face.set_block_signals(held)
	if not held:
		face.emit_changed()


## [param face]'s room on two sides set as one change ([method at_once]),
## and nothing said when both are as given already: a layout that sets them
## every frame redrew, and re-smoothed, everything drawing the box each frame.
static func room(face: StyleBox, side_a: Side, a: float, side_b: Side, b: float) -> void:
	if is_equal_approx(face.get_content_margin(side_a), a) and is_equal_approx(face.get_content_margin(side_b), b):
		return
	at_once(face, func() -> void:
		face.set_content_margin(side_a, a)
		face.set_content_margin(side_b, b))


## [param holder]'s room inside its panel on [param side_a] and [param
## side_b], [param a] and [param b] (a value under nought: its theme role's
## own), set on the holder's own copy of its role's box: the role's box is the
## theme's, shared, and a room set on it would be every theme's (themefaces).
## The copy is made again, with every room set on it so far, when the role's
## box is another (a turn of light and dark), so the rooms two callers set
## keep each other's: PhoneShell's sides of the notices strip, Main's top and
## bottom while it holds the chips.
static func own_room(holder: Control, side_a: Side, a: float, side_b: Side, b: float) -> void:
	var role: StyleBoxFlat = holder.theme.get_stylebox(&"panel", holder.theme_type_variation) as StyleBoxFlat \
		if holder.theme != null else null
	if role == null:
		return
	var kept: Dictionary = holder.get_meta(&"own_room") if holder.has_meta(&"own_room") else {}
	for one: Array in [[side_a, a], [side_b, b]]:
		if float(one[1]) < 0.0:
			kept.erase(int(one[0]))
		else:
			kept[int(one[0])] = float(one[1])
	holder.set_meta(&"own_room", kept)
	var face: StyleBoxFlat = holder.get_meta(&"own_face") as StyleBoxFlat \
		if holder.has_meta(&"own_face") else null
	if face == null or not face.has_meta(&"of") or face.get_meta(&"of") != role:
		face = role.duplicate() as StyleBoxFlat
		face.set_meta(&"of", role)
		holder.set_meta(&"own_face", face)
		holder.add_theme_stylebox_override(&"panel", face)
	room(face, SIDE_LEFT, float(kept.get(SIDE_LEFT, role.content_margin_left)),
		SIDE_RIGHT, float(kept.get(SIDE_RIGHT, role.content_margin_right)))
	room(face, SIDE_TOP, float(kept.get(SIDE_TOP, role.content_margin_top)),
		SIDE_BOTTOM, float(kept.get(SIDE_BOTTOM, role.content_margin_bottom)))


static func _radius(face: StyleBoxFlat) -> int:
	return maxi(maxi(face.corner_radius_top_left, face.corner_radius_top_right),
		maxi(face.corner_radius_bottom_left, face.corner_radius_bottom_right))


## Whether [method smooth] would change [param face] at [param dense]: false
## once it is smoothed there and unchanged since.
static func _smooth_due(face: StyleBoxFlat, dense: float, thin: float) -> bool:
	# A square box only has its see-through line laid on its solid fill: the
	# engine draws a fill inside its line, so the line showed what is behind
	# the box. Behind the frame's bars and side panels is the model's view,
	# and their hairline came out a mid grey between two white bars in light
	# and a pale grey between two dark ones (lookrules3).
	if _radius(face) == 0 and not face.has_meta(&"bw_smooth_base") and not _line_over_fill(face):
		return false
	if face.get_meta(&"bw_smooth_base", []).is_empty() or _edges(face) != face.get_meta(&"bw_smooth_out", []):
		return true
	return not same_key(face.get_meta(&"bw_smooth_at", Vector2.ZERO), smooth_key(dense, thin)) \
		or face.get_meta(&"bw_smooth_fill", Color.TRANSPARENT) != face.bg_color


## What [method smooth] reads of a density: [param dense] (how many sides a
## corner has) and the fewest units a line is drawn with at [param thin]
## (least_line). A phone turned has as many pixels a point whichever way it
## is held, and its lines are a unit either way, while its units a pixel go
## from 1.62 to 2.44: compared as two densities, the turn smoothed every box
## of the app again and settled each of its 18,167 controls, changing
## nothing (1.0 to 1.5 s of the turn's 5.5 s frame, turnframe).
static func smooth_key(dense: float, thin: float) -> Vector2:
	return Vector2(dense, float(least_line(thin)))


## Whether boxes smoothed at key [param a] are as they would be at [param b]
## ([method smooth_key]): the same least line, and pixels a unit within half
## a percent, a tenth of a corner's side. A phone's pixels a point, read from
## its window's units, came out 3.0005 upright and 2.9989 on its side: the
## window's size in units is laid out in whole units.
static func same_key(a: Vector2, b: Vector2) -> bool:
	return is_equal_approx(a.y, b.y) and absf(a.x - b.x) <= 0.005 * maxf(absf(a.x), absf(b.x))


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
	# A square box keeps its crisp edges: nothing round to soften.
	if radius > 0:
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
	elif filled and radius > 0 and (face.border_color.a < 1.0 or face.bg_color.a < 1.0):
		face.border_blend = true


## Whether [param face] draws a see-through line round a solid fill: the line
## it means is that line laid on its fill.
static func _line_over_fill(face: StyleBoxFlat) -> bool:
	var widths: int = face.border_width_left + face.border_width_top + face.border_width_right \
		+ face.border_width_bottom
	return widths > 0 and face.border_color.a > 0.0 and face.border_color.a < 1.0 and face.draw_center \
		and face.bg_color.a >= 1.0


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
	smooth_themes([theme], dense, thin)


## Every rounded box of [param themes] smoothed at [param dense] ([param thin]
## as [method smooth]'s) as one change ([method as_one]): each theme holding
## one, and each control drawing one, told once, after.
## A theme's boxes are shared: the engine's default theme holds the dark
## theme's own (dress_window), as do the parts browser's and Simple's merged
## themes. Smoothed with the dark theme's signals held, each box still said it
## changed to every other theme holding it, and each of those told every
## control under it: one control heard its theme change 2,074 times in the
## start's frame (layoutloop, 12-08), its every theme item read again each
## time, for one change. A button's words are centred by the type itself
## (BwTokens.WORDS_DOWN, lookrules3), never by a smoothing.
static func smooth_themes(themes: Array, dense: float, thin: float = -1.0) -> void:
	if thin <= 0.0:
		thin = dense
	var due: Array = []
	var seen: Dictionary = {}
	for theme: Theme in themes:
		if theme == null:
			continue
		for type: StringName in theme.get_type_list():
			for name: StringName in theme.get_stylebox_list(type):
				var flat := theme.get_stylebox(name, type) as StyleBoxFlat
				if flat == null or seen.has(flat):
					continue
				seen[flat] = true
				if _smooth_due(flat, dense, thin):
					due.append(flat)
	if due.is_empty():
		return
	var began: int = Time.get_ticks_usec()
	as_one(due, func() -> void:
		for flat: StyleBoxFlat in due:
			smooth(flat, dense, thin))
	FrameLaps.add(&"smooth.themes", began)


## [param change] made to the resources [param things] (a theme's boxes, its
## pictures, the theme itself) as one change: none says it changed while it
## is made, and after, each that listens to any of them (a theme holding a
## box, the theme's own followers, a control drawing a box of its own) is
## told once, however many of them it holds. Told one by one, a theme told
## every control under it once for each (smooth_themes).
static func as_one(things: Array, change: Callable) -> void:
	var held: Array[bool] = []
	for thing: Object in things:
		held.append(thing.is_blocking_signals())
		thing.set_block_signals(true)
	change.call()
	for n: int in things.size():
		(things[n] as Object).set_block_signals(held[n])
	# Each listener once, by its call (a theme's follow of its boxes is one
	# call for them all), deferred where it asked to be.
	var told: Dictionary = {}
	for n: int in things.size():
		if held[n]:
			continue
		for link: Dictionary in (things[n] as Object).get_signal_connection_list(&"changed"):
			told[link["callable"]] = int(link["flags"])
	for call: Callable in told:
		if not call.is_valid():
			continue
		if int(told[call]) & Object.CONNECT_DEFERRED:
			call.call_deferred()
		else:
			call.call()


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
	if thin <= 0.0:
		thin = dense
	# Each box that needs it lined and smoothed (a focus ring by its own rule),
	# all of them one change (as_one): a button's eleven faces said one by one
	# told it eleven times, and the line given alone said a box changed with it
	# not yet smoothed.
	var focus_of: Dictionary = {}
	for item: String in _own_items(control):
		if control.has_theme_stylebox_override(item):
			var flat := control.get_theme_stylebox(item) as StyleBoxFlat
			if flat == null or focus_of.has(flat):
				continue
			var focus: bool = item == "focus" or item == "tab_focus"
			if _line_due(flat, focus) or _smooth_due(flat, dense, thin):
				focus_of[flat] = focus
	if focus_of.is_empty():
		return
	as_one(focus_of.keys(), func() -> void:
		for flat: StyleBoxFlat in focus_of:
			lined(flat, bool(focus_of[flat]))
			smooth(flat, dense, thin))


## Whether [method smooth_own] would change any of [param control]'s own
## boxes at [param dense]: false once each is lined and smoothed there.
static func own_due(control: Control, dense: float, thin: float = -1.0) -> bool:
	if thin <= 0.0:
		thin = dense
	for item: String in _own_items(control):
		if control.has_theme_stylebox_override(item):
			var flat := control.get_theme_stylebox(item) as StyleBoxFlat
			if flat != null and (_line_due(flat, item == "focus" or item == "tab_focus")
					or _smooth_due(flat, dense, thin)):
				return true
	return false


static func _own_items(control: Control) -> Array:
	for kind: String in OWN_BOXES:
		if control.is_class(kind):
			return OWN_BOXES[kind]
	return []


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
	# A grid's two rooms one change: each override said alone re-laid it
	# (and woke the theme's follower) with one room moved.
	var bulk: bool = false
	for item: StringName in items:
		if control.has_theme_constant_override(item):
			var gap: int = control.get_theme_constant(item)
			var on: int = 4 * roundi((float(gap) - 0.01) / 4.0)
			if gap > 1 and on != gap:
				if not bulk:
					bulk = true
					control.begin_bulk_theme_override()
				control.add_theme_constant_override(item, on)
	if bulk:
		control.end_bulk_theme_override()


## A control's own box given the one line role (lookrules, 12-07; the owner:
## "too stupid to understand what color borders should be"): an outline of
## see-through white or ink (a grey of a control's own, 6% to 35%) drawn as
## the line role, white 10% on a dark face and ink 12% on a light one; a
## focus ring the focus colour. A coloured edge (the accent on the chosen, a
## swatch's rim, the bad colour) and a solid one (a ring that marks the one
## chosen) are kept: they say something. The theme's own boxes are the line
## role already (BwThemeBuilder).
static func lined(face: StyleBoxFlat, focus: bool = false) -> void:
	var want: Color = _line_wanted(face, focus)
	if not want.is_equal_approx(face.border_color):
		face.border_color = want


static func _line_due(face: StyleBoxFlat, focus: bool) -> bool:
	return not _line_wanted(face, focus).is_equal_approx(face.border_color)


## The line colour [method lined] gives [param face]: its own when it keeps it.
static func _line_wanted(face: StyleBoxFlat, focus: bool) -> Color:
	var edge: Color = face.border_color
	if face.border_width_left + face.border_width_top + face.border_width_right + face.border_width_bottom == 0:
		return edge
	# Once: a box this has smoothed holds its line laid on its fill.
	if face.has_meta(&"bw_smooth_out") and _edges(face) == face.get_meta(&"bw_smooth_out"):
		return edge
	if edge.a <= 0.0:
		return edge
	var grey: bool = maxf(edge.r, maxf(edge.g, edge.b)) - minf(edge.r, minf(edge.g, edge.b)) < 0.08
	if focus:
		return BwTokens.colour("focus", dark)
	if grey and edge.a <= 0.5:
		return BwTokens.colour("line", (edge.r + edge.g + edge.b) / 3.0 > 0.5)
	return edge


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
		# What a settle left still changing, once a frame (_drain).
		if not _later.is_empty():
			_soon.merge(_later)
			_later = {}
			_drain()
		# A content scale set with the window's size unchanged (Settings,
		# Interface size; a phone's browser that tells its width late), or the
		# surfaces' scale told after the window changed (TouchSizing).
		if not Vector2(_window_density(), BwTheme.surface_scale).is_equal_approx(_seen):
			_check()

	func _window_density() -> float:
		return maxf(absf(_window.get_final_transform().get_scale().y), 0.01)

	## What the boxes were smoothed at, as smoothing reads a density
	## (BwTheme.smooth_key), and the window's density and the surfaces' scale
	## as the last look read them (_process watches those for a change).
	var _key: Vector2 = Vector2.ZERO
	var _seen: Vector2 = Vector2.ZERO

	func _check() -> void:
		var window: float = _window_density()
		# The surfaces' scale as it is now, not as last told: a window's size
		# is told before the scale that goes with it (TouchSizing hears it
		# after), and read between the two, a phone's turn smoothed the app at
		# a density it never had, and then again at its own (reds11's
		# profile: three walks of the tree in the turn's frame).
		var surface: float = BwTheme.surface_scale_now()
		_seen = Vector2(window, BwTheme.surface_scale)
		var most: float = window * maxf(surface, 1.0)
		var least: float = window * minf(surface, 1.0)
		var key: Vector2 = BwTheme.smooth_key(most, least)
		# As it was smoothed (BwTheme.same_key): drawn at the density it was
		# smoothed at still, so a box made after a turn is smoothed as those
		# made before it were.
		if BwTheme.same_key(key, _key):
			return
		var began: int = Time.get_ticks_usec()
		dense = most
		thin = least
		_key = key
		_themes.clear()
		# The four themes and the default theme as one change: they share boxes.
		var themes: Array = []
		for is_dark: bool in [true, false]:
			for is_touch: bool in [false, true]:
				if ResourceLoader.exists(BwTheme.path(is_dark, is_touch)):
					themes.append(BwTheme.theme(is_dark, is_touch))
		themes.append(ThemeDB.get_default_theme())
		for theme: Theme in themes:
			_themes[theme.get_instance_id()] = _key
		BwTheme.smooth_themes(themes, dense, thin)
		var walk: Array[Node] = [get_tree().root]
		while not walk.is_empty():
			var node: Node = walk.pop_back()
			for n: int in node.get_child_count(true):
				walk.append(node.get_child(n, true))
			if node is Control:
				_follow_control(node as Control)
				_soon[node.get_instance_id()] = node
		_drain()
		FrameLaps.add(&"smooth.check", began)

	## Each theme a control holds (the frame's, Simple's at its scale, the
	## parts browser's) smoothed once at this density, by its id.
	var _themes: Dictionary = {}

	func _theme_once(theme: Theme) -> void:
		if theme == null or _themes.get(theme.get_instance_id(), Vector2.ZERO) == _key:
			return
		_themes[theme.get_instance_id()] = _key
		BwTheme.smooth_theme(theme, dense, thin)

	func _added(node: Node) -> void:
		if node is Control:
			_follow_control(node as Control)
			# After the code that made it has given it its boxes and theme.
			_settle_soon(node as Control)

	# A control is settled after the change that woke it, never inside it
	# (startfix, 12-07). Its theme_changed is said from inside each property
	# set of a box it draws, so a settle answered at once ran with a change
	# half made: lookrules2's centre_words had set a face's top room and not
	# yet its bottom, the settle took that half-moved face as made and moved
	# its top again, and each settle inside the next did the same until the
	# stack ran out (the web build never started at 2x and 3x; a debug run
	# printed 44,020 stack overflows). So a wake only queues the control:
	# every wake of one control before the queue is drained is one settle,
	# drained after the code that changed it is done (deferred, before the
	# frame is drawn), and a settle never runs inside another. Nothing is
	# dropped: a wake said while the queue drains is settled in the same
	# drain, or, for a control settled in it already, the next frame.

	## Controls to settle at the next drain, by id. A Variant each: one freed
	## before it is settled is passed over, never cast (pinfix, 12-07).
	var _soon: Dictionary = {}
	## Controls to settle at the next frame's drain: woken again in a drain
	## that had settled them already, or left changing by their own settle.
	var _later: Dictionary = {}
	var _drain_asked: bool = false
	var _draining: bool = false
	## The ids settled in the drain under way, and the one settling now.
	var _done: Dictionary = {}
	var _now_id: int = 0
	var _woke_self: bool = false
	## A control left changing by its own settle, by id: how many frames in a row.
	var _restless: Dictionary = {}
	## For a probe: every settle made, and with [member counting] on, how many
	## of each control by id; a settle begun inside another (none, ever);
	## and whether one is under way now (start_scale_probe: "settles in one
	## pass, never inside the change").
	var settles: int = 0
	var counting: bool = false
	var counts: Dictionary = {}
	var nested: int = 0
	var settling: bool = false

	func _settle_soon(control: Control) -> void:
		var id: int = control.get_instance_id()
		if _draining and id == _now_id:
			# Its own settle's change said back (a box it smoothed, a room it
			# put on the grid): looked at once the settle is done.
			_woke_self = true
		elif _draining and _done.has(id):
			_later[id] = control
		else:
			_soon[id] = control
			if not _draining and not _drain_asked:
				_drain_asked = true
				_drain.call_deferred()

	func _drain() -> void:
		_drain_asked = false
		if _draining:
			return  # the drain under way takes what was queued
		_draining = true
		var began: int = Time.get_ticks_usec()
		_done.clear()
		var left_changing: Dictionary = {}
		while not _soon.is_empty():
			var now: Dictionary = _soon
			_soon = {}
			for id: int in now:
				var held: Variant = now[id]
				if not is_instance_valid(held) or _done.has(id):
					continue
				_done[id] = true
				_now_id = id
				_woke_self = false
				_settle(held as Control)
				# Woken by its own settle: settled again next frame only if it
				# left something to do (an app's handler changed a box as it
				# heard the settle's change); a settled control has none.
				if _woke_self and is_instance_valid(held) \
						and BwTheme.own_due(held as Control, dense, thin):
					_later[id] = held
					left_changing[id] = true
		_now_id = 0
		_draining = false
		_done.clear()
		FrameLaps.add(&"smooth.drain", began)
		# A control that is still changing after eight settles in eight frames
		# has a writer that never comes to rest: said once, as the 44,020
		# stack overflows should have been said once, and still followed.
		for id: int in _restless.keys():
			if not left_changing.has(id):
				_restless.erase(id)
		for id: int in left_changing:
			_restless[id] = int(_restless.get(id, 0)) + 1
			if _restless[id] == 8:
				var held: Variant = _later.get(id)
				push_error("BwTheme.Smoother: %s still changes after 8 settles: a writer of its boxes never comes to rest"
					% (str((held as Node).get_path()) if is_instance_valid(held) else str(id)))

	func _settle(control: Control) -> void:
		settles += 1
		if settling:
			nested += 1
		if counting:
			counts[control.get_instance_id()] = int(counts.get(control.get_instance_id(), 0)) + 1
		var was: bool = settling
		settling = true
		BwTheme.smooth_own(control, dense, thin)
		_theme_once(control.theme)
		BwTheme.on_scale(control)
		BwTheme.on_grid(control)
		settling = was

	## A control's boxes smoothed again whenever it is given one (its theme
	## changed): a chosen swatch's ring, a state's own face; a button's
	## height put on the scale again when its words or its font change it.
	func _follow_control(control: Control) -> void:
		if not control.has_meta(&"bw_smooth_follows"):
			control.set_meta(&"bw_smooth_follows", true)
			control.theme_changed.connect(_settle_soon.bind(control))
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


## [param name] of BwTokens.MOTION in seconds, or none at all when motion
## is kept down ([method reduce_motion]): nothing then moves, it is just there.
static func duration(name: String) -> float:
	if reduce_motion():
		return 0.0
	return float(BwTokens.MOTION[name])


## Whether motion is kept down, so what would move is just there. The
## person's own Settings, Reduce motion, wins; then the system's answer: a
## check's [member reduce_override] in its place, else the OS's through the
## engine, else a browser's prefers-reduced-motion. The engine says 1 to
## reduce, 0 not, and -1 where it cannot say (the web, Linux): no
## preference, so motion plays. Read as a bool, -1 was yes, and nothing of
## the design system moved on the web or on Linux (motionfix, 12-26). A run
## with no screen (headless) shows nothing, so nothing moves there: its
## checks read the end of every motion at once, and one timing a motion
## holds it off (override 0).
static func reduce_motion() -> bool:
	return keeps_still(ShellPrefs.reduce_motion(), reduce_override,
		DisplayServer.accessibility_should_reduce_animation(), page_reduces(),
		DisplayServer.get_name() == "headless")


## [method reduce_motion] from its answers: [param chosen] Settings' Reduce
## motion; [param override] a check's (-1 none, 0 off, 1 on); [param engine]
## the OS's through the engine and [param page] the browser's (1 reduce, 0
## not, -1 cannot say); [param unseen] a run with no screen.
static func keeps_still(chosen: bool, override: int, engine: int, page: int, unseen: bool) -> bool:
	if chosen:
		return true
	if override >= 0:
		return override == 1
	return engine == 1 or page == 1 or unseen


## The browser's prefers-reduced-motion: 1 reduce, 0 not, -1 no browser.
## Read once a run, the first time motion is asked of.
static func page_reduces() -> int:
	if _page_reduces < -1:
		_page_reduces = -1
		if OS.has_feature("web"):
			_page_reduces = 1 if bool(JavaScriptBridge.eval(
				"matchMedia('(prefers-reduced-motion: reduce)').matches", true)) else 0
	return _page_reduces


static var _page_reduces: int = -2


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
