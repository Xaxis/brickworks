## The parts browser (partsdock, 12-06): find any brick in a second, by name,
## number, size, a builder's own word or its colour, and take it into the
## model by dragging it there or by a click.
##
## One component, mounted by the studio in its left dock and by the phone as
## its Parts sheet (by_finger). It holds the parts and nothing else: the
## colour for new parts is a small swatch in its header, the full colour grid
## is the inspector's (colours_wanted), and position and making parts are
## elsewhere. What today's bin did around the list (Make a part, Print,
## Stickers, eight filter chips, the X/Y/Z editor, the colour grid, sentences
## of prose) is not here.
##
## - Search first. The field is at the top and answers as a key is typed: the
##   catalogue's own ranked search (PartLibrary.search, PartSearch: names,
##   numbers, sizes, BrickLink and Rebrickable names, builders' nicknames,
##   misspellings, element numbers), run on a worker where there are threads
##   so the window keeps drawing, over every one of the catalogue's parts. A
##   colour named in it ("red 2x4") draws the tiles in that colour and takes
##   it with the part. Enter takes the first part; the arrows walk the tiles.
## - Places the person controls, never reordered by use: All, Recent,
##   Favourites and Fits (what fits the selection), then the kinds of part in
##   a strip, the catalogue's own order with the everyday ones first.
## - Large pictures in a virtualised grid: only the tiles in sight exist (a
##   pool of a screenful and a row, rebound as it scrolls), or a list. A
##   part's printed and stickered versions fold under its tile, their count
##   at its corner; pressed, they open after it.
## - A tile dragged into the model, or clicked to take it in hand, goes
##   through the very handlers today's bin does: the same signals
##   (part_chosen, part_drag_moved, part_dropped), connected by Main to the
##   same functions, so the model's bytes are the same.
## - What the bin had besides (dockfill, 12-06), each the browser's way:
##   Techniques and New under More…, the constructions as tiles, one held
##   whole by a click (construction_chosen); the camera in the search field,
##   a photo's part found by Brickognize and listed in the photo's colour; an
##   element number's colour taken as a colour word's is; and the part in
##   hand at the dock's foot with every colour it comes in, each swatch saying
##   in how many sets (PartsBin.swatch_tip), a click making it the colour.
##
## Styled by its Theme alone, each control by its role (theme_type_variation,
## ParsDockLook); no control overrides a colour, a box or a size of its own.
class_name PartsDock
extends PanelContainer

const Look := preload("res://src/ui/parts_dock_look.gd")
## The inspector's swatch, a square of the colour ringed when chosen: the
## palette's, so the two read as one (desk.png).
const SelectionCard := preload("res://src/ui/studio/selection_card.gd")

## A part was taken in hand: by a click on its tile, at the start of a drag,
## or by Enter. Main's _on_part_chosen, as the bin's.
signal part_chosen(part_id: String)
## A part dragged out of the dock moved to [param at] (the window's
## coordinates), and was let go at [param at].
signal part_drag_moved(at: Vector2)
signal part_dropped(at: Vector2)
## The colour for new parts was chosen here: in the header's few, or by a
## colour named in the search and a part taken from it.
signal color_chosen(color_code: int)
## A swatch of the palette pressed by hand, once the colour in hand is that
## colour: what is selected takes it too (Main.pick_colour), as the bin's
## and the phone's do. The palette only set the colour in hand, so 61 parts
## selected and Blue pressed painted nothing (uxaudit4 item 1).
signal swatch_pressed(color_code: int)
## The swatch or "All N colours" was pressed ([param from]): every colour is
## wanted, in the one picker by it (Main._colours_for_parts; a phone's
## Colour sheet, PhoneShell).
signal colours_wanted(from: Control)
## A part was taken by the keyboard: the keys are the model's now.
signal chose_by_keyboard
## A construction was chosen under Techniques: its parts as Carry holds them,
## held whole by Main (Verbs.hold), as the bin's were.
signal construction_chosen(parts: Array, name: String)

const ALL := "All"
const RECENT := "Recent"
const FAVOURITES := "Favourites"
const FITS := "Fits"
## The worked constructions (Techniques: a window in a wall, a hinged door…),
## as tiles, each held whole by a click.
const TECHNIQUES := "Techniques"
## The parts first made in the catalogue's last two years (PartsBin.newest).
const NEW := "New"
## The places under More…, above every kind of part: a press further away
## than the strip's four, as they are wanted less often.
const MORE_PLACES: Array[String] = [TECHNIQUES, NEW]
## A construction's picture's key with the thumbnails (PartsBin's TECHNIQUE).
const TECHNIQUE_KEY := "technique:"
## The palette at the foot (desk.png): the app's Common 20 (PartsBin.COMMON),
## ten across at a desk in two rows; under a finger one row of as many as fit
## (PartsBin.common_row). Every other colour is the link's ("All colours").
const PALETTE: Array[int] = PartsBin.COMMON
const PALETTE_ACROSS := 10
## How sure Brickognize must be of a photo's colour for it to be taken.
const PHOTO_COLOUR_LEAST := 0.3
## What could stand in the selection's place (Replace…): listed and swapped
## by the bin's own Like this ([member like_parts], [member like_swap]), as it
## has no chip of its own. Under the studio's frame Replace… set the bin,
## folded out of sight, to Like this, and the browser in its place listed
## nothing like it: a click took a part in hand and swapped nothing (ngint).
const LIKE := "Like this"
## Like this's parts for the words asked, best first (PartsBin's).
var like_parts: Callable
## A part clicked in Like this: the selection swapped for it (PartsBin's).
var like_swap: Callable
## The part Like this is about now (PartsBin's: it follows the selection).
var like_of: Callable
## What Like this or Fits was last listed for ([method _about]).
var _listed_about: String = ""
## Each change of the selection counted, and the count and part in hand Fits'
## parts were last read at ([method _moved]).
var _selection_moves: int = 0
var _fits_read: String = ""
## The person's own palettes (APP_UX6 palettes), beside Favourites: named
## sets of parts in their colours and whole sub-assemblies, kept for every
## model (PartShelf). Under the studio's frame the old bin that had them is
## out of sight, and nothing else made or opened one (stickerai's audit).
const PALETTES := "Palettes"
## The places, in this order always.
const PLACES: Array[String] = [ALL, RECENT, FAVOURITES, PALETTES, FITS]
## Under a finger the strip holds what fits whole and the rest go under
## More… (_fit_strip): Fits before Palettes there, so a phone's strip keeps
## the four it had and Palettes is More…'s first where there is no room.
const FINGER_PLACES: Array[String] = [ALL, RECENT, FAVOURITES, FITS, PALETTES]
## How each place is said on its chip.
const PLACE_WORDS: Dictionary = {ALL: "All", RECENT: "Recent", FAVOURITES: "Favourites", PALETTES: "Palettes",
	FITS: "Fits", TECHNIQUES: "Techniques", NEW: "New parts"}
## The kinds of part that lead the strip, when the catalogue has them; the
## rest follow by how many parts each holds. Never reordered by use. A
## person's own first, once they have any (Make a part…, Print…), as the bin
## had them: the browser had dropped them to the end of More…, after kinds of
## thousands, where a part just made was hard to find again (polish4, from
## element_probe's "Custom has its own button").
const LEADING: Array[String] = ["My prints", "My stickers", "Custom", "Brick", "Plate", "Tile", "Slope",
	"Technic", "Wedge", "Bracket", "Arch", "Hinge", "Panel", "Window", "Door", "Minifig", "Plant", "Animal"]
## How many kinds the strip shows before "More".
const KINDS_SHOWN := 12
## At a desk, the kinds wrapping under the places before More… (studio2).
const KINDS_AT_DESK := 6
## A tile's least width, in units, at a desk and under a finger: three across
## a 320-unit dock.
## 70: three across in the studio's left panel at its 288 and at the 260 it
## narrows to under 1200 across (studio2, docs/STUDIO_LAYOUT.md). At 80 the
## narrow panel held two tiles twice the size (uxaudit2, 1024 x 768).
const TILE_LEAST := 70.0
## 96: three across a phone's sheet at 360 points as at 390 and 430
## (phone.png); at 108 a 360 phone had two, each tile half the sheet.
const TILE_FINGER := 96.0
## A finger's tile's picture, as tall as this share of its width.
const FINGER_PICTURE := 0.62
## A target under a finger, each way (Phone.TARGET, in the dock's units, which
## a phone's sheet draws by the point).
const FINGER := 44.0
## Room under a tile's picture for its name (two lines) and number.
const TILE_WORDS := 56.0
## Folded on a short sheet (fold_filters): the name's two lines alone, under a
## picture this share of the tile's width.
const TILE_WORDS_FOLDED := 38.0
const FOLDED_PICTURE := 0.55
## A row of the list, at a desk and under a finger.
const ROW_TALL := 48.0
const ROW_FINGER := 60.0
## The gap between tiles.
const GAP := 4.0
## How far the pointer goes with the button down before it is a drag.
const DRAG_START := 8.0
## The parts in the small index searched on the frame as a key is typed (All's
## order, the most used first), and how many of them it lists: a first letter
## ranked over the whole catalogue is 100 to 150 ms on a loaded box, over
## these a few ms.
const QUICK_PARTS := 2500
const QUICK_FIRST := 60
## The commands the browser adds to the command registry (cmdregistry), by
## id: [words, key]. run_command(id) runs one. An adapter until the
## registry lands, which reads this table.
const COMMANDS: Dictionary = {
	"search_parts": ["Search parts", "Ctrl+Shift+F"],
	"favourite_part": ["Favourite", "F"],
	"show_variants": ["Show variants", "V"],
	"palettes": ["Parts palettes", ""],
	"new_palette": ["New parts palette", ""],
	"palette_keep": ["Keep the selection in a palette", ""],
	"palette_take_out": ["Take it out of the palette", "Delete"],
}

var library: PartLibrary
var thumbnails: PartThumbnails
var builder: Builder
## Laid out for a finger: bigger tiles, a drag scrolls, a tap takes.
var by_finger: bool = false
## Dark or light, the app's theme of the moment.
var dark: bool = true:
	set(value):
		dark = value
		if is_inside_tree():
			_dress()
## Tiles or a list.
var as_list: bool = false

## How long the last list took, from the key that asked for it to its tiles
## bound in the grid, ms; and what was asked. A check reads them.
var answered_ms: float = -1.0
var answered_for: String = ""
## How long the first results for what was asked took (the small index's,
## or the whole list's where it had none), ms.
var first_ms: float = -1.0
## Each answer's time, in order, for a check: [query, ms].
var answers: Array = []

var _search: LineEdit
var _swatch: Button
var _grid_button: Button
var _list_button: Button
var _place_chips: Dictionary = {}
var _kind_chips: Dictionary = {}
var _kinds_scroll: ScrollContainer
var _kinds_row: Container
var _more_kinds: Button
var _kinds_panel: PanelContainer
var _kinds_flow: HFlowContainer
var _status: Label
var _grid: Grid

var _query: String = ""
var _place: String = ALL
var _kind: String = ""
## What the list holds, in order: each [PartInfo, how many versions fold
## under it, how deep it is (1 for a version opened under its part)].
var _items: Array = []
var _found: Array[PartLibrary.PartInfo] = []
var _folds: Dictionary = {}       ## plain part id -> Array of its versions found
var _open: Dictionary = {}        ## plain part id -> true, its versions shown
var _named_colour: int = -1       ## a colour named in the search, or -1
var _named_colour_words: String = ""
var _colour_names: Dictionary = {} ## lower-case colour name -> code
var _kinds: Array[String] = []
var _kind_counts: Dictionary = {}
var _all_cache: Array = []
var _fits_cache: Array = []
## The colour the swatch and the tiles were last shown in ([method _show_colour]).
var _held_colour: int = -1
## The colour for new parts where there is no builder to hold it.
var _own_colour: int = -1
var _lit: String = ""
var _asked_at: int = 0
var _waiting_index: bool = false
var _task: int = -1
var _task_out: Array = []
var _task_next: Variant = null
var _quick: PartSearch = null
var _quick_task: int = -1
var _quick_out: Array = []
var _first_due: bool = false
var _listing: int = 1 << 24
var _drag_from: Vector2 = Vector2.INF
var _drag_part: String = ""
var _drag_cell: Cell = null
## The places under More… ([constant MORE_PLACES]), in their row there.
var _more_places: HFlowContainer
## Under a finger, each of the strip's places again under More…, shown
## there while the strip has no room for it whole ([method _fit_strip]).
var _place_twins: Dictionary = {}
## The latest year the catalogue has a part first made in (New lists from it;
## 0 where it says none, and New is not offered), and New's parts.
var _new_latest: int = 0
var _new_cache: Array = []
## The constructions offered to the thumbnails, by name.
var _offered: Dictionary = {}
## The assistant's model reader, which writes a construction's LDraw
## (Techniques.as_ldraw): the dock's own, made the first time.
var _reading: Node
## The camera in the search field, the picker it opens, Brickognize, and its
## question before the first photo (BwDialog) while it is up.
var _photo_button: Button
## The chips folded into one button beside the search, where a sheet is short
## ([method fold_filters]): it names the place or kind shown, and opens them.
var _filter: Button
var folded: bool = false
## A phone's sheet held upright (PhoneShell), as phone.png draws it: its tiles
## short with their names alone, and the count line only where nothing is
## listed, so its half stop shows two rows of parts. It showed one under the
## chips, the count and the colours (uxaudit6 item 2). Set before it is laid.
var compact: bool = false:
	set(value):
		if compact == value:
			return
		compact = value
		if _status != null:
			_say(_status.text, _status.tooltip_text)
		if _grid != null and _grid.is_inside_tree():
			_grid.relayout(false)
var _picker: PickImage
var _brickognize: Brickognize
var _telling: BwDialog
## A photo's guesses shown, part id -> how sure; empty once anything else is.
var _guesses: Dictionary = {}
## The part in hand at the foot: its name, its line, its colours.
var _hand: PanelContainer
var _hand_chip: TextureRect
var _hand_name: Label
var _hand_all: Button
var _hand_colours: GridContainer
var _hand_of: String = "-"
var _hand_colour: int = -1
## The dock's width the palette was laid out at.
var _hand_width: int = -1
## At a desk the colours are the second region of a split under the parts
## (BwSplit, splitpanel): their top edge drags. One row (the colour in use
## and the colours last used), two out of the box (the most built with), more
## rows as it is pulled up, then from [constant PICKER_FROM] the whole
## picker (ColourPicker, the one the inspector's All colours shows) with its
## search and groups. All colours grows it to the panel's height, and back.
## The owner, 12-09: the colours under Parts could not be made taller, and
## All colours was a second picker apart: "bad, inconsistent ui/ux".
var _split: BwSplit
## The colours' height from which the whole picker shows in place of rows.
const PICKER_FROM := 240.0
## The picker in the colours' place, made the first time there is room.
var _docked: ColourPicker
## How the colours are shown now: rows of swatches (how many), or the picker.
var _hand_rows: int = 2
var _picker_on: bool = false
## The colours' height and fold before All colours grew them, to go back to.
var _tall_before: float = -1.0
var _folded_before: bool = false
## Dresses a picker as the inspector's is (Main._dress_picker): the part
## whose colours lead, the colour lit, "Only parts made in it".
var dress_picker: Callable
## The picker shown in place, for Main's checks and keys (its _colour_picker).
signal picker_shown(picker: ColourPicker)
## The part and colour the docked picker was last dressed for.
var _picker_for: String = "-"
## The old bin, kept as the model of a set built from (PartsBin.build_from:
## the set's parts, what is left of each as the model is built, a booklet
## followed), which the browser shows: Main's _bin. My collection's Build
## from, /app?parts= and a set's number typed reach it; under the studio's
## frame its own column is out of sight, so nothing showed (dockfill).
var set_source: Node
## The set's line: what is built from, how much is left, Build from it (a
## set typed), All parts, the booklets to follow, and the step followed.
var _set_line: PanelContainer
var _set_words: Label
var _set_count: Label
var _set_go: Button
var _set_back: Button
var _set_models: HFlowContainer
var _step_line: HBoxContainer
var _step_back: Button
var _step_words: Label
var _step_on: Button
var _step_stop: Button
## The bin's set line as last shown; the set built from (its title, "" for
## none), what orders its list (its title, step and booklet), and the
## world's revision its counts were made at.
var _set_said: String = ""
var _set_title: String = ""
var _set_order: String = ""
var _set_counted: int = -2
## Main's verbs (EditVerbs): a double-click swaps the selection through its
## Replace, as the bin's did.
var verbs: EditVerbs
## What was selected, and the tool in use, as a tile was first pressed: what
## a double-click acts on, before that press took the part in hand.
var _pressed_on := PackedInt64Array()
var _pressed_mode: String = ""
## "Only parts made in it" and the colour, as the list was last made by them.
var _only_was: String = ""
## How long a double-click waits for a part's shape to be fetched (the web).
const FETCH_WAIT_MS := 8000


## Another language chosen: what the dock put together from words said in
## the last one (a colour's name, a place's on More, the filter's line)
## said again in this one. Its plain words are English, said as drawn.
func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or _swatch == null or library == null:
		return
	_show_colour(true)
	_hand_colour = -1
	if _hand_colours != null:
		_show_hand()
	# Each kind's chip ("Antenne  8" under Spanish) and a menu chip's words.
	for holder: Node in [_kinds_row, _kinds_flow, _palette_line]:
		if holder == null:
			continue
		for chip: Node in holder.find_children("*", "Button", true, false):
			if chip.has_meta(&"kind"):
				var kind: String = str(chip.get_meta(&"kind"))
				var said: String = kind_said(kind)
				(chip as Button).text = "%s  %s" % [said, Language.grouped(int(_kind_counts.get(kind, 0)))] \
					if bool(chip.get_meta(&"counted", false)) else said
			elif chip.has_meta(&"words"):
				(chip as Button).text = tr(str(chip.get_meta(&"words")))
				(chip as Control).accessibility_name = tr(str(chip.get_meta(&"words")))
	if _more_kinds != null:
		_light_places()
		_spread_kinds()
	# The tiles' names, tips and counts, bound again; the line under them.
	if _grid != null:
		_grid.relayout(true)
	_say_status()


func _ready() -> void:
	name = "PartsDock"
	# Under a finger it is always in a sheet (PhoneShell's Parts sheet), whose
	# face is its face: its own panel inside the sheet was a frame inside a
	# frame (phonelook, 12-07).
	theme_type_variation = &"DockInSheet" if by_finger else &"Dock"
	add_to_group(BwTheme.FOLLOWS)
	_build()
	# The part in hand's swatches laid out again for the dock's new width.
	resized.connect(func() -> void: _hand_of = "-")
	# Dressed by setting it: the theme of the moment, light or dark.
	dark = BwTheme.dark
	set_process(true)
	if library != null:
		if library.has_signal("loaded") and not library.loaded.is_connected(_on_catalogue):
			library.loaded.connect(_on_catalogue)
		_on_catalogue(library.parts.size())


## Light or dark changed for everything at once (BwTheme.set_dark).
func retheme() -> void:
	dark = BwTheme.dark


