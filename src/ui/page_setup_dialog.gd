## Build, Booklet page, Page setup…: the booklet's paper and which way up,
## its margins, a colour or a picture behind every page, and how big the
## step numbers and the parts boxes' pictures are (BookletSheet); a style
## kept by a name and given to another model in one choice, or taken away.
##
## Each change is made as it is chosen, one undo each (Shell.page_setup),
## as the timeline's Booklet row makes its changes: there is no OK to
## forget to press. A style chosen from Style gives the model that page
## whole: on another model, Page setup… and the style's name are two
## actions.
##
## In three tabs (booklook), as Studio's Page Setup has its own: the Page
## (its paper, margins, what is behind it, and the designer's words at the
## head and foot of every page), the Cover (its title, the line under it, a
## picture of the model or of their own, a line of their words) and the
## Steps (the step numbers' size and colour, the parts pictures, the parts
## box's frame, fill and corners, the colour round the new parts). A word
## typed is set as it is entered or left; a colour as its picker closes.
##
## It is the model's it opened on: what it sends is only what the person
## changed from what it showed ([member _filled]), and it closes, sending
## nothing, when another model is opened or the model cleared. What its
## model's page becomes while it is open (an undo, a redo, page_setup over
## MCP, a Together peer's) is shown at once in every field the person has
## not touched. Up to 2026-11-07 closing it set every field it showed on
## whatever model was open then: one model's title in another's file, an
## undo undone again, a Claude's title put back (blreview).
##
## A BwDialog (the design system's, docs/APP_DESIGN_SYSTEM.md): its title and
## ×, a body that scrolls, and a foot that never does, Cancel beside Done.
## Every change is made as it is chosen and shown on the page behind it;
## Done (its × and Escape too) keeps them, Cancel takes back what this
## opening changed (uxaudit5 #9: it had no foot at all, so nothing said how
## to leave it or that the changes were made already). Its fields are made
## each time it opens. Remove… asks in the dialog itself, the next step of
## it, never a second dialog over the first; Remove in the danger role, as a
## style taken away is not undone.
class_name PageSetupDialog
extends Node

var shell: Shell
## The dialog while it is up.
var _dialog: BwDialog = null
## The steps of the model's history this opening made (Shell.page_setup's),
## newest last: what Cancel takes back while they are still the newest.
var _made: Array[Dictionary] = []
## Cancel pressed: words typed and not yet entered are not set as it closes.
var _cancelling: bool = false

var _paper: OptionButton
var _orientation: OptionButton
var _margin: SpinBox
var _colour: ColorPickerButton
var _picture: Label
var _choose: Button
var _take_off: Button
var _number: SpinBox
var _parts: SpinBox
var _style: OptionButton
## New booklets: the style every booklet starts on, or the booklet's own.
var _new_booklets: OptionButton
var _remove: MenuButton
## Remove…'s question, in the dialog under the styles: its words and its
## Remove.
var _confirm: VBoxContainer
var _confirm_words: Label
var _confirm_remove: Button
## The style Remove… asks about.
var _removing: String = ""
var _name: LineEdit
var _keep: Button
var _said: Label
var _picker: PickImage
## Filling the controls from the model: their signals change nothing.
var _filling: bool = false
## booklook: the tabs, and in them the designer's words, the cover's
## picture, and the colours.
var _tabs: TabContainer
var _header: LineEdit
var _footer: LineEdit
var _title: LineEdit
var _subtitle: LineEdit
var _cover_line: LineEdit
var _cover: Label
var _cover_choose: Button
var _cover_model: Button
var _number_colour: ColorPickerButton
var _box_frame: ColorPickerButton
var _box_fill: ColorPickerButton
var _box_corners: SpinBox
var _outline: ColorPickerButton
var _outline_width: SpinBox
var _usual_colours: Button
## Which picture the picker is choosing: "behind" or "cover".
var _picking: String = "behind"
## The words' fields by what each sets ([constant BookletSheet.TEXTS]).
var _texts: Dictionary = {}
## The words each field showed when it was last filled from the model: a
## field whose words (as one line) are not these is one the person changed.
var _filled: Dictionary = {}
## The model it was opened on (BrickWorld.generation, which every open and
## Clear moves on), and its page as last filled (_page_now).
var _generation: int = -1
var _shown_page: String = ""
## The colours' buttons by what each sets ([constant BookletSheet.COLOURS]).
var _colours: Dictionary = {}
## Whether its fields were last made for a phone's sheet (BwDialog.sheet_for).
var _on_a_sheet: bool = false

