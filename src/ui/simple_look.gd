## Simple's look (simpleshell, 12-06): one Theme by role for every control
## Simple draws, the studio's own, so Simple and Full are one product at two
## depths. The owner, 12-06: panels "inconsistent and ugly", built by many
## hands; Simple had its own colours, boxes and sizes set on each control
## (73 of them in simple_layer.gd and simple_more.gd).
##
## The roles are themecore's (res://ui/theme/brickworks_dark.tres and
## _light.tres: Sheet, CardButton, SegmentedInTrack, IconButton, Field,
## DialogTitle, Toast, PrimaryButton...), the parts browser's (PartsDockLook:
## SwatchButton, TileName), the studio frame's own, and the few Simple needs
## that they have not yet, drawn here from the same tokens (BwTokens):
##
##   SimpleTray, SimpleTraySide   the tray along the foot, or down a phone's
##                                side on its side: the design system's sheet
##                                (Sheet) at the tray's own margins
##   SimpleSegment14/13/12        a kind of part in the tray's BwSegmented
##                                (SegmentedInTrack), its words at the largest
##                                size that fits every kind whole
##   SimpleRound, SimpleWorded    a button over the model, a fingertip or a
##                                thumb across, with its picture, or its word
##   SimpleBin                    the bin a carried brick is dropped on
##   SimpleLine, SimpleLineText   the line saying what a finger does now: the
##                                studio's note over the model (Toast)
##   SimpleSheet                  the sheet of more: Sheet standing on the
##                                tray, its shadow cast up off it
##
## The tray and its sheet of more are the parts browser's pieces in Simple's
## calm form (simpletray, 12-06): a part is the browser's tile (CardButton
## round a ThumbTile, its name a TileName in the sheet), a colour its swatch
## (SwatchButton, PartsDock.swatch_icon, a dot here), the kinds a BwSegmented
## and the sheet the design system's (Sheet, DialogTitle, Field, IconButton).
##
## Simple is sized in points (Phone.per_point, the interface's size), so the
## Theme is made at the layer's scale: every size, margin and corner times
## the points' units ([method theme]), and each round edge drawn smooth at
## the window's density (BwTheme.smooth). Made once per scale and theme.
##
## No class_name: preloaded where it is used, so the class list a checkout
## was imported with stays its own (as StudioLook, PartsDockLook).
extends RefCounted

const PartsDockLook := preload("res://src/ui/parts_dock_look.gd")

## The parts browser's roles the tray and its sheet are drawn by, which the
## design system's Theme has not (PartsDockLook draws them).
const DOCK_ROLES: Array[String] = ["SwatchButton", "TileName", "TileNumber"]

static var _made: Dictionary = {}


## Simple's Theme, light or dark, at [param k] units to a point and
## [param dense] pixels to a unit.
static func theme(dark: bool, k: float, dense: float) -> Theme:
	var key: String = "%s %.4f %.4f" % [dark, k, dense]
	if _made.has(key):
		return _made[key]
	var out := Theme.new()
	out.merge_with(BwTheme.theme(dark))
	var dock: Theme = PartsDockLook.theme(dark)
	for type: String in DOCK_ROLES:
		_copy_role(dock, out, type)
	_own_roles(out, dark)
	var scaled: Theme = _scaled(out, k, dense)
	_made[key] = scaled
	return scaled


static func _c(dark: bool, name: String) -> Color:
	return BwTokens.colour(name, dark)


## A face: [param ground], [param corner] round, [param edge] round it
## [param width] wide, and [param margins] (left, top, right, bottom).
static func _face(ground: Color, corner: int, edge: Color, width: int, margins: Vector4) -> StyleBoxFlat:
	var face := StyleBoxFlat.new()
	face.bg_color = ground
	face.set_corner_radius_all(corner)
	face.border_color = edge
	face.set_border_width_all(width)
	face.content_margin_left = margins.x
	face.content_margin_top = margins.y
	face.content_margin_right = margins.z
	face.content_margin_bottom = margins.w
	return face


