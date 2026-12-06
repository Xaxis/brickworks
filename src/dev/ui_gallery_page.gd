## Every role and component of the app's design system (ui/theme,
## ui/components) in every state, in one theme: what the lead and the
## owner look at to judge it, and what ui_gallery_probe takes pictures of.
##
##   godot --path . src/dev/ui_gallery.tscn        the page, Light | Dark at its top
##   tools/probe.sh ui_gallery_probe               pictures of it at three sizes, both themes
##
## Two pages. "states": each role drawn in each of its states side by side
## (rest, hover, pressed, focus, disabled) as the theme draws it, by the
## theme's own boxes and colours (StateSample: the engine has no way to
## hold a button under a pointer that is not there), then the components
## themselves, live. "overlay": a studio's frame (toolbar, docks, status
## line) with a dialog over it (a sheet on a phone), a popover and a toast,
## as a person meets them.
extends Control

const STATES: Array[String] = ["normal", "hover", "pressed", "focus", "disabled"]
const STATE_WORDS: Dictionary = {"normal": "Rest", "hover": "Hover", "pressed": "Pressed / on",
	"focus": "Focus", "disabled": "Disabled"}
const BUTTON_ROLES: Array[String] = ["PrimaryButton", "SecondaryButton", "QuietButton", "DangerButton",
	"ToolButton", "IconButton", "Chip", "Segmented", "ListRow", "CardButton", "FieldOption", "DocTab", "RailButton"]

@export var dark: bool = true
@export_enum("states", "overlay") var page: String = "states"
## Set by a standalone run: a Light | Dark choice at the top.
@export var switchable: bool = true

var _scroll: ScrollContainer
var _bar: BwToolbar


func _ready() -> void:
	build()


## The page again, for [member dark] and [member page].
func build() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	theme = BwTheme.theme(dark)
	BwTheme.dark = dark
	var ground := Panel.new()
	ground.theme_type_variation = &"Scrim"
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	ground.add_theme_stylebox_override(&"panel", _ground_box())
	if page == "overlay":
		_overlay()
	else:
		_states()


## The page's ground: the theme's own bg (a gallery, not the app: the one
## box here not from a role, so the page reads as the window it stands for).
func _ground_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = BwTokens.colour("bg", dark)
	return box


# -- the states page -----------------------------------------------------------


func _states() -> void:
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var margin := MarginContainer.new()
	margin.theme_type_variation = &"DockContent"
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(margin)
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(column)
	var narrow: bool = BwTheme.narrow(get_viewport_rect().size.x) if is_inside_tree() else false

	var head := HBoxContainer.new()
	head.theme_type_variation = &"TitleRow"
	column.add_child(head)
	var title := _label("Brickworks design system — %s" % ("Dark" if dark else "Light"), &"DialogTitle")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	if switchable:
		var which: BwSegmented = BwSegmented.make(["Light", "Dark"], 1 if dark else 0, "Theme")
		which.changed.connect(func(index: int) -> void:
			dark = index == 1
			build.call_deferred())
		head.add_child(which)

	column.add_child(_section("Type: Inter, three weights, drawn as a signed distance field"))
	var type_box := VBoxContainer.new()
	type_box.theme_type_variation = &"FieldColumn"
	column.add_child(type_box)
	for row: Array in [["Display 28, strong", &"DialogTitle", "display"], ["Title 17, strong", &"DialogTitle", "title"],
			["Body 14: a dialog's words read easily at a desk", &"DialogBody", "body"],
			["Small 13: the words of every control", &"Label", "small"],
			["Tiny 12: a label, a section's header", &"FieldLabel", "tiny"],
			["Micro 11: a tool group's name", &"ToolGroupLabel", "micro"]]:
		var sample := _label(str(row[0]), row[1])
		sample.set_meta(&"size", row[2])
		type_box.add_child(sample)
		# The sizes come from the theme's roles, but display has none of its
		# own: the gallery shows the token by a label of that size.
		if str(row[2]) == "display":
			sample.add_theme_font_size_override(&"font_size", BwTokens.size("display"))

	column.add_child(_section("Colours (the site's tokens)"))
	column.add_child(_swatches(narrow))

	column.add_child(_section("Buttons and rows, each state as the theme draws it"))
	column.add_child(_state_grid(narrow))

	column.add_child(_section("Fields: rest, hover, focus, error, read only"))
	column.add_child(_fields(narrow))

	column.add_child(_section("Live: segmented, chips, toolbar with More, dock"))
	column.add_child(_live(narrow))

	column.add_child(_section("Surfaces: card, popover, menu, tooltip, toast, status line, dialog"))
	column.add_child(_surfaces(narrow))

	column.add_child(_section("The studio's frame: top bar and its tabs, toolbar, tool rail, the bar by the selection, the radial menu"))
	column.add_child(_frame_roles(narrow))

	column.add_child(_section("The engine's own controls: a model tree, a parts list, tabs, words at length, a slider, progress, ticks"))
	column.add_child(_engine_controls(narrow))

	column.add_child(_section("Touch (brickworks_*_touch.tres): every target a finger's 44"))
	var touch_row := _flow(12)
	touch_row.theme = BwTheme.theme(dark, true)
	for pair: Array in [["Publish", &"PrimaryButton"], ["Cancel", &"SecondaryButton"], ["Bricks", &"Chip"]]:
		var button := Button.new()
		button.text = pair[0]
		button.theme_type_variation = pair[1]
		touch_row.add_child(button)
	var touch_field := LineEdit.new()
	touch_field.theme_type_variation = &"Field"
	touch_field.placeholder_text = "Search parts"
	touch_field.custom_minimum_size.x = 180
	touch_row.add_child(touch_field)
	touch_row.add_child(BwSegmented.make(["Build", "Paint"], 0, "Mode"))
	var row_button := Button.new()
	row_button.theme_type_variation = &"ListRow"
	row_button.text = "Plate 1 x 6"
	row_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row_button.custom_minimum_size.x = 160
	touch_row.add_child(row_button)
	column.add_child(touch_row)