const WIDTH := 440
## A colour's swatch, at a desk.
const SWATCH := Vector2(56, 28)


## A colour's swatch: a fingertip tall where the surfaces are a finger's
## (a phone's sheet): 28 points was under a finger there (sheetsibs).
static func _swatch() -> Vector2:
	return Vector2(SWATCH.x, Phone.TARGET) if BwTheme.touch or BwTheme.surface_touch else SWATCH
const PAPERS: Array[String] = ["booklet", "a4", "letter", "a5"]


func _ready() -> void:
	_picker = PickImage.new()
	add_child(_picker)
	_picker.picked.connect(_picture_picked)
	_picker.failed.connect(func(why: String) -> void:
		if _dialog != null or _embedded:
			_said.text = why)
	set_process(false)


## Under the studio's frame, the Booklet panel's Page setup section its
## fields are made in, once, and kept (Shell._page_setup): [method open]
## shows that section ([member show_section]) beside the page it changes,
## the booklet one workspace, rather than a dialog over it (uxaudit5 #1).
## Null on a phone and in a window with no Booklet panel: a dialog.
var section: Control = null
var show_section: Callable = Callable()
var leave_section: Callable = Callable()
## Its fields are in [member section].
var _embedded: bool = false


## Whether it is up: the dialog, or the section shown.
func showing() -> bool:
	return _dialog != null or _section_up()


func _section_up() -> bool:
	return _embedded and section != null and section.is_visible_in_tree()


## Put it away, as its × does: words typed and not entered are set first.
## The section goes back to the step's.
func close() -> void:
	if _dialog != null:
		_dialog.close(BwDialog.Result.DISMISSED)
	elif _section_up() and leave_section.is_valid():
		leave_section.call()


## Its face (the dialog's panel, or the section), for a probe measuring it in
## the window.
func face() -> Control:
	if _dialog != null:
		return _dialog.get_node(^"%Panel") as Control
	return section if _section_up() else null


## The section chosen (Shell.page_setup_shown): its fields made the first
## time, and filled from the open model's page.
func embed() -> void:
	if section == null:
		return
	# Made again where its fields are another's (a dialog asked meanwhile).
	if not _embedded or not is_instance_valid(_tabs) or not section.is_ancestor_of(_tabs):
		for child: Node in section.get_children():
			child.queue_free()
		section.add_child(_build())
		_embedded = true
	_generation = shell.world.generation()
	_made.clear()
	fill()
	_said.text = ""
	set_process(true)


## The section left for the step's, or the Booklet closed: words typed and
## not yet entered are set.
func section_left() -> void:
	if not _embedded:
		return
	_set_texts()
	set_process(_dialog != null)


