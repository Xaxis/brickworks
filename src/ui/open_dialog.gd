## File › Open… (Ctrl+O): the models to open as cards, each its picture, its
## name, its bricks and when it was saved, in the look of the Library's and
## the start screen's (the theme's CardButton); From a file…, From the
## library… and Rename or delete saved models… at its head.
##
## It was a menu of words ("A barn owl — 1032 bricks", "Wizard's Tower — 10101
## bricks") with no pictures, opened beside the pointer: in the middle of the
## view at one size and at the window's right edge at another, and one press
## of Escape did not shut it, so the next click, meant for the status bar,
## opened a ten-thousand-brick model in a new tab (uxaudit3 #5). Now a dialog
## over the model (a sheet on a phone, BwPanel), in one place at every size,
## its × and one Escape closing it as every panel's do.
##
## The person's saved models first, newest first, then the examples that ship
## with the app. A card's picture is drawn from its file by the start screen's
## drawer and kept in its cache (StudioStart.picture_into), so a model drawn
## for one shows at once in the other; its place breathes until it comes.
##
## What a card or a head button chooses is the menu's own id (ModelBar:
## IMPORT, LIBRARY, MANAGE, or the model's place in the list it was given),
## so everything File › Open did, it does through the same _on_pick.
class_name OpenDialog
extends VBoxContainer

## The dialog's widest and tallest, in units.
const WIDE := 760.0
const TALL := 640.0
## A card's least width, its picture's height, and the gap between cards.
const CARD_LEAST := 160.0
const PICTURE_TALL := 104.0
const GAP := 8.0
## The examples' pictures, made once and shipped (tools/model_pictures.py).
const PICTURES := "res://assets/ui/models/"

## A card or a head button was pressed: ModelBar's id for it.
signal chose(id: int)

## Draws the model file at a path into a TextureRect: (rect, path) (Main's,
## the start screen's drawer).
var draw_picture: Callable = Callable()

var _scroll: ScrollContainer
var _list: VBoxContainer
var _grids: Array[GridContainer] = []
var _named: Dictionary = {}
var _head: HFlowContainer
var _manage: Button
## Where an open that failed is said (BwStateRow.error's look), under the head.
var _trouble: Control


func _ready() -> void:
	name = "OpenDialog"
	theme_type_variation = &"DialogColumn"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_head = HFlowContainer.new()
	_head.theme_type_variation = &"ButtonFlow"
	add_child(_head)
	_head_button("open_from_file", "From a file…", "folder_open",
		"An LDraw model (.ldr, .mpd), a Studio .io or an LDD .lxf", ModelBar.IMPORT)
	_head_button("open_from_library", "From the library…", "book",
		"Real sets and the gallery's models", ModelBar.LIBRARY)
	_manage = _head_button("open_manage", "Rename or delete…", "",
		"Rename your saved models, or delete those you no longer need", ModelBar.MANAGE)
	_manage.theme_type_variation = &"QuietButton"
	# A file chosen here that did not open, said at the head where it was
	# chosen, with Choose another file (trouble; ModelBar._not_a_model).
	add_to_group(&"open_dialog")
	_trouble = Control.new()
	_trouble.name = "open_trouble"
	_trouble.visible = false
	add_child(_trouble)
	_scroll = ScrollContainer.new()
	_scroll.name = "open_scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.theme_type_variation = &"DialogColumn"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_scroll.resized.connect(_lay_grids)


## A button at the dialog's head, choosing [param id].
func _head_button(key: String, words: String, picture: String, tip: String, id: int) -> Button:
	var button := Button.new()
	button.name = key
	button.text = words
	button.tooltip_text = tip
	button.theme_type_variation = &"SecondaryButton"
	# Its line picture in the theme's ink, light or dark, as the toolbar's.
	if not picture.is_empty():
		var dress := func() -> void:
			if button.has_theme_icon(StringName(picture), &"BwLineIcons"):
				button.icon = button.get_theme_icon(StringName(picture), &"BwLineIcons")
		button.theme_changed.connect(dress)
		dress.call()
	button.pressed.connect(func() -> void: chose.emit(id))
	_head.add_child(button)
	_named[key] = button
	return button


