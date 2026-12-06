## Simple's look (simpleshell, 12-06): one Theme by role for every control
## Simple draws, the studio's own, so Simple and Full are one product at two
## depths. The owner, 12-06: panels "inconsistent and ugly", built by many
## hands; Simple had its own colours, boxes and sizes set on each control
## (73 of them in simple_layer.gd and simple_more.gd).
##
## The roles are themecore's (res://ui/theme/brickworks_dark.tres and
## _light.tres: Chip, IconButton, Toast, Field...) and the studio frame's
## stand-in's (FloatingBar, BarRow: src/ui/studio/standin_theme.tres), and
## the few Simple needs that neither has yet, drawn here from the same tokens
## (BwTokens) until the design system draws them:
##
##   SimpleTray, SimpleTraySide   the tray along the foot, or down a phone's
##                                side on its side: the sheet's ground
##   SimpleTab, SimpleTile(On)    a group's chip and a part's tile in it, the
##                                chosen one on the accent's edge
##   SimpleRound, SimpleWorded    a button over the model, a fingertip or a
##                                thumb across, with its picture, or its word
##   SimpleBin                    the bin a carried brick is dropped on
##   SimpleMore(On)               the quiet More at a row's end
##   SimpleLine, SimpleLineText   the line saying what a finger does now: the
##                                studio's note over the model (Toast)
##
## Simple is sized in points (Phone.per_point, the interface's size), so the
## Theme is made at the layer's scale: every size, margin and corner times
## the points' units ([method theme]), and each round edge drawn smooth at
## the window's density (SimpleLayer.smooth). Made once per scale and theme.
##
## No class_name: preloaded where it is used, so the class list a checkout
## was imported with stays its own (as StudioLook, PartsDockLook).
extends RefCounted

const StudioLook := preload("res://src/ui/studio/studio_look.gd")

static var _made: Dictionary = {}


## Simple's Theme, light or dark, at [param k] units to a point and
## [param dense] pixels to a unit.
static func theme(dark: bool, k: float, dense: float) -> Theme:
	var key: String = "%s %.4f %.4f" % [dark, k, dense]
	if _made.has(key):
		return _made[key]
	var out := Theme.new()
	out.merge_with(StudioLook.STANDIN)
	out.merge_with(BwTheme.theme(dark))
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


static func _panel(theme: Theme, type: String, face: StyleBoxFlat) -> void:
	theme.add_type(type)
	theme.set_type_variation(type, "PanelContainer")
	theme.set_stylebox("panel", type, face)