func _build() -> void:
	var column := VBoxContainer.new()
	column.name = "Column"
	add_child(column)

	# The header: the dock's name, the colour for new parts, tiles or a list.
	var head := PanelContainer.new()
	head.name = "Head"
	head.theme_type_variation = &"DockHeader"
	column.add_child(head)
	var head_row := HBoxContainer.new()
	head.add_child(head_row)
	var title := Label.new()
	title.name = "Title"
	title.theme_type_variation = &"DockTitle"
	title.text = "Parts"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head_row.add_child(title)
	_swatch = _icon_button("Swatch", "")
	_swatch.theme_type_variation = &"SwatchButton"
	_swatch.pressed.connect(_on_swatch.bind(_swatch))
	head_row.add_child(_swatch)
	_grid_button = _icon_button("AsTiles", "tiles")
	_grid_button.toggle_mode = true
	_grid_button.tooltip_text = "Show the parts as tiles"
	_grid_button.pressed.connect(func() -> void: set_as_list(false))
	head_row.add_child(_grid_button)
	_list_button = _icon_button("AsList", "list")
	_list_button.toggle_mode = true
	_list_button.tooltip_text = "Show the parts as a list"
	_list_button.pressed.connect(func() -> void: set_as_list(true))
	head_row.add_child(_list_button)

	var body := MarginContainer.new()
	body.name = "Body"
	body.theme_type_variation = &"DockBodyInSheet" if by_finger else &"DockBody"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var inner := VBoxContainer.new()
	inner.name = "Inner"
	body.add_child(inner)

	# Search first.
	_search = LineEdit.new()
	_search.name = "Search"
	# The field with room at its end for the camera (SearchField), which
	# sits in it as its clear button does.
	_search.theme_type_variation = &"SearchField"
	_search.clear_button_enabled = true
	# Words that fit the field (desk.png): the examples it was given ran
	# past its end, cut at "slope 45,"; they are its tooltip.
	_search.placeholder_text = "Search parts"
	_search.tooltip_text = "Search parts: 2x4, slope 45, 3001, red"
	_search.accessibility_name = tr("Search parts")
	_search.text_changed.connect(_on_typed)
	_search.text_submitted.connect(func(_text: String) -> void: take_first())
	_search.gui_input.connect(_search_keys)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The search and, where the chips are folded (fold_filters), the one
	# button that holds them beside it.
	var search_row := HBoxContainer.new()
	search_row.name = "SearchRow"
	inner.add_child(search_row)
	search_row.add_child(_search)
	_filter = Button.new()
	_filter.name = "Filter"
	_filter.theme_type_variation = &"Chip"
	_filter.toggle_mode = true
	_filter.focus_mode = Control.FOCUS_ACCESSIBILITY
	_chevron(_filter)
	_filter.visible = false
	_filter.toggled.connect(func(open: bool) -> void:
		_kinds_panel.visible = open
		_more_kinds.set_pressed_no_signal(open))
	search_row.add_child(_filter)
	_photo_button = _icon_button("Photo", "photo")
	_photo_button.tooltip_text = "Find a part from a photo of it"
	_photo_button.accessibility_name = tr("Find a part from a photo")
	_photo_button.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_photo_button.offset_left = -Look.SEARCH_END
	_photo_button.offset_right = 0.0
	_photo_button.custom_minimum_size = Vector2.ZERO
	_photo_button.pressed.connect(_ask_photo)
	_search.add_child(_photo_button)

	# Building from a set: its line under the search, shown while a set is
	# built from or offered (a set's number typed).
	_set_line = PanelContainer.new()
	_set_line.name = "SetLine"
	_set_line.theme_type_variation = &"DockBanner"
	_set_line.visible = false
	inner.add_child(_set_line)
	var set_column := VBoxContainer.new()
	_set_line.add_child(set_column)
	var set_row := HBoxContainer.new()
	set_column.add_child(set_row)
	var set_said := VBoxContainer.new()
	set_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_row.add_child(set_said)
	_set_words = _line_label("SetWords", &"TileName")
	set_said.add_child(_set_words)
	_set_count = _line_label("SetCount", &"StatusText")
	set_said.add_child(_set_count)
	_set_go = _chip("SetBuild", "")
	_set_go.pressed.connect(func() -> void:
		if set_source != null:
			set_source.call("_take_offer"))
	set_row.add_child(_set_go)
	_set_back = _chip("SetBack", "All parts")
	_set_back.tooltip_text = "Every part again, the set let go"
	_set_back.pressed.connect(func() -> void:
		if set_source != null:
			set_source.call("leave_set"))
	set_row.add_child(_set_back)
	_set_models = HFlowContainer.new()
	_set_models.name = "SetModels"
	set_column.add_child(_set_models)
	_step_line = HBoxContainer.new()
	_step_line.name = "StepLine"
	set_column.add_child(_step_line)
	_step_back = _icon_button("StepBack", "")
	_step_back.text = "‹"
	_step_back.tooltip_text = "The step before"
	_step_back.pressed.connect(func() -> void:
		if set_source != null:
			set_source.call("turn_step", -1))
	_step_line.add_child(_step_back)
	_step_words = _line_label("StepWords", &"StatusText")
	_step_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step_line.add_child(_step_words)
	_step_on = _icon_button("StepOn", "")
	_step_on.text = "›"
	_step_on.tooltip_text = "The next step"
	_step_on.pressed.connect(func() -> void:
		if set_source != null:
			set_source.call("turn_step", 1))
	_step_line.add_child(_step_on)
	_step_stop = _chip("StepStop", "Stop")
	_step_stop.tooltip_text = "Stop following the booklet"
	_step_stop.pressed.connect(func() -> void:
		if set_source != null:
			set_source.call("stop_booklet"))
	_step_line.add_child(_step_stop)

	# The places, then the kinds of part.
	# At a desk they wrap, never cut at the column's edge (studio2: "Fits"
	# was cut in half at 288); a finger's sheet keeps its strip across.
	# Under a finger the places lead the kinds' strip, one row of chips across
	# the sheet (phone.png: All, Bricks, Plates…): two strips took 88 points
	# of a half sheet, and its first row of tiles was cut.
	# Made out of the tree and moved into the kinds' line below, so a chip
	# enters the tree once (the settle guard: three times in a frame is a
	# layout that never settles).
	var places: Container = HBoxContainer.new()
	places.name = "Places"
	for place: String in _places_in_order():
		var chip := Button.new()
		chip.name = "Place" + place
		chip.theme_type_variation = &"Chip"
		chip.toggle_mode = true
		chip.focus_mode = Control.FOCUS_ACCESSIBILITY
		chip.text = str(PLACE_WORDS[place])
		chip.tooltip_text = _place_tip(place)
		chip.pressed.connect(show_place.bind(place))
		chip.set_meta(&"place", place)
		places.add_child(chip)
		_place_chips[place] = chip
	# The kinds in a strip that moves across, More at its end where it is
	# always seen.
	var kinds_line: Container = HBoxContainer.new() if by_finger else HFlowContainer.new()
	kinds_line.name = "KindsLine"
	inner.add_child(kinds_line)
	_kinds_scroll = ScrollContainer.new()
	_kinds_scroll.name = "Kinds"
	_kinds_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kinds_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_kinds_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_kinds_scroll.gui_input.connect(_kinds_wheel)
	if by_finger:
		kinds_line.add_child(_kinds_scroll)
		_kinds_row = HBoxContainer.new()
		_kinds_scroll.add_child(_kinds_row)
		for chip: Node in places.get_children():
			places.remove_child(chip)
			_kinds_row.add_child(chip)
		places.free()
		# Only chips that fit whole, fitted again as the strip's width changes,
		# More… in the strip straight after the last of them (_fit_strip).
		_kinds_scroll.resized.connect(_fit_strip)
	else:
		# The kinds in the same wrapping line, More… after them, and the places
		# leading it as a finger's strip has them: in a line of their own, the
		# fifth (Palettes) wrapped Fits alone onto a second row at 288, a row
		# of tiles less at 1280 x 720 (palettes).
		_kinds_row = kinds_line
		for chip: Node in places.get_children():
			places.remove_child(chip)
			_kinds_row.add_child(chip)
		places.free()
	_more_kinds = Button.new()
	_more_kinds.name = "MoreKinds"
	_more_kinds.theme_type_variation = &"Chip"
	_more_kinds.toggle_mode = true
	_more_kinds.focus_mode = Control.FOCUS_ACCESSIBILITY
	_more_kinds.text = "More…"
	_more_kinds.toggled.connect(func(open: bool) -> void: _kinds_panel.visible = open)
	# Under a finger in the strip, after its last whole chip (phone.png); at a
	# desk after the kinds in the line that wraps.
	(_kinds_row if by_finger else kinds_line).add_child(_more_kinds)
	_kinds_panel = PanelContainer.new()
	_kinds_panel.name = "AllKinds"
	_kinds_panel.theme_type_variation = &"Popover"
	_kinds_panel.visible = false
	inner.add_child(_kinds_panel)
	var more_column := VBoxContainer.new()
	_kinds_panel.add_child(more_column)
	# Techniques and New first, then every kind of part.
	var places_head := Label.new()
	places_head.theme_type_variation = &"SectionHeader"
	places_head.text = "Places"
	more_column.add_child(places_head)
	_more_places = HFlowContainer.new()
	_more_places.name = "MorePlaces"
	more_column.add_child(_more_places)
	# Under a finger the strip's places too, each shown here while the strip
	# has no room for it whole (_fit_strip).
	if by_finger:
		for place: String in FINGER_PLACES:
			var twin := Button.new()
			twin.name = "MorePlace" + place
			twin.theme_type_variation = &"Chip"
			twin.toggle_mode = true
			twin.focus_mode = Control.FOCUS_ACCESSIBILITY
			twin.text = str(PLACE_WORDS[place])
			twin.tooltip_text = _place_tip(place)
			twin.visible = false
			twin.pressed.connect(func() -> void:
				_kinds_panel.visible = false
				_more_kinds.set_pressed_no_signal(false)
				show_place(place))
			_more_places.add_child(twin)
			_place_twins[place] = twin
	for place: String in MORE_PLACES:
		var chip := Button.new()
		chip.name = "Place" + place
		chip.theme_type_variation = &"Chip"
		chip.toggle_mode = true
		chip.focus_mode = Control.FOCUS_ACCESSIBILITY
		chip.text = str(PLACE_WORDS[place])
		chip.tooltip_text = _place_tip(place)
		chip.pressed.connect(func() -> void:
			_kinds_panel.visible = false
			_more_kinds.set_pressed_no_signal(false)
			show_place(ALL if _place == place else place))
		_more_places.add_child(chip)
		_place_chips[place] = chip
	var kinds_head := Label.new()
	kinds_head.theme_type_variation = &"SectionHeader"
	kinds_head.text = "Kinds of part"
	more_column.add_child(kinds_head)
	var kinds_scroll := BwScroll.new()
	kinds_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kinds_scroll.custom_minimum_size.y = 180.0
	more_column.add_child(kinds_scroll)
	_kinds_flow = HFlowContainer.new()
	_kinds_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kinds_scroll.add_child(_kinds_flow)

	# Palettes' line under the chips while Palettes is shown.
	_build_palette_line(inner)

	_status = Label.new()
	_status.name = "Status"
	_status.theme_type_variation = &"StatusText"
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# Its tooltip, the whole line (_say), heard by the pointer.
	_status.mouse_filter = Control.MOUSE_FILTER_PASS
	_status.accessibility_live = AccessibilityServer.LIVE_POLITE
	inner.add_child(_status)

	_grid = Grid.new()
	_grid.name = "Grid"
	_grid.dock = self
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(_grid)

	# The colour palette at the foot (desk.png): the colour for new parts, its
	# swatch and name, one link to every colour, and the colours most built
	# with, ten across; a click on one paints what is selected, or with
	# nothing selected makes it the colour for new parts (Main.pick_colour).
	# Never a part: the part in hand is lit in the grid.
	_hand = PanelContainer.new()
	_hand.name = "Palette"
	# At a desk under the split's line, which is its one line (DockFootSplit).
	_hand.theme_type_variation = &"DockFootInSheet" if by_finger else &"DockFootSplit"
	column.add_child(_hand)
	var hand_column := VBoxContainer.new()
	hand_column.name = "PaletteColumn"
	hand_column.theme_type_variation = &"ButtonStack"
	_hand.add_child(hand_column)
	var hand_row := HBoxContainer.new()
	hand_row.theme_type_variation = &"TitleRow"
	hand_column.add_child(hand_row)
	_hand_chip = TextureRect.new()
	_hand_chip.name = "PaletteColour"
	_hand_chip.custom_minimum_size = Vector2(22, 22)
	_hand_chip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hand_chip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hand_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hand_row.add_child(_hand_chip)
	_hand_name = Label.new()
	_hand_name.name = "PaletteName"
	_hand_name.theme_type_variation = &"DockTitle"
	_hand_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hand_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hand_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hand_row.add_child(_hand_name)
	_hand_all = Button.new()
	_hand_all.name = "PaletteAll"
	_hand_all.theme_type_variation = &"QuietButton"
	_hand_all.focus_mode = Control.FOCUS_ACCESSIBILITY
	_hand_all.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hand_all.tooltip_text = "Every colour, with the sets each comes in"
	_hand_all.pressed.connect(_all_pressed)
	hand_row.add_child(_hand_all)
	_hand_colours = GridContainer.new()
	_hand_colours.name = "PaletteColours"
	_hand_colours.columns = PALETTE_ACROSS
	# Left and Right walk the colours in order (toolcolumn): the engine's
	# nearest to the right of a row's first swatch was a part's tile.
	FocusGuard.along(_hand_colours)
	hand_column.add_child(_hand_colours)
	# At a desk: the parts over the colours, split by one handle (BwSplit).
	# Under a finger the browser is a sheet's, its colours the Colour sheet's.
	if not by_finger:
		_hand_all.toggle_mode = true
		_split = BwSplit.make("parts_colours", body, _hand, 96.0, "Colours")
		_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(_split)
		hand_row.add_child(_split.fold_button())
		_split.laid.connect(_fit_hand)
		_split.folded.connect(func(_folded: bool) -> void: _fit_hand(_split.second_tall()))
		body.minimum_size_changed.connect(_size_split, CONNECT_DEFERRED)
		hand_row.minimum_size_changed.connect(_size_split, CONNECT_DEFERRED)
		_size_split.call_deferred()


## Each control's look from the theme of the moment (dark or light), and the
## pictures drawn for it.
func _dress() -> void:
	# Under a finger no words under 12 (Phone.LEAST_TEXT): the tiles' numbers
	# and counts are the desk's 11 (Look.finger).
	theme = Look.finger(dark) if by_finger else Look.theme(dark)
	var tall: float = 18.0
	_grid_button.icon = _tool_icon("tiles", tall)
	_list_button.icon = _tool_icon("list", tall)
	_photo_button.icon = _tool_icon("photo", 16.0)
	_grid_button.set_pressed_no_signal(not as_list)
	_list_button.set_pressed_no_signal(as_list)
	_show_colour(true)
	if _grid != null:
		_grid.dress()
	_hand_of = "-"
	# The chips' widths are the new theme's.
	_fit_strip.call_deferred()


## The places in the order this dock lays them: a desk's, or a finger's.
func _places_in_order() -> Array[String]:
	return FINGER_PLACES if by_finger else PLACES


func _icon_button(called: String, _picture: String) -> Button:
	var button := Button.new()
	button.name = called
	button.theme_type_variation = &"IconButton"
	button.focus_mode = Control.FOCUS_ACCESSIBILITY
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(30, 30)
	button.expand_icon = false
	return button


func _chip(called: String, words: String) -> Button:
	var chip := Button.new()
	chip.name = called
	chip.theme_type_variation = &"Chip"
	chip.focus_mode = Control.FOCUS_ACCESSIBILITY
	chip.text = words
	return chip


## A line of words in the set's line, its tooltip shown (a label's own takes
## no pointer), cut short with an ellipsis.
func _line_label(called: String, role: StringName) -> Label:
	var label := Label.new()
	label.name = called
	label.theme_type_variation = role
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _tool_icon(called: String, tall: float) -> Texture2D:
	var path: String = "res://assets/ui/tools/%s.svg" % called
	if not ResourceLoader.exists(path):
		return null
	return Icons.icon_for(path, tall, Icons.density(self))


## The catalogue is here (at once on a desktop, later on the web): the kinds
## counted, the colours' names read, and what is asked listed.
func _on_catalogue(_count: int = 0) -> void:
	if library == null or library.parts.is_empty():
		_say(tr("The parts are on their way…"))
		return
	_all_cache = []
	_count_kinds()
	_read_colour_names()
	_fill_kinds()
	_show_colour(true)
	_light_places()
	# The whole catalogue, as the site and the README count it (28,548): the
	# one count (catalogue_count), and the line under it adds up to it.
	# Written in English and said in the language as the field draws it, the
	# count grouped its way and following another language chosen: said in
	# the language first, with the count put in after, a French start read
	# "Rechercher parmi 28,548 pièces" (reds22; Language.grouped).
	_search.placeholder_text = "Search %s parts" % PartsBin._comma(catalogue_count())
	library.prepare_search()
	_relist()


## The parts the catalogue has, the one count the app and the site say:
## every part that is no alias of another, that a person can reach, and has
## a kind (the search finds every one; the list shows the plain ones, the
## rest inside their tiles or by search).
func catalogue_count() -> int:
	var count: int = 0
	for kind: String in _kind_counts:
		count += int(_kind_counts[kind])
	return count


func _count_kinds() -> void:
	_kind_counts.clear()
	_new_latest = 0
	_new_cache = []
	for id: String in library.ids():
		var info: PartLibrary.PartInfo = library.parts[id]
		# The latest year the catalogue has a part first made in, which New
		# lists from (PartsBin.newest), as the bin counted it.
		_new_latest = maxi(_new_latest, info.first_year)
		if info.is_redirect() or not info.reachable or info.category.is_empty():
			continue
		_kind_counts[info.category] = int(_kind_counts.get(info.category, 0)) + 1
	var rest: Array[String] = []
	for kind: String in _kind_counts:
		if not LEADING.has(kind) and not PartsBin.BURIED.has(kind):
			rest.append(kind)
	rest.sort_custom(func(a: String, b: String) -> bool:
		var by: int = int(_kind_counts[a]) - int(_kind_counts[b])
		return by > 0 or (by == 0 and a < b))
	_kinds.clear()
	for kind: String in LEADING:
		if _kind_counts.has(kind):
			_kinds.append(kind)
	_kinds.append_array(rest)
	for kind: String in PartsBin.BURIED:
		if _kind_counts.has(kind):
			_kinds.append(kind)


func _fill_kinds() -> void:
	for child: Node in _kinds_row.get_children():
		# Not the places that lead a finger's strip (_build).
		if child != _more_kinds and child != _kinds_scroll and not child.has_meta(&"place"):
			child.queue_free()
	for child: Node in _kinds_flow.get_children():
		child.queue_free()
	_kind_chips.clear()
	# At a desk the everyday few wrap under the places, the rest under More….
	for n: int in mini(KINDS_SHOWN if by_finger else KINDS_AT_DESK, _kinds.size()):
		var chip: Button = _kind_chip(_kinds[n], false)
		_kinds_row.add_child(chip)
		_kind_chips[_kinds[n]] = chip
	if _more_kinds.get_parent() == _kinds_row:
		_kinds_row.move_child(_more_kinds, -1)
	for kind: String in _kinds:
		_kinds_flow.add_child(_kind_chip(kind, true))
	_spread_kinds()
	# New only where the catalogue says when its parts were first made.
	# Techniques' script is read the first time it is chosen, never at the
	# first fill (a big script compiled on the web's first screen).
	(_place_chips[NEW] as Button).visible = _new_latest > 0
	_fit_touch()
	_fit_strip.call_deferred()


## Under a finger the strip shows, in its order, the chips that fit it whole
## before More…, and no more: what has no room is under More…, every kind
## there already and each place by its twin ([member _place_twins]). Scrolled
## across and cut at the strip's edge, "Bric" at 390 and "P" at 430 read as
## words misspelt (phonelook, 12-07), as cut chips did at a desk before
## studio3 wrapped them. Measured, never shown to see: a chip shown and hidden
## again is a change of the strip's size, laid out again (IdleDraw).
##
## More… is the strip's last chip, straight after the last whole one
## (phone.png), its room kept: beside the strip at the line's end, it left a
## gap the width of a chip that did not fit before it (phonelook2).
func _fit_strip() -> void:
	if not by_finger or _kinds_scroll == null or not is_inside_tree():
		return
	var gap: float = float(_kinds_row.get_theme_constant("separation"))
	var room: float = _kinds_scroll.size.x - _more_kinds.get_combined_minimum_size().x - gap
	if room <= 0.0:
		return
	var used: float = 0.0
	var full: bool = false
	for child: Node in _kinds_row.get_children():
		var chip := child as Control
		if chip == null or chip.is_queued_for_deletion() or chip == _more_kinds:
			continue
		var wants: float = chip.get_combined_minimum_size().x
		var fits: bool = not full and used + wants <= room + 0.5
		if fits:
			used += wants + gap
		else:
			full = true
		if chip.visible != fits:
			chip.visible = fits
	for place: String in _place_twins:
		var twin: Control = _place_twins[place]
		var away: bool = folded or not (_place_chips[place] as Control).visible
		if twin.visible != away:
			twin.visible = away
	_spread_kinds()
	_light_places()


## Each kind of part in one home (uxaudit6 item 2): on the strip while it is
## shown there whole, else under More…, with its count. More… listed every
## kind, the six on the strip above it too, so a filter had two homes; its
## tooltip says how many it holds.
func _spread_kinds() -> void:
	if _kinds_flow == null:
		return
	var away: int = 0
	for chip: Node in _kinds_flow.get_children():
		var kind: String = str(chip.get_meta(&"kind", ""))
		var on_strip: Control = _kind_chips.get(kind) as Control
		var under_more: bool = folded or on_strip == null or not on_strip.visible
		if (chip as Control).visible != under_more:
			(chip as Control).visible = under_more
		away += 1 if under_more and not chip.is_queued_for_deletion() else 0
	_more_kinds.tooltip_text = "Techniques, new parts and %d more kinds of part" % away


## Under a finger every control is a finger's height (BwTokens.CONTROL_TOUCH):
## the chips, the search, the header's buttons.
func _fit_touch() -> void:
	if not by_finger:
		return
	var touch: float = FINGER
	_search.custom_minimum_size.y = touch
	for button: Button in [_swatch, _grid_button, _list_button]:
		button.custom_minimum_size = Vector2(touch, touch)
	# The camera in the search a fingertip across too, the field's end room
	# as wide (Look.finger's SearchField): it was 30 (phone_flow).
	_photo_button.offset_left = -touch
	# Each a fingertip both ways: "All" was 35 across, "Fits" 41, and the
	# palette's "All N colours" 32 tall (tablet_flow, phoneparts).
	var chips: Array[Node] = []
	chips.append_array(_place_chips.values())
	chips.append_array(_place_twins.values())
	chips.append_array(_kinds_row.get_children())
	chips.append_array(_kinds_flow.get_children())
	chips.append_array(_hand_colours.get_children())
	chips.append_array([_more_kinds, _filter, _hand_all, _set_go, _set_back, _step_back, _step_on, _step_stop])
	# A palette's line: its way back, New palette, Add and More (palettes).
	chips.append_array([_palette_back, _palette_new, _palette_add, _palette_more])
	_palette_name.custom_minimum_size.y = touch
	for chip: Node in chips:
		var control := chip as Control
		if control != null:
			control.custom_minimum_size = Vector2(maxf(control.custom_minimum_size.x, touch), touch)


func _kind_chip(kind: String, counted: bool) -> Button:
	var chip := Button.new()
	chip.name = "Kind" + kind.replace(" ", "")
	chip.set_meta(&"kind", kind)
	chip.theme_type_variation = &"Chip"
	chip.toggle_mode = true
	chip.focus_mode = Control.FOCUS_ACCESSIBILITY
	var said: String = kind_said(kind)
	# The kind already in the language (kind_said), so its count is grouped
	# here as the language groups it; the tooltip in English, said whole as
	# it is drawn (reds22).
	var many: int = int(_kind_counts.get(kind, 0))
	chip.set_meta(&"counted", counted)
	chip.text = "%s  %s" % [said, Language.grouped(many)] if counted else said
	chip.tooltip_text = "%s: %s parts" % [kind, PartsBin._comma(many)]
	chip.pressed.connect(func() -> void:
		show_kind("" if _kind == kind else kind)
		_kinds_panel.visible = false
		if _more_kinds != null:
			_more_kinds.set_pressed_no_signal(false))
	return chip


## A kind of part ("Brick") in the language in use, as the glossary says it.
static func kind_said(kind: String) -> String:
	var said: String = PartWords.said(kind, Language.current())
	return kind if said.is_empty() else said


## A finger held this long on a tile shows its whole name, seconds.
const HOLD_NAME_S := 0.5


## [param said] in at most [param lines] lines [param width] wide, by the
## app's one rule for a name in a narrow place (PartWords.cut): whole where it
## fits; else "with" left out; else its kind and size and its end, the middle
## giving way ("Brick 2×4 … Curved Top"). Never cut at both ends: the old
## rule here took the start off a name and the label's ellipsis then took its
## end, "…2×4×1.333 with Curve…" (uxaudit6 item 2).
static func fit_name(said: String, width: float, font: Font, font_size: int, lines: int) -> String:
	return PartWords.cut(said, func(words: String) -> bool:
		return _lines_of(words, width, font, font_size) <= lines, true)


static func _lines_of(words: String, width: float, font: Font, font_size: int) -> int:
	var paragraph := TextParagraph.new()
	paragraph.add_string(words, font, font_size)
	paragraph.width = width
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	return paragraph.get_line_count()


## A colour's name in the language in use ("Light Bluish Grey").
static func colour_said(colour: PartLibrary.BrickColor) -> String:
	return PartWords.colour_shown(colour)


## A vertical wheel over the strip of kinds moves it across.
func _kinds_wheel(event: InputEvent) -> void:
	var wheel := event as InputEventMouseButton
	if wheel == null or not wheel.pressed:
		return
	var step: int = 0
	if wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN or wheel.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
		step = 60
	elif wheel.button_index == MOUSE_BUTTON_WHEEL_UP or wheel.button_index == MOUSE_BUTTON_WHEEL_LEFT:
		step = -60
	if step != 0:
		_kinds_scroll.scroll_horizontal += step
		_kinds_scroll.accept_event()


func _read_colour_names() -> void:
	_colour_names.clear()
	for code: int in library.colors:
		if PartsBin.NOT_A_COLOUR.has(code):
			continue
		var colour: PartLibrary.BrickColor = library.colors[code]
		var said: String = colour.name.to_lower().replace("_", " ").strip_edges()
		if said.is_empty():
			continue
		_colour_names[said] = code
		if said.contains("gray"):
			_colour_names[said.replace("gray", "grey")] = code
		if said.contains("grey"):
			_colour_names[said.replace("grey", "gray")] = code
		if said.begins_with("trans "):
			_colour_names[said.replace("trans ", "trans-")] = code
	# The names builders use for the two greys and the clear.
	for pair: Array in [["lbg", 71], ["dbg", 72], ["light bley", 71], ["dark bley", 72],
			["clear", 47], ["trans clear", 47]]:
		if library.colors.has(int(pair[1])):
			_colour_names[str(pair[0])] = int(pair[1])