## The cards of [param entries] (ModelBar's list: the saved models, then the
## examples), each choosing its place in it; Rename or delete shown when
## [param manage] (any saved).
func fill(entries: Array, manage: bool) -> void:
	trouble("")
	_manage.visible = manage
	for key: String in _named.keys():
		if not key.begins_with("open_from_") and key != "open_manage":
			_named.erase(key)
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_grids.clear()
	var saved: Array = []
	var examples: Array = []
	for n: int in entries.size():
		var entry: ModelStore.Entry = entries[n]
		(examples if entry.example else saved).append(n)
	if saved.is_empty():
		_list.add_child(BwStateRow.empty(
			"Nothing saved yet: a model you save is here, newest first.", "", Callable(), 1))
	else:
		_section("Your models", saved, entries, "open_saved_%d")
	if not examples.is_empty():
		_section("Examples" if not saved.is_empty() else "Try one of these", examples, entries,
			"open_example_%d")
	_lay_grids.call_deferred()
	_scroll.scroll_vertical = 0


## A heading and its grid of cards, the [param places] of [param entries].
func _section(words: String, places: Array, entries: Array, key: String) -> void:
	var heading := Label.new()
	heading.text = words
	heading.theme_type_variation = &"SectionHeader"
	_list.add_child(heading)
	var grid := GridContainer.new()
	grid.theme_type_variation = &"FactGrid"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(grid)
	_grids.append(grid)
	for at: int in places.size():
		var place: int = places[at]
		var card: Button = _card(entries[place], place)
		grid.add_child(card)
		_named[key % at] = card
		# And by its model's name, for a check to pick a model as a person
		# picks it (cloud_library_flow): the first of a name.
		var called: String = "open_card:" + (entries[place] as ModelStore.Entry).name
		if not _named.has(called):
			_named[called] = card


## A model as a card: its picture, its name, its bricks and when it was saved.
func _card(entry: ModelStore.Entry, place: int) -> Button:
	var card := Button.new()
	card.theme_type_variation = &"CardButton"
	card.clip_contents = true
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.tooltip_text = tr("Open “%s”") % entry.name
	card.accessibility_name = entry.describe()
	var inside := VBoxContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pad: float = GAP
	inside.offset_left = pad
	inside.offset_top = pad
	inside.offset_right = -pad
	inside.offset_bottom = -pad
	card.add_child(inside)
	var frame := Control.new()
	frame.name = "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = Vector2(0, PICTURE_TALL)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.clip_contents = true
	inside.add_child(frame)
	var shown := TextureRect.new()
	shown.name = "Shown"
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(shown)
	# An example's picture ships with the app (tools/model_pictures.py), there
	# at once; a saved model's is its own (its gallery picture when it has a
	# link, else drawn from its file and kept), its place breathing until it
	# comes, never a blank card.
	# A saved model with no parts has nothing to draw: the drawer gave it no
	# picture and its card stood blank (uxfixB). It says it is empty, in the
	# theme's empty look.
	var shipped: String = PICTURES + entry.path.get_file().get_basename() + ".png"
	if entry.example and ResourceLoader.exists(shipped):
		shown.texture = load(shipped)
	elif entry.bricks <= 0 and not entry.example:
		BwStateRow.empty_picture(frame)
	elif draw_picture.is_valid():
		BwSkeleton.cover(frame, -1, 6.0)
		draw_picture.call(shown, entry.path)
	var called := Label.new()
	called.name = "NameLine"
	called.text = entry.name
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	called.clip_text = true
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inside.add_child(called)
	var facts := Label.new()
	facts.name = "FactsLine"
	facts.theme_type_variation = &"FieldHelp"
	facts.text = facts_of(entry)
	facts.clip_text = true
	facts.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inside.add_child(facts)
	var line: float = called.get_combined_minimum_size().y + facts.get_combined_minimum_size().y \
		+ 2.0 * float(inside.get_theme_constant(&"separation"))
	card.custom_minimum_size = Vector2(CARD_LEAST, PICTURE_TALL + line + pad * 2.0)
	card.pressed.connect(func() -> void: chose.emit(place))
	return card