## The engine's controls under the theme: Tree, ItemList, TabContainer,
## RichTextLabel, HSlider, ProgressBar, CheckBox and CheckButton.
func _engine_controls(narrow: bool) -> Control:
	var flow := _flow(16)
	var tree := Tree.new()
	tree.custom_minimum_size = Vector2(220, 200)
	tree.hide_root = true
	var top: TreeItem = tree.create_item()
	var house: TreeItem = tree.create_item(top)
	house.set_text(0, "House")
	for part: String in ["Walls", "Roof", "Door"]:
		var child: TreeItem = tree.create_item(house)
		child.set_text(0, part)
		if part == "Roof":
			child.select(0)
	var shed: TreeItem = tree.create_item(top)
	shed.set_text(0, "Shed")
	shed.collapsed = true
	tree.create_item(shed).set_text(0, "Floor")
	flow.add_child(tree)
	var list := ItemList.new()
	list.custom_minimum_size = Vector2(180, 200)
	for part: String in ["Brick 2 x 4", "Plate 1 x 6", "Slope 45 2 x 2", "Tile 1 x 2"]:
		list.add_item(part)
	list.select(1)
	flow.add_child(list)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(240 if narrow else 300, 200)
	for page: Array in [["Model", "1,204 parts in 38 steps."], ["Steps", "Step 12 of 38"], ["Notes", ""]]:
		var words := RichTextLabel.new()
		words.name = page[0]
		words.bbcode_enabled = true
		words.fit_content = true
		words.text = "[b]Riverside Mill[/b], a [i]working[/i] water mill. %s" % page[1]
		tabs.add_child(words)
	flow.add_child(tabs)
	var column := VBoxContainer.new()
	column.theme_type_variation = &"FieldColumn"
	column.custom_minimum_size.x = 220
	var slider := HSlider.new()
	slider.value = 40
	slider.accessibility_name = "Zoom"
	column.add_child(_label("Zoom", &"FieldLabel"))
	column.add_child(slider)
	var progress := ProgressBar.new()
	progress.value = 64
	column.add_child(_label("Rendering", &"FieldLabel"))
	column.add_child(progress)
	var tick := CheckBox.new()
	tick.text = "Show the grid"
	tick.button_pressed = true
	column.add_child(tick)
	var switch := CheckButton.new()
	switch.text = "Snap to studs"
	column.add_child(switch)
	flow.add_child(column)
	return flow