static func _own_roles(theme: Theme, dark: bool) -> void:
	var panel: Color = _c(dark, "panel")
	var panel_hi: Color = _c(dark, "panel_hi")
	var raised: Color = _c(dark, "raised")
	var line: Color = _c(dark, "line")
	var strong: Color = _c(dark, "line_strong")
	var ink: Color = _c(dark, "ink")
	var soft: Color = _c(dark, "ink_soft")
	var faint: Color = _c(dark, "ink_faint")
	var accent_edge: Color = _c(dark, "accent_edge")
	var accent_soft: Color = _c(dark, "accent_soft")
	# The chosen ground: the accent's soft wash over a tile's.
	var lit: Color = panel_hi.blend(accent_soft)

	# The tray: the sheet's ground, opaque, its top edge a line; down a
	# phone's side, its left edge.
	var tray: StyleBoxFlat = _face(panel, 0, line, 0, Vector4(8, 4, 8, 8))
	tray.border_width_top = 1
	tray.corner_radius_top_left = 14
	tray.corner_radius_top_right = 14
	_panel(theme, "SimpleTray", tray)
	var side: StyleBoxFlat = _face(panel, 0, line, 0, Vector4(8, 4, 8, 8))
	side.border_width_left = 1
	side.corner_radius_top_left = 14
	_panel(theme, "SimpleTraySide", side)

	# A group's chip: the word in its share of the row, 4 a side, at the
	# largest of SimpleLayer.TAB_FONTS that fits every group's word whole
	# (SimpleTab14, SimpleTab13, SimpleTab12).
	for size: int in [14, 13, 12]:
		var type: String = "SimpleTab%d" % size
		_button(theme, type, {
			"normal": _face(_c(dark, "highlight"), 10, line, 1, Vector4(4, 0, 4, 0)),
			"hover": _face(_c(dark, "highlight"), 10, strong, 1, Vector4(4, 0, 4, 0)),
			"pressed": _face(lit, 10, accent_edge, 2, Vector4(4, 0, 4, 0)),
			"hover_pressed": _face(lit, 10, accent_edge, 2, Vector4(4, 0, 4, 0)),
			"focus": _face(Color.TRANSPARENT, 10, _c(dark, "focus"), 2, Vector4(4, 0, 4, 0)),
		}, soft, ink, faint, size)
		theme.set_font("font", type, theme.get_font("font", "Chip"))

	# The tray's rows and columns, a GAP apart (SimpleLayer.GAP), and the
	# colours' grid with none.
	for pair: Array in [["SimpleColumn", "VBoxContainer", "separation"],
			["SimpleRow", "HBoxContainer", "separation"]]:
		theme.add_type(pair[0])
		theme.set_type_variation(pair[0], pair[1])
		theme.set_constant(pair[2], pair[0], 4)
	theme.add_type("SimpleGrid")
	theme.set_type_variation("SimpleGrid", "GridContainer")
	theme.set_constant("h_separation", "SimpleGrid", 0)
	theme.set_constant("v_separation", "SimpleGrid", 0)

	# A part's tile, and the chosen one's.
	_panel(theme, "SimpleTile", _face(panel_hi, 12, line, 1, Vector4(4, 4, 4, 4)))
	_panel(theme, "SimpleTileOn", _face(lit, 12, accent_edge, 2, Vector4(4, 4, 4, 4)))

	# A button over the model: the floating bars' family, a fingertip or a
	# thumb across (its size the button's own), its picture or its word.
	var over: Color = Color(panel_hi, 0.94)
	var round_faces: Dictionary = {
		"normal": _face(over, 14, strong, 1, Vector4(4, 4, 4, 4)),
		"hover": _face(raised, 14, strong, 1, Vector4(4, 4, 4, 4)),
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
	_button(theme, "SimpleBin", {"normal": _face(Color(bad.darkened(0.25), 0.94), 14, strong, 1,
		Vector4(4, 4, 4, 4))}, Color.WHITE, Color.WHITE, Color.WHITE, 15)

	# The quiet More at a row's end, lit while its sheet is up.
	var more: Dictionary = {
		"normal": _face(_c(dark, "highlight"), 12, strong, 1, Vector4(4, 4, 4, 4)),
		"hover": _face(raised, 12, strong, 1, Vector4(4, 4, 4, 4)),
	}
	_button(theme, "SimpleMore", more, soft, ink, faint, 12)
	_button(theme, "SimpleMoreOn", {"normal": _face(lit, 12, accent_edge, 2, Vector4(4, 4, 4, 4))},
		ink, ink, faint, 12)
	theme.set_font("font", "SimpleMore", theme.get_font("font", "Chip"))
	theme.set_font("font", "SimpleMoreOn", theme.get_font("font", "Chip"))

	# The sheet of every part or every colour (SimpleMore): a raised card over
	# the model, its title, its search, its line, and its grid of cells.
	var sheet: StyleBoxFlat = _face(panel_hi, 16, line, 1, Vector4(10, 10, 10, 10))
	sheet.shadow_color = _c(dark, "shadow_soft")
	sheet.shadow_size = 10
	_panel(theme, "SimpleSheet", sheet)
	for row: Array in [["SimpleSheetColumn", "VBoxContainer", 8], ["SimpleSheetRow", "HBoxContainer", 8],
			["SimpleCellColumn", "VBoxContainer", 0], ["SimpleSwatchColumn", "VBoxContainer", 4]]:
		theme.add_type(row[0])
		theme.set_type_variation(row[0], row[1])
		theme.set_constant("separation", row[0], int(row[2]))
	theme.add_type("SimpleSheetGrid")
	theme.set_type_variation("SimpleSheetGrid", "GridContainer")
	theme.set_constant("h_separation", "SimpleSheetGrid", 6)
	theme.set_constant("v_separation", "SimpleSheetGrid", 6)
	for label: Array in [["SimpleSheetTitle", ink, 17], ["SimpleSheetLine", soft, 13],
			["SimpleCellName", soft, 12], ["SimpleCellNameDim", faint, 12]]:
		theme.add_type(label[0])
		theme.set_type_variation(label[0], "Label")
		theme.set_color("font_color", label[0], label[1])
		theme.set_font_size("font_size", label[0], int(label[2]))
	theme.set_font("font", "SimpleSheetTitle", theme.get_font("font", "DialogTitle"))
	# Its search: the theme's field, a fingertip's words, rounded as the sheet.
	theme.add_type("SimpleSearch")
	theme.set_type_variation("SimpleSearch", "LineEdit")
	for name: StringName in theme.get_color_list("Field"):
		theme.set_color(name, "SimpleSearch", theme.get_color(name, "Field"))
	theme.set_font_size("font_size", "SimpleSearch", 16)
	var field: StyleBoxFlat = _face(_c(dark, "field"), 12, _c(dark, "field_edge"), 1, Vector4(14, 0, 10, 0))
	theme.set_stylebox("normal", "SimpleSearch", field)
	theme.set_stylebox("read_only", "SimpleSearch", field)
	theme.set_stylebox("focus", "SimpleSearch", _face(Color.TRANSPARENT, 12, _c(dark, "focus"), 2,
		Vector4(14, 0, 10, 0)))
	# A cell of the grid, the chosen one's, and the sheet's close.
	var cell_focus: StyleBoxFlat = _face(raised, 12, _c(dark, "focus"), 2, Vector4(4, 4, 4, 4))
	_button(theme, "SimpleCell", {
		"normal": _face(raised, 12, line, 1, Vector4(4, 4, 4, 4)),
		"hover": _face(raised.lightened(0.06), 12, strong, 1, Vector4(4, 4, 4, 4)),
		"pressed": _face(lit, 12, accent_edge, 2, Vector4(4, 4, 4, 4)),
		"hover_pressed": _face(lit, 12, accent_edge, 2, Vector4(4, 4, 4, 4)),
		"focus": cell_focus,
	}, ink, ink, faint, 12)
	_button(theme, "SimpleCellOn", {"normal": _face(lit, 12, accent_edge, 2, Vector4(4, 4, 4, 4)),
		"focus": cell_focus}, ink, ink, faint, 12)
	_button(theme, "SimpleClose", {
		"normal": _face(_c(dark, "highlight"), 21, line, 1, Vector4(4, 4, 4, 4)),
		"hover": _face(raised, 21, strong, 1, Vector4(4, 4, 4, 4)),
	}, soft, ink, faint, 13)

	# Describe it's line across the model's top: the sheet's card, a field,
	# and Build it, the one strong act (PrimaryButton).
	_panel(theme, "SimpleAsk", _face(panel_hi, 14, strong, 1, Vector4(8, 6, 6, 6)))
	theme.add_type("SimpleAskRow")
	theme.set_type_variation("SimpleAskRow", "HBoxContainer")
	theme.set_constant("separation", "SimpleAskRow", 8)

	# What a finger does now: the studio's note over the model (Toast), in
	# Simple's room.
	var note: StyleBoxFlat = (theme.get_stylebox("panel", "Toast") as StyleBoxFlat).duplicate()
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
				SimpleLayer.smooth(flat, dense, k)
			out.set_stylebox(name, type, box)
	return out