## A button role: its faces by state ("normal" at least), its words' and
## picture's colours, its words' size.
static func _button(theme: Theme, type: String, faces: Dictionary, ink: Color, ink_on: Color,
		ink_off: Color, size: int) -> void:
	theme.add_type(type)
	theme.set_type_variation(type, "Button")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		theme.set_stylebox(state, type, faces.get(state, faces["normal"]))
	for state: String in ["font_color", "font_focus_color", "icon_normal_color", "icon_focus_color"]:
		theme.set_color(state, type, ink)
	for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color",
			"icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		theme.set_color(state, type, ink_on)
	theme.set_color("font_disabled_color", type, ink_off)
	theme.set_color("icon_disabled_color", type, ink_off)
	theme.set_font_size("font_size", type, size)
	theme.set_constant("h_separation", type, 6)


## A copy of one of the theme's boxes as it was made, not as the window's
## density smoothed it: a smoothed box holds its see-through line laid on its
## fill (an opaque grey), and a copy given room of its own kept that grey as
## its colour for good, an edge of no role (lookrules3).
static func _copy(box: StyleBox) -> StyleBox:
	var out: StyleBox = box.duplicate()
	if out is StyleBoxFlat:
		BwTheme.plain(out as StyleBoxFlat)
	return out


static func _panel(theme: Theme, type: String, face: StyleBoxFlat) -> void:
	theme.add_type(type)
	theme.set_type_variation(type, "PanelContainer")
	theme.set_stylebox("panel", type, face)


## [param type] as [param from] draws it, every item of it, in [param to].
static func _copy_role(from: Theme, to: Theme, type: String) -> void:
	to.add_type(type)
	var base: StringName = from.get_type_variation_base(type)
	if base != &"":
		to.set_type_variation(type, base)
	for name: StringName in from.get_stylebox_list(type):
		to.set_stylebox(name, type, from.get_stylebox(name, type))
	for name: StringName in from.get_color_list(type):
		to.set_color(name, type, from.get_color(name, type))
	for name: StringName in from.get_constant_list(type):
		to.set_constant(name, type, from.get_constant(name, type))
	for name: StringName in from.get_font_size_list(type):
		to.set_font_size(name, type, from.get_font_size(name, type))
	for name: StringName in from.get_font_list(type):
		to.set_font(name, type, from.get_font(name, type))
	for name: StringName in from.get_icon_list(type):
		to.set_icon(name, type, from.get_icon(name, type))


