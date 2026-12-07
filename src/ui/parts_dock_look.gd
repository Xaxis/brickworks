## The parts browser's theme (partsdock, 12-06).
##
## The browser's controls take their look from one Theme by role
## (theme_type_variation), never from an override of their own: Dock,
## DockHeader, DockTitle, Field, Chip, SectionHeader, StatusText, CardButton,
## ListRow, IconButton, Popover, the roles themecore's builder makes
## (ui/theme/bw_theme_builder.gd), and those the browser needs that it has
## not yet: TileName, TileNumber, CountBadge, VariantCard, SwatchButton,
## DockBody, DockFoot (the part in hand) and SearchField (the field with the
## camera in it).
##
## themecore's res://ui/theme/brickworks_dark.tres and _light.tres are that
## Theme once they land. Until then the stand-in here draws every role, from
## the same site tokens (BwTokens' values, copied below until it lands); once
## they land it draws only the three roles themecore lacks, under the core's.
##
## No class_name: preloaded where it is used, so the class list a checkout
## was imported with stays its own (as StudioLook).
extends RefCounted

const CORE_DARK := "res://ui/theme/brickworks_dark.tres"
const CORE_LIGHT := "res://ui/theme/brickworks_light.tres"

## The site's colours by its names (web/site.css :root), as BwTokens has them.
const DARK: Dictionary = {
	"bg_soft": "#101215", "panel": "#15171b", "panel_hi": "#1c1f24", "raised": "#22262c",
	"line": "#ffffff14", "line_strong": "#ffffff29", "ink": "#f3f4f6", "ink_soft": "#b4b9c2",
	"ink_faint": "#8b929d", "accent": "#f2cd37", "accent_edge": "#f2cd37", "accent_soft": "#f2cd371f",
	"on_accent": "#17130a", "focus": "#7cb8ff", "field": "#101215", "field_edge": "#6b717b",
	"highlight": "#ffffff0d", "shadow": "#00000099",
}
const LIGHT: Dictionary = {
	"bg_soft": "#f3f3f1", "panel": "#ffffff", "panel_hi": "#f7f7f5", "raised": "#ffffff",
	"line": "#1113171a", "line_strong": "#11131733", "ink": "#111317", "ink_soft": "#454a54",
	"ink_faint": "#5b616b", "accent": "#f2cd37", "accent_edge": "#a67c00", "accent_soft": "#f2cd3738",
	"on_accent": "#17130a", "focus": "#1f5fbf", "field": "#f3f3f1", "field_edge": "#80868f",
	"highlight": "#11131708", "shadow": "#14203259",
}
## The tokens' type scale, corners and heights (BwTokens.TYPE, RADIUS, CONTROL).
const TYPE: Dictionary = {"micro": 11, "tiny": 12, "small": 13, "h3": 15}
const R1 := 6
const R2 := 10
const R3 := 14
const CONTROL := 32
const CONTROL_SMALL := 28

static var _themes: Dictionary = {}


## The browser's Theme, dark or light: themecore's where it has landed, the
## roles it lacks drawn by the stand-in; else the stand-in alone. Made once.
static func theme(dark: bool) -> Theme:
	if _themes.has(dark):
		return _themes[dark]
	var standin: Theme = _standin(dark)
	var core: String = CORE_DARK if dark else CORE_LIGHT
	var made: Theme = standin
	if ResourceLoader.exists(core):
		made = standin.duplicate()
		made.merge_with(load(core))
	_search_field(made)
	_themes[dark] = made
	return made


## The least words under a finger, in the dock's units, which a phone's sheet
## draws by the point (Phone.LEAST_TEXT).
const FINGER_LEAST_TEXT := 12
## The camera at the search's end under a finger, across (PartsDock.FINGER).
const FINGER_CAMERA := 44.0

static var _finger_themes: Dictionary = {}


## [method theme] under a finger (PartsDock.by_finger, a phone's or a
## tablet's Parts sheet): every words' size at least [constant
## FINGER_LEAST_TEXT], the tiles' numbers and the "+N" counts the desk's 11
## (micro) before (tablet_flow, phoneparts). Made once.
static func finger(dark: bool) -> Theme:
	if _finger_themes.has(dark):
		return _finger_themes[dark]
	var made: Theme = theme(dark).duplicate()
	if made.has_default_font_size() and made.default_font_size < FINGER_LEAST_TEXT:
		made.default_font_size = FINGER_LEAST_TEXT
	for type: StringName in made.get_font_size_type_list():
		for size_name: StringName in made.get_font_size_list(type):
			if made.get_font_size(size_name, type) < FINGER_LEAST_TEXT:
				made.set_font_size(size_name, type, FINGER_LEAST_TEXT)
	# The search's end room as wide as the camera in it is under a finger.
	for state: String in ["normal", "focus", "read_only"]:
		if made.has_stylebox(state, "SearchField"):
			var box: StyleBox = made.get_stylebox(state, "SearchField").duplicate()
			box.content_margin_right += FINGER_CAMERA - SEARCH_END
			made.set_stylebox(state, "SearchField", box)
	_finger_themes[dark] = made
	return made