## The dialog's fields, made for one opening: the dialog frees them as it
## goes.
func _build() -> VBoxContainer:
	_texts.clear()
	_colours.clear()
	var column := VBoxContainer.new()
	# As wide as the dialog lets it (BwDialog.width, or a phone's sheet).
	column.theme_type_variation = &"DialogColumn"
	_tabs = TabContainer.new()
	# As wide and tall on every tab, so the dialog keeps its size as they turn;
	# on a phone, where the sheet is the window's width whatever the tab, each
	# tab its own: the widest tab's 446 stood the sheet past both sides of a
	# 390 window, its title and × cut (questions_look_probe, 12-06). Asked as
	# the dialog chooses a sheet, in points: the window's own units (735
	# across a 390-point phone's browser) read a phone as wide (sheetsibs).
	_on_a_sheet = BwDialog.sheet_for(self)
	_tabs.use_hidden_tabs_for_min_size = not _on_a_sheet
	column.add_child(_tabs)
	# One form with no list of its own: under a finger it scrolls whole, its
	# foot pinned under it. A phone on its side at 150% has 260 points of
	# height, and the sheet stood 670 tall, its title above the window
	# (stepsheet_probe, sheetsibs).
	column.set_meta(&"scrolls_whole", true)
	var grid: GridContainer = _tab("Page")
	var cover: GridContainer = _tab("Cover")
	var steps: GridContainer = _tab("Steps")

	_paper = OptionButton.new()
	for key: String in PAPERS:
		_paper.add_item(str(BookletSheet.PAPERS[key][1]))
	_paper.tooltip_text = "The paper the booklet is printed on, and its PDF's page"
	_paper.item_selected.connect(func(index: int) -> void: _apply({"paper": PAPERS[index]}))
	_row(grid, "Paper", _paper)
	_orientation = OptionButton.new()
	_orientation.add_item("Landscape")
	_orientation.add_item("Portrait")
	_orientation.tooltip_text = "On its side, or upright"
	_orientation.item_selected.connect(func(index: int) -> void: _apply({"portrait": index == 1}))
	_row(grid, "Orientation", _orientation)
	_margin = _spin(BookletSheet.MARGIN_RANGE, 0.5, "mm",
		"How far from the paper's edge the steps keep", "margin")
	_row(grid, "Margins", _united(_margin))

	_colour = ColorPickerButton.new()
	_colour.edit_alpha = false
	_colour.custom_minimum_size = _swatch()
	_colour.tooltip_text = "The colour of every page"
	_framed(_colour)
	# Set when the picker closes, not at every colour it passes through.
	_colour.popup_closed.connect(func() -> void:
		_apply({"colour": "#" + _colour.color.to_html(false)}))
	_row(grid, "Page colour", _swatch_row(_colour))

	var behind: Container = _line()
	_picture = Label.new()
	_picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	behind.add_child(_picture)
	_choose = Button.new()
	_choose.text = "Choose…"
	_choose.tooltip_text = "A picture behind every page, covering it"
	_choose.pressed.connect(func() -> void:
		_picking = "behind"
		_picker.ask())
	behind.add_child(_choose)
	_take_off = Button.new()
	_take_off.text = "Remove"
	_take_off.tooltip_text = "The page's colour behind every page again"
	_take_off.pressed.connect(func() -> void: _apply({"picture": ""}))
	behind.add_child(_take_off)
	_row(grid, "Picture behind", behind)
	_header = _text_field("header", "None", "Your words at the head of every page but the cover")
	_row(grid, "Header", _header)
	_footer = _text_field("footer", "None", "Your words at the foot of every page, the cover too")
	_row(grid, "Footer", _footer)

	# The cover, as its designer makes it.
	_title = _text_field("title", "The model's name", "The title across the top of the cover")
	_row(cover, "Title", _title)
	_subtitle = _text_field("subtitle", "None", "A line under the title")
	_row(cover, "Under the title", _subtitle)
	var picture: Container = _line()
	_cover = Label.new()
	_cover.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picture.add_child(_cover)
	_cover_choose = Button.new()
	_cover_choose.text = "Choose…"
	_cover_choose.tooltip_text = "A picture of your own on the cover, shown whole"
	_cover_choose.pressed.connect(func() -> void:
		_picking = "cover"
		_picker.ask())
	picture.add_child(_cover_choose)
	_cover_model = Button.new()
	_cover_model.text = "The model"
	_cover_model.tooltip_text = "The finished model drawn on the cover again"
	_cover_model.pressed.connect(func() -> void: _apply({"cover_picture": ""}))
	picture.add_child(_cover_model)
	_row(cover, "Picture", picture)
	_cover_line = _text_field("cover_line", "None", "A line of your words on the cover, over its count of pieces")
	_row(cover, "Line", _cover_line)

	_number = _spin(BookletSheet.NUMBER_RANGE, 0.5, "mm", "How tall a step's number is printed",
		"number")
	_row(steps, "Step numbers", _united(_number))
	# A swatch with its colour's code beside it, as every colour here: the
	# booklet's own near-black as a bare swatch read as no control at all on
	# the dark dialog, and a bar the dialog's width read as a field.
	_number_colour = _colour_field("number_colour", "The colour of every step's number")
	_row(steps, "Number colour", _swatch_row(_number_colour))
	_parts = _spin(Vector2(BookletSheet.PARTS_RANGE.x * 100.0, BookletSheet.PARTS_RANGE.y * 100.0),
		5.0, "%", "How big the parts are drawn in each step's parts box and the parts list", "parts")
	_row(steps, "Parts pictures", _united(_parts))
	_box_frame = _colour_field("box_frame", "The colour of the parts box's frame, and of the boxes beside it")
	_row(steps, "Parts box frame", _swatch_row(_box_frame))
	_box_fill = _colour_field("box_fill", "The colour inside the parts box")
	_row(steps, "Parts box fill", _swatch_row(_box_fill))
	_box_corners = _spin(BookletSheet.CORNERS_RANGE, 0.2, "mm",
		"How round the parts box's corners are: 0 for square", "box_corners")
	_row(steps, "Parts box corners", _united(_box_corners))
	_outline = _colour_field("outline_colour", "The colour round the parts each step adds")
	_row(steps, "New parts outline", _swatch_row(_outline))
	# pagetools: StudWorx's Highlight Width, 1 to 72. In the booklet's own
	# pixels, 5 a millimetre, so the band printed is the band shown.
	_outline_width = _spin(Vector2(BookletSheet.OUTLINE_WIDTH_RANGE), 1.0, "px",
		"How wide the band round the parts each step adds is, printed as shown: 5 px a millimetre",
		"outline_width")
	_row(steps, "Outline width", _united(_outline_width))
	_usual_colours = Button.new()
	_usual_colours.text = "Usual colours"
	_usual_colours.tooltip_text = "The booklet's own parts box, step numbers and outline again"
	_usual_colours.pressed.connect(func() -> void:
		_apply({"box_frame": "usual", "box_fill": "usual", "box_corners": BookletSheet.BOX_CORNERS,
			"number_colour": "usual", "outline_colour": "usual",
			"outline_width": BookletSheet.OUTLINE_WIDTH}))
	_row(steps, "", _usual_colours)

	column.add_child(HSeparator.new())
	_style = OptionButton.new()
	_style.tooltip_text = "A page set up and kept by a name, given to this model whole"
	_style.item_selected.connect(_pick_style)
	var styles := GridContainer.new()
	styles.columns = 1 if _on_a_sheet else 2
	styles.add_theme_constant_override("h_separation", 12)
	styles.add_theme_constant_override("v_separation", 6)
	column.add_child(styles)
	var chosen: Container = _line()
	_style.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fitted(_style)
	chosen.add_child(_style)
	# A list of its own, not the style chosen: choosing one in Style gives
	# it to this model, which taking one away must not do.
	_remove = MenuButton.new()
	_remove.text = "Remove…"
	_remove.flat = false
	_remove.tooltip_text = "Take a kept style away; the models given it keep their page"
	_remove.get_popup().index_pressed.connect(func(index: int) -> void:
		_ask_remove(_remove.get_popup().get_item_text(index)))
	chosen.add_child(_remove)
	_row(styles, "Style", chosen)
	var keep: Container = _line()
	if not _on_a_sheet:
		keep.remove_theme_constant_override("separation")
		keep.theme_type_variation = &"ButtonRow"
	_name = LineEdit.new()
	_name.placeholder_text = "Style name"
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_submitted.connect(func(_text: String) -> void: _keep_style())
	keep.add_child(_name)
	_keep = Button.new()
	_keep.text = "Save style"
	_keep.tooltip_text = "Keep this page by its name, to give another model in one choice"
	_keep.pressed.connect(_keep_style)
	keep.add_child(_keep)
	_row(styles, "", keep)
	# The style every booklet starts on (sellerbook, Studio's Global Style
	# Preset): kept on this device, given to each model whose page was never
	# set up (BookletSheet.for_new).
	_new_booklets = OptionButton.new()
	_new_booklets.name = "page_new_booklets"
	_new_booklets.tooltip_text = ("The page every booklet is laid out on until its own page is set up: "
		+ "the booklet's own, or a style kept here")
	_new_booklets.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_booklets.item_selected.connect(_pick_new_booklets)
	_row(styles, "New booklets", _new_booklets)

	# Remove…'s question, the dialog's next step in its own body.
	_confirm = VBoxContainer.new()
	_confirm.theme_type_variation = &"FieldColumn"
	_confirm.visible = false
	_confirm_words = Label.new()
	_confirm_words.theme_type_variation = &"DialogBody"
	_confirm_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_words.custom_minimum_size.x = 120.0
	_confirm.add_child(_confirm_words)
	var answers := HBoxContainer.new()
	answers.theme_type_variation = &"ButtonRow"
	var keep_it := Button.new()
	keep_it.text = "Cancel"
	keep_it.theme_type_variation = &"SecondaryButton"
	keep_it.pressed.connect(func() -> void: _confirm.visible = false)
	answers.add_child(keep_it)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	answers.add_child(gap)
	_confirm_remove = Button.new()
	_confirm_remove.text = "Remove"
	_confirm_remove.theme_type_variation = &"DangerButton"
	_confirm_remove.pressed.connect(func() -> void:
		_confirm.visible = false
		_apply({"remove_style": _removing}))
	answers.add_child(_confirm_remove)
	_confirm.add_child(answers)
	column.add_child(_confirm)

	_said = Label.new()
	_said.theme_type_variation = &"FieldHelp"
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.custom_minimum_size.x = 120.0
	column.add_child(_said)
	return column


