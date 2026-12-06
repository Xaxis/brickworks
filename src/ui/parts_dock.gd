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
##
## Styled by its Theme alone, each control by its role (theme_type_variation,
## ParsDockLook); no control overrides a colour, a box or a size of its own.
class_name PartsDock
extends PanelContainer

const Look := preload("res://src/ui/parts_dock_look.gd")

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
## The swatch was pressed: the inspector's full colour grid is wanted.
signal colours_wanted
## A part was taken by the keyboard: the keys are the model's now.
signal chose_by_keyboard
## Techniques, under More, chosen: the worked constructions (Main shows them).
signal techniques_wanted

const ALL := "All"
const RECENT := "Recent"
const FAVOURITES := "Favourites"
const FITS := "Fits"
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
## The places, in this order always.
const PLACES: Array[String] = [ALL, RECENT, FAVOURITES, FITS]
## How each place is said on its chip.
const PLACE_WORDS: Dictionary = {ALL: "All", RECENT: "Recent", FAVOURITES: "Favourites", FITS: "Fits"}
## The kinds of part that lead the strip, when the catalogue has them; the
## rest follow by how many parts each holds. Never reordered by use.
const LEADING: Array[String] = ["Brick", "Plate", "Tile", "Slope", "Technic", "Wedge", "Bracket",
	"Arch", "Hinge", "Panel", "Window", "Door", "Minifig", "Plant", "Animal"]
## How many kinds the strip shows before "More".
const KINDS_SHOWN := 12
## A tile's least width, in units, at a desk and under a finger: three across
## a 320-unit dock.
const TILE_LEAST := 92.0
const TILE_FINGER := 108.0
## Room under a tile's picture for its name (two lines) and number.
const TILE_WORDS := 56.0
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
## The colours offered in the header, LEGO's most used today (LDraw codes):
## the whole grid is the inspector's.
const COMMON_COLOURS: Array[int] = [15, 0, 4, 1, 14, 2, 71, 72, 19, 70, 25, 28, 320, 272, 288, 27,
	322, 191, 26, 5, 73, 378, 47, 36]