## A square of [param shown], [param tall] units, its edge a step darker so a
## white one stands on a white panel.
func _colour_icon(colour: PartLibrary.BrickColor, tall: int) -> Texture2D:
	return swatch_icon(colour, tall, Icons.density(self))


static var _swatches: Dictionary = {}


## The browser's colour swatch: [param colour] (grey for none) in a square
## [param tall] units across at [param dense] pixels to a unit, its edge a
## unit a step darker so a white one stands on a white panel; its face as
## every colour grid draws it (ColourFace: see-through over a check, chrome
## with its sheen). [param round], a dot of it, as Simple's tray has its
## colours (simpletray): the same swatch in Simple's calm form, drawn smooth
## at any density (an SVG's), made once. A dot on [param ground] (given: its
## alpha not 0) has a rim toward the ground's opposite only where it would
## not stand out from it (under twice the contrast, as WCAG counts it): black
## and the dark browns on a dark tray, white and the light greys on a light
## one, as Simple's own faces had.
static func swatch_icon(colour: PartLibrary.BrickColor, tall: float, dense: float, round: bool = false,
		ground: Color = Color(0, 0, 0, 0)) -> Texture2D:
	var shown: Color = colour.shown if colour != null else Color.GRAY
	var px: int = maxi(roundi(tall * dense), 8)
	var key: String = "%d %s %d %d %s %s" % [colour.code if colour != null else -1, shown.to_html(), px,
		roundi(tall), round, ground.to_html()]
	if _swatches.has(key):
		return _swatches[key]
	var image := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var edge: float = maxf(roundf(dense), 1.0)
	var faced: bool = colour != null and not ColourFace.plain(colour)
	if faced:
		# The face under the dot's or the square's edge: a see-through,
		# metal or speckled colour as itself, not a flat square of it.
		var rim: Color = ColourFace.edge(colour)
		if round:
			image = _faced_dot(colour, px, rim, maxf(2.0, roundf(px * 0.06)) if ground.a > 0.0 else edge)
		else:
			image = ColourFace.picture(colour, px)
			for strip: Rect2i in ColourFace.frame_of(Rect2i(0, 0, px, px), int(edge)):
				image.fill_rect(strip, rim)
	elif round:
		var half: float = px * 0.5
		var rim: Color = shown.darkened(0.35)
		if ground.a > 0.0:
			edge = maxf(2.0, roundf(px * 0.06))
			var light: float = shown.srgb_to_linear().get_luminance() + 0.05
			var under: float = ground.srgb_to_linear().get_luminance() + 0.05
			var ink: Color = Color.WHITE if ground.get_luminance() < 0.5 else Color.BLACK
			rim = shown.lerp(ink, 0.32) if maxf(light, under) / minf(light, under) < 2.0 else shown
		var svg: String = ("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>"
			+ "<circle cx='%f' cy='%f' r='%f' fill='#%s'/><circle cx='%f' cy='%f' r='%f' fill='#%s'/></svg>") % [
			px, px, half, half, half, rim.to_html(false), half, half, half - edge,
			shown.to_html(false)]
		if image.load_svg_from_string(svg) != OK:
			image = Image.create(px, px, false, Image.FORMAT_RGBA8)
			image.fill(shown)
	else:
		image.fill(shown.darkened(0.35))
		var at: int = int(edge)
		image.fill_rect(Rect2i(at, at, px - at * 2, px - at * 2), shown)
	var texture := ImageTexture.create_from_image(image)
	# Drawn [param tall] units across whatever its pixels, as Icons.icon_for
	# draws a picture; the browser's own square keeps its pixels' size.
	if round:
		texture.set_size_override(Vector2i(maxi(roundi(tall), 1), maxi(roundi(tall), 1)))
	ColourFace.marked(texture, shown)
	_swatches[key] = texture
	return texture


## [param colour]'s face as a dot [param px] across with a [param width] rim
## of [param rim]: the face's rectangles (ColourFace.rects), on whole pixels so
## no seam shows between them, clipped to the circle in one SVG the engine
## draws smooth, as it draws a plain dot. Cut pixel by pixel in script, Simple's
## sheet of every colour would wait on some hundred dots of 80 pixels.
static func _faced_dot(colour: PartLibrary.BrickColor, px: int, rim: Color, width: float) -> Image:
	var half: float = px * 0.5
	var body := PackedStringArray()
	for one: Array in ColourFace.rects(colour, Vector2(px, px)):
		var area: Rect2 = one[0]
		var tint: Color = one[1]
		var from: Vector2 = area.position.round()
		var to: Vector2 = area.end.round()
		if to.x <= from.x or to.y <= from.y:
			continue
		body.append("<rect x='%d' y='%d' width='%d' height='%d' fill='#%s' fill-opacity='%.3f'/>" % [
			int(from.x), int(from.y), int(to.x - from.x), int(to.y - from.y), tint.to_html(false), tint.a])
	var svg: String = ("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'><defs><clipPath id='c'>"
		+ "<circle cx='%f' cy='%f' r='%f'/></clipPath></defs><circle cx='%f' cy='%f' r='%f' fill='#%s'/>"
		+ "<g clip-path='url(#c)'>%s</g></svg>") % [px, px, half, half, half - width, half, half, half,
		rim.to_html(false), "".join(body)]
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK:
		return ColourFace.picture(colour, px)
	image.convert(Image.FORMAT_RGBA8)
	return image


## Every colour, in the one picker by [param from], the control pressed. The
## dock had its own few colours in a panel inside it for when nothing took
## this; the studio and the phone both take it, so no one could reach that
## panel, and it went (allcolours, 12-07).
func _on_swatch(from: Control) -> void:
	colours_wanted.emit(from)


## The colour for new parts: the builder's. Followed every frame it changes,
## from wherever it was changed (the inspector, the eyedropper, a key).
func held_colour() -> int:
	if builder != null:
		return builder.held_color
	return _own_colour if _own_colour >= 0 else 4


## A swatch of the palette pressed: the colour in hand, what is selected
## painted it (one undo), and it first of the pickers' Recent.
func _palette_pressed(code: int) -> void:
	choose_colour(code)
	SimpleTray.used_colour(code)
	swatch_pressed.emit(code)


## [param code] the colour for new parts, as a press on a colour here: the
## tiles in sight drawn in it from the press (_show_colour). This set what it
## was last shown in to the new colour before asking, so _show_colour found
## nothing changed, and the tiles kept the old colour until a scroll bound
## them again, for minutes (uxaudit10 #6).
func choose_colour(code: int) -> void:
	_own_colour = code
	color_chosen.emit(code)
	_show_colour()


func _show_colour(force: bool = false) -> void:
	var code: int = held_colour()
	if code == _held_colour and not force and _swatch.icon != null:
		return
	_held_colour = code
	if library == null:
		return
	var colour: PartLibrary.BrickColor = library.color(code)
	if colour == null:
		return
	_swatch.icon = _colour_icon(colour, 18)
	var said: String = PartsDock.colour_said(colour)
	# Its words in English with the colour's name said, drawn in the language
	# (Language): given tr()'s German, a check found it English with no entry
	# (studio_words, trainfix2). A screen reader's are said here.
	_swatch.tooltip_text = "Colour for new parts: %s" % said
	_swatch.accessibility_name = tr("Colour for new parts: %s") % said
	if _grid != null and _named_colour < 0:
		_grid.recolour()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	if builder != null and builder.held_color != _held_colour:
		_show_colour()
	if builder != null and builder.held_part != _lit:
		_lit = builder.held_part
		_grid.light()
	# The palette at the foot, the colour for new parts lit there, from
	# wherever it was chosen (here, the eyedropper, a key, a session).
	var holding: String = builder.held_part if builder != null else _lit
	if holding != _hand_of or held_colour() != _hand_colour:
		_show_hand()
	_follow_set()
	if _place == PALETTES:
		_watch_palettes()
	if _waiting_index and library != null and library.search_ready():
		_waiting_index = false
		_relist()
	# Like this is read a few frames at a time by the bin: listed once it is.
	# Like this and Fits are listed again when the part they are about moves
	# with the selection, as the bin's followed it (PartsBin.show_counts):
	# listed only when chosen, a list left on a 2 x 4 brick swapped the 1 x 2
	# plate clicked since for a part like the brick, and Fits kept asking for
	# a part to be selected with one selected.
	if (_place == LIKE or _place == FITS) and Engine.get_process_frames() % 10 == 0 \
			and (_place == LIKE and _items.is_empty() or _moved()):
		_relist()
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		_settle_task()
	if _quick == null and library != null:
		if _quick_task >= 0:
			if WorkerThreadPool.is_task_completed(_quick_task):
				_settle_quick()
		elif not OS.has_feature("nothreads") and not library.parts.is_empty() and library.search_ready():
			_make_quick()


## The part that would be drawn and taken in the colour named in the search,
## else the colour for new parts.
func shown_colour() -> int:
	return _named_colour if _named_colour >= 0 else held_colour()


# ---------------------------------------------------------------- search

## [param text] searched for, as if typed.
func search_for(text: String) -> void:
	_search.text = text
	_on_typed(text)


func focus_search() -> void:
	_search.grab_focus()
	_search.select_all()


func _on_typed(text: String) -> void:
	_query = text
	# A set's number typed ("10497-1", "set 10497"): the bin looks it up and
	# offers to build from it on the set's line; anything else lets the offer
	# go. Its search is told the words as its own check of them asks.
	if set_source != null and set_source.get("_search") != null and (PartsBin.SET_TYPED.search(
			text.strip_edges().to_lower()) != null or not (set_source.get("_offer") as Dictionary).is_empty()):
		(set_source.get("_search") as LineEdit).text = text
		set_source.call("_offer_typed", text)
	_asked_at = Time.get_ticks_usec()
	_first_due = true
	_relist()


func show_place(place: String) -> void:
	_place = place
	# Replace…'s Like this lists what could stand in the selection's place,
	# not the last words typed: "3666" left from a search listed nothing.
	# Palettes too: what was typed for a part narrowed them to none.
	if (place == LIKE or place == PALETTES) and _search != null and not _search.text.is_empty():
		_search.text = ""
		_query = ""
	# Palettes chosen lists them, whichever was open, as the bin's did.
	if place == PALETTES:
		_palette_open = ""
		_palette_chosen = ""
	_light_places()
	_asked_at = Time.get_ticks_usec()
	_relist()


## [param kind] alone ("" for every kind), within the place shown.
func show_kind(kind: String) -> void:
	_kind = kind
	if _place != ALL and not kind.is_empty():
		_place = ALL
	_light_places()
	_asked_at = Time.get_ticks_usec()
	_relist()


## A part just made (Make a part…, Print…) shown under its kind (Custom, My
## prints), the kinds counted again so its kind is there, as the bin showed
## it (show_category).
func show_made(part_id: String) -> void:
	var info: PartLibrary.PartInfo = library.parts.get(part_id) if library != null else null
	if info == null:
		return
	_place = ALL
	_query = ""
	_search.text = ""
	_on_catalogue()
	show_kind(info.category)


func _light_places() -> void:
	for place: String in _place_chips:
		(_place_chips[place] as Button).set_pressed_no_signal(place == _place)
	for place: String in _place_twins:
		(_place_twins[place] as Button).set_pressed_no_signal(place == _place)
	for kind: String in _kind_chips:
		(_kind_chips[kind] as Button).set_pressed_no_signal(kind == _kind)
	for chip: Node in _kinds_flow.get_children():
		(chip as Button).set_pressed_no_signal(chip.name == "Kind" + _kind.replace(" ", ""))
	if _more_kinds != null:
		# A kind or a place on the strip only while it is shown there whole
		# (_fit_strip); else under More…, which says it is the one shown.
		var on_strip: bool = _kind_chips.has(_kind) and (_kind_chips[_kind] as Control).visible
		_more_kinds.text = "More…" if _kind.is_empty() or on_strip else "%s ×" % _kind
		# A place under More… shown says so on it, as a kind from there does.
		if MORE_PLACES.has(_place) or (_place_twins.has(_place) and (_place_twins[_place] as Control).visible):
			_more_kinds.text = "%s ×" % tr(str(PLACE_WORDS[_place]))
	if _filter != null:
		# The filter names what is shown: the kind, else the place.
		var shown: String = _kind if not _kind.is_empty() else tr(str(PLACE_WORDS.get(_place, _place)))
		_filter.text = shown
		_filter.tooltip_text = tr("Show: %s. Places and kinds of part") % shown
		_filter.accessibility_name = tr("Show: %s") % shown


## The chips folded into one button beside the search ([member _filter]) where
## [param yes], as a short sheet wants (a phone on its side, uxaudit5 item 5:
## its tabs, search, five chips and a count line took 200 of its 300 points,
## and four parts showed): the button names what is shown and opens the
## places and kinds under it; the count line only says why a list is empty.
## Back on their strip where not.
func fold_filters(yes: bool) -> void:
	folded = yes
	if _filter == null:
		return
	_filter.visible = yes
	# Lit while its panel is open, however the panel goes (a chip in it
	# chosen puts it away).
	if not _kinds_panel.visibility_changed.is_connected(_filter_lit):
		_kinds_panel.visibility_changed.connect(_filter_lit)
	var strip: Control = _kinds_scroll.get_parent() as Control if _kinds_scroll != null else null
	if strip != null:
		strip.visible = not yes
	# Every place in the panel while the strip is folded, its twin shown.
	for place: String in _place_twins:
		(_place_twins[place] as Control).visible = yes or not (_place_chips[place] as Control).visible
	if not yes:
		_filter.set_pressed_no_signal(false)
	_spread_kinds()
	_say_status()
	_light_places()
	# Its tiles shorter, their names alone (Grid.relayout).
	if _grid != null and _grid.is_inside_tree():
		_grid.relayout(false)


## Whether its tiles are short, their names alone: a short sheet's (folded,
## [member compact]).
func short_tiles() -> bool:
	return folded or compact


func _filter_lit() -> void:
	if _filter != null:
		_filter.set_pressed_no_signal(_kinds_panel.visible)


## The words asked less a colour named among them, which is kept as the
## colour the tiles are drawn and taken in: "red 2x4" is 2x4 in Red.
func _without_colour(text: String) -> String:
	_named_colour = -1
	_named_colour_words = ""
	var words: PackedStringArray = text.to_lower().replace(",", " ").split(" ", false)
	# An element number, as a booklet prints it, is a part in a colour: the
	# tiles drawn and the part taken in it, as the bin took it (_take_element).
	if words.size() == 1 and library != null:
		var element: Array = library.part_of_element(words[0])
		if not element.is_empty() and library.colors.has(int(element[1])):
			_named_colour = int(element[1])
			_named_colour_words = words[0]
			return text.strip_edges()
	if words.is_empty() or _colour_names.is_empty():
		return text.strip_edges()
	for span: int in range(mini(4, words.size()), 0, -1):
		for from: int in range(0, words.size() - span + 1):
			var said: String = " ".join(words.slice(from, from + span))
			if _colour_names.has(said):
				# A colour alone, or with a number of its own (an element), is
				# no colour named: "black" searches for black parts' names.
				if words.size() == span:
					return text.strip_edges()
				_named_colour = int(_colour_names[said])
				_named_colour_words = said
				var rest: PackedStringArray = words.slice(0, from)
				rest.append_array(words.slice(from + span))
				return " ".join(rest)
	return text.strip_edges()


## What is asked listed: the place, the kind and the words.
func _relist() -> void:
	if library == null or library.parts.is_empty() or _grid == null:
		return
	# A photo's guesses give way to whatever is asked next.
	_guesses.clear()
	if _place == TECHNIQUES:
		_show_techniques(_query)
		return
	if _place == PALETTES:
		_show_palettes(_query)
		return
	var asked: String = _without_colour(_query)
	var needles: PackedStringArray = PartLibrary.in_ldraw_words(asked).split(" ", false)
	var found: Array[PartLibrary.PartInfo] = []
	match _place:
		NEW:
			found = _shelf_of(_newest(), needles)
		RECENT:
			found = _shelf(PartShelf.recent(), needles)
		FAVOURITES:
			found = _shelf(PartShelf.favourites(), needles)
		FITS:
			_listed_about = _about()
			found = _fitting(needles)
		LIKE:
			_listed_about = _about()
			if like_parts.is_valid():
				found = _shelf_of(like_parts.call(needles), needles)
		_:
			# Building from a set: its parts, not the catalogue's.
			if not _set_title.is_empty() and set_source != null:
				_show_set(needles)
				return
			if needles.is_empty():
				found = _unasked()
			elif not library.search_ready():
				# The index is made on a worker from the dock's first fill;
				# the first key typed before it is done waits for it.
				_waiting_index = true
				library.prepare_search(true)
				_say(tr("Getting the search ready…"))
				return
			else:
				# The first results at once from the parts builders use most,
				# on the frame; the whole catalogue's ranking a moment after.
				var first: Array[PartLibrary.PartInfo] = _quick_found(asked, needles)
				if not first.is_empty():
					_show(first)
				if not OS.has_feature("nothreads"):
					_seek(asked, needles)
					return
				_listing += 1
				found = PartsDock.searched(library, asked, needles, _kind, _listing)
	_show(found)


## The parts builders use most that answer [param asked], best first, from
## the small index (QUICK_PARTS): the first results, while the whole
## catalogue is searched on a worker. Empty until that index is made, and
## where none of them answers (a rare part's number): the list stays as it
## was until the whole search lands, never "no part answers" for a moment.
func _quick_found(asked: String, needles: PackedStringArray) -> Array[PartLibrary.PartInfo]:
	var out: Array[PartLibrary.PartInfo] = []
	if _quick == null:
		return out
	var spoken: Dictionary = PartWords.spoken(Language.current())
	for info: PartLibrary.PartInfo in _quick.find(PartLibrary.in_ldraw_words(asked), QUICK_FIRST, true,
			true, spoken):
		if not info.reachable or (not _kind.is_empty() and info.category != _kind):
			continue
		if DesignMemory.holding() and DesignMemory.holds_part(info):
			continue
		out.append(info)
	return PartsBin._named_first(out, needles)


## The small index of the parts builders use most, made on a worker once the
## catalogue's own index is made (never beside it: the engine wants a
## GDScript function run once on one thread before two run it at once,
## WorkerTasks.first_here, and the catalogue's index runs PartSearch first).
func _make_quick() -> void:
	if _quick != null or _quick_task >= 0 or library == null:
		return
	var ids := PackedStringArray()
	for info: PartLibrary.PartInfo in _all_order():
		ids.append(info.id)
		if ids.size() >= QUICK_PARTS:
			break
	var from: PartLibrary = library.begin_reading()
	var out: Array = []
	_quick_out = out
	_quick_task = WorkerTasks.add(func() -> void:
		out.append(PartSearch.new(from.parts, ids)), false, "index the parts dock's quick search")
	library.reading_in(_quick_task)


func _settle_quick() -> void:
	WorkerTasks.collect(_quick_task)
	library.end_reading(_quick_task)
	_quick_task = -1
	if not _quick_out.is_empty():
		_quick = _quick_out[0]
	_quick_out = []


## The parts [param ids] (Recent, Favourites) in their own order, those that
## answer what is typed and the kind chosen.
func _shelf(ids: PackedStringArray, needles: PackedStringArray) -> Array[PartLibrary.PartInfo]:
	var out: Array[PartLibrary.PartInfo] = []
	for id: String in ids:
		var info: PartLibrary.PartInfo = library.parts.get(id)
		if info == null or not info.reachable:
			continue
		if not _kind.is_empty() and info.category != _kind:
			continue
		if not needles.is_empty() and PartLibrary.matched(info, needles) == PartLibrary.NOT_MATCHED:
			continue
		out.append(info)
	return out


## What fits the selection, or the part in hand with nothing selected.
func _fitting(needles: PackedStringArray) -> Array[PartLibrary.PartInfo]:
	var subject: PackedStringArray = _fits_subject()
	if subject.is_empty():
		return []
	var key: String = ",".join(subject)
	if _fits_cache.is_empty() or str(_fits_cache[0]) != key:
		_fits_cache = [key, PartFits.for_parts(library, subject)]
	return _shelf_of(_fits_cache[1], needles)


## The parts Fits is about: the selection's (eight at most), else the part in
## hand.
func _fits_subject() -> PackedStringArray:
	var subject := PackedStringArray()
	if builder == null:
		return subject
	var seen: Dictionary = {}
	for brick_id: int in builder.selection:
		var brick: BrickWorld.Brick = builder.world.get_brick(brick_id)
		if brick != null and not seen.has(brick.part_id):
			seen[brick.part_id] = true
			subject.append(brick.part_id)
			if subject.size() >= 8:
				break
	if subject.is_empty() and not builder.held_part.is_empty():
		subject.append(builder.held_part)
	return subject


## Whether what Like this or Fits is about moved since it was listed. Fits'
## parts are read again only once the selection or the part in hand has
## changed: read every tenth frame, 3,000 selected bricks of one part cost
## 3.4 ms each time.
func _moved() -> bool:
	if _place == FITS:
		if builder != null and not builder.selection_changed.is_connected(_count_selection_move):
			builder.selection_changed.connect(_count_selection_move)
		var read: String = str(_selection_moves) + ":" + (builder.held_part if builder != null else "")
		if read == _fits_read:
			return false
		_fits_read = read
	return _about() != _listed_about


func _count_selection_move(_count: int) -> void:
	_selection_moves += 1


## What the place shown is about: the part Like this lists the like of
## (PartsBin's, kept on the part asked about after a swap from its list), or
## the parts Fits lists what fits; "" for the other places.
func _about() -> String:
	match _place:
		LIKE:
			return str(like_of.call()) if like_of.is_valid() else ""
		FITS:
			return ",".join(_fits_subject())
	return ""


func _shelf_of(infos: Array, needles: PackedStringArray) -> Array[PartLibrary.PartInfo]:
	var out: Array[PartLibrary.PartInfo] = []
	for info: PartLibrary.PartInfo in infos:
		if not _kind.is_empty() and info.category != _kind:
			continue
		if not needles.is_empty() and PartLibrary.matched(info, needles) == PartLibrary.NOT_MATCHED:
			continue
		out.append(info)
	return out


## Every part with nothing typed, the everyday ones first (the bin's own
## order, PartsBin.all_unasked: the web reads it worked out at export), or
## one kind's.
func _unasked() -> Array[PartLibrary.PartInfo]:
	if not _kind.is_empty():
		var made: Array = PartsBin._category_unasked(library, _kind.to_lower())
		return made[0]
	return _all_order()


## Every part with nothing typed, in All's order, staples first.
func _all_order() -> Array[PartLibrary.PartInfo]:
	var size: int = library.ids().size()
	if _all_cache.is_empty() or int(_all_cache[0]) != size:
		var made: Array = []
		if OS.has_feature("web"):
			made = PartsBin.all_as_packed(library)
		if made.is_empty():
			made = PartsBin.all_unasked(library)
		_all_cache = [size, made[0]]
	return _all_cache[1]