## While open: closed when its model is gone, and filled again when its
## model's page changes under it.
func _process(_delta: float) -> void:
	if shell == null or shell.world == null:
		return
	if _dialog == null and not _section_up():
		return
	if _moved():
		# The section is the workspace's: it shows the model open now.
		if _dialog == null:
			embed()
		else:
			close()
	elif _page_now() != _shown_page:
		_refill()


## Whether the model it was opened on is no longer the one open.
func _moved() -> bool:
	return shell == null or shell.world == null or shell.world.generation() != _generation


## The model's page as it is kept, and the size of each of its pictures:
## what the fields show.
func _page_now() -> String:
	var kept: Variant = BookletLooks.booklet(shell.world).get("sheet", {})
	var images: Dictionary = BookletLooks.images(shell.world)
	var sizes := PackedStringArray()
	for name: String in BookletSheet.pictures_named(kept):
		sizes.append("%s %d" % [name, str(images.get(name, "")).length()])
	return str(kept) + " " + " ".join(sizes)


## The fields as the model's page is now, but each of words the person has
## changed and not yet set, which keeps their words.
func _refill() -> void:
	var touched: Dictionary = {}
	for field: String in _texts:
		var text: String = (_texts[field] as LineEdit).text
		if BookletSheet.one_line(text) != str(_filled.get(field, "")):
			touched[field] = text
	fill()
	for field: String in touched:
		if BookletSheet.one_line(touched[field]) != str(_filled.get(field, "")):
			(_texts[field] as LineEdit).text = touched[field]