## The frame's roles (studioshell, cmdregistry, radialmenu), live.
func _frame_roles(narrow: bool) -> Control:
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	var top := PanelContainer.new()
	top.theme_type_variation = &"TopBar"
	var tabs := HBoxContainer.new()
	tabs.theme_type_variation = &"TopBar"
	for tab: Array in [["Castle.ldr", true, false], ["Mill.ldr", false, true], ["Gate.ldr", false, false]]:
		var button := Button.new()
		button.theme_type_variation = &"DocTab"
		button.text = tab[0]
		button.toggle_mode = true
		button.button_pressed = tab[1]
		var holder := HBoxContainer.new()
		holder.theme_type_variation = &"ToolRow"
		holder.add_child(button)
		if tab[2]:
			# Changes not saved: the tab's dot, in its colour.
			var dot := TextureRect.new()
			dot.texture = BwTheme.theme(dark).get_icon(&"dirty", &"DocTab")
			dot.self_modulate = BwTheme.theme(dark).get_color(&"dirty_color", &"DocTab")
			dot.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			holder.add_child(dot)
		var close := Button.new()
		close.theme_type_variation = &"IconButton"
		close.icon = BwTheme.theme(dark).get_icon(&"close", &"DocTab")
		close.accessibility_name = "Close %s" % tab[0]
		holder.add_child(close)
		tabs.add_child(holder)
	top.add_child(tabs)
	column.add_child(top)
	var bar := PanelContainer.new()
	bar.theme_type_variation = &"Toolbar"
	var bar_row := HBoxContainer.new()
	bar_row.theme_type_variation = &"Toolbar"
	bar_row.add_child(_label("Build", &"SectionHeader"))
	for tool: String in ["build", "move", "rotate", "paint"]:
		var button := Button.new()
		button.theme_type_variation = &"ToolButton"
		button.icon = _tool_icon(tool)
		button.toggle_mode = true
		button.button_pressed = tool == "build"
		button.accessibility_name = tool.capitalize()
		bar_row.add_child(button)
	bar.add_child(bar_row)
	column.add_child(bar)
	var row := _flow(16)
	var rail := PanelContainer.new()
	rail.theme_type_variation = &"ToolRail"
	rail.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var rail_column := VBoxContainer.new()
	rail_column.theme_type_variation = &"ToolRail"
	for tool: Array in [["Place", "build"], ["Move", "move"], ["Turn", "rotate"], ["Paint", "paint"]]:
		var button := Button.new()
		button.theme_type_variation = &"RailButton"
		button.icon = _tool_icon(tool[1])
		button.text = "" if narrow else tool[0]
		button.accessibility_name = tool[0]
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.toggle_mode = true
		button.button_pressed = tool[0] == "Place"
		rail_column.add_child(button)
	rail.add_child(rail_column)
	row.add_child(rail)
	var floating := PanelContainer.new()
	floating.theme_type_variation = &"FloatingBar"
	floating.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var floating_row := HBoxContainer.new()
	floating_row.theme_type_variation = &"FloatingBar"
	for tool: String in ["rotate", "mirror", "paint", "delete"]:
		var button := Button.new()
		button.theme_type_variation = &"IconButton"
		button.icon = _tool_icon(tool)
		button.accessibility_name = tool.capitalize()
		floating_row.add_child(button)
	floating.add_child(floating_row)
	row.add_child(floating)
	var radial := RadialSample.new()
	radial.custom_minimum_size = Vector2(200, 200)
	row.add_child(radial)
	column.add_child(row)
	return column


func _label(words: String, role: StringName) -> Label:
	var made := Label.new()
	made.text = words
	made.theme_type_variation = role
	return made


func _section(words: String) -> Control:
	var made := _label(words, &"SectionHeader")
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return made


func _flow(gap: int = 8) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", gap)
	flow.add_theme_constant_override(&"v_separation", gap)
	return flow


func _swatches(narrow: bool) -> Control:
	var flow := _flow()
	for name: String in ["bg", "bg_soft", "panel", "panel_hi", "raised", "ink", "ink_soft", "ink_faint", "accent",
			"accent_edge", "accent_ink", "focus", "bad", "good", "field_edge"]:
		var chip := Swatch.new()
		chip.colour_name = name
		chip.dark = dark
		chip.custom_minimum_size = Vector2(88 if narrow else 112, 52)
		flow.add_child(chip)
	return flow