## The commands the browser adds to the command registry (cmdregistry), by
## id: [words, key]. run_command(id) runs one. An adapter until the
## registry lands, which reads this table.
const COMMANDS: Dictionary = {
	"search_parts": ["Search parts", "Ctrl+Shift+F"],
	"favourite_part": ["Favourite", "F"],
	"show_variants": ["Show variants", "V"],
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
var _kinds_row: HBoxContainer
var _more_kinds: Button
var _techniques: Button
var _kinds_panel: PanelContainer
var _kinds_flow: HFlowContainer
var _colours_panel: PanelContainer
var _colours_flow: HFlowContainer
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
var _held_colour: int = -1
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


func _ready() -> void:
	name = "PartsDock"
	theme_type_variation = &"Dock"
	add_to_group(BwTheme.FOLLOWS)
	_build()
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
	title.text = tr("Parts")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head_row.add_child(title)
	_swatch = _icon_button("Swatch", "")
	_swatch.theme_type_variation = &"SwatchButton"
	_swatch.pressed.connect(_on_swatch)
	head_row.add_child(_swatch)
	_grid_button = _icon_button("AsTiles", "tiles")
	_grid_button.toggle_mode = true
	_grid_button.tooltip_text = tr("Show the parts as tiles")
	_grid_button.pressed.connect(func() -> void: set_as_list(false))
	head_row.add_child(_grid_button)
	_list_button = _icon_button("AsList", "list")
	_list_button.toggle_mode = true
	_list_button.tooltip_text = tr("Show the parts as a list")
	_list_button.pressed.connect(func() -> void: set_as_list(true))
	head_row.add_child(_list_button)

	var body := MarginContainer.new()
	body.name = "Body"
	body.theme_type_variation = &"DockBody"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var inner := VBoxContainer.new()
	inner.name = "Inner"
	body.add_child(inner)

	# The few colours for new parts, opened by the swatch.
	_colours_panel = PanelContainer.new()
	_colours_panel.name = "Colours"
	_colours_panel.theme_type_variation = &"Popover"
	_colours_panel.visible = false
	inner.add_child(_colours_panel)
	var colours_column := VBoxContainer.new()
	_colours_panel.add_child(colours_column)
	_colours_flow = HFlowContainer.new()
	colours_column.add_child(_colours_flow)
	var all_colours := Button.new()
	all_colours.name = "AllColours"
	all_colours.theme_type_variation = &"Chip"
	all_colours.text = tr("All colours…")
	all_colours.pressed.connect(func() -> void:
		_colours_panel.visible = false
		colours_wanted.emit())
	colours_column.add_child(all_colours)

	# Search first.
	_search = LineEdit.new()
	_search.name = "Search"
	_search.theme_type_variation = &"Field"
	_search.clear_button_enabled = true
	_search.placeholder_text = tr("Search parts: 2x4, slope 45, 3001, red")
	_search.accessibility_name = tr("Search parts")
	_search.text_changed.connect(_on_typed)
	_search.text_submitted.connect(func(_text: String) -> void: take_first())
	_search.gui_input.connect(_search_keys)
	inner.add_child(_search)

	# The places, then the kinds of part.
	var places := HBoxContainer.new()
	places.name = "Places"
	inner.add_child(places)
	for place: String in PLACES:
		var chip := Button.new()
		chip.name = "Place" + place
		chip.theme_type_variation = &"Chip"
		chip.toggle_mode = true
		chip.focus_mode = Control.FOCUS_ACCESSIBILITY
		chip.text = tr(str(PLACE_WORDS[place]))
		chip.tooltip_text = _place_tip(place)
		chip.pressed.connect(show_place.bind(place))
		places.add_child(chip)
		_place_chips[place] = chip
	# The kinds in a strip that moves across, More at its end where it is
	# always seen.
	var kinds_line := HBoxContainer.new()
	kinds_line.name = "KindsLine"
	inner.add_child(kinds_line)
	_kinds_scroll = ScrollContainer.new()
	_kinds_scroll.name = "Kinds"
	_kinds_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kinds_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_kinds_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_kinds_scroll.gui_input.connect(_kinds_wheel)
	kinds_line.add_child(_kinds_scroll)
	_kinds_row = HBoxContainer.new()
	_kinds_scroll.add_child(_kinds_row)
	_more_kinds = Button.new()
	_more_kinds.name = "MoreKinds"
	_more_kinds.theme_type_variation = &"Chip"
	_more_kinds.toggle_mode = true
	_more_kinds.focus_mode = Control.FOCUS_ACCESSIBILITY
	_more_kinds.text = tr("More…")
	_more_kinds.toggled.connect(func(open: bool) -> void: _kinds_panel.visible = open)
	kinds_line.add_child(_more_kinds)
	_kinds_panel = PanelContainer.new()
	_kinds_panel.name = "AllKinds"
	_kinds_panel.theme_type_variation = &"Popover"
	_kinds_panel.visible = false
	inner.add_child(_kinds_panel)
	var more_column := VBoxContainer.new()
	_kinds_panel.add_child(more_column)
	# Techniques, the worked constructions taken whole, first under More as
	# they were a shelf of the old bin's (the lead, 12-06: not reachable from
	# the browser was a fault). They are the bin's: Main shows its column on
	# them in the browser's place.
	_techniques = Button.new()
	_techniques.name = "Techniques"
	_techniques.theme_type_variation = &"Chip"
	_techniques.focus_mode = Control.FOCUS_ACCESSIBILITY
	_techniques.text = tr("Techniques  %d") % PartsBin.TECHNIQUES_COUNT
	_techniques.tooltip_text = tr("Worked constructions — a window in a wall, a hinged door, a round tower — each taken whole")
	_techniques.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_techniques.pressed.connect(func() -> void:
		_kinds_panel.visible = false
		_more_kinds.set_pressed_no_signal(false)
		techniques_wanted.emit())
	more_column.add_child(_techniques)
	var kinds_scroll := ScrollContainer.new()
	kinds_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kinds_scroll.custom_minimum_size.y = 180.0
	more_column.add_child(kinds_scroll)
	_kinds_flow = HFlowContainer.new()
	_kinds_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kinds_scroll.add_child(_kinds_flow)

	_status = Label.new()
	_status.name = "Status"
	_status.theme_type_variation = &"StatusText"
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.accessibility_live = AccessibilityServer.LIVE_POLITE
	inner.add_child(_status)

	_grid = Grid.new()
	_grid.name = "Grid"
	_grid.dock = self
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(_grid)


## Each control's look from the theme of the moment (dark or light), and the
## pictures drawn for it.
func _dress() -> void:
	theme = Look.theme(dark)
	var tall: float = 18.0
	_grid_button.icon = _tool_icon("tiles", tall)
	_list_button.icon = _tool_icon("list", tall)
	_grid_button.set_pressed_no_signal(not as_list)
	_list_button.set_pressed_no_signal(as_list)
	_show_colour(true)
	if _grid != null:
		_grid.dress()


func _icon_button(called: String, _picture: String) -> Button:
	var button := Button.new()
	button.name = called
	button.theme_type_variation = &"IconButton"
	button.focus_mode = Control.FOCUS_ACCESSIBILITY
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(30, 30)
	button.expand_icon = false
	return button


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
	_fill_colours()
	_show_colour(true)
	_light_places()
	_search.placeholder_text = tr("Search %s parts: 2x4, slope 45, 3001, red") \
		% PartsBin._comma(_reachable_count())
	library.prepare_search()
	_relist()


func _reachable_count() -> int:
	var count: int = 0
	for kind: String in _kind_counts:
		count += int(_kind_counts[kind])
	return count


func _count_kinds() -> void:
	_kind_counts.clear()
	for id: String in library.ids():
		var info: PartLibrary.PartInfo = library.parts[id]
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
		child.queue_free()
	for child: Node in _kinds_flow.get_children():
		child.queue_free()
	_kind_chips.clear()
	for n: int in mini(KINDS_SHOWN, _kinds.size()):
		var chip: Button = _kind_chip(_kinds[n], false)
		_kinds_row.add_child(chip)
		_kind_chips[_kinds[n]] = chip
	_more_kinds.tooltip_text = tr("Every kind of part, %d of them") % _kinds.size()
	for kind: String in _kinds:
		_kinds_flow.add_child(_kind_chip(kind, true))
	_fit_touch()


## Under a finger every control is a finger's height (BwTokens.CONTROL_TOUCH):
## the chips, the search, the header's buttons.
func _fit_touch() -> void:
	if not by_finger:
		return
	var touch: float = 44.0
	_search.custom_minimum_size.y = touch
	for button: Button in [_swatch, _grid_button, _list_button]:
		button.custom_minimum_size = Vector2(touch, touch)
	var chips: Array[Node] = []
	chips.append_array(_place_chips.values())
	chips.append_array(_kinds_row.get_children())
	chips.append_array(_kinds_flow.get_children())
	chips.append(_more_kinds)
	for chip: Node in chips:
		(chip as Control).custom_minimum_size.y = touch


func _kind_chip(kind: String, counted: bool) -> Button:
	var chip := Button.new()
	chip.name = "Kind" + kind.replace(" ", "")
	chip.theme_type_variation = &"Chip"
	chip.toggle_mode = true
	chip.focus_mode = Control.FOCUS_ACCESSIBILITY
	var said: String = kind_said(kind)
	chip.text = "%s  %s" % [said, PartsBin._comma(int(_kind_counts.get(kind, 0)))] if counted else said
	chip.tooltip_text = tr("%s: %s parts") % [said, PartsBin._comma(int(_kind_counts.get(kind, 0)))]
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


## A colour's name in the language in use ("Light Bluish Grey").
static func colour_said(colour: PartLibrary.BrickColor) -> String:
	var name: String = colour.name.replace("_", " ")
	var said: String = PartWords.colour(name, Language.current())
	return name if said.is_empty() else said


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


func _fill_colours() -> void:
	for child: Node in _colours_flow.get_children():
		child.queue_free()
	for code: int in COMMON_COLOURS:
		var colour: PartLibrary.BrickColor = library.color(code)
		if colour == null:
			continue
		var button := _icon_button("Colour%d" % code, "")
		button.theme_type_variation = &"SwatchButton"
		button.custom_minimum_size = Vector2(26, 26)
		button.icon = _colour_icon(colour.shown, 16)
		button.tooltip_text = PartsDock.colour_said(colour)
		button.accessibility_name = button.tooltip_text
		button.pressed.connect(func() -> void:
			_colours_panel.visible = false
			choose_colour(code))
		_colours_flow.add_child(button)


## A square of [param shown], [param tall] units, its edge a step darker so a
## white one stands on a white panel.
func _colour_icon(shown: Color, tall: int) -> Texture2D:
	var px: int = maxi(roundi(tall * Icons.density(self)), 8)
	var image := Image.create(px, px, false, Image.FORMAT_RGBA8)
	image.fill(shown.darkened(0.35))
	var edge: int = maxi(roundi(Icons.density(self)), 1)
	image.fill_rect(Rect2i(edge, edge, px - edge * 2, px - edge * 2), shown)
	return ImageTexture.create_from_image(image)


func _on_swatch() -> void:
	# The inspector's full grid where the studio has one; the few here too,
	# so a colour is a press away in the dock alone (the phone's sheet).
	if colours_wanted.get_connections().is_empty():
		_colours_panel.visible = not _colours_panel.visible
	else:
		colours_wanted.emit()


## The colour for new parts: the builder's. Followed every frame it changes,
## from wherever it was changed (the inspector, the eyedropper, a key).
func held_colour() -> int:
	if builder != null:
		return builder.held_color
	return _held_colour if _held_colour >= 0 else 4


## [param code] the colour for new parts, as a press on a colour here.
func choose_colour(code: int) -> void:
	_held_colour = code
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
	_swatch.icon = _colour_icon(colour.shown, 18)
	var said: String = PartsDock.colour_said(colour)
	_swatch.tooltip_text = tr("Colour for new parts: %s") % said
	_swatch.accessibility_name = _swatch.tooltip_text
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
	if _waiting_index and library != null and library.search_ready():
		_waiting_index = false
		_relist()
	# Like this is read a few frames at a time by the bin: listed once it is.
	if _place == LIKE and _items.is_empty() and Engine.get_process_frames() % 10 == 0:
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
	_asked_at = Time.get_ticks_usec()
	_first_due = true
	_relist()


func show_place(place: String) -> void:
	_place = place
	# Replace…'s Like this lists what could stand in the selection's place,
	# not the last words typed: "3666" left from a search listed nothing.
	if place == LIKE and _search != null and not _search.text.is_empty():
		_search.text = ""
		_query = ""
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


func _light_places() -> void:
	for place: String in _place_chips:
		(_place_chips[place] as Button).set_pressed_no_signal(place == _place)
	for kind: String in _kind_chips:
		(_kind_chips[kind] as Button).set_pressed_no_signal(kind == _kind)
	for chip: Node in _kinds_flow.get_children():
		(chip as Button).set_pressed_no_signal(chip.name == "Kind" + _kind.replace(" ", ""))
	if _more_kinds != null:
		_more_kinds.text = tr("More…") if _kind.is_empty() or _kind_chips.has(_kind) \
			else "%s ×" % _kind


## The words asked less a colour named among them, which is kept as the
## colour the tiles are drawn and taken in: "red 2x4" is 2x4 in Red.
func _without_colour(text: String) -> String:
	_named_colour = -1
	_named_colour_words = ""
	var words: PackedStringArray = text.to_lower().replace(",", " ").split(" ", false)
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
	var asked: String = _without_colour(_query)
	var needles: PackedStringArray = PartLibrary.in_ldraw_words(asked).split(" ", false)
	var found: Array[PartLibrary.PartInfo] = []
	match _place:
		RECENT:
			found = _shelf(PartShelf.recent(), needles)
		FAVOURITES:
			found = _shelf(PartShelf.favourites(), needles)
		FITS:
			found = _fitting(needles)
		LIKE:
			if like_parts.is_valid():
				found = _shelf_of(like_parts.call(needles), needles)
		_:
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
	var subject := PackedStringArray()
	if builder != null:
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
	if subject.is_empty():
		return []
	var key: String = ",".join(subject)
	if _fits_cache.is_empty() or str(_fits_cache[0]) != key:
		_fits_cache = [key, PartFits.for_parts(library, subject)]
	return _shelf_of(_fits_cache[1], needles)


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
	if out.is_empty():
		return
	_show(out[0])


## [param found] listed: each part's printed and stickered versions folded
## under it where it is found too, and the grid shown from its top.
func _show(found: Array[PartLibrary.PartInfo]) -> void:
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
	answered_ms = float(Time.get_ticks_usec() - _asked_at) / 1000.0
	if _first_due:
		_first_due = false
		first_ms = answered_ms
	answered_for = _query
	answers.append([_query, answered_ms])
	if answers.size() > 200:
		answers = answers.slice(-100)
	_say_status()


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
	var where: String = ""
	if not _kind.is_empty():
		where = _kind
	var line: String = ""
	match _place:
		RECENT:
			line = tr("Recent: %s parts") % PartsBin._comma(count) if count > 0 \
				else tr("The parts you take are kept here, newest first")
		FAVOURITES:
			line = tr("Favourites: %s parts") % PartsBin._comma(count) if count > 0 \
				else tr("Right-click a part to keep it here")
		FITS:
			line = tr("%s parts fit") % PartsBin._comma(count) if count > 0 \
				else tr("Select a part to see what fits it")
		_:
			if count == 0 and not _query.strip_edges().is_empty():
				line = tr("No part answers \"%s\": try fewer words") % _query.strip_edges()
			else:
				line = tr_n("%s part", "%s parts", count) % PartsBin._comma(count)
	if count > 0 and folded > 0:
		line += " · " + tr("%s variants folded") % PartsBin._comma(folded)
	if not where.is_empty() and count > 0:
		line += " · " + where
	if _named_colour >= 0 and library.color(_named_colour) != null:
		line += " · " + tr("in %s") % PartsDock.colour_said(library.color(_named_colour))
	_say(line)


func _say(line: String) -> void:
	if _status != null:
		_status.text = line


func _place_tip(place: String) -> String:
	match place:
		RECENT:
			return tr("The parts you took last, newest first")
		FAVOURITES:
			return tr("The parts you keep: right-click a part to add it")
		FITS:
			return tr("What fits the selected part, or the part in hand")
	return tr("Every part")


# ---------------------------------------------------------------- taking

## The first part listed taken in hand: Enter in the search.
func take_first() -> void:
	if _items.is_empty():
		return
	_take(_items[0][0], true)


## [param info] taken in hand, as the bin takes a part (PartsBin._on_part):
## its colour first where the search named one, kept as recent, lit, and
## part_chosen, which Main's _on_part_chosen takes.
func _take(info: PartLibrary.PartInfo, by_keyboard: bool = false) -> void:
	if _place == LIKE and like_swap.is_valid():
		like_swap.call(info.id)
		return
	if _named_colour >= 0 and _named_colour != held_colour():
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
		return
	var press := event as InputEventMouseButton
	if press != null:
		if press.button_index == MOUSE_BUTTON_RIGHT and press.pressed:
			toggle_favourite(cell.info.id)
			cell.accept_event()
		elif press.button_index == MOUSE_BUTTON_LEFT and press.pressed:
			_drag_from = press.global_position
			_drag_cell = cell
			_grid.scrolled_by_finger = false
			cell.accept_event()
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
				_take(cell.info)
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
		_take(cell.info)
	part_drag_moved.emit(motion.global_position)


func is_dragging_part() -> bool:
	return not _drag_part.is_empty()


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
				_take(_items[at][0], true)
		KEY_F:
			if at >= 0 and at < _items.size():
				toggle_favourite((_items[at][0] as PartLibrary.PartInfo).id)
		KEY_V:
			if at >= 0 and at < _items.size():
				toggle_versions((_items[at][0] as PartLibrary.PartInfo).id)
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
			var part: String = (_items[at][0] as PartLibrary.PartInfo).id \
				if at >= 0 and at < _items.size() else _lit
			if part.is_empty():
				return false
			toggle_favourite(part)
		"show_variants":
			var at: int = _grid.cursor
			if at < 0 or at >= _items.size():
				return false
			toggle_versions((_items[at][0] as PartLibrary.PartInfo).id)
		_:
			return false
	return true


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
		out.append((_items[n][0] as PartLibrary.PartInfo).id)
	return out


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
		"parts_as_tiles": _grid_button, "parts_as_list": _list_button, "parts_more_kinds": _more_kinds}
	for place: String in _place_chips:
		out["parts_place_" + place.to_lower()] = _place_chips[place]
	for kind: String in _kind_chips:
		out["parts_kind_" + kind.to_lower().replace(" ", "_")] = _kind_chips[kind]
	# The tiles wholly in sight: the pool keeps a row past the grid's foot,
	# bound and shown but cut off, which the page was told as off the window
	# (app_a11y, once these reached it; at 85% a tile half under the foot too).
	var seen: Rect2 = _grid.get_global_rect().grow(2.0)
	for cell: Cell in _grid.visible_cells():
		if seen.encloses(cell.get_global_rect()):
			out["parts_tile_" + cell.info.id] = cell
	# And by the names the parts bin had for the same controls, which 21 browser
	# checks take a part by (tools/web/placing_flow.mjs, assembly_flow.mjs): under
	# the studio's frame this is the parts' search a person sees, the bin's
	# out of sight, and placing never found its "part search" (rel-m385).
	out["part search"] = _search
	# Techniques under More, by the bin's name for its shelf (bin_flow).
	out["techniques"] = _techniques
	if _place_chips.has(ALL):
		out["all parts"] = _place_chips[ALL]
	var first: Cell = _grid.cell_at(0)
	if first != null:
		out["first part"] = first
		if first.badge.visible:
			out["first fold"] = first.badge
	return out