## A tab of rows, titled [param words].
func _tab(words: String) -> GridContainer:
	var grid := GridContainer.new()
	# On a phone's sheet each field under its words, the sheet's width: beside
	# them, Steps' grid asked 361 points of a 390 phone's 358.
	grid.columns = 1 if _on_a_sheet else 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	margin.add_child(grid)
	_tabs.add_child(margin)
	_tabs.set_tab_title(_tabs.get_tab_count() - 1, words)
	return grid


## A line of the designer's words, set as it is entered or left.
func _text_field(field: String, empty: String, tip: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.max_length = BookletSheet.TEXT_MOST
	edit.placeholder_text = empty
	edit.tooltip_text = tip
	edit.text_submitted.connect(func(_text: String) -> void: _set_texts())
	edit.focus_exited.connect(_set_texts)
	_texts[field] = edit
	return edit


## Each line of words the person changed from what it showed, set: one
## undo for them. Nothing on a model it was not opened on.
func _set_texts() -> void:
	if _filling or _cancelling or _moved():
		return
	var changed: Dictionary = {}
	for field: String in _texts:
		if BookletSheet.one_line((_texts[field] as LineEdit).text) != str(_filled.get(field, "")):
			changed[field] = (_texts[field] as LineEdit).text
	if not changed.is_empty():
		_apply(changed)


## A colour of the booklet's, set as its picker closes.
func _colour_field(field: String, tip: String) -> ColorPickerButton:
	var button := ColorPickerButton.new()
	button.edit_alpha = false
	button.custom_minimum_size = _swatch()
	button.tooltip_text = tip
	button.popup_closed.connect(func() -> void:
		_apply({field: "#" + button.color.to_html(false)}))
	_colours[field] = button
	_framed(button)
	return button


## A colour button with an edge round its colour: the theme's buttons have
## none, and the booklet's own near-black step numbers drew a bar the colour
## of the dialog, read as an empty row (booklook, 1400x900).
## Its edge the one line role in every state (BwTheme.lined makes it so), the
## pointer's hover a lighter ground, not a brighter edge (lookrules3).
static func _framed(button: ColorPickerButton) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var edge := StyleBoxFlat.new()
		edge.draw_center = state != "focus"
		edge.bg_color = Color(1, 1, 1, 0.12 if state == "hover" else 0.06)
		edge.border_color = Color(1, 1, 1, 0.55 if state == "focus" else 0.3)
		edge.set_border_width_all(1)
		edge.set_corner_radius_all(3)
		edge.set_content_margin_all(3)
		button.add_theme_stylebox_override(state, edge)


func _row(grid: GridContainer, words: String, control: Control) -> void:
	var label := Label.new()
	label.text = words
	grid.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if control is OptionButton:
		_fitted(control as OptionButton)
	grid.add_child(control)


## A field's parts in a line: on a phone's sheet a flow that goes on to the
## next line where the sheet is narrower than them (375 x 667 at 150%
## leaves 218 points, and the picture's Choose… and Remove, the style's name
## and Save style stood past its side; sheetsibs), beside each other at a desk.
func _line() -> Container:
	if not _on_a_sheet:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		return row
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	return flow


## A choice on a phone's sheet no wider than the sheet, its words wrapped at
## a word: as wide as its longest choice, Paper's "Anleitung, 269 x 199 mm"
## and New booklets' stood past a 375 phone's side at 150% (sheetsibs).
func _fitted(option: OptionButton) -> void:
	if _on_a_sheet:
		option.fit_to_longest_item = false
		option.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _spin(bounds: Vector2, step: float, unit: String, tip: String, field: String) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = bounds.x
	spin.max_value = bounds.y
	spin.step = step
	spin.tooltip_text = tip
	spin.set_meta(&"unit", unit)
	spin.value_changed.connect(func(value: float) -> void:
		_apply({field: value / 100.0 if field == "parts" else value}))
	return spin


## A number and its unit beside it, always in sight: a SpinBox's own suffix
## goes while it is typed in, and the first field has the keys as the
## dialog opens, so Margins read a bare "9.0" (uxaudit5 #9).
static func _united(spin: SpinBox) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spin)
	var unit := Label.new()
	unit.text = str(spin.get_meta(&"unit", ""))
	unit.theme_type_variation = &"FieldHelp"
	unit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	unit.custom_minimum_size.x = 28.0
	row.add_child(unit)
	return row