func _state_grid(narrow: bool) -> Control:
	var grid := GridContainer.new()
	grid.columns = 1 + (3 if narrow else STATES.size())
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 10)
	var shown: Array[String] = []
	shown.assign(["normal", "hover", "focus"] if narrow else STATES)
	grid.add_child(_label("", &"FieldLabel"))
	for state: String in shown:
		grid.add_child(_label(STATE_WORDS[state], &"FieldLabel"))
	for role: String in BUTTON_ROLES:
		grid.add_child(_label(role, &"FieldLabel"))
		for state: String in shown:
			var sample := StateSample.new()
			sample.role = role
			sample.state = state
			sample.words = _words_for(role)
			sample.icon_name = "close" if role in ["IconButton", "ToolButton"] else ""
			grid.add_child(sample)
	if narrow:
		var rest := _label("Pressed and disabled: at 1280 and 1920", &"FieldHelp")
		grid.add_child(rest)
	return grid


func _words_for(role: String) -> String:
	match role:
		"PrimaryButton": return "Publish"
		"SecondaryButton": return "Cancel"
		"QuietButton": return "Skip"
		"DangerButton": return "Delete"
		"Chip": return "Technic"
		"Segmented": return "Paint"
		"ListRow": return "2x4 Brick"
		"CardButton": return "Castle"
		"FieldOption": return "Red"
		"DocTab": return "Castle.ldr"
		"RailButton": return "Place"
		"ToolButton", "IconButton": return ""
	return role


func _fields(narrow: bool) -> Control:
	var flow := _flow(16)
	var rest: BwField = BwField.text("Model name", "My castle", "Shown on its page")
	var hover: BwField = BwField.text("Model name", "", "Under the pointer")
	var invalid: BwField = BwField.text("Model name", "")
	invalid.error = "A name is needed"
	var read: BwField = BwField.text("Made by", "", "Read only")
	var count: BwField = BwField.number("How many", 1, 99)
	var colour: BwField = BwField.choice("Colour", ["Bright red", "Bright blue", "White"])
	for field: BwField in [rest, hover, invalid, read, count, colour]:
		field.custom_minimum_size.x = 160 if narrow else 220
		flow.add_child(field)
	(hover.control as LineEdit).text = "Riverside mill"
	(read.control as LineEdit).text = "brickmanbill"
	(read.control as LineEdit).editable = false
	hover.ready.connect(func() -> void: hover._hover(true))
	var focus := StateSample.new()
	focus.role = "Field"
	focus.state = "focus"
	focus.words = "Typing here"
	focus.custom_minimum_size.x = 160 if narrow else 220
	var focus_box := VBoxContainer.new()
	focus_box.theme_type_variation = &"FieldColumn"
	focus_box.add_child(_label("With the keys", &"FieldLabel"))
	focus_box.add_child(focus)
	flow.add_child(focus_box)
	return flow


func _live(narrow: bool) -> Control:
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	var row := _flow(12)
	row.add_child(BwSegmented.make(["Build", "Paint", "Inspect"], 0, "Mode"))
	for chip_words: String in ["All", "Bricks", "Plates", "Technic"]:
		var chip := Button.new()
		chip.theme_type_variation = &"Chip"
		chip.text = chip_words
		chip.toggle_mode = true
		chip.button_pressed = chip_words == "Bricks"
		row.add_child(chip)
	var buttons := HBoxContainer.new()
	buttons.theme_type_variation = &"ButtonRow"
	for pair: Array in [["Publish", &"PrimaryButton"], ["Cancel", &"SecondaryButton"], ["Skip", &"QuietButton"],
			["Delete", &"DangerButton"]]:
		var button := Button.new()
		button.text = pair[0]
		button.theme_type_variation = pair[1]
		buttons.add_child(button)
	row.add_child(buttons)
	column.add_child(row)
	column.add_child(_toolbar(1.0))
	var tight := _toolbar(0.0)
	tight.custom_minimum_size.x = 250
	tight.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_label("The same toolbar in 250 units: what has no room is in More", &"FieldHelp"))
	column.add_child(tight)
	var docks := HBoxContainer.new()
	docks.theme_type_variation = &"ButtonRow"
	docks.custom_minimum_size.y = 220
	docks.add_child(_dock("Parts", false, narrow))
	if not narrow:
		docks.add_child(_dock("Steps", true, narrow))
	column.add_child(docks)
	return column