## The parts that answer [param asked] in [param kind] ("" every kind), best
## first, as the bin ranks them (PartsBin._searched over PartLibrary.search).
## Of nothing but what it is given, so a worker may run it.
static func searched(from: PartLibrary, asked: String, needles: PackedStringArray, kind: String,
		listing: int, spoken: Dictionary = {}) -> Array[PartLibrary.PartInfo]:
	return PartsBin._searched(from, asked, needles, "all" if kind.is_empty() else kind.to_lower(),
		spoken, listing)


## [param asked] searched on a worker, the window drawing meanwhile; listed in
## the first frame after (_settle_task). One at a time: a key typed meanwhile
## is searched once it is done, and what the first found is not shown.
func _seek(asked: String, needles: PackedStringArray) -> void:
	if _task >= 0:
		_task_next = true
		return
	var from: PartLibrary = library.begin_reading()
	var kind: String = _kind
	var spoken: Dictionary = PartWords.spoken(Language.current())
	_listing += 1
	var listing: int = _listing
	# The engine wants a kind of work run once here before any worker runs it
	# (WorkerTasks.first_here): the first search of a run, on a word few parts
	# have.
	WorkerTasks.first_here("search the parts dock", func() -> void:
		PartsDock.searched(from, "macaroni", PackedStringArray(["macaroni"]), "", listing, spoken))
	var out: Array = []
	_task_out = out
	_task = WorkerTasks.add(func() -> void:
		out.append(PartsDock.searched(from, asked, needles, kind, listing, spoken)),
		true, "search the parts dock")
	library.reading_in(_task)


func _settle_task() -> void:
	WorkerTasks.collect(_task)
	library.end_reading(_task)
	_task = -1
	var out: Array = _task_out
	_task_out = []
	if _task_next != null:
		_task_next = null
		_relist()
		return
	# The constructions were chosen while the parts were searched for.
	if out.is_empty() or _place == TECHNIQUES:
		return
	_show(out[0])


## [param found] listed: each part's printed and stickered versions folded
## under it where it is found too, and the grid shown from its top.
func _show(found: Array[PartLibrary.PartInfo]) -> void:
	# "Only parts made in it", ticked in the colour popover: those known to
	# have been made in the colour for new parts, as the bin kept them.
	if _only_made():
		found = PartsBin._kept_of(found, false, true, shown_colour())
	_found = found
	_folds.clear()
	var here: Dictionary = {}
	for info: PartLibrary.PartInfo in found:
		here[info.id] = true
	for info: PartLibrary.PartInfo in found:
		var plain: PartLibrary.PartInfo = info.folds_under()
		if plain != null and plain != info and here.has(plain.id):
			if not _folds.has(plain.id):
				_folds[plain.id] = []
			(_folds[plain.id] as Array).append(info)
	_lay_items()
	_grid.show_items(_items, true)
	_answered()


## How long what was asked took to be listed, kept for a check, and the
## status said.
func _answered() -> void:
	answered_ms = float(Time.get_ticks_usec() - _asked_at) / 1000.0
	if _first_due:
		_first_due = false
		first_ms = answered_ms
	answered_for = _query
	answers.append([_query, answered_ms])
	if answers.size() > 200:
		answers = answers.slice(-100)
	_say_status()


# ------------------------------------------------------------ techniques

## The worked constructions as tiles, by what they are for and the best
## first under each, as the bin listed them; what is typed finds them
## (Techniques.found), the best first.
func _show_techniques(query: String) -> void:
	var techniques: GDScript = Later.script(&"Techniques")
	var listed: Array = []
	if query.strip_edges().is_empty():
		var all: Array = techniques.all()
		for group: String in techniques.GROUPS:
			for technique: Dictionary in all:
				if str(technique.get("group", "")) == group:
					listed.append(technique)
		for technique: Dictionary in all:
			if not techniques.GROUPS.has(str(technique.get("group", ""))):
				listed.append(technique)
	else:
		listed = techniques.found(query).map(func(one: Array) -> Dictionary: return one[1])
	_found = []
	_folds.clear()
	_items.clear()
	for technique: Dictionary in listed:
		_offer_technique(technique)
		_items.append([null, 0, 0, technique])
	_grid.show_items(_items, true)
	_answered()


## A construction's picture offered to the thumbnails, drawn from its parts
## in the colour asked where its main colour was, once each one is here.
func _offer_technique(technique: Dictionary) -> void:
	var called: String = str(technique["name"])
	if thumbnails == null or _offered.has(called):
		return
	_offered[called] = true
	var techniques: GDScript = Later.script(&"Techniques")
	thumbnails.offer_group(TECHNIQUE_KEY + called, techniques.parts_of(technique),
		func(colour: int) -> Array:
			return Carry.from_ldraw(techniques.as_ldraw(technique, _reader(), colour), library))


func _reader() -> Node:
	if _reading == null:
		_reading = Later.make(&"Assistant")
		_reading.library = library
		_reading.builder = builder
		add_child(_reading)
	return _reading


## The construction [param called] held whole: its parts in the colour in
## hand where its main colour was, once each one's shape is here (the web
## fetches them), then construction_chosen, which Main holds (Verbs.hold).
func _take_technique(called: String) -> void:
	var by_keyboard: bool = FocusGuard.keys_with_a_control(get_viewport())
	var techniques: GDScript = Later.script(&"Techniques")
	var said: String = techniques.title(called)
	_say(tr("Getting the parts of %s…") % said)
	var parts: Array = await technique_parts(called, held_colour())
	if parts.is_empty():
		_say(tr("%s could not be had: its parts did not load") % said)
		return
	construction_chosen.emit(parts, called)
	_say(tr("Holding %s, %d parts: click where it goes") % [said, parts.size()])
	if by_keyboard:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null:
			focused.release_focus()
		chose_by_keyboard.emit()


## A construction's parts as Carry holds them, in [param colour] where its
## main colour was: written as LDraw lines and read back, the path a paste
## takes (PartsBin.technique_parts). Waits for any part not here yet.
func technique_parts(called: String, colour: int) -> Array:
	var techniques: GDScript = Later.script(&"Techniques")
	var technique: Dictionary = techniques.named(called)
	if technique.is_empty():
		return []
	var reader: Node = _reader()
	await reader._ensure_parts(reader._read_model({"bricks": technique["bricks"],
		"sections": technique.get("sections", []),
		"repeat_section": technique.get("repeat_section", [])}))
	return Carry.from_ldraw(techniques.as_ldraw(technique, reader, colour), library)


# ------------------------------------------------------- building from a set

## Whether "Only parts made in it" is ticked (the colour popover's, the
## bin's box lent to it).
func _only_made() -> bool:
	var box: CheckBox = set_source.get("_only_made") if set_source != null else null
	return box != null and box.button_pressed


## The set built from or offered, as the bin has it, followed every frame:
## its line said again when the bin's changed, the list made again when the
## set, its step or its booklet did, and each tile's count told again when
## the model was counted again (the bin counts it as it changes).
func _follow_set() -> void:
	if set_source == null or _set_line == null or set_source.get("_set_line") == null:
		return
	# "Only parts made in it" ticked or cleared, or the colour changed while
	# it is ticked: the list again.
	var only: String = "%s %d" % [_only_made(), held_colour() if _only_made() else -1]
	if only != _only_was:
		var first: bool = _only_was.is_empty()
		_only_was = only
		if not first:
			_relist()
	var go: Button = set_source.get("_set_go")
	var models: Control = set_source.get("_set_models")
	var said := PackedStringArray([str((set_source.get("_set_line") as Control).visible),
		(set_source.get("_set_words") as Label).text, (set_source.get("_set_count") as Label).text,
		str(go.visible), go.text, str((set_source.get("_set_back") as Control).visible),
		str((set_source.get("_step_line") as Control).visible), (set_source.get("_step_words") as Label).text,
		str(models.visible), str(models.get_meta("files", PackedStringArray()))])
	var line: String = "|".join(said)
	if line != _set_said:
		_set_said = line
		_show_set_line()
		if library != null and not library.parts.is_empty():
			_say_status()
	var title: String = set_source.call("set_showing")
	var order: String = "%s|%d|%s" % [title, int(set_source.get("_step")), str(set_source.get("_booklet") != null)]
	if order != _set_order:
		var began: bool = _set_title != title and not title.is_empty()
		_set_order = order
		_set_title = title
		_set_counted = int(set_source.get("_counted_at"))
		# The whole set in sight, as the bin shows it: what was typed or
		# chosen is let go.
		if began:
			_search.text = ""
			_query = ""
			_place = ALL
			_kind = ""
			_light_places()
		_asked_at = Time.get_ticks_usec()
		_relist()
	elif not title.is_empty() and int(set_source.get("_counted_at")) != _set_counted:
		_set_counted = int(set_source.get("_counted_at"))
		_grid.relayout(true)


## The set's line as the bin says it, its booklets as chips.
func _show_set_line() -> void:
	_set_line.visible = bool((set_source.get("_set_line") as Control).visible)
	if not _set_line.visible:
		return
	for pair: Array in [[_set_words, "_set_words"], [_set_count, "_set_count"], [_step_words, "_step_words"]]:
		var from: Label = set_source.get(str(pair[1]))
		(pair[0] as Label).text = from.text
		(pair[0] as Label).tooltip_text = from.tooltip_text
	var go: Button = set_source.get("_set_go")
	_set_go.visible = go.visible
	_set_go.text = go.text
	_set_go.tooltip_text = go.tooltip_text
	_set_back.visible = (set_source.get("_set_back") as Control).visible
	_step_line.visible = (set_source.get("_step_line") as Control).visible
	var models: Control = set_source.get("_set_models")
	_set_models.visible = models.visible
	for child: Node in _set_models.get_children():
		_set_models.remove_child(child)
		child.queue_free()
	if models.visible:
		for button: Node in models.get_children():
			if not button.has_meta("file"):
				continue
			var file: String = str(button.get_meta("file"))
			var chip: Button = _chip("Booklet" + file.get_basename().validate_node_name(), (button as Button).text)
			chip.set_meta("file", file)
			chip.tooltip_text = (button as Button).tooltip_text
			chip.pressed.connect(func() -> void: set_source.call("_take_offer", file))
			_set_models.add_child(chip)
	_fit_touch()


## The set's parts, each part in its colour a tile counting how many are
## left: the booklet's step first, then the rest as the set lists them
## (PartsBin._list_set's order); those that answer what is typed, of the
## kind chosen.
func _show_set(needles: PackedStringArray) -> void:
	var bin: SetBin = set_source.call("set_bin")
	_found = []
	_folds.clear()
	_open.clear()
	_items.clear()
	if bin != null:
		var keys: PackedStringArray = (set_source.get("_step_keys") as PackedStringArray).duplicate()
		var first: Dictionary = {}
		for key: String in keys:
			first[key] = true
		for key: String in bin.order:
			if not first.has(key):
				keys.append(key)
		for key: String in keys:
			var info: PartLibrary.PartInfo = library.parts.get(Collection.part_of(key))
			if info == null:
				continue
			if not _kind.is_empty() and info.category != _kind:
				continue
			if not needles.is_empty() and PartLibrary.matched(info, needles) == PartLibrary.NOT_MATCHED:
				continue
			_items.append([info, 0, 0, {}, key])
	_grid.show_items(_items, true)
	_answered()


## How many of the set's [param key] (part/colour) are left as the model is
## now: what the set has less what the model uses (SetBin.left).
func set_left(key: String) -> int:
	var bin: SetBin = set_source.call("set_bin") if set_source != null else null
	return bin.left(key, set_source.get("_used")) if bin != null else 0


# ------------------------------------------------------------ a photo

## The camera in the search field pressed: the photo goes to Brickognize, a
## third party, which is said before the first one, and nothing is sent
## without a photo chosen. Straight from the press once said: a browser
## opens its picker only while a real click is still being handled.
func _ask_photo() -> void:
	_ready_photo()
	if bool(ShellPrefs.value("photo_told")):
		_picker.ask()
		return
	if _telling != null:
		return
	_telling = BwDialog.create(self, tr("Find a part from a photo"), Brickognize.TERMS,
		tr("Choose a photo"), tr("Cancel"))
	var asked: BwDialog = _telling
	var said: BwDialog.Result = await asked.ask()
	if _telling == asked:
		_telling = null
	if said == BwDialog.Result.PRIMARY:
		ShellPrefs.put("photo_told", true)
		# Still inside the press: the answer comes in the button's own
		# pressed signal, so a browser opens its picker (PickImage).
		_picker.ask()


## The picker and Brickognize, made the first time the camera is pressed.
func _ready_photo() -> void:
	if _picker != null:
		return
	_picker = PickImage.new()
	_picker.camera = by_finger
	_picker.picked.connect(func(photo: Image) -> void:
		_say(tr("Asking Brickognize what part this is…"))
		_brickognize.identify(photo))
	_picker.failed.connect(func(why: String) -> void:
		if why != "no picture chosen":
			_say(why))
	add_child(_picker)
	_brickognize = Brickognize.new()
	_brickognize.answered.connect(show_guesses)
	_brickognize.failed.connect(_say)
	add_child(_brickognize)


## A photo's answer listed: each guess's BrickLink number as the part here,
## the likeliest first, over every kind of part, and the colour the photo
## shows taken for new parts where Brickognize is sure enough of it (the
## photo of a blue slope was shown in the red in hand: walk256 S3).
func show_guesses(guesses: Array) -> void:
	var found: Array[PartLibrary.PartInfo] = []
	var scores: Dictionary = {}
	var none := PackedStringArray()
	for guess: Dictionary in guesses:
		var id: String = library.by_shop(str(guess["bricklink"]))
		var info: PartLibrary.PartInfo = library.parts.get(id)
		if info == null or not info.reachable:
			none.append(str(guess["bricklink"]))
			continue
		if scores.has(id):
			continue
		scores[id] = float(guess["score"])
		found.append(info)
	if found.is_empty():
		_say(tr("Brickognize saw no part it knows in that photo: try another, the part alone on a plain "
			+ "background") if none.is_empty() else tr("Brickognize named parts this build has not got: %s")
			% ", ".join(none))
		return
	var seen: Dictionary = _brickognize.colour if _brickognize != null else {}
	var code: int = int(PartLibrary.by_bricklink.get(int(seen.get("bricklink", -1)), -1)) \
		if not seen.is_empty() and float(seen.get("score", 0.0)) >= PHOTO_COLOUR_LEAST else -1
	if code >= 0 and library.colors.has(code) and code != held_colour():
		choose_colour(code)
	# Over every kind, the search cleared: the photo's answer is what is asked.
	_place = ALL
	_kind = ""
	_search.text = ""
	_query = ""
	_named_colour = -1
	_light_places()
	_asked_at = Time.get_ticks_usec()
	_open.clear()
	_show(found)
	_guesses = scores
	_say_status()


# ------------------------------------------------------- the part in hand

## The palette at the foot (desk.png): the colour for new parts, its swatch
## and name, "All 75 colours" (every colour: colours_wanted), and the colours
## most built with, ten across, the one in use lit; a click on one makes it
## the colour for new parts. Made again only when that colour or the dock's
## width changes. Never a part: the part in hand is lit in the grid above
## (the foot showed "Brick 2×4 · 3001" with a Brick 1×2 selected).
func _show_hand() -> void:
	_hand_of = builder.held_part if builder != null else _lit
	if library == null:
		return
	var held: int = held_colour()
	# Its room as the row below measures it (a finger's: what its sheet gives).
	var width: int = roundi(LaidOut.offered(_hand_colours) if by_finger else _hand.size.x)
	if held == _hand_colour and width == _hand_width and _hand_colours.get_child_count() > 0 \
			and _hand_colours.get_child_count() == _hand_count():
		_tip_hand()
		return
	_hand_colour = held
	_hand_width = width
	var colour: PartLibrary.BrickColor = library.color(held)
	if colour != null:
		_hand_chip.texture = _colour_icon(colour, 22)
		_hand_name.text = PartsDock.colour_said(colour)
		_hand_chip.tooltip_text = "Colour for new parts: %s" % _hand_name.text
	# The act's one name, as the inspector and the command say it: the count
	# was the palette's alone ("All 90 colours" beside the picker's "All 320").
	_hand_all.text = "All colours"
	for child: Node in _hand_colours.get_children():
		_hand_colours.remove_child(child)
		child.queue_free()
	# The whole picker in the colours' place: dressed for what is in hand or
	# selected now, no swatches made under it.
	if _picker_on:
		_redress_picker()
		_hand_width = -1
		return
	# Where its swatches are put away (a phone's sheet: PhoneShell's
	# _mount_browser; folded to its header at a desk) none is made, and no
	# part's colours file is read for their tips: read on the sheet's first
	# open, it was most of a 104 ms frame (sheetspeed).
	if not _hand_colours.visible:
		_hand_width = -1
		return
	var side: float = 44.0 if by_finger else _swatch_side()
	var gap: float = float(_hand_colours.get_theme_constant("h_separation"))
	# Under a finger, the room its sheet gives it (LaidOut.offered), never the
	# row's own width, which a row laid out wider holds wide with it: a
	# tablet's panel 8 points narrower kept eight swatches, and the browser
	# was drawn past the panel's edge, its search, chips and tiles cut
	# (phonelook).
	var room: float = LaidOut.offered(_hand_colours) if by_finger \
		else (_hand_colours.size.x if _hand_colours.size.x > 0.0 else size.x - 24.0)
	# At a desk, ten across the room its side panel gives it, not the room
	# ten of 22 took: under 1200 across the panel is 260, and ten of 22 with
	# their gaps held the whole panel wider than that, cut at its right edge,
	# tiles, search and all (uxaudit2, 1024 x 768).
	var across: int = PALETTE_ACROSS if not by_finger else clampi(floori((room + gap) / (side + gap)), 4,
		PALETTE_ACROSS)
	_hand_colours.columns = across
	var shown: int = 0
	var codes: Array = _hand_codes(across) if not by_finger else PartsBin.common_row(held, across)
	for code: int in codes:
		if shown >= (_hand_count() if not by_finger else across) or not library.colors.has(code):
			continue
		var each: PartLibrary.BrickColor = library.color(code)
		# A square of the colour, ringed in the accent when it is the one in
		# use, as the inspector's (a SwatchButton's padding made ten 296 wide,
		# past the panel's 260).
		var swatch := TextureButton.new()
		swatch.name = "Colour%d" % code
		swatch.toggle_mode = true
		# Tab and the arrows reach it, ringed as under the pointer while the
		# keys are on it (toolcolumn); a click leaves them with the model.
		FocusGuard.by_keyboard(swatch)
		swatch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		swatch.custom_minimum_size = Vector2(side, side)
		swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		swatch.ignore_texture_size = true
		# At its own size from its corner: centred in a cell a unit wider it
		# stood half a pixel off the grid, and drawn texel for pixel there its
		# edge's right side fell between two pixels and was not drawn.
		swatch.stretch_mode = TextureButton.STRETCH_KEEP
		# Made at its own size, drawn texel for pixel (SelectionCard.SWATCH_FILTER).
		swatch.texture_filter = SelectionCard.SWATCH_FILTER
		var dense: float = Icons.density(self)
		swatch.texture_normal = SelectionCard.swatch_picture(each, false, dense, side)
		swatch.texture_hover = SelectionCard.swatch_picture(each, true, dense, side)
		swatch.texture_pressed = SelectionCard.swatch_picture(each, true, dense, side)
		swatch.texture_focused = SelectionCard.swatch_picture(each, true, dense, side)
		swatch.set_pressed_no_signal(code == held)
		swatch.tooltip_text = PartsDock.colour_said(each)
		swatch.accessibility_name = swatch.tooltip_text
		swatch.pressed.connect(_palette_pressed.bind(code))
		_hand_colours.add_child(swatch)
		shown += 1
	_tip_hand()
	_fit_touch()


## The side panel that holds it (the studio's left panel), or null: a
## phone's sheet, Simple's tray, a check's bare dock.
func _side_dock() -> SideDock:
	var node: Node = get_parent()
	while node != null and not node is SideDock:
		node = node.get_parent()
	return node as SideDock


## A swatch's side at a desk: 22, or less where ten across with their gaps
## would hold the panel wider than it is (under 1200 across the panel is
## 260; uxaudit2, 1024 x 768).
func _swatch_side() -> float:
	var side: float = 22.0
	var gap: float = float(_hand_colours.get_theme_constant("h_separation"))
	var holder: SideDock = _side_dock()
	if holder != null:
		side = minf(side, floorf((holder.open_width() - 24.0 - gap * (PALETTE_ACROSS - 1)) / PALETTE_ACROSS))
	return side


## The colours a desk's rows show, in order: one row, the app's one row
## (PartsBin.common_row), the colour in use in it; more, the Common 20, then
## every current colour by kind, as the picker orders them. The one row was
## the colour in use and the colours last used, another order from the
## inspector's and the two rows' (uxaudit6 item 8); those last used are the
## picker's Recent.
func _hand_codes(across: int) -> Array:
	if _hand_rows <= 1:
		return PartsBin.common_row(held_colour(), across)
	var out: Array = PALETTE.duplicate()
	for code: int in ColourPicker.current_codes(library):
		if not out.has(code):
			out.append(code)
	return out


## How many swatches the rows hold at a desk.
func _hand_count() -> int:
	return _hand_rows * PALETTE_ACROSS if not by_finger else _hand_colours.get_child_count()


## The split's sizes from the colours' own: folded, their header; at the
## least, one row; out of the box, two (the palette desk.png draws); the
## parts above keep their search, chips and a row of tiles.
func _size_split() -> void:
	if _split == null or not is_inside_tree():
		return
	var face: StyleBox = _hand.get_theme_stylebox(&"panel")
	var pads: float = face.get_margin(SIDE_TOP) + face.get_margin(SIDE_BOTTOM) if face != null else 0.0
	var head: float = _hand_head().get_combined_minimum_size().y
	var gap: float = float(_hand_stack().get_theme_constant(&"separation"))
	var side: float = _swatch_side()
	var row_gap: float = float(_hand_colours.get_theme_constant(&"v_separation"))
	_split.fold_tall = ceilf(pads + head)
	_split.least_second = ceilf(pads + head + gap + side)
	_split.default_tall = ceilf(pads + head + gap + side * 2.0 + row_gap)
	var body: Control = _split.first()
	# A row of tiles at the least: its height once the grid has laid one out,
	# a tile's at a desk before (96).
	_split.least_first = ceilf(body.get_combined_minimum_size().y + maxf(_grid._row_tall(), 96.0))
	_split.queue_sort()
	_fit_hand(_split.second_tall())


func _hand_stack() -> VBoxContainer:
	return _hand.get_child(0) as VBoxContainer


func _hand_head() -> HBoxContainer:
	return _hand_stack().get_child(0) as HBoxContainer


## The rows that fit the colours at [param tall]: one at least.
func _rows_for(tall: float) -> int:
	var face: StyleBox = _hand.get_theme_stylebox(&"panel")
	var pads: float = face.get_margin(SIDE_TOP) + face.get_margin(SIDE_BOTTOM) if face != null else 0.0
	var room: float = tall - pads - _hand_head().get_combined_minimum_size().y \
		- float(_hand_stack().get_theme_constant(&"separation"))
	var row_gap: float = float(_hand_colours.get_theme_constant(&"v_separation"))
	return maxi(1, floori((room + row_gap) / (_swatch_side() + row_gap)))