## The room at the search field's end for the camera in it (PartsDock).
const SEARCH_END := 30.0


## SearchField: the field (Field), its own boxes, the core's where it has
## landed, with room at its end for a button inside it, as its clear button
## has (the camera: dockfill).
static func _search_field(theme: Theme) -> void:
	theme.add_type("SearchField")
	theme.set_type_variation("SearchField", "Field")
	for state: String in ["normal", "focus", "read_only"]:
		var from: String = "Field" if theme.has_stylebox(state, "Field") else "LineEdit"
		if not theme.has_stylebox(state, from):
			continue
		var box: StyleBox = theme.get_stylebox(state, from).duplicate()
		box.content_margin_right = maxf(box.content_margin_right, 0.0) + SEARCH_END
		theme.set_stylebox(state, "SearchField", box)


static func _c(dark: bool, name: String) -> Color:
	return Color.html(str((DARK if dark else LIGHT)[name]))


static func _box(ground: Color, corner: int, across: int, down: int, edge: Color = Color.TRANSPARENT,
		edge_width: int = 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = ground
	box.set_corner_radius_all(corner)
	box.content_margin_left = across
	box.content_margin_right = across
	box.content_margin_top = down
	box.content_margin_bottom = down
	box.border_color = edge
	box.set_border_width_all(edge_width)
	box.anti_aliasing = true
	return box


static func _ring(dark: bool, corner: int) -> StyleBoxFlat:
	var ring := _box(Color.TRANSPARENT, corner, 0, 0, _c(dark, "focus"), 2)
	ring.draw_center = false
	ring.expand_margin_left = 2
	ring.expand_margin_right = 2
	ring.expand_margin_top = 2
	ring.expand_margin_bottom = 2
	return ring


static func _label(theme: Theme, dark: bool, type: String, colour: String, size: String) -> void:
	theme.add_type(type)
	theme.set_type_variation(type, "Label")
	theme.set_color("font_color", type, _c(dark, colour))
	theme.set_font_size("font_size", type, int(TYPE[size]))


## A button role: its boxes by state, its words' colours, its words' size.
static func _button(theme: Theme, dark: bool, type: String, boxes: Dictionary, ink: String,
		ink_on: String, size: String, corner: int) -> void:
	theme.add_type(type)
	theme.set_type_variation(type, "Button")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, type, boxes.get(state, boxes["normal"]))
	theme.set_stylebox("focus", type, _ring(dark, corner))
	theme.set_color("font_color", type, _c(dark, ink))
	theme.set_color("font_hover_color", type, _c(dark, "ink"))
	theme.set_color("font_focus_color", type, _c(dark, ink))
	theme.set_color("font_pressed_color", type, _c(dark, ink_on))
	theme.set_color("font_hover_pressed_color", type, _c(dark, ink_on))
	theme.set_color("font_disabled_color", type, _c(dark, "ink_faint"))
	theme.set_color("icon_normal_color", type, _c(dark, ink))
	theme.set_color("icon_hover_color", type, _c(dark, "ink"))
	theme.set_color("icon_pressed_color", type, _c(dark, ink_on))
	theme.set_color("icon_hover_pressed_color", type, _c(dark, ink_on))
	theme.set_font_size("font_size", type, int(TYPE[size]))
	theme.set_constant("h_separation", type, 6)