static func _own_roles(theme: Theme, dark: bool) -> void:
	var panel_hi: Color = _c(dark, "panel_hi")
	var raised: Color = _c(dark, "raised")
	var line: Color = _c(dark, "line")
	var ink: Color = _c(dark, "ink")
	var faint: Color = _c(dark, "ink_faint")
	var accent_edge: Color = _c(dark, "accent_edge")
	var accent_soft: Color = _c(dark, "accent_soft")
	# The chosen ground: the accent's soft wash over a tile's.
	var lit: Color = panel_hi.blend(accent_soft)

	# The tray: the design system's sheet (Sheet) from the window's foot, at
	# the tray's own margins (SimpleLayer.MARGIN round its rows, GAP over
	# them), which its height is worked out from; down a phone's side on its
	# side, the same sheet from the right edge.
	var sheet: StyleBoxFlat = _copy(theme.get_stylebox("panel", "Sheet")) as StyleBoxFlat
	var tray: StyleBoxFlat = sheet.duplicate()
	for side: int in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
		tray.set_content_margin(side, 8)
	tray.content_margin_top = 4
	_panel(theme, "SimpleTray", tray)
	var down: StyleBoxFlat = tray.duplicate()
	down.corner_radius_top_right = 0
	down.border_width_right = 0
	down.border_width_left = maxi(sheet.border_width_top, 1)
	_panel(theme, "SimpleTraySide", down)

	# A kind of part in the tray's BwSegmented: the track's own segment, its
	# words at the largest of SimpleLayer.TAB_FONTS that fits every kind's
	# word whole (SimpleSegment14, 13, 12).
	# Its track keeps its room at the sides only: each kind a whole fingertip
	# tall (44 points, simplep1), the track no taller than the tray's row.
	var track: StyleBox = _copy(theme.get_stylebox("panel", "SegmentedTrack"))
	track.content_margin_top = 0
	track.content_margin_bottom = 0
	theme.set_stylebox("panel", "SegmentedTrack", track)
	# Four a side, as the kinds share a phone's width (SimpleLayer._tab_fit).
	for size: int in [14, 13, 12]:
		var type: String = "SimpleSegment%d" % size
		theme.add_type(type)
		theme.set_type_variation(type, "SegmentedInTrack")
		theme.set_font_size("font_size", type, size)
		for state: StringName in theme.get_stylebox_list("SegmentedInTrack"):
			var face: StyleBox = _copy(theme.get_stylebox(state, "SegmentedInTrack"))
			face.content_margin_left = 4
			face.content_margin_right = 4
			face.content_margin_top = 0
			face.content_margin_bottom = 0
			theme.set_stylebox(state, type, face)

	# The parts browser's tile (CardButton) in Simple's calm form: a part's
	# picture fills it, and a row's More has its word whole in 48 points,
	# four a side as the tray's own tiles had (the dock's twelve cut More to
	# "Mo" at 390).
	# And its swatch (SwatchButton), the colour's dot as big as a fingertip's
	# swatch holds (SimpleLayer.SWATCH less four a side).
	for type: String in ["CardButton", "SwatchButton"]:
		for state: StringName in theme.get_stylebox_list(type):
			var card: StyleBox = _copy(theme.get_stylebox(state, type))
			for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				card.set_content_margin(side, 4)
			theme.set_stylebox(state, type, card)

	# The sheet of more: the design system's sheet, risen from the tray and
	# standing on it, its shadow cast up over the model, never down over the
	# tray it stands on (Sheet's own fell on the colours).
	var risen: StyleBoxFlat = sheet.duplicate()
	risen.shadow_offset = Vector2(0, -absf(risen.shadow_offset.y) - risen.shadow_size * 0.5)
	_panel(theme, "SimpleSheet", risen)

	# The tray's rows and columns, a GAP apart (SimpleLayer.GAP), the colours'
	# grid with none, and the sheet of more's grid of tiles.
	for pair: Array in [["SimpleColumn", "VBoxContainer", "separation"],
			["SimpleRow", "HBoxContainer", "separation"]]:
		theme.add_type(pair[0])
		theme.set_type_variation(pair[0], pair[1])
		theme.set_constant(pair[2], pair[0], 4)
	for grid: Array in [["SimpleGrid", 0], ["SimpleSheetGrid", 6]]:
		theme.add_type(grid[0])
		theme.set_type_variation(grid[0], "GridContainer")
		theme.set_constant("h_separation", grid[0], int(grid[1]))
		theme.set_constant("v_separation", grid[0], int(grid[1]))

	# A button over the model: the floating bars' family, a fingertip or a
	# thumb across (its size the button's own), its picture or its word.
	# Edged in the one line role, as every outline (lookrules3; the strong
	# line was an edge of no role).
	var over: Color = Color(panel_hi, 0.94)
	var round_faces: Dictionary = {
		"normal": _face(over, 14, line, 1, Vector4(4, 4, 4, 4)),
		"hover": _face(raised, 14, line, 1, Vector4(4, 4, 4, 4)),
		"pressed": _face(lit, 14, accent_edge, 1, Vector4(4, 4, 4, 4)),
		"hover_pressed": _face(lit, 14, accent_edge, 1, Vector4(4, 4, 4, 4)),
		# Its ground kept, its edge and picture faint: a see-through ground let
		# the view's light through and drew a disabled Redo lighter than Undo.
		"disabled": _face(over, 14, line, 1, Vector4(4, 4, 4, 4)),
		"focus": _face(Color.TRANSPARENT, 14, _c(dark, "focus"), 2, Vector4(4, 4, 4, 4)),
	}
	_button(theme, "SimpleRound", round_faces, ink, ink, faint, 15)
	var worded: Dictionary = {}
	for state: String in round_faces:
		var face: StyleBoxFlat = (round_faces[state] as StyleBoxFlat).duplicate()
		face.content_margin_left = 12
		face.content_margin_right = 16
		worded[state] = face
	_button(theme, "SimpleWorded", worded, ink, ink, faint, 15)
	theme.set_font("font", "SimpleWorded", theme.get_font("font", "IconButton"))
	var bad: Color = _c(dark, "bad")
	_button(theme, "SimpleBin", {"normal": _face(Color(bad.darkened(0.25), 0.94), 14, line, 1,
		Vector4(4, 4, 4, 4))}, Color.WHITE, Color.WHITE, Color.WHITE, 15)

	# The sheet of every part or every colour (SimpleMore): the design
	# system's sheet (Sheet) risen from the tray, its grip, title, close and
	# search the sheet's own roles; its tiles the parts browser's.

	# Describe it's line across the model's top: the sheet's card, a field,
	# and Build it, the one strong act (PrimaryButton).
	_panel(theme, "SimpleAsk", _face(panel_hi, 14, line, 1, Vector4(8, 6, 6, 6)))
	theme.add_type("SimpleAskRow")
	theme.set_type_variation("SimpleAskRow", "HBoxContainer")
	theme.set_constant("separation", "SimpleAskRow", 8)

	# What a finger does now: the studio's note over the model (Toast), in
	# Simple's room.
	var note: StyleBoxFlat = _copy(theme.get_stylebox("panel", "Toast")) as StyleBoxFlat
	note.content_margin_left = 12
	note.content_margin_right = 12
	note.content_margin_top = 6
	note.content_margin_bottom = 6
	note.set_corner_radius_all(16)
	note.shadow_size = 12
	note.shadow_offset = Vector2(0, 4)
	_panel(theme, "SimpleLine", note)
	theme.add_type("SimpleLineText")
	theme.set_type_variation("SimpleLineText", "Label")
	theme.set_color("font_color", "SimpleLineText", theme.get_color("font_color", "ToastText"))
	theme.set_font("font", "SimpleLineText", theme.get_font("font", "ToastText"))
	theme.set_font_size("font_size", "SimpleLineText", 14)