## The colours shown as the split lays them [param tall] high: folded, their
## header; rows as many as fit; from [constant PICKER_FROM], the picker. A
## function of the height the split gave alone, never of what they show, so
## showing more cannot move the split again.
func _fit_hand(tall: float) -> void:
	if _split == null:
		return
	var folded_now: bool = _split.is_folded()
	var picker: bool = not folded_now and tall >= PICKER_FROM
	var rows: int = 0 if folded_now or picker else _rows_for(tall)
	if picker == _picker_on and rows == _hand_rows and _hand_colours.visible == (rows > 0):
		return
	# All colours' growth ends with the picker, however the height changed
	# (a check's own reset too): else a later Escape was taken for a fold
	# with nothing grown.
	if not picker:
		_grown = false
		_grown_over_selection = false
	_picker_on = picker
	_hand_rows = rows
	_hand_colours.visible = rows > 0
	if picker and _docked == null:
		_make_picker()
	if _docked != null:
		_docked.visible = picker
	_hand_all.set_pressed_no_signal(picker)
	# Laid out again on the next frame (_process).
	_hand_of = "-"
	if picker:
		_redress_picker()
		picker_shown.emit(_docked)


## The one colour picker in the colours' place (ColourPicker): its search,
## Recent, the part's own colours with their sets, every kind; a colour taken
## as a swatch of the rows is (one rule: Main.pick_colour). It stays as a
## colour is taken, lit on the new one.
func _make_picker() -> void:
	_docked = ColourPicker.new()
	_docked.name = "DockedColours"
	_docked.library = library
	_docked.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_picker_for = "-"
	if dress_picker.is_valid():
		dress_picker.call(_docked)
	_docked.picked.connect(_palette_pressed)
	_hand_stack().add_child(_docked)
	# Words that fit the panel, as the parts' search has (desk.png): "Find a
	# colour by name or number" was cut at "num" in 260; it is the tooltip.
	var field: LineEdit = _docked.search_field()
	if field != null:
		field.tooltip_text = field.placeholder_text
		field.accessibility_name = field.placeholder_text
		field.placeholder_text = "Search colours"
	if builder != null:
		builder.selection_changed.connect(func(_count: int) -> void:
			if _picker_on:
				_redress_picker())


## The picker dressed for what is selected or in hand now: filled again when
## the part whose colours lead changed, else the colour in use lit.
func _redress_picker() -> void:
	if _docked == null:
		return
	if dress_picker.is_valid():
		dress_picker.call(_docked)
	else:
		_docked.part = builder.held_part if builder != null else ""
		_docked.chosen = held_colour()
	var key: String = "%s|%d" % [_docked.part, _docked.chosen]
	if key == _picker_for:
		return
	var part_moved: bool = _picker_for.get_slice("|", 0) != _docked.part
	_picker_for = key
	if part_moved:
		_docked.fill()
	else:
		_docked.light(_docked.chosen)


## The colours' All colours: at a desk the colours grown in place to the
## panel's height, the whole picker there; pressed again, back as they were.
## Where they cannot grow (a short window), the picker by it (colours_wanted).
func _all_pressed() -> void:
	if _split == null:
		colours_wanted.emit(_hand_all)
		return
	if _picker_on:
		if not fold_all_colours():
			# Pulled that tall by hand: back as it was out of the box.
			_split.reset()
		return
	if not show_all_colours():
		_hand_all.set_pressed_no_signal(false)
		colours_wanted.emit(_hand_all)


## Every colour in place: the colours grown to the panel's height, the whole
## picker there with the keys in its search (All colours, Shift+C). False
## where it cannot be: no split (a phone's sheet), not in sight, or a panel
## too short for the picker; the host shows its own then.
##
## Grown for the moment, as a popover is open: never kept as the colours'
## height (BwSplit's by_person), and folded back as they were by Escape, a
## press anywhere outside the colours, and the selection it opened over
## going ([method fold_all_colours]). Folded only by its own press, it stood
## over two thirds of the panel for the rest of the session, one row of
## parts left above it, still saying the colour of a part long deselected
## (uxaudit8 #10); kept, it came back so at the next visit.
func show_all_colours() -> bool:
	if _split == null or not _split.is_visible_in_tree() or _split.most_second() < PICKER_FROM:
		return false
	if not _picker_on:
		_tall_before = _split.asked_tall() if not _split.is_folded() else -1.0
		_folded_before = _split.is_folded()
		_split.grow_full(false)
		_grown = true
		_grown_over_selection = builder != null and not builder.selection.is_empty()
		if not _split.moved.is_connected(_sized_by_hand):
			_split.moved.connect(_sized_by_hand)
		if builder != null and not builder.selection_changed.is_connected(_grown_selection_changed):
			builder.selection_changed.connect(_grown_selection_changed)
	_focus_picker.call_deferred()
	return true


## Whether the colours stand grown by All colours now ([method show_all_colours]),
## and whether they were grown over a selection, to paint it.
var _grown: bool = false
var _grown_over_selection: bool = false


## The colours grown by All colours put back as they were before it: their
## height and fold, never kept. False where they were not grown so (pulled
## tall by hand, which is the person's own height).
func fold_all_colours() -> bool:
	if not _grown or _split == null:
		return false
	_grown = false
	_grown_over_selection = false
	if _tall_before >= 0.0 and _tall_before < PICKER_FROM:
		_split.set_second_tall(_tall_before, false)
	else:
		_split.reset(false)
	if _folded_before:
		_split.fold(true, false)
	_tall_before = -1.0
	return true


## Whether All colours' growth is up now: for a check.
func all_colours_grown() -> bool:
	return _grown and _picker_on


## The colours' handle dragged, a key or the chevron: the height is the
## person's now, and stays.
func _sized_by_hand(_tall: float) -> void:
	if _grown and _split.is_folded():
		# Folded by its chevron while grown: folded, at the height it had
		# before, and that kept (the chevron's own keep held the grown one).
		_folded_before = false
		fold_all_colours()
		_split.fold(true)
		return
	_grown = false
	_grown_over_selection = false


## The selection All colours was opened to paint gone: folded back.
func _grown_selection_changed(count: int) -> void:
	if count == 0 and _grown and _grown_over_selection:
		fold_all_colours()


## Escape, or a press outside the colours, while All colours has them grown:
## folded back as a popover goes. Escape does nothing else then, as a
## popover's; a press goes on to do what it does where it lands (a part
## taken, a part selected, the view turned).
func _input(event: InputEvent) -> void:
	if not _grown or _split == null or not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE \
				and BwPopover.current() == null and BwDialog.newest() == null:
			fold_all_colours()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var press: InputEventMouseButton = event
		if not press.pressed or press.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT,
				MOUSE_BUTTON_MIDDLE]:
			return
		# The colours themselves and the handle that sizes them are inside.
		var at: Vector2 = press.position
		if _hand.get_global_rect().has_point(at) \
				or _split.handle().get_global_rect().grow(4.0).has_point(at):
			return
		fold_all_colours()


func _focus_picker() -> void:
	if _docked != null and _docked.is_visible_in_tree():
		_docked.focus_search()


## The colours' split (BwSplit), null under a finger: for a check.
func colours_split() -> BwSplit:
	return _split


## The picker shown in the colours' place, or null.
func docked_picker() -> ColourPicker:
	return _docked if _picker_on else null


## Each swatch of the palette says its colour, and with a part in hand in how
## many sets that part comes in it, "rare in this colour" at three or fewer
## (PartsBin.swatch_tip), as the palette of the part's own colours said it
## before the frame's (rarity, rel-m387). The palette drawn fixed (desk.png)
## said the colour's name alone, and "3001 comes in it, in 1,011 sets" was
## nowhere at a glance (bin, rel-m392). Said again when the part's colours
## file comes (the web fetches it).
func _tip_hand() -> void:
	if library == null:
		return
	var info: PartLibrary.PartInfo = library.parts.get(_hand_of)
	var counted: bool = info != null and library.colour_sets_of(info.id) != null
	if info != null and not counted and not library.colour_sets_came.is_connected(_tip_hand):
		library.colour_sets_came.connect(_tip_hand, CONNECT_ONE_SHOT)
	for child: Node in _hand_colours.get_children():
		var swatch: Control = child as Control
		var each: PartLibrary.BrickColor = library.color(int(str(child.name).trim_prefix("Colour")))
		if swatch == null or each == null:
			continue
		var tip: String = PartsDock.colour_said(each)
		if counted:
			# Made in it, never made in it, or not known, as the bin's swatches
			# work it out (PartsBin._mark_swatches): a set that has it is proof.
			var sets: int = library.sets_in_colour(info.id, each.code)
			var made: int = 0
			if info.availability_known():
				made = 1 if info.colors.has(each.code) else (-1 if info.never_made_in(each.code) else 0)
			if made < 0 and sets > 0:
				made = 1 if each.plain_code == each.code else 0
			tip = PartsBin.swatch_tip(library, each, info, made, sets)
		swatch.tooltip_text = tip
		swatch.accessibility_name = PartsDock.colour_said(each)
		swatch.accessibility_description = tip.get_slice("\n", 1) if counted else ""


## New's parts: those first made in the catalogue's last two years, the
## newest first (PartsBin.newest), worked out the first time New is chosen.
func _newest() -> Array:
	var size: int = library.ids().size()
	if _new_cache.is_empty() or int(_new_cache[0]) != size:
		_new_cache = [size, PartsBin.newest(library, _new_latest)]
	return _new_cache[1]


func _lay_items() -> void:
	_items.clear()
	for info: PartLibrary.PartInfo in _found:
		var plain: PartLibrary.PartInfo = info.folds_under()
		if plain != null and plain != info and _folds.has(plain.id):
			continue
		var versions: Array = _folds.get(info.id, [])
		_items.append([info, versions.size(), 0])
		if not versions.is_empty() and _open.has(info.id):
			for version: PartLibrary.PartInfo in versions:
				_items.append([version, 0, 1])


## [param part_id]'s versions shown after it, or folded away again.
func toggle_versions(part_id: String) -> void:
	if not _folds.has(part_id):
		return
	if _open.has(part_id):
		_open.erase(part_id)
	else:
		_open[part_id] = true
	_lay_items()
	_grid.show_items(_items, false)
	_say_status()


func _say_status() -> void:
	var count: int = _items.size()
	var folded: int = 0
	for plain: String in _folds:
		if not _open.has(plain):
			folded += (_folds[plain] as Array).size()
	# Tiles with a "+N" listed: the line's hover says what it counts.
	var badges: bool = folded > 0
	var where: String = ""
	if not _kind.is_empty():
		where = _kind
	var line: String = ""
	## What the line's short words stand for, on hover.
	var tip: String = ""
	# A count's line is written in English, "10,466 parts", and said in the
	# language as the line draws it, the count grouped as the language groups
	# it (Language.Words): said in the language first, the count put in after
	# stayed "10,466" in French and German (reds22).
	if _place == LIKE and not _about().is_empty():
		# Said as the bin's line said it (PartsBin.show_counts): what the
		# parts are like and what a click on one does. Replace… shows them
		# here, and the line counted them and the catalogue's rest (340
		# parts, 28,208 more), as if they were All.
		var like: PartLibrary.PartInfo = library.parts.get(_about())
		var named: String = PartsBin.tile_name(like) if like != null else _about()
		var words: String = _query.strip_edges()
		if count == 0 and words.is_empty():
			line = "Reading the parts' sizes and kinds…"
		elif count == 0:
			line = "No part like %s has “%s”" % [named, words]
		elif words.is_empty():
			line = ("Parts like %s: its size and kind first; a tap swaps the selection" if by_finger
				else "Parts like %s: its size and kind first; a click swaps the selection") % named
		else:
			line = ("Parts like %s, with “%s”: its size and kind first; a tap swaps the selection"
				if by_finger
				else "Parts like %s, with “%s”: its size and kind first; a click swaps the selection") \
				% [named, words]
		_say(line, "Five of its size and kind, then the rest of its size by use, nearby kinds "
			+ "among them, then its kind in other sizes; its prints folded under it")
		return
	match _place:
		TECHNIQUES:
			if count == 0:
				line = tr("No technique answers \"%s\": try fewer words") % _query.strip_edges()
			else:
				line = Language.count(count, "%s construction: click it to hold it whole",
					"%s constructions: click one to hold it whole") % PartsBin._comma(count)
			_say(line)
			return
		PALETTES:
			_say_palettes()
			return
		NEW:
			line = "New: %s parts first made since %d" % [PartsBin._comma(count),
				_new_latest - PartsBin.NEW_YEARS + 1] if count > 0 \
				else tr("No new part answers \"%s\"") % _query.strip_edges()
		RECENT:
			line = "Recent: %s parts" % PartsBin._comma(count) if count > 0 \
				else tr("The parts you take are kept here, newest first")
		FAVOURITES:
			line = "Favourites: %s parts" % PartsBin._comma(count) if count > 0 \
				else tr("Right-click a part to keep it here")
		FITS:
			line = "%s parts fit" % PartsBin._comma(count) if count > 0 \
				else tr("Select a part to see what fits it")
		_:
			if not _set_title.is_empty() and set_source != null:
				line = "%s of the set's parts, each in its colour" % PartsBin._comma(count)
			elif count == 0 and set_source != null and (set_source.get("_set_go") as Button).visible \
					and PartsBin.SET_TYPED.search(_query.strip_edges().to_lower()) != null:
				# A set's number: its line above offers to build from it.
				line = tr("A set's number: build from its parts above")
			elif count == 0 and not _query.strip_edges().is_empty():
				line = tr("No part answers \"%s\": try fewer words") % _query.strip_edges()
			else:
				line = Counted.grouped(count, "part")
				# Every part listed, nothing asked: the line's two numbers are
				# the search's whole catalogue (catalogue_count), what the list
				# shows and the rest, so the counts add up.
				var more: int = catalogue_count() - count
				if _query.strip_edges().is_empty() and where.is_empty() and _set_title.is_empty() \
						and _named_colour < 0 and more > 0:
					# Short enough for the line, what they are on hover: "18,082
					# more: prints, versions an..." was cut (uxaudit4 item 10).
					tip = line + " · " + "%s more: prints, versions and older parts" % PartsBin._comma(more)
					line += " · " + "%s more" % PartsBin._comma(more)
					folded = 0
	if count > 0 and folded > 0:
		# Said as people say it: the prints and other versions of a part
		# are inside its tile, not "variants folded". Its "+" is the tiles'
		# "+N", so the line is their legend: a "+25" alone said nothing of
		# what it counts (uxaudit6 item 2).
		line += " · " + "+%s prints and versions inside" % PartsBin._comma(folded)
	if not where.is_empty() and count > 0:
		line += " · " + where
	if _named_colour >= 0 and library.color(_named_colour) != null:
		line += " · " + tr("in %s") % PartsDock.colour_said(library.color(_named_colour))
	# A photo's answer: how sure Brickognize is of the first.
	if not _guesses.is_empty() and count > 0:
		var first: PartLibrary.PartInfo = _items[0][0]
		line = tr("From the photo: %d%% sure it is %s") % [roundi(float(_guesses.get(first.id, 0.0)) * 100.0),
			first.id]
	elif count > 0 and badges:
		tip = (line if tip.is_empty() else tip) + "\n" \
			+ "A part's +N: how many prints and versions of it are inside its tile. Press it to show them."
	_say(line, tip)


## [param line] under the search, the whole of it on hover ([param tip]
## where the line says it short), since a narrow panel cuts its end.
func _say(line: String, tip: String = "") -> void:
	if _status != null:
		_status.text = line
		_status.tooltip_text = line if tip.is_empty() else tip
		# Folded (fold_filters), only where nothing is listed: its words then
		# say why; the count is the filter's tooltip.
		var shown: bool = not short_tiles() or _items.is_empty()
		if _status.visible != shown:
			_status.visible = shown
		if _filter != null and folded:
			_filter.tooltip_text = line


## A place chip's tooltip, in English: the chip says it in the language in
## use as it shows it, and again after another is chosen.
func _place_tip(place: String) -> String:
	match place:
		RECENT:
			return "The parts you took last, newest first"
		FAVOURITES:
			return "The parts you keep: right-click a part to add it"
		PALETTES:
			return "Your own palettes: parts in their colours and sub-assemblies, named and kept for every model"
		FITS:
			return "What fits the selected part, or the part in hand"
		TECHNIQUES:
			return "Worked constructions, each held whole by a click: a window in a wall, a hinge, a turntable"
		NEW:
			return "The parts first made in the last two years, the newest first"
	return "Every part"


# ---------------------------------------------------------------- taking

## The first part listed taken in hand: Enter in the search.
func take_first() -> void:
	if _items.is_empty():
		return
	_take_item(_items[0], true)


## The part or construction of [param item] (an entry of the list) taken.
func _take_item(item: Array, by_keyboard: bool = false) -> void:
	var kept: Dictionary = item[5] if item.size() > 5 else {}
	if item[0] != null:
		_chose_entry(kept)
		_take(item[0], by_keyboard, Collection.colour_of(str(item[4])) if item.size() > 4 else -1)
	elif not kept.is_empty():
		_take_kept(kept, by_keyboard)
	elif item.size() > 3:
		_take_technique(str((item[3] as Dictionary)["name"]))


## [param info] taken in hand, as the bin takes a part (PartsBin._on_part):
## its colour first where the search named one, kept as recent, lit, and
## part_chosen, which Main's _on_part_chosen takes.
func _take(info: PartLibrary.PartInfo, by_keyboard: bool = false, colour: int = -1) -> void:
	if _place == LIKE and like_swap.is_valid():
		like_swap.call(info.id)
		return
	# A set's tile is a part in its colour: taken in it (the bin's set tiles).
	if colour >= 0 and colour != held_colour():
		choose_colour(colour)
	elif _named_colour >= 0 and _named_colour != held_colour():
		choose_colour(_named_colour)
	PartShelf.used(info.id)
	_lit = info.id
	_grid.light()
	part_chosen.emit(info.id)
	# The keys are the model's once a part is taken, as they were from the old
	# bin's tiles: a tile clicked kept them in the browser, and B, R and the
	# arrows went to its grid and search instead (focus_check, launchfix).
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and (by_keyboard or is_ancestor_of(focused)):
		focused.release_focus()
	if by_keyboard:
		chose_by_keyboard.emit()
	if _place == RECENT:
		_relist()