func grid() -> Grid:
	return _grid


# ================================================================ the grid

## A part's tile: its picture, name and number, the count of its versions
## at its corner, a star when it is a favourite. Pooled by the grid and
## bound to whichever part is listed where it stands.
class Cell extends Button:
	var tile: ThumbTile
	var name_label: Label
	var number_label: Label
	var badge: Button
	var star: TextureRect
	var info: PartLibrary.PartInfo = null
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
		add_child(name_label)
		number_label = Label.new()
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
		star = TextureRect.new()
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		add_child(star)

	## Its children laid in [param cell] at its size, a tile or a row.
	func lay(cell: Vector2, as_row: bool) -> void:
		listed = as_row
		theme_type_variation = &"ListRow" if as_row else (&"VariantCard" if depth > 0 else &"CardButton")
		size = cell
		var badge_size: Vector2 = badge.get_combined_minimum_size()
		if not as_row:
			var pad: float = 5.0
			var square: float = maxf(cell.x - pad * 2.0, 8.0)
			tile.position = Vector2(pad, pad)
			tile.size = Vector2(square, square)
			# Two lines of the name, then the number under them, each its
			# font's own height: a name that wrapped ran over the number.
			var line: float = _line_tall(name_label)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.position = Vector2(pad, pad + square + 1.0)
			name_label.size = Vector2(square, line * 2.0)
			number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			number_label.position = Vector2(pad, pad + square + 1.0 + line * 2.0)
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
		_place_badge()

	## A line of [param label]'s words, tall, in its theme's font and size.
	static func _line_tall(label: Label) -> float:
		var font: Font = label.get_theme_font("font")
		var size_now: int = label.get_theme_font_size("font_size")
		return font.get_height(size_now) + label.get_theme_constant("line_spacing") if font != null else 16.0

	## The count at the tile's top right corner, or at a row's end.
	func _place_badge() -> void:
		var badge_size: Vector2 = badge.get_combined_minimum_size()
		badge.size = badge_size
		if listed:
			badge.position = Vector2(size.x - badge_size.x - 6.0, (size.y - badge_size.y) * 0.5)
		else:
			badge.position = Vector2(size.x - badge_size.x - 4.0, 4.0)

	## The part at [param at] of the list, drawn in [param colour].
	func bind(item: Array, at: int, colour: int, thumbs: PartThumbnails, star_icon: Texture2D) -> void:
		index = at
		info = item[0]
		versions = int(item[1])
		depth = int(item[2])
		var said: String = PartsBin.said_name(info)
		name_label.text = said
		number_label.text = "%s · %s" % [info.id, PartsDock.kind_said(info.category)] \
			if listed and not info.category.is_empty() else info.id
		badge.visible = versions > 0
		badge.text = "+%d" % versions
		badge.reset_size()
		_place_badge()
		badge.tooltip_text = tr("%d printed and stickered variants: press to show them") % versions
		var fixed: int = info.fixed_colour if info.fixed_colour >= 0 else colour
		# A printed or stickered part is drawn with its print: without it every
		# variant of 3001 is the same brick (PartThumbnails.request).
		var printed: bool = info.decor() != 0
		tile.show_part(info.id, fixed, printed, true)
		if thumbs != null:
			var ready: ImageTexture = thumbs.peek(info.id, fixed, printed)
			if ready != null:
				tile.show_picture(ready, false)
		star.texture = star_icon if PartShelf.is_favourite(info.id) else null
		tooltip_text = "%s · %s\n%s" % [said, info.id, tr("Drag it into the model, or click to take it")]
		accessibility_name = "%s %s" % [said, info.id]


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
		var bar_w: float = _bar.get_combined_minimum_size().x
		var room: float = maxf(size.x - bar_w - 2.0, 40.0)
		if dock.as_list:
			columns = 1
			cell = Vector2(room, PartsDock.ROW_FINGER if dock.by_finger else PartsDock.ROW_TALL)
		else:
			var least: float = PartsDock.TILE_FINGER if dock.by_finger else PartsDock.TILE_LEAST
			columns = maxi(1, floori((room + PartsDock.GAP) / (least + PartsDock.GAP)))
			var wide: float = floorf((room - PartsDock.GAP * (columns - 1)) / columns)
			cell = Vector2(wide, wide - 10.0 + PartsDock.TILE_WORDS)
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
			made.gui_input.connect(_on_cell_input.bind(made))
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
				one.lay(cell, dock.as_list)
				one.bind(_items[at], at, colour, dock.thumbnails, _star)
			elif one.size != cell or one.listed != dock.as_list:
				one.lay(cell, dock.as_list)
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
		light()
		if dock.thumbnails != null and seen != _watched:
			_watched = seen
			dock.thumbnails.watch(self, seen)

	## Every cell in sight drawn in the colour shown now.
	func recolour() -> void:
		var colour: int = dock.shown_colour()
		for one: Cell in _pool:
			if one.visible and one.info != null:
				var fixed: int = one.info.fixed_colour if one.info.fixed_colour >= 0 else colour
				one.tile.show_part(one.info.id, fixed, one.info.decor() != 0, true)
		_watched = []
		_place_cells()

	## The tile of the part in hand lit, and no other.
	func light() -> void:
		var held: String = dock.builder.held_part if dock.builder != null else dock._lit
		for one: Cell in _pool:
			one.set_pressed_no_signal(one.visible and one.info != null and one.info.id == held)
			one.badge.set_pressed_no_signal(one.info != null and dock._open.has(one.info.id))

	func mark_favourites() -> void:
		for one: Cell in _pool:
			if one.info != null:
				one.star.texture = _star if PartShelf.is_favourite(one.info.id) else null

	func visible_cells() -> Array[Cell]:
		var out: Array[Cell] = []
		for one: Cell in _pool:
			if one.visible and one.info != null:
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
	func finger_scroll(motion: InputEventMouseMotion, from: Vector2) -> void:
		if not scrolled_by_finger:
			if motion.global_position.distance_to(from) < PartsDock.DRAG_START:
				return
			scrolled_by_finger = true
			_finger_last = motion.global_position
			_fling = 0.0
		var moved: float = _finger_last.y - motion.global_position.y
		_finger_last = motion.global_position
		var now: int = Time.get_ticks_msec()
		var dt: float = maxf(float(now - _finger_at) / 1000.0, 0.008)
		_finger_at = now
		_fling = lerpf(_fling, moved / dt, 0.5)
		scroll_by(moved)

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