## A colour's swatch at a swatch's size, its code beside it: a bar the
## dialog's width read as a field to type in (uxaudit5 #9).
static func _swatch_row(button: ColorPickerButton) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	button.custom_minimum_size = _swatch()
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(button)
	var code := Label.new()
	code.theme_type_variation = &"FieldHelp"
	code.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(code)
	button.set_meta(&"code", code)
	_say_code(button)
	button.color_changed.connect(func(_colour: Color) -> void: _say_code(button))
	return row


## The swatch's colour written beside it, as #RRGGBB.
static func _say_code(button: ColorPickerButton) -> void:
	var code: Variant = button.get_meta(&"code", null)
	if code is Label:
		(code as Label).text = "#" + button.color.to_html(false).to_upper()


## Open, showing the model's page as it is set up: the open model's.
func open() -> void:
	if _dialog != null:
		return
	if section != null and show_section.is_valid():
		show_section.call()
		return
	_generation = shell.world.generation()
	_made.clear()
	_cancelling = false
	# Its fields in a body that scrolls (BwDialog.panel), and its foot under
	# that, never scrolled away: freed once answered, as a question is.
	var dialog: BwDialog = BwDialog.panel(self, "Page setup", _build(), WIDTH + 48.0)
	dialog.kept = false
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = "Cancel"
	cancel.theme_type_variation = &"SecondaryButton"
	cancel.tooltip_text = "Take back what was changed here since Page setup opened"
	cancel.pressed.connect(func() -> void:
		_cancelling = true
		dialog.close(BwDialog.Result.SECONDARY))
	var done := Button.new()
	done.name = "Done"
	done.text = "Done"
	done.theme_type_variation = &"PrimaryButton"
	done.tooltip_text = "Keep the page as it is set up now"
	done.pressed.connect(func() -> void: dialog.close(BwDialog.Result.PRIMARY))
	dialog.hold_foot(BwDialog.foot([cancel, done]))
	_dialog = dialog
	fill()
	_said.text = ""
	set_process(true)
	var answer: BwDialog.Result = await dialog.ask()
	set_process(false)
	if answer == BwDialog.Result.SECONDARY:
		_take_back()
	else:
		# Words typed and not entered are set as it closes.
		_set_texts()
	_cancelling = false
	if _dialog == dialog:
		_dialog = null


