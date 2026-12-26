## Builds the app's Theme from its tokens (BwTokens): every role a control
## plays, as a type variation, in each state it has. Run by
## ui/theme/make_themes.gd, which writes brickworks_light.tres and
## brickworks_dark.tres; never edited by hand, so the two never drift from
## the tokens (make_themes.gd --check, run by ui_gallery_probe, says if they
## have).
##
## A role is a theme_type_variation on an engine control: a PrimaryButton
## is a Button whose theme_type_variation is &"PrimaryButton". Every
## pressable role has its rest, hover, pressed, disabled and focus looks;
## the focus is a ring outside the control, in the focus colour, drawn only
## when the keyboard moved it there (gui/common/show_focus_state_on_pointer_event).
## The roles and when to use each are in docs/APP_DESIGN_SYSTEM.md.
##
## Each box and picture is given a name of its own in the file (its role
## and state), so a build writes the same file byte for byte: the check is
## a comparison of text, and a change to a token is a readable diff.
class_name BwThemeBuilder
extends RefCounted

## The roles, each with the engine control it is a variation of. The
## helpers after them are the parts of components (a dialog's scrim, a
## field's label) and are roles too, kept to the same tokens.
const ROLES: Dictionary = {
	"Dock": "PanelContainer",
	"DockHeader": "PanelContainer",
	"Card": "PanelContainer",
	"Dialog": "PanelContainer",
	"DialogTitle": "Label",
	"DialogBody": "Label",
	"PrimaryButton": "Button",
	"SecondaryButton": "Button",
	"QuietButton": "Button",
	"DangerButton": "Button",
	"IconButton": "Button",
	"ToolButton": "Button",
	"Chip": "Button",
	# The one ask beside the model's name (KeepAsk): the chosen chip's face at
	# a button's height.
	"AskPill": "Button",
	"Segmented": "Button",
	"Field": "LineEdit",
	"FieldOption": "OptionButton",
	"FieldSpin": "SpinBox",
	"SectionHeader": "Label",
	"ListRow": "Button",
	# A setting's on or off in a row of Settings: its words where the rows'
	# labels start and its switch where their fields end (no room across,
	# no ground under the pointer), as tall as a CheckButton.
	"SettingSwitch": "CheckButton",
	"Popover": "PanelContainer",
	"Menu": "PopupMenu",
	"Toast": "PanelContainer",
	"Tooltip": "PanelContainer",
	"StatusBar": "PanelContainer",
	# The studio's frame (studioshell): the slim bar along its top, a
	# document's tab in it, the floating rail of tools on the view and its
	# buttons (a picture over a word), and the compact bar beside the
	# selection; the command registry's toolbar (cmdregistry); the radial
	# menu (radialmenu), drawn by its own code from the colours and sizes here.
	"TopBar": "PanelContainer",
	"DocTab": "Button",
	"ToolRail": "PanelContainer",
	"RailButton": "Button",
	"RailButtonCompact": "Button",
	"FloatingBar": "PanelContainer",
	"Toolbar": "PanelContainer",
	"RadialMenu": "Control",
	# The studio's frame in fixed zones (studio2, 12-07; docs/STUDIO_LAYOUT.md):
	# the app bar's and the tool bar's ground, a tool of the tool bar (its
	# picture over its word, the one on raised with the accent's line under
	# it), the Snap and Turn pickers, the side panels' grounds with their line
	# on the model's side, a side panel's tab, a panel's title and the words
	# beside it, and the line along the window's foot.
	"FrameBar": "PanelContainer",
	"FrameTool": "Button",
	"FramePicker": "Button",
	"FrameLeft": "PanelContainer",
	"FrameRight": "PanelContainer",
	"PanelTab": "Button",
	"PanelTitle": "Label",
	"PanelNote": "Label",
	"FrameStatus": "PanelContainer",
	"FrameTimeline": "PanelContainer",
	"FramePage": "PanelContainer",
	# The strip above the model (Main's notices) and a line in it: a model
	# kept, an update, parts moved, a sub-assembly being edited, the browser
	# that may clear the models (themefaces, 12-09).
	"FrameNotices": "PanelContainer",
	"Notice": "PanelContainer",
	# A panel of the tool column beside the model (Motions, Simulate,
	# Stress, the hose tool, Colour the hidden parts; uxaudit): flat on the
	# column's ground, as the inspector's sections are.
	"ToolPanel": "PanelContainer",
	# The line between a panel's two stacked regions (BwSplit): the line
	# role at rest, line_strong under the pointer and while dragged, the
	# focus colour while the keys are on it; taken hold of "reach" either
	# side (a finger's further).
	"SplitHandle": "Control",
	# A menu's title on the app bar (File, Edit…): its words muted until the
	# pointer is on it or its menu is open (menus2, menu.png).
	"MenuBarButton": "MenuButton",
	"PaletteRows": "Tree",
	"ChatSend": "Button",
	"ChatFold": "Button",
	"ChatOption": "OptionButton",
	"ChatJump": "Button",
}
## Roles whose focus ring is drawn inside them: they stand edge to edge.
const INSET_RINGS: Array[String] = ["ListRow", "DocTab", "PanelTab"]
const HELPERS: Dictionary = {
	"CardButton": "Button",
	"DockTitle": "Label",
	"SegmentedTrack": "PanelContainer",
	"Well": "PanelContainer",
	"FieldHover": "LineEdit",
	"FieldInvalid": "LineEdit",
	"FieldSpinText": "LineEdit",
	"FieldLabel": "Label",
	"FieldHelp": "Label",
	"FieldError": "Label",
	# Words that ask to be looked at without being an error (the parts
	# list's rare lots), in the accent's ink: 4.5:1 in both themes. It was
	# an amber of its own, 2.0:1 on light (themefaces).
	"NoticeText": "Label",
	"NoticeButton": "Button",
	"ToastText": "Label",
	"ToastAction": "Button",
	# A document tab's ×, inside the tab: the scale's 24 (lookrules; as an
	# IconButton it was 32 and stood the app bar 46, past its 44).
	"TabClose": "Button",
	# A drop-down of colours and a button keyed by a colour: their pictures
	# untinted (ColourFace.MARK).
	"ColourOption": "OptionButton",
	"ColourButton": "Button",
	"TooltipText": "Label",
	"StatusText": "Label",
	"ToolGroupLabel": "Label",
	"Scrim": "Panel",
	"SheetHandle": "Panel",
	"Sheet": "PanelContainer",
	"SegmentedThumb": "Panel",
	"SegmentedInTrack": "Button",
	# The room between things, as roles of the containers that hold them:
	# a component sets the role, never a separation of its own.
	"DialogColumn": "VBoxContainer",
	"TitleRow": "HBoxContainer",
	"ButtonRow": "HBoxContainer",
	"ButtonFlow": "HFlowContainer",
	"SegmentFlow": "HFlowContainer",
	"ButtonStack": "VBoxContainer",
	"FieldColumn": "VBoxContainer",
	"ToolRow": "HBoxContainer",
	"ToolGroupColumn": "VBoxContainer",
	"DockColumn": "VBoxContainer",
	"DockContent": "MarginContainer",
	"ToastRow": "HBoxContainer",
	"PopoverColumn": "VBoxContainer",
	"SegmentRow": "HBoxContainer",
	# The studio frame's containers (studio2): a zone's column and row edge to
	# edge, a tool group's row and its room either side, the pickers' row, a
	# side panel's tabs, its head's and its body's room, the inspector's
	# column, its actions and its facts, and a line between groups or under
	# a head.
	"FrameColumn": "VBoxContainer",
	"FrameRow": "HBoxContainer",
	"ToolGroupRow": "HBoxContainer",
	"ToolGroupPad": "MarginContainer",
	"PickerRow": "HBoxContainer",
	"PanelTabRow": "HBoxContainer",
	"PanelHeadPad": "MarginContainer",
	"PanelPad": "MarginContainer",
	"PanelPadScrolled": "MarginContainer",
	"InspectColumn": "VBoxContainer",
	"ActionRow": "HBoxContainer",
	"FactGrid": "GridContainer",
	"FrameLine": "HSeparator",
	"FrameLineV": "VSeparator",
	# The inspector's number boxes: three to a row in its 300.
	"InspectNumber": "LineEdit",
	# The inspector's Position and Rotation (studio3, desk.png): one box, the
	# axis's letter muted at its left, the number at its right, no arrows; and
	# the Step's stepper, − Step 5 of 16 +, one box with its two ends pressed.
	"AxisField": "PanelContainer",
	"AxisFieldFocus": "PanelContainer",
	"AxisLetter": "Label",
	"AxisSpin": "SpinBox",
	"AxisNumber": "LineEdit",
	"Stepper": "PanelContainer",
	"StepperButton": "Button",
	"StepperText": "Label",
	# The app bar's own (studio3, desk.png): Simple | Full on a track, the
	# chosen one raised; the command search, a filled muted field with its
	# key in a chip; the account, a round avatar.
	"AppSegment": "Button",
	"AppSearch": "Button",
	"KeyChip": "PanelContainer",
	"KeyChipText": "Label",
	"AppAvatar": "Button",
	"ChatYou": "PanelContainer",
	"ChatAlert": "PanelContainer",
	"ChatChip": "PanelContainer",
	"Composer": "PanelContainer",
	"ComposerFocus": "PanelContainer",
	"ComposerText": "TextEdit",
	"ChatText": "Label",
	"ChatSoft": "Label",
	"ChatTitle": "Label",
	"ChatChipText": "Label",
	"ChatLog": "VBoxContainer",
	"ChatColumn": "VBoxContainer",
	"ChatTurn": "PanelContainer",
	"ChatRun": "VBoxContainer",
	"ChatRow": "HBoxContainer",
}
## Each container role's room, in BwTokens.SPACE steps.
const ROOM: Dictionary = {
	"DialogColumn": "s4", "TitleRow": "s2", "ButtonRow": "s2", "ButtonStack": "s2", "FieldColumn": "s1",
	"ToolRow": "", "ToolGroupColumn": "", "DockColumn": "", "ToastRow": "s3", "PopoverColumn": "s2",
	"SegmentRow": "",
}
## The pictures, drawn white on a 16-unit square: a control tints them with
## its icon colours (IconButton, ToolButton), so one set serves both themes.
## Each is a DPITexture, drawn again at whatever scale it is shown at.
const ICONS: Dictionary = {
	"close": """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><path d="M4 4l8 8M12 4l-8 8" stroke="#fff" stroke-width="1.6" stroke-linecap="round" fill="none"/></svg>""",
	# The one ×, smaller: close drawn at three quarters (a tab's), and at
	# fifteen sixteenths for a field's clear, under the words' 16-unit line.
	# Its own drawing, arms shorter and the stroke as thick, read as a heavier
	# glyph beside a sheet's and a dialog's × (the lead, 12-09, at 390).
	"close_small": """<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12"><path d="M3 3l6 6M9 3l-6 6" stroke="#fff" stroke-width="1.2" stroke-linecap="round" fill="none"/></svg>""",
	"close_field": """<svg xmlns="http://www.w3.org/2000/svg" width="15" height="15"><path d="M3.75 3.75l7.5 7.5M11.25 3.75l-7.5 7.5" stroke="#fff" stroke-width="1.5" stroke-linecap="round" fill="none"/></svg>""",
	"dot": """<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12"><circle cx="6" cy="6" r="3.5" fill="#fff"/></svg>""",
	"more": """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><circle cx="3.5" cy="8" r="1.4" fill="#fff"/><circle cx="8" cy="8" r="1.4" fill="#fff"/><circle cx="12.5" cy="8" r="1.4" fill="#fff"/></svg>""",
	"chevron_down": """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><path d="M4.5 6.25L8 9.75l3.5-3.5" stroke="#fff" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" fill="none"/></svg>""",
	"chevron_up": """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><path d="M4.5 9.75L8 6.25l3.5 3.5" stroke="#fff" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" fill="none"/></svg>""",
	"chevron_right": """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><path d="M6.25 4.5L9.75 8l-3.5 3.5" stroke="#fff" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" fill="none"/></svg>""",
	"chevron_left": """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><path d="M9.75 4.5L6.25 8l3.5 3.5" stroke="#fff" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" fill="none"/></svg>""",
	"spin_up": """<svg xmlns="http://www.w3.org/2000/svg" width="12" height="10"><path d="M3 6.5L6 3.5l3 3" stroke="#fff" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" fill="none"/></svg>""",
	"spin_down": """<svg xmlns="http://www.w3.org/2000/svg" width="12" height="10"><path d="M3 3.5L6 6.5l3-3" stroke="#fff" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" fill="none"/></svg>""",
}
## The pictures a menu and a tick box draw as they are, untinted: in the
## theme's own colours. #A is the edge or mark, #B the fill behind a mark.
const MARKS: Dictionary = {
	"checked": """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><rect x="1" y="1" width="14" height="14" rx="4" fill="#0000ff"/><path d="M4.3 8.2l2.6 2.6 4.9-5.4" fill="none" stroke="#00ff00" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>""",
	"unchecked": """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><rect x="1.75" y="1.75" width="12.5" height="12.5" rx="3.5" fill="none" stroke="#ff0000" stroke-width="1.5"/></svg>""",
	"radio_checked": """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><circle cx="8" cy="8" r="7" fill="#0000ff"/><circle cx="8" cy="8" r="3" fill="#00ff00"/></svg>""",
	"radio_unchecked": """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><circle cx="8" cy="8" r="6.25" fill="none" stroke="#ff0000" stroke-width="1.5"/></svg>""",
	"switch_on": """<svg xmlns="http://www.w3.org/2000/svg" width="32" height="18"><rect x="1" y="2" width="30" height="14" rx="7" fill="#0000ff"/><circle cx="24" cy="9" r="4.75" fill="#00ff00"/></svg>""",
	"switch_off": """<svg xmlns="http://www.w3.org/2000/svg" width="32" height="18"><rect x="1.75" y="2.75" width="28.5" height="12.5" rx="6.25" fill="none" stroke="#ff0000" stroke-width="1.5"/><circle cx="9" cy="9" r="4" fill="#ff0000"/></svg>""",
}