## [param source] at [param k] units to a point: every size, margin, line
## and corner times k (a corner of 999 stays round), each round face drawn
## smooth at [param dense] pixels to a unit.
static func _scaled(source: Theme, k: float, dense: float) -> Theme:
	var out: Theme = source.duplicate()
	for type: StringName in out.get_type_list():
		for name: StringName in out.get_font_size_list(type):
			out.set_font_size(name, type, ceili(out.get_font_size(name, type) * k))
		# Rounded up, as Simple measured its gaps (ceili(p(GAP))); a 0 or 1
		# is a switch, not a size.
		for name: StringName in out.get_constant_list(type):
			var value: int = out.get_constant(name, type)
			if value > 1:
				out.set_constant(name, type, ceili(value * k - 0.001))
		for name: StringName in out.get_stylebox_list(type):
			var box: StyleBox = out.get_stylebox(name, type)
			if box == null:
				continue
			box = box.duplicate()
			# Sized from the box as made, not as the window's density smoothed it.
			if box is StyleBoxFlat:
				BwTheme.plain(box as StyleBoxFlat)
			for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				if box.get_content_margin(side) >= 0.0:
					box.set_content_margin(side, box.get_content_margin(side) * k)
			var flat: StyleBoxFlat = box as StyleBoxFlat
			if flat != null:
				for corner: int in [CORNER_TOP_LEFT, CORNER_TOP_RIGHT, CORNER_BOTTOM_RIGHT, CORNER_BOTTOM_LEFT]:
					var radius: int = flat.get_corner_radius(corner)
					if radius < 999:
						flat.set_corner_radius(corner, ceili(radius * k))
				for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
					var width: int = flat.get_border_width(side)
					if width > 1:
						flat.set_border_width(side, ceili(width * k))
					flat.set_expand_margin(side, flat.get_expand_margin(side) * k)
				flat.shadow_size = roundi(flat.shadow_size * k)
				flat.shadow_offset *= k
				BwTheme.smooth(flat, dense)
			out.set_stylebox(name, type, box)
	return out