## Its foot's buttons, for a check: [Cancel, Done], or [] while it is not up.
func foot_buttons() -> Array[Button]:
	var out: Array[Button] = []
	var foot: Control = _dialog.held_foot() if _dialog != null else null
	if foot == null:
		return out
	for name: String in ["Cancel", "Done"]:
		var found: Node = foot.find_child(name, true, false)
		if found is Button:
			out.append(found as Button)
	return out


## Cancel: each change this opening made taken back, newest first, while it
## is still the newest thing done to the model, so a change made meanwhile
## by a session or a friend is never undone with them. Redo puts them back.
func _take_back() -> void:
	var builder: Builder = shell.builder
	var undone: int = 0
	while builder != null and not _made.is_empty() and is_same(builder.last_step(), _made.back()):
		if not builder.undo(false):
			break
		_made.pop_back()
		undone += 1
	_made.clear()
	if undone > 0:
		shell.bar.say(Language.count(undone, "Page setup cancelled: %d change taken back",
			"Page setup cancelled: %d changes taken back") % undone)


## The controls as the model's page is set up, and the styles kept.
func fill() -> void:
	_filling = true
	var sheet: BookletSheet = BookletSheet.of(shell.world)
	_paper.select(maxi(0, PAPERS.find(sheet.paper)))
	_orientation.select(1 if sheet.portrait else 0)
	_margin.value = sheet.margin
	_colour.color = sheet.colour
	# What is behind the pages, and how much of the model's file it is; a
	# picture the file names and does not carry, said (BookletSheet.missing).
	if sheet.missing:
		_picture.text = "Missing from the file"
		_picture.tooltip_text = tr("The file names %s but does not carry it: another program saved it without it, or it was not a PNG or a JPEG. Choose it again, or take it off.") \
			% sheet.picture
	elif not sheet.picture_uri.is_empty():
		var data: String = sheet.picture_uri.substr(sheet.picture_uri.find(",") + 1)
		_picture.text = tr("%s, %d KB in the file") % [tr("A PNG") if BookletLooks.picture_kind(data)
			== "png" else tr("A JPEG"), BookletSheet.picture_kb(data)]
		_picture.tooltip_text = ""
	else:
		_picture.text = "None"
		_picture.tooltip_text = ""
	_take_off.disabled = sheet.picture.is_empty()
	_number.value = sheet.number
	_parts.value = sheet.parts * 100.0
	# booklook: the words, the cover's picture and the colours.
	for field: String in _texts:
		(_texts[field] as LineEdit).text = str(sheet.get(field))
		_filled[field] = str(sheet.get(field))
	_shown_page = _page_now()
	var model: String = shell.bar.model_name() if shell.bar != null else ""
	_title.placeholder_text = model if not model.is_empty() else "The model's name"
	if sheet.cover_missing:
		_cover.text = "Missing from the file"
		_cover.tooltip_text = tr("The file names %s but does not carry it: another program saved it without it, or it was not a PNG or a JPEG. Choose it again, or take it off.") \
			% sheet.cover_picture
	elif not sheet.cover_uri.is_empty():
		var data: String = sheet.cover_uri.substr(sheet.cover_uri.find(",") + 1)
		_cover.text = tr("%s, %d KB in the file") % [tr("A PNG") if BookletLooks.picture_kind(data)
			== "png" else tr("A JPEG"), BookletSheet.picture_kb(data)]
		_cover.tooltip_text = ""
	else:
		_cover.text = "The model, drawn"
		_cover.tooltip_text = ""
	_cover_model.disabled = sheet.cover_picture.is_empty()
	for field: String in _colours:
		(_colours[field] as ColorPickerButton).color = sheet.get(field)
		_say_code(_colours[field] as ColorPickerButton)
	_say_code(_colour)
	_box_corners.value = sheet.box_corners
	_outline_width.value = sheet.outline_width
	_style.clear()
	_style.add_item("Choose a style…")
	var names: Array = BookletSheet.styles().keys()
	names.sort()
	for name: String in names:
		_style.add_item(name)
	_style.select(0)
	_style.disabled = names.is_empty()
	var popup: PopupMenu = _remove.get_popup()
	popup.clear()
	for name: String in names:
		popup.add_item(name)
	_remove.disabled = names.is_empty()
	_new_booklets.clear()
	_new_booklets.add_item("The booklet's own page")
	var for_new: String = BookletSheet.for_new_name()
	_new_booklets.select(0)
	for name: String in names:
		_new_booklets.add_item(name)
		if name == for_new:
			_new_booklets.select(_new_booklets.item_count - 1)
	_new_booklets.disabled = names.is_empty() and for_new.is_empty()
	_filling = false