## "61 parts · today at 07:48", an example's parts alone: the word the
## counts line, the site and the parts list use (uxaudit6 #10).
static func facts_of(entry: ModelStore.Entry) -> String:
	var bricks: String = TranslationServer.translate_plural("%d part", "%d parts", entry.bricks) % entry.bricks
	return bricks if entry.example else "%s · %s" % [bricks, ModelVersions.when_saved(entry.modified)]


## As many columns as cards of the least width fit, at least two; each card
## as wide as its column.
func _lay_grids() -> void:
	var room: float = _scroll.size.x - _scroll.get_v_scroll_bar().get_combined_minimum_size().x
	if room <= 0.0:
		return
	var gap: float = float(_grids[0].get_theme_constant(&"h_separation")) if not _grids.is_empty() else GAP
	var columns: int = maxi(2, floori((room + gap) / (CARD_LEAST + gap)))
	var wide: float = floorf((room - gap * (columns - 1)) / columns)
	for grid: GridContainer in _grids:
		grid.columns = columns
		for card: Control in grid.get_children():
			card.custom_minimum_size.x = minf(CARD_LEAST, wide)


## [param words], what went wrong with the file chosen, at the head under its
## buttons, and [param act_words] the way on ([param act]); "" takes it away.
## The error pattern's inline half (docs/APP_DESIGN_SYSTEM.md, Errors): the
## same sentence is kept in the bell's list.
func trouble(words: String, act_words: String = "", act: Callable = Callable()) -> void:
	if _trouble == null:
		return
	var at: int = _trouble.get_index()
	var old: Control = _trouble
	_named.erase("open_trouble_act")
	if words.is_empty():
		if old is BwStateRow:
			_trouble = Control.new()
			_trouble.name = "open_trouble"
			_trouble.visible = false
			add_child(_trouble)
			move_child(_trouble, at)
			remove_child(old)
			old.queue_free()
		return
	var row: BwStateRow = BwStateRow.empty(words, act_words, act)
	row.kind = BwStateRow.Kind.ERROR
	row.name = "open_trouble"
	add_child(row)
	move_child(row, at)
	remove_child(old)
	old.queue_free()
	_trouble = row
	if row.button != null:
		row.button.name = "open_trouble_act"
		_named["open_trouble_act"] = row.button


## What the head says went wrong, "" for nothing.
func trouble_words() -> String:
	return (_trouble as BwStateRow).words.text if _trouble is BwStateRow else ""


## Where each control is, for a check to press it as a person does.
func controls_by_name() -> Dictionary:
	if not is_visible_in_tree():
		return {}
	var named: Dictionary = {}
	for key: String in _named:
		var control: Control = _named[key]
		if is_instance_valid(control) and control.is_visible_in_tree():
			named[key] = control
	var held: BwPanel = BwPanel.of(self)
	if held != null and held.dialog != null:
		named["open_done"] = held.dialog.close_button()
	return named


## What a browser check cannot read off the canvas.
func page_state() -> Dictionary:
	var pictured: int = 0
	var cards: int = 0
	var empty: int = 0
	for grid: GridContainer in _grids:
		for card: Node in grid.get_children():
			cards += 1
			var shown: TextureRect = card.find_child("Shown", true, false) as TextureRect
			if shown != null and shown.texture != null:
				pictured += 1
			elif card.find_child("StateEmptyPicture", true, false) != null:
				empty += 1
	return {"open": is_visible_in_tree(), "cards": cards, "pictured": pictured, "empty": empty,
		"columns": _grids[0].columns if not _grids.is_empty() else 0}