## Each pressable role's and field's height at a desk, in units: the touch
## themes pad each to BwTokens.CONTROL_TOUCH (44), a finger's, as the
## site's controls are on a phone.
## Each on the size scale (BwTokens.HEIGHTS, lookrules): a chip and a
## stepper's end 24; a list's row, a tab, a segment, a tick box 28; every
## button, field and picker 32; a panel's tab and a card 40.
const DESK_HEIGHT: Dictionary = {
	"Button": 32, "MenuButton": 32, "OptionButton": 32, "PrimaryButton": 32, "SecondaryButton": 32,
	"QuietButton": 32, "DangerButton": 32, "IconButton": 32, "ToolButton": 32, "RailButtonCompact": 26,
	"Chip": 24, "AskPill": 32, "Segmented": 28, "SegmentedInTrack": 28, "ListRow": 28, "DocTab": 28, "ToastAction": 28,
	"CardButton": 40,
	"FieldOption": 32, "Field": 32, "FieldHover": 32, "FieldInvalid": 32, "FieldSpinText": 32, "LineEdit": 32,
	"CheckBox": 28, "CheckButton": 28, "SettingSwitch": 28, "TabBar": 28, "TabContainer": 28,
	# The studio frame's (studio2): came after this list and were left at a
	# desk's height in touch. A tool is its picture over its word.
	"FramePicker": 32, "PanelTab": 40, "FlatButton": 28, "FlatMenuButton": 28,
	"ChatSend": 28, "ChatFold": 24, "ChatOption": 24, "ChatJump": 28,
}

var dark: bool
## Every target a finger's 44 units (brickworks_*_touch.tres).
var touch: bool = false
var theme := Theme.new()
var fonts: Dictionary
var _named: Dictionary = {}


## The theme for [param is_dark], its type set in [param font_set]
## ({"text", "medium", "strong", "oblique"}: FontVariation each); every
## target a finger's when [param is_touch].
static func build(is_dark: bool, font_set: Dictionary, is_touch: bool = false) -> Theme:
	var builder := BwThemeBuilder.new()
	builder.dark = is_dark
	builder.touch = is_touch
	builder.fonts = font_set
	builder._make()
	return builder.theme


func _make() -> void:
	theme.default_font = fonts["text"]
	theme.default_font_size = BwTokens.size("small")
	theme.default_base_scale = 1.0
	for role: String in ROLES:
		theme.set_type_variation(role, ROLES[role])
	for role: String in HELPERS:
		theme.set_type_variation(role, HELPERS[role])
	_icons()
	_surfaces()
	_words()
	_buttons()
	_fields()
	_menus()
	_layout()
	_studio()
	_frame()
	_chat()
	_engine_types()
	_lists()
	_tabs()
	_engine_more()
	if touch:
		_touch_sizes()


## A picture of BwIcons in [param colour]: for a control that draws its
## pictures as they are (a tree's arrows, a tab's close).
func _tinted(id: String, icon: String, colour: String) -> DPITexture:
	return _picture(id, ICONS[icon], {Color.WHITE: _c(colour)})


## The touch themes: every target padded to a finger's 44 units, rows of
## menus, trees and lists as tall, scroll bars and a slider's knob larger.
func _touch_sizes() -> void:
	var done: Dictionary = {}
	for type: String in DESK_HEIGHT:
		# To a finger's 44 exactly, as much more above as below: each desk
		# height is its words' line and its room to the unit's fraction
		# ([method _pad]). It was a unit spare each side, 46 (lookrules).
		var extra: float = (BwTokens.CONTROL_TOUCH - float(DESK_HEIGHT[type])) / 2.0
		# A field lays out an empty line at the font's 15.98, not 16: the 0.02
		# more each side, or an empty field is 43.98 (app_theme_probe).
		if type in ["Field", "FieldHover", "FieldInvalid", "FieldSpinText", "LineEdit"]:
			extra += (16.0 - (fonts["text"] as Font).get_height(BwTokens.size("small"))) / 2.0
		if extra <= 0.0:
			continue
		for item: String in theme.get_stylebox_list(type):
			if item.contains("focus"):
				continue
			var box := theme.get_stylebox(item, type) as StyleBoxFlat
			if box == null or done.has(box.get_instance_id()):
				continue
			done[box.get_instance_id()] = true
			box.content_margin_top += extra
			box.content_margin_bottom += extra
	for type: String in ["Menu", "PopupMenu"]:
		theme.set_constant("v_separation", type, 28)
	theme.set_constant("v_separation", "Tree", 28)
	theme.set_constant("v_separation", "ItemList", 28)
	# Under a finger a bar only says there is more, as a phone's does: a
	# finger drags the list itself (FlingScroll, TouchSizing). Thinner than a
	# desk's, the track what makes it thick, the grabber filling it; the
	# gutter and the inset are a desk's (scrollgutter: at 10 units it was the
	# widest thing beside a phone's rows, and touched them).
	for type: String in ["VScrollBar", "HScrollBar"]:
		for item: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			var grabber := theme.get_stylebox(item, type) as StyleBoxFlat
			grabber.set_content_margin_all(BAR_TOUCH / 2.0)
		for item: String in ["scroll", "scroll_focus"]:
			var track: StyleBox = theme.get_stylebox(item, type)
			var across: Array = [SIDE_LEFT, SIDE_RIGHT] if type == "VScrollBar" else [SIDE_TOP, SIDE_BOTTOM]
			for side: int in across:
				track.set_content_margin(side, BAR_TOUCH / 2.0)