func _toolbar(_grow: float) -> BwToolbar:
	var bar: BwToolbar = BwDialog.scene("res://ui/components/bw_toolbar.tscn").instantiate() as BwToolbar
	for group_words: Array in [["Build", [["Place", "build"], ["Move", "move"], ["Turn", "rotate"]]],
			["View", [["Orbit", "orbit"], ["Fit", "fit"], ["Zoom", "zoom"]]],
			["Colour", [["Paint", "paint"], ["Mirror", "mirror"]]], ["Check", [["Measure", "measure"], ["X-ray", "xray"]]]]:
		var group: BwToolGroup = BwDialog.scene("res://ui/components/bw_tool_group.tscn").instantiate() as BwToolGroup
		group.label = group_words[0]
		bar.add_child(group)
		for tool_words: Array in group_words[1]:
			var tool: Button = group.add_tool(tool_words[0], _tool_icon(tool_words[1]), "", group_words[0] == "Build")
			tool.button_pressed = tool_words[0] == "Place"
	return bar


## One of the app's own tool pictures (assets/ui/tools, kept as SVG), drawn
## white so the ToolButton role tints it, again at every scale.
static func _tool_icon(name: String) -> Texture2D:
	var svg: String = FileAccess.get_file_as_string("res://assets/ui/tools/%s.svg" % name)
	return DPITexture.create_from_string(svg, 0.75, 1.0, {Color("#e2e5ec"): Color.WHITE})


func _dock(named: String, folded: bool, narrow: bool) -> BwDock:
	var dock: BwDock = BwDialog.scene("res://ui/components/bw_dock.tscn").instantiate() as BwDock
	dock.title = named
	dock.is_folded = folded
	if folded:
		# Folded to its title, as it stands among others in a column.
		dock.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dock.width = 240 if narrow else 280
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 0)
	list.add_child(_section("Recent"))
	for part: String in ["Brick 2 x 4", "Plate 1 x 6", "Slope 45 2 x 2", "Tile 1 x 2"]:
		var row := Button.new()
		row.theme_type_variation = &"ListRow"
		row.text = part
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.toggle_mode = true
		row.button_pressed = part == "Plate 1 x 6"
		list.add_child(row)
	dock.ready.connect(func() -> void:
		dock.content().add_child(list)
		var action := Button.new()
		action.theme_type_variation = &"IconButton"
		action.icon = dock.get_theme_icon(&"more", &"BwIcons")
		action.accessibility_name = "More about %s" % named
		dock.actions().add_child(action))
	return dock


