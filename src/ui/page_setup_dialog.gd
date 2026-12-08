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
## A BwDialog (the design system's, docs/APP_DESIGN_SYSTEM.md) with nothing
## to answer: every change is made as it is chosen, so it closes by its ×,
## Escape or a click beside it, never by a Close at its foot beside the ×.
## Its fields are made each time it opens. Remove… asks in the dialog itself,
## the next step of it, never a second dialog over the first; Remove in the
## danger role, as a style taken away is not undone.
class_name PageSetupDialog
extends Node

var shell: Shell
## The dialog while it is up.
var _dialog: BwDialog = null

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

const WIDTH := 440
const PAPERS: Array[String] = ["booklet", "a4", "letter", "a5"]


func _ready() -> void:
	_picker = PickImage.new()
	add_child(_picker)
	_picker.picked.connect(_picture_picked)
	_picker.failed.connect(func(why: String) -> void:
		if _dialog != null:
			_said.text = why)
	set_process(false)


## Whether it is up.
func showing() -> bool:
	return _dialog != null


## Put it away, as its × does: words typed and not entered are set first.
func close() -> void:
	if _dialog != null:
		_dialog.close(BwDialog.Result.DISMISSED)


## Its face (the dialog's panel), for a probe measuring it in the window.
func face() -> Control:
	return _dialog.get_node(^"%Panel") as Control if _dialog != null else null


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
	# 390 window, its title and × cut (questions_look_probe, 12-06).
	_tabs.use_hidden_tabs_for_min_size = not BwTheme.narrow(get_viewport().get_visible_rect().size.x)
	column.add_child(_tabs)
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
	_margin = _spin(BookletSheet.MARGIN_RANGE, 0.5, " mm",
		"How far from the paper's edge the steps keep", "margin")
	_row(grid, "Margins", _margin)

	_colour = ColorPickerButton.new()
	_colour.edit_alpha = false
	_colour.custom_minimum_size = Vector2(0, 28)
	_colour.tooltip_text = "The colour of every page"
	_framed(_colour)
	# Set when the picker closes, not at every colour it passes through.
	_colour.popup_closed.connect(func() -> void:
		_apply({"colour": "#" + _colour.color.to_html(false)}))
	_row(grid, "Page colour", _colour)

	var behind := HBoxContainer.new()
	behind.add_theme_constant_override("separation", 6)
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
	_take_off.text = "Take off"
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
	var picture := HBoxContainer.new()
	picture.add_theme_constant_override("separation", 6)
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

	_number = _spin(BookletSheet.NUMBER_RANGE, 0.5, " mm", "How tall a step's number is printed",
		"number")
	_row(steps, "Step numbers", _number)
	# A bar as wide as the others: the booklet's own near-black, as a swatch
	# beside the size, read as no control at all on the dark dialog.
	_number_colour = _colour_field("number_colour", "The colour of every step's number")
	_row(steps, "Number colour", _number_colour)
	_parts = _spin(Vector2(BookletSheet.PARTS_RANGE.x * 100.0, BookletSheet.PARTS_RANGE.y * 100.0),
		5.0, " %", "How big the parts are drawn in each step's parts box and the parts list", "parts")
	_row(steps, "Parts pictures", _parts)
	_box_frame = _colour_field("box_frame", "The colour of the parts box's frame, and of the boxes beside it")
	_row(steps, "Parts box frame", _box_frame)
	_box_fill = _colour_field("box_fill", "The colour inside the parts box")
	_row(steps, "Parts box fill", _box_fill)
	_box_corners = _spin(BookletSheet.CORNERS_RANGE, 0.2, " mm",
		"How round the parts box's corners are: 0 for square", "box_corners")
	_row(steps, "Parts box corners", _box_corners)
	_outline = _colour_field("outline_colour", "The colour round the parts each step adds")
	_row(steps, "New parts outline", _outline)
	# pagetools: StudWorx's Highlight Width, 1 to 72. In the booklet's own
	# pixels, 5 a millimetre, so the band printed is the band shown.
	_outline_width = _spin(Vector2(BookletSheet.OUTLINE_WIDTH_RANGE), 1.0, " px",
		"How wide the band round the parts each step adds is, printed as shown: 5 px a millimetre",
		"outline_width")
	_row(steps, "Outline width", _outline_width)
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
	styles.columns = 2
	styles.add_theme_constant_override("h_separation", 12)
	styles.add_theme_constant_override("v_separation", 6)
	column.add_child(styles)
	var chosen := HBoxContainer.new()
	chosen.add_theme_constant_override("separation", 6)
	_style.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	var keep := HBoxContainer.new()
	keep.theme_type_variation = &"ButtonRow"
	_name = LineEdit.new()
	_name.placeholder_text = "Name this page"
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_submitted.connect(func(_text: String) -> void: _keep_style())
	keep.add_child(_name)
	_keep = Button.new()
	_keep.text = "Keep as a style"
	_keep.tooltip_text = "Keep this page by its name, to give another model in one choice"
	_keep.pressed.connect(_keep_style)
	keep.add_child(_keep)
	_row(styles, "", keep)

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
	if _dialog == null:
		return
	if _moved():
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
	grid.columns = 2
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
	if _filling or _moved():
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
	button.custom_minimum_size = Vector2(56, 28)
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
	grid.add_child(control)


func _spin(bounds: Vector2, step: float, suffix: String, tip: String, field: String) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = bounds.x
	spin.max_value = bounds.y
	spin.step = step
	spin.suffix = suffix
	spin.tooltip_text = tip
	spin.value_changed.connect(func(value: float) -> void:
		_apply({field: value / 100.0 if field == "parts" else value}))
	return spin


## Open, showing the model's page as it is set up: the open model's.
func open() -> void:
	if _dialog != null:
		return
	_generation = shell.world.generation()
	var dialog: BwDialog = BwDialog.create(self, "Page setup", "", "")
	dialog.width = WIDTH + 48.0
	dialog.body().add_child(_build())
	_dialog = dialog
	fill()
	_said.text = ""
	set_process(true)
	await dialog.ask()
	# Words typed and not entered are set as it closes.
	_set_texts()
	set_process(false)
	if _dialog == dialog:
		_dialog = null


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
	_filling = false


func _apply(fields: Dictionary) -> void:
	if _filling or _dialog == null:
		return
	if _moved():
		close()
		return
	var said: String = shell.page_setup(fields)
	shell.bar.say(said)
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
		_said.text = "Name the page first"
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