## The studio's frame and its parts (studioshell, cmdregistry, radialmenu).
func _studio() -> void:
	var r: Dictionary = BwTokens.RADIUS
	var none := Color.TRANSPARENT
	# The slim bar along the top: 44 units with a control of 32 in it.
	var top: StyleBoxFlat = _box("TopBar", _c("bg_soft"), 0, BwTokens.space("s2"), 6)
	top.border_color = _c("line")
	top.border_width_bottom = 1
	theme.set_stylebox("panel", "TopBar", top)
	theme.set_constant("separation", "TopBar", BwTokens.space("s2"))
	# The command registry's toolbar, under it.
	var bar: StyleBoxFlat = _box("Toolbar", _c("panel"), 0, BwTokens.space("s2"), 3)
	bar.border_color = _c("line")
	bar.border_width_bottom = 1
	theme.set_stylebox("panel", "Toolbar", bar)
	theme.set_constant("separation", "Toolbar", 4)
	# A document's tab: words only at rest, the panel's ground and the
	# accent's line along its foot when it is the one shown (pressed), its
	# ring inside as tabs stand edge to edge. Its pictures: the dot that says
	# it has changes not saved, and its close.
	var r1: int = r["r1"]
	var tab_on: StyleBoxFlat = _box("DocTab_pressed", _c("panel"), r1, 12, 6)
	tab_on.corner_radius_bottom_left = 0
	tab_on.corner_radius_bottom_right = 0
	tab_on.border_color = _c("accent_edge")
	tab_on.border_width_bottom = 2
	_button("DocTab", {
		"normal": _box("DocTab_normal", none, r1, 12, 6),
		"hover": _box("DocTab_hover", _c("line"), r1, 12, 6),
		"pressed": tab_on,
		"disabled": _box("DocTab_disabled", none, r1, 12, 6),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "medium", "small", true)
	theme.set_icon("dirty", "DocTab", theme.get_icon("dot", "BwIcons"))
	theme.set_icon("close", "DocTab", theme.get_icon("close_small", "BwIcons"))
	theme.set_color("dirty_color", "DocTab", _c("accent_edge"))
	theme.set_constant("h_separation", "DocTab", 6)
	# The floating rail of tools on the view, and the bar beside the
	# selection: raised over the model, with the raised shadow.
	theme.set_stylebox("panel", "ToolRail", _box("ToolRail", _c("panel"), r["r3"], 4, 6, _c("line"), 1, "e2"))
	theme.set_constant("separation", "ToolRail", 4)
	theme.set_stylebox("panel", "FloatingBar", _box("FloatingBar", _c("raised"), r["r2"], 4, 4, _c("line"), 1, "e2"))
	theme.set_constant("separation", "FloatingBar", 4)
	# A rail's button: a picture over its word (the rail sets the
	# alignment; under 1280 units it shows the picture alone), chosen as a
	# tool is.
	_button("RailButton", {
		"normal": _box("RailButton_normal", none, r1, 6, 6, none, 1),
		"hover": _box("RailButton_hover", _c("line"), r1, 6, 6, none, 1),
		"pressed": _box("RailButton_pressed", _c("accent_soft"), r1, 6, 6, _c("accent_edge"), 1),
		"disabled": _box("RailButton_disabled", none, r1, 6, 6, none, 1),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "medium", "micro")
	theme.set_constant("h_separation", "RailButton", 2)
	theme.set_constant("icon_max_width", "RailButton", 20)
	# The same where the window is short (under 720 units high): the picture
	# alone, square, the word only its name and tooltip.
	_button("RailButtonCompact", {
		"normal": _box("RailButtonCompact_normal", none, r1, 5, 5, none, 1),
		"hover": _box("RailButtonCompact_hover", _c("line"), r1, 5, 5, none, 1),
		"pressed": _box("RailButtonCompact_pressed", _c("accent_soft"), r1, 5, 5, _c("accent_edge"), 1),
		"disabled": _box("RailButtonCompact_disabled", none, r1, 5, 5, none, 1),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "medium", "micro")
	theme.set_constant("icon_max_width", "RailButtonCompact", 20)
	# The radial menu: drawn by its own code, from these.
	for pair: Array in [["slice", "raised"], ["slice_hover", "accent"], ["ink", "ink"], ["ink_hover", "on_accent"],
			["ink_faint", "ink_faint"], ["edge", "line_strong"], ["hole_edge", "line"], ["shadow", "shadow"],
			["focus", "focus"]]:
		theme.set_color(pair[0], "RadialMenu", _c(pair[1]))
	for pair: Array in [["ring", 88], ["ring_touch", 120], ["hole_least", 36], ["icon", 20]]:
		theme.set_constant(pair[0], "RadialMenu", pair[1])
	_font("RadialMenu", "medium", "small")


## The studio's frame in fixed zones (studio2, docs/STUDIO_LAYOUT.md): every
## size here is the layout's (app bar 44, tool bar 40, a tool a 32 square, the
## status line 28), drawn by the frame's own controls in these roles.
func _frame() -> void:
	var none := Color.TRANSPARENT
	var corner: int = 7
	# The app bar's and the tool bar's ground, a line under each.
	var bar: StyleBoxFlat = _box("FrameBar", _c("panel"), 0, 10, 0)
	bar.border_color = _c("line")
	bar.border_width_bottom = 1
	theme.set_stylebox("panel", "FrameBar", bar)
	# A tool: its picture alone in a 32 square (ToolBar.TOOL, 4 from the
	# bar's edges; toolbar, 12-19), or with its word of 12 beside it for what
	# is made; the one on raised, with the accent's line under it (the tool
	# bar draws the line, in "underline"). It was a picture over its word, 48.
	# The one on keeps the lines' hairline round its raised face: light's
	# raised is the bar's own white, and the tool on was the line alone there.
	_button("FrameTool", {
		"normal": _box("FrameTool_normal", none, corner, 4, 0),
		"hover": _box("FrameTool_hover", _c("panel_hi"), corner, 4, 0),
		"pressed": _box("FrameTool_pressed", _c("raised"), corner, 4, 0, _c("line"), 1),
		"disabled": _box("FrameTool_disabled", none, corner, 4, 0),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, corner, "text", "tiny")
	theme.set_constant("h_separation", "FrameTool", 3)
	theme.set_constant("icon_max_width", "FrameTool", 18)
	theme.set_color("underline", "FrameTool", _c("accent"))
	# Snap and Turn: a field's ground and its hairline, 32 high, its words 12.
	# Its room above and below for its 16 picture (a chevron, BwLineIcons),
	# the tallest it holds: room for its words alone made one with a chevron
	# 33 (the steps' speed, lookrules3).
	var picker: float = (float(BwTokens.HEIGHTS["md"]) - 16.0) / 2.0
	_button("FramePicker", {
		"normal": _box("FramePicker_normal", _c("panel_hi"), corner, 9, picker, _c("line"), 1),
		"hover": _box("FramePicker_hover", _c("raised"), corner, 9, picker, _c("line"), 1),
		"pressed": _box("FramePicker_pressed", _c("raised"), corner, 9, picker, _c("accent_edge"), 1),
		"disabled": _box("FramePicker_disabled", none, corner, 9, picker, _c("line"), 1),
	}, {"normal": "ink", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, corner, "medium", "tiny")
	theme.set_constant("icon_max_width", "FramePicker", 16)
	# The side panels: the bars' ground, a line on the model's side.
	var left: StyleBoxFlat = _box("FrameLeft", _c("panel"), 0, 0, 0)
	left.border_color = _c("line")
	left.border_width_right = 1
	theme.set_stylebox("panel", "FrameLeft", left)
	var right: StyleBoxFlat = _box("FrameRight", _c("panel"), 0, 0, 0)
	right.border_color = _c("line")
	right.border_width_left = 1
	theme.set_stylebox("panel", "FrameRight", right)
	# A side panel folded is its rail on the same ground (panelfold, FoldRail):
	# this wide, its tabs' pictures down it as icon buttons.
	for side: String in ["FrameLeft", "FrameRight"]:
		theme.set_constant("rail_width", side, 40)
	# A side panel's tab: its words alone, the one shown with the accent's
	# line along its foot.
	var tab_on: StyleBoxFlat = _box("PanelTab_pressed", none, 0, 0, _pad("lg", "small"))
	tab_on.border_color = _c("accent")
	tab_on.border_width_bottom = 2
	var tab: Dictionary = {}
	for state: String in ["normal", "hover", "disabled"]:
		var box: StyleBoxFlat = _box("PanelTab_" + state, none, 0, 0, _pad("lg", "small"))
		tab[state] = box
	tab["pressed"] = tab_on
	_button("PanelTab", tab, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"},
		0, "medium", "small", true)
	_label("PanelTitle", "ink", "strong", "small")
	_label("PanelNote", "ink_faint", "text", "tiny")
	# The line along the window's foot: 28 high, its words 12.
	var status: StyleBoxFlat = _box("FrameStatus", _c("panel"), 0, 12, 0)
	status.border_color = _c("line")
	status.border_width_top = 1
	theme.set_stylebox("panel", "FrameStatus", status)
	# The strip above the model, shown while a line is in it: the bars'
	# ground with its line on the model's side and a little room round its
	# lines; a line the raised ground of a card, slim, its words in the ink
	# and its buttons the system's. Each line drew a dark or an amber face of
	# its own and the strip a dark one, so in light a dark bar crossed the
	# top of a light studio (themefaces, 12-09).
	var notices: StyleBoxFlat = _box("FrameNotices", _c("panel"), 0, 10, 6)
	notices.border_color = _c("line")
	notices.border_width_bottom = 1
	theme.set_stylebox("panel", "FrameNotices", notices)
	theme.set_stylebox("panel", "Notice",
		_box("Notice", _c("panel_hi"), BwTokens.radius("r2"), 12, 6, _c("line"), 1))
	# The timeline's zone, under the model (the steps bar; uxaudit C3): the
	# bars' ground with a line on the model's side, edge to edge between the
	# side panels, over their 6-unit grips (SideDock.DockGrip.WIDE). It was a
	# translucent dark of its own with the model showing either side of it.
	var timeline: StyleBoxFlat = _box("FrameTimeline", _c("panel"), 0, 12, 7)
	timeline.border_color = _c("line")
	timeline.border_width_top = 1
	timeline.expand_margin_left = 6
	timeline.expand_margin_right = 6
	theme.set_stylebox("panel", "FrameTimeline", timeline)
	# A side panel's page (the parts browser, the model tree, the steps): on
	# the panel's own ground, edge to edge.
	theme.set_stylebox("panel", "FramePage", _box("FramePage", none, 0, 0, 0))
	# A split's handle (BwSplit): the one line between two regions.
	theme.set_color("line", "SplitHandle", _c("line"))
	theme.set_color("line_hover", "SplitHandle", _c("line_strong"))
	theme.set_color("focus", "SplitHandle", _c("focus"))
	theme.set_constant("reach", "SplitHandle", 10 if touch else 4)
	# Its grip (the lead, 12-09: "nobody will find the split"): a short bar
	# in its middle, always there, in the line role at rest and the faint ink
	# under the pointer, so the line reads as one to take hold of.
	theme.set_stylebox("grip", "SplitHandle", _box("SplitGrip", _c("line_strong"), 2, 0, 0))
	theme.set_stylebox("grip_hover", "SplitHandle", _box("SplitGripHover", _c("ink_faint"), 2, 0, 0))
	theme.set_constant("grip_wide", "SplitHandle", 32 if touch else 24)
	theme.set_constant("grip_tall", "SplitHandle", 4 if touch else 3)
	# A panel of the tool column (FrameLeft's ground): no face of its own,
	# a side panel's room round what it holds and a hairline under it to
	# the next. Each drew a bordered card of its own in a dark of its own.
	var tool: StyleBoxFlat = _box("ToolPanel", none, 0, 14, 12)
	tool.border_color = _c("line")
	tool.border_width_bottom = 1
	# Always in the tools' column, a BwScroll whose bar's kept room and
	# gutter (14 at a desk) stand at its right: that is its right room, or
	# the column grew 14 and the tools lent to the right column ran past the
	# window at 1280 (scrollgutter_probe).
	tool.content_margin_right = 0
	theme.set_stylebox("panel", "ToolPanel", tool)
	# The frame's containers' room, the layout's.
	# Each on the 4-unit grid (lookrules): the tools touch, their fills
	# rounded (2 was off the grid, and 4 ran the bar past 1280).
	for pair: Array in [["FrameColumn", 0], ["FrameRow", 0], ["ToolGroupRow", 0], ["PickerRow", 8],
			["PanelTabRow", 16], ["InspectColumn", 16], ["ActionRow", 8], ["FrameLine", 1], ["FrameLineV", 1]]:
		theme.set_constant("separation", pair[0], pair[1])
	theme.set_constant("h_separation", "FactGrid", 16)
	theme.set_constant("v_separation", "FactGrid", 8)
	for side: String in ["margin_left", "margin_right"]:
		theme.set_constant(side, "ToolGroupPad", 6)
		theme.set_constant(side, "PanelHeadPad", 14)
	for side: String in ["margin_top", "margin_bottom"]:
		theme.set_constant(side, "ToolGroupPad", 0)
		theme.set_constant(side, "PanelHeadPad", 0)
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		theme.set_constant(side, "PanelPad", 14)
		# A panel's room inside a scroller at the panel's edge (BwScroll): the
		# bar's kept room and its gutter are its right margin, so what it
		# holds stands as far from the right as from the left.
		theme.set_constant(side, "PanelPadScrolled", 0 if side == "margin_right" else 14)
	# The inspector's numbers: a number box's words with less room round
	# them, three to a row in the panel's 300 (studioshell's needed 312).
	var number: StyleBoxFlat = _box("InspectNumber_normal", _c("field"), BwTokens.radius("r1"), 6, _pad("sm", "small"),
		_c("line"), 1)
	number.corner_radius_top_right = 0
	number.corner_radius_bottom_right = 0
	number.border_width_right = 0
	theme.set_stylebox("normal", "InspectNumber", number)
	theme.set_stylebox("focus", "InspectNumber", _ring("InspectNumber_focus", BwTokens.radius("r1")))
	theme.set_stylebox("read_only", "InspectNumber", _box("InspectNumber_read_only", none, BwTokens.radius("r1"), 6, _pad("sm", "small"),
		_c("line"), 1))
	_field_colours("InspectNumber")
	theme.set_constant("minimum_character_width", "InspectNumber", 3)
	_axis_fields()


## The assistant's panel (assistantui, 12-25; the owner: "the 'assistant'
## panel is just ugly ui/ux and needs to be fully improved"; the drawn target
## is bench/results/assistantui-2026-12-25/layout.png). The person's words in
## a soft bubble (ChatYou), the assistant's as plain words (ChatText), a run's
## step history folded into one quiet line (ChatFold), a failure in one
## bad_soft card (ChatAlert), and the composer: one rounded field (Composer,
## ComposerFocus while typed in) round a TextEdit with no face of its own
## (ComposerText), its send a pill in the ink (ChatSend: the panel's one way
## on, never a second yellow beside Share), quiet pickers under it
## (ChatOption), and the round "Latest" button over the conversation's foot
## while the reader is scrolled up (ChatJump).
func _chat() -> void:
	var r1: int = BwTokens.radius("r1")
	var r2: int = BwTokens.radius("r2")
	var r3: int = BwTokens.radius("r3")
	var pill: int = BwTokens.radius("pill")
	var none := Color.TRANSPARENT
	# The person's words: raised on the dark panel, the soft ground on the
	# light one (raised is the panel's own white there), no edge.
	var bubble: Color = _c("raised") if dark else _c("bg_soft")
	theme.set_stylebox("panel", "ChatYou", _box("ChatYou", bubble, r3, 12, 8))
	theme.set_stylebox("panel", "ChatAlert", _box("ChatAlert", _c("bad_soft"), r2, 12, 10, _c("line"), 1))
	theme.set_stylebox("panel", "ChatChip", _box("ChatChip", _c("panel_hi"), pill, 10, 0, _c("line"), 1))
	theme.set_stylebox("panel", "Composer", _box("Composer", _c("field"), r3, 8, 6, _c("line"), 1))
	theme.set_stylebox("panel", "ComposerFocus", _box("ComposerFocus", _c("field"), r3, 8, 6, _c("focus"), 1))
	for state: String in ["normal", "read_only"]:
		var bare: StyleBoxEmpty = _empty("ComposerText_" + state)
		bare.content_margin_left = 4
		bare.content_margin_right = 4
		bare.content_margin_top = 4
		bare.content_margin_bottom = 4
		theme.set_stylebox(state, "ComposerText", bare)
	# Its focus is the field round it (ComposerFocus): a box that draws
	# nothing, but not an empty one, which FocusGuard takes for a control with
	# no ring of its own and rings again inside the field (the web walk).
	theme.set_stylebox("focus", "ComposerText", _box("ComposerText_focus", Color.TRANSPARENT, 0, 4, 4))
	theme.set_color("font_color", "ComposerText", _c("ink"))
	theme.set_color("font_placeholder_color", "ComposerText", _c("ink_faint"))
	theme.set_color("font_readonly_color", "ComposerText", _c("ink_faint"))
	theme.set_color("selection_color", "ComposerText", Color(_c("focus"), 0.35))
	theme.set_color("caret_color", "ComposerText", _c("ink"))
	theme.set_color("background_color", "ComposerText", none)
	theme.set_constant("line_spacing", "ComposerText", 4)
	_font("ComposerText", "text", "small")
	_label("ChatText", "ink", "text", "small")
	theme.set_constant("line_spacing", "ChatText", 4)
	_label("ChatSoft", "ink_soft", "text", "small")
	theme.set_constant("line_spacing", "ChatSoft", 3)
	_label("ChatTitle", "ink", "strong", "h3")
	_label("ChatChipText", "ink_soft", "medium", "tiny")
	theme.set_constant("separation", "ChatLog", BwTokens.space("s4"))
	theme.set_constant("separation", "ChatColumn", BwTokens.space("s3"))
	theme.set_stylebox("panel", "ChatTurn", _empty("ChatTurn"))
	theme.set_constant("separation", "ChatRun", BwTokens.space("s1"))
	theme.set_constant("separation", "ChatRow", BwTokens.space("s2"))
	# The send: a pill filled in the ink, its words the panel's; empty when
	# there is nothing to send. 28 high, as a chip row's buttons.
	var send: float = _pad("sm", "small")
	_button("ChatSend", {
		"normal": _box("ChatSend_normal", _c("ink"), pill, 12, send),
		"hover": _box("ChatSend_hover", _c("ink_soft"), pill, 12, send),
		"pressed": _box("ChatSend_pressed", _c("ink_faint"), pill, 12, send),
		"disabled": _box("ChatSend_disabled", _c("panel_hi"), pill, 12, send, _c("line"), 1),
	}, {"normal": "panel", "hover": "panel", "pressed": "panel", "disabled": "ink_faint"}, 14)
	theme.set_constant("icon_max_width", "ChatSend", 16)
	# A run's folded steps, and a quiet row like it: words only, faint, a
	# chevron before them; the line's fill under the pointer.
	var fold: float = _pad("xs", "tiny")
	_button("ChatFold", {
		"normal": _box("ChatFold_normal", none, r1, 4, fold),
		"hover": _box("ChatFold_hover", _c("line"), r1, 4, fold),
		"pressed": _box("ChatFold_pressed", _c("line_strong"), r1, 4, fold),
		"disabled": _box("ChatFold_disabled", none, r1, 4, fold),
	}, {"normal": "ink_faint", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "medium", "tiny")
	theme.set_constant("icon_max_width", "ChatFold", 14)
	theme.set_constant("h_separation", "ChatFold", 4)
	# The model and effort under the composer: a choice in words alone, its
	# chevron beside them, until the pointer is on it.
	_button("ChatOption", {
		"normal": _box("ChatOption_normal", none, r1, 6, fold),
		"hover": _box("ChatOption_hover", _c("line"), r1, 6, fold),
		"pressed": _box("ChatOption_pressed", _c("line_strong"), r1, 6, fold),
		"disabled": _box("ChatOption_disabled", none, r1, 6, fold),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "medium", "tiny")
	theme.set_constant("modulate_arrow", "ChatOption", 1)
	theme.set_constant("arrow_margin", "ChatOption", 4)
	theme.set_icon("arrow", "ChatOption", theme.get_icon("chevron_down", "BwIcons"))
	# Latest: round, raised over the conversation's foot.
	var jump: float = _pad("sm", "tiny")
	_button("ChatJump", {
		"normal": _box("ChatJump_normal", _c("raised"), pill, 12, jump, _c("line"), 1, "e2"),
		"hover": _box("ChatJump_hover", _c("panel_hi"), pill, 12, jump, _c("line"), 1, "e2"),
		"pressed": _box("ChatJump_pressed", _c("bg_soft"), pill, 12, jump, _c("line"), 1),
		"disabled": _box("ChatJump_disabled", none, pill, 12, jump, _c("line"), 1),
	}, {"normal": "ink", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, 14, "medium", "tiny")


## The inspector's Position and Rotation fields and its Step's stepper
## (studio3, desk.png): a box of the field's ground and edge, 30 high, the
## axis's letter muted at its left, the number right-aligned at its right and
## no spinner's arrows; focused, its edge the focus colour. The stepper is one
## such box, − and + its two ends.
func _axis_fields() -> void:
	var r1: int = BwTokens.radius("r1")
	var none := Color.TRANSPARENT
	theme.set_stylebox("panel", "AxisField", _box("AxisField", _c("field"), r1, 9, 0, _c("line"), 1))
	theme.set_stylebox("panel", "AxisFieldFocus", _box("AxisFieldFocus", _c("field"), r1, 9, 0, _c("focus"), 1))
	_label("AxisLetter", "ink_faint", "medium", "tiny")
	var flat: StyleBoxFlat = _box("AxisNumber_normal", none, 0, 0, 6)
	for state: String in ["normal", "focus", "read_only"]:
		theme.set_stylebox(state, "AxisNumber", flat if state == "normal" else _empty("AxisNumber_" + state))
	_field_colours("AxisNumber")
	theme.set_constant("minimum_character_width", "AxisNumber", 2)
	# No arrows: none drawn and no room kept for them.
	var nothing: DPITexture = _picture("icon_nothing",
		"""<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1"></svg>""")
	for half: String in ["up", "down"]:
		for state: String in ["", "_hover", "_pressed", "_disabled"]:
			theme.set_icon(half + state, "AxisSpin", nothing)
			theme.set_stylebox("%s_background%s" % [half, "_hovered" if state == "_hover" else state], "AxisSpin",
				_empty("AxisSpin_%s%s" % [half, state]))
	theme.set_icon("updown", "AxisSpin", nothing)
	theme.set_stylebox("field_and_buttons_separator", "AxisSpin", _empty("AxisSpin_separator"))
	theme.set_stylebox("up_down_buttons_separator", "AxisSpin", _empty("AxisSpin_updown_separator"))
	for pair: Array in [["field_and_buttons_separation", 0], ["buttons_vertical_separation", 0],
			["buttons_width", 0], ["set_min_buttons_width_from_icons", 0]]:
		theme.set_constant(pair[0], "AxisSpin", pair[1])
	theme.set_stylebox("panel", "Stepper", _box("Stepper", _c("field"), r1, 2, 2, _c("line"), 1))
	_button("StepperButton", {
		"normal": _box("StepperButton_normal", none, r1 - 2, 10, _pad("sm", "body")),
		"hover": _box("StepperButton_hover", _c("line"), r1 - 2, 10, _pad("sm", "body")),
		"pressed": _box("StepperButton_pressed", _c("line_strong"), r1 - 2, 10, _pad("sm", "body")),
		"disabled": _box("StepperButton_disabled", none, r1 - 2, 10, _pad("sm", "body")),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1 - 2, "medium", "body",
		true)
	_label("StepperText", "ink", "medium", "small")
	_app_bar()


## The app bar's own controls (studio3, desk.png), light and dark alike.
func _app_bar() -> void:
	var r1: int = BwTokens.radius("r1")
	var none := Color.TRANSPARENT
	# One side of Simple | Full on its track (SegmentedTrack): the chosen one
	# raised on the panel's ground with the raised shadow, no accent edge.
	_button("AppSegment", {
		"normal": _box("AppSegment_normal", none, r1 - 2, 12, _pad("sm", "small")),
		"hover": _box("AppSegment_hover", _c("line"), r1 - 2, 12, _pad("sm", "small")),
		"pressed": _box("AppSegment_pressed", _c("raised"), r1 - 2, 12, _pad("sm", "small"), _c("line"), 1, "e1"),
		"disabled": _box("AppSegment_disabled", none, r1 - 2, 12, _pad("sm", "small")),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1 - 2, "medium",
		"small", true)
	# The command search: a filled, muted field, its words the faint ink.
	_button("AppSearch", {
		"normal": _box("AppSearch_normal", _c("panel_hi"), r1, 12, 6, _c("line"), 1),
		"hover": _box("AppSearch_hover", _c("raised"), r1, 12, 6, _c("line"), 1),
		"pressed": _box("AppSearch_pressed", _c("raised"), r1, 12, 6, _c("line"), 1),
		"disabled": _box("AppSearch_disabled", _c("panel_hi"), r1, 12, 6, _c("line"), 1),
	}, {"normal": "ink_faint", "hover": "ink_soft", "pressed": "ink_soft", "disabled": "ink_faint"}, r1, "text",
		"small")
	theme.set_constant("h_separation", "AppSearch", 8)
	theme.set_constant("icon_max_width", "AppSearch", 16)
	# Its key, in a chip at its end.
	theme.set_stylebox("panel", "KeyChip", _box("KeyChip", none, 5, 6, 1, _c("line"), 1))
	_label("KeyChipText", "ink_faint", "medium", "tiny")
	# The account: a round avatar, the person's picture in it.
	_button("AppAvatar", {
		"normal": _box("AppAvatar_normal", _c("raised"), 999, 6, 5, _c("line"), 1),
		"hover": _box("AppAvatar_hover", _c("panel_hi"), 999, 6, 5, _c("line"), 1),
		"pressed": _box("AppAvatar_pressed", _c("panel_hi"), 999, 6, 5, _c("accent_edge"), 1),
		"disabled": _box("AppAvatar_disabled", none, 999, 6, 5, _c("line"), 1),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, 999)
	theme.set_constant("icon_max_width", "AppAvatar", 18)


## The room between and around things: each container role's separation,
## the grid's 4 where its step is none (tools in a row), a segmented
## choice's segments touching on their track (lookrules: 2 was off the grid).
func _layout() -> void:
	for type: String in ROOM:
		var step: String = ROOM[type]
		theme.set_constant("separation", type, BwTokens.space(step) if not step.is_empty() else 4)
	theme.set_constant("separation", "SegmentRow", 0)
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		theme.set_constant(side, "DockContent", BwTokens.space("s3"))
	# A row of buttons that flows onto a second line where the room is short
	# (the parts list's head, the Library's shelves and filters; uxaudit):
	# a ButtonRow's room across and down.
	for item: String in ["h_separation", "v_separation"]:
		theme.set_constant(item, "ButtonFlow", BwTokens.space("s2"))
	# A segmented choice's segments that go onto even lines where its track
	# is short (BwSegmented.row_of): touching across as a SegmentRow's, the
	# grid's 4 down.
	theme.set_constant("h_separation", "SegmentFlow", 0)
	theme.set_constant("v_separation", "SegmentFlow", 4)


# -- the parts every role is made of ------------------------------------------


func _c(name: String) -> Color:
	return BwTokens.colour(name, dark)


## The room above and below one line of words of [param size] that makes a
## control [param height] of BwTokens.HEIGHTS tall, the same above as below
## (lookrules: the line of Inter at 12 is 14.75 units, so a chip's room is
## 4.625, not the 5 that made it 25).
func _pad(height: String, size: String, whole: bool = true, weight: String = "medium") -> float:
	# A button takes its words' line whole: Inter at 13 is 15.98 units, laid out as 16.
	# A field ([param whole] false) takes it as it is, in its own weight's line.
	var line: float = (fonts[weight] as Font).get_height(BwTokens.size(size))
	if whole:
		line = ceilf(line)
	return (float(BwTokens.HEIGHTS[height]) - line) / 2.0


## A box: [param ground], corners [param corner], the room inside it
## across and down, an edge, and a shadow of [param elevation].
func _box(id: String, ground: Color, corner: int, across: int, down: float,
		edge: Color = Color.TRANSPARENT, edge_width: int = 0, elevation: String = "e0") -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = ground
	box.set_corner_radius_all(corner)
	box.corner_detail = 8
	box.content_margin_left = across
	box.content_margin_right = across
	box.content_margin_top = down
	box.content_margin_bottom = down
	if edge_width > 0:
		box.border_color = edge
		box.set_border_width_all(edge_width)
	var shadow: Array = BwTokens.ELEVATION[elevation]
	if int(shadow[0]) > 0:
		box.shadow_size = int(shadow[0])
		box.shadow_offset = Vector2(0, float(shadow[1]))
		box.shadow_color = _c(str(shadow[2]))
	return _name(box, id)


## The keyboard's focus: a ring of the focus colour standing outside the
## control by BwTokens.FOCUS_OFFSET, its corners following the control's.
## [param inset] for a row in a list, where the next row is too close: the
## ring is drawn inside instead.
func _ring(id: String, corner: int, inset: bool = false, colour: String = "focus") -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = _c(colour)
	ring.set_border_width_all(BwTokens.FOCUS_WIDTH)
	var out: int = 0 if inset else BwTokens.FOCUS_OFFSET + BwTokens.FOCUS_WIDTH
	ring.set_expand_margin_all(out)
	ring.set_corner_radius_all(corner + out)
	ring.corner_detail = 8
	return _name(ring, id)


func _empty(id: String) -> StyleBoxEmpty:
	return _name(StyleBoxEmpty.new(), id) as StyleBoxEmpty


## [param resource] named [param id] in the file: the same name every build.
func _name(resource: Resource, id: String) -> Resource:
	assert(not _named.has(id), "BwThemeBuilder: %s named twice" % id)
	_named[id] = true
	resource.resource_scene_unique_id = id
	return resource


func _font(type: String, weight: String, size: String) -> void:
	theme.set_font("font", type, fonts[weight])
	theme.set_font_size("font_size", type, BwTokens.size(size))


func _picture(id: String, svg: String, colours: Dictionary = {}) -> DPITexture:
	var picture: DPITexture = DPITexture.create_from_string(svg, 1.0, 1.0, colours)
	return _name(picture, id) as DPITexture


func _icons() -> void:
	for icon: String in ICONS:
		theme.set_icon(icon, "BwIcons", _picture("icon_" + icon, ICONS[icon]))
	# Marks in the theme's colours: the edge of an empty box, the fill of a
	# ticked one and its tick (the accent's ink on the accent's edge colour).
	var marks: Dictionary = {}
	for mark: String in MARKS:
		var colours: Dictionary = {Color(1, 0, 0): _c("ink_soft"), Color(0, 0, 1): _c("accent_edge"),
			Color(0, 1, 0): _c("on_accent") if dark else _c("panel")}
		marks[mark] = _picture("mark_" + mark, MARKS[mark], colours)
	for type: String in ["PopupMenu", "CheckBox"]:
		for mark: String in ["checked", "unchecked", "radio_checked", "radio_unchecked"]:
			theme.set_icon(mark, type, marks[mark])
			theme.set_icon(mark + "_disabled", type, marks[mark])
	for state: String in ["checked", "unchecked"]:
		var picture: DPITexture = marks["switch_on" if state == "checked" else "switch_off"]
		for suffix: String in ["", "_disabled", "_mirrored", "_disabled_mirrored"]:
			theme.set_icon(state + suffix, "CheckButton", picture)
	theme.set_icon("arrow", "OptionButton", theme.get_icon("chevron_down", "BwIcons"))
	# The colour picker's options (beside RGB/HSV and Swatches): the app's
	# white ••• in the flat menu button's muted ink, as every ••• is. The
	# engine's own grey dots, tinted again by the ink, were 2.4:1 (contrast2).
	theme.set_icon("menu_option", "ColorPicker", theme.get_icon("more", "BwIcons"))
	# The line pictures of the menus, the command search and the notices,
	# white: a menu tints each row's picture with its icon_color.
	for icon: String in BwLineIcons.SHAPES:
		theme.set_icon(icon, "BwLineIcons", _picture("line_" + icon, BwLineIcons.svg(icon)))


# -- surfaces: what other things stand on --------------------------------------


func _surfaces() -> void:
	var r: Dictionary = BwTokens.RADIUS
	theme.set_stylebox("panel", "Dock", _box("Dock", _c("panel"), r["r3"], 0, 0, _c("line"), 1))
	var header: StyleBoxFlat = _box("DockHeader", Color.TRANSPARENT, 0, BwTokens.space("s3"), 6)
	header.border_color = _c("line")
	header.border_width_bottom = 1
	theme.set_stylebox("panel", "DockHeader", header)
	theme.set_stylebox("panel", "Card", _box("Card", _c("panel_hi"), r["r2"], 12, 12, _c("line"), 1))
	# A dialog stands on its dim, which already lifts it: the raised shadow
	# (e2), not the toast's 28 units dropped 14, which drew a black wedge
	# under the foot of Settings and Share on the dimmed model (uxaudit4 #5).
	theme.set_stylebox("panel", "Dialog", _box("Dialog", _c("panel"), r["r3"], 20, 20, _c("line"), 1, "e2"))
	# A sheet: the dialog's face from the window's foot, its top corners
	# round and the foot square, a finger's room inside.
	var sheet: StyleBoxFlat = _box("Sheet", _c("panel"), r["r4"], 16, 12, _c("line"), 1, "e3")
	sheet.corner_radius_bottom_left = 0
	sheet.corner_radius_bottom_right = 0
	sheet.border_width_bottom = 0
	sheet.content_margin_bottom = 16
	theme.set_stylebox("panel", "Sheet", sheet)
	theme.set_stylebox("panel", "Popover", _box("Popover", _c("raised"), r["r2"], 12, 12, _c("line"), 1, "e2"))
	theme.set_stylebox("panel", "Toast", _box("Toast", _c("toast"), r["r2"], 16, 6, Color.TRANSPARENT, 0, "e3"))
	theme.set_stylebox("panel", "Tooltip", _box("Tooltip", _c("raised"), r["r1"], 8, 5, _c("line"), 1, "e2"))
	var status: StyleBoxFlat = _box("StatusBar", _c("bg_soft"), 0, BwTokens.space("s3"), 4)
	status.border_color = _c("line")
	status.border_width_top = 1
	theme.set_stylebox("panel", "StatusBar", status)
	theme.set_stylebox("panel", "SegmentedTrack", _box("SegmentedTrack", _c("bg_soft"), r["r2"], 2, 2, _c("line"), 1))
	# A picture's ground inside a dialog (Render's preview, its letterbox
	# round a picture of another shape): the window's soft ground and the
	# one line, no margin. Render drew its own near-black box, which stood
	# as two black bands in the light theme (uxaudit4 #5).
	theme.set_stylebox("panel", "Well", _box("Well", _c("bg_soft"), r["r2"], 0, 0, _c("line"), 1))
	# BwSegmented's chosen one, drawn once under its buttons and slid from
	# one to the next: the Segmented role's chosen look.
	theme.set_stylebox("panel", "SegmentedThumb", _box("SegmentedThumb", _c("panel"), r["r1"], 0, 0,
		_c("accent_edge"), 1, "e1"))
	theme.set_stylebox("panel", "Scrim", _box("Scrim", _c("scrim"), 0, 0, 0))
	theme.set_stylebox("panel", "SheetHandle", _box("SheetHandle", _c("field_edge"), r["pill"], 0, 0))


# -- words ---------------------------------------------------------------------


func _label(type: String, colour: String, weight: String, size: String) -> void:
	theme.set_color("font_color", type, _c(colour))
	_font(type, weight, size)


func _words() -> void:
	_label("Label", "ink", "text", "small")
	_label("DialogTitle", "ink", "strong", "title")
	_label("DialogBody", "ink_soft", "text", "body")
	theme.set_constant("line_spacing", "DialogBody", 4)
	_label("DockTitle", "ink", "strong", "small")
	_label("SectionHeader", "ink_faint", "strong", "tiny")
	_label("FieldLabel", "ink_soft", "medium", "tiny")
	_label("FieldHelp", "ink_faint", "text", "tiny")
	_label("FieldError", "bad", "medium", "tiny")
	_label("NoticeText", "accent_ink", "medium", "tiny")
	_label("ToastText", "on_toast", "medium", "small")
	_label("TooltipText", "ink", "text", "tiny")
	_label("StatusText", "ink_soft", "text", "tiny")
	_label("ToolGroupLabel", "ink_faint", "medium", "micro")
	_label("TooltipLabel", "ink", "text", "tiny")
	theme.set_stylebox("panel", "TooltipPanel", theme.get_stylebox("panel", "Tooltip"))
	theme.set_color("font_color", "LinkButton", _c("focus"))
	for state: String in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "LinkButton", _c("ink"))
	theme.set_stylebox("focus", "LinkButton", _ring("LinkButton_focus", BwTokens.radius("r1")))


# -- buttons -------------------------------------------------------------------


## A pressable role: its boxes for each state ({"normal", "hover",
## "pressed", "disabled"}), the words' colour in each, its corner (for the
## ring) and its type.
func _button(type: String, boxes: Dictionary, ink: Dictionary, corner: int,
		weight: String = "medium", size: String = "small", inset_ring: bool = false, ring: String = "focus") -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		theme.set_stylebox(state, type, boxes[state])
	# The one on under the pointer: its pressed face (lookrules3). Without it
	# the engine's own grey-edged face drew a toggle on under the pointer,
	# and a filled primary with an edge.
	theme.set_stylebox("hover_pressed", type, boxes.get("hover_pressed", boxes["pressed"]))
	theme.set_stylebox("focus", type, _ring(type + "_focus", corner, inset_ring, ring))
	var words: Dictionary = {"font_color": "normal", "font_hover_color": "hover", "font_focus_color": "normal",
		"font_pressed_color": "pressed", "font_hover_pressed_color": "pressed", "font_disabled_color": "disabled",
		"icon_normal_color": "normal", "icon_hover_color": "hover", "icon_focus_color": "normal",
		"icon_pressed_color": "pressed", "icon_hover_pressed_color": "pressed", "icon_disabled_color": "disabled"}
	for item: String in words:
		theme.set_color(item, type, _c(ink[words[item]]))
	theme.set_constant("h_separation", type, 6)
	theme.set_constant("icon_max_width", type, 18)
	_font(type, weight, size)


func _buttons() -> void:
	var r1: int = BwTokens.radius("r1")
	var r2: int = BwTokens.radius("r2")
	var across: int = 14
	var down: int = 8
	var none := Color.TRANSPARENT
	# Primary: the accent, the one way on in a screen.
	_button("PrimaryButton", {
		"normal": _box("PrimaryButton_normal", _c("accent"), r1, across, down, _c("accent_hi"), 0, "e1"),
		"hover": _box("PrimaryButton_hover", _c("accent_hi"), r1, across, down, none, 0, "e1"),
		"pressed": _box("PrimaryButton_pressed", _c("accent_down"), r1, across, down),
		"disabled": _box("PrimaryButton_disabled", _c("panel_hi"), r1, across, down, _c("line"), 1),
	}, {"normal": "on_accent", "hover": "on_accent", "pressed": "on_accent", "disabled": "ink_faint"}, r1)
	# Secondary: on the panel's ground, edged so it is seen to be a button.
	_button("SecondaryButton", {
		"normal": _box("SecondaryButton_normal", _c("panel"), r1, across, down, _c("line"), 1, "e1"),
		"hover": _box("SecondaryButton_hover", _c("panel_hi"), r1, across, down, _c("line"), 1, "e1"),
		"pressed": _box("SecondaryButton_pressed", _c("bg_soft"), r1, across, down, _c("line"), 1),
		"disabled": _box("SecondaryButton_disabled", none, r1, across, down, _c("line"), 1),
	}, {"normal": "ink", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1)
	# Quiet: words only until the pointer is on it.
	_button("QuietButton", {
		"normal": _box("QuietButton_normal", none, r1, 10, down),
		"hover": _box("QuietButton_hover", _c("line"), r1, 10, down),
		"pressed": _box("QuietButton_pressed", _c("line_strong"), r1, 10, down),
		"disabled": _box("QuietButton_disabled", none, r1, 10, down),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1)
	# A quiet button whose words ask to be looked at (NoticeText's ink): the
	# parts list's line of rare lots that opens their swaps.
	_button("NoticeButton", {
		"normal": _box("NoticeButton_normal", none, r1, 10, down),
		"hover": _box("NoticeButton_hover", _c("line"), r1, 10, down),
		"pressed": _box("NoticeButton_pressed", _c("line_strong"), r1, 10, down),
		"disabled": _box("NoticeButton_disabled", none, r1, 10, down),
	}, {"normal": "accent_ink", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "medium", "tiny")
	# Danger: what cannot be taken back, as the site's .cta.danger: the bad
	# colour as words and edge.
	_button("DangerButton", {
		"normal": _box("DangerButton_normal", _c("panel"), r1, across, down, _c("line"), 1, "e1"),
		"hover": _box("DangerButton_hover", _c("bad_soft"), r1, across, down, _c("line"), 1, "e1"),
		"pressed": _box("DangerButton_pressed", _c("bad_soft"), r1, across, down, _c("line"), 1),
		"disabled": _box("DangerButton_disabled", none, r1, across, down, _c("line"), 1),
	}, {"normal": "bad", "hover": "bad", "pressed": "bad", "disabled": "ink_faint"}, r1)
	# A picture alone, square: close, more, a dock's chevron. Its picture 16,
	# 8 above and below: 32, a button's height (lookrules).
	_button("IconButton", {
		"normal": _box("IconButton_normal", none, r1, 7, 8),
		"hover": _box("IconButton_hover", _c("line"), r1, 7, 8),
		"pressed": _box("IconButton_pressed", _c("line_strong"), r1, 7, 8),
		"disabled": _box("IconButton_disabled", none, r1, 7, 8),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1)
	# A tool: like an icon button, and chosen (a toggle that is on) in the
	# accent's tint with its edge.
	_button("ToolButton", {
		"normal": _box("ToolButton_normal", none, r1, 7, 8, none, 1),
		"hover": _box("ToolButton_hover", _c("line"), r1, 7, 8, none, 1),
		"pressed": _box("ToolButton_pressed", _c("accent_soft"), r1, 7, 8, _c("accent_edge"), 1),
		"disabled": _box("ToolButton_disabled", none, r1, 7, 8, none, 1),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1)
	# A chip: a filter or a tag, a pill; on when chosen.
	var pill: int = BwTokens.radius("pill")
	var chip: float = _pad("xs", "tiny")
	_button("Chip", {
		"normal": _box("Chip_normal", _c("bg_soft"), pill, 10, chip, _c("line"), 1),
		"hover": _box("Chip_hover", _c("panel_hi"), pill, 10, chip, _c("line"), 1),
		"pressed": _box("Chip_pressed", _c("accent_soft"), pill, 10, chip, _c("accent_edge"), 1),
		"disabled": _box("Chip_disabled", none, pill, 10, chip, _c("line"), 1),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, 13, "medium", "tiny")
	# The one ask beside the model's name (KeepAsk on the app bar, the phone's
	# top bar): the chosen chip's face, filled in the accent's tint with its
	# edge, at a button's height and in a button's words, so it reads as the
	# one thing to press beside the name, and Share stays the one yellow
	# button. It was a link in the status line's last 15 px (uxaudit15 #1).
	var ask_down: float = _pad("md", "small")
	_button("AskPill", {
		"normal": _box("AskPill_normal", _c("accent_soft"), pill, 14, ask_down, _c("accent_edge"), 1),
		"hover": _box("AskPill_hover", _c("accent_soft"), pill, 14, ask_down, _c("accent"), 1, "e1"),
		"pressed": _box("AskPill_pressed", _c("accent_soft"), pill, 14, ask_down, _c("accent_down"), 1),
		"disabled": _box("AskPill_disabled", none, pill, 14, ask_down, _c("line"), 1),
	}, {"normal": "ink", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, 16, "medium", "small")
	var segment: float = _pad("sm", "small")
	# One of a segmented choice, on its track (SegmentedTrack): the chosen
	# one on the panel's ground with the accent's edge (the site's .segmented).
	_button("Segmented", {
		"normal": _box("Segmented_normal", none, r1, 12, segment, none, 1),
		"hover": _box("Segmented_hover", _c("panel"), r1, 12, segment, none, 1),
		"pressed": _box("Segmented_pressed", _c("panel"), r1, 12, segment, _c("accent_edge"), 1, "e1"),
		"disabled": _box("Segmented_disabled", none, r1, 12, segment, none, 1),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "medium", "small")
	# The same inside BwSegmented, whose thumb draws the chosen one.
	_button("SegmentedInTrack", {
		"normal": _box("SegmentedInTrack_normal", none, r1, 12, segment, none, 1),
		"hover": _box("SegmentedInTrack_hover", none, r1, 12, segment, none, 1),
		"pressed": _box("SegmentedInTrack_pressed", none, r1, 12, segment, none, 1),
		"disabled": _box("SegmentedInTrack_disabled", none, r1, 12, segment, none, 1),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "medium", "small")
	# A row of a list: the whole row is the target; chosen in the accent's
	# tint. Its ring is inside, as rows touch.
	_button("ListRow", {
		"normal": _box("ListRow_normal", none, r1, 10, 6),
		"hover": _box("ListRow_hover", _c("line"), r1, 10, 6),
		"pressed": _box("ListRow_pressed", _c("accent_soft"), r1, 10, 6),
		"disabled": _box("ListRow_disabled", none, r1, 10, 6),
	}, {"normal": "ink", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "text", "small", true)
	# A card that is pressed as a whole: it lifts under the pointer.
	_button("CardButton", {
		"normal": _box("CardButton_normal", _c("panel_hi"), r2, 12, 12, _c("line"), 1),
		"hover": _box("CardButton_hover", _c("panel_hi"), r2, 12, 12, _c("line"), 1, "e2"),
		"pressed": _box("CardButton_pressed", _c("panel"), r2, 12, 12, _c("accent_edge"), 1),
		"disabled": _box("CardButton_disabled", _c("panel"), r2, 12, 12, _c("line"), 1),
	}, {"normal": "ink", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r2, "text", "small")
	var close_down: float = _pad("xs", "small")
	_button("TabClose", {
		"normal": _box("TabClose_normal", none, r1, 4, close_down),
		"hover": _box("TabClose_hover", _c("line"), r1, 4, close_down),
		"pressed": _box("TabClose_pressed", _c("line_strong"), r1, 4, close_down),
		"disabled": _box("TabClose_disabled", none, r1, 4, close_down),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1)
	# The toast's own button (Undo): its colours, its hairline the line role
	# of the theme the toast's ground is (it is inverted), the page's ground
	# as its ring.
	var toast_line: Color = BwTokens.colour("line", not dark)
	_button("ToastAction", {
		"normal": _box("ToastAction_normal", none, r1, 12, _pad("sm", "small"), toast_line, 1),
		"hover": _box("ToastAction_hover", Color(_c("on_toast"), 0.16), r1, 12, _pad("sm", "small"), toast_line, 1),
		"pressed": _box("ToastAction_pressed", Color(_c("on_toast"), 0.28), r1, 12, _pad("sm", "small"), toast_line, 1),
		"disabled": _box("ToastAction_disabled", none, r1, 12, _pad("sm", "small"), toast_line, 1),
	}, {"normal": "on_toast", "hover": "on_toast", "pressed": "on_toast", "disabled": "on_toast"}, r1,
		"strong", "small", false, "on_toast")
	# The engine's own buttons, when the theme is the app's: secondary.
	for type: String in ["Button", "MenuButton"]:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			theme.set_stylebox(state, type, theme.get_stylebox(state, "SecondaryButton"))
		for item: String in theme.get_color_list("SecondaryButton"):
			theme.set_color(item, type, theme.get_color(item, "SecondaryButton"))
		theme.set_font("font", type, fonts["medium"])
	# The engine's flat buttons (a file chooser's up, refresh and hidden-files
	# picture buttons): quiet, 28 on the size scale with their 16 pictures.
	# Undressed they were the engine's 25 (lookrules).
	var flat_down: float = (float(BwTokens.HEIGHTS["sm"]) - 16.0) / 2.0
	for type: String in ["FlatButton", "FlatMenuButton"]:
		theme.set_type_variation(type, "Button" if type == "FlatButton" else "MenuButton")
		_button(type, {
			"normal": _box(type + "_normal", none, r1, 6, flat_down),
			"hover": _box(type + "_hover", _c("line"), r1, 6, flat_down),
			"pressed": _box(type + "_pressed", _c("line_strong"), r1, 6, flat_down),
			"disabled": _box(type + "_disabled", none, r1, 6, flat_down),
		}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1)


# -- fields --------------------------------------------------------------------


func _field_colours(type: String) -> void:
	theme.set_color("font_color", type, _c("ink"))
	theme.set_color("font_placeholder_color", type, _c("ink_faint"))
	theme.set_color("font_uneditable_color", type, _c("ink_faint"))
	theme.set_color("font_selected_color", type, _c("ink"))
	theme.set_color("selection_color", type, Color(_c("focus"), 0.35))
	theme.set_color("caret_color", type, _c("ink"))
	theme.set_color("clear_button_color", type, _c("ink_soft"))
	theme.set_color("clear_button_color_pressed", type, _c("ink"))
	theme.set_constant("caret_width", type, 2)
	_font(type, "text", "small")


func _fields() -> void:
	var r1: int = BwTokens.radius("r1")
	# A field with words lays them out on a whole 16, as a button does: 8 above
	# and below make it 32 (8.01 made the document tab's name 32.02, and its row
	# 33: the app bar 46, fit_check).
	var field: float = _pad("md", "small")
	# Field: the field's fill and its edge, 3:1 on its fill and on every
	# surface (the site's --field-edge); the pointer firms the edge
	# (FieldHover, which BwField sets), a wrong value turns it the bad
	# colour (FieldInvalid), the keyboard rings it.
	var edges: Dictionary = {"Field": "line", "FieldHover": "line", "FieldInvalid": "bad", "LineEdit": "line"}
	for type: String in edges:
		theme.set_stylebox("normal", type, _box(type + "_normal", _c("field"), r1, 10, field, _c(edges[type]), 1))
		# One state at a time: a wrong value typed with the keys in it rings
		# the bad colour alone, never the focus blue round the red edge
		# (uxaudit3 item 7, Save as).
		theme.set_stylebox("focus", type, _ring(type + "_focus", r1, false,
			"bad" if type == "FieldInvalid" else "focus"))
		theme.set_stylebox("read_only", type, _box(type + "_read_only", Color.TRANSPARENT, r1, 10, field, _c("line"), 1))
		# Its clear button the app's one ×, under the words' line: the
		# engine's own, taller than the line, made a field with one 33 (the
		# steps' find, lookrules3).
		theme.set_icon("clear", type, theme.get_icon("close_field", "BwIcons"))
		_field_colours(type)
	# The words of a number box, joined to its buttons on the right.
	var text: StyleBoxFlat = _box("FieldSpinText_normal", _c("field"), r1, 10, field, _c("line"), 1)
	text.corner_radius_top_right = 0
	text.corner_radius_bottom_right = 0
	text.border_width_right = 0
	theme.set_stylebox("normal", "FieldSpinText", text)
	theme.set_stylebox("focus", "FieldSpinText", _ring("FieldSpinText_focus", r1))
	var text_read: StyleBoxFlat = _box("FieldSpinText_read_only", Color.TRANSPARENT, r1, 10, field, _c("line"), 1)
	text_read.corner_radius_top_right = 0
	text_read.corner_radius_bottom_right = 0
	theme.set_stylebox("read_only", "FieldSpinText", text_read)
	_field_colours("FieldSpinText")
	# Its buttons: up and down, one over the other in the field's fill.
	for half: String in ["up", "down"]:
		var looks: Dictionary = {"": _c("field"), "_hovered": _c("panel_hi"), "_pressed": _c("bg_soft"),
			"_disabled": Color.TRANSPARENT}
		for state: String in looks:
			var box: StyleBoxFlat = _box("FieldSpin_%s%s" % [half, state], looks[state], r1, 6, 0,
				_c("line"), 1)
			box.corner_radius_top_left = 0
			box.corner_radius_bottom_left = 0
			if half == "up":
				box.corner_radius_bottom_right = 0
				box.border_width_bottom = 0
			else:
				box.corner_radius_top_right = 0
			theme.set_stylebox("%s_background%s" % [half, state], "FieldSpin", box)
		theme.set_icon(half, "FieldSpin", theme.get_icon("spin_" + half, "BwIcons"))
		for state: String in ["hover", "pressed", "disabled"]:
			theme.set_icon("%s_%s" % [half, state], "FieldSpin", theme.get_icon("spin_" + half, "BwIcons"))
		theme.set_color("%s_icon_modulate" % half, "FieldSpin", _c("ink_soft"))
		theme.set_color("%s_hover_icon_modulate" % half, "FieldSpin", _c("ink"))
		theme.set_color("%s_pressed_icon_modulate" % half, "FieldSpin", _c("ink"))
		theme.set_color("%s_disabled_icon_modulate" % half, "FieldSpin", _c("ink_faint"))
	theme.set_stylebox("field_and_buttons_separator", "FieldSpin", _empty("FieldSpin_separator"))
	theme.set_stylebox("up_down_buttons_separator", "FieldSpin", _empty("FieldSpin_updown_separator"))
	theme.set_constant("field_and_buttons_separation", "FieldSpin", 0)
	theme.set_constant("buttons_vertical_separation", "FieldSpin", 0)
	theme.set_constant("buttons_width", "FieldSpin", 22)
	theme.set_constant("set_min_buttons_width_from_icons", "FieldSpin", 0)
	# A choice from a list, drawn as a field with its chevron.
	_button("FieldOption", {
		"normal": _box("FieldOption_normal", _c("field"), r1, 10, 8, _c("line"), 1),
		"hover": _box("FieldOption_hover", _c("field"), r1, 10, 8, _c("line"), 1),
		"pressed": _box("FieldOption_pressed", _c("field"), r1, 10, 8, _c("accent_edge"), 1),
		"disabled": _box("FieldOption_disabled", Color.TRANSPARENT, r1, 10, 8, _c("line"), 1),
	}, {"normal": "ink", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "text", "small")
	theme.set_constant("modulate_arrow", "FieldOption", 1)
	theme.set_constant("arrow_margin", "FieldOption", 8)
	theme.set_icon("arrow", "FieldOption", theme.get_icon("chevron_down", "BwIcons"))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		theme.set_stylebox(state, "OptionButton", theme.get_stylebox(state, "FieldOption"))
	for item: String in theme.get_color_list("FieldOption"):
		theme.set_color(item, "OptionButton", theme.get_color(item, "FieldOption"))
	theme.set_constant("modulate_arrow", "OptionButton", 1)
	# A drop-down of colours (My collection's loose parts, Find and replace,
	# Brickify's one colour) and a button keyed by a colour (a check's rows):
	# their pictures the colours themselves (ColourFace.MARK), so drawn as
	# they are. In the words' ink, the light theme drew "Red" beside a square
	# of RGB 12, 0, 0 (uxaudit10 #8). The rest of each is its control's.
	for type: String in ["ColourOption", "ColourButton"]:
		for item: String in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color",
				"icon_hover_pressed_color"]:
			theme.set_color(item, type, Color.WHITE)
		theme.set_color("icon_disabled_color", type, Color(1, 1, 1, 0.4))
	for type: String in ["TextEdit"]:
		theme.set_stylebox("normal", type, theme.get_stylebox("normal", "Field"))
		theme.set_stylebox("focus", type, theme.get_stylebox("focus", "Field"))
		theme.set_stylebox("read_only", type, theme.get_stylebox("read_only", "Field"))
		theme.set_color("font_color", type, _c("ink"))
		theme.set_color("font_placeholder_color", type, _c("ink_faint"))
		theme.set_color("font_readonly_color", type, _c("ink_faint"))
		theme.set_color("selection_color", type, Color(_c("focus"), 0.35))
		theme.set_color("caret_color", type, _c("ink"))
		theme.set_color("background_color", type, Color.TRANSPARENT)


# -- menus ---------------------------------------------------------------------


## Every menu's one look (menus2, 12-07; the target is studio2/menu.png): the
## menus along the top, their submenus, the menu on a part or on empty space,
## the pickers and any PopupMenu at all, as the engine's own PopupMenu is the
## same as the Menu role. On the raised ground, rounded 10 with one edge and
## one shadow, 6 units of room round its rows; each row 30 tall, its picture
## in a 16-unit column that stays aligned, its words, and its key at its right
## in the muted colour; the row under the pointer lit by the faint line's fill;
## a hairline between groups. BwMenu dresses a menu the app makes (its least
## width, the pictures' tint).
func _menus() -> void:
	var r1: int = BwTokens.radius("r1")
	for type: String in ["Menu", "PopupMenu"]:
		theme.set_stylebox("panel", type, _box(type + "_panel", _c("raised"), BwTokens.radius("r2"), 6, 6,
			_c("line"), 1, "e3"))
		theme.set_stylebox("hover", type, _box(type + "_hover", _menu_lit(), r1, 10, 0))
		var line: StyleBoxLine = StyleBoxLine.new()
		line.color = _c("line")
		line.thickness = 1
		line.grow_begin = -4
		line.grow_end = -4
		theme.set_stylebox("separator", type, _name(line, type + "_separator"))
		theme.set_stylebox("labeled_separator_left", type, _empty(type + "_labeled_left"))
		theme.set_stylebox("labeled_separator_right", type, _empty(type + "_labeled_right"))
		theme.set_color("font_color", type, _c("ink"))
		theme.set_color("font_hover_color", type, _c("ink"))
		# A row's key and a greyed row in the muted ink: ink_faint, the
		# target's, is 3.8:1 on the lit row, and every state of a row reads
		# 4.5:1 or better (keysheet_probe).
		theme.set_color("font_disabled_color", type, _c("ink_soft"))
		theme.set_color("font_accelerator_color", type, _c("ink_soft"))
		theme.set_color("font_separator_color", type, _c("ink_faint"))
		# The rows' pictures, and the chevron of a row with a submenu.
		theme.set_color("icon_color", type, _c("ink_soft"))
		# A row is its words' line and this: 30 units (menus2_probe reads the
		# pitch off a 1440 x 900 window, a unit a pixel since the frame).
		theme.set_constant("v_separation", type, MENU_ROW - MENU_LINE)
		theme.set_constant("h_separation", type, 10)
		theme.set_constant("item_start_padding", type, 10)
		theme.set_constant("item_end_padding", type, 10)
		theme.set_constant("icon_max_width", type, 16)
		# Read by BwMenu: no menu is narrower than this.
		theme.set_constant("min_width", type, 300)
		_font(type, "text", "small")
		theme.set_font("font_separator", type, fonts["strong"])
		theme.set_font_size("font_separator_size", type, BwTokens.size("tiny"))
	theme.set_icon("submenu", "PopupMenu", _tinted("Menu_submenu", "chevron_right", "ink_faint"))
	theme.set_icon("submenu_mirrored", "PopupMenu", _tinted("Menu_submenu_mirrored", "chevron_left", "ink_faint"))
	# A menu's title on the app bar: muted words, the raised fill under the
	# pointer and while its menu is open.
	var none := Color.TRANSPARENT
	_button("MenuBarButton", {
		"normal": _box("MenuBarButton_normal", none, r1, 9, 6),
		"hover": _box("MenuBarButton_hover", _c("line"), r1, 9, 6),
		"pressed": _box("MenuBarButton_pressed", _c("line_strong"), r1, 9, 6),
		"disabled": _box("MenuBarButton_disabled", none, r1, 9, 6),
	}, {"normal": "ink_soft", "hover": "ink", "pressed": "ink", "disabled": "ink_faint"}, r1, "text")
	# The command search's rows (CommandPalette): a menu's rows in a list, the
	# lit one the menu's lit row, no box round the keys' row, 30 units each.
	var rows := "PaletteRows"
	theme.set_stylebox("panel", rows, _empty(rows + "_panel"))
	theme.set_stylebox("focus", rows, _empty(rows + "_focus"))
	for state: String in ["selected", "selected_focus", "hovered_selected", "hovered_selected_focus"]:
		theme.set_stylebox(state, rows, _box(rows + "_" + state, _menu_lit(), r1, 10, 0))
	for state: String in ["hovered", "hovered_dimmed", "cursor", "cursor_unfocused"]:
		theme.set_stylebox(state, rows, _empty(rows + "_" + state))
	# A list puts its spacing above a row and below it, round the line of
	# MENU_LINE: 7 and 7 make the menu's 30 (palette_probe reads the rows).
	theme.set_constant("v_separation", rows, (MENU_ROW - MENU_LINE) / 2)
	theme.set_constant("inner_item_margin_top", rows, 0)
	theme.set_constant("inner_item_margin_left", rows, 10)
	theme.set_constant("inner_item_margin_right", rows, 10)
	theme.set_constant("draw_guides", rows, 0)
	for item: String in ["font_color", "font_hovered_color", "font_selected_color", "font_hovered_selected_color"]:
		theme.set_color(item, rows, _c("ink"))
	_font(rows, "text", "small")


## A menu row's height, in units (menu.png), and the engine's line of the
## menus' words in it: Inter at 13 is 16 units high (Font.get_height, 15.98).
## 14 was read off a window drawn at 0.92, where a 32-unit row came out 30
## pixels; at a unit a pixel (main.screen_factor) the rows were 32 and the
## menus 7% taller than menu.png's (redprobes, 12-07).
const MENU_ROW := 30
const MENU_LINE := 16
## A scroll bar's thickness at a desk, and under a finger (BwTokens.SCROLL_BAR).
const BAR := BwTokens.SCROLL_BAR
const BAR_TOUCH := BwTokens.SCROLL_BAR_TOUCH


## A menu's lit row: in dark the faintest lift (menu.png's, one step over the
## menu's ground), so a greyed row's words still read 4.5:1 on it as the
## window draws them (keysheet_probe: 4.3:1 on the faint line's fill); in
## light the faint line, white on the white menu being nothing.
func _menu_lit() -> Color:
	return _c("highlight") if dark else _c("line")


# -- the engine's other controls, once the theme is the app's ------------------


func _engine_types() -> void:
	var r: Dictionary = BwTokens.RADIUS
	theme.set_stylebox("panel", "PanelContainer", _box("PanelContainer", _c("panel"), r["r2"], 0, 0))
	theme.set_stylebox("panel", "Panel", _box("Panel", _c("panel"), r["r2"], 0, 0))
	theme.set_stylebox("panel", "PopupPanel", theme.get_stylebox("panel", "Popover"))
	# The engine's dialogs, as ours look, while they are being moved onto
	# BwDialog: the dialog's face, its title in the title's type.
	# The engine draws a window's frame on the window's own rect grown by the
	# box's expand margins, its title in the band above: with none, a file
	# chooser's title and × stood on the model above a frameless body once
	# this theme became every control's (uxaudit, dialog_look_probe).
	var window: StyleBoxFlat = _box("Window_border", _c("panel"), r["r3"], 12, 36, _c("line"), 1, "e3")
	window.expand_margin_left = 8
	window.expand_margin_right = 8
	window.expand_margin_bottom = 8
	window.expand_margin_top = 36
	theme.set_stylebox("embedded_border", "Window", window)
	theme.set_stylebox("embedded_unfocused_border", "Window", theme.get_stylebox("embedded_border", "Window"))
	theme.set_constant("title_height", "Window", 36)
	theme.set_color("title_color", "Window", _c("ink"))
	theme.set_font("title_font", "Window", fonts["strong"])
	theme.set_font_size("title_font_size", "Window", BwTokens.size("h3"))
	theme.set_icon("close", "Window", theme.get_icon("close", "BwIcons"))
	theme.set_icon("close_pressed", "Window", theme.get_icon("close", "BwIcons"))
	theme.set_stylebox("panel", "AcceptDialog", _box("AcceptDialog", _c("panel"), 0, 16, 16))
	# A bar's thickness is its track's (the engine sizes a ScrollBar by its
	# "scroll" style and its arrows, never by its grabber): an empty track
	# with no room made every bar 0 wide, so a list longer than its room
	# never said so. Render's choices hid Lighting, Lights in the model, the
	# stage, Camera and the moving renders under Background (lostfeat). The
	# grabber fills the track, a pill BAR units thick, and travels
	# SCROLL_INSET short of the scroller's ends: its round end never meets
	# a face's corner or the edge of what it scrolls.
	for type: String in ["VScrollBar", "HScrollBar"]:
		for item: String in ["scroll", "scroll_focus"]:
			var track: StyleBoxEmpty = _empty(type + "_" + item)
			var vertical: bool = type == "VScrollBar"
			var across: Array = [SIDE_LEFT, SIDE_RIGHT] if vertical else [SIDE_TOP, SIDE_BOTTOM]
			var along: Array = [SIDE_TOP, SIDE_BOTTOM] if vertical else [SIDE_LEFT, SIDE_RIGHT]
			for side: int in across:
				track.set_content_margin(side, BAR / 2.0)
			for side: int in along:
				track.set_content_margin(side, BwTokens.SCROLL_INSET)
			theme.set_stylebox(item, type, track)
		theme.set_stylebox("grabber", type, _box(type + "_grabber", _c("line_strong"), r["pill"], 3, 3))
		theme.set_stylebox("grabber_highlight", type, _box(type + "_grabber_highlight", _c("field_edge"), r["pill"], 3, 3))
		theme.set_stylebox("grabber_pressed", type, _box(type + "_grabber_pressed", _c("ink_faint"), r["pill"], 3, 3))
	# What a bar scrolls stops a gutter short of it, always (scrollgutter;
	# the owner, 12-25: a modal's bar "rubs up right against the content").
	# The engine's own was 0: every list, panel and card ran to the track.
	# A scroller that is a face's body lends the bar the face's margin
	# (BwScroll), and widens this gutter to keep the face's own margin.
	theme.set_constant("scrollbar_h_separation", "ScrollContainer", int(BwTokens.SCROLL_GUTTER))
	theme.set_constant("scrollbar_v_separation", "ScrollContainer", int(BwTokens.SCROLL_GUTTER))
	# A tree draws its own bar, its rows the same gutter short of it, the bar
	# the inset in from the tree's edge and ends.
	theme.set_constant("scrollbar_h_separation", "Tree", int(BwTokens.SCROLL_GUTTER))
	theme.set_constant("scrollbar_v_separation", "Tree", int(BwTokens.SCROLL_GUTTER))
	for side: String in ["right", "top", "bottom"]:
		theme.set_constant("scrollbar_margin_" + side, "Tree", int(BwTokens.SCROLL_INSET))
	for type: String in ["HSeparator", "VSeparator"]:
		var line := StyleBoxLine.new()
		line.color = _c("line")
		line.thickness = 1
		line.vertical = type == "VSeparator"
		theme.set_stylebox("separator", type, _name(line, type + "_line"))
		theme.set_constant("separation", type, 9)
	theme.set_stylebox("background", "ProgressBar", _box("ProgressBar_background", _c("bg_soft"), r["pill"], 0, 3,
		_c("line"), 1))
	theme.set_stylebox("fill", "ProgressBar", _box("ProgressBar_fill", _c("accent"), r["pill"], 0, 3))
	theme.set_color("font_color", "ProgressBar", _c("ink"))
	for type: String in ["CheckBox", "CheckButton"]:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			theme.set_stylebox(state, type, _box("%s_%s" % [type, state],
				_c("line") if state.begins_with("hover") else Color.TRANSPARENT, r["r1"], 6, 5 if type == "CheckButton" else 6))
		theme.set_stylebox("focus", type, _ring(type + "_focus", r["r1"]))
		for item: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color",
				"font_focus_color"]:
			theme.set_color(item, type, _c("ink"))
		theme.set_color("font_disabled_color", type, _c("ink_faint"))
		theme.set_constant("h_separation", type, 8)
		_font(type, "text", "small")
	# A setting's switch (SettingSwitch): a CheckButton with no room across
	# and no ground under the pointer, so in a Settings page its words start
	# where a row's label does and its switch ends where a row's field does
	# (the CheckButton's 6 either side stood them 6 in). Its colours, marks
	# and type the CheckButton's.
	var flush: StyleBoxFlat = _box("SettingSwitch", Color.TRANSPARENT, r["r1"], 0, 5)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, "SettingSwitch", flush)
	theme.set_stylebox("focus", "SettingSwitch", _ring("SettingSwitch_focus", r["r1"]))


# -- lists and trees (the model tree, the parts list) ---------------------------


func _lists() -> void:
	var r1: int = BwTokens.radius("r1")
	var none := Color.TRANSPARENT
	# A row chosen in the accent's tint, edged when the list has the keys;
	# under the pointer the faint line; the keys' place an edge alone.
	var looks: Dictionary = {
		"panel": [none, none, 0], "hovered": [_c("line"), none, 0], "hovered_dimmed": [_c("line"), none, 0],
		"selected": [_c("accent_soft"), none, 0], "hovered_selected": [_c("accent_soft"), none, 0],
		"selected_focus": [_c("accent_soft"), _c("accent_edge"), 1],
		"hovered_selected_focus": [_c("accent_soft"), _c("accent_edge"), 1],
		"cursor": [none, _c("line"), 1], "button_hover": [_c("line"), none, 0],
		"button_pressed": [_c("line_strong"), none, 0], "custom_button": [none, none, 0],
		"custom_button_hover": [_c("line"), none, 0], "custom_button_pressed": [_c("line_strong"), none, 0],
		"title_button_normal": [_c("panel_hi"), _c("line"), 1], "title_button_hover": [_c("panel"), _c("line"), 1],
		"title_button_pressed": [_c("bg_soft"), _c("line"), 1],
	}
	for type: String in ["Tree", "ItemList"]:
		for item: String in looks:
			# A list has no buttons in its rows, no titles and no dimmed rows.
			if type == "ItemList" and (item.begins_with("custom") or item.begins_with("title") \
					or item == "hovered_dimmed" or item.begins_with("button")):
				continue
			var look: Array = looks[item]
			theme.set_stylebox(item, type, _box("%s_%s" % [type, item], look[0], r1, 4 if item == "panel" else 6,
				4 if item == "panel" else 2, look[1], int(look[2])))
		theme.set_stylebox("cursor_unfocused", type, _empty(type + "_cursor_unfocused"))
		theme.set_stylebox("focus", type, _ring(type + "_focus", r1, true))
		for item: String in ["font_color", "font_hovered_color", "font_selected_color", "font_hovered_selected_color"]:
			theme.set_color(item, type, _c("ink"))
		theme.set_color("guide_color", type, _c("line"))
		theme.set_constant("h_separation", type, 6)
		theme.set_constant("v_separation", type, 8)
		_font(type, "text", "small")
	theme.set_color("font_disabled_color", "Tree", _c("ink_faint"))
	theme.set_color("font_hovered_dimmed_color", "Tree", _c("ink_soft"))
	theme.set_color("title_button_color", "Tree", _c("ink"))
	theme.set_color("relationship_line_color", "Tree", _c("line_strong"))
	theme.set_color("parent_hl_line_color", "Tree", _c("field_edge"))
	theme.set_color("children_hl_line_color", "Tree", _c("line_strong"))
	theme.set_color("drop_position_color", "Tree", _c("focus"))
	theme.set_color("custom_button_font_highlight", "Tree", _c("ink"))
	theme.set_constant("item_margin", "Tree", 14)
	theme.set_constant("inner_item_margin_left", "Tree", 4)
	theme.set_constant("inner_item_margin_right", "Tree", 4)
	theme.set_constant("draw_guides", "Tree", 0)
	theme.set_constant("draw_relationship_lines", "Tree", 0)
	theme.set_constant("icon_max_width", "Tree", 16)
	theme.set_constant("icon_margin", "ItemList", 6)
	# The tree draws its arrows as they are: in the theme's own colour.
	theme.set_icon("arrow", "Tree", _tinted("Tree_arrow", "chevron_down", "ink_soft"))
	theme.set_icon("arrow_collapsed", "Tree", _tinted("Tree_arrow_collapsed", "chevron_right", "ink_soft"))
	theme.set_icon("arrow_collapsed_mirrored", "Tree", _tinted("Tree_arrow_collapsed_mirrored", "chevron_left", "ink_soft"))
	theme.set_icon("select_arrow", "Tree", _tinted("Tree_select_arrow", "chevron_down", "ink_soft"))
	for mark: String in ["checked", "unchecked"]:
		theme.set_icon(mark, "Tree", theme.get_icon(mark, "CheckBox"))
		theme.set_icon(mark + "_disabled", "Tree", theme.get_icon(mark, "CheckBox"))


# -- tabs ------------------------------------------------------------------------


func _tabs() -> void:
	var r1: int = BwTokens.radius("r1")
	var none := Color.TRANSPARENT
	for type: String in ["TabBar", "TabContainer"]:
		var chosen: StyleBoxFlat = _box(type + "_tab_selected", _c("panel"), r1, 12, 6)
		chosen.corner_radius_bottom_left = 0
		chosen.corner_radius_bottom_right = 0
		chosen.border_color = _c("accent_edge")
		chosen.border_width_bottom = 2
		theme.set_stylebox("tab_selected", type, chosen)
		theme.set_stylebox("tab_unselected", type, _box(type + "_tab_unselected", none, r1, 12, 6))
		theme.set_stylebox("tab_hovered", type, _box(type + "_tab_hovered", _c("line"), r1, 12, 6))
		theme.set_stylebox("tab_disabled", type, _box(type + "_tab_disabled", none, r1, 12, 6))
		theme.set_stylebox("tab_focus", type, _ring(type + "_tab_focus", r1, true))
		theme.set_color("font_selected_color", type, _c("ink"))
		theme.set_color("font_hovered_color", type, _c("ink"))
		theme.set_color("font_unselected_color", type, _c("ink_soft"))
		theme.set_color("font_disabled_color", type, _c("ink_faint"))
		theme.set_color("drop_mark_color", type, _c("accent_edge"))
		theme.set_color("icon_selected_color", type, _c("ink"))
		theme.set_color("icon_hovered_color", type, _c("ink"))
		theme.set_color("icon_unselected_color", type, _c("ink_soft"))
		theme.set_color("icon_disabled_color", type, _c("ink_faint"))
		theme.set_icon("increment", type, _tinted(type + "_increment", "chevron_right", "ink_soft"))
		theme.set_icon("increment_highlight", type, _tinted(type + "_increment_lit", "chevron_right", "ink"))
		theme.set_icon("decrement", type, _tinted(type + "_decrement", "chevron_left", "ink_soft"))
		theme.set_icon("decrement_highlight", type, _tinted(type + "_decrement_lit", "chevron_left", "ink"))
		_font(type, "medium", "small")
	theme.set_stylebox("button_pressed", "TabBar", _box("TabBar_button_pressed", _c("line_strong"), r1, 4, 4))
	theme.set_stylebox("button_highlight", "TabBar", _box("TabBar_button_highlight", _c("line"), r1, 4, 4))
	theme.set_icon("close", "TabBar", _tinted("TabBar_close", "close_small", "ink_soft"))
	theme.set_constant("h_separation", "TabBar", 6)
	var page: StyleBoxFlat = _box("TabContainer_panel", _c("panel"), BwTokens.radius("r2"), 12, 12, _c("line"), 1)
	page.corner_radius_top_left = 0
	theme.set_stylebox("panel", "TabContainer", page)
	theme.set_stylebox("tabbar_background", "TabContainer", _empty("TabContainer_tabbar_background"))
	theme.set_icon("menu", "TabContainer", _tinted("TabContainer_menu", "more", "ink_soft"))
	theme.set_icon("menu_highlight", "TabContainer", _tinted("TabContainer_menu_lit", "more", "ink"))
	theme.set_constant("side_margin", "TabContainer", 0)


# -- words at length, sliders, the file chooser ----------------------------------


func _engine_more() -> void:
	var r: Dictionary = BwTokens.RADIUS
	# Words at length (a chat, a page of help): the words' type, its strong
	# weight for bold, slanted for emphasis.
	theme.set_color("default_color", "RichTextLabel", _c("ink"))
	theme.set_color("font_selected_color", "RichTextLabel", _c("ink"))
	theme.set_color("selection_color", "RichTextLabel", Color(_c("focus"), 0.35))
	theme.set_color("table_border", "RichTextLabel", _c("line"))
	theme.set_color("table_odd_row_bg", "RichTextLabel", Color.TRANSPARENT)
	theme.set_color("table_even_row_bg", "RichTextLabel", _c("line"))
	theme.set_stylebox("normal", "RichTextLabel", _empty("RichTextLabel_normal"))
	theme.set_stylebox("focus", "RichTextLabel", _ring("RichTextLabel_focus", r["r1"], true))
	theme.set_font("normal_font", "RichTextLabel", fonts["text"])
	theme.set_font("bold_font", "RichTextLabel", fonts["strong"])
	theme.set_font("italics_font", "RichTextLabel", fonts["oblique"])
	theme.set_font("bold_italics_font", "RichTextLabel", fonts["strong"])
	for item: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		theme.set_font_size(item, "RichTextLabel", BwTokens.size("small"))
	theme.set_constant("line_separation", "RichTextLabel", 3)
	# A slider: a thin track, the part up to the knob in the accent, a knob
	# on the panel's ground with the field's edge, the accent's edge under
	# the pointer.
	var knob := """<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><circle cx="8" cy="8" r="6.5" fill="#0000ff" stroke="#ff0000" stroke-width="1.5"/></svg>"""
	var scale: float = 1.5 if touch else 1.0
	var knobs: Dictionary = {"grabber": "field_edge", "grabber_highlight": "accent_edge", "grabber_disabled": "line_strong"}
	for type: String in ["HSlider", "VSlider"]:
		var across: bool = type == "HSlider"
		var track: StyleBoxFlat = _box(type + "_slider", _c("line_strong"), r["pill"], 0 if across else 2, 2 if across else 0)
		theme.set_stylebox("slider", type, track)
		theme.set_stylebox("grabber_area", type, _box(type + "_grabber_area", _c("accent_edge"), r["pill"],
			0 if across else 2, 2 if across else 0))
		theme.set_stylebox("grabber_area_highlight", type, _box(type + "_grabber_area_highlight", _c("accent"),
			r["pill"], 0 if across else 2, 2 if across else 0))
		for item: String in knobs:
			var drawn: DPITexture = DPITexture.create_from_string(knob, scale, 1.0,
				{Color(0, 0, 1): _c("panel"), Color(1, 0, 0): _c(knobs[item])})
			theme.set_icon(item, type, _name(drawn, "%s_%s" % [type, item]) as DPITexture)
		theme.set_constant("center_grabber", type, 0)
	# The file chooser (Open, Save as, a picture): its own parts are the
	# engine's controls, styled above; its pictures take these colours.
	theme.set_color("folder_icon_color", "FileDialog", _c("accent_edge"))
	theme.set_color("file_icon_color", "FileDialog", _c("ink_soft"))
	theme.set_color("file_disabled_color", "FileDialog", _c("ink_faint"))