func _surfaces(narrow: bool) -> Control:
	var flow := _flow(16)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var card_column := VBoxContainer.new()
	card_column.theme_type_variation = &"FieldColumn"
	card_column.add_child(_label("Riverside Mill", &"DockTitle"))
	card_column.add_child(_label("1,204 parts · 38 steps", &"FieldHelp"))
	card.add_child(card_column)
	flow.add_child(card)

	var popover := PanelContainer.new()
	popover.theme_type_variation = &"Popover"
	popover.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var pop_column := VBoxContainer.new()
	pop_column.theme_type_variation = &"PopoverColumn"
	pop_column.add_child(_label("Colour", &"SectionHeader"))
	pop_column.add_child(BwSegmented.make(["Solid", "Trans", "Metal"], 0, "Finish"))
	popover.add_child(pop_column)
	flow.add_child(popover)

	var menu := MenuSample.new()
	menu.custom_minimum_size = Vector2(190, 150)
	flow.add_child(menu)

	var tooltip := PanelContainer.new()
	tooltip.theme_type_variation = &"Tooltip"
	tooltip.add_child(_label("Place a part (P)", &"TooltipText"))
	tooltip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	flow.add_child(tooltip)

	var toast := PanelContainer.new()
	toast.theme_type_variation = &"Toast"
	toast.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var toast_row := HBoxContainer.new()
	toast_row.theme_type_variation = &"ToastRow"
	var toast_words := _label("3 parts removed", &"ToastText")
	toast_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toast_row.add_child(toast_words)
	var undo := Button.new()
	undo.theme_type_variation = &"ToastAction"
	undo.text = "Undo"
	toast_row.add_child(undo)
	toast.add_child(toast_row)
	flow.add_child(toast)

	var status := PanelContainer.new()
	status.theme_type_variation = &"StatusBar"
	status.custom_minimum_size.x = 300 if narrow else 420
	status.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	status.add_child(_label("1,204 parts · Saved · 60 fps", &"StatusText"))
	flow.add_child(status)

	var dialog := PanelContainer.new()
	dialog.theme_type_variation = &"Dialog"
	dialog.custom_minimum_size.x = 300 if narrow else 400
	var dialog_column := VBoxContainer.new()
	dialog_column.theme_type_variation = &"DialogColumn"
	var title_row := HBoxContainer.new()
	title_row.theme_type_variation = &"TitleRow"
	var dialog_title := _label("Delete this model?", &"DialogTitle")
	dialog_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(dialog_title)
	var close := Button.new()
	close.theme_type_variation = &"IconButton"
	close.icon = BwTheme.theme(dark).get_icon(&"close", &"BwIcons")
	close.accessibility_name = "Close"
	title_row.add_child(close)
	dialog_column.add_child(title_row)
	var body := _label("Riverside Mill goes from this computer for good. Its published page stays.", &"DialogBody")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 200
	dialog_column.add_child(body)
	var answers := HBoxContainer.new()
	answers.theme_type_variation = &"ButtonRow"
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.theme_type_variation = &"SecondaryButton"
	answers.add_child(cancel)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	answers.add_child(gap)
	var delete := Button.new()
	delete.text = "Delete"
	delete.theme_type_variation = &"DangerButton"
	answers.add_child(delete)
	dialog_column.add_child(answers)
	dialog.add_child(dialog_column)
	flow.add_child(dialog)
	return flow


# -- the overlay page ----------------------------------------------------------


## A studio's frame, then a dialog over it (a sheet on a phone), a popover
## from a tool and a toast. Returns once they are up: [method open_overlays].
func _overlay() -> void:
	var frame := VBoxContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_constant_override(&"separation", 0)
	add_child(frame)
	var top := PanelContainer.new()
	top.theme_type_variation = &"DockHeader"
	var bar := _toolbar(1.0)
	_bar = bar
	top.add_child(bar)
	frame.add_child(top)
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override(&"separation", 8)
	var narrow: bool = BwTheme.narrow(get_viewport_rect().size.x)
	var room := MarginContainer.new()
	room.theme_type_variation = &"DockContent"
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The dock its own width; on a phone the room is the model's, all of it.
	room.size_flags_horizontal = Control.SIZE_FILL if not narrow else Control.SIZE_EXPAND_FILL
	middle.add_child(room)
	if not narrow:
		room.add_child(_dock("Parts", false, false))
		var view := Control.new()
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		middle.add_child(view)
		var right := MarginContainer.new()
		right.theme_type_variation = &"DockContent"
		right.add_child(_dock("Properties", false, false))
		middle.add_child(right)
	frame.add_child(middle)
	var status := PanelContainer.new()
	status.theme_type_variation = &"StatusBar"
	status.add_child(_label("Riverside Mill · 1,204 parts · Saved", &"StatusText"))
	frame.add_child(status)


## Over the studio's frame: [param kind] "dialog", the dialog (a sheet on a
## phone) with a field in it; "popover", a popover from the Colour tool;
## each with a toast. The dialog's answer is not awaited.
func open_overlays(kind: String = "dialog") -> void:
	if kind == "popover":
		var colour: BwToolGroup = _bar.groups()[2]
		var pick := VBoxContainer.new()
		pick.theme_type_variation = &"PopoverColumn"
		pick.add_child(_label("Finish", &"SectionHeader"))
		pick.add_child(BwSegmented.make(["Solid", "Trans", "Metal"], 0, "Finish"))
		var shade: BwField = BwField.choice("Colour", ["Bright red", "Dark red", "Sand red"])
		pick.add_child(shade)
		BwPopover.open_at(colour.tools()[0], pick, "Colour")
		BwToast.say(self, "Painted 12 parts", "Undo")
		return
	var dialog: BwDialog = BwDialog.create(self, "Publish Riverside Mill?",
		"It goes on your page for everyone to see. You can unlist it again at any time.", "Publish", "Not now")
	var field: BwField = BwField.text("Title", "", "Shown on its page")
	(field.control as LineEdit).text = "Riverside Mill"
	dialog.close_on_outside = false
	dialog.ask(self)
	dialog.body().add_child(field)
	BwToast.say(self, "Saved to My models", "Undo")