## A press, move or release on a tile, from the grid: a click takes the
## part, a drag carries it into the model, a right-click keeps it as a
## favourite; under a finger a drag scrolls and a tap takes.
func _cell_input(cell: Cell, event: InputEvent) -> void:
	if cell.info == null:
		# A construction's tile: a click (or a tap) holds it whole; a
		# palette's sub-assembly too, and a palette's own tile opens it.
		var tap := event as InputEventMouseButton
		if (not cell.technique.is_empty() or not cell.kept.is_empty()) and tap != null \
				and tap.button_index == MOUSE_BUTTON_LEFT:
			cell.accept_event()
			if tap.pressed:
				_drag_from = tap.global_position
				_grid.scrolled_by_finger = false
			elif _grid.scrolled_by_finger:
				_grid.scrolled_by_finger = false
				_grid.let_go_finger()
			elif _drag_from != Vector2.INF and cell.get_global_rect().has_point(tap.global_position):
				_drag_from = Vector2.INF
				if not cell.kept.is_empty():
					_take_kept(cell.kept, false)
				else:
					_take_technique(str(cell.technique["name"]))
		var slid := event as InputEventMouseMotion
		if by_finger and slid != null and _drag_from != Vector2.INF \
				and (slid.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			cell.accept_event()
			_grid.finger_scroll(slid, _drag_from)
		return
	var press := event as InputEventMouseButton
	if press != null:
		if press.button_index == MOUSE_BUTTON_RIGHT and press.pressed:
			toggle_favourite(cell.info.id)
			cell.accept_event()
		elif press.button_index == MOUSE_BUTTON_LEFT and press.pressed and press.double_click \
				and not _pressed_on.is_empty():
			# A double-click swaps what was selected for the part (under Fits
			# puts it on a free connector of it), as the bin's did: the first
			# click took the part in hand already.
			cell.accept_event()
			_drag_from = Vector2.INF
			_double_clicked(cell.info.id, cell.set_colour() if not cell.key.is_empty() else held_colour())
		elif press.button_index == MOUSE_BUTTON_LEFT and press.pressed:
			# What a double-click would act on, before this click takes the
			# part in hand and the selection with it.
			_pressed_on = PackedInt64Array(builder.selection.keys()) if builder != null \
				else PackedInt64Array()
			_pressed_mode = verbs.mode if verbs != null else ""
			_drag_from = press.global_position
			_drag_cell = cell
			_grid.scrolled_by_finger = false
			cell.accept_event()
			# A finger held still on a tile: its whole name and number in the
			# line over the tiles, where a pointer's tooltip has it, and
			# nothing taken as it lets go (uxaudit4 item 10).
			if by_finger and is_inside_tree():
				var held: Cell = cell
				get_tree().create_timer(HOLD_NAME_S).timeout.connect(func() -> void:
					if _drag_cell == held and is_instance_valid(held) and held.info != null \
							and _drag_from != Vector2.INF and not _grid.scrolled_by_finger:
						_drag_from = Vector2.INF
						_drag_cell = null
						_say("%s · %s" % [PartsBin.said_name(held.info), held.info.id]))
		elif press.button_index == MOUSE_BUTTON_LEFT:
			var from: Vector2 = _drag_from
			_drag_from = Vector2.INF
			_drag_cell = null
			cell.accept_event()
			if _grid.scrolled_by_finger:
				_grid.scrolled_by_finger = false
				_grid.let_go_finger()
				return
			if not _drag_part.is_empty():
				_drag_part = ""
				part_dropped.emit(press.global_position)
				return
			if from != Vector2.INF and cell.get_global_rect().has_point(press.global_position):
				_chose_entry(cell.kept)
				_take(cell.info, false, cell.set_colour())
		return
	var motion := event as InputEventMouseMotion
	if motion == null or _drag_from == Vector2.INF \
			or (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		return
	cell.accept_event()
	if by_finger:
		_grid.finger_scroll(motion, _drag_from)
		return
	if _drag_part.is_empty():
		if motion.global_position.distance_to(_drag_from) < DRAG_START:
			return
		_drag_part = cell.info.id
		_chose_entry(cell.kept)
		_take(cell.info, false, cell.set_colour())
	part_drag_moved.emit(motion.global_position)


func is_dragging_part() -> bool:
	return not _drag_part.is_empty()


## A tile double-clicked with parts selected at its first press: they are
## swapped for [param part_id] (Verbs.replace), in [param colour] where it is
## a set's; under Fits it is put on a free connector of them instead
## (PartFits.put_on), so a beam's holes fill a pin a double-click. Then the
## tool it began in, as the bin's double-click did (PartsBin._double_clicked).
func _double_clicked(part_id: String, colour: int) -> void:
	var on: PackedInt64Array = _pressed_on
	_pressed_on = PackedInt64Array()
	if on.is_empty() or verbs == null or builder == null:
		return
	var alive := PackedInt64Array()
	for brick_id: int in on:
		if builder.world.get_brick(brick_id) != null:
			alive.append(brick_id)
	if alive.is_empty():
		return
	# The parts pressed are the model's open now: fetched in another opened
	# meanwhile, they are not that one's, and nothing is swapped.
	var by: Builder.Intent = Builder.carry()
	if not await _part_here(part_id):
		verbs.say.call(tr("%s could not be fetched: try again in a moment") % part_id)
		return
	if not by.admitted():
		return
	# The selection as the first click found it.
	var same: bool = builder.selection.size() == alive.size()
	for brick_id: int in alive:
		same = same and builder.selection.has(brick_id)
	if not same:
		builder.selection.clear()
		for brick_id: int in alive:
			builder.selection[brick_id] = true
		builder.selection_changed.emit(builder.selection.size())
	if _place == FITS:
		var eye: Vector3 = verbs.camera.global_position if verbs.camera != null \
			else builder.world.get_brick(alive[0]).transform.origin + Vector3(0.0, 400.0, 400.0)
		var put: Dictionary = PartFits.put_on(builder, library, alive, part_id, colour, eye)
		if int(put["brick"]) != 0:
			verbs.edited.call()
		verbs.say.call(str(put["words"]))
	else:
		builder.held_part = part_id
		await verbs.replace()
	if not _pressed_mode.is_empty() and _pressed_mode != "place":
		verbs.set_mode(_pressed_mode)


## Whether [param part_id]'s shape is here to put down: on the web, fetched
## first, a few seconds at most, as a part taken from a tile is.
func _part_here(part_id: String) -> bool:
	if library.is_resident(part_id) or library.mesh_for(part_id) != null:
		return true
	library.request_mesh(part_id, true)
	var asked: int = Time.get_ticks_msec()
	while not library.is_resident(part_id) and Time.get_ticks_msec() - asked < FETCH_WAIT_MS:
		await get_tree().process_frame
	return library.mesh_for(part_id) != null


func toggle_favourite(part_id: String) -> void:
	PartShelf.toggle_favourite(part_id)
	_grid.mark_favourites()
	if _place == FAVOURITES:
		_relist()


# ---------------------------------------------------------------- keys

func _search_keys(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode == KEY_DOWN and not _items.is_empty():
		_grid.focus_cursor(0)
		_search.accept_event()
	elif key.keycode == KEY_ESCAPE and not _search.text.is_empty():
		search_for("")
		_search.accept_event()


## A key on the grid: the arrows walk it, Enter takes, F keeps, V opens a
## tile's versions; a letter goes back to the search with it.
func _grid_key(key: InputEventKey) -> bool:
	var at: int = _grid.cursor
	var across: int = _grid.columns
	match key.keycode:
		KEY_LEFT:
			_grid.focus_cursor(at - 1)
		KEY_RIGHT:
			_grid.focus_cursor(at + 1)
		KEY_UP:
			if at - across < 0:
				focus_search()
			else:
				_grid.focus_cursor(at - across)
		KEY_DOWN:
			_grid.focus_cursor(at + across)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if at >= 0 and at < _items.size():
				_take_item(_items[at], true)
		KEY_F:
			if _part_at(at) != null:
				toggle_favourite(_part_at(at).id)
		KEY_V:
			if _part_at(at) != null:
				toggle_versions(_part_at(at).id)
		KEY_DELETE, KEY_BACKSPACE:
			# A palette's tile taken out of it, as Take the one chosen out.
			var kept: Dictionary = _items[at][5] if at >= 0 and at < _items.size() \
				and (_items[at] as Array).size() > 5 else {}
			if not kept.has("entry"):
				return false
			_chose_entry(kept)
			take_out_chosen(true)
		KEY_ESCAPE:
			focus_search()
		_:
			if key.unicode > 32 and not key.ctrl_pressed and not key.meta_pressed:
				focus_search()
				_search.text += char(key.unicode)
				_search.caret_column = _search.text.length()
				_on_typed(_search.text)
			else:
				return false
	return true


## The command [param id] of [constant COMMANDS] run: the registry's call.
func run_command(id: String) -> bool:
	match id:
		"search_parts":
			focus_search()
		"favourite_part":
			var at: int = _grid.cursor
			var part: String = _part_at(at).id if _part_at(at) != null else _lit
			if part.is_empty():
				return false
			toggle_favourite(part)
		"show_variants":
			var at: int = _grid.cursor
			if _part_at(at) == null:
				return false
			toggle_versions(_part_at(at).id)
		"palettes", "new_palette", "palette_keep", "palette_take_out":
			return palettes_act(id)
		_:
			return false
	return true


## The part listed at [param at], or null: none there, or a construction.
func _part_at(at: int) -> PartLibrary.PartInfo:
	if at < 0 or at >= _items.size():
		return null
	return _items[at][0]


## Whether the grid lays rows: as a list, or every palette listed (a named
## collection reads as a row, its picture, its name and what it holds, as
## the bin's were; as a tile its counts were cut, "12 parts, 1 s…").
func in_rows() -> bool:
	return as_list or (_place == PALETTES and _palette_open.is_empty())


func set_as_list(list: bool) -> void:
	as_list = list
	_grid_button.set_pressed_no_signal(not list)
	_list_button.set_pressed_no_signal(list)
	_grid.relayout(true)


# ---------------------------------------------------------------- reading

## The parts of the first [param most] tiles, in order: a check reads them.
func first_found(most: int = 6) -> PackedStringArray:
	var out := PackedStringArray()
	for n: int in mini(most, _items.size()):
		if _items[n][0] != null:
			out.append((_items[n][0] as PartLibrary.PartInfo).id)
	return out


## What the first [param most] tiles in sight say, their names as they read
## (a check reads them: bin_flow, bin_tiles_flow), or the list's first where
## none is laid out yet.
func tile_names(most: int = 16) -> PackedStringArray:
	var out := PackedStringArray()
	for cell: Cell in _grid.visible_cells():
		if out.size() >= most:
			break
		out.append(cell.name_label.text.replace(char(10), " "))
	return out


## The tile of [param part_id] scrolled into sight and returned, or null
## where the list shown has none: Build your first model rings it
## (FirstBuild), wherever All lists it.
func show_part(part_id: String) -> Control:
	for n: int in _items.size():
		var info: Variant = _items[n][0]
		if info is PartLibrary.PartInfo and (info as PartLibrary.PartInfo).id == part_id:
			var one: Cell = _grid.cell_at(n)
			var seen: Rect2 = _grid.get_global_rect().grow(2.0)
			if one == null or not seen.encloses(one.get_global_rect()):
				_grid.reveal(n)
				one = _grid.cell_at(n)
			return one
	# A version folded inside its plain part's tile (a wheel with its tyre in
	# the bare rim's, "+3"): its versions opened, as the tile's "+" opens them,
	# and its own tile given. Its plain part's tile was the only one, and a
	# press there put the bare rim in hand (nextbuild's car).
	var wanted: PartLibrary.PartInfo = library.parts.get(part_id) if library != null else null
	var plain: PartLibrary.PartInfo = wanted.folds_under() if wanted != null else null
	if plain != null and plain != wanted and _folds.has(plain.id) and not _open.has(plain.id) \
			and (_folds[plain.id] as Array).has(wanted):
		toggle_versions(plain.id)
		return show_part(part_id)
	return null


## How many tiles a row of the grid holds now.
func across() -> int:
	return _grid.columns


func listed_count() -> int:
	return _items.size()


func searching() -> bool:
	return _task >= 0 or _waiting_index


## Every control a browser check presses, by name.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {"parts_search": _search, "parts_swatch": _swatch,
		"parts_as_tiles": _grid_button, "parts_as_list": _list_button, "parts_more_kinds": _more_kinds,
		"parts_photo": _photo_button, "parts_list": _grid}
	# The chips folded into one button (fold_filters): their twins in its
	# panel are pressed by the same names once it is open.
	if folded:
		out["parts_filter"] = _filter
	for place: String in _place_chips:
		out["parts_place_" + place.to_lower()] = _place_twins.get(place, _place_chips[place]) if folded \
			else _place_chips[place]
	if not folded:
		for kind: String in _kind_chips:
			out["parts_kind_" + kind.to_lower().replace(" ", "_")] = _kind_chips[kind]
	# The part in hand's colours at the foot, by colour code, and every colour
	# (on a phone the Colour sheet, the part in hand's first).
	out["parts_all_colours"] = _hand_all
	for swatch: Node in _hand_colours.get_children():
		out["parts_hand_" + swatch.name.to_lower()] = swatch
	# The line over the colours and their fold (BwSplit), and the picker
	# grown in their place, by its own names ("colour find", "colour 4").
	if _split != null:
		out["split_parts_colours"] = _split.handle()
		out["fold_parts_colours"] = _split.fold_button()
	if _picker_on and _docked != null:
		out.merge(_docked.controls_by_name())
	# The tiles wholly in sight: the pool keeps a row past the grid's foot,
	# bound and shown but cut off, which the page was told as off the window
	# (app_a11y, once these reached it; at 85% a tile half under the foot too).
	# A construction's by the bin's name for it ("technique window in a wall").
	# Their pictures by place, the first sixteen (bin_tiles_flow reads each
	# tile's square by them).
	var seen: Rect2 = _grid.get_global_rect().grow(2.0)
	var pictured: int = 0
	for cell: Cell in _grid.visible_cells():
		if not seen.encloses(cell.get_global_rect()):
			continue
		if cell.info != null:
			out["parts_tile_" + cell.info.id] = cell
			# A palette's part in its colour, by its key ("palette part 3001/4").
			if cell.kept.has("entry"):
				out["palette part " + cell.key] = cell
		elif cell.kept.has("one"):
			out["palette " + str((cell.kept["one"] as Dictionary)["name"])] = cell
		elif cell.kept.has("assembly"):
			out["sub-assembly " + str((cell.kept["assembly"] as Dictionary)["name"])] = cell
		else:
			out["technique " + str(cell.technique["name"])] = cell
		if pictured < 16:
			pictured += 1
			out["tile picture %d" % pictured] = cell.tile
	# And by the names the parts bin had for the same controls, which 21 browser
	# checks take a part by (tools/web/placing_flow.mjs, assembly_flow.mjs): under
	# the studio's frame this is the parts' search a person sees, the bin's
	# out of sight, and placing never found its "part search" (rel-m385).
	out["part search"] = _search
	out["parts list"] = _grid
	out["photo search"] = _photo_button
	if _telling != null:
		out["photo choose"] = _telling.primary_button()
	if _place_chips.has(ALL):
		out["all parts"] = _place_chips[ALL]
	out["techniques"] = _place_chips[TECHNIQUES]
	out["new parts"] = _place_chips[NEW]
	out.merge(_palette_controls())
	# Building from a set, by the bin's names for its line (setbin_flow).
	out["set words"] = _set_words
	out["set count"] = _set_count
	out["set build"] = _set_go
	out["all parts back"] = _set_back
	for chip: Node in _set_models.get_children():
		if chip.has_meta("file"):
			out["booklet " + str(chip.get_meta("file")).get_basename()] = chip
	out["step back"] = _step_back
	out["step on"] = _step_on
	out["step words"] = _step_words
	out["step stop"] = _step_stop
	var first: Cell = _grid.cell_at(0)
	if first != null:
		out["first part"] = first
		if first.badge.visible:
			out["first fold"] = first.badge
	return out


func grid() -> Grid:
	return _grid


# ------------------------------------------------------------ palettes

## A person's own palettes (APP_UX6 palettes), as Studio's and LDCad's custom
## palettes: named, each holding parts in their colours and whole
## sub-assemblies, kept apart from any model (PartShelf, the file the old bin
## kept them in), so what was gathered in one model is two presses away in
## the next: Palettes, then its tile. Listed as the browser's own tiles, each
## palette drawn by its first entry; one open lists its parts, each taken in
## hand in its own colour as a set's tile is (a drag, a double-click and a
## right-click as any part's), and its sub-assemblies, each held whole as a
## construction is and put down as an assembly of its own name. Filled from
## what is in front of the person: the part in hand, the parts selected in
## the model each in its colour, or the selection as one sub-assembly.

## The colour a sub-assembly's picture is asked in: its own colours.
const ASSEMBLY_COLOUR := 16
## The sub-model mark (the model tree's), on a sub-assembly's tile.
const SUBMODEL_MARK := "res://assets/ui/tools/submodel.svg"
## Add's rows, and More's.
enum { PALETTE_ADD_HELD, PALETTE_ADD_PARTS, PALETTE_ADD_ASSEMBLY }
enum { PALETTE_TAKE_OUT, PALETTE_RENAME_ENTRY, PALETTE_DELETE }

## The palette open, by its id; "" lists them all.
var _palette_open: String = ""
## Its entry chosen last, by id: what Take out and Rename act on, lit.
var _palette_chosen: String = ""
## PartShelf.palettes_revision when they were last listed, and when the file
## was last looked at for another window's change.
var _palette_seen: int = -1
var _palette_looked: int = 0
## The line under the chips: New palette over the list; an open one's way
## back, its name to type over, Add and More.
var _palette_line: PanelContainer
var _palette_back: Button
var _palette_name: LineEdit
var _palette_new: Button
var _palette_add: MenuButton
var _palette_more: MenuButton
## A sub-assembly's name asked (NameQuestion), and a going asked (BwDialog).
var _palette_asker: NameQuestion
var _palette_asking: BwDialog


func _build_palette_line(into: Container) -> void:
	_palette_line = PanelContainer.new()
	_palette_line.name = "PaletteLine"
	_palette_line.theme_type_variation = &"DockBanner"
	_palette_line.visible = false
	into.add_child(_palette_line)
	var row := HBoxContainer.new()
	_palette_line.add_child(row)
	_palette_back = _icon_button("PaletteBack", "")
	_palette_back.text = "‹"
	_palette_back.tooltip_text = "Every palette"
	_palette_back.accessibility_name = tr("Every palette")
	_palette_back.pressed.connect(open_palette.bind(""))
	row.add_child(_palette_back)
	_palette_name = LineEdit.new()
	_palette_name.name = "PaletteName"
	_palette_name.theme_type_variation = &"Field"
	_palette_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_palette_name.custom_minimum_size.x = 48.0
	_palette_name.max_length = PartShelf.NAME_MOST
	_palette_name.accessibility_name = tr("The palette's name")
	_palette_name.tooltip_text = "The palette's name: type over it to rename it"
	# The person's own words, drawn as they are in every language.
	_palette_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_palette_name.text_submitted.connect(func(_text: String) -> void:
		_rename_palette()
		_palette_name.release_focus())
	_palette_name.focus_exited.connect(_rename_palette)
	# Past the most a name keeps is said, never cut without a word.
	_palette_name.text_change_rejected.connect(func(_rejected: String) -> void:
		_say(tr("A name is %d letters at most.") % PartShelf.NAME_MOST))
	row.add_child(_palette_name)
	# In English, each said as it is drawn (a menu chip's words, with its chevron,
	# said again when another language is chosen, _notification).
	_palette_new = _chip("PaletteNew", "New palette")
	_palette_new.tooltip_text = ("A palette of your own, named: fill it with the part in hand or the parts "
		+ "selected in the model, each in its colour or as one sub-assembly")
	_palette_new.pressed.connect(new_palette)
	row.add_child(_palette_new)
	_palette_add = _menu_chip("PaletteAdd", "Add",
		"Keep the part in hand, or the parts selected in the model, in this palette")
	var adding: PopupMenu = _palette_add.get_popup()
	adding.add_item("The part in hand, in its colour", PALETTE_ADD_HELD)
	adding.add_item("The selected parts, each in its colour", PALETTE_ADD_PARTS)
	adding.add_item("The selection, as one sub-assembly…", PALETTE_ADD_ASSEMBLY)
	adding.about_to_popup.connect(_ready_palette_add)
	adding.id_pressed.connect(palette_add)
	row.add_child(_palette_add)
	_palette_more = _menu_chip("PaletteMore", "More",
		"Take the one chosen out, rename a sub-assembly, or delete the palette")
	var more: PopupMenu = _palette_more.get_popup()
	more.add_item("Take the one chosen out", PALETTE_TAKE_OUT)
	more.add_item("Rename the sub-assembly chosen…", PALETTE_RENAME_ENTRY)
	more.add_separator()
	more.add_item("Delete this palette…", PALETTE_DELETE)
	more.about_to_popup.connect(_ready_palette_more)
	more.id_pressed.connect(_on_palette_more)
	row.add_child(_palette_more)


## A chip that opens a menu (the menus' look, BwMenu), its words and chevron.
func _menu_chip(called: String, words: String, tip: String) -> MenuButton:
	var chip := MenuButton.new()
	chip.name = called
	chip.theme_type_variation = &"Chip"
	chip.flat = false
	chip.focus_mode = Control.FOCUS_ACCESSIBILITY
	chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chip.set_meta(&"words", words)
	chip.text = tr(words)
	_chevron(chip)
	chip.tooltip_text = tip
	chip.accessibility_name = tr(words)
	BwMenu.dress(chip.get_popup())
	return chip


## The design system's drawn chevron after [param chip]'s words: it opens
## something. It was a "▾" in the words, which neither Inter nor the engine's
## font has, so every such chip drew an empty box (glyph_probe).
static func _chevron(chip: Button) -> void:
	chip.icon = BwTheme.theme().get_icon(&"chevron_down", &"BwIcons")
	chip.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## The line as the place and the palette open say.
func _show_palette_line() -> void:
	if _palette_line == null:
		return
	var shown: bool = _place == PALETTES
	if _palette_line.visible != shown:
		_palette_line.visible = shown
	var open: bool = not _palette_open.is_empty()
	for control: Control in [_palette_back, _palette_name, _palette_add, _palette_more]:
		control.visible = open
	_palette_new.visible = not open
	# A palette open is a mode the browser is in, as a set built from is:
	# its line on the accent's ground (DockBanner). Over the list, New
	# palette is a chip under the chips, no ground of its own.
	var role: StringName = &"DockBanner" if open else &""
	if _palette_line.theme_type_variation != role:
		_palette_line.theme_type_variation = role
	if open and not _palette_name.has_focus():
		_palette_name.text = str(PartShelf.palette(_palette_open).get("name", ""))


## Every palette as a tile, or the one open's parts and sub-assemblies,
## narrowed by [param query].
func _show_palettes(query: String) -> void:
	_palette_seen = PartShelf.palettes_revision
	var open: Dictionary = PartShelf.palette(_palette_open) if not _palette_open.is_empty() else {}
	if open.is_empty():
		_palette_open = ""
	_show_palette_line()
	var needles: PackedStringArray = PartLibrary.in_ldraw_words(query).split(" ", false)
	var lower: String = query.strip_edges().to_lower()
	_found = []
	_folds.clear()
	_items.clear()
	if open.is_empty():
		for one: Dictionary in PartShelf.palettes():
			if needles.is_empty() or _palette_answers(one, lower, needles):
				var entries: Array = one["entries"]
				if not entries.is_empty() and (entries[0] as Dictionary).has("ldraw"):
					_offer_assembly(entries[0])
				_items.append([null, 0, 0, {}, "", {"palette": str(one["id"]), "one": one}])
	else:
		for entry: Dictionary in open["entries"]:
			var entry_id: String = str(entry["id"])
			if entry.has("ldraw"):
				if needles.is_empty() or str(entry["name"]).to_lower().contains(lower):
					_offer_assembly(entry)
					_items.append([null, 0, 0, {}, "", {"entry": entry_id, "assembly": entry}])
				continue
			var info: PartLibrary.PartInfo = _entry_part(entry)
			if info == null or not needles.is_empty() \
					and PartLibrary.matched(info, needles) == PartLibrary.NOT_MATCHED:
				continue
			_items.append([info, 0, 0, {}, "%s/%d" % [info.id, int(entry["colour"])], {"entry": entry_id}])
	_grid.show_items(_items, true)
	_answered()


## An entry's part as this build has it, or null: a part made on another
## computer, or a build older than the part, has none.
func _entry_part(entry: Dictionary) -> PartLibrary.PartInfo:
	var info: PartLibrary.PartInfo = library.parts.get(library.resolve(str(entry["part"])))
	return info if info != null and info.reachable else null


## Whether a palette's name, or anything in it, answers what is typed.
func _palette_answers(one: Dictionary, lower: String, needles: PackedStringArray) -> bool:
	if str(one["name"]).to_lower().contains(lower):
		return true
	for entry: Dictionary in one["entries"]:
		if entry.has("ldraw"):
			if str(entry["name"]).to_lower().contains(lower):
				return true
			continue
		var info: PartLibrary.PartInfo = _entry_part(entry)
		if info != null and PartLibrary.matched(info, needles) != PartLibrary.NOT_MATCHED:
			return true
	return false


## What a sub-assembly's picture is asked for by: its lines' own, so one kept
## twice is drawn once (the bin's key, PartsBin._assembly_picture).
static func assembly_key(entry: Dictionary) -> String:
	return "palette:" + str(entry["ldraw"]).md5_text()


## The sub-model mark at a tile's corner, at [param of]'s density.
static func assembly_mark(of: Control) -> Texture2D:
	return Icons.icon_for(SUBMODEL_MARK, 14.0, Icons.density(of)) if ResourceLoader.exists(SUBMODEL_MARK) \
		else null


## A sub-assembly's picture offered to the pictures, drawn whole from its
## lines once its parts are here.
func _offer_assembly(entry: Dictionary) -> void:
	var key: String = assembly_key(entry)
	if thumbnails == null or _offered.has(key):
		return
	_offered[key] = true
	var ids := PackedStringArray()
	for item: Dictionary in Carry.from_kept(entry, library):
		if not ids.has(str(item["part"])):
			ids.append(str(item["part"]))
	var lines: Dictionary = entry.duplicate()
	thumbnails.offer_group(key, ids, func(_colour: int) -> Array: return Carry.from_kept(lines, library))


## The palette open's entry with [param entry_id], or none.
func _palette_entry(entry_id: String) -> Dictionary:
	for entry: Dictionary in PartShelf.palette(_palette_open).get("entries", []):
		if str(entry["id"]) == entry_id:
			return entry
	return {}


## The entry a palette's tile is, chosen: what Take out acts on, lit.
func _chose_entry(kept: Dictionary) -> void:
	if kept.has("entry") and _place == PALETTES:
		_palette_chosen = str(kept["entry"])
		_grid.light()


## The entry chosen last in the palette open, or "".
func palette_chosen() -> String:
	return _palette_chosen if _place == PALETTES and not _palette_open.is_empty() else ""


## The palette open, by its id, or "" (for a check).
func palette_open() -> String:
	return _palette_open


## A palette's tile or its sub-assembly's chosen: the palette opened, or the
## sub-assembly held whole.
func _take_kept(kept: Dictionary, by_keyboard: bool) -> void:
	if kept.has("one"):
		open_palette(str(kept["palette"]))
		if by_keyboard:
			_grid.focus_cursor(0)
	elif kept.has("assembly"):
		_take_assembly(str(kept["entry"]), by_keyboard)


## A palette opened, or with "" every palette listed.
func open_palette(id: String) -> void:
	if _place != PALETTES:
		show_place(PALETTES)
	_palette_open = id
	_palette_chosen = ""
	_show_palette_line()
	_asked_at = Time.get_ticks_usec()
	_relist()


## A new palette, opened, its name chosen to be typed over.
func new_palette() -> void:
	# In the reader's language: once made, the name is the person's.
	var id: String = PartShelf.make_palette(tr("Palette"))
	open_palette(id)
	_palette_name.grab_focus()
	_palette_name.select_all()


func _rename_palette() -> void:
	if _palette_open.is_empty():
		return
	var was: String = str(PartShelf.palette(_palette_open).get("name", ""))
	if _palette_name.text.strip_edges().is_empty():
		_palette_name.text = was
		return
	if PartShelf.rename_palette(_palette_open, _palette_name.text):
		_tell("Palette renamed “%s”" % str(PartShelf.palette(_palette_open)["name"]))
		_relist()


## A sub-assembly held whole once its parts' shapes are here (fetched first
## on the web), put down as an assembly of its own name, a number after it
## where the model has one so called.
func _take_assembly(entry_id: String, by_keyboard: bool) -> void:
	var entry: Dictionary = _palette_entry(entry_id)
	_palette_chosen = entry_id
	_grid.light()
	if entry.is_empty():
		return
	var called: String = str(entry["name"])
	var ids := PackedStringArray()
	for item: Dictionary in Carry.from_kept(entry, library):
		if not ids.has(str(item["part"])):
			ids.append(str(item["part"]))
	_say(tr("Getting the parts of %s…") % called)
	for id: String in ids:
		if not library.is_resident(id) and library.mesh_for(id) == null:
			library.request_mesh(id, true)
	for id: String in ids:
		if not await _part_here(id):
			_say("“%s” could not be had: its parts did not load" % called)
			return
	# Read again now every shape is here: its frame is worked out from them.
	var parts: Array = Carry.from_kept(entry, library)
	if parts.is_empty():
		_say("“%s” could not be had: its parts did not load" % called)
		return
	var group: String = PartsBin.unused_assembly(builder, called)
	for item: Dictionary in parts:
		item["group"] = group
		item["unit"] = ""
	construction_chosen.emit(parts, called)
	_say(tr("Holding %s, %d parts: click where it goes") % [called, parts.size()])
	if by_keyboard:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null:
			focused.release_focus()
		chose_by_keyboard.emit()


## The part in hand: [part, colour], or none.
func _held_pair() -> Array:
	var part: String = builder.held_part if builder != null else _lit
	return [] if part.is_empty() else [part, held_colour()]


## The bricks selected in the model, its own parts (not its floor).
func _selected_bricks() -> Array[BrickWorld.Brick]:
	var out: Array[BrickWorld.Brick] = []
	if builder == null or builder.world == null:
		return out
	for brick_id: Variant in builder.selection.keys():
		var brick: BrickWorld.Brick = builder.world.get_brick(int(brick_id))
		if brick != null and not builder.scenery.has(brick.id):
			out.append(brick)
	return out


## Add's rows greyed where they would keep nothing, each saying why.
func _ready_palette_add() -> void:
	var rows: PopupMenu = _palette_add.get_popup()
	var none: bool = _selected_bricks().is_empty()
	rows.set_item_disabled(rows.get_item_index(PALETTE_ADD_HELD), _held_pair().is_empty())
	rows.set_item_tooltip(rows.get_item_index(PALETTE_ADD_HELD),
		tr("Take a part in hand first") if _held_pair().is_empty() else "")
	for id: int in [PALETTE_ADD_PARTS, PALETTE_ADD_ASSEMBLY]:
		rows.set_item_disabled(rows.get_item_index(id), none)
		rows.set_item_tooltip(rows.get_item_index(id), tr("Select parts in the model first") if none else "")


## Add's row [param id] done for the palette open.
func palette_add(id: int) -> void:
	if _palette_open.is_empty():
		return
	var palette_id: String = _palette_open
	var called: String = str(PartShelf.palette(palette_id).get("name", ""))
	match id:
		PALETTE_ADD_HELD:
			var pair: Array = _held_pair()
			if pair.is_empty():
				_tell("Take a part in hand first")
				return
			var added: int = PartShelf.keep_parts(palette_id, [pair])
			var info: PartLibrary.PartInfo = library.parts.get(str(pair[0]))
			var what: String = PartsBin.said_name(info) if info != null else str(pair[0])
			_tell(("Kept %s in “%s”" if added > 0 else "%s is in “%s” already") % [what, called])
		PALETTE_ADD_PARTS:
			var pairs: Array = []
			for brick: BrickWorld.Brick in _selected_bricks():
				pairs.append([brick.part_id, brick.color_code])
			if pairs.is_empty():
				_tell("Select parts in the model first")
				return
			var added: int = PartShelf.keep_parts(palette_id, pairs)
			_tell("Kept %s in “%s”, each in its colour" % [Counted.of(added, "part"), called] if added > 0
				else "Every part selected is in “%s” already" % called)
		PALETTE_ADD_ASSEMBLY:
			var bricks: Array[BrickWorld.Brick] = _selected_bricks()
			if bricks.is_empty():
				_tell("Select parts in the model first")
				return
			var ids: Array = bricks.map(func(brick: BrickWorld.Brick) -> int: return brick.id)
			# As built: a section broken out is kept as it goes in the model.
			var held: Array = Carry.gather(builder.world, library, ids, false, true)
			if held.is_empty():
				return
			var ldraw: String = Carry.as_ldraw(held)
			# Too many to read back is said now, not when it is put down.
			if PartShelf.too_big(ldraw):
				_tell("%s are more than a sub-assembly can keep: keep part of it" % Counted.of(held.size(), "part"))
				return
			var made: String = Carry.made_text(held, library)
			var named: String = await _ask_palette_name("Keep as a sub-assembly", "Keep",
				PartsBin.assembly_named(bricks), palette_id)
			if named.is_empty() or PartShelf.keep_assembly(palette_id, named, ldraw, held.size(), made).is_empty():
				return
			var said: String = PartShelf.clean_name(named)
			_tell("Kept the sub-assembly “%s”, %s, in “%s”" % [said if not said.is_empty() else "Sub-assembly",
				Counted.of(held.size(), "part"), called])
	_relist()


## More's rows greyed where they would do nothing.
func _ready_palette_more() -> void:
	var rows: PopupMenu = _palette_more.get_popup()
	var chosen: Dictionary = _palette_entry(_palette_chosen)
	rows.set_item_disabled(rows.get_item_index(PALETTE_TAKE_OUT), chosen.is_empty())
	rows.set_item_tooltip(rows.get_item_index(PALETTE_TAKE_OUT),
		tr("Choose a part or a sub-assembly in the palette first") if chosen.is_empty() else "")
	rows.set_item_disabled(rows.get_item_index(PALETTE_RENAME_ENTRY), not chosen.has("ldraw"))
	rows.set_item_tooltip(rows.get_item_index(PALETTE_RENAME_ENTRY),
		"" if chosen.has("ldraw") else tr("Choose a sub-assembly in the palette first"))


func _on_palette_more(id: int) -> void:
	if _palette_open.is_empty():
		return
	var palette_id: String = _palette_open
	var one: Dictionary = PartShelf.palette(palette_id)
	match id:
		PALETTE_TAKE_OUT:
			take_out_chosen()
		PALETTE_RENAME_ENTRY:
			var chosen: Dictionary = _palette_entry(_palette_chosen)
			if not chosen.has("ldraw"):
				return
			var entry_id: String = str(chosen["id"])
			var named: String = await _ask_palette_name("Rename the sub-assembly", "Rename", str(chosen["name"]),
				palette_id, entry_id)
			if not named.is_empty() and PartShelf.rename_entry(palette_id, entry_id, named):
				_relist()
		PALETTE_DELETE:
			if await _ask_palette("Delete this palette?",
					"“%s” and the %s in it go. Models built with them keep their parts." % [str(one["name"]),
					PartsBin.palette_counts(one)], "Delete"):
				PartShelf.delete_palette(palette_id)
				_tell("Deleted the palette “%s”" % str(one["name"]))
				open_palette("")


## The entry chosen taken out of the palette open: a part at once, a
## sub-assembly (kept nowhere else) asked first. [param by_keys]: the keys
## stay on the tile that took its place.
func take_out_chosen(by_keys: bool = false) -> void:
	var palette_id: String = _palette_open
	var one: Dictionary = PartShelf.palette(palette_id)
	var chosen: Dictionary = _palette_entry(_palette_chosen)
	if chosen.is_empty():
		_tell("Choose a part or a sub-assembly in the palette first")
		return
	var entry_id: String = str(chosen["id"])
	if chosen.has("ldraw") and not await _ask_palette("Take the sub-assembly out?",
			"“%s” goes from “%s”. Models built with it keep their parts." % [str(chosen["name"]), str(one["name"])],
			"Take out"):
		return
	if PartShelf.take_out(palette_id, entry_id):
		_palette_chosen = ""
		_tell("Took it out of “%s”" % str(one["name"]))
	var at: int = _grid.cursor
	_relist()
	if by_keys and at >= 0 and not _items.is_empty() and is_inside_tree():
		_grid.focus_cursor(mini(at, _items.size() - 1))


## A sub-assembly's name asked (the app's one name question, NameQuestion),
## [param given] first; another of the palette's sub-assemblies' names said
## taken as it is typed, [param own_entry] (one being renamed) keeping its
## own. "" when it is not given.
func _ask_palette_name(title: String, ok: String, given: String, palette_id: String,
		own_entry: String = "") -> String:
	if _palette_asker != null:
		return ""
	var asking := NameQuestion.new()
	for entry: Dictionary in PartShelf.palette(palette_id).get("entries", []):
		if entry.has("ldraw") and str(entry["id"]) != own_entry:
			asking.names.append(str(entry["name"]))
	asking.taken_words = "A sub-assembly in this palette is called “%s” already."
	asking.refuse = func(name: String) -> String:
		return (tr("A name is %d letters at most.") % PartShelf.NAME_MOST) \
			if name.length() > PartShelf.NAME_MOST else ""
	_palette_asker = asking
	var named: String = await asking.ask(self, title, "Its name in the palette", given, ok)
	if _palette_asker == asking:
		_palette_asker = null
	return named


## A question that cannot be taken back (Delete, Take out): the danger role,
## the keys on Cancel. True when [param ok] is chosen.
func _ask_palette(title: String, words: String, ok: String) -> bool:
	if _palette_asking != null:
		return false
	var asked: BwDialog = BwDialog.create(self, title, words, ok, "Cancel")
	asked.danger = true
	_palette_asking = asked
	var said: BwDialog.Result = await asked.ask()
	if _palette_asking == asked:
		_palette_asking = null
	return said == BwDialog.Result.PRIMARY


## What was done, on the window's status bar (EditVerbs.say), else the line.
func _tell(words: String) -> void:
	if verbs != null and verbs.say.is_valid():
		verbs.say.call(words)
	else:
		_say(words)


## Each frame Palettes shows: a change made here or by a session listed, and
## about once a second another window's change read from the file.
func _watch_palettes() -> void:
	# Read (and an entry of this window's that an older copy lost written
	# back) even while a name is typed; listed again once it is not.
	var now: int = Time.get_ticks_msec()
	if now - _palette_looked >= 1000:
		_palette_looked = now
		PartShelf.palettes_changed()
	if PartShelf.palettes_revision != _palette_seen and not (_palette_name != null and _palette_name.has_focus()):
		_relist()


## The line under the chips while Palettes shows.
func _say_palettes() -> void:
	if _palette_open.is_empty():
		var count: int = PartShelf.palettes().size()
		if count == 0:
			_say(tr("No palettes yet: New palette makes one, and Add fills it from the model"))
		elif _items.is_empty():
			_say(tr("No palette answers \"%s\"") % _query.strip_edges())
		else:
			_say("%s, for any model: choose one to open it" % Counted.of(count, "palette"))
		return
	var one: Dictionary = PartShelf.palette(_palette_open)
	if (one.get("entries", []) as Array).is_empty():
		_say(tr("Empty: select parts in the model, or take a part, then Add"))
		return
	# What it holds, as its tile says it; what a click does on hover (a
	# narrow column cut the whole sentence).
	_say(PartsBin.palette_counts(one), "%s\n%s" % [
		tr("%s: a part is taken in hand in its colour, a sub-assembly held whole") % PartsBin.palette_counts(one),
		tr("Right-click a part to keep it in Favourites too")])


## A palette act by its command (Shell, Find a command): "palettes" shows
## them, "new_palette" makes one, "palette_keep" keeps the parts selected in
## the palette open (in a new one where none is), each in its colour,
## "palette_take_out" takes the chosen out.
func palettes_act(act: String) -> bool:
	match act:
		"palettes":
			show_place(PALETTES)
		"new_palette":
			show_place(PALETTES)
			new_palette()
		"palette_keep":
			if _selected_bricks().is_empty():
				return false
			if _place != PALETTES or _palette_open.is_empty() or PartShelf.palette(_palette_open).is_empty():
				show_place(PALETTES)
				new_palette()
			palette_add(PALETTE_ADD_PARTS)
		"palette_take_out":
			if palette_chosen().is_empty():
				return false
			take_out_chosen()
		_:
			return false
	return true


## The palettes' controls by name, for a check: the old bin's names.
func _palette_controls() -> Dictionary:
	var out: Dictionary = {"palettes": _place_chips.get(PALETTES), "palette new": _palette_new,
		"palette back": _palette_back, "palette name": _palette_name, "palette add": _palette_add,
		"palette more": _palette_more}
	if _palette_asker != null and _palette_asker.field != null:
		out["name field"] = _palette_asker.field.text_box()
		out["name ok"] = _palette_asker.dialog.primary_button()
	if _palette_asking != null:
		out["ask ok"] = _palette_asking.primary_button()
	return out


# ================================================================ the grid

## A part's tile: its picture, name and number, the count of its versions
## at its corner, a star when it is a favourite. Pooled by the grid and
## bound to whichever part is listed where it stands.
class Cell extends Button:
	## How far inside the tile's corner its count of versions sits.
	const BADGE_INSET := 8.0

	var tile: ThumbTile
	var name_label: Label
	var number_label: Label
	## Its name alone under its picture, its number left out (a folded
	## sheet's tiles, PartsDock.fold_filters): set by the grid before lay.
	var short_words: bool = false
	var badge: Button
	## Under a finger the count is a fingertip square, as every target is
	## (phone_flow: "its +N a fingertip"), drawn bare, its pill only the size
	## of its words, drawn by the tile under it (_draw_badge): drawn on the
	## square, a 44-point pill covered half the part's picture.
	var finger_badge: bool = false:
		set(value):
			finger_badge = value
			badge.flat = value
			_size_badge()
			queue_redraw()
	## The count the badge draws, "+25": drawn by the badge itself, never its
	## words, which a screen reader read as a button of its own named "+25";
	## its name says what it counts (uxaudit6 #9).
	var count_words: String = ""
	var star: TextureRect
	var info: PartLibrary.PartInfo = null
	## A construction's (Techniques), where [member info] is null.
	var technique: Dictionary = {}
	## The person's own (Palettes): {"entry": id} on a palette's part,
	## {"entry": id, "assembly": entry} on its sub-assembly, {"palette": id,
	## "one": palette} on a palette's own tile; empty on any other.
	var kept: Dictionary = {}
	## A set's part in its colour ("3001/4"), building from a set; "" else.
	var key: String = ""
	var index: int = -1
	var versions: int = 0
	var depth: int = 0
	var listed: bool = false

	func _init() -> void:
		toggle_mode = true
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_PASS
		clip_contents = true
		action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		tile = ThumbTile.new()
		add_child(tile)
		name_label = Label.new()
		name_label.theme_type_variation = &"TileName"
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.max_lines_visible = 2
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# A part's name, said in the language as it is set (PartsBin.said_name)
		# and cut to fit: a name, as the checks read words, never words of the
		# interface. A French name cut short was read as English with no entry
		# (studio_words, trainfix2).
		name_label.set_meta(&"names", true)
		add_child(name_label)
		number_label = Label.new()
		number_label.set_meta(&"names", true)
		number_label.theme_type_variation = &"TileNumber"
		number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		number_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_child(number_label)
		badge = Button.new()
		badge.theme_type_variation = &"CountBadge"
		badge.focus_mode = Control.FOCUS_NONE
		badge.toggle_mode = true
		badge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_child(badge)
		badge.toggled.connect(func(_on: bool) -> void: queue_redraw())
		badge.visibility_changed.connect(queue_redraw)
		badge.draw.connect(_draw_count)
		badge.mouse_entered.connect(badge.queue_redraw)
		badge.mouse_exited.connect(badge.queue_redraw)
		star = TextureRect.new()
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		add_child(star)
		draw.connect(_draw_badge)

	## A finger's count's pill, the size of its words, in the middle of its
	## square: drawn by the tile, under the count's words ([member
	## finger_badge]).
	func _draw_badge() -> void:
		if not finger_badge or not badge.visible or count_words.is_empty():
			return
		var style: StyleBox = badge.get_theme_stylebox(&"pressed" if badge.button_pressed else &"normal")
		var font: Font = badge.get_theme_font(&"font")
		if style == null or font == null:
			return
		var words: Vector2 = font.get_string_size(count_words, HORIZONTAL_ALIGNMENT_LEFT, -1,
			badge.get_theme_font_size(&"font_size"))
		var pill: Vector2 = words + style.get_minimum_size()
		var middle: Vector2 = badge.position + badge.size * 0.5
		draw_style_box(style, Rect2((middle - pill * 0.5).round(), pill.ceil()))

	## The badge's count, in its middle, in the colour its words had.
	func _draw_count() -> void:
		var font: Font = badge.get_theme_font(&"font")
		if font == null or count_words.is_empty():
			return
		var tall: int = badge.get_theme_font_size(&"font_size")
		var colour: Color = badge.get_theme_color(&"font_pressed_color" if badge.button_pressed
			else (&"font_hover_color" if badge.is_hovered() else &"font_color"))
		var words: Vector2 = font.get_string_size(count_words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall)
		var at := Vector2((badge.size.x - words.x) * 0.5,
			(badge.size.y - font.get_height(tall)) * 0.5 + font.get_ascent(tall))
		badge.draw_string(font, at.round(), count_words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, colour)

	## The badge as big as its count and its pill, or a fingertip square.
	func _size_badge() -> void:
		var style: StyleBox = badge.get_theme_stylebox(&"normal")
		var font: Font = badge.get_theme_font(&"font")
		var words: Vector2 = font.get_string_size(count_words, HORIZONTAL_ALIGNMENT_LEFT, -1,
			badge.get_theme_font_size(&"font_size")) if font != null else Vector2(16.0, 14.0)
		words.y = font.get_height(badge.get_theme_font_size(&"font_size")) if font != null else words.y
		var pill: Vector2 = (words + (style.get_minimum_size() if style != null else Vector2.ZERO)).ceil()
		badge.custom_minimum_size = Vector2(maxf(PartsDock.FINGER, pill.x), maxf(PartsDock.FINGER, pill.y)) \
			if finger_badge else pill

	## Its children laid in [param cell] at its size, a tile or a row.
	func lay(cell: Vector2, as_row: bool) -> void:
		listed = as_row
		theme_type_variation = &"ListRow" if as_row else (&"VariantCard" if depth > 0 else &"CardButton")
		size = cell
		var badge_size: Vector2 = badge.get_combined_minimum_size()
		if not as_row:
			var pad: float = 5.0
			var square: float = maxf(cell.x - pad * 2.0, 8.0)
			# Two lines of the name, then the number under them, each its
			# font's own height: a name that wrapped ran over the number.
			# Left-aligned under the picture, as the layout's tiles are
			# (docs/STUDIO_LAYOUT.md: picture, name, number).
			var line: float = _line_tall(name_label)
			# The picture as tall as the tile leaves it over its words, up to
			# square: a finger's tiles are shorter than wide (Grid.relayout),
			# the picture drawn whole in the middle (ThumbTile.square_of).
			# No number on a folded sheet's tiles (Grid.relayout).
			var folded_words: bool = short_words
			if number_label.visible == folded_words:
				number_label.visible = not folded_words
			var tall: float = clampf(cell.y - pad - 1.0 - line * 2.0
				- (0.0 if folded_words else _line_tall(number_label)), 8.0, square)
			tile.position = Vector2(pad, pad)
			tile.size = Vector2(square, tall)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			name_label.position = Vector2(pad, pad + tall + 1.0)
			# The name wraps 2 units into the right pad: a left-aligned line
			# only ends there. The scroll gutter took 2 units from each of a
			# desk's three tiles (75 to 73), and a Brick 2×4×2's kind and size
			# no longer fit its line: two such bricks read alike (trainfix).
			name_label.size = Vector2(square + 2.0, line * 2.0)
			number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			number_label.position = Vector2(pad, pad + tall + 1.0 + line * 2.0)
			number_label.size = Vector2(square, _line_tall(number_label))
			star.position = Vector2(5.0, 5.0)
			star.size = Vector2(14.0, 14.0)
		else:
			var pad: float = 4.0
			var square: float = cell.y - pad * 2.0
			var indent: float = 14.0 if depth > 0 else 0.0
			tile.position = Vector2(pad + indent, pad)
			tile.size = Vector2(square, square)
			var words_x: float = pad * 2.0 + square + indent + 4.0
			var words_w: float = maxf(cell.x - words_x - badge_size.x - 10.0, 20.0)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			name_label.max_lines_visible = 1
			name_label.position = Vector2(words_x, cell.y * 0.5 - 17.0)
			name_label.size = Vector2(words_w, 18.0)
			number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			number_label.position = Vector2(words_x, cell.y * 0.5 + 1.0)
			number_label.size = Vector2(words_w, 14.0)
			star.position = Vector2(pad + indent, pad)
			star.size = Vector2(12.0, 12.0)
		if not as_row:
			name_label.max_lines_visible = 2
		_fit_name()
		_place_badge()

	## The name in its two lines (a row's one), keeping its kind, its size and
	## the words at its end that tell it from the next (PartsDock.fit_name):
	## "Technic Gear 24 … Clutch", never cut at its end ("Technic Gear 24...",
	## uxaudit4 item 10) nor at both ("…2×4×1.333 with Curve…", uxaudit6
	## item 2). The whole name is the tooltip.
	func _fit_name() -> void:
		if info == null:
			return
		var said: String = PartsBin.said_name(info)
		var width: float = name_label.size.x
		var font: Font = name_label.get_theme_font("font")
		if width <= 8.0 or font == null:
			name_label.text = said
			return
		name_label.text = PartsDock.fit_name(said, width, font, name_label.get_theme_font_size("font_size"),
			1 if listed else 2)

	## The name cut keeping its kind and size first, then the first of its
	## words [param other] (another listed part's name, shown alike) has not
	## (PartWords.apart): "Wing 2×4 Left … Chamfer" beside "Wing 2×4 Right …
	## Chamfer". Never words [param taken] has for another part (words shown
	## in sight, by the whole name they stand for): a Brick 2×4×2 with Curved
	## Top told apart without its size read as the 2×4×1.333's tile beside
	## it. Left as it was where nothing keeping the kind fits.
	func fit_apart(other: String, taken: Dictionary = {}) -> void:
		var font: Font = name_label.get_theme_font("font")
		if font == null:
			return
		var font_size: int = name_label.get_theme_font_size("font_size")
		var lines: int = 1 if listed else 2
		var width: float = name_label.size.x
		var said: String = PartsBin.said_name(info)
		var text: String = PartWords.apart(said, other, func(words: String) -> bool:
			return str(taken.get(words, said)) == said and PartsDock._lines_of(words, width, font, font_size) <= lines)
		if not text.is_empty():
			name_label.text = text

	## A line of [param label]'s words, tall, in its theme's font and size.
	static func _line_tall(label: Label) -> float:
		var font: Font = label.get_theme_font("font")
		var size_now: int = label.get_theme_font_size("font_size")
		return font.get_height(size_now) + label.get_theme_constant("line_spacing") if font != null else 16.0

	## The count inside the tile's top right corner, clear of its edge and
	## its rounding (at 4 units it read as sitting on the tile's top edge),
	## or at a row's end.
	func _place_badge() -> void:
		var badge_size: Vector2 = badge.get_combined_minimum_size()
		badge.size = badge_size
		if listed:
			badge.position = Vector2(size.x - badge_size.x - 6.0, (size.y - badge_size.y) * 0.5)
		else:
			# A finger's square to the tile's corner, its pill still inside it.
			var inset: float = 0.0 if finger_badge else BADGE_INSET
			badge.position = Vector2(size.x - badge_size.x - inset, inset)
		queue_redraw()

	## The part at [param at] of the list, drawn in [param colour].
	func bind(item: Array, at: int, colour: int, thumbs: PartThumbnails, star_icon: Texture2D) -> void:
		index = at
		info = item[0]
		versions = int(item[1])
		depth = int(item[2])
		technique = item[3] if item.size() > 3 else {}
		key = str(item[4]) if item.size() > 4 else ""
		kept = item[5] if item.size() > 5 else {}
		tile.modulate = Color.WHITE
		if info == null:
			if kept.has("assembly"):
				_bind_assembly(thumbs)
			elif kept.has("one"):
				_bind_palette(thumbs)
			else:
				_bind_technique(colour, thumbs)
			return
		if not key.is_empty():
			colour = Collection.colour_of(key)
		var said: String = PartsBin.said_name(info)
		name_label.text = said
		_fit_name()
		number_label.text = "%s · %s" % [info.id, PartsDock.kind_said(info.category)] \
			if listed and not info.category.is_empty() else info.id
		badge.visible = versions > 0
		count_words = "+%d" % versions
		badge.text = ""
		_size_badge()
		badge.reset_size()
		_place_badge()
		badge.queue_redraw()
		# Said in words on hover and to a screen reader, which heard "+25" as
		# a button of its own (uxaudit6 items 2 and 9); the count line under
		# the search is the "+" sign's legend.
		badge.tooltip_text = tr_n("%d print or version of %s inside: press to show it",
			"%d prints and versions of %s inside: press to show them", versions) % [versions, said]
		badge.accessibility_name = tr_n("%d print or version inside", "%d prints and versions inside",
			versions) % versions
		var fixed: int = info.fixed_colour if info.fixed_colour >= 0 else colour
		# A printed or stickered part is drawn with its print: without it every
		# variant of 3001 is the same brick (PartThumbnails.request).
		var printed: bool = info.decor() != 0
		tile.show_part(info.id, fixed, printed, true)
		tile.sketch = null
		if thumbs != null:
			var ready: ImageTexture = thumbs.peek(info.id, fixed, printed)
			if ready != null:
				tile.show_picture(ready, false)
			else:
				# The part's shape from what the catalogue says of it while
				# its picture comes, never a blank square (bin_tiles_flow;
				# the bin's tiles drew it so).
				ThumbTile.sketch_for(tile, thumbs)
		star.texture = star_icon if PartShelf.is_favourite(info.id) else null
		tooltip_text = "%s · %s\n%s" % [said, info.id, "Drag it into the model, or click to take it"]
		# Its name and number, a pause between them, and the count its badge
		# shows said with it: the badge was a "+25" of its own (uxaudit6 #9).
		accessibility_name = "%s, %s" % [said, info.id]
		accessibility_description = badge.tooltip_text if versions > 0 else ""

	## The colour a set's tile is taken in, or -1 for any other tile.
	func set_colour() -> int:
		return Collection.colour_of(key) if not key.is_empty() else -1

	## A set's tile: how many of its part in its colour are left, after its
	## number, and dimmed when none are (it can still be used), as the bin's.
	func show_left(left: int) -> void:
		number_label.text = "%s · %s" % [info.id, PartsBin.count_words(left)]
		tile.modulate = Color(1, 1, 1, 0.38) if left <= 0 else Color.WHITE

	## A construction's tile: its picture drawn from its parts in
	## [param colour], its name, how many parts, and when and why it is used.
	func _bind_technique(colour: int, thumbs: PartThumbnails) -> void:
		var techniques: GDScript = Later.script(&"Techniques")
		var called: String = str(technique["name"])
		var said: String = techniques.title(called)
		var count: int = (technique["bricks"] as Array).size()
		name_label.text = said
		number_label.text = tr_n("%d part", "%d parts", count) % count
		badge.visible = false
		star.texture = null
		var key: String = PartsDock.TECHNIQUE_KEY + called
		tile.show_part(key, colour, false, true)
		tile.sketch = null
		if thumbs != null:
			var ready: ImageTexture = thumbs.peek(key, colour)
			if ready != null:
				tile.show_picture(ready, false)
		tooltip_text = "%s: %s.\n\n%s\n\n%s" % [said, technique.get("when", ""), technique.get("why", ""),
			tr("Click to hold it whole")]
		accessibility_name = said
		accessibility_description = "%s. %s" % [techniques.reason(technique), tr_n("%d part", "%d parts", count) % count]

	## A palette's sub-assembly: drawn whole from its lines, its name, how
	## many parts, and the mark the model tree gives a sub-assembly where a
	## part's star would be.
	func _bind_assembly(thumbs: PartThumbnails) -> void:
		var entry: Dictionary = kept["assembly"]
		var called: String = str(entry["name"])
		var count: int = int(entry.get("count", 0))
		name_label.text = called
		number_label.text = tr_n("%d part", "%d parts", count) % count
		badge.visible = false
		star.texture = PartsDock.assembly_mark(self)
		_show_kept_picture(entry, thumbs)
		tooltip_text = "“%s”: a sub-assembly of %s\nChoose it to hold it whole: a click puts it down" % [
			called, Counted.of(count, "part")]
		accessibility_name = "%s, a sub-assembly of %s" % [called, Counted.of(count, "part")]
		accessibility_description = ""

	## A palette's own tile: its first entry's picture, its name and what it
	## holds; a click opens it.
	func _bind_palette(thumbs: PartThumbnails) -> void:
		var one: Dictionary = kept["one"]
		var called: String = str(one["name"])
		name_label.text = called
		number_label.text = PartsBin.palette_counts(one)
		badge.visible = false
		star.texture = null
		var entries: Array = one.get("entries", [])
		_show_kept_picture(entries.front() if not entries.is_empty() else {}, thumbs)
		tooltip_text = "“%s”: %s\nChoose it to open it" % [called, PartsBin.palette_counts(one)]
		accessibility_name = called
		accessibility_description = PartsBin.palette_counts(one)

	## The picture of a palette's entry: a part in its colour, a sub-assembly
	## whole (offered to the pictures by the dock as it was listed), or none.
	func _show_kept_picture(entry: Dictionary, thumbs: PartThumbnails) -> void:
		tile.sketch = null
		if entry.has("ldraw"):
			var whole: String = PartsDock.assembly_key(entry)
			tile.show_part(whole, PartsDock.ASSEMBLY_COLOUR, false, true)
			var drawn: ImageTexture = thumbs.peek(whole, PartsDock.ASSEMBLY_COLOUR) if thumbs != null else null
			if drawn != null:
				tile.show_picture(drawn, false)
			return
		var library: PartLibrary = thumbs.library if thumbs != null else null
		var part: PartLibrary.PartInfo = library.parts.get(library.resolve(str(entry.get("part", "")))) \
			if library != null and entry.has("part") else null
		if part == null:
			tile.show_part("", 0, false, true)
			return
		var colour: int = part.fixed_colour if part.fixed_colour >= 0 else int(entry.get("colour", 16))
		tile.show_part(part.id, colour, part.decor() != 0, true)
		var ready: ImageTexture = thumbs.peek(part.id, colour, part.decor() != 0)
		if ready != null:
			tile.show_picture(ready, false)
		else:
			ThumbTile.sketch_for(tile, thumbs)


## The tiles in sight and a row more, made once and bound again as the list
## scrolls: a list of 28,000 parts is a screenful of controls. Its own
## scroll bar; a wheel, the bar, the keys or a finger move it.
class Grid extends Control:
	var dock: PartsDock
	var columns: int = 3
	var cell: Vector2 = Vector2(96, 140)
	var scroll: float = 0.0
	var cursor: int = -1
	var scrolled_by_finger: bool = false
	var _bar: VScrollBar
	var _pool: Array[Cell] = []
	var _items: Array = []
	var _star: Texture2D
	var _watched: Array[ThumbTile] = []
	var _fling: float = 0.0
	var _finger_last: Vector2 = Vector2.INF
	var _finger_at: int = 0
	## Where a finger came down on a tile's "+N" ([method _on_badge_input]).
	var _badge_from: Vector2 = Vector2.INF

	func _init() -> void:
		clip_contents = true
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		_bar = VScrollBar.new()
		_bar.name = "Bar"
		_bar.value_changed.connect(func(value: float) -> void:
			if absf(value - scroll) > 0.5:
				scroll = value
				_place_cells())
		add_child(_bar)
		resized.connect(func() -> void: relayout(false))

	func dress() -> void:
		var path: String = "res://assets/ui/tools/star.svg"
		_star = Icons.icon_for(path, 14.0, Icons.density(self)) if ResourceLoader.exists(path) else null
		relayout(true)

	func show_items(items: Array, to_top: bool) -> void:
		_items = items
		if to_top:
			scroll = 0.0
			cursor = -1 if cursor < 0 else 0
		relayout(true)

	## The tile size and columns for the width now, and every cell placed.
	func relayout(rebind: bool) -> void:
		if dock == null:
			return
		# The tiles a gutter short of the bar, kept whether it shows or not,
		# as every scroller's (BwTokens.SCROLL_GUTTER; they stood 2 from it).
		var bar_w: float = _bar.get_combined_minimum_size().x
		var room: float = maxf(size.x - bar_w - BwTokens.SCROLL_GUTTER, 40.0)
		if dock.in_rows():
			columns = 1
			cell = Vector2(room, PartsDock.ROW_FINGER if dock.by_finger else PartsDock.ROW_TALL)
		else:
			var least: float = PartsDock.TILE_FINGER if dock.by_finger else PartsDock.TILE_LEAST
			columns = maxi(1, floori((room + PartsDock.GAP) / (least + PartsDock.GAP)))
			var wide: float = floorf((room - PartsDock.GAP * (columns - 1)) / columns)
			# Under a finger the picture is shorter than the tile is wide
			# (phone.png): a square one left a phone's half sheet one row and
			# a sliver, and on its side none whole.
			var picture: float = roundf(wide * PartsDock.FINGER_PICTURE) if dock.by_finger else wide - 10.0
			var words: float = PartsDock.TILE_WORDS
			# Folded on a short sheet (fold_filters, a phone on its side): its
			# name alone under a shorter picture, two rows in sight; its number
			# is the finger held on it (the tile's tooltip). An upright phone's
			# too (compact, phone.png).
			if dock.short_tiles():
				picture = roundf(wide * PartsDock.FOLDED_PICTURE)
				words = PartsDock.TILE_WORDS_FOLDED
			cell = Vector2(wide, picture + words)
		_bar.position = Vector2(size.x - bar_w, 0.0)
		_bar.size = Vector2(bar_w, size.y)
		if rebind:
			for one: Cell in _pool:
				one.index = -1
		_place_cells()

	func _row_tall() -> float:
		return cell.y + PartsDock.GAP

	func _content_tall() -> float:
		var rows: int = ceili(float(_items.size()) / columns)
		return rows * _row_tall()

	## The cells over the rows in sight, each bound to its part where it
	## stands now; the pictures in sight asked for, nearest the top first.
	func _place_cells() -> void:
		var tall: float = _content_tall()
		var most: float = maxf(tall - size.y, 0.0)
		scroll = clampf(scroll, 0.0, most)
		_bar.max_value = tall
		_bar.page = size.y
		_bar.set_value_no_signal(scroll)
		_bar.visible = tall > size.y + 1.0
		var row_tall: float = _row_tall()
		var first_row: int = floori(scroll / row_tall)
		var rows: int = ceili(size.y / row_tall) + 1
		var wanted: int = rows * columns
		while _pool.size() < wanted:
			var made := Cell.new()
			# Under a finger its "+N" is a fingertip, as every target is
			# (phone_flow: "its +N a fingertip").
			made.finger_badge = dock.by_finger
			made.gui_input.connect(_on_cell_input.bind(made))
			made.badge.gui_input.connect(_on_badge_input.bind(made))
			made.badge.pressed.connect(func() -> void:
				if made.info != null:
					dock.toggle_versions(made.info.id))
			add_child(made)
			move_child(_bar, -1)
			_pool.append(made)
		var colour: int = dock.shown_colour()
		var seen: Array[ThumbTile] = []
		# Cells already bound to a part in sight keep it: a scroll of a row
		# rebinds a row's cells, never the screen's.
		var lo: int = first_row * columns
		var hi: int = mini(lo + wanted, _items.size())
		var bound: Dictionary = {}
		var free: Array[Cell] = []
		for one: Cell in _pool:
			if one.index >= lo and one.index < hi and not bound.has(one.index):
				bound[one.index] = one
			else:
				free.append(one)
		for at: int in range(lo, hi):
			var one: Cell = bound.get(at)
			if one == null:
				one = free.pop_back()
				one.depth = int(_items[at][2])
				one.short_words = dock.short_tiles()
				one.lay(cell, dock.in_rows())
				one.bind(_items[at], at, colour, dock.thumbnails, _star)
				# A set's tile counts what is left; a palette's part in its
				# colour, keyed alike, counts nothing.
				if not one.key.is_empty() and one.kept.is_empty():
					one.show_left(dock.set_left(one.key))
			elif one.size != cell or one.listed != dock.in_rows() or one.short_words != dock.short_tiles():
				one.short_words = dock.short_tiles()
				one.lay(cell, dock.in_rows())
			var column: int = at % columns
			var row: int = at / columns
			one.position = Vector2(column * (cell.x + PartsDock.GAP), row * row_tall - scroll)
			one.visible = true
			one.tile.in_sight = one.position.y + cell.y > 0.0 and one.position.y < size.y
			if one.tile.in_sight:
				seen.append(one.tile)
		for one: Cell in free:
			one.visible = false
			one.index = -1
		_apart()
		light()
		if dock.thumbnails != null and seen != _watched:
			_watched = seen
			dock.thumbnails.watch(self, seen)

	## Two tiles in sight whose names were cut to the same words, the words
	## that tell them apart in the middle that gave way ("Wing 2×4 Left
	## without Chamfer" and "Wing 2×4 Right without Chamfer", both "Wing 2×4
	## … Chamfer"): each keeps the first word it has that the other has not
	## (Cell.fit_apart), the other the one whose name is most like its own:
	## told from the first other alone, the Technic Gear 24 Tooth Clutches
	## each kept the word Clutch beside a gear with 3 Axleholes and stayed alike
	## (trainfix).
	func _apart() -> void:
		var by_text: Dictionary = {}
		# The words in sight, by the name each stands for, so none told apart
		# takes another tile's.
		var taken: Dictionary = {}
		for one: Cell in _pool:
			if one.visible and one.info != null and one.index >= 0:
				var alike: Array = by_text.get_or_add(one.name_label.text, [])
				alike.append(one)
				taken[one.name_label.text] = PartsBin.said_name(one.info)
		for text: String in by_text:
			var alike: Array = by_text[text]
			if alike.size() < 2:
				continue
			for one: Cell in alike:
				var mine: PackedStringArray = PartsBin.said_name(one.info).split(" ", false)
				var nearest: String = ""
				var most: int = -1
				for other: Cell in alike:
					if other == one or other.info.id == one.info.id:
						continue
					var theirs: String = PartsBin.said_name(other.info)
					var words: PackedStringArray = theirs.split(" ", false)
					var shared: int = 0
					while shared < mini(mine.size(), words.size()) and mine[shared] == words[shared]:
						shared += 1
					if shared > most:
						most = shared
						nearest = theirs
				if most >= 0:
					one.fit_apart(nearest, taken)
					taken[one.name_label.text] = PartsBin.said_name(one.info)

	## Every cell in sight drawn in the colour shown now.
	func recolour() -> void:
		var colour: int = dock.shown_colour()
		for one: Cell in _pool:
			if one.visible and one.info != null:
				var fixed: int = one.info.fixed_colour if one.info.fixed_colour >= 0 else (
					Collection.colour_of(one.key) if not one.key.is_empty() else colour)
				one.tile.show_part(one.info.id, fixed, one.info.decor() != 0, true)
				ThumbTile.sketch_for(one.tile, dock.thumbnails)
			elif one.visible and not one.technique.is_empty():
				one.tile.show_part(PartsDock.TECHNIQUE_KEY + str(one.technique["name"]), colour, false, true)
		_watched = []
		_place_cells()

	## The tile of the part in hand lit, and no other; in a palette open, the
	## entry chosen last (what Take out acts on), as one part can be there in
	## several colours.
	func light() -> void:
		var held: String = dock.builder.held_part if dock.builder != null else dock._lit
		var chosen: String = dock.palette_chosen()
		for one: Cell in _pool:
			var lit: bool = one.info != null and one.info.id == held
			if one.kept.has("entry"):
				lit = str(one.kept["entry"]) == chosen
			one.set_pressed_no_signal(one.visible and lit)
			one.badge.set_pressed_no_signal(one.info != null and dock._open.has(one.info.id))

	func mark_favourites() -> void:
		for one: Cell in _pool:
			if one.info != null:
				one.star.texture = _star if PartShelf.is_favourite(one.info.id) else null

	func visible_cells() -> Array[Cell]:
		var out: Array[Cell] = []
		for one: Cell in _pool:
			if one.visible and (one.info != null or not one.technique.is_empty() or not one.kept.is_empty()):
				out.append(one)
		out.sort_custom(func(a: Cell, b: Cell) -> bool: return a.index < b.index)
		return out

	func cell_at(index: int) -> Cell:
		for one: Cell in _pool:
			if one.visible and one.index == index:
				return one
		return null

	## The keys' cursor on [param at], scrolled into sight and focused.
	func focus_cursor(at: int) -> void:
		if _items.is_empty():
			return
		cursor = clampi(at, 0, _items.size() - 1)
		var row_top: float = (cursor / columns) * _row_tall()
		if row_top < scroll:
			scroll = row_top
		elif row_top + cell.y > scroll + size.y:
			scroll = row_top + cell.y - size.y
		_place_cells()
		var one: Cell = cell_at(cursor)
		if one != null:
			one.grab_focus()

	func scroll_by(units: float) -> void:
		scroll += units
		_place_cells()

	## The tile at [param at] scrolled into sight, the keys' cursor and the
	## focus left where they are.
	func reveal(at: int) -> void:
		if _items.is_empty() or columns <= 0:
			return
		var row_top: float = (clampi(at, 0, _items.size() - 1) / columns) * _row_tall()
		if row_top < scroll:
			scroll = row_top
		elif row_top + cell.y > scroll + size.y:
			scroll = row_top + cell.y - size.y
		_place_cells()

	func _on_cell_input(event: InputEvent, one: Cell) -> void:
		var key := event as InputEventKey
		if key != null and key.pressed:
			cursor = one.index
			if dock._grid_key(key):
				one.accept_event()
			return
		var wheel := event as InputEventMouseButton
		if wheel != null and wheel.pressed and wheel.button_index in [MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN]:
			return  # the grid's own (_gui_input), as it passes up
		dock._cell_input(one, event)

	func _gui_input(event: InputEvent) -> void:
		var wheel := event as InputEventMouseButton
		if wheel != null and wheel.pressed:
			var step: float = _row_tall() * maxf(wheel.factor, 1.0) * 0.75
			if wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				scroll_by(step)
				accept_event()
			elif wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
				scroll_by(-step)
				accept_event()
		var pan := event as InputEventPanGesture
		if pan != null:
			scroll_by(pan.delta.y * 20.0)
			accept_event()

	## A finger's drag over the tiles moves them, once it has gone
	## [constant PartsDock.DRAG_START]; let go, they glide on and slow.
	## The finger moves in the window's units; the tiles in the grid's, which
	## a phone's sheet draws larger, by the point (PhoneShell's browser): as
	## told, the tiles ran ahead of the finger by that much.
	func finger_scroll(motion: InputEventMouseMotion, from: Vector2) -> void:
		var drawn: float = maxf(get_global_transform().get_scale().y, 0.01)
		if not scrolled_by_finger:
			if motion.global_position.distance_to(from) < PartsDock.DRAG_START * drawn:
				return
			scrolled_by_finger = true
			_finger_last = motion.global_position
			_fling = 0.0
		var moved: float = (_finger_last.y - motion.global_position.y) / drawn
		_finger_last = motion.global_position
		var now: int = Time.get_ticks_msec()
		var dt: float = maxf(float(now - _finger_at) / 1000.0, 0.008)
		_finger_at = now
		_fling = lerpf(_fling, moved / dt, 0.5)
		scroll_by(moved)

	## A finger's drag begun on a tile's "+N" moves the tiles, as one begun on
	## the tile does, and lets go of the "+N"'s press, so its lift shows no
	## versions. The "+N" is a button of its own over the tile: it took the
	## finger's press, the tile never heard the drag, and the parts stood still
	## under a finger that went 52 points (field_drag at 844 x 390, stickerai;
	## uifix had mended it in the old bin, b5b61a887). Its tap stays its own.
	func _on_badge_input(event: InputEvent, one: Cell) -> void:
		if not dock.by_finger:
			return
		var press := event as InputEventMouseButton
		if press != null and press.button_index == MOUSE_BUTTON_LEFT:
			if press.pressed:
				_badge_from = press.global_position
				scrolled_by_finger = false
			else:
				_badge_from = Vector2.INF
				if scrolled_by_finger:
					scrolled_by_finger = false
					let_go_finger()
			return
		var motion := event as InputEventMouseMotion
		if motion == null or _badge_from == Vector2.INF \
				or (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			return
		var was: bool = scrolled_by_finger
		finger_scroll(motion, _badge_from)
		if scrolled_by_finger and not was:
			one.badge.notification(NOTIFICATION_SCROLL_BEGIN)

	func let_go_finger() -> void:
		_finger_last = Vector2.INF
		if absf(_fling) > 60.0:
			set_process(true)

	func _process(delta: float) -> void:
		if absf(_fling) < 20.0:
			_fling = 0.0
			set_process(false)
			return
		scroll_by(_fling * delta)
		_fling *= pow(0.05, delta)