func _apply(fields: Dictionary) -> void:
	if _filling or (_dialog == null and not _embedded):
		return
	if _moved():
		if _dialog == null:
			embed()
		else:
			close()
		return
	var depth: int = shell.builder.history_depth() if shell.builder != null else -1
	var said: String = shell.page_setup(fields)
	if depth >= 0 and shell.builder.history_depth() > depth:
		_made.append(shell.builder.last_step())
	shell.bar.say(said.left(1).to_upper() + said.substr(1))
	_said.text = said.left(1).to_upper() + said.substr(1)
	# Pages frozen in the page editor keep their own (pagetools): said, so a
	# change that leaves them as they were is not a surprise.
	var frozen: int = shell.world.step_looks.values().filter(func(look: Variant) -> bool:
		return look is Dictionary and (look as Dictionary).get("freeze") is Dictionary).size()
	if frozen > 0:
		_said.text += " " + tr("Frozen pages keep their own page setup: %d.") % frozen
	_refill()


## A style chosen: the model's page set up as it was kept, but for the
## model's own title and the line under it (BookletSheet.OWN).
func _pick_style(index: int) -> void:
	if _filling or index <= 0:
		return
	_apply({"style": _style.get_item_text(index)})


## New booklets chosen: the style every model whose page was never set up
## is laid out on from now, or the booklet's own (index 0). A choice of this
## device's, not an edit of the model: nothing to undo.
func _pick_new_booklets(index: int) -> void:
	if _filling:
		return
	var name: String = "" if index <= 0 else _new_booklets.get_item_text(index)
	BookletSheet.choose_for_new(name)
	var said: String = (tr("New booklets are laid out on the page style “%s”") % name) if not name.is_empty() \
		else tr("New booklets are laid out on the booklet's own page")
	_said.text = said
	if shell != null and shell.bar != null:
		shell.bar.say(said)
	_refill()


## Remove… on [param name]: asked first, since a style taken away is not
## undone.
func _ask_remove(name: String) -> void:
	_removing = name
	_confirm_words.text = tr("Remove the page style “%s”? The models given it keep their page.") % name
	_confirm.visible = true
	# The keys on Cancel: what cannot be taken back is never what Return
	# does first.
	(_confirm_remove.get_parent().get_child(0) as Button).grab_focus.call_deferred()


func _keep_style() -> void:
	var name: String = _name.text.strip_edges()
	if name.is_empty():
		_said.text = "Name the style first"
		return
	_apply({"save_as": name})
	_name.text = ""


func _picture_picked(image: Image) -> void:
	if image == null or image.get_width() < 1:
		return
	if _picking == "cover":
		var cover: Array = BookletSheet.cover_of(image)
		_apply({"cover_picture": cover[0], "cover_picture_data": cover[1]})
		return
	var kept: Array = BookletSheet.picture_of(image)
	_apply({"picture": kept[0], "picture_data": kept[1]})