## A swatch: the colour, its name, and its value.
class Swatch extends Control:
	var colour_name: String = ""
	var dark: bool = true

	func _draw() -> void:
		var colour: Color = BwTokens.colour(colour_name, dark)
		var edge: Color = BwTokens.colour("line_strong", dark)
		var box := StyleBoxFlat.new()
		box.bg_color = colour
		box.border_color = edge
		box.set_border_width_all(1)
		box.set_corner_radius_all(BwTokens.radius("r1"))
		draw_style_box(box, Rect2(Vector2.ZERO, Vector2(size.x, 28)))
		var font: Font = get_theme_font(&"font", &"FieldHelp")
		var px: int = get_theme_font_size(&"font_size", &"FieldHelp")
		draw_string(font, Vector2(0, 28 + px + 2), colour_name, HORIZONTAL_ALIGNMENT_LEFT, size.x, px,
			BwTokens.colour("ink_soft", dark))


## A role in one state, drawn from the theme as a control in that state
## would be: its box for the state (the ring over the rest for focus), its
## words in the state's colour and its type.
class StateSample extends Control:
	var role: String = ""
	var state: String = "normal"
	var words: String = ""
	var icon_name: String = ""

	func _get_minimum_size() -> Vector2:
		var base: String = "LineEdit" if role == "Field" else role
		var box: StyleBox = get_theme_stylebox(&"normal", base if role != "Field" else &"Field")
		var font: Font = get_theme_font(&"font", role)
		var px: int = get_theme_font_size(&"font_size", role)
		var across: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x if not words.is_empty() else 0.0
		if not icon_name.is_empty():
			across += 18.0
		return Vector2(across + box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT),
			font.get_height(px) + box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM))

	func _draw() -> void:
		var want: Vector2 = _get_minimum_size()
		var rect := Rect2(Vector2(4, 4), Vector2(maxf(want.x, 40.0), want.y))
		var field: bool = role == "Field"
		var look: String = "normal" if state == "focus" else state
		if field and look != "normal":
			look = "normal"
		draw_style_box(get_theme_stylebox(StringName(look), role), rect)
		if state == "focus":
			draw_style_box(get_theme_stylebox(&"focus", role), rect)
		var colour_item: String = {"normal": "font_color", "hover": "font_hover_color", "pressed": "font_pressed_color",
			"focus": "font_focus_color", "disabled": "font_disabled_color"}[state]
		if field:
			# A text box's words are one colour whatever its state.
			colour_item = "font_color"
		var ink: Color = get_theme_color(StringName(colour_item), role)
		var box: StyleBox = get_theme_stylebox(StringName(look), role)
		var font: Font = get_theme_font(&"font", role)
		var px: int = get_theme_font_size(&"font_size", role)
		var x: float = rect.position.x + box.get_margin(SIDE_LEFT)
		if not icon_name.is_empty():
			var icon: Texture2D = get_theme_icon(StringName(icon_name), &"BwIcons")
			var icon_colour: Color = get_theme_color(StringName(colour_item.replace("font_", "icon_").replace(
				"icon_color", "icon_normal_color")), role)
			draw_texture_rect(icon, Rect2(Vector2(x, rect.position.y + (rect.size.y - 18.0) * 0.5), Vector2(18, 18)),
				false, icon_colour)
			x += 18.0
		if not words.is_empty():
			var y: float = rect.position.y + (rect.size.y - font.get_height(px)) * 0.5 + font.get_ascent(px)
			draw_string(font, Vector2(x, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED:
			update_minimum_size()
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(0, 0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE


## A menu as the theme draws it, one row under the pointer, one greyed,
## one ticked, a separator.
class MenuSample extends Control:

	func _draw() -> void:
		var panel: StyleBox = get_theme_stylebox(&"panel", &"Menu")
		var hover: StyleBox = get_theme_stylebox(&"hover", &"Menu")
		var line: StyleBox = get_theme_stylebox(&"separator", &"Menu")
		var font: Font = get_theme_font(&"font", &"Menu")
		var px: int = get_theme_font_size(&"font_size", &"Menu")
		var row_h: float = font.get_height(px) + 2.0 * get_theme_constant(&"v_separation", &"Menu") * 0.5 + 4.0
		draw_style_box(panel, Rect2(Vector2.ZERO, size))
		var rows: Array = [["Copy", "Ctrl+C", "normal"], ["Paste", "Ctrl+V", "hover"], ["Mirror", "", "disabled"],
			["-", "", ""], ["Show grid", "G", "checked"]]
		var y: float = panel.get_margin(SIDE_TOP)
		var left: float = panel.get_margin(SIDE_LEFT)
		var right: float = size.x - panel.get_margin(SIDE_RIGHT)
		for row: Array in rows:
			if row[0] == "-":
				line.draw(get_canvas_item(), Rect2(left, y + 3.0, right - left, 1.0))
				y += 8.0
				continue
			if row[2] == "hover":
				draw_style_box(hover, Rect2(left, y, right - left, row_h))
			var ink: Color = get_theme_color(&"font_disabled_color" if row[2] == "disabled" else &"font_color", &"Menu")
			var base: float = y + (row_h - font.get_height(px)) * 0.5 + font.get_ascent(px)
			var text_x: float = left + 8.0 + 20.0
			if row[2] == "checked":
				var tick: Texture2D = get_theme_icon(&"checked", &"PopupMenu")
				draw_texture_rect(tick, Rect2(left + 8.0, y + (row_h - 16.0) * 0.5, 16, 16), false)
			draw_string(font, Vector2(text_x, base), str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
			if not str(row[1]).is_empty():
				var key_ink: Color = get_theme_color(&"font_accelerator_color", &"Menu")
				var wide: float = font.get_string_size(str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
				draw_string(font, Vector2(right - 10.0 - wide, base), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, key_ink)
			y += row_h


## The radial menu as its role draws it (radialmenu's own component is on
## its branch): six slices round a hole, one lit, each a word.
class RadialSample extends Control:

	func _draw() -> void:
		var centre: Vector2 = size * 0.5
		var ring: float = float(get_theme_constant(&"ring", &"RadialMenu"))
		var hole: float = float(get_theme_constant(&"hole_least", &"RadialMenu"))
		var font: Font = get_theme_font(&"font", &"RadialMenu")
		var px: int = get_theme_font_size(&"font_size", &"RadialMenu")
		# Its shadow under the ring alone: the hole shows what is under it.
		draw_arc(centre + Vector2(0, 6), (ring + hole) * 0.5 + 2.0, 0.0, TAU, 64,
			Color(get_theme_color(&"shadow", &"RadialMenu"), 0.3), ring - hole + 8.0, true)
		var words: Array[String] = ["Copy", "Paint", "Turn", "Hide", "Delete", "Select"]
		for index: int in words.size():
			var from: float = TAU * index / words.size() - PI * 0.5 - PI / words.size()
			var to: float = from + TAU / words.size()
			var lit: bool = index == 1
			var points := PackedVector2Array()
			for step: int in 17:
				var angle: float = lerpf(from, to, step / 16.0)
				points.append(centre + Vector2.from_angle(angle) * ring)
			for step: int in range(16, -1, -1):
				var angle: float = lerpf(from, to, step / 16.0)
				points.append(centre + Vector2.from_angle(angle) * hole)
			draw_colored_polygon(points, get_theme_color(&"slice_hover" if lit else &"slice", &"RadialMenu"))
			draw_polyline(points + PackedVector2Array([points[0]]), get_theme_color(&"edge", &"RadialMenu"), 1.0, true)
			var middle: Vector2 = centre + Vector2.from_angle((from + to) * 0.5) * (ring + hole) * 0.5
			var wide: float = font.get_string_size(words[index], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			draw_string(font, middle + Vector2(-wide * 0.5, font.get_ascent(px) * 0.5 - 1.0), words[index],
				HORIZONTAL_ALIGNMENT_LEFT, -1, px, get_theme_color(&"ink_hover" if lit else &"ink", &"RadialMenu"))
		draw_arc(centre, hole, 0.0, TAU, 48, get_theme_color(&"hole_edge", &"RadialMenu"), 1.0, true)