static func _standin(dark: bool) -> Theme:
	var theme := Theme.new()
	theme.default_font_size = int(TYPE["small"])
	var line: Color = _c(dark, "line")
	var strong: Color = _c(dark, "line_strong")
	# Surfaces.
	theme.add_type("Dock")
	theme.set_type_variation("Dock", "PanelContainer")
	theme.set_stylebox("panel", "Dock", _box(_c(dark, "panel"), 0, 0, 0))
	theme.add_type("DockHeader")
	theme.set_type_variation("DockHeader", "PanelContainer")
	theme.set_stylebox("panel", "DockHeader", _box(Color.TRANSPARENT, 0, 12, 6))
	theme.add_type("Popover")
	theme.set_type_variation("Popover", "PanelContainer")
	var popover := _box(_c(dark, "raised"), R2, 8, 8, strong, 1)
	popover.shadow_color = _c(dark, "shadow")
	popover.shadow_size = 12
	popover.shadow_offset = Vector2(0, 6)
	theme.set_stylebox("panel", "Popover", popover)
	theme.set_stylebox("panel", "PanelContainer", _box(Color.TRANSPARENT, 0, 0, 0))
	# Words.
	theme.set_color("font_color", "Label", _c(dark, "ink"))
	theme.set_font_size("font_size", "Label", int(TYPE["small"]))
	_label(theme, dark, "DockTitle", "ink", "small")
	_label(theme, dark, "SectionHeader", "ink_faint", "tiny")
	_label(theme, dark, "StatusText", "ink_soft", "tiny")
	_label(theme, dark, "TileName", "ink", "tiny")
	_label(theme, dark, "TileNumber", "ink_faint", "micro")
	theme.set_constant("line_spacing", "TileName", 0)
	# The search field.
	theme.add_type("Field")
	theme.set_type_variation("Field", "LineEdit")
	for type: String in ["Field", "LineEdit"]:
		theme.set_stylebox("normal", type, _box(_c(dark, "field"), R1, 10, 6, _c(dark, "field_edge"), 1))
		theme.set_stylebox("focus", type, _ring(dark, R1))
		theme.set_stylebox("read_only", type, _box(_c(dark, "field"), R1, 10, 6, line, 1))
		theme.set_color("font_color", type, _c(dark, "ink"))
		theme.set_color("font_placeholder_color", type, _c(dark, "ink_faint"))
		theme.set_color("caret_color", type, _c(dark, "ink"))
		theme.set_color("selection_color", type, _c(dark, "accent_soft"))
		theme.set_color("clear_button_color", type, _c(dark, "ink_soft"))
		theme.set_color("clear_button_color_pressed", type, _c(dark, "ink"))
		theme.set_font_size("font_size", type, int(TYPE["small"]))
		theme.set_constant("minimum_character_width", type, 4)
	# A place or a kind of part: a chip, lit while it is the one shown.
	var chip := _box(Color.TRANSPARENT, 999, 10, 4, strong, 1)
	var chip_hover := _box(_c(dark, "highlight"), 999, 10, 4, strong, 1)
	var chip_on := _box(_c(dark, "accent_soft"), 999, 10, 4, _c(dark, "accent_edge"), 1)
	_button(theme, dark, "Chip", {"normal": chip, "hover": chip_hover, "pressed": chip_on,
		"hover_pressed": chip_on}, "ink_soft", "ink", "tiny", 999)
	# A part's tile, and a row of the list: lit while the part is in hand.
	var card := _box(Color.TRANSPARENT, R2, 6, 6, Color.TRANSPARENT, 1)
	var card_hover := _box(_c(dark, "panel_hi"), R2, 6, 6, line, 1)
	var card_on := _box(_c(dark, "accent_soft"), R2, 6, 6, _c(dark, "accent_edge"), 1)
	_button(theme, dark, "CardButton", {"normal": card, "hover": card_hover, "pressed": card_on,
		"hover_pressed": card_on}, "ink", "ink", "tiny", R2)
	var row := _box(Color.TRANSPARENT, R1, 8, 4)
	var row_hover := _box(_c(dark, "panel_hi"), R1, 8, 4)
	var row_on := _box(_c(dark, "accent_soft"), R1, 8, 4, _c(dark, "accent_edge"), 1)
	_button(theme, dark, "ListRow", {"normal": row, "hover": row_hover, "pressed": row_on,
		"hover_pressed": row_on}, "ink", "ink", "small", R1)
	# A version opened under its part: a tile on a ground of its own.
	var nested := _box(_c(dark, "highlight"), R2, 6, 6, Color.TRANSPARENT, 1)
	_button(theme, dark, "VariantCard", {"normal": nested, "hover": card_hover, "pressed": card_on,
		"hover_pressed": card_on}, "ink", "ink", "tiny", R2)
	# A small square button with a picture: grid and list.
	var icon := _box(Color.TRANSPARENT, R1, 6, 6)
	var icon_hover := _box(_c(dark, "highlight"), R1, 6, 6)
	var icon_on := _box(_c(dark, "accent_soft"), R1, 6, 6)
	_button(theme, dark, "IconButton", {"normal": icon, "hover": icon_hover, "pressed": icon_on,
		"hover_pressed": icon_on}, "ink_soft", "ink", "small", R1)
	# A colour's swatch: its picture is the colour itself, never tinted. The
	# chosen one (Simple's tray, the part in hand's colours) on the accent's
	# edge, as a chosen chip.
	var swatch_on := _box(_c(dark, "accent_soft"), R1, 6, 6, _c(dark, "accent_edge"), 2)
	_button(theme, dark, "SwatchButton", {"normal": icon, "hover": icon_hover, "pressed": swatch_on,
		"hover_pressed": swatch_on}, "ink_soft", "ink", "small", R1)
	for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color",
			"icon_hover_pressed_color", "icon_focus_color"]:
		theme.set_color(state, "SwatchButton", Color.WHITE)
	# The dock's body: room either side of the search, the chips and the tiles.
	theme.add_type("DockBody")
	theme.set_type_variation("DockBody", "MarginContainer")
	theme.set_constant("margin_left", "DockBody", 10)
	theme.set_constant("margin_right", "DockBody", 6)
	theme.set_constant("margin_top", "DockBody", 2)
	theme.set_constant("margin_bottom", "DockBody", 0)
	# The part in hand at the dock's foot: a raised ground under a line.
	theme.add_type("DockFoot")
	theme.set_type_variation("DockFoot", "PanelContainer")
	var foot := _box(_c(dark, "panel_hi"), 0, 10, 8, line, 0)
	foot.border_width_top = 1
	theme.set_stylebox("panel", "DockFoot", foot)
	# The same three under a finger, where the browser is always in a sheet (a
	# phone's or a tablet's Parts sheet, PhoneShell.Sheet): no face of their
	# own, the sheet's face theirs and its room round them; the part in hand
	# under a line, on the sheet's ground (phonelook: the browser's bordered
	# panel inside the sheet was a frame inside a frame).
	theme.add_type("DockInSheet")
	theme.set_type_variation("DockInSheet", "PanelContainer")
	theme.set_stylebox("panel", "DockInSheet", StyleBoxEmpty.new())
	theme.add_type("DockBodyInSheet")
	theme.set_type_variation("DockBodyInSheet", "MarginContainer")
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		theme.set_constant(side, "DockBodyInSheet", 0)
	theme.add_type("DockFootInSheet")
	theme.set_type_variation("DockFootInSheet", "PanelContainer")
	var foot_in := _box(Color.TRANSPARENT, 0, 0, 8, line, 0)
	foot_in.border_width_top = 1
	theme.set_stylebox("panel", "DockFootInSheet", foot_in)
	# Building from a set: its line, a mode the dock is in, on the accent's
	# soft ground.
	theme.add_type("DockBanner")
	theme.set_type_variation("DockBanner", "PanelContainer")
	theme.set_stylebox("panel", "DockBanner", _box(_c(dark, "accent_soft"), R2, 10, 8, _c(dark, "accent_edge"), 1))
	# How many printed and stickered versions a tile holds, at its corner.
	var badge := _box(_c(dark, "raised"), 999, 6, 1, strong, 1)
	var badge_hover := _box(_c(dark, "panel_hi"), 999, 6, 1, _c(dark, "ink_faint"), 1)
	var badge_on := _box(_c(dark, "accent"), 999, 6, 1, _c(dark, "accent_edge"), 1)
	_button(theme, dark, "CountBadge", {"normal": badge, "hover": badge_hover, "pressed": badge_on,
		"hover_pressed": badge_on}, "ink_soft", "on_accent", "micro", 999)
	# The scroll bar: thin, out of the way.
	var grabber := _box(_c(dark, "line_strong"), 999, 0, 0)
	var grabber_hi := _box(_c(dark, "ink_faint"), 999, 0, 0)
	var track := _box(Color.TRANSPARENT, 999, 3, 0)
	theme.set_stylebox("scroll", "VScrollBar", track)
	theme.set_stylebox("scroll_focus", "VScrollBar", track)
	theme.set_stylebox("grabber", "VScrollBar", grabber)
	theme.set_stylebox("grabber_highlight", "VScrollBar", grabber_hi)
	theme.set_stylebox("grabber_pressed", "VScrollBar", grabber_hi)
	theme.set_stylebox("scroll", "HScrollBar", _box(Color.TRANSPARENT, 999, 0, 2))
	theme.set_stylebox("grabber", "HScrollBar", _box(Color.TRANSPARENT, 0, 0, 0))
	theme.set_stylebox("grabber_highlight", "HScrollBar", _box(Color.TRANSPARENT, 0, 0, 0))
	theme.set_stylebox("grabber_pressed", "HScrollBar", _box(Color.TRANSPARENT, 0, 0, 0))
	# Tooltips.
	theme.set_stylebox("panel", "TooltipPanel", _box(_c(dark, "raised"), R1, 8, 5, strong, 1))
	theme.set_color("font_color", "TooltipLabel", _c(dark, "ink"))
	theme.set_font_size("font_size", "TooltipLabel", int(TYPE["tiny"]))
	# Separation in the browser's rows and columns.
	theme.set_constant("separation", "VBoxContainer", 8)
	theme.set_constant("separation", "HBoxContainer", 6)
	return theme
