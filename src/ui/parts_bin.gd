## The parts bin: find a part among 24,731 and pick it up.
##
## The catalogue has always been searchable; until now nothing in the app
## could reach it, and building meant cycling a hard-coded list with the
## bracket keys. This is the panel that makes the library usable.
##
## Three things it has to get right:
##
## Search that answers as you type. 24,731 short strings is small enough
## to scan outright — no index, no fuzzy matching to be surprised by —
## but only if the scan is debounced and capped, so a held-down key does
## not run it once per character over the whole library.
##
## Previews that do not stall the frame. Rendered live by
## [PartThumbnails], a couple per frame, and only for the rows actually
## on screen; each cell is a [ThumbTile], which stands in for its picture
## until it comes.
##
## Ordering that puts the likely part first. Someone searching "brick
## 2 x 4" wants 3001, not the four hundred printed variants of it.
class_name PartsBin
extends PanelContainer

const COLUMNS := 4
## How many cells are added at a time. The grid grows as it is scrolled
## rather than stopping at a cap: a fixed limit meant that of 28,319
## parts you could only ever see the first 240, with nothing to say the
## rest existed.
const PAGE := 120
## Milliseconds of quiet before a search runs. Long enough that typing a
## word is one search, short enough to feel immediate.
const SEARCH_DEBOUNCE := 160

## Categories that lead, when the catalogue has them. Everything else is
## added after these, ordered by how many parts it holds.
##
## A hand-written list was the bug: thirteen names covered 12,438 of
## 28,319 parts and the other 15,881 were unreachable by any button,
## because LDraw has 94 categories and most of them are not things you
## would think to type.
const LEADING: Array[String] = [
	"My prints", "My stickers", "Custom", "Brick", "Plate", "Tile", "Slope", "Technic", "Wedge", "Panel",
	"Bracket", "Arch", "Hinge", "Plant", "Animal", "Minifig",
]

## Categories kept out of the default view. They are still searchable and
## still have their own button; they are simply not what anyone means by
## "show me the parts".
const BURIED: Array[String] = ["Sticker", "Obsolete", "Moved"]

## The palette: every colour, grouped by what kind of plastic it is.
##
## It was a fixed row of 44, chosen once, which held five colours LEGO
## stopped making (Light Grey, Brown, Purple...) and left out Medium
## Azure, Dark Orange, Coral and the rest of what sets are built in
## today — 278 colours could only be had through a model that already
## used them. Now every one is here. What a set is built in now comes
## first; the rest are a press away, not gone.
##
## Each group is [title, the finishes in it, transparent or not or
## either (null)].
const GROUPS: Array = [
	["Solid", [PartLibrary.BrickColor.Finish.PLASTIC,
		PartLibrary.BrickColor.Finish.FLUORESCENT], false],
	["Transparent", [PartLibrary.BrickColor.Finish.PLASTIC,
		PartLibrary.BrickColor.Finish.FLUORESCENT,
		PartLibrary.BrickColor.Finish.MILKY], true],
	["Chrome, metallic, pearl", [PartLibrary.BrickColor.Finish.CHROME,
		PartLibrary.BrickColor.Finish.METAL,
		PartLibrary.BrickColor.Finish.PEARL], null],
	["Glitter, opal, speckle, glow, rubber, fabric", [
		PartLibrary.BrickColor.Finish.GLITTER, PartLibrary.BrickColor.Finish.OPAL,
		PartLibrary.BrickColor.Finish.SPECKLE, PartLibrary.BrickColor.Finish.GLOW,
		PartLibrary.BrickColor.Finish.RUBBER, PartLibrary.BrickColor.Finish.FABRIC], null],
]
## LDraw's two meta-colours, "the colour of whatever contains me" and
## "the edge colour". Not plastic; choosing one would be a bug.
const NOT_A_COLOUR: Array[int] = [16, 24]
## The app's Common 20: the colours most built with, in LDraw's codes, in the
## one order every row of colours shows them (desk.png's palette).
const COMMON: Array[int] = [0, 15, 4, 14, 1, 2, 71, 72, 70, 19,
	25, 10, 73, 484, 28, 27, 29, 322, 320, 7]


## The app's one row of colours, [param room] of them (uxaudit6 item 8): the
## Common 20 in their order, and [param lead] (the colour in use, the
## selection's; -1 for none) first where it is not among those shown, so it is
## in sight. The Parts panel's colours, the inspector's Colour row, a tablet's
## and Simple's rows are all this, and the picker lists the Common first: the
## panel's twenty (black, white, red…) and the inspector's ten (red, black,
## blue, pink…) were up together in two sets and two orders, Simple's a third.
static func common_row(lead: int, room: int) -> Array:
	var common: Array = COMMON.slice(0, maxi(room, 0))
	if lead < 0 or common.has(lead) or room <= 0:
		return common
	return [lead] + COMMON.slice(0, room - 1)

var library: PartLibrary
var thumbnails: PartThumbnails
## Asked how a part's cells lie, to read a worked construction (_reader).
var builder: Builder
## How much bigger than on a desktop the bin is drawn, set before it is
## shown: a phone's parts sheet (PhoneShell) draws it in points.
var zoom: float = 1.0
## The least a button in it is tall, in the window's units: a fingertip,
## on a phone. Nothing on a desktop.
var least: float = 0.0
## On a phone: a finger dragged on the grid scrolls it, as everything on
## a phone scrolls, rather than carrying the part out onto the model.
var by_finger: bool = false

## How many parts can be placed at all, and how many of those the default
## view sets aside. Both are shown, because a bin that says "20,581" to
## someone who was told there are 29,479 parts looks broken.
var _offerable: int = 0
var _set_aside: int = 0

var _search: LineEdit
var _grid: GridContainer
var _scroll: ScrollContainer
var _status: Label
var _palette: VBoxContainer
var _palette_scroll: ScrollContainer
var _all_colours: Button
## A colour by its name or number: the palette shows what matches.
var _colour_find: LineEdit
## The colour Enter would take there, or -1 (brickworksState.colour_first).
var _found_first: int = -1
var _colour_note: Label
## Whether the palette's dots, tooltips and note are owed a marking, asked
## for while it was out of sight ([method _mark_swatches]).
var _marks_owed: bool = false
## No note under the palette (the studio's frame, 12-06: no prose in the
## column; its tooltip still says it).
var wordless: bool = false:
	set(value):
		wordless = value
		if _colour_note != null:
			_colour_note.visible = not value
## How many colours the palette has in all ("All 320"), once it is drawn.
var colour_total: int = 0
## Only the parts made in the colour in hand, on the colour panel.
var _only_made: CheckBox
## Printed and stickered parts shown (on), or plain parts only.
var _prints: CheckBox
## The parts as rows rather than tiles (_make_row).
var _list: Button
## What a double-click on a tile acts on, as it was at its first press:
## the selection, while it is what a click acts on (_chosen_parts), and the
## tool. The first click takes the part in hand, which leaves the selection
## out of the bin's sight.
var _pressed_on := PackedInt64Array()
var _pressed_mode: String = ""
## The model's verbs: a double-click replaces the selection as Replace does,
## and puts a part from Fits on it, each said and edited as the verbs say.
var verbs: EditVerbs
var _swatches: Dictionary = {}         ## int code -> Swatch
var _category_row: FlowContainer
var _category_scroll: ScrollContainer
## A finger's bin on a screen under SHORT_SCREEN points tall (a phone on its
## side) or given under SHORT_ROOM (a half sheet). Prints and List stand at
## the top of its list, over the parts, a drag down from where a new list is
## held (_place_foot_buttons), the status line is said only where no part is
## listed (_fit_foot_line), and the chips' window is as tall as the
## shelves' rows, no taller. At 844 x 390 the chips took three rows and the
## status four lines, and the parts were a sliver under them (phonesizes,
## the lead's look).
##
## The shelves stay in sight here as everywhere (_fit_shelves). Short, the
## chips once shared the search's row as one line a finger slid sideways:
## beside the search a 390 phone had room for All, Recent and half of
## Favourites, and Techniques, Fits and Like this lay past the screen's
## edge, with nothing to say they were there and no wheel that turned them
## into sight (bin_flow, rel-m374).
var short: bool = false
var _short_due: bool = false
## The status line, then Prints and List, under the parts.
var _foot: HFlowContainer
## The head of the sheet a finger's bin is in, and its Done (set_head): the
## search stands there, before Done, kept in place as the list scrolls.
var _head_row: Control
var _head_done: Control
## A finger's bin's own head, "Parts" and Make a part, Print and Stickers:
## the top of its list, a drag down from where a new list is held. Prints
## and List stand there while short.
var _bin_head: Control
## Points tall under which a finger's bin is short.
const SHORT_SCREEN := 500.0
## Points of its own height under which a finger's bin is short, whatever
## the screen: the search, two rows of chips and a foot of three lines
## take about 290 points, and under 400 they left no whole row of parts.
## The Parts sheet opened half a 667-point phone gave the bin 277 points:
## its first row of parts sat cut under the foot, and the part a search
## found first could not be tapped (devicewalk2, 2026-12-03).
const SHORT_ROOM := 400.0

var _category: String = "All"
var _make_button: Button
var _print_button: Button
var _stickers_button: Button
var _results: Array[PartLibrary.PartInfo] = []
## The tiles, in order: the results with each print, sticker and assembly of
## a part that is among them folded under it (_fold), and those of the parts
## opened (_open) after it.
var _display: Array[PartLibrary.PartInfo] = []
## Part id -> the prints, stickers and assemblies of it folded under its tile.
var _folds: Dictionary = {}
## Part id -> true, for each part whose folded tiles are shown.
var _open: Dictionary = {}
var _folded: int = 0
var _listing: int = 0
## The last results _find marked as listed, and under which listing.
var _listed: Array[PartLibrary.PartInfo] = []
var _listed_as: int = 0
var _shown: int = 0
var _categories: Array[String] = []
var _cells: Dictionary = {}            ## part id -> ThumbTile
var _sight: ThumbTile.Sight
var _selected_part: String = ""
var _selected_color: int = 4
var _search_at: int = 0
var _pending: bool = false

signal part_chosen(part_id: String)
## A part was kept in Favourites, or taken out.
signal part_favourited(part_id: String, kept: bool)
signal color_chosen(color_code: int)
## A swatch clicked by hand, once the colour in hand is that colour: what
## is selected takes it too (Main._on_swatch_pressed). The eyedropper and
## the bracket keys choose a colour without one.
signal swatch_pressed(color_code: int)
## "Make a part" was pressed: the element maker, for a part that is not
## in the library yet.
signal make_wanted
## "Print…" was pressed: the print designer, for the part in hand; and
## "Stickers…": the model's sticker sheet (PrintStudio).
signal print_wanted
signal stickers_wanted
## A worked construction chosen under Techniques, to hold whole: its parts
## as Carry holds them, and its name.
signal construction_chosen(parts: Array, name: String)
## The model's own sub-assembly, named in the search, chosen to put
## another of down (Main: a copy of it in hand, ux14).
signal own_assembly_chosen(name: String)
## A part or a construction chosen from the keyboard (Tab to its tile, then
## Return): the keys go to the model, to aim it and put it down.
signal chose_by_keyboard


## [param units] of the desktop's bin, drawn at its zoom.
func _z(units: float) -> float:
	return units * zoom


## A colour chosen as a swatch of the palette is pressed: the phone's own
## swatches (PhoneShell) take it through here, so it does what a press does.
func choose_colour(code: int) -> void:
	_on_colour(code)
	swatch_pressed.emit(code)


func _ready() -> void:
	# No least of its own: as wide as its column, drawer or sheet makes it,
	# its rows wrapping and its tiles across what that holds. Held 336 units
	# (403 on a phone at 150%), it was cut off down its right edge in a
	# drawer of 232 and wider than a phone's sheet (wide150b).
	if by_finger:
		get_tree().node_added.connect(_hands_drags)
	_build()
	set_process(true)
	# Only a phone's list is held at its search (_input).
	set_process_input(by_finger)


func _build() -> void:
	# An opaque backing, or the model shows through the text. Slightly
	# translucent so the viewport still reads as continuous behind it.
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.11, 0.12, 0.14, 0.94)
	backing.content_margin_left = _z(10)
	backing.content_margin_right = _z(10)
	# A phone's sheet has its own margins and height to spare for none. The
	# desktop's rows sit DESK_GAP apart, as the tiles and chips do: at 10
	# and 8 the margins and gaps above and below the grid took the room of
	# a row of parts once the header was the site's 60 points (rel-m324),
	# 1400 x 900 showing 35 parts where it had 42, 1280 x 720 18 of 24
	# (binrow, A10; m338reds).
	backing.content_margin_top = _z(4 if by_finger else DESK_GAP)
	backing.content_margin_bottom = _z(4 if by_finger else DESK_GAP)
	add_theme_stylebox_override("panel", backing)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", int(_z(4 if by_finger else DESK_GAP)))
	# Its title, then Make a part, Print and Stickers: those the column has
	# no room for beside the title go under it, whole.
	var head := HFlowContainer.new()
	head.add_theme_constant_override("h_separation", 4)
	head.add_theme_constant_override("v_separation", 4)
	# On the desktop a section of its column (PanelStack): its header, the
	# chevron and "Parts", folds the rest away, the colours under it taking
	# the column. A phone's parts are a sheet of their own, which folds
	# nothing.
	if by_finger:
		add_child(root)
		root.add_child(head)
		var title := Label.new()
		title.text = "Parts"
		title.add_theme_font_size_override("font_size", ceili(_z(16)))
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
	else:
		var frame := VBoxContainer.new()
		frame.add_theme_constant_override("separation", int(_z(DESK_GAP)))
		add_child(frame)
		frame.add_child(head)
		root.size_flags_vertical = Control.SIZE_EXPAND_FILL
		frame.add_child(root)
		_folded_away = root
		section_head = PanelStack.Head.new("Parts", "Every part there is, by shelf and "
			+ "category, to search, take in hand or drag into the model", ceili(_z(16)))
		section_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		section_head.pressed.connect(func() -> void: set_open(not is_open()))
		head.add_child(section_head)
		_unfolded = bool(ShellPrefs.value("bin_open"))
		root.visible = _unfolded
		section_head.show_open(_unfolded)
	var make := Button.new()
	_make_button = make
	make.text = "Make a part…"
	make.tooltip_text = ("A brick, plate, tile, slope or round part of any "
		+ "size, or a part here resized — it joins the bin under Custom")
	FocusGuard.by_keyboard(make)
	make.add_theme_font_size_override("font_size", ceili(_z(12)))
	make.custom_minimum_size = Vector2(least, least)
	make.pressed.connect(func() -> void: make_wanted.emit())
	head.add_child(make)
	_print_button = Button.new()
	_print_button.text = "Print…"
	_print_button.tooltip_text = ("Print a picture or a drawing on the part in hand — a tile, a "
		+ "slope, any face — as a part of its own, under My prints; with one part picked out in "
		+ "the model (Shift-click), on that part, where it stands")
	FocusGuard.by_keyboard(_print_button)
	_print_button.add_theme_font_size_override("font_size", ceili(_z(12)))
	_print_button.custom_minimum_size = Vector2(least, least)
	_print_button.pressed.connect(func() -> void: print_wanted.emit())
	head.add_child(_print_button)
	_stickers_button = Button.new()
	_stickers_button.text = "Stickers…"
	_stickers_button.tooltip_text = ("The model's stickers: a new one for any face, the sheet "
		+ "to print at true size")
	FocusGuard.by_keyboard(_stickers_button)
	_stickers_button.add_theme_font_size_override("font_size", ceili(_z(12)))
	_stickers_button.custom_minimum_size = Vector2(least, least)
	_stickers_button.pressed.connect(func() -> void: stickers_wanted.emit())
	head.add_child(_stickers_button)

	# Building from a set: one line naming it and what is left of it, with
	# the way back to every part; and a set typed into the search, offered.
	_set_line = HBoxContainer.new()
	_set_line.visible = false
	_set_line.add_theme_constant_override("separation", int(_z(6)))
	root.add_child(_set_line)
	_set_words = Label.new()
	_set_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_set_words.clip_text = true
	_set_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_set_words.mouse_filter = Control.MOUSE_FILTER_PASS
	_set_words.add_theme_font_size_override("font_size", ceili(_z(12)))
	_set_line.add_child(_set_words)
	# What is left, at the line's end by All parts, never cut short by the
	# name: two sets' names fill a narrow bin.
	_set_count = Label.new()
	_set_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_set_count.mouse_filter = Control.MOUSE_FILTER_PASS
	_set_count.add_theme_font_size_override("font_size", ceili(_z(12)))
	_set_line.add_child(_set_count)
	_set_go = Button.new()
	_set_go.pressed.connect(_take_offer)
	_set_back = Button.new()
	_set_back.text = "All parts"
	_set_back.tooltip_text = "Every part in the library again, the set's counts put away"
	_set_back.pressed.connect(leave_set)
	for button: Button in [_set_go, _set_back]:
		FocusGuard.by_keyboard(button)
		button.add_theme_font_size_override("font_size", ceili(_z(12)))
		button.custom_minimum_size = Vector2(least, least)
		_set_line.add_child(button)
	# A set with several models in LDraw's repository (8841-1's Desert Racer
	# and its five alternates): which one's booklet to follow, offered with
	# the set. Each builds from the set's parts as Build from it does.
	_set_models = HFlowContainer.new()
	_set_models.visible = false
	_set_models.add_theme_constant_override("h_separation", int(_z(4)))
	_set_models.add_theme_constant_override("v_separation", int(_z(4)))
	root.add_child(_set_models)
	# Following a booklet: its step, turned by hand or by itself as the
	# step's parts go in, and the way to stop following it.
	_step_line = HBoxContainer.new()
	_step_line.visible = false
	_step_line.add_theme_constant_override("separation", int(_z(4)))
	root.add_child(_step_line)
	_step_back = Button.new()
	_step_back.text = "‹"
	_step_back.tooltip_text = "The step before"
	_step_back.pressed.connect(func() -> void: turn_step(-1))
	_step_words = Label.new()
	_step_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_step_words.clip_text = true
	_step_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_step_words.mouse_filter = Control.MOUSE_FILTER_PASS
	_step_words.add_theme_font_size_override("font_size", ceili(_z(12)))
	_step_on = Button.new()
	_step_on.text = "›"
	_step_on.tooltip_text = "The step after"
	_step_on.pressed.connect(func() -> void: turn_step(1))
	_step_stop = Button.new()
	_step_stop.text = "Stop"
	_step_stop.tooltip_text = "Stop following the booklet: the set's parts, most held first"
	_step_stop.pressed.connect(stop_booklet)
	_step_line.add_child(_step_back)
	_step_line.add_child(_step_words)
	for button: Button in [_step_on, _step_stop]:
		_step_line.add_child(button)
	for button: Button in [_step_back, _step_on, _step_stop]:
		FocusGuard.by_keyboard(button)
		button.add_theme_font_size_override("font_size", ceili(_z(12)))
		button.custom_minimum_size = Vector2(maxf(least, _z(24)), least)

	_search = LineEdit.new()
	# Filled in once the catalogue is loaded; the count differs between
	# the desktop build and the web pack.
	_search.placeholder_text = "Search parts…"
	_search.accessibility_name = "Search parts"
	_search.tooltip_text = "A part by its name or number; a set's number, 10497-1, to build from its parts"
	_search.clear_button_enabled = true
	_search.text_changed.connect(_on_search_typed)
	# Its hint said whole in whatever width it is given (_show_search_hint).
	_search.resized.connect(func() -> void: _show_search_hint())
	if zoom != 1.0:
		_search.add_theme_font_size_override("font_size", ceili(_z(14)))
	_search.custom_minimum_size.y = least
	root.add_child(_search)
	_add_photo_button()

	# Built from the catalogue once it is loaded, not from a fixed list: the
	# shelves first, every one in sight, then the categories, which scroll
	# (_fit_shelves). Its width decides how many rows the shelves take.
	var category_scroll := ScrollContainer.new()
	category_scroll.custom_minimum_size = Vector2(0, _z(58))
	category_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# A finger's chips scroll with its list, never in a window of their own:
	# as tall as the chips it shows (_fold_chips). A window of its own in the
	# list was a second scroller under the finger, which took the list's
	# drags and wheel for its own rows, and its bar beside the list's
	# (binsearch151, the lead's look at 150%).
	if by_finger:
		category_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		category_scroll.custom_minimum_size.y = 0.0
	root.add_child(category_scroll)
	_category_scroll = category_scroll
	category_scroll.resized.connect(_fit_palette)
	# Folded or put away, its width is not laid out; fitted again as it shows.
	category_scroll.visibility_changed.connect(func() -> void: _fit_palette.call_deferred())

	_category_row = FlowContainer.new()
	_category_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_category_row.add_theme_constant_override("h_separation", int(_z(4)))
	_category_row.add_theme_constant_override("v_separation", int(_z(4)))
	category_scroll.add_child(_category_row)
	# The shelves' rows are counted as the row lays them out (_fit_shelves):
	# fitted again each time it has.
	_category_row.sort_children.connect(_fit_palette)
	if by_finger:
		_category_row.sort_children.connect(_fit_chip_window)
	# An open palette's line: its name, Add and the rest (palettes).
	_build_shelf_line(root)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Never a bar across, and on the desktop the grid's width not the
	# scroller's least: disabled, a grid seven across held the bin 570 wide
	# in a column made 498 or 342, its last tiles cut off at the column's
	# edge, and the tiles across were counted from that width, so they never
	# came down (_tiles_across; roomfit, 2026-11-05). A phone's sheet keeps
	# its four across.
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if by_finger \
		else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	# A row of parts at the least, whatever else the column holds: the
	# model tree and the properties open give back their room before the
	# parts do (PanelStack.heights).
	_scroll.custom_minimum_size.y = _z(PARTS_LEAST)
	# The model's own sub-assembly the search names, first, to put another
	# down: the bin said "Bumper" was the model's and where another came
	# from, where Studio's and LDCad's palettes list a model's own sub-models
	# to place (ux13's walk, p7, left 1).
	_own_row = Button.new()
	_own_row.name = "bin_own_assembly"
	_own_row.visible = false
	_own_row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_own_row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_own_row.add_theme_font_size_override("font_size", ceili(_z(12)))
	_own_row.custom_minimum_size = Vector2(0, _z(Phone.TARGET if by_finger else 34.0))
	FocusGuard.by_keyboard(_own_row)
	_own_row.pressed.connect(func() -> void:
		if not _own_named.is_empty():
			own_assembly_chosen.emit(_own_named))
	root.add_child(_own_row)
	root.add_child(_scroll)

	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", int(_z(4)))
	_grid.add_theme_constant_override("v_separation", int(_z(4)))
	_scroll.add_child(_grid)
	_sight = ThumbTile.Sight.new(_scroll, _grid)
	_scroll.resized.connect(func() -> void:
		# Not the techniques or a list, one across (_set_columns). Tiles one
		# across too, in a drawer narrower than two: the bin has no least of
		# its own, and a grid laid out before the column had its width stayed
		# one across in a whole column (roomfit, wide150b).
		if _as_tiles:
			_grid.columns = _tiles_across())
	# On a phone the rows above the parts scroll away with them, as a
	# phone's lists do, and the foot stays. Stacked, they asked more than a
	# sheet half a phone high or a phone on its side has: the sheet was
	# laid taller than its room and its foot went past the screen's bottom
	# (rel-m226: Prints and List at 801 of 844; on its side the whole foot
	# under the screen). The search is not one of them: it stands in the
	# sheet's head (set_head). The chips scroll with the parts too, folded to
	# what leaves a whole row of parts in sight (_fold_chips).
	if by_finger:
		_bin_head = head
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", int(_z(4)))
		_scroll.remove_child(_grid)
		_scroll.add_child(page)
		for row: Control in [head, _set_line, _set_models, _step_line, _search, category_scroll,
				_shelf_line]:
			root.remove_child(row)
			page.add_child(row)
		page.add_child(_grid)
		# Room under the parts to put the search at the top however few are
		# listed (_to_list_top), made in the layout of the page and the list.
		_page_foot = Control.new()
		_page_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(_page_foot)
		page.sort_children.connect(_fit_foot)
		_scroll.resized.connect(_fit_foot)
		# A new list held at its search whenever its layout changes how far
		# it scrolls (_hold_at_search), and whenever the page lays its rows
		# out again: the search moves down the page with no change to how far
		# the list scrolls when a row over it takes its height after the
		# scroll bar was told (the head, a flow, has no height until it is
		# first laid out). Held only as the bar changed, a phone on its side
		# opened its first Parts held at the search's place before the head
		# had its 47 units: scrolled 4, the search at 51 (bin_list_top).
		_scroll.get_v_scroll_bar().changed.connect(_hold_at_search)
		page.sort_children.connect(_hold_at_search)
		# And once the list's view is laid out at a new height, or the grid
		# its rows: where the hold shows the first row whole under the
		# chips (_search_top), it reads the view's height and the row's
		# place. Heard on the page and the bar alone, a phone on its side at
		# 130% was held at its chips as the sheet came down to its height,
		# its first row under the list's foot (binsearch150).
		_scroll.resized.connect(_hold_soon)
		_grid.sort_children.connect(_hold_soon)
		# The chips folded to what the list's new height leaves room for.
		_scroll.resized.connect(_fold_soon)
		category_scroll.resized.connect(_fold_soon)
		# Every shelf and category a tap away where they are folded: the
		# last chip, or in the sheet's head where no row of chips fits
		# over a row of parts (_fold_chips).
		_more_chip = Button.new()
		_more_chip.name = "bin_more_shelves"
		_more_chip.set_meta("more", true)
		_more_chip.text = "More"
		_more_chip.tooltip_text = "Every shelf and category"
		_more_chip.accessibility_name = "Every shelf and category"
		FocusGuard.by_keyboard(_more_chip)
		_more_chip.add_theme_font_size_override("font_size", ceili(_z(12)))
		_more_chip.custom_minimum_size = Vector2(least, least)
		_more_chip.pressed.connect(_end_typing)
		_more_chip.pressed.connect(_toggle_more)
		_category_row.add_child(_more_chip)

	# The status line, and at its end how the parts are shown, as a file
	# window keeps its views at its foot: with their prints or without, as
	# tiles or as rows. In a row of their own they would take a row of tiles.
	# A flow: where the line's longest word and the two do not fit side by
	# side, List and then Prints go onto a line under it. A row gave the
	# line less than a word on a 320 phone at 150%, "hergestellte" cut.
	var foot := HFlowContainer.new()
	foot.add_theme_constant_override("h_separation", int(_z(6)))
	foot.add_theme_constant_override("v_separation", int(_z(4)))
	root.add_child(foot)
	_foot = foot
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", ceili(_z(12)))
	_status.modulate = Color(1, 1, 1, 0.72)
	# Two lines when it needs them. The line has to carry where the rest
	# of the catalogue went, and truncating that leaves the bin looking
	# short of parts with no explanation — the thing the line is for.
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_status)
	# Never narrower than its longest word, nor than half a phone's sheet:
	# beside Prints and List on a 320 phone at 150% it was a column of one
	# word to a line, eleven lines tall.
	LaidOut.hold_a_word(_status, _z(120))
	# Studio's button that shows or hides printed and stickered parts: one
	# click and the bin is plain parts, a minifigure's thousands of printed
	# torsos and heads with it.
	_prints = CheckBox.new()
	_prints.text = "Prints"
	# As they were left last time (ShellPrefs).
	_prints.button_pressed = bool(ShellPrefs.value("bin_prints"))
	_prints.tooltip_text = "Printed and stickered parts: clear it and the bin shows plain parts only"
	_prints.accessibility_name = "Show printed and stickered parts"
	_list = Button.new()
	_list.text = "List"
	_list.toggle_mode = true
	_list.tooltip_text = ("The parts as rows: name, number, size and the colours each was made in, "
		+ "more of them in sight than tiles")
	_list.accessibility_name = "Show the parts as a list"
	_list.button_pressed = bool(ShellPrefs.value("bin_list"))
	for button: Button in [_prints, _list]:
		FocusGuard.by_keyboard(button)
		button.add_theme_font_size_override("font_size", ceili(_z(12)))
		button.custom_minimum_size = Vector2(least, least)
		button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var pref: String = "bin_prints" if button == _prints else "bin_list"
		button.toggled.connect(func(on: bool) -> void:
			ShellPrefs.put(pref, on)
			_search_soon(_search.text))
		foot.add_child(button)

	# The colours are a section of their own at the foot of the column
	# (Main puts it there), as Studio keeps its colour palette under its
	# parts: the parts grid above takes whatever room there is, and what
	# changes height there — the properties opening on a selection, the
	# model tree — moves the grid's foot and never the palette.
	colours = PanelStack.Fold.new("Colour", "The colour in hand: for the part put down next, or "
		+ "to paint what is selected", "colour_open")
	# Folded, its header says the colour in hand, with a swatch of it.
	colours.state_when_folded = true
	colours.name = "Colours"
	colours.mouse_filter = Control.MOUSE_FILTER_STOP
	PanelStack.dress_section(colours)
	var colour_box := VBoxContainer.new()
	colour_box.add_theme_constant_override("separation", 6)
	colours.add_child(colour_box)
	# A line that wraps where the column is narrow: at 390 across the
	# checkbox was cut to "Only par…" to keep the field and All beside it.
	var colour_head := HFlowContainer.new()
	colour_head.add_theme_constant_override("v_separation", 4)
	colour_box.add_child(colour_head)
	colour_head.add_child(colours.section_head)
	# Studio's "Hide Unavailable Parts in the Selected Color": the bin's
	# parts are those made in the colour in hand, from what the swatches'
	# dots are read from. Whole: the field and All go under it where the
	# column has no room for them beside it.
	_only_made = CheckBox.new()
	_only_made.text = "Only parts made in it"
	_only_made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Onto a second line at a word where the column is narrower than its
	# words: whole, in French at 150% it held the bin 330 units wide.
	_only_made.autowrap_mode = TextServer.AUTOWRAP_WORD
	_only_made.add_theme_font_size_override("font_size", 12)
	LaidOut.hold_a_word(_only_made, 0.0, true)
	FocusGuard.by_keyboard(_only_made)
	_only_made.set_pressed_no_signal(bool(ShellPrefs.value("bin_only_made")))
	_only_made.toggled.connect(func(on: bool) -> void:
		ShellPrefs.put("bin_only_made", on)
		_search_soon(_search.text))
	colour_head.add_child(_only_made)
	# A colour by its name or number, as Studio's colour menu filters as you
	# type. The old greys (7 and 8), all over older sets, show only after
	# All and look like the bluish greys beside them: a builder building
	# from a booklet put three parts of eight in the wrong one (the CAD task
	# test, 2026-10-16). Enter takes the first; Shift-C comes here.
	_colour_find = LineEdit.new()
	_colour_find.placeholder_text = "Name or number"
	_colour_find.accessibility_name = "Find a colour by name or number"
	Keymap.tell(_colour_find, "A colour by its name or number, every colour there is: "
		+ "Enter takes the first ({find_colour})")
	_colour_find.clear_button_enabled = true
	_colour_find.custom_minimum_size = Vector2(132, 0)
	_colour_find.add_theme_font_size_override("font_size", 12)
	_colour_find.text_changed.connect(func(_text: String) -> void: _build_swatches())
	_colour_find.text_submitted.connect(_take_found_colour)
	colour_head.add_child(_colour_find)
	_all_colours = Button.new()
	_all_colours.toggle_mode = true
	_all_colours.flat = true
	FocusGuard.by_keyboard(_all_colours)
	_all_colours.add_theme_font_size_override("font_size", 12)
	_all_colours.toggled.connect(func(_on: bool) -> void: _build_swatches())
	colour_head.add_child(_all_colours)

	# Scrolls rather than grows: three hundred colours shown at once would
	# push the parts grid off the bottom of the panel. Sized to what it
	# holds where there is room (_fit_palette).
	_palette_scroll = ScrollContainer.new()
	_palette_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_palette_scroll.custom_minimum_size = Vector2(0, PALETTE_FLOOR)
	# Its bar dragged up over the bin (PanelStack), the swatches have the
	# room: more rows of them in sight.
	_palette_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colour_box.add_child(_palette_scroll)
	_palette = VBoxContainer.new()
	_palette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_palette.add_theme_constant_override("separation", 2)
	_palette_scroll.add_child(_palette)
	# Marked as it comes into sight, if anything changed while it was not
	# (_mark_swatches).
	_palette.visibility_changed.connect(func() -> void:
		if _marks_owed and _palette.is_visible_in_tree():
			_mark_swatches())
	_palette.minimum_size_changed.connect(_fit_palette)
	resized.connect(_fit_palette)

	# Always two lines tall, whatever it says: it was one line for a colour
	# and two for a part, and choosing a part moved the palette up 19 px
	# under the pointer, so the next colour clicked was a row off
	# (brickworks.diy, 2026-10-12). What does not fit is on its tooltip.
	_colour_note = Label.new()
	_colour_note.add_theme_font_size_override("font_size", 12)
	_colour_note.modulate = Color(1, 1, 1, 0.78)
	_colour_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_colour_note.max_lines_visible = NOTE_LINES
	_colour_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_colour_note.mouse_filter = Control.MOUSE_FILTER_PASS
	colour_box.add_child(_colour_note)
	var font: Font = _colour_note.get_theme_font("font")
	_colour_note.custom_minimum_size.y = ceilf(font.get_height(12) * NOTE_LINES
		+ float(_colour_note.get_theme_constant("line_spacing")) * (NOTE_LINES - 1))
	# Folded, the header alone: its name and the colour in hand.
	for folded: Control in [_only_made, _colour_find, _all_colours, _palette_scroll, _colour_note]:
		colours.folds_away(folded)


## Fill in once the library is available: the colours, and the model's own
## set. Its list of parts is made the first time anything asks for one
## (_list_now), never at the start: the parts browser (PartsDock) is the
## list a person sees, on a desktop's frame and a phone's sheet alike, and
## the bin's, made out of sight, was 0.45 s of a browser's start (startcost,
## 12-08). What still works through the bin (a set built from, Like this,
## the colour grid) asks for what it needs.
func populate() -> void:
	if library == null:
		return
	library.prepare_search()
	_build_swatches()
	_list_due = true
	# Once Main has put it where it goes: listed now if that is in sight.
	_list_if_seen.call_deferred()
	# The model's own set bin, now there is a catalogue to show it from.
	if store != null and _set_bin == null and not store.bin_sets.is_empty():
		_follow_model()


## Whether the list is still to be made, its chips and count with it
## (populate).
var _list_due: bool = false


## The list made as the bin comes into sight, where none has been.
func _list_if_seen() -> void:
	if _list_due and is_visible_in_tree():
		_run_search(_search.text)


## The chips and the count of parts, the first time a list is made or a
## shelf is asked for.
func _list_now() -> void:
	if not _list_due or library == null:
		return
	_list_due = false
	# The catalogue holds 1,160 redirect stubs — "~Moved to 3665" — that
	# forward to the part that replaced them. Counting them here promised
	# more parts than the bin could ever show, which is one of the two
	# reasons the bin looked like it was hiding things.
	var offerable: int = 0
	for id: String in library.ids():
		var entry: PartLibrary.PartInfo = library.parts[id]
		if not entry.is_redirect() and entry.reachable:
			offerable += 1
	_offerable = offerable
	_show_search_hint()
	_build_categories()


## The category buttons, taken from what the catalogue actually holds.
func _build_categories() -> void:
	var counts: Dictionary = {}
	_new_latest = 0
	for id: String in library.ids():
		var info: PartLibrary.PartInfo = library.parts[id]
		# The latest year the catalogue has a part first made in, which New
		# lists from (newest).
		_new_latest = maxi(_new_latest, info.first_year)
		if info.is_redirect() or not info.reachable:
			continue
		var category: String = info.category.strip_edges()
		if category.is_empty():
			continue
		counts[category] = int(counts.get(category, 0)) + 1

	var rest: Array[String] = []
	for category: String in counts:
		if category in LEADING or category in SHELVES:
			continue
		rest.append(category)
	# Biggest first, so the useful ones are near the front.
	rest.sort_custom(func(a: String, b: String) -> bool:
		return int(counts[a]) > int(counts[b]))

	# The shelves first (SHELVES), each in sight (_fit_shelves), then the
	# catalogue's categories.
	_categories.assign(SHELVES)
	for category: String in LEADING:
		if counts.has(category):
			_categories.append(category)
	for category: String in rest:
		_categories.append(category)

	for child: Node in _category_row.get_children():
		if child != _more_chip:
			child.queue_free()
	for category: String in _categories:
		var button := Button.new()
		var total: int = int(counts.get(category, 0))
		button.text = "%s %d" % [category, total]
		button.tooltip_text = category
		button.set_meta("category", category)
		button.set_meta("count", total)
		if category in SHELVES:
			button.text = _shelf_text(category, _shelves_short)
			button.tooltip_text = _shelf_tip(category)
			_chip_seen = PartShelf.palettes_revision
		# Their counts change as a person works (_refresh_shelf).
		if category == RECENT or category == FAVOURITES or category == PALETTES:
			button.set_meta("shelf", category)
		# A catalogue that says no part's year has no New to offer.
		if category == NEW:
			button.visible = _new_latest > 0
			button.set_meta("offered", button.visible)
		button.toggle_mode = true
		button.button_pressed = category == _category
		FocusGuard.by_keyboard(button)
		button.add_theme_font_size_override("font_size", ceili(_z(12)))
		button.custom_minimum_size = Vector2(least, least)
		button.pressed.connect(_end_typing)
		button.pressed.connect(_on_category.bind(category))
		_category_row.add_child(button)
	# More after them all.
	if _more_chip != null and _more_chip.get_parent() == _category_row:
		_category_row.move_child(_more_chip, -1)
	_count_chips()
	# Whole rows and the scroll bar to say there are more (_fit_palette).
	# A fixed 58 showed the top few units of a third row's buttons.
	if _category_row.get_child_count() > 0:
		var last: Control = _category_row.get_child(_category_row.get_child_count() - 1)
		_chip_tall = last.get_combined_minimum_size().y
	_chip_widths.clear()
	_chip_wholes.clear()
	_fit_palette()


## The shelves, in the order their chips stand, before the catalogue's
## categories: the parts reached for lately and the ones kept, and the
## person's own palettes, beside All, since the bin is searched once per part
## and then wanted again and again; the catalogue's newest parts (Studio's
## New parts palette); the assistant's worked constructions, each with why it
## works; and the parts that fit the one in hand, or are like it.
const SHELVES: Array[String] = ["All", RECENT, FAVOURITES, PALETTES, NEW, TECHNIQUES, FITS, LIKE]


## A shelf's words on its chip: its name, and its count where [param short]
## is not asked (_fit_shelves).
func _shelf_text(shelf: String, short: bool) -> String:
	var count: int = -1
	if shelf == RECENT:
		count = PartShelf.recent().size()
	elif shelf == FAVOURITES:
		count = PartShelf.favourites().size()
	elif shelf == PALETTES:
		count = PartShelf.palettes().size()
	elif shelf == TECHNIQUES:
		count = TECHNIQUES_COUNT
	return shelf if short or count < 0 else "%s %d" % [shelf, count]


## A shelf's words with room for its count to grow: two digits at the least,
## so that a part chosen or kept never wraps the shelves onto another row and
## moves the parts under the pointer.
func _shelf_room_text(shelf: String) -> String:
	var words: String = _shelf_text(shelf, false)
	if shelf != RECENT and shelf != FAVOURITES and shelf != PALETTES:
		return words
	var digits: int = words.length() - shelf.length() - 1
	return "%s %s" % [shelf, "8".repeat(maxi(2, digits))]


## What a shelf's chip says it holds, on its tooltip.
func _shelf_tip(shelf: String) -> String:
	match shelf:
		RECENT:
			return "The parts you chose lately, newest first"
		FAVOURITES:
			return "The parts you keep: right-click any part to add it or take it out"
		PALETTES:
			return PALETTES_TIP
		NEW:
			return "The parts first made in %d or %d, the newest first" % [
				_new_latest - NEW_YEARS + 1, _new_latest]
		TECHNIQUES:
			return Keymap.filled("Worked constructions, each with why it works: choose one "
				+ "to hold it whole, {rotate_held|turns it}, a click puts it down", true)
		FITS:
			return ("The parts that fit the selected part, or the one in hand: "
				+ "a pin in its hole, a bar in its clip, a part on its studs")
		LIKE:
			return ("Parts like the selected part, or the one in hand: its size "
				+ "and kind first, its prints among them; a click swaps the selection for one")
	return shelf


## Whether the shelves' chips leave their counts off: where that saves them a
## row (_fit_shelves).
var _shelves_short: bool = false
## A chip's least width for its words, by its words: every chip has the same
## font, size and box. Cleared with a new language.
var _chip_widths: Dictionary = {}
## A chip's words whole, by its words, as _fit_chips measures them: every
## chip has the same font, size and box. Cleared with them.
var _chip_wholes: Dictionary = {}
## The rows the shelves took when last fitted in sight (_fit_shelves).
var _shelf_rows: int = 1


## The shelves laid out to be in sight in the chips' window, however narrow
## the column: their counts left off where that saves them a row, and then as
## many rows as they take, which the window shows at the least
## (_fit_palette); the categories after them may scroll. Worked out from the
## window's width and the room each count may grow into, never from the
## counts as they are, so nothing a person does while building moves the
## parts. At 1280 x 720 with Stress's panel open the bin was about 300 wide,
## its window one row of chips, and Techniques, Fits and Like this sat in the
## rows under it with a scroll bar 4 px wide to say so: the walk's click on
## Like this missed (APP_UX7 binrow). The rows they take.
func _fit_shelves() -> int:
	# A column folded, or a finger's sheet put away, is not laid out, and its
	# width is a stale one: the last fit stands until it shows (its
	# visibility_changed and resized fit it then).
	if _category_row == null or _category_scroll == null or not _category_scroll.is_visible_in_tree():
		return _shelf_rows
	# Those folded behind More too (_fold_chips): their words are worked out
	# whatever the fold, so that folding never changes them.
	var chips: Array[Button] = []
	for child: Node in _category_row.get_children():
		var chip := child as Button
		if chip != null and (chip.visible or bool(chip.get_meta("folded", false))) \
				and not chip.is_queued_for_deletion() and str(chip.get_meta("category", "")) in SHELVES:
			chips.append(chip)
	# The window's width less its scroll bar, which the categories after the
	# shelves bring, and no wider than the row is laid out: what the row wraps
	# against, the window's own margins off it. Counted wider, at 375 x 667 and
	# 130% Like this wrapped to a third row in a window two rows tall
	# (binshelf_phone_probe). Laid out again it is fitted again (its
	# sort_children).
	var room: float = _category_scroll.size.x \
		- _category_scroll.get_v_scroll_bar().get_combined_minimum_size().x
	if _category_row.size.x > 0.0:
		room = minf(room, _category_row.size.x)
	if chips.is_empty() or room <= 0.0:
		return _shelf_rows
	var gap: float = float(_category_row.get_theme_constant("h_separation"))
	var whole := PackedFloat32Array()
	var short := PackedFloat32Array()
	for chip: Button in chips:
		var shelf: String = str(chip.get_meta("category"))
		whole.append(_chip_width(chip, _shelf_room_text(shelf)))
		short.append(_chip_width(chip, _shelf_text(shelf, true)))
	var rows_whole: int = rows_of(whole, room, gap)
	var rows_short: int = rows_of(short, room, gap)
	_shelves_short = rows_short < rows_whole
	for chip: Button in chips:
		chip.text = _shelf_text(str(chip.get_meta("category")), _shelves_short)
	_shelf_rows = rows_short if _shelves_short else rows_whole
	# Or as many as the row has laid them out in, where that is more: the
	# count above is a forecast from widths, and the row wraps by its own.
	# Forecast alone, at 375 x 667 and 150% Like this went to a fourth row
	# in a window three tall (binshelf_phone_probe). A window's height never
	# moves the row's wrap, so this settles at the next sort.
	var tops: Dictionary = {}
	for chip: Button in chips:
		if chip.visible:
			tops[roundi(chip.position.y)] = true
	_shelf_rows = maxi(_shelf_rows, tops.size())
	return _shelf_rows


## Each chip whole, or where its words are wider than the chips' row, as
## wide as the row and cut at a word with "…", its whole name its tooltip:
## in French at 150% "Minifig Headwear 826" was 240 units, and held a 282
## phone's parts sheet past the screen's edge (wide150b). A finger's sheet
## is as wide as its rows ask, so the room is what the window leaves the
## row (LaidOut.offered), and where narrower the chips' window's own.
func _fit_chips() -> void:
	if _category_row == null or _category_scroll == null or not _category_scroll.is_inside_tree():
		return
	var room: float = LaidOut.offered(_category_row)
	if _category_scroll.size.x > 0.0:
		room = minf(room, _category_scroll.size.x
			- _category_scroll.get_v_scroll_bar().get_combined_minimum_size().x)
	if room <= 0.0:
		return
	for child: Node in _category_row.get_children():
		var chip := child as Button
		if chip == null:
			continue
		# Measured once for its words and kept (_chip_wholes): measured at
		# every fit, the 102 chips took 1.6 ms a fit, and a phone's sheet
		# fits them three times an open, nine times the first (sheetspeed).
		if not _chip_wholes.has(chip.text):
			var font: Font = chip.get_theme_font("font")
			_chip_wholes[chip.text] = ceilf(font.get_string_size(chip.atr(chip.text),
				HORIZONTAL_ALIGNMENT_LEFT, -1, chip.get_theme_font_size("font_size")).x
				+ chip.get_theme_stylebox("normal").get_minimum_size().x)
		var whole: float = _chip_wholes[chip.text]
		var cut: bool = whole > room
		var overrun: TextServer.OverrunBehavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS if cut \
			else TextServer.OVERRUN_NO_TRIMMING
		if chip.text_overrun_behavior != overrun:
			chip.text_overrun_behavior = overrun
		var wide: float = floorf(room) if cut else least
		if chip.custom_minimum_size.x != wide:
			chip.custom_minimum_size.x = wide


## The least width of [param chip] saying [param words], as its row lays it
## out: said, read and put back. Rounded up: a row counted one too many shows
## the top of the categories under the shelves, one too few cuts a shelf.
func _chip_width(chip: Button, words: String) -> float:
	if not _chip_widths.has(words):
		var was: String = chip.text
		chip.text = words
		_chip_widths[words] = ceilf(chip.get_combined_minimum_size().x)
		chip.text = was
	return float(_chip_widths[words])


## How many rows chips [param widths] wide take in a row [param room] wide,
## [param gap] apart, wrapped as a FlowContainer wraps them: onto the next
## row where one would end past the room, never a row with none.
static func rows_of(widths: PackedFloat32Array, room: float, gap: float) -> int:
	var rows: int = 1
	var line: float = 0.0
	for wide: float in widths:
		if line > 0.0 and line + wide > room:
			rows += 1
			line = 0.0
		line += wide + gap
	return rows


## Whether this is a finger's bin, in a phone's page, on a screen under
## SHORT_SCREEN points tall or given under SHORT_ROOM points of its own
## (short).
func _is_short() -> bool:
	if not by_finger or _grid == null or _grid.get_parent() == _scroll or not is_inside_tree():
		return false
	var viewport: Viewport = get_viewport()
	if viewport.get_visible_rect().size.y < Phone.px(viewport, SHORT_SCREEN):
		return true
	# Its own height, as the sheet it is in gives it: a sheet half a phone's
	# screen, or the room above the keyboard. Laid out short or not it is
	# as tall (the sheet's height is the sheet's), so this does not turn.
	return is_visible_in_tree() and size.y > 0.0 and size.y < Phone.px(viewport, SHORT_ROOM)


## The bin laid out short or back (short), as the screen now is: Prints and
## List in the sheet's head or at the foot, the chips' window the shelves'
## rows or two.
func _lay_short() -> void:
	_short_due = false
	var now: bool = _is_short()
	if now == short or _search == null or _category_scroll == null:
		return
	short = now
	_place_foot_buttons()
	_fit_palette()
	_update_status()


## The head of the sheet a finger's bin is in: [param row], with [param
## done] its Done. The search stands there, before Done, as wide as the
## head leaves it, kept in place as the list scrolls, as a phone's sheet of
## things to find keeps its search (Maps, Music's Add to a playlist). In
## the list it scrolled away with the rows over the parts: a half Parts
## sheet at 150% showed it cut in half under Done once the list moved, and
## an SE's held its first row in sight with the search above it, gone
## (binsearch150). Its row costs a short sheet nothing: on its side at 150%
## a search of its own over the list left the list less than a row.
## PhoneShell gives its Parts sheet's, and none (null) before it frees that
## sheet, which puts the search back over the chips.
func set_head(row: Control, done: Control) -> void:
	_head_row = row
	_head_done = done
	_place_search()
	_place_foot_buttons()
	# More out of a head about to be freed, or into the new one (_fold_chips).
	_fold_chips()


func _place_search() -> void:
	if _search == null or _step_line == null:
		return
	var into_head: bool = by_finger and is_instance_valid(_head_row) and is_instance_valid(_head_done) \
		and _head_done.get_parent() == _head_row
	var parent: Node = _search.get_parent()
	if into_head:
		if parent != _head_row:
			if parent != null:
				parent.remove_child(_search)
			_head_row.add_child(_search)
			_head_row.move_child(_search, _head_done.get_index())
		_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_search.size_flags_vertical = _head_done.size_flags_vertical
		return
	# Back where it stands in the bin: under the step's line, over the chips.
	var home: Node = _step_line.get_parent()
	if parent != home:
		if parent != null:
			parent.remove_child(_search)
		home.add_child(_search)
		home.move_child(_search, _step_line.get_index() + 1)
	_search.size_flags_horizontal = Control.SIZE_FILL
	_search.size_flags_vertical = Control.SIZE_FILL


## Prints and List at the foot, or while short at the top of the list, over
## the parts, a drag down from where a new list is held (as a phone's file
## list keeps its view's buttons). Short they once stood in the sheet's head
## beside Done (devicewalk2), which the search now has.
func _place_foot_buttons() -> void:
	if _prints == null or _list == null or _foot == null:
		return
	var home: Control = _bin_head if short and _bin_head != null else _foot
	for button: Button in [_prints, _list]:
		var parent: Node = button.get_parent()
		button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		if parent != home:
			if parent != null:
				parent.remove_child(button)
			home.add_child(button)
	_fit_foot_line()


## Short, the status line is said only where nothing is listed (what to do
## for Fits, nothing matches, the catalogue coming), and the foot goes with
## it: the rows have the room. Else as it always was. Constructions and
## palettes are listed as parts are: said over Techniques' rows, "91 worked
## constructions: choose one to hold it whole" took two lines of an iPhone
## SE's half sheet and cut its first construction (binphone).
func _fit_foot_line() -> void:
	if _foot == null or _status == null or _prints == null:
		return
	var says: bool = not short or (_display.is_empty() and _first_row() == null)
	if _status.visible != says:
		_status.visible = says
	var any: bool = says or _prints.get_parent() == _foot
	if _foot.visible != any:
		_foot.visible = any


## Where a new list is held in a phone's page: at its top, under the bin's
## head and the set's and step's lines (the chips where they are in the
## list, else the open palette's line or the parts), or lower by as little
## as shows its first row whole, where the shelves and a row are taller than
## the list (a short sheet at 130% or 150%, a phone on its side). Held at
## the shelves alone, Techniques pressed there showed the shelves and none
## of its constructions (binshelf_phone_probe); the shelves are a drag up
## the same list, as a phone's list keeps what is over it. The search is in
## the sheet's head, in sight however the list is held (set_head).
func _search_top() -> float:
	var top: float = _list_top_row()
	var row: Control = _first_row()
	# Every shelf and category unfolded (More): at their top, as asked.
	if row == null or _grid.get_parent() == _scroll or _more_open:
		return top
	var at: float = _grid.position.y + row.position.y
	return clampf(at + row.size.y - _scroll.size.y, top, maxf(top, at))


## The top of a phone's list under the rows a new list is held past: the
## first shown after the step's line.
func _list_top_row() -> float:
	var page: Node = _grid.get_parent()
	if page == _scroll or _step_line.get_parent() != page:
		return 0.0
	for at: int in range(_step_line.get_index() + 1, page.get_child_count()):
		var row := page.get_child(at) as Control
		if row != null and row.visible:
			return row.position.y
	return _grid.position.y


## A finger's chips at the top of its list, the one scroller in the sheet,
## folded to as many rows as leave the list's view a whole row of parts
## under them as it opens: the shelves first, as many as those rows hold
## with More after them, which unfolds every shelf and category there, as
## a phone's row of filters keeps a "More" (Fewer folds them again). The
## shelf shown is never folded away. Where not one row of chips fits over a
## row of parts (a phone on its side at 150%: a 129-point list, a tile 95
## and a chip 44), More stands in the sheet's head beside the search, and
## the list opens on its parts. binsearch150 kept the chips over the list in
## a window of their own: at 150% upright it scrolled its own rows beside the
## list's (two bars), and the list under it had about a row.
func _fold_chips() -> void:
	_fold_due = false
	if not by_finger or _more_chip == null or _category_row == null or _category_scroll == null:
		return
	var chips: Array[Button] = []
	for child: Node in _category_row.get_children():
		var chip := child as Button
		if chip == null or chip == _more_chip or chip.is_queued_for_deletion():
			continue
		if bool(chip.get_meta("offered", true)):
			chips.append(chip)
		else:
			_show_chip(chip, false)
	var rows: int = _chip_rows_room()
	# In the head it stays while the chips are unfolded in the list (Fewer).
	var heading: bool = rows == 0 and is_instance_valid(_head_row) \
		and is_instance_valid(_head_done) and _head_done.get_parent() == _head_row
	var shown: Dictionary = {}
	if _more_open:
		for chip: Button in chips:
			shown[chip] = true
	elif not heading:
		shown = _chips_in(chips, rows)
	for chip: Button in chips:
		_show_chip(chip, shown.has(chip))
	var folded: bool = shown.size() < chips.size()
	_place_more(heading)
	_more_chip.visible = folded or _more_open
	var words: String = "Fewer" if _more_open else "More"
	if _more_chip.text != words:
		_more_chip.text = words
	# Folded into the head, the chips have nothing to show in the list.
	var any: bool = not shown.is_empty() or _more_chip.get_parent() == _category_row
	if _category_scroll.visible != any:
		_category_scroll.visible = any


## A finger's chips' window as tall as the rows its chips are laid out in,
## the last row whole. A FlowContainer lays its rows out in whole units and
## says it is as tall as those, but a chip is a fingertip at the bin's zoom
## (least), a fraction of a unit over: 73.6 tall chips are laid in rows 73
## apart and the last row's foot is 0.6 past the row's (flow_test in
## binsearch152's FINDINGS). The window took its height from the row's and
## cut the last row by that fraction: at 430 x 932 Techniques, Fits and Like
## this lay outside it, and at 390 x 844 in binrow_phone the same three.
## Before binsearch151 the window was given its height from the chips' own
## (_chip_tall), as the desktop's still is.
func _fit_chip_window() -> void:
	var foot: float = 0.0
	for child: Node in _category_row.get_children():
		var chip := child as Control
		if chip != null and chip.visible and not chip.is_queued_for_deletion():
			foot = maxf(foot, chip.position.y + chip.size.y)
	var tall: float = ceilf(foot - 0.01)
	if absf(_category_scroll.custom_minimum_size.y - tall) > 0.01:
		_category_scroll.custom_minimum_size.y = tall


func _fold_soon() -> void:
	if by_finger and not _fold_due:
		_fold_due = true
		_fold_chips.call_deferred()


## A chip shown or folded away, said on it ("folded") for what reads it.
func _show_chip(chip: Button, shown: bool) -> void:
	var offered: bool = bool(chip.get_meta("offered", true))
	if chip.visible != (shown and offered):
		chip.visible = shown and offered
	chip.set_meta("folded", offered and not shown)


## The shelves of [param chips] shown in [param rows] rows with More after
## them, the shelf shown among them whatever its place; all shelves where
## the list is not laid out yet (rows under 0).
func _chips_in(chips: Array[Button], rows: int) -> Dictionary:
	var shelves: Array[Button] = []
	var chosen: Button = null
	for chip: Button in chips:
		var category: String = str(chip.get_meta("category", ""))
		if category in SHELVES:
			shelves.append(chip)
		if category == _category:
			chosen = chip
	var everything: bool = shelves.size() == chips.size()
	var room: float = _category_scroll.size.x
	if _category_row.size.x > 0.0:
		room = minf(room, _category_row.size.x)
	var gap: float = float(_category_row.get_theme_constant("h_separation"))
	var take: int = shelves.size()
	while rows > 0 and room > 0.0 and take > 0:
		var widths := PackedFloat32Array()
		var chosen_in: bool = false
		for n: int in take:
			widths.append(shelves[n].get_combined_minimum_size().x)
			chosen_in = chosen_in or shelves[n] == chosen
		if chosen != null and not chosen_in:
			widths.append(chosen.get_combined_minimum_size().x)
		if not (everything and take == shelves.size()):
			widths.append(_more_chip.get_combined_minimum_size().x)
		if rows_of(widths, room, gap) <= rows:
			break
		take -= 1
	var shown: Dictionary = {}
	for n: int in take:
		shown[shelves[n]] = true
	if chosen != null:
		shown[chosen] = true
	return shown


## How many rows of chips the list's view has room for over a whole row of
## parts (a tile, the tallest a list shows) and the open palette's line;
## -1 while the list is not laid out.
func _chip_rows_room() -> int:
	if _scroll == null or _grid == null or _grid.get_parent() == _scroll or not _scroll.is_visible_in_tree() \
			or _scroll.size.y <= 0.0 or _chip_tall <= 0.0 or _category_scroll.size.x <= 0.0 \
			and _category_scroll.visible:
		return -1
	var page := _grid.get_parent() as Control
	var sep: float = float(page.get_theme_constant("separation"))
	var gap: float = float(_category_row.get_theme_constant("v_separation"))
	var room: float = _scroll.size.y - _tile_tall() - sep
	if _shelf_line != null and _shelf_line.visible:
		room -= _shelf_line.get_combined_minimum_size().y + sep
	return maxi(0, floori((room + gap + 0.5) / (_chip_tall + gap)))


## More at the end of the chips, or in the sheet's head before Done (the
## search's row), one height with Done there.
func _place_more(heading: bool) -> void:
	var home: Control = _head_row if heading else _category_row
	if _more_chip.get_parent() != home:
		if _more_chip.get_parent() != null:
			_more_chip.get_parent().remove_child(_more_chip)
		home.add_child(_more_chip)
		if heading:
			home.move_child(_more_chip, _head_done.get_index())
	if heading:
		_more_chip.custom_minimum_size.y = _head_done.get_combined_minimum_size().y
		_more_chip.size_flags_vertical = _head_done.size_flags_vertical
	else:
		_more_chip.custom_minimum_size.y = least
		_more_chip.size_flags_vertical = Control.SIZE_FILL


## More pressed: every shelf and category in the list, at its top, or
## folded again.
func _toggle_more() -> void:
	_more_open = not _more_open
	_fold_chips()
	_at_search = true
	_hold_at_search.call_deferred()


var _more_chip: Button
var _more_open: bool = false
var _fold_due: bool = false


## A finger's tile's height, as made (_new_tile): one in the list or put by,
## else as one is made.
func _tile_tall() -> float:
	for child: Node in _grid.get_children():
		if child is Control and child.has_meta("tile"):
			return (child as Control).get_combined_minimum_size().y
	for item: Variant in _put_by:
		if is_instance_valid(item):
			return (item as Control).get_combined_minimum_size().y
	return _z(84)


## A chip pressed by a finger ends the typing, as tapping away from a field
## does on a phone's page: the list it makes is held to show its first row
## (_search_top), where a list typed for keeps its search in sight. The
## chips take no focus (FocusGuard.by_keyboard), so the search kept it.
func _end_typing() -> void:
	if by_finger and _search.has_focus():
		_search.release_focus()


## The list's first row as it is laid out: a part's tile, a construction, a
## palette, never a group's title. Null while nothing is listed.
func _first_row() -> Control:
	if _grid == null:
		return null
	for child: Node in _grid.get_children():
		var row := child as Control
		if row != null and row.visible and not row is Label and not row.is_queued_for_deletion():
			return row
	return null


func _build_swatches() -> void:
	for child: Node in _palette.get_children():
		_palette.remove_child(child)
		child.queue_free()
	_swatches.clear()
	var everything: bool = _all_colours.button_pressed
	var asked: String = _colour_find.text.strip_edges() if _colour_find != null else ""
	_found_first = -1
	if not asked.is_empty():
		_build_found(asked)
		return

	_add_part_colours()
	var current: int = 0
	var total: int = 0
	for group: Array in GROUPS:
		var now: Array[PartLibrary.BrickColor] = []
		var rest: Array[PartLibrary.BrickColor] = []
		for code: int in library.colors:
			var color: PartLibrary.BrickColor = library.colors[code]
			if not _in_group(color, group):
				continue
			total += 1
			if library.is_current(code):
				now.append(color)
				current += 1
			else:
				rest.append(color)
		now.sort_custom(_in_palette_order)
		rest.sort_custom(_in_palette_order)
		var showing_rest: bool = everything and not rest.is_empty()
		if now.is_empty() and not showing_rest:
			continue

		var title := Label.new()
		title.text = group[0]
		title.theme_type_variation = &"SectionHeader"
		# At a word onto a second line in a narrow column: whole, in German
		# "Glitter, opal, …" held the colours 364 wide in a 340 dock, and the
		# bin's buttons above were cut at its edge (wide150b).
		title.autowrap_mode = TextServer.AUTOWRAP_WORD
		LaidOut.hold_a_word(title)
		_palette.add_child(title)
		if not now.is_empty():
			_palette.add_child(_flow_of(now))
		if showing_rest:
			if not now.is_empty():
				var line := HSeparator.new()
				line.modulate = Color(1, 1, 1, 0.35)
				_palette.add_child(line)
			_palette.add_child(_flow_of(rest))

	colour_total = total
	# What the press does, in words; the counts are its tooltip's. "All 320"
	# beside the palette's "All 90 colours" was one act with two counts.
	_all_colours.text = "Current only" if everything else "Older colours too"
	if library.recent_since > 0:
		_all_colours.tooltip_text = (
			"Only the %d colours in sets since %d" % [current, library.recent_since]
			if everything else
			"Also the %d colours not in a set since %d, or in no set inventory"
				% [total - current, library.recent_since])
	_mark_swatches()


## The most of a part's own colours listed above the groups.
const PART_COLOURS_MOST := 24
## The part (and whether its sets were counted) the palette was last made
## for: made again when that changes while it is in sight.
var _built_for: String = ""
## The part's own colours' swatches, lit with the groups' as the colour changes.
var _part_swatches: Dictionary = {}


## The part in hand's (or the one selected's) own colours above the groups,
## most sets first, each with in how many sets the part comes in it under
## its swatch: what the phone's Colour sheet lists first (PhoneShell
## ._part_colours), read at a glance in the desktop's picker too, where only
## a tooltip said it (allcolours, 12-07). The colour in use is lit.
func _add_part_colours() -> void:
	var info: PartLibrary.PartInfo = _subject()
	_built_for = _part_key(info)
	_part_swatches.clear()
	if info == null:
		return
	var listed: Array = PartsBin.part_colours(library, info, PART_COLOURS_MOST)
	if listed.is_empty():
		return
	# Its sets' counts still on their way over the wire: each count's place a
	# line's bone until they come (colour_sets_came builds this again), not a
	# blank that fills in later (docs/APP_DESIGN_SYSTEM.md "Loading").
	var counts_coming: bool = library.colour_sets_of(info.id) == null
	var title := Label.new()
	title.name = "PartColoursTitle"
	title.theme_type_variation = &"SectionHeader"
	title.text = tr("%s comes in") % PartsBin.said_name(info)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD
	LaidOut.hold_a_word(title)
	_palette.add_child(title)
	# The colours sets have it in, each with its count; then, under "Also made
	# in", those its catalogue lists that no set inventory has, with none (a
	# row of "0 sets" under them read as a fault, polish4). Together while the
	# counts are still on their way.
	var flow := HFlowContainer.new()
	flow.name = "PartColours"
	var also := HFlowContainer.new()
	also.name = "PartColoursAlso"
	for pair: Array in listed:
		var many: int = int(pair[1])
		var in_sets: bool = counts_coming or many > 0
		(flow if in_sets else also).add_child(_part_colour(info, int(pair[0]), many, counts_coming, in_sets))
	_palette.add_child(flow)
	if also.get_child_count() > 0:
		var also_title := Label.new()
		also_title.name = "PartColoursAlsoTitle"
		also_title.theme_type_variation = &"SectionHeader"
		also_title.text = tr("Also made in")
		_palette.add_child(also_title)
		_palette.add_child(also)
	else:
		also.free()
	var line := HSeparator.new()
	_palette.add_child(line)


## One of the part's own colours: its swatch, and under it, where
## [param counted], in how many sets the part comes in it.
func _part_colour(info: PartLibrary.PartInfo, code: int, many: int, coming: bool, counted: bool) -> Control:
	var color: PartLibrary.BrickColor = library.colors[code]
	# Each as wide as the widest count, "1,114 sets", so they stand in
	# columns with room between them: as wide as their words they ran
	# together ("1,114 sets 1,093 sets").
	var cell := VBoxContainer.new()
	cell.name = "part_colour_%d" % code
	cell.custom_minimum_size.x = PART_CELL
	cell.alignment = BoxContainer.ALIGNMENT_CENTER
	var swatch := Swatch.new(color)
	swatch.custom_minimum_size = Vector2(PART_SWATCH.x, PART_SWATCH.y)
	swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	swatch.made_in = 1
	swatch.set_pressed_no_signal(code == _selected_color)
	swatch.tooltip_text = PartsBin.swatch_tip(library, color, info, 1, many)
	swatch.accessibility_description = swatch.tooltip_text.trim_prefix(color.name).strip_edges()
	swatch.pressed.connect(func() -> void:
		_on_colour(code)
		swatch_pressed.emit(code))
	_part_swatches[code] = swatch
	cell.add_child(swatch)
	if counted:
		cell.add_child(sets_count(many, coming))
	return cell


## The count under a swatch of a part's own colours, here and on the phone's
## Colour sheet: in how many sets the part comes in it. A colour its catalogue
## lists that no set inventory has (Trans-Clear for a 2x4 brick) said nothing
## under it among neighbours that each said their count, and read as broken
## (polish4): those stand apart now, under "Also made in", every swatch of
## the counted grid with its count. While the counts are still on their way,
## a line's bone in its place.
static func sets_count(many: int, coming: bool) -> Label:
	var counted := Label.new()
	counted.name = "Sets"
	counted.theme_type_variation = &"StatusText"
	counted.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	counted.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counted.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if coming:
		BwSkeleton.on_line(counted, 0.72)
	else:
		counted.text = TranslationServer.translate_plural("%s set", "%s sets", many) % _comma(many)
	return counted


## A swatch of the part's own colours: wider than the groups', its count under it.
const PART_SWATCH := Vector2(34.0, 20.0)
const PART_CELL := 60.0


func _part_key(info: PartLibrary.PartInfo) -> String:
	if info == null:
		return ""
	return "%s %s" % [info.id, library.colour_sets_of(info.id) != null]


## [param info]'s own colours, [code, sets] each, at most [param most]: those
## its colour list names, the colours in the most sets of all first (what
## is known before its counts come), then any other colour a set has it in,
## the most sets first. The part's own counts, which come a file at a time
## on the web, fill in under the swatches and never move one: sorted by
## them, a part's list jumped about as they came in (phonefix). Each by its
## own count from the part's row: sets_in_colour gives a finish of a colour
## its plain colour's sets (PhoneShell._part_colours).
static func part_colours(from: PartLibrary, info: PartLibrary.PartInfo, most: int) -> Array:
	var counts: Variant = from.colour_sets_of(info.id)
	var row: Dictionary = counts if counts is Dictionary else {}
	var listed: Array = []
	var more: Array = []
	for code: int in from.colors:
		if code in NOT_A_COLOUR:
			continue
		var many: int = int(row.get(code, 0))
		if info.colors.has(code):
			listed.append([code, many, (from.colors[code] as PartLibrary.BrickColor).sets])
		elif many > 0:
			more.append([code, many, many])
	var first_most := func(a: Array, b: Array) -> bool:
		return int(a[2]) > int(b[2]) or (int(a[2]) == int(b[2]) and int(a[0]) < int(b[0]))
	listed.sort_custom(first_most)
	more.sort_custom(first_most)
	var out: Array = []
	for one: Array in listed + more:
		if out.size() >= most:
			break
		out.append([one[0], one[1]])
	return out


## The palette made again if the part it lists first is not the one in hand
## (or selected) any more: as it is lent to the studio's colour picker.
func fresh_palette() -> void:
	if library != null and _palette != null and _part_key(_subject()) != _built_for:
		_build_swatches()


## The palette while a colour is asked for by name or number: the colours
## that answer, best first, from every colour there is.
func _build_found(asked: String) -> void:
	var found: Array[PartLibrary.BrickColor] = colours_named(library, asked)
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 11)
	title.modulate = Color(1, 1, 1, 0.7)
	# The first by name, so a person types only until it is the one wanted.
	title.text = "No colour is called that" if found.is_empty() \
		else "%s first of %d: Enter takes it" % [PartWords.colour_shown(found[0]), found.size()]
	_found_first = -1 if found.is_empty() else found[0].code
	_palette.add_child(title)
	if not found.is_empty():
		_palette.add_child(_flow_of(found))
	_mark_swatches()


## Every colour whose name or number answers [param asked], best first: its
## number exactly, its name exactly (LDraw's or LEGO's), its name beginning
## so, every word in it, then numbers that begin so. Gray is grey, as
## BrickLink and Rebrickable spell it; within a rank the most used first.
static func colours_named(library: PartLibrary, asked: String) -> Array[PartLibrary.BrickColor]:
	var said: String = PartWords.plain(_colour_words(asked))
	var ranked: Array = []
	if said.is_empty() or library == null:
		return []
	for code: int in library.colors:
		var color: PartLibrary.BrickColor = library.colors[code]
		if code in NOT_A_COLOUR or not _in_any_group(color):
			continue
		var rank: int = _colour_rank(color, said)
		if rank >= 0:
			ranked.append([rank, color])
	ranked.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) < int(b[0])
		var x: PartLibrary.BrickColor = a[1]
		var y: PartLibrary.BrickColor = b[1]
		if x.sets != y.sets:
			return x.sets > y.sets
		return x.code < y.code)
	var out: Array[PartLibrary.BrickColor] = []
	for pair: Array in ranked:
		out.append(pair[1])
	return out


static func _colour_words(text: String) -> String:
	var words: String = text.to_lower().replace("_", " ").replace("-", " ").replace("gray", "grey")
	while words.contains("  "):
		words = words.replace("  ", " ")
	return words.strip_edges()


## How well [param color] answers [param said] (from _colour_words, its
## accents off): 0 its number, 1 its LDraw name or its name in the language
## in use (PartWords: "rouge", "gris bleute clair"), 2 LEGO's, 3 a name
## beginning so, 4 every word in a name, 5 a number beginning so; -1 not at
## all.
static func _colour_rank(color: PartLibrary.BrickColor, said: String) -> int:
	if said.is_valid_int():
		if int(said) == color.code:
			return 0
		return 5 if str(color.code).begins_with(said) else -1
	var names: Array[String] = [_colour_words(color.name), _colour_words(color.lego_name),
		PartWords.plain(_colour_words(PartWords.colour(color.name, Language.current())))]
	if names[0] == said or names[2] == said:
		return 1
	if names[1] == said:
		return 2
	for name: String in names:
		if not name.is_empty() and name.begins_with(said):
			return 3
	for name: String in names:
		var every: bool = not name.is_empty()
		for word: String in said.split(" ", false):
			if not (" %s " % name).contains(" %s" % word):
				every = false
				break
		if every:
			return 4
	return -1


static func _in_any_group(color: PartLibrary.BrickColor) -> bool:
	for group: Array in GROUPS:
		if (group[1] as Array).has(color.drawn_as):
			var wanted: Variant = group[2]
			if wanted == null or bool(wanted) == color.is_transparent():
				return true
	return false


## Enter in the colour's name: the first that answers, in hand, as a click
## on its swatch takes it, and the palette back as it was with that one
## showing.
func _take_found_colour(text: String) -> void:
	var found: Array[PartLibrary.BrickColor] = colours_named(library, text)
	if found.is_empty():
		return
	var code: int = found[0].code
	_colour_find.text = ""
	_build_swatches()
	_on_colour(code)
	swatch_pressed.emit(code)


## The parts on the first tiles, in order: what a person reads off the top
## of the list (brickworksState.found, for tools/web/cad_task_flow.mjs).
func first_found(most: int = 6) -> PackedStringArray:
	var out := PackedStringArray()
	for n: int in mini(most, _display.size()):
		out.append(_display[n].id)
	return out


## The colour Enter in the colour's name would take, or -1.
## What the first [param most] tiles say, their names as they read, the
## lines run together.
func tile_names(most: int = 16) -> PackedStringArray:
	var out := PackedStringArray()
	for cell: Node in _grid.get_children():
		if out.size() >= most:
			break
		for label: Node in cell.find_children("*", "Label", true, false):
			out.append((label as Label).text.replace("\n", " "))
			break
	return out


func colour_first() -> int:
	return _found_first


## Shift-C: the colour's name, to be typed.
func focus_colour_find() -> void:
	if _colour_find == null:
		return
	_colour_find.grab_focus()
	_colour_find.select_all()


## The palette's window, and the rows of chips: sized by the column they
## are in, which only the window changes, so that nothing a person does
## while building moves them. The chips' window shows every shelf
## (_fit_shelves); the categories after them scroll.
##
## The palette is the whole of what it holds where that fits in
## PALETTE_SHARE of the column, and otherwise a scrolling window onto it.
## It was a fixed 168, and the colours a set is built in today run to
## about 195: the last group's title sat cut in half under the colour's
## name at the foot of the panel, on the first screen anyone sees. And on
## a phone held sideways that 168 and the rest of the panel took all of
## its height: the parts list was a sliver with no part in it.
##
## It was sized by the parts bin it sat in, and the bin by what was under
## it: at 1440 x 900 the parts grid had room for two rows (brickworks.diy,
## 2026-10-12).
func _fit_palette() -> void:
	if _palette == null or _palette_scroll == null:
		return
	var tall_column: float = column.size.y if column != null else size.y
	# Turned to short or back, laid out again after this layout (_lay_short).
	if _is_short() != short and not _short_due:
		_short_due = true
		_lay_short.call_deferred()
	_fit_chips()
	# Two rows of chips, or one in a column too short to spare them or a
	# short bin, and always as many as every shelf takes (_fit_shelves).
	# A finger's chips' window is as tall as the chips it shows, folded to
	# what its list has room for (_fold_chips).
	if by_finger:
		_fit_shelves()
		_fold_soon()
	elif _chip_tall > 0.0:
		var rows: int = maxi(2 if tall_column >= SHORT and not short else 1, _fit_shelves())
		_category_scroll.custom_minimum_size.y = _chip_tall * rows \
			+ float(_category_row.get_theme_constant("v_separation")) * (rows - 1)
	var wants: float = _palette.get_combined_minimum_size().y
	# The desktop's column keeps its room for parts: a row and a half of
	# colours, the rest a scroll or a search away, as a laptop's short column
	# had them. At 14% of a taller column they took two rows of parts, and
	# 1400 x 900 showed 30 (docs/APP_UX.md A10). A phone's and a tablet's
	# parts are a sheet of their own, and their colours keep theirs.
	# A height dragged for them (PanelStack) is theirs from then on: the
	# palette at its least, the section as tall as it was dragged.
	var sized: bool = column != null and column.has_method("is_sized") \
		and bool(column.call("is_sized", colours))
	var share: float = PALETTE_SHARE if by_finger and not sized else 0.0
	var tall: float = clampf(minf(wants, tall_column * share), PALETTE_FLOOR,
		maxf(wants, PALETTE_FLOOR))
	# A phone's drawer, its handles a fingertip each, can be too short for
	# its share as well as the tree and the properties at their least: the
	# colours are what gives, their foot never past the drawer's.
	if share > 0.0 and column != null and colours != null and colours.is_open() \
			and column.has_method("room_for"):
		var rest: float = colours.get_combined_minimum_size().y - _palette_scroll.custom_minimum_size.y
		tall = minf(tall, maxf(PALETTE_FLOOR, float(column.call("room_for", colours)) - rest))
	tall = roundf(tall)
	if absf(_palette_scroll.custom_minimum_size.y - tall) > 0.5:
		_palette_scroll.custom_minimum_size.y = tall


## The column the bin and the colours are sections of (Main): their sizes
## are the column's share, not the bin's.
var column: Control:
	set(to):
		column = to
		if column != null:
			column.resized.connect(_fit_palette)
			# The others folding or opening change the colours' room too.
			(column as Container).pre_sort_children.connect(_fit_palette)
			if column.has_signal("sized"):
				column.connect("sized", func(_section: Control) -> void: _fit_palette())
			_fit_palette.call_deferred()
## The colours: a section of the column of their own, under the model tree
## and the properties (Main), folding and sized as every section is
## (PanelStack.Fold).
var colours: PanelStack.Fold

## The bin's header on the desktop, as every section of a column wears
## (PanelStack.Head); null on a phone, whose parts are a sheet.
var section_head: PanelStack.Head
## All of the bin under its header's row, folded away with it.
var _folded_away: Control
var _unfolded: bool = true

## Folded to its header, or open again (PanelStack).
signal toggled(open: bool)


func is_open() -> bool:
	return _unfolded


## Folded to its header's row, the colours under it taking the column, or
## open again; kept for next time (ShellPrefs "bin_open").
func set_open(open: bool) -> void:
	if _folded_away == null:
		return
	_unfolded = open
	_folded_away.visible = open
	section_head.show_open(open)
	ShellPrefs.put("bin_open", open)
	toggled.emit(open)

## A phone's and a tablet's palette's share of their drawer's height.
const PALETTE_SHARE := 0.14
## A row and a half of colours and the title over them.
const PALETTE_FLOOR := 48.0
## A row of parts: a cell and the space under it.
const PARTS_LEAST := 88.0
## A column shorter than this shows one row of categories, not two.
const SHORT := 700.0
## The desktop bin's margin over its title and under its foot, and the gap
## between its rows (title, search, chips, parts, foot): the chips' and the
## tiles' own gap (_build).
const DESK_GAP := 4.0
var _chip_tall: float = 0.0


func _flow_of(colors: Array[PartLibrary.BrickColor]) -> FlowContainer:
	var flow := FlowContainer.new()
	flow.add_theme_constant_override("h_separation", 2)
	flow.add_theme_constant_override("v_separation", 2)
	for color: PartLibrary.BrickColor in colors:
		var swatch := Swatch.new(color)
		swatch.set_pressed_no_signal(color.code == _selected_color)
		var code: int = color.code
		swatch.pressed.connect(func() -> void:
			_on_colour(code)
			swatch_pressed.emit(code))
		_swatches[color.code] = swatch
		flow.add_child(swatch)
	return flow


func _in_group(color: PartLibrary.BrickColor, group: Array) -> bool:
	if color.code in NOT_A_COLOUR:
		return false
	if not (group[1] as Array).has(color.drawn_as):
		return false
	var wanted: Variant = group[2]
	return wanted == null or bool(wanted) == color.is_transparent()


## Whether the palette shows a colour: the short one, or the long one.
func _is_offered(code: int, everything: bool) -> bool:
	if library == null or not library.colors.has(code) or code in NOT_A_COLOUR:
		return false
	return everything or library.is_current(code)


## Greys first, white to black, then the rest round the colour wheel
## from red, light before dark within a hue: a colour is found by what
## it looks like, and its name is on the tooltip.
static func _in_palette_order(a: PartLibrary.BrickColor, b: PartLibrary.BrickColor) -> bool:
	var ka: Vector3 = _palette_key(a)
	var kb: Vector3 = _palette_key(b)
	if ka.x != kb.x:
		return ka.x < kb.x
	if ka.y != kb.y:
		return ka.y < kb.y
	return ka.z < kb.z


static func _palette_key(color: PartLibrary.BrickColor) -> Vector3:
	var lab: Vector3 = Mosaic._oklab(Color(color.rgb, 1.0))
	var chroma: float = Vector2(lab.y, lab.z).length()
	if chroma < 0.035:
		return Vector3(0.0, -lab.x, float(color.code))
	# In steps of twenty degrees from just before red, so one hue's light
	# and dark shades sit together.
	var hue: float = fposmod(rad_to_deg(atan2(lab.z, lab.y)) + 15.0, 360.0)
	return Vector3(1.0, floorf(hue / 20.0), -lab.x)


## [param again]: the parts listed again where only those made in the colour
## are shown; not by a search, which lists them itself.
func _on_colour(code: int, again: bool = true) -> void:
	var changed: bool = code != _selected_color
	_selected_color = code
	# A colour chosen elsewhere — the eyedropper on an old model — that
	# the short palette does not show opens the long one, or the palette
	# would say nothing is chosen. Here, where the choice changes, and
	# not on every rebuild, or "Current only" could never be pressed
	# while holding one.
	if not _swatches.has(code) and _is_offered(code, true):
		_all_colours.set_pressed_no_signal(true)
		_build_swatches()
	for lit: Dictionary in [_swatches, _part_swatches]:
		for key: int in lit:
			var swatch: Swatch = lit[key]
			if is_instance_valid(swatch):
				swatch.set_pressed_no_signal(key == code)
				swatch.queue_redraw()
	_say_colour()
	color_chosen.emit(code)
	# Only the parts made in it: other parts, listed again.
	if again and changed and _only_made.button_pressed and _category != TECHNIQUES:
		_search_soon(_search.text)
		return
	# Previews are per colour: every tile is pointed at the new one and keeps
	# the picture it has until that one is drawn. The grid was made again,
	# every tile blank for the seconds the pictures took (walk180 A3), and
	# scrolled back to its top.
	for cell: Node in _grid.get_children():
		var tile: Variant = cell.get_meta("tile") if cell.has_meta("tile") else null
		# A set's tile is its own part and colour.
		if not tile is ThumbTile or not str(cell.get_meta("key", "")).is_empty():
			continue
		var one: ThumbTile = tile
		one.sketch_colour = _sketch_colour()
		one.show_part(one.part_id, code, one.printed, true)
		var ready_now: ImageTexture = thumbnails.peek(one.part_id, code, one.printed) if thumbnails else null
		if ready_now:
			one.show_picture(ready_now, false)
	# The same tiles, so what is in sight is told again: they wait on new pictures.
	if _sight != null:
		_sight.forget()
	_techniques_seen = []


## How many lines the note under the palette always takes.
const NOTE_LINES := 2

## What is selected in the model, while a colour clicked paints it
## (Main._on_swatch_pressed): part id -> how many, colour -> how many.
## Empty when nothing is, or when the colour is for what goes down next.
var _chosen_parts: Dictionary = {}
var _chosen_colours: Dictionary = {}


## Say what is selected under the palette, not the part in hand: with a
## brick selected the note described the part in hand and its colours,
## while a click on a colour painted the brick (brickworks.diy, 2026-10-12).
func show_selection(parts: PackedStringArray, colours: PackedInt32Array) -> void:
	var by_part: Dictionary = {}
	var by_colour: Dictionary = {}
	for part: String in parts:
		by_part[part] = int(by_part.get(part, 0)) + 1
	for code: int in colours:
		by_colour[code] = int(by_colour.get(code, 0)) + 1
	show_counts(by_part, by_colour)


## [method show_selection] counted already: part number -> how many, and
## colour code -> how many (SelectionFacts' kinds and colours). Kept as they
## are, never changed here.
func show_counts(by_part: Dictionary, by_colour: Dictionary) -> void:
	if by_part == _chosen_parts and by_colour == _chosen_colours:
		return
	_chosen_parts = by_part
	_chosen_colours = by_colour
	_mark_swatches()
	if _likeness == null and not by_part.is_empty() and library != null:
		_likeness = PartLike.new(library)
		# Not in the frame of the click that selected (perfselect): its first
		# 4 ms were on 10030-1's first click, from the frame after the next.
		_like_from = Engine.get_process_frames() + 2
		set_process(true)
	# Fits answers for what is selected now. Nothing selected leaves it on
	# what it was about: a part taken from its list deselects.
	if _category == FITS and not by_part.is_empty():
		_fits_of = _fits_subject()
		_search_soon(_search.text)
	# So does Like this, but for the parts just swapped in from its list: the
	# list stays as it was under the pointer, for the next try.
	if _category == LIKE and not by_part.is_empty():
		var subject: String = _like_subject()
		if subject != _like_of and subject != _swapped_in:
			_like_of = subject
			_swapped_in = ""
			_search_soon(_search.text)


## The part the note and the dots are about: the selected one, all of one
## part; none, when the selection is of several; or the part in hand.
func _subject() -> PartLibrary.PartInfo:
	if _chosen_parts.is_empty():
		return library.parts.get(_selected_part)
	if _chosen_parts.size() == 1:
		return library.parts.get(str(_chosen_parts.keys()[0]))
	return null


## Which colours the part in hand was really made in: those carry a dot.
## A colour it was never made in is dimmed, not hidden — a builder may
## want it anyway — and only where the part's list is complete, which
## for every one of the forty most used parts it is not (some of their
## colours have no LDraw counterpart), so the dot is what mostly shows.
func _mark_swatches() -> void:
	if library == null:
		return
	# Out of sight (under the studio's frame the bin's palette is put away,
	# the parts browser's colours the ones a person sees): marked when it
	# comes into sight, not at every click. Its 90 swatches' dots and
	# tooltips and the note under them were 2.4 to 8.4 ms of each click on
	# a part, on a palette nobody could see (clickfast, reds17).
	if _palette != null and not _palette.is_visible_in_tree():
		_marks_owed = true
		return
	_marks_owed = false
	var info: PartLibrary.PartInfo = _subject()
	# In sight with another part, or its sets just come: its own colours
	# listed first again (made only while seen: a selection's every change
	# came here, and the palette is out of sight under the frame).
	if _palette != null and _palette.is_visible_in_tree() and _colour_find.text.strip_edges().is_empty() \
			and _part_key(info) != _built_for:
		_build_swatches()
		return
	# A part's sets in each colour come a file at a time on the web: the
	# tooltips are said again when its file is in.
	if not library.colour_sets_came.is_connected(_mark_swatches):
		library.colour_sets_came.connect(_mark_swatches)
	for code: int in _swatches:
		var swatch: Swatch = _swatches[code]
		var made: int = 0
		var sets: int = library.sets_in_colour(info.id, code) if info != null else -1
		if info != null and info.availability_known():
			if info.colors.has(code):
				made = 1
			elif info.never_made_in(code):
				made = -1
		# A set that has it is the proof the join lacked: 7049b's black is
		# in 108 sets, and its colour list said it was never made in it. A
		# rubber colour reads its plain one's sets, and is then no more than
		# not never made, as for a part whose list has the plain colour.
		if made < 0 and sets > 0:
			made = 1 if swatch.color.plain_code == code else 0
		if swatch.made_in != made:
			swatch.made_in = made
			swatch.queue_redraw()
		swatch.tooltip_text = _swatch_tip(swatch.color, info, made, sets)
		swatch.accessibility_description = swatch.tooltip_text.trim_prefix(swatch.color.name) \
			.strip_edges()
	_say_colour()


## [param sets]: in how many sets the part comes in the colour
## (PartLibrary.sets_in_colour), said after "comes in it", and three or
## fewer as rare in it (rarity). None said for 0, which is silence, or -1,
## still to come.
func _swatch_tip(color: PartLibrary.BrickColor, info: PartLibrary.PartInfo,
		made: int, sets: int = -1) -> String:
	return PartsBin.swatch_tip(library, color, info, made, sets)


## [method _swatch_tip] of [param from]'s colours, for the parts browser's
## part in hand (PartsDock) as for the bin's grid: one wording.
static func swatch_tip(from: PartLibrary, color: PartLibrary.BrickColor, info: PartLibrary.PartInfo,
		made: int, sets: int = -1) -> String:
	# The colour's one name (PartWords.colour_shown), never its LDraw number
	# beside it: "Dark Grey (8)" here was "Dark Grey" everywhere else.
	var tip: String = "%s, %s" % [PartWords.colour_shown(color), color.finish_name()]
	if not from.is_current(color.code) and from.recent_since > 0:
		if from.colour_use(color.code).y > 0:
			tip += "\nnot in a set since %d" % from.recent_since
		else:
			tip += "\nin no set inventory"
	if info != null:
		if sets > PartLibrary.RARE_IN:
			tip += "\n%s comes in it, in %s sets" % [info.id, Working.comma(sets)]
		elif sets == 1:
			tip += "\n%s comes in it, in 1 set: rare in this colour" % info.id
		elif sets > 0:
			tip += "\n%s comes in it, in %d sets: rare in this colour" % [info.id, sets]
		elif made > 0:
			tip += "\n%s comes in it" % info.id
		elif made < 0:
			tip += "\n%s was never made in it" % info.id
	return tip


## The colour in hand, in words, under the palette.
func _say_colour() -> void:
	if _colour_note == null or library == null:
		return
	var text: String = ""
	var info: PartLibrary.PartInfo = _subject()
	if not _chosen_parts.is_empty():
		var count: int = 0
		for part: String in _chosen_parts:
			count += int(_chosen_parts[part])
		var what: String = "%d parts" % count
		if info != null:
			what = PartWords.shown(info.name, info.id) if count == 1 \
				else "%d × %s" % [count, PartWords.shown(info.name, info.id)]
		var colour: String = " in %d colours" % _chosen_colours.size()
		if _chosen_colours.size() == 1:
			colour = " in " + library.color(int(_chosen_colours.keys()[0])).name
		text = "%s%s, selected: a colour clicked paints %s" % [what, colour,
			"it" if count == 1 else "them"]
		if info != null and info.availability_known():
			text += ". A dot marks the %s it comes in" % Counted.of(_dotted(info), "colour")
	else:
		var color: PartLibrary.BrickColor = library.color(_selected_color)
		text = "%s, %s" % [color.name, color.finish_name()]
		if info != null and info.availability_known():
			text += ". A dot marks the %s %s comes in" % [Counted.of(_dotted(info), "colour"),
				info.id]
			if not info.colors_partial:
				text += "; it was made in no other"
	_colour_note.text = text
	_colour_note.tooltip_text = text
	var in_hand: PartLibrary.BrickColor = library.color(_selected_color)
	colours.say_state(in_hand.name, in_hand.rgb)
	_only_made.tooltip_text = ("Only parts made in %s, as set inventories have them: the bin "
		+ "lists no other while this is ticked") % library.color(_selected_color).name


## How many colours a dot marks for [param info]: its colour list's, and
## each a set has that the list says it was never made in, as
## _mark_swatches dots it (7049b's Black, in 108 sets). A rubber colour is
## counted as its plain one, so a tyre's Black is not counted twice.
func _dotted(info: PartLibrary.PartInfo) -> int:
	var count: int = info.colors.size()
	for code: int in library.colors:
		if (library.colors[code] as PartLibrary.BrickColor).plain_code == code \
				and info.never_made_in(code) and library.sets_in_colour(info.id, code) > 0:
			count += 1
	return count


## One colour in the palette, drawn as what it is: see-through over a
## check, chrome and metal with a highlight across them, glitter and
## speckle with their flecks. A flat square of the body colour made
## chrome silver and light grey the same swatch.
class Swatch extends Button:
	const SIZE := 17
	var color: PartLibrary.BrickColor
	## 1 the part in hand was made in this colour, -1 it is known never
	## to have been, 0 nobody knows.
	var made_in: int = 0

	func _init(of: PartLibrary.BrickColor) -> void:
		color = of
		custom_minimum_size = Vector2(SIZE, SIZE)
		toggle_mode = true
		FocusGuard.by_keyboard(self)
		var nothing := StyleBoxEmpty.new()
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, nothing)
		add_theme_stylebox_override("focus", FocusGuard.ring(2))
		set_meta("code", of.code)
		# Its name, as a screen reader says it; the rest of its tooltip
		# (PartsBin._swatch_tip) is its description.
		accessibility_name = of.name

	# Filled rectangles and nothing else. A polygon, a circle or a line
	# between them breaks the 2D batch, and 84 swatches drawn that way cost
	# 149 draw calls a frame — two to four milliseconds measured on a
	# 200,000-brick model, more than the finishes themselves cost in 3D.
	func _draw() -> void:
		var box := Rect2(Vector2.ONE, size - Vector2(2, 2))
		var corner: Vector2 = box.position
		var across: Vector2 = box.size
		# Drawn as what it is (ColourFace): one face for every colour grid.
		ColourFace.paint(self, color, box)
		if made_in > 0:
			# The part in hand comes in it: a dot in the corner, ringed so
			# it shows on white as well as on black.
			var spot: Vector2 = corner + across - Vector2(5, 5)
			draw_rect(Rect2(spot, Vector2(5, 5)), Color(0, 0, 0, 0.7))
			draw_rect(Rect2(spot + Vector2.ONE, Vector2(3, 3)), Color(1, 1, 1, 0.95))
		elif made_in < 0:
			# Never made in it: dimmed.
			draw_rect(box, Color(0.11, 0.12, 0.14, 0.6))
		# The theme's roles, so a chosen one reads on the light theme as on the
		# dark: its outline the strong line (a white one stands on white, a
		# black one on black), the chosen one ringed in the accent with the
		# panel between ring and face, as the inspector's and the target's.
		var dark: bool = BwTheme.dark
		if button_pressed:
			_frame(Rect2(Vector2.ZERO, size), 2.0, BwTokens.colour("accent_edge", dark))
			_frame(Rect2(Vector2(2, 2), size - Vector2(4, 4)), 1.0, BwTokens.colour("panel", dark))
		elif is_hovered():
			_frame(Rect2(Vector2.ZERO, size), 1.0, BwTokens.colour("ink_soft", dark))
		else:
			_frame(Rect2(Vector2.ZERO, size), 1.0, BwTokens.colour("line_strong", dark))

	## An outline as four filled strips, for the same reason.
	func _frame(area: Rect2, width: float, tint: Color) -> void:
		draw_rect(Rect2(area.position, Vector2(area.size.x, width)), tint)
		draw_rect(Rect2(area.position + Vector2(0, area.size.y - width), Vector2(area.size.x, width)), tint)
		draw_rect(Rect2(area.position + Vector2(0, width), Vector2(width, area.size.y - 2 * width)), tint)
		draw_rect(Rect2(area.position + Vector2(area.size.x - width, width),
			Vector2(width, area.size.y - 2 * width)), tint)


## Where a browser test finds the bin's own button.
## The tile of [param part_id] scrolled into sight and returned, or null
## where the list shown has none: Build your first model rings it on a
## phone's Parts sheet (FirstBuild).
func show_part(part_id: String) -> Control:
	for child: Node in _grid.get_children():
		if str(child.get_meta("part", "")) == part_id and (child as Control).visible:
			_scroll.ensure_control_visible(child as Control)
			return child as Control
	return null


func controls_by_name() -> Dictionary:
	var named: Dictionary = {"parts list": _scroll}
	# The search and the first part it found: how a browser check takes a
	# part by its number, as a person does (tools/web/assembly_flow.mjs).
	named["part search"] = _search
	named["photo search"] = _photo_button
	# Its question before the first photo, and the Techniques tab and its
	# rows by name (tools/web/bin_flow.mjs).
	if _telling != null:
		named["photo choose"] = _telling.primary_button()
	for child: Node in _category_row.get_children():
		if str(child.get_meta("category", "")) == TECHNIQUES:
			named["techniques"] = child
		elif str(child.get_meta("category", "")) == "All":
			named["all parts"] = child
		elif str(child.get_meta("category", "")) == NEW:
			named["new parts"] = child
	for child: Node in _grid.get_children():
		if child.has_meta("technique"):
			named["technique " + str(child.get_meta("technique"))] = child
	# The first tiles' pictures, by place, and how big: what a browser check
	# reads each tile's square of the window by (tools/web/bin_tiles_flow.mjs).
	for n: int in mini(_grid.get_child_count(), 16):
		var cell: Node = _grid.get_child(n)
		if cell.has_meta("tile"):
			named["tile picture %d" % (n + 1)] = cell.get_meta("tile")
	named.merge(_palette_controls())
	named["colour find"] = _colour_find
	named["all colours"] = _all_colours
	named["only made in it"] = _only_made
	named["prints"] = _prints
	named["list"] = _list
	named["palette"] = _palette_scroll
	if _grid.get_child_count() > 0:
		named["first part"] = _grid.get_child(0)
	# The first tile's count of what is folded under it (_fold_badge); a
	# tile keeps one hidden while its part has none (_bind_tile).
	for child: Node in _grid.get_children():
		for inner: Node in child.get_children():
			if inner is Button and (inner as Button).visible:
				named["first fold"] = inner
				break
		if named.has("first fold"):
			break
	named["set words"] = _set_words
	named["set count"] = _set_count
	named["set build"] = _set_go
	named["all parts back"] = _set_back
	for button: Node in _set_models.get_children():
		if button.has_meta("file"):
			named["booklet " + str(button.get_meta("file")).get_basename()] = button
	named["step back"] = _step_back
	named["step on"] = _step_on
	named["step words"] = _step_words
	named["step stop"] = _step_stop
	if _make_button != null:
		named["make part"] = _make_button
	if _print_button != null:
		named["print part"] = _print_button
		named["stickers"] = _stickers_button
	return named


## Show one category's parts, as its button would.
## A part just made (Custom, My prints) is in no set: the bin goes back to
## the whole library to show it.
func show_category(name: String) -> void:
	_list_now()
	if _categories.has(name):
		if _set_bin != null:
			_drop_set()
		_on_category(name)


## Within a set's parts, a category and a search pick among them.
func _on_category(name: String) -> void:
	if name == FITS:
		_fits_of = _fits_subject()
	if name == LIKE:
		_like_of = _like_subject()
		_swapped_in = ""
	_words_for(name)
	# Palettes, chosen, lists them, whichever was open (palettes).
	if name == PALETTES:
		_shelf_open = ""
	_category = name
	_show_shelf_line()
	for child: Node in _category_row.get_children():
		var button: Button = child
		button.button_pressed = str(button.get_meta("category", "")) == name
	# A shelf or category chosen folds the rest again, the one chosen shown.
	_more_open = false
	_fold_chips()
	_search_soon(_search.text)


## Like this and Fits are about a part, not the last search: each, chosen,
## starts from no words, and what was typed for the rest of the bin is kept
## and put back when it is left. Words typed while in one narrow it. A 2 x 4
## brick's Like this after "1x4 brick" listed only bricks and no plate in its
## first twelve (APP_UX4 likewords). Before [param name] is the category.
func _words_for(name: String) -> void:
	var was: bool = _category in ABOUT_A_PART
	if name in ABOUT_A_PART and name != _category:
		if not was:
			_typed_before = _search.text
		_search.text = ""
	elif was and not name in ABOUT_A_PART:
		_search.text = _typed_before
		_search.caret_column = _search.text.length()
		_typed_before = ""
	_show_search_hint(name)


## What the search's empty box says typing in it does, in [param category].
func _search_hint(category: String) -> String:
	return _search_hints(category)[0]


## The search's hints for [param category], the fullest first and each
## after it shorter, the last a word: what fits the search's width is said
## (_show_search_hint).
func _search_hints(category: String) -> PackedStringArray:
	if category == PALETTES:
		return PackedStringArray(["Narrow your palettes…", "Narrow…"])
	if category in ABOUT_A_PART or category == NEW:
		return PackedStringArray(["Narrow these parts…", "Narrow…"])
	if _offerable > 0:
		return PackedStringArray(["Search %s parts…" % _comma(_offerable), "Search parts…", "Search…"])
	return PackedStringArray(["Search parts…", "Search…"])


## The search's hint for the shelf shown, whole in the search's width, in
## the language shown: the fullest that fits, else the shortest. Beside
## the chips on a phone on its side the search is half its row, and the
## count's hint was cut at "Search 28,548 p" (sizes_probe, 844 x 390).
## [param category] the shelf about to be shown, else the one shown.
func _show_search_hint(category: String = "") -> void:
	if _search == null:
		return
	var hints: PackedStringArray = _search_hints(category if not category.is_empty() else _category)
	var said: String = hints[hints.size() - 1]
	var font: Font = _search.get_theme_font("font")
	var font_size: int = _search.get_theme_font_size("font_size")
	var room: float = _search.size.x - _search.get_theme_stylebox("normal").get_minimum_size().x
	for hint: String in hints:
		# Not laid out yet: the fullest, fitted once it has a width.
		if room <= 0.0 or font == null or font.get_string_size(_search.atr(hint),
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= room:
			said = hint
			break
	if _search.placeholder_text != said:
		_search.placeholder_text = said


## The shelves about a part, which start from no words (_words_for), and what
## was typed for the rest of the bin meanwhile.
const ABOUT_A_PART: Array[String] = [FITS, LIKE, PALETTES]
var _typed_before: String = ""


func _on_search_typed(text: String) -> void:
	# Debounced: a held key would otherwise scan the library per character.
	# A first key after a pause is answered at once, and the keys that follow
	# it quickly once they stop.
	var now: int = Time.get_ticks_msec()
	var quiet: bool = not _pending and now - _search_at >= SEARCH_DEBOUNCE
	_search_at = now
	if quiet:
		_search_soon(text)
	else:
		_pending = true
		set_process(true)


## Another language chosen: each tile's name said in it and fitted again
## (said_name), and what is typed searched in it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_list_if_seen()
		_first_shown()
	# The tiles put by, out of the window, go with the bin, and a search on a
	# worker is waited for: it marks the parts.
	if what == NOTIFICATION_PREDELETE:
		if _seeking >= 0:
			WorkerTasks.collect(_seeking)
			if library != null:
				library.end_reading(_seeking)
			_seeking = -1
		# Untyped until checked: a tile may have gone with its grid.
		for item: Variant in _put_by:
			if is_instance_valid(item):
				(item as Button).free()
		_put_by.clear()
		return
	if what != NOTIFICATION_TRANSLATION_CHANGED or _grid == null or _search == null or library == null:
		return
	# The chips' words are as wide as the language says them (_fit_shelves).
	_chip_widths.clear()
	_chip_wholes.clear()
	_fit_palette.call_deferred()
	# The search's hint whole in its width in this language too.
	(func() -> void: _show_search_hint()).call_deferred()
	for cell: Node in _grid.get_children():
		if not cell.has_meta("name_label") or not library.parts.has(str(cell.get_meta("part", ""))):
			continue
		var label: Label = cell.get_meta("name_label")
		label.set_meta("name", said_name(library.parts[str(cell.get_meta("part"))]))
		_fit_name(label, _name_width(label))
	_tell_apart()
	if not _search.text.strip_edges().is_empty():
		_search_soon(_search.text)


func _process(_delta: float) -> void:
	# A search made on a worker (_seek), listed in the first frame after it is done.
	if _seeking >= 0 and WorkerThreadPool.is_task_completed(_seeking):
		_settle_seek()
	if _pending and Time.get_ticks_msec() - _search_at >= SEARCH_DEBOUNCE:
		_pending = false
		_search_soon(_search.text)
	# A search asked for before the search's index was made, run once it is,
	# and the index asked for until then: a part made in the app lets it go.
	if _waiting and library != null:
		if library.search_ready():
			_search_soon(_search.text)
		else:
			library.prepare_search(true)
	if _likeness != null and not _likeness.ready() \
			and (_like_waiting or Engine.get_process_frames() >= _like_from) \
			and _likeness.read_some(LIKE_WAIT_MS if _like_waiting else LIKE_READ_MS) \
			and _like_waiting:
		_like_waiting = false
		_search_soon(_search.text)

	# Building from a set: the model changed, so the counts are worked out
	# again from it, a tenth of a second apart at most while it goes on.
	if _set_bin != null and builder != null and builder.world != null \
			and builder.world.revision != _counted_at \
			and Time.get_ticks_msec() - _counted_msec >= RECOUNT_MSEC:
		_recount()

	# The rest of a list's first page, a frame after the tiles in sight.
	if _coming > 0 and Engine.get_process_frames() != _coming_at:
		_show_coming()

	# A list filled since the last frame has the tiles it wants (_first_page),
	# laid out by the next, which grows it and tells what is in sight.
	if _just_filled:
		_just_filled = false
		return

	# Grow the grid as it is scrolled. Checking here rather than on a
	# scroll signal covers the case where the window is resized and the
	# existing page no longer fills it.
	# Only while the grid is seen: laid out hidden (a desktop started in
	# Simple, its column put away) the bar kept saying "near the end", and a
	# page a frame made a tile for every one of 10,240 parts (simplereview F3).
	# Nor while the tiles are held for the sheet's first frame (_first_shown):
	# the search and chips alone were "near the end", and the first open made
	# a second page, 12 ms then and 64 tiles laid out in the next frame.
	if _shown < _display.size() and _scroll != null and _scroll.is_visible_in_tree() \
			and _grid.is_visible_in_tree():
		var bar: VScrollBar = _scroll.get_v_scroll_bar()
		if bar.max_value > 0.0 and bar.max_value - bar.value - bar.page < MORE_ROOM:
			# A page a frame at most, so no one frame makes them all.
			_show_more(FIRST_PAGE)

	# And say what is in sight, for the same reason: a scroll, a resize,
	# a page added and the dock folding all change it, and only the last
	# has a signal.
	_watch_palettes()
	if thumbnails != null and (_category == TECHNIQUES or _category == PALETTES):
		var count: int = _grid.get_child_count()
		var now: Array = [_scroll.scroll_vertical, _scroll.size, _grid.size, count,
			_grid.get_child(0).get_instance_id() if count > 0 else 0]
		if now != _techniques_seen:
			_techniques_seen = now
			thumbnails.watch(self, _technique_tiles())
	elif thumbnails != null and _sight != null and _sight.changed():
		thumbnails.watch(self, _sight.tiles())
	# At rest, asleep (Wake): no search on a worker, typed or waiting for its
	# index, the likenesses read, the counts of the model as it stands and
	# the first page whole. A key, a scroll, an edit and a drawn frame (a
	# page grown, the dock folded) wake it.
	if _seeking < 0 and not _pending and not _waiting and (_likeness == null or _likeness.ready()) \
			and _coming <= 0 and (_set_bin == null or builder == null or builder.world == null
				or builder.world.revision == _counted_at):
		Wake.rest(self)


## [param query] searched for a person's act (a key, a category, a toggle): at
## once when the search's index is made or none is needed, else as soon as it
## is (_process), the window drawing meanwhile and the list as it was. Asked
## for at once, a first key typed while the index was being made held its
## frame for all of it: 1.8 s at a load past the box's cores, 2.9 to 4.5 s in
## watched_frames_probe (bin_first_probe, 2026-11-05).
func _search_soon(query: String) -> void:
	_list_now()
	if library != null and not query.strip_edges().is_empty() and _set_bin == null \
			and _category != TECHNIQUES and _category != PALETTES and not library.search_ready():
		_waiting = true
		set_process(true)
		library.prepare_search(true)
		return
	if _seeks(query):
		_seek(query)
		return
	_run_search(query)


## A search asked for before the search's index was made (_search_soon).
var _waiting: bool = false


## Whether [param query] is searched on a worker (_seek): words typed, in
## the catalogue or a category of it, where there are threads.
func _seeks(query: String) -> bool:
	return library != null and _set_bin == null and not OS.has_feature("nothreads") \
		and not query.strip_edges().is_empty() \
		and not _category in [TECHNIQUES, RECENT, FAVOURITES, PALETTES, FITS, LIKE, NEW]


## [param query] searched on a worker, the window drawing meanwhile and the
## list as it was, and listed in the first frame after it is done (_process):
## what _find, _kept and _fold work out, with nothing of the bin's read or
## written off the main thread but the parts' marks (listed_in), which the bin
## reads only once the search is done (_settle_seek). On the frame, a key's
## search held it 25 to 105 ms, a first letter's 15,000 parts ranked and
## folded (bintiles, 2026-11-05). One at a time: a key typed meanwhile is
## searched when it is done, and the list it found not shown.
func _seek(query: String) -> void:
	if _seeking >= 0:
		_seek_next = query
		return
	_waiting = false
	_offer_typed(query)
	_guesses.clear()
	_listing_set = false
	_take_element(query)
	# A version of the library (begin_reading), which the search on the worker
	# reads: a part made meanwhile changes copies, and waits for nothing.
	var from: PartLibrary = library.begin_reading()
	var asked: String = query.strip_edges()
	var needles: PackedStringArray = PartLibrary.in_ldraw_words(asked).split(" ", false)
	var wanted: String = _category.to_lower()
	var spoken: Dictionary = PartWords.spoken(Language.current())
	var plain: bool = not _prints.button_pressed
	var made: bool = _only_made.button_pressed
	var colour: int = _selected_color
	var folds: bool = _folds_listed(query)
	# The sketches of its first page, worked out with it, in the square a tile
	# has and the colour in hand: as each tile was drawn, 5 to 10 ms of the
	# key's frame.
	var square: Rect2 = _sketch_square()
	var shown: Color = _sketch_colour(colour)
	# And its first page's names, told apart and fitted as _tell_apart will
	# ask for them, at the width and in the font a tile's name has: fitted as
	# they were bound, 3 to 9 ms of the key's frame.
	var naming: Array = _naming()
	var page: int = _first_page(FIRST_PAGE + 1)
	# The first search of a run made here, as the engine wants of GDScript run
	# on two threads at once (WorkerTasks.first_here): one for a word a few
	# parts have, each step of it run once, where the key's own held its frame
	# 75 to 105 ms. Marked as a listing of its own.
	var warm: int = _listing + 1
	_listing += 2
	WorkerTasks.first_here("search the parts bin", func() -> void:
		var few: Array[PartLibrary.PartInfo] = PartsBin._searched(from, FIRST_WORD,
			PackedStringArray([FIRST_WORD]), "all", spoken, warm)
		var shown_few: Array = PartsBin._folding(PartsBin._kept_of(few, true, true, colour), few, warm,
			warm, true, {})
		PartsBin._sketched(shown_few[0], square, shown)
		PartsBin._named_ahead(shown_few[0], (shown_few[0] as Array).size(), naming))
	# The marks _find and then _fold give the parts listed.
	var listing: int = _listing + 1
	_listing += 2
	var out: Array = []
	_seek_out = out
	# Of the class, not the bin: nothing of it is read on the worker.
	set_process(true)
	_seeking = WorkerTasks.add(func() -> void:
		var found: Array[PartLibrary.PartInfo] = PartsBin._searched(from, asked, needles, wanted,
			spoken, listing)
		var results: Array[PartLibrary.PartInfo] = PartsBin._kept_of(found, plain, made, colour)
		var folded: Array = PartsBin._folding(results, found, listing, listing, folds, {})
		var display: Array[PartLibrary.PartInfo] = folded[0]
		out.append_array([found, listing, results, folded,
			PartsBin._sketched(display, square, shown), square, shown,
			PartsBin._named_ahead(display, display.size() if display.size() <= FIRST_PAGE
				else mini(display.size(), page), naming)]), false,
		"search the parts bin")
	library.reading_in(_seeking)


## What the first search of a run asks here (_seek): a word few parts have.
const FIRST_WORD := "macaroni"


## The square a tile draws its picture in, as a tile kept has it laid out;
## none before one is.
func _sketch_square() -> Rect2:
	var made: Control = _grid.get_child(0) if _grid.get_child_count() > 0 \
		else _put_by.back() if not _put_by.is_empty() else null
	var image: ThumbTile = made.get_meta("tile") if made != null and made.has_meta("tile") else null
	return ThumbTile.square_of(image.size) if image != null else Rect2()


## The sketches of the first tiles of [param display] (PartSketch.plan), in
## [param square] in [param colour], by part number: of nothing but what it
## is given, as a search on a worker asks (_seek).
static func _sketched(display: Array[PartLibrary.PartInfo], square: Rect2, colour: Color) -> Dictionary:
	var plans: Dictionary = {}
	if not square.has_area():
		return plans
	var kept: Dictionary = {}
	for n: int in mini(display.size(), FIRST_PAGE * 2):
		plans[display[n].id] = PartSketch.plan(square, display[n], colour, kept)
	return plans


## What a tile's name is fitted with (_name_text), as a tile kept has it laid
## out: [its font, its size, its width, its lines]; none before one is.
func _naming() -> Array:
	var made: Control = _grid.get_child(0) if _grid.get_child_count() > 0 \
		else _put_by.back() if not _put_by.is_empty() else null
	var label: Label = made.get_meta("name_label") if made != null and made.has_meta("name_label") \
		else null
	if label == null or label.size.x <= 1.0 or label.has_meta("lines"):
		return []
	return [label.get_theme_font("font"), label.get_theme_font_size("font_size"), label.size.x,
		NAME_LINES]


## The first [param count] names of [param display] fitted as _tell_apart
## fits them with [param naming] (_naming), by what _name_text asks: told
## apart from each other, and those still alike with their numbers. Of
## nothing but what it is given, as a search on a worker asks (_seek), each
## measured on a line of its own (TextLine) as Font.get_string_size measures
## it, and not through the font's own, which the window's thread uses.
static func _named_ahead(display: Array, count: int, naming: Array) -> Dictionary:
	var fits: Dictionary = {}
	if naming.is_empty() or count <= 0:
		return fits
	var font: Font = naming[0]
	var size: int = naming[1]
	var width: float = naming[2]
	var lines: int = naming[3]
	var wide: Callable = func(text: String) -> float:
		var line := TextLine.new()
		line.add_string(text, font, size)
		return line.get_size().x
	var names := PackedStringArray()
	var numbers := PackedStringArray()
	var words: Array[PackedStringArray] = []
	for n: int in count:
		var info: PartLibrary.PartInfo = display[n]
		var name: String = said_name(info)
		names.append(name)
		numbers.append(info.id)
		words.append(name.split(" ", false))
	var from: PackedInt32Array = _parting(words)
	var alone := PackedStringArray()
	var alike: Dictionary = {}
	for n: int in count:
		var text: String = fit_lines(names[n], "", font, size, width, lines, from[n], wide)
		fits[_fit_key(names[n], "", width, lines, from[n], size, font)] = text
		alone.append(text)
		alike[text] = int(alike.get(text, 0)) + 1
	for n: int in count:
		if int(alike[alone[n]]) > 1:
			var after: String = " " + numbers[n]
			fits[_fit_key(names[n], after, width, lines, from[n], size, font)] = fit_lines(names[n],
				after, font, size, width, lines, from[n], wide)
	return fits


## The sketches a search on a worker worked out (_sketched), for the tiles
## its list is shown with, and the square and colour they were worked out in.
var _plans: Dictionary = {}
var _planned_in: Rect2 = Rect2()
var _planned_colour: Color = Color()

## The search on a worker (_seek): its task, what it found, and the query
## asked since, searched once it is done.
var _seeking: int = -1
var _seek_out: Array = []
var _seek_next: Variant = null


## The search on a worker (_seek) waited for, and listed with [param listed];
## not when a key was typed since, whose search starts instead.
func _settle_seek(listed: bool = true) -> void:
	if _seeking < 0:
		return
	WorkerTasks.collect(_seeking)
	library.end_reading(_seeking)
	_seeking = -1
	var out: Array = _seek_out
	var next: Variant = _seek_next
	_seek_out = []
	_seek_next = null
	if not listed:
		return
	if next != null:
		_search_soon(str(next))
		return
	_list_sought(out)


## What a search on a worker found (_seek), listed: its parts marked, those
## kept, and how they fold.
func _list_sought(out: Array) -> void:
	_set_aside = 0
	_listed = out[0]
	_listed_as = int(out[1])
	_results = out[2]
	_plans = out[4]
	_planned_in = out[5]
	_planned_colour = out[6]
	var fits: Dictionary = out[7]
	if _fitted.size() + fits.size() > FITTED_MOST:
		_fitted.clear()
	_fitted.merge(fits, true)
	_list_results(out[3])
	# Those of tiles still to come in are drawn with them (_show_coming).
	if _coming <= 0:
		_plans = {}


## What [param query] asks, listed now: the search's index made here if it is
## not yet (PartLibrary._finder), as a probe or a call that reads the list
## at once wants. A person's acts ask through _search_soon.
func _run_search(query: String) -> void:
	if library == null:
		return
	_list_now()
	_waiting = false
	# Asked again before the one on a worker is done: that one is not shown.
	_settle_seek(false)
	_offer_typed(query)
	_guesses.clear()
	if _category == TECHNIQUES:
		_listing_set = false
		_results = []
		_fill_techniques(query.strip_edges())
		return
	# A palette is the person's own, set or none (palettes).
	if _category == PALETTES:
		_listing_set = false
		_results = []
		_fill_palettes(query.strip_edges())
		return
	# Building from a set: what is typed and the category chosen pick among
	# its parts, and the bin asking again by itself (its catalogue arriving
	# on the web, a shelf's count) keeps them.
	if _set_bin != null:
		_list_set(query.strip_edges())
		return
	_listing_set = false
	_take_element(query)
	_results = _kept(_find(query.strip_edges(), _category))
	_list_results()


## An element number, as a booklet prints it, is a part in a colour: the
## colour is taken in hand, so its tile is drawn and placed in it. First, so
## the parts made in it are the ones listed.
func _take_element(query: String) -> void:
	var element: Array = library.part_of_element(query)
	if not element.is_empty() and int(element[1]) != _selected_color \
			and library.colors.has(int(element[1])):
		_on_colour(int(element[1]), false)


## The results listed (_results), from their first tile; with [param folded]
## worked out already (_folding), as a search on a worker does.
func _list_results(folded: Array = []) -> void:
	_guesses.clear()
	_open.clear()
	# A printed part's own prints open under its plain part: what a print is
	# swapped for is most often another print.
	var subject: PartLibrary.PartInfo = library.parts.get(_like_of) \
		if _category == LIKE else null
	if subject != null and subject.folds_under() != null:
		_open[subject.folds_under().id] = true
	_fill_grid(folded)


## The set's parts, a tile each part and colour in the set's order, those
## that answer what is typed and the category chosen.
func _list_set(query: String) -> void:
	var needles: PackedStringArray = PartLibrary.in_ldraw_words(query).split(" ", false)
	var asked: Array = _asked(needles)
	var among: Dictionary = {}
	var shelf: bool = _category in [RECENT, FAVOURITES, FITS, LIKE, NEW]
	if shelf:
		for info: PartLibrary.PartInfo in _find(query, _category):
			among[info.id] = true
	_results = []
	_result_keys = PackedStringArray()
	# The booklet's step first, as the step shows its parts; then the rest.
	var keys: PackedStringArray = _step_keys.duplicate()
	var first: Dictionary = {}
	for key: String in _step_keys:
		first[key] = true
	for key: String in _set_bin.order:
		if not first.has(key):
			keys.append(key)
	for key: String in keys:
		var info: PartLibrary.PartInfo = library.parts.get(Collection.part_of(key))
		if info == null:
			continue
		if shelf and not among.has(info.id):
			continue
		if not shelf and _category != "All" and info.category != _category:
			continue
		if not shelf and not _answers(info, asked):
			continue
		# A set's tile is a part in its colour: in the colour in hand, or not.
		if _only_made.button_pressed and Collection.colour_of(key) != _selected_color:
			continue
		if not _prints.button_pressed and info.decor() != 0:
			continue
		_results.append(info)
		_result_keys.append(key)
	_set_aside = 0
	_listing_set = true
	_open.clear()
	_fill_grid()


## What [param needles] ask of a set's parts, each word or phrase as the
## words any of which will do: its own, and in the reader's language
## LDraw's for it too (PartWords.heard), so "brique" is a brick there as in
## the catalogue's search. A word that says nothing (avec) asks nothing.
func _asked(needles: PackedStringArray) -> Array:
	var asked: Array = []
	var spoken: Dictionary = PartWords.spoken(Language.current())
	var taken: Dictionary = {}
	for span: Array in PartWords.heard(needles, spoken):
		for n: int in range(span[0], span[0] + span[1]):
			taken[n] = true
		var english: PackedStringArray = span[2]
		if not english.is_empty():
			var either := PackedStringArray([" ".join(needles.slice(span[0], span[0] + span[1]))])
			either.append_array(english)
			asked.append(either)
	for n: int in needles.size():
		if not taken.has(n):
			asked.append(PackedStringArray([needles[n]]))
	return asked


## Whether [param info] has every one of [param asked] (_asked), any of
## each one's words.
static func _answers(info: PartLibrary.PartInfo, asked: Array) -> bool:
	for either: PackedStringArray in asked:
		var any: bool = false
		for words: String in either:
			if PartLibrary.matched(info, words.split(" ", false)) != PartLibrary.NOT_MATCHED:
				any = true
				break
		if not any:
			return false
	return true


## Search, ranked so the plain part comes before its printed variants.
##
## A plain substring match over the catalogue is fast enough to do
## outright and never surprises anyone, which a fuzzy match would. What
## it does need is ordering: "brick 2 x 4" matches 3001 and several
## hundred stickered and printed versions of 3001, and only one of those
## is what was meant.
##
## In the library's words, as the assistant's search asks
## (PartLibrary.in_ldraw_words): "2x4" as "2 x 4", "cheese slope" as
## what LDraw files it under.
func _find(query: String, category: String) -> Array[PartLibrary.PartInfo]:
	var asked: String = PartLibrary.in_ldraw_words(query)
	var needles: PackedStringArray = asked.split(" ", false)
	if category == RECENT or category == FAVOURITES:
		return _from_shelf(category, needles)
	if category == FITS:
		return _fitting(needles)
	if category == LIKE:
		return _liked(needles)
	if category == NEW:
		return _newly_made(needles)
	var wanted_category: String = category.to_lower()
	if needles.is_empty():
		return _unasked(wanted_category)
	# The assistant's search, every word asked (PartSearch): ranked by how
	# well a part answers and then by how much real sets use it, so "door
	# frame" is 60596, in 850 sets, before 80400a, in 24 (walk239 A13). It
	# leaves out what LDraw keeps only for old files where the part made now
	# stands for it (PartLibrary.current): "slope inverted 2x2" showed 3660a,
	# obsolete, beside 3660c. Still there in its own category.
	_listing += 1
	var found: Array[PartLibrary.PartInfo] = _searched(library, query, needles, wanted_category,
		PartWords.spoken(Language.current()), _listing)
	_set_aside = 0
	_listed = found
	_listed_as = _listing
	return found


## What _find lists for words typed, in [param wanted_category] ("all" for
## every one), each part marked as [param listing]'s as it is kept, for _fold.
## Of nothing but what it is given, as a search on a worker asks (_seek).
static func _searched(from: PartLibrary, query: String, needles: PackedStringArray,
		wanted_category: String, spoken: Dictionary, listing: int) -> Array[PartLibrary.PartInfo]:
	var found: Array[PartLibrary.PartInfo] = []
	for info: PartLibrary.PartInfo in from.search(query, -1, true, true, spoken):
		if not info.reachable:
			continue  # no geometry anywhere in this build
		if wanted_category != "all" and info.category.to_lower() != wanted_category:
			continue
		info.listed_in = listing
		found.append(info)
	return _named_first(found, needles)


## [param found] with the parts whose names say each family word asked
## ([member FAMILIES]: brick, plate, tile...) first, in their order, and then
## the rest in theirs. "1x4 brick" listed two Spring Shooter 1 x 4 x 1s among
## its first eight tiles, filed under Brick by LDraw and called a brick by
## nobody (appux2's walk, 2026-10-30). Unchanged when no word asked is a
## family's, or every part or none says it.
static func _named_first(found: Array[PartLibrary.PartInfo],
		needles: PackedStringArray) -> Array[PartLibrary.PartInfo]:
	var words: Array[RegEx] = []
	for needle: String in needles:
		if FAMILIES.has(needle):
			words.append(RegEx.create_from_string("\\b%ss?\\b" % needle))
	if words.is_empty():
		return found
	var named: Array[PartLibrary.PartInfo] = []
	var rest: Array[PartLibrary.PartInfo] = []
	for info: PartLibrary.PartInfo in found:
		var lowered: String = info.name.to_lower()
		var says: bool = true
		for word: RegEx in words:
			if word.search(lowered) == null:
				says = false
				break
		if says:
			named.append(info)
		else:
			rest.append(info)
	if named.is_empty() or rest.is_empty():
		return found
	named.append_array(rest)
	return named


## [param found] less what the toggles leave out: every part not made in the
## colour in hand (Only parts made in it), and every printed and stickered
## part (Prints cleared). As it was when neither is asked, never copied.
func _kept(found: Array[PartLibrary.PartInfo]) -> Array[PartLibrary.PartInfo]:
	return _kept_of(found, not _prints.button_pressed, _only_made.button_pressed, _selected_color)


## [param found] less every printed and stickered part with [param plain],
## and with [param made] every part not made in [param colour] (_kept).
static func _kept_of(found: Array[PartLibrary.PartInfo], plain: bool, made: bool,
		colour: int) -> Array[PartLibrary.PartInfo]:
	if not made and not plain:
		return found
	var kept: Array[PartLibrary.PartInfo] = []
	for info: PartLibrary.PartInfo in found:
		if plain and info.decor() != 0:
			continue
		if made and not made_in(info, colour):
			continue
		kept.append(info)
	return kept


## Whether [param info] is known to have been made in colour [param code]:
## in its own colours or its other moulds', the code read as every colour it
## may be (PartLibrary.made_as), as the swatches' dots read it. A part nobody
## knows the colours of is not: "only parts made in it" lists what is known.
static func made_in(info: PartLibrary.PartInfo, code: int) -> bool:
	if info.colors.is_empty():
		return false
	for made: Variant in PartLibrary.made_as.get(code, [code]):
		if info.colors.has(made) or info.mould_colors.has(made):
			return true
	return false


## What fits the parts [member _fits_of] names, best first, that match what
## is typed: "pin" among the parts that fit a beam is its pins.
func _fitting(needles: PackedStringArray) -> Array[PartLibrary.PartInfo]:
	_set_aside = 0
	var key: String = "%s %d" % [",".join(_fits_of), library.ids().size()]
	if _fits_found.is_empty() or str(_fits_found[0]) != key:
		_fits_found = [key, PartFits.for_parts(library, _fits_of)]
	var found: Array[PartLibrary.PartInfo] = []
	for info: PartLibrary.PartInfo in _fits_found[1]:
		if needles.is_empty() or PartLibrary.matched(info, needles) != PartLibrary.NOT_MATCHED:
			found.append(info)
	return found


## The parts Fits is about: what is selected, or failing that the part in
## hand when Fits was chosen. Not the part taken from its list, or the list
## would change under the pointer as a part was picked from it.
func _fits_subject() -> PackedStringArray:
	if not _chosen_parts.is_empty():
		return PackedStringArray(_chosen_parts.keys())
	return PackedStringArray([_selected_part]) if not _selected_part.is_empty() \
		else PackedStringArray()


## The parts Fits lists what fits, and its last answer: [key, parts].
var _fits_of := PackedStringArray()
var _fits_found: Array = []


## The parts like the part [member _like_of] (PartLike), that match what is
## typed: "plate" among the parts like a 2 x 4 brick is its 2 x 4 plates.
func _liked(needles: PackedStringArray) -> Array[PartLibrary.PartInfo]:
	_set_aside = 0
	if _like_of.is_empty():
		return []
	if _likeness == null:
		_likeness = PartLike.new(library)
		set_process(true)
	# Read a few frames at a time (_process), and listed when it is.
	_like_waiting = not _likeness.ready()
	if _like_waiting:
		return []
	var key: String = "%s %d" % [_like_of, library.ids().size()]
	if _like_found.is_empty() or str(_like_found[0]) != key:
		_like_found = [key, _likeness.like(_like_of)]
	var found: Array[PartLibrary.PartInfo] = []
	for info: PartLibrary.PartInfo in _like_found[1]:
		if needles.is_empty() or PartLibrary.matched(info, needles) != PartLibrary.NOT_MATCHED:
			found.append(info)
	return found


## The part Like this is about: the part most of the selection is, or failing
## that the part in hand when it was chosen.
func _like_subject() -> String:
	var most: int = 0
	var subject: String = ""
	for part: String in _chosen_parts:
		if int(_chosen_parts[part]) > most:
			most = int(_chosen_parts[part])
			subject = part
	return subject if not subject.is_empty() else _selected_part


## The part Like this lists the parts like, its last answer ([key, parts]),
## and the part a double-click just swapped in from it, whose selection
## leaves it as it was.
var _like_of: String = ""
var _like_found: Array = []
var _swapped_in: String = ""
## What reads the catalogue's sizes and kinds for it, begun when a part is
## first selected, so it is read by the time Like this is chosen; and whether
## Like this waits for it.
var _likeness: PartLike
var _like_waiting: bool = false
## How much of a frame it reads in: before it is asked for, and while it is.
const LIKE_READ_MS := 4.0
const LIKE_WAIT_MS := 25.0
## The first frame it reads in, begun by a selection: never the select's own.
var _like_from: int = 0


## New's parts that match what is typed: "slope" among them is the new slopes.
func _newly_made(needles: PackedStringArray) -> Array[PartLibrary.PartInfo]:
	_set_aside = 0
	var key: int = library.ids().size()
	if _new_found.is_empty() or int(_new_found[0]) != key:
		_new_found = [key, newest(library, _new_latest)]
	var found: Array[PartLibrary.PartInfo] = []
	for info: PartLibrary.PartInfo in _new_found[1]:
		if needles.is_empty() or PartLibrary.matched(info, needles) != PartLibrary.NOT_MATCHED:
			found.append(info)
	return found


## New's parts: those of [param from] first made in the NEW_YEARS years to
## [param latest], the newest year first and within a year as All lists them,
## staples first (_sort_for). Studio's bin opens on a New parts palette; here
## from the years catalogue.json gives each part (Rebrickable's inventories,
## the year its first set came out). The latest is the catalogue's latest
## year a part was first made in, not the calendar's: a catalogue made in
## January still lists the year before's. None where no year is known.
static func newest(from: PartLibrary, latest: int) -> Array[PartLibrary.PartInfo]:
	var found: Array[PartLibrary.PartInfo] = []
	if latest <= 0:
		return found
	var since: int = latest - NEW_YEARS + 1
	var years: Dictionary = {}       ## year -> [PartInfo]
	for id: String in from.ids():
		var info: PartLibrary.PartInfo = from.parts[id]
		if info.first_year < since or info.first_year > latest or info.is_redirect() \
				or not info.reachable:
			continue
		if not years.has(info.first_year):
			years[info.first_year] = []
		(years[info.first_year] as Array).append(info)
	for year: int in range(latest, since - 1, -1):
		var those: Array[PartLibrary.PartInfo] = []
		those.assign(years.get(year, []))
		_sort_for(those, "")
		found.append_array(those)
	return found


## New's last answer, [the catalogue's size, its parts], worked out the first
## time New is chosen; and the latest year the catalogue has a part first made
## in (_build_categories), 0 where it says none, and New is not offered.
var _new_found: Array = []
var _new_latest: int = 0


## A category's parts with nothing typed, staples first: worked out once a
## category, since sorting twenty thousand parts by their names is most of a
## second, and asked again each time the search is cleared.
func _unasked(wanted_category: String) -> Array[PartLibrary.PartInfo]:
	var key: String = "%s %d" % [wanted_category, library.ids().size()]
	if _unasked_cache.has(key):
		_set_aside = int(_unasked_cache[key][1])
		return _unasked_cache[key][0]
	var made: Array = []
	if wanted_category == "all":
		if OS.has_feature("web"):
			made = all_as_packed(library)
		if made.is_empty():
			made = all_unasked(library)
	else:
		made = _category_unasked(library, wanted_category)
	_set_aside = int(made[1])
	_unasked_cache[key] = made
	return made[0]


## All with nothing typed: [its parts, staples first, and how many were set
## aside]. Stickers and superseded parts are still findable by name or by
## their own button; they are just not what anyone means by "show me the
## parts". Counted as they are skipped so the status line can say how many
## and where they went — silently dropping 7,738 parts is indistinguishable
## from losing them. Static, so the web export works it out once
## (src/dev/write_all_order.gd) and a first visit reads it (all_as_packed).
static func all_unasked(from: PartLibrary) -> Array:
	var found: Array[PartLibrary.PartInfo] = []
	var set_aside: int = 0
	var old: Dictionary = from.superseded_ids()
	for id: String in from.ids():
		var info: PartLibrary.PartInfo = from.parts[id]
		if info.is_redirect():
			continue
		if not info.reachable:
			continue  # no geometry anywhere in this build
		if old.has(id):
			continue
		if _is_buried(info.category):
			set_aside += 1
			continue
		found.append(info)
	_sort_for(found, "")
	return [found, set_aside]


## One category's parts with nothing typed, staples first: [its parts, 0].
static func _category_unasked(from: PartLibrary, wanted_category: String) -> Array:
	var found: Array[PartLibrary.PartInfo] = []
	for id: String in from.ids():
		var info: PartLibrary.PartInfo = from.parts[id]
		if info.is_redirect() or not info.reachable:
			continue
		if info.category.to_lower() != wanted_category:
			continue
		found.append(info)
	_sort_for(found, "")
	return [found, 0]


## All's order as the web export worked it out (src/dev/write_all_order.gd), for
## the catalogue this build carries: on a first visit it was most of a
## second of the start, sorting and waiting for the parts LDraw keeps only
## for old files (webload, 2026-10-30). Read on the web alone (_unasked).
## The file's first line is the catalogue's part count and the number set
## aside, then a part a line. Empty, so All is worked out here, for a
## catalogue of another size, or with parts made here, which it does not hold.
static func all_as_packed(from: PartLibrary, path: String = ALL_ORDER) -> Array:
	if not from.custom.is_empty() or not FileAccess.file_exists(path):
		return []
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n", false)
	if lines.is_empty():
		return []
	var head: PackedStringArray = lines[0].split(" ", false)
	if head.size() != 2 or head[0].to_int() != from.ids().size():
		return []
	var found: Array[PartLibrary.PartInfo] = []
	found.resize(lines.size() - 1)
	for n: int in range(1, lines.size()):
		var info: PartLibrary.PartInfo = from.parts.get(lines[n])
		if info == null:
			return []
		found[n - 1] = info
	return [found, head[1].to_int()]


## Where the web export writes All's order (src/dev/write_all_order.gd).
const ALL_ORDER := "res://assets/web/all_order.txt"


## Write All's order for [param from] to [param path], as all_as_packed reads
## it: [its parts, how many set aside], or [] if it could not be written.
static func write_all_order(from: PartLibrary, path: String = ALL_ORDER) -> Array:
	var made: Array = all_unasked(from)
	var lines := PackedStringArray(["%d %d" % [from.ids().size(), int(made[1])]])
	for info: PartLibrary.PartInfo in made[0]:
		lines.append(info.id)
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return []
	out.store_string("\n".join(lines) + "\n")
	out.close()
	return made


## Category and catalogue size -> [its parts with nothing typed, set aside].
var _unasked_cache: Dictionary = {}


## Sort results for a query: match quality first, then staple-ness.
## LDraw suffixes a printed part with p and a number: 3001p01.
static var PRINTED: RegEx = RegEx.create_from_string("p[0-9]+[a-z]?$")
## The words a query asks for a print or a sticker in, once
## PartLibrary.in_ldraw_words has put them in the index's words.
const DECOR_WORDS: Array[String] = ["print", "sticker"]
## What a printed or renamed version of another part costs a staple.
const VARIANT := 400
## What being found only through its keywords costs: more than any score
## spans, so every part a query's words found by name comes first.
const KEYWORDS_ONLY := 100000
## A query's word found in what is printed on a part: above a name that
## begins with the word (260), so the thing printed outranks the shape.
const PRINTED_HIT := 300
## A query that is a part number, or the start of one: 3023, 3023b.
static var NUMBER: RegEx = RegEx.create_from_string("^[0-9]+[a-z]*$")

## The two shelves, shown as categories (see PartShelf).
const RECENT := "Recent"
const FAVOURITES := "Favourites"
## The worked constructions (Techniques), shown as a category beside them.
const TECHNIQUES := "Techniques"
## How many there are (Techniques.all()), for the tab: counted there it
## would load the assistant at start (Later). tests/test_later.py counts
## them and fails when this differs.
const TECHNIQUES_COUNT := 91
## The parts that fit the selected part, or the one in hand (PartFits).
const FITS := "Fits"
## The parts like it: its footprint and kind first (PartLike).
const LIKE := "Like this"
## The parts first made in the catalogue's latest NEW_YEARS years (newest).
const NEW := "New"
const NEW_YEARS := 2
## What a construction's picture is asked for by: this and its name.
const TECHNIQUE := "technique:"
const STAR := "res://assets/ui/tools/star.svg"


## Keep a part in Favourites, or take it out, and show it.
func _toggle_favourite(part_id: String) -> void:
	var kept: bool = PartShelf.toggle_favourite(part_id)
	for child: Node in _grid.get_children():
		if str(child.get_meta("part", "")) == part_id and child.has_meta("star"):
			(child.get_meta("star") as Control).visible = kept
	part_favourited.emit(part_id, kept)
	_refresh_shelf()


## The parts on a shelf, in its own order, that this build can place and
## that match what is typed.
func _from_shelf(shelf: String, needles: PackedStringArray) -> Array[PartLibrary.PartInfo]:
	var ids: PackedStringArray = PartShelf.recent() if shelf == RECENT \
		else PartShelf.favourites()
	var found: Array[PartLibrary.PartInfo] = []
	for id: String in ids:
		var info: PartLibrary.PartInfo = library.parts.get(id)
		if info == null or not info.reachable:
			continue
		if PartLibrary.matched(info, needles) != PartLibrary.NOT_MATCHED:
			found.append(info)
	_set_aside = 0
	return found


## The shelves' counts on their buttons, where they say them
## (_fit_shelves), and the grid again if a shelf is what is showing.
func _refresh_shelf() -> void:
	for child: Node in _category_row.get_children():
		if child.has_meta("shelf"):
			(child as Button).text = _shelf_text(str(child.get_meta("shelf")), _shelves_short)
	# A count past the room kept for it (_shelf_room_text) takes more.
	_fit_palette()
	if _category == FAVOURITES:
		_search_soon(_search.text)


static func _sort_for(found: Array[PartLibrary.PartInfo], query: String) -> void:
	# Found by its name before found only through its keywords, whatever
	# the scores: a query keeps every answer its name matching gave it,
	# in that order, and what the keywords add comes after.
	var needles: PackedStringArray = query.split(" ", false)
	# Each part's place worked out once, its score and then its footprint
	# in one number, and the parts sorted by their places: the 20,000 of
	# All with nothing typed took 1.2 s natively and most of 3 s of a first
	# visit's start on the web, looking a part's score up and working its
	# footprint out again in each of 300,000 comparisons (load250). The
	# order is the one that was: score, then the smaller footprint, then
	# the number.
	var count: int = found.size()
	var places := PackedInt64Array()
	places.resize(count)
	var ids := PackedStringArray()
	ids.resize(count)
	for n: int in count:
		var info: PartLibrary.PartInfo = found[n]
		var score: int = _staple_score(info) + _match_score(info, query) \
			+ _usage_score(info) - (KEYWORDS_ONLY
				if PartLibrary.matched(info, needles) == PartLibrary.BY_KEYWORDS else 0)
		var studs: Vector2i = info.footprint_studs()
		places[n] = score * AREA_SPAN - mini(studs.x * studs.y, AREA_SPAN - 1)
		ids[n] = info.id
	var order: Array = range(count)
	order.sort_custom(func(a: int, b: int) -> bool:
		if places[a] != places[b]:
			return places[a] > places[b]
		return ids[a].naturalnocasecmp_to(ids[b]) < 0)
	var sorted: Array[PartLibrary.PartInfo] = []
	sorted.resize(count)
	for n: int in count:
		sorted[n] = found[order[n]]
	found.assign(sorted)


## Wider than any part's footprint in studs, so a score and a footprint
## make one number that sorts as the two did.
const AREA_SPAN := 1 << 20


static func _rank_shared(a: PartLibrary.PartInfo, b: PartLibrary.PartInfo) -> bool:
	var a_score: int = _staple_score(a) + _usage_score(a)
	var b_score: int = _staple_score(b) + _usage_score(b)
	if a_score != b_score:
		return a_score > b_score
	# Within a tier, the smaller part first: a bin reads better going up
	# in size than jumping about.
	var a_area: int = a.footprint_studs().x * a.footprint_studs().y
	var b_area: int = b.footprint_studs().x * b.footprint_studs().y
	if a_area != b_area:
		return a_area < b_area
	return a.id.naturalnocasecmp_to(b.id) < 0


## How much real sets reach for this part.
##
## The ranking above this was built out of what a name looks like, and a
## name cannot tell you that 3062b, the 1x1 round brick, is in 4,496
## catalogued sets and 71075a is in seventeen, and both are named like
## the ordinary thing. Measured over thirty-five ordinary queries: twelve
## led with the part real sets use most, and the leader carried 73% of
## the usage the best match had. Sixteen and 81% with this.
##
## It promotes and never demotes. Four fifths of the library does not
## join to a set inventory, so those parts are told nothing either way;
## a rule that pushed them down would bury the library on no evidence.
## Filling the gap with explicit zeros, to push down the parts
## Rebrickable knows and no set contains, was measured: 221 parts moved
## and no ranking changed. It is not here.
##
## Capped well under the weakest name tier on purpose, so it orders
## parts *within* what was asked for and never over it. A search for
## "plate 4 x 4" must still lead with the 4 x 4 — 3031, in 4,688 sets —
## and not with the 2 x 4 that is in seventeen thousand.
static func _usage_score(info: PartLibrary.PartInfo) -> int:
	if info.in_sets <= 0:
		return 0                          # nobody knows, so say nothing
	# Logarithmic, because the gap between a part in ten sets and one in
	# a hundred matters and the gap between five thousand and nine
	# thousand does not: both are staples.
	return mini(100, int(log(float(info.in_sets)) * 11.0))


## How well a part answers a particular query, on top of how staple it is.
##
## Staple-ness alone is not enough once someone types something: a search
## for "brick 2 x 4" ranked Brick 1 x 2 above Brick 2 x 4, because both
## are equally plain and the 1 x 2 is smaller. What was missing is any
## credit for actually matching what was asked.
##
## The size in the query is the part that matters most. LDraw pads its
## names with double spaces ("Brick  2 x  4"), so both sides are squeezed
## before comparing or nothing ever matches exactly.
static func _match_score(info: PartLibrary.PartInfo, query: String) -> int:
	if query.is_empty():
		return 0
	var wanted: String = _squeeze(query)
	var name: String = _squeeze(info.name)
	var score: int = 0

	# A print asked for. "print" and "sticker" are the index's words and
	# in no name (PartLibrary.ALSO_KNOWN_AS), so the rest of the query is
	# what is scored: in the name as for any part, and above all in what
	# is printed on it. "flame print" wants a tile with flames on it, not
	# Flame 3.5L, the flame-shaped piece in marbled trans yellow, which
	# begins with the word and so outscored every print of one.
	var decor_asked: int = 0
	for word: String in DECOR_WORDS:
		if (" %s " % wanted).contains(" %s " % word):
			decor_asked |= PartLibrary.PartInfo.PRINTED if word == "print" \
				else PartLibrary.PartInfo.STICKERED | PartLibrary.PartInfo.STICKER
			wanted = _squeeze((" %s " % wanted).replace(" %s " % word, " "))
	if (info.decor() & decor_asked) != 0:
		# And what was asked for is not a variant of anything here: it does
		# not pay a variant's cost (_staple_score), or the stickers whose
		# names happen to say Print ("Porsche Bag Print") led "porsche
		# print" for not being called a Pattern.
		if _a_print_by_name(info) and not name.begins_with("=") \
				and not name.begins_with("~"):
			score += VARIANT
		var on_it: String = info.printed().to_lower()
		for word: String in wanted.split(" ", false):
			if word.length() >= 3 and not word.is_valid_float() and word != "with" \
					and on_it.contains(word):
				score += PRINTED_HIT
				break
	if wanted.is_empty():
		return score

	# Whole words, not the starts of longer ones.
	#
	# A search for "bar" answered with Barrel 4.5 x 4.5, because
	# "barrel" begins with "bar" and that scored as "the thing, plus a
	# qualifier". "clip" answered with a solar panel, "wedge plate" with
	# a 2 x 16 triple with an axle hole. The staples were all there and
	# all below the oddities, which for an assistant that takes the
	# first result is the same as their not being there at all.
	var spaced: String = _apart(name)
	var asked: String = _apart(wanted)
	# Both sides carry a space at each end already, so a whole-word
	# prefix is a plain begins_with and a whole-word hit is a plain
	# contains. Adding another space to either made the middle tier
	# unreachable, which quietly flattened the ranking: "panel" led with
	# a Technic Panel 3 x 7 because the plain panels had stopped
	# scoring as the thing itself.
	if name == wanted:
		score += 400                      # exactly the thing named
	elif spaced.begins_with(asked):
		score += 260                      # the thing, plus a qualifier
	elif spaced.contains(asked):
		score += 140                      # the words, in order, somewhere
	if _squeeze(info.id) == wanted:
		score += 500                      # asked for by number
	elif NUMBER.search(wanted) != null and info.id.to_lower().begins_with(wanted) \
			and not info.id.substr(wanted.length(), 1).is_valid_int():
		# The same mould under another letter or print: 3023 asked for,
		# 3023b and 3023bp00 meant. Searched as text, 3023 also begins
		# 30236 and 30239, a spider, which led the prints for it.
		score += 350
	elif NUMBER.search(wanted) != null and info.id.to_lower().begins_with(wanted):
		# Another number that merely starts the same: after the family,
		# not among it.
		score -= 300

	# The size asked for, counted on its own.
	#
	# "slope 45 2 x 4" came back with Slope Brick 45 2 x 1. The phrase
	# matched nothing — the name says "slope brick", the query said
	# "slope" — so every candidate scored the same, and the tiebreak
	# below takes the smallest part. The size is the one thing in a
	# query that is never decoration, and it was the one thing not
	# scored.
	var asked_size: Vector2 = _size_named(wanted)
	if asked_size != Vector2.ZERO:
		var found_size: Vector2 = _size_named(name)
		if found_size == asked_size:
			score += 300
		elif found_size == Vector2(asked_size.y, asked_size.x):
			# A 4 x 2 is a 2 x 4 turned round, and LDraw picks one
			# order per part while a builder says either.
			score += 240

	# A part named for what it has not got.
	#
	# "Brick 1 x 2 without Centre Stud" answered a search for a jumper,
	# which is a plate *with* a centre stud — the one word that matters
	# is the one the match ignored. Asking for a feature and being
	# offered its absence is worse than being offered nothing.
	if spaced.contains(" without ") and not asked.contains(" without "):
		score -= 300
	return score


## The first two numbers of the footprint a name or a query states, e.g.
## "Brick 2 x 4 x 0.667" -> (2, 4). Zero when none is stated.
##
## Reusing SIZE below rather than a second pattern for the same thing:
## it already finds the phrase, and the numbers are what is in it.
static func _size_named(text: String) -> Vector2:
	var found: RegExMatch = SIZE.search(_squeeze(text))
	if found == null:
		return Vector2.ZERO
	var numbers: PackedStringArray = found.get_string().split("x", false)
	if numbers.size() < 2:
		return Vector2.ZERO
	return Vector2(numbers[0].strip_edges().to_float(),
		numbers[1].strip_edges().to_float())


## The text with its punctuation opened out into spaces and a space at
## each end, so a whole word can be looked for by looking for it with a
## space on both sides. "Solar/Clip-On" holds the word clip; "Barrel"
## does not hold the word bar.
static func _apart(text: String) -> String:
	var out: String = ""
	for ch: String in text:
		out += ch if (ch >= "a" and ch <= "z") \
			or (ch >= "0" and ch <= "9") or ch == "." else " "
	return " " + _squeeze(out) + " "


## Collapse runs of whitespace, for comparing names that are padded.
static func _squeeze(text: String) -> String:
	var out: String = text.strip_edges().to_lower()
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out


## How much this looks like a part someone would reach for.
##
## Sorting by triangle count put the oddities first — the flattest, least
## detailed things in the library — which is the opposite of useful. What
## a bin wants at the top is the staples, and a staple announces itself
## in its name: "Brick 2 x 4" and nothing else. Decoration, qualifiers
## and unofficial status each push a part down.
static func _staple_score(info: PartLibrary.PartInfo) -> int:
	var name: String = _squeeze(info.name.strip_edges())
	var lowered: String = name.to_lower()
	var score: int = 0

	# A printed or renamed version of another part is the same shape
	# with a picture on it, and there are thousands of them. Somebody
	# searching by shape never wants one, and without this they crowd
	# out the part they are a variant of: a query for a wedge plate
	# answered with one usable suggestion and then four prints of a
	# single 2 x 3 — Aquashark, a silver V, a red V, an MTron logo.
	#
	# A penalty rather than an exclusion. Asking for "aquashark" by name
	# should still find it; it just should not arrive uninvited.
	if name.begins_with("=") or name.begins_with("~") or _a_print_by_name(info):
		score -= VARIANT

	# Modulex is a different product altogether — a separate,
	# architect's system on its own scale, filed in the same library.
	# Nobody building with LEGO wants one, and "cheese slope" answered
	# with a Modulex brick.
	if lowered.begins_with("modulex"):
		score -= 400


	# Plainness is measured by what comes *after* the size, not by the
	# whole name matching a shape.
	#
	# Two families broke the anchored version. LDraw names a slope "Slope
	# Brick 45 2 x 1" — the angle sits between the family and the size,
	# so nothing anchored at the start ever matched and every slope
	# scored zero, which is why searching for one led with Slope 5 x 8 x
	# 0.667. And the modern flat tiles are "Tile 1 x 2 with Groove": the
	# groove is what a tile *is*, but it read as a qualifier, so the
	# three tiles everyone uses ranked below genuinely obscure ones.
	var size: RegExMatch = SIZE.search(name)
	if size != null:
		var tail: String = name.substr(size.get_end()).strip_edges()
		# Only on a tile. The groove is what a flat tile is, so "Tile 1 x 2
		# with Groove" is the standard part — but "Brick 1 x 2 with
		# Groove" is a masonry variant, and letting the rule apply to
		# every family put those variants alongside the plain bricks on
		# the first page of the bin.
		if lowered.begins_with("tile"):
			for free: String in FREE_QUALIFIERS:
				if tail.to_lower().begins_with(free):
					tail = tail.substr(free.length()).strip_edges()
		var qualifiers: int = (0 if tail.is_empty()
			else tail.split(" ", false).size())
		score += maxi(100 - qualifiers * 18, 10)
		# A third dimension is a specialisation, not just a longer name.
		# Without this, Brick 1 x 2 x 2 scores exactly what Brick 2 x 2
		# does and then wins the tie on footprint, because it is a stud
		# narrower — so searching for "brick" led with the tall ones.
		if size.get_string().count("x") > 1:
			score -= 12

	# A part named for a family outranks one that merely mentions it.
	# Ranked, not flat. The default view is sorted by this alone, and a
	# uniform bonus made its first page one of everything — which reads
	# as a sample rather than as a bin. A real bin opens on bricks.
	for family: String in FAMILIES:
		if lowered.begins_with(family):
			score += int(FAMILIES[family])
			break

	if _is_decorated(info):
		score -= 70
	if info.unofficial:
		score -= 40
	# Shortcuts are assemblies, not parts; useful but not staples.
	if info.kind.to_lower().contains("shortcut"):
		score -= 25
	return score


## Families and how fundamental each one is. Panels and wedges were
## missing entirely, and since almost every plain panel is
## three-dimensional they took the height penalty with nothing to offset
## it — so "panel" led with Panel 3 x 5 Solar/Clip-On/Deltoid.
static var FAMILIES: Dictionary = {
	"brick": 14, "plate": 12, "tile": 10, "slope": 8,
	"panel": 8, "wedge": 8, "bracket": 6, "arch": 6,
}


## "2 x 4", or "5 x 8 x 0.667". Anywhere in the name, because the family
## word is not always what comes before it.
static var SIZE := RegEx.create_from_string(
	"\\d+(\\.\\d+)?\\s*x\\s*\\d+(\\.\\d+)?(\\s*x\\s*\\d+(\\.\\d+)?)?")

## Qualifiers that describe the standard form of a part rather than a
## variant of it, and so should cost nothing. Only "with groove": a tile
## "without Groove" is the old mould, and treating both as standard put
## the superseded one first.
static var FREE_QUALIFIERS: PackedStringArray = PackedStringArray([
	"with groove"])


## A print by its name or its number: what a variant's cost was written
## for, before the index could tell a print from its name.
static func _a_print_by_name(info: PartLibrary.PartInfo) -> bool:
	return info.name.to_lower().contains("pattern") or PRINTED.search(info.id) != null


static func _is_decorated(info: PartLibrary.PartInfo) -> bool:
	var name: String = info.name.to_lower()
	return (name.contains("pattern") or name.contains("sticker")
		or name.contains("print"))


static func _is_buried(category: String) -> bool:
	for name: String in BURIED:
		if category.begins_with(name):
			return true
	return false


## A list shown from its start: the scroll's top on a desktop; on a phone
## the search, over the chips and the parts, the head above it a drag away,
## or a phone on its side showed the head and the chips and not one part.
## Held there until a finger moves it (_hold_at_search). Put there for three
## frames instead, a list made while the sheet was put away, whose layout
## waits for it to be shown, opened at its head: the phone's first Parts,
## and a list shown in a shut sheet that had fewer parts than the last
## (bin_list_top_probe, listtop).
func _to_list_top() -> void:
	_at_search = by_finger
	_scroll.scroll_vertical = roundi(_search_top()) if by_finger else 0


## On a phone, a new list is at its search until a finger or the wheel
## moves it (_to_list_top, _input).
var _at_search: bool = false
## On a phone, the room under the parts that lets the list be put at its
## search however few they are.
var _page_foot: Control


## The list put at its search again each time its layout changes how far it
## scrolls: the parts laid out, the room under them made, the sheet shown or
## made taller. Heard as the list's scroll bar is told, in the layout itself,
## so the frame is drawn at the search. Each of those clamps the scroll to
## what the list held at that moment, a shorter list or the room not yet
## made under it, and nothing put it back once the frames were spent.
func _hold_at_search() -> void:
	if _at_search:
		_scroll.scroll_vertical = roundi(_search_top())


## Held again after the layout this frame queued, the list's own sort with
## it (a call deferred runs after the sorts queued before it).
func _hold_soon() -> void:
	if _at_search:
		_hold_at_search.call_deferred()


## The room under the parts, made as they are laid out or the list's view
## changes size: one view's height under the search, whatever is listed.
## Worked out a frame later, from the last frame's places, the list was
## clamped short of its search in between.
func _fit_foot() -> void:
	var under: float = maxf(0.0, _scroll.size.y - (_page_foot.position.y - _search_top()))
	if absf(_page_foot.custom_minimum_size.y - under) > 0.5:
		_page_foot.custom_minimum_size.y = under


## A press on the list (a finger, the mouse, the wheel) lets go of a new
## list's hold at its search: from there it is where the person moves it.
## A chip or the search pressed makes a new list, held again.
func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if _at_search and press != null and press.pressed and _scroll.is_visible_in_tree() \
			and _scroll.get_global_rect().has_point(press.position):
		_at_search = false


## The results as tiles from the first, folded (_fold), or as [param folded]
## says (_folding). A list asked for here, while a search on a worker is
## being made (_seek), is the one shown.
func _fill_grid(folded: Array = []) -> void:
	_settle_seek(false)
	_keep_tiles()
	_cells.clear()
	_shown = 0
	_hold_page(0)
	_just_filled = true
	_to_list_top()
	_set_columns(not _list.button_pressed)
	_grid.add_theme_constant_override("v_separation", 0 if _list.button_pressed else int(_z(4)))
	if folded.is_empty():
		_fold()
	else:
		_take_fold(folded)
	var page: int = mini(_first_page(), _display.size())
	var now: int = _shown_at_once(page)
	if now < page:
		_hold_page(page)
	_show_more(now)
	_warm_tiles()


## Whether a waiting tile has been drawn once ahead (_warm_tiles).
var _warmed: bool = false


## Whether a finger's bin has been shown with its tiles (_first_shown).
var _shown_once: bool = false


## A finger's bin shown for the first time, in the sheet a finger opened:
## its first frame laid out and drew the sheet, its search and chips, and
## every tile's name and sketch for the first time, 50 to 80 ms at 390 x 844
## on pre261 (sheetspeed). The sheet comes in its own frame and the tiles in
## the next, as a phone's list comes in under the sheet it is in: their room
## is kept for them under the chips, so nothing shown moves and the page
## scrolls as far. Every later open has them laid out, and shows them in its
## first frame.
func _first_shown() -> void:
	if _shown_once or not by_finger or _grid == null or not _grid.visible \
			or _grid.get_child_count() == 0 or not is_visible_in_tree():
		return
	_shown_once = true
	# Their room kept, so the page scrolls as far and its bar is the same.
	var room := Control.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.custom_minimum_size = Vector2(0.0, _grid.get_combined_minimum_size().y)
	_grid.add_sibling(room)
	_grid.visible = false
	RenderingServer.frame_post_draw.connect(func() -> void:
		if is_instance_valid(room):
			room.free()
		if is_instance_valid(_grid):
			_grid.visible = true, CONNECT_ONE_SHOT)


## A finger's bin, filled in a sheet not yet shown, has a tile of its first
## list drawn once where no one sees it (ThumbTile.warm), so the first open
## of the sheet draws its tiles as every open after it does.
func _warm_tiles() -> void:
	if _warmed or not by_finger or is_visible_in_tree() or _display.is_empty() or not is_inside_tree():
		return
	_warmed = true
	ThumbTile.warm(get_viewport(), _display[0], _sketch_colour(_selected_color))


## The tiles of a new list's first page it is shown with in the frame it is
## listed in, of [param page]: those the view shows, and every tile the grid
## kept (_keep_tiles), bound where it stands. A tile put by or made comes into
## the window, its theme and its name's lines worked out afresh, 150 to 250 us
## a tile, and after "nothing matches" a page of them came in at once: 12 to
## 17 ms of the key's frame at 1400 x 900 (bintiles, 2026-11-05). The rest of
## the page comes in a frame on (_process), out of sight under the view, the
## grid held as tall meanwhile (_hold_page), so its scroll bar is as it will
## be. A catalogue's search only: a set's tiles and a photo's guesses say
## more after their names.
func _shown_at_once(page: int) -> int:
	var kept: int = _reusable.size() + _spare.size()
	if page <= kept or _list.button_pressed or _listing_set or not _guesses.is_empty() \
			or not _scroll.is_visible_in_tree() or _scroll.size.y <= 1.0:
		return page
	var made: Control = _grid.get_child(0) if _grid.get_child_count() > 0 \
		else _put_by.back() if not _put_by.is_empty() else null
	if made == null:
		return page
	# From the view's top: a desktop's grid starts there, and a phone's starts
	# under its search and chips, so this is as many rows as it shows or more.
	var row: float = made.get_combined_minimum_size().y + float(_grid.get_theme_constant("v_separation"))
	var rows: int = ceili(_scroll.size.y / maxf(row, 1.0))
	return clampi(rows * maxi(_grid.columns, 1), kept, page)


## A new list's first page still to come into the window (_shown_at_once):
## how many tiles it has, and the frame it was listed in; 0 when none is.
var _coming: int = 0
var _coming_at: int = -1


## The grid held as tall as [param page] tiles make it while they come in
## (_shown_at_once), or let go with 0.
func _hold_page(page: int) -> void:
	_coming = page
	set_process(true)
	_coming_at = Engine.get_process_frames()
	if page <= 0:
		_grid.custom_minimum_size.y = 0.0
		return
	var made: Control = _grid.get_child(0) if _grid.get_child_count() > 0 \
		else _put_by.back() if not _put_by.is_empty() else null
	var tall: float = made.get_combined_minimum_size().y if made != null else _z(84)
	var rows: int = ceili(float(page) / maxi(_grid.columns, 1))
	_grid.custom_minimum_size.y = rows * tall + (rows - 1) * float(_grid.get_theme_constant("v_separation"))


## The rest of a new list's first page (_shown_at_once), a frame after the
## tiles in sight.
func _show_coming() -> void:
	var rest: int = _coming - _shown
	_hold_page(0)
	if rest > 0:
		_show_more(rest)
	_plans = {}


## A list filled (_fill_grid) since the last frame: what it shows in sight is
## told to the pictures (PartThumbnails.watch) a frame on, laid out, as when
## its tiles were made afresh. Told at once, their renders began in the
## key's own frame, 9 to 13 ms of it.
var _just_filled: bool = false


## The tiles a list showed, kept where they stand to show the next one's parts
## (_show_more): a part listed again keeps its tile, and the rest are bound to
## the new parts. Made afresh, every key typed freed 64 tiles and made 64, each
## a button, a box, a picture, a label and a star put into the window and its
## theme, its name fitted twice: 70 to 90 of its 100 to 190 ms at 1400 x 900
## (bintiles, 2026-11-05). Anything else (a list's rows, a set's tiles, a
## technique) goes, out of the grid now and not at the end of the frame, or
## what is in sight is worked out over the old cells and the new ones together.
func _keep_tiles() -> void:
	_reusable.clear()
	_spare.clear()
	var kind: Array = _tile_kind()
	for child: Node in _grid.get_children():
		if _list.button_pressed or child.get_meta("made_as", []) != kind or child.has_meta("key"):
			_grid.remove_child(child)
			child.queue_free()
			continue
		var id: String = str(child.get_meta("part", ""))
		if _reusable.has(id):
			_spare.append(child)
		else:
			_reusable[id] = child
	# The tiles they show are another list's: what is in sight is told again.
	if _sight != null:
		_sight.forget()


## Of the tiles kept (_keep_tiles), those showing a part, by its number, and
## the rest; and tiles out of the grid, kept for the next list that shows more.
var _reusable: Dictionary = {}
var _spare: Array[Button] = []
var _put_by: Array[Button] = []


## A tile for [param info] at the grid's [member _shown]: the one kept showing
## it, or another kept, bound to it, or one made.
func _tile_for(info: PartLibrary.PartInfo, key: String) -> Control:
	var tile: Button = null
	if key.is_empty():
		tile = _reusable.get(info.id)
		if tile != null:
			_reusable.erase(info.id)
		elif not _spare.is_empty():
			tile = _spare.pop_back()
		else:
			var kind: Array = _tile_kind()
			while tile == null and not _put_by.is_empty():
				var kept: Button = _put_by.pop_back()
				if kept.get_meta("made_as", []) == kind:
					tile = kept
				else:
					kept.free()
	if tile == null:
		return _make_cell(info, key)
	_bind_tile(tile, info)
	return tile


## The kept tiles no part of the list took, out of the grid: put by, out of the
## window, for a list that shows more, a page of them at most.
func _put_by_unused() -> void:
	for tile: Button in _spare + _reusable.values():
		_grid.remove_child(tile)
		if _put_by.size() < PAGE:
			# Nothing to wait for: its picture is not asked for while it is put by.
			(tile.get_meta("tile") as ThumbTile).show_part("", 0)
			_put_by.append(tile)
		else:
			tile.queue_free()
	_reusable.clear()
	_spare.clear()


## How many tiles a new list is made with, of [param listed] parts or the list
## shown: the first page, and the next as well
## when the first falls short of the view and [constant MORE_ROOM] under it, as
## the grid's growth (_process) would have it before the frame is drawn, the
## list laid out first. Worked out from the list as it stands, so the tiles
## kept are bound to the second page with the first, rather than put by and
## brought back into the window a frame later.
func _first_page(listed: int = -1) -> int:
	if _list.button_pressed or (_display.size() if listed < 0 else listed) <= FIRST_PAGE \
			or not _scroll.is_visible_in_tree():
		return FIRST_PAGE
	# A tile's height, as made (_new_tile): one kept, in the grid or put by.
	var made: Control = _grid.get_child(0) if _grid.get_child_count() > 0 \
		else _put_by.back() if not _put_by.is_empty() else null
	var tall: float = made.get_combined_minimum_size().y if made != null else _z(84)
	var columns: int = maxi(_grid.columns, 1)
	var gap: float = float(_grid.get_theme_constant("v_separation"))
	var rows: int = ceili(float(FIRST_PAGE) / columns)
	var grid_tall: float = rows * tall + (rows - 1) * gap
	# The view's height: the scroll bar's page is no taller than what it
	# scrolls, none after "nothing matches", and the first page was made
	# alone, the rows under it blank for a frame.
	var view: float = _scroll.size.y
	var below: float = grid_tall - view
	if _grid.get_parent() != _scroll:
		# A phone's page: the rows over the parts, and the room under them
		# that puts the search at the top (_fit_foot) as long as the parts
		# fall short of it; the list held at its search (_hold_at_search).
		var page: Control = _grid.get_parent()
		var after: float = _page_foot.position.y - (_grid.position.y + _grid.size.y)
		var foot_at: float = _grid.position.y + grid_tall + after
		var foot: float = maxf(0.0, _scroll.size.y - (foot_at - _search_top()))
		var whole: float = foot_at + foot + (page.size.y - _page_foot.position.y - _page_foot.size.y)
		below = whole - minf(_search_top(), maxf(0.0, whole - view)) - view
	return FIRST_PAGE * 2 if below < MORE_ROOM else FIRST_PAGE


## How far under the view a list is made: the grid grows (_process) while less
## of it than this is under it.
const MORE_ROOM := 260.0


## Whether the grid shows tiles, fitted across as the bin's width changes,
## rather than one across: a list, the techniques (_set_columns).
var _as_tiles: bool = true


## The grid as tiles, as many across as the bin holds, or one across.
func _set_columns(tiles: bool) -> void:
	_as_tiles = tiles
	_grid.columns = _tiles_across() if tiles else 1


## How many tiles a row holds: as many as the bin's width has room for, and
## COLUMNS at the least. The left-hand column is as wide as the model's
## share of the window leaves it (Main._fit_panels), and the parts go across
## it: four across, a laptop saw 12 of them. A phone's sheet keeps its four, for a finger.
func _tiles_across() -> int:
	var gap: float = float(_grid.get_theme_constant("h_separation"))
	var room: float = _scroll.size.x - _scroll.get_v_scroll_bar().get_combined_minimum_size().x
	if by_finger:
		# A phone's sheet: four across, or as many as its width holds. Its
		# grid sets the scroller's least, so the width is the sheet's as the
		# shell lays it (LaidOut.frame: the window on a phone, a tablet's
		# panel down the left), less the margins either side, which are the
		# margins to its left. Counted from the window, a tablet's 400 panel
		# held four tiles a finger wide and grew to 452 (greenreds2).
		var frame: Vector2 = LaidOut.frame(_scroll)
		room = frame.y - 2.0 * (_scroll.get_global_rect().position.x - frame.x) \
			- _scroll.get_v_scroll_bar().get_combined_minimum_size().x
		return clampi(floori((room + gap) / (_tile_wide() + gap)), 1, COLUMNS)
	# A tile is _z(74) across (_make_cell): as many as the column holds, four
	# where a column is given the bin, fewer in a narrow window's drawer.
	return maxi(1, floori((room + gap) / (_tile_wide() + gap)))


## The width of what holds a finger's bin, [param across] at most, that
## shows as many tiles across as that width does and no room beside them,
## [param sides] being the holder's own sides round the bin. Counted as
## _tiles_across counts them. A phone on its side gives the model the rest
## (PhoneShell.Sheet): its Parts panel, 416 points of 844, held three tiles
## and a fourth's empty column (phonesizes2).
func snug_across(across: float, sides: float) -> float:
	if _grid == null or _scroll == null:
		return across
	var gap: float = float(_grid.get_theme_constant("h_separation"))
	var round_tiles: float = sides + get_theme_stylebox("panel").get_minimum_size().x \
		+ _scroll.get_v_scroll_bar().get_combined_minimum_size().x
	var tile: float = _tile_wide()
	var n: int = clampi(floori((across - round_tiles + gap) / (tile + gap)), 1, COLUMNS)
	return minf(across, ceilf(round_tiles + n * tile + (n - 1) * gap + 0.5))


## How much bigger than the desktop's a finger's bin is drawn, to the point:
## its zoom is this times the window's units to the point (Main, draw_at).
const FINGER_ZOOM := 1.12


## A finger's bin drawn again for [param per_point] units to the point. Its
## zoom is set once, for the window Main is made in, and every size it gives
## a control is from that zoom. A phone turned has other units to the point,
## 1.85 upright at 390 x 844 and 1.23 on its side: made on its side and
## turned upright its targets were 29 points, made upright and turned 66,
## its tiles one across (sizes_probe's base runs; PhoneShell._rebuild calls
## this as it lays a turned phone out). Each size is given again from the
## new zoom; what is listed, typed and scrolled to stays.
func draw_at(per_point: float) -> void:
	var wanted: float = per_point * FINGER_ZOOM
	if not by_finger or zoom <= 0.0 or absf(wanted - zoom) < 0.005 * zoom:
		return
	var was: float = zoom
	zoom = wanted
	least = per_point * Phone.TARGET
	# The tiles put by for the next list are of the old size: made again.
	for item: Variant in _put_by:
		if is_instance_valid(item):
			(item as Button).free()
	_put_by.clear()
	_rezoom_tree(self, was)
	_chip_tall *= zoom / was
	_chip_widths.clear()
	_chip_wholes.clear()
	if _as_tiles and is_inside_tree():
		_grid.columns = _tiles_across()
	_fit_palette()
	_show_search_hint()


## The first part in sight in a list a finger has scrolled, by its place in
## the list; -1 for a list held at its search (_hold_at_search), which is
## put there again by itself. Read before a turned phone lays the bin out
## again (PhoneShell._rebuild), then given to [method scroll_back].
func first_in_sight() -> int:
	if _at_search or _grid == null:
		return -1
	var top: float = float(_scroll.scroll_vertical) - _grid.position.y
	for cell: Node in _grid.get_children():
		var tile := cell as Control
		if tile != null and tile.visible and tile.position.y + tile.size.y > top:
			return tile.get_index()
	return -1


## The list scrolled so the part [method first_in_sight] read is at the top
## of the view again, once the bin is laid out in its new room: the same
## parts in sight after a turn, at the new size and tiles across.
func scroll_back(index: int) -> void:
	if index < 0:
		return
	await LaidOut.settled(self)
	if _at_search or not is_instance_valid(_grid) or index >= _grid.get_child_count():
		return
	var tile := _grid.get_child(index) as Control
	if tile != null:
		_scroll.scroll_vertical = roundi(_grid.position.y + tile.position.y)


## What each control's sizes were before the bin's zoom: [size, last given]
## by property, so a phone turned and turned back is where it began.
const UNZOOMED := &"bin_unzoomed"
const STYLE_SIDES: Array[StringName] = [&"content_margin_left", &"content_margin_top",
	&"content_margin_right", &"content_margin_bottom", &"corner_radius_top_left",
	&"corner_radius_top_right", &"corner_radius_bottom_right", &"corner_radius_bottom_left",
	&"expand_margin_left", &"expand_margin_top", &"expand_margin_right", &"expand_margin_bottom"]


## Every size [param node] and what it holds were given from the zoom
## [param was], given again from the zoom now (draw_at): least sizes, the
## places of what is pinned inside another, font sizes, gaps and the margins
## and corners of their faces.
func _rezoom_tree(node: Node, was: float) -> void:
	var control := node as Control
	if control != null:
		var base: Dictionary = control.get_meta(UNZOOMED, {})
		_rezoom_one(control, base, &"custom_minimum_size", was, false)
		# Where the bin itself stands is its holder's to say.
		if control != self and not control.get_parent() is Container:
			for side: StringName in [&"offset_left", &"offset_top", &"offset_right", &"offset_bottom"]:
				_rezoom_one(control, base, side, was, false)
		for property: Dictionary in control.get_property_list():
			var name: String = property["name"]
			var item: StringName = StringName(name.get_slice("/", 1))
			if name.begins_with("theme_override_font_sizes/") and control.has_theme_font_size_override(item):
				_rezoom_one(control, base, StringName(name), was, true)
			elif name.begins_with("theme_override_constants/") and control.has_theme_constant_override(item):
				_rezoom_one(control, base, StringName(name), was, true)
			elif name.begins_with("theme_override_styles/") and control.has_theme_stylebox_override(item):
				var style := control.get_theme_stylebox(item) as StyleBoxFlat
				if style != null:
					var sides: Dictionary = style.get_meta(UNZOOMED, {})
					for side: StringName in STYLE_SIDES:
						_rezoom_one(style, sides, side, was, side.begins_with("corner"))
					style.set_meta(UNZOOMED, sides)
		control.set_meta(UNZOOMED, base)
	for child: Node in node.get_children():
		_rezoom_tree(child, was)


## [param property] of [param holder] given again from the zoom now: from
## what it was before any zoom, kept in [param base] the first time and
## while nothing else has set it since.
func _rezoom_one(holder: Object, base: Dictionary, property: StringName, was: float,
		whole: bool) -> void:
	var now: Variant = holder.get(property)
	if now == null or not (now is float or now is int or now is Vector2):
		return
	# A face's margin left to the theme (-1) is no size.
	if holder is StyleBox and now is float and float(now) < 0.0:
		return
	if not base.has(property) or base[property][1] != now:
		base[property] = [now / was, now]
	var given: Variant = base[property][0] * zoom
	if whole:
		given = ceili(float(given) - 0.01)
	if given != now:
		holder.set(property, given)
	base[property][1] = holder.get(property)


## The least a tile is across: 74, and by a finger its "+N" (a fingertip)
## with a word of its name beside it. A fingertip left a tablet's tile of 82
## 33 units for its name, and "Ladrillo" (37) and "… 3069b" (40) were cut
## inside (wide150b): such a bin shows a tile fewer to a line.
func _tile_wide() -> float:
	if not by_finger:
		return _z(74)
	return maxf(_z(74), least + _z(2.0) + _z(NAME_BESIDE) + _z(6))


## The room a finger's tile keeps for its name beside its "+N" (_tile_wide).
const NAME_BESIDE := 40.0


## How many tiles a search shows at once, before the rest are added as the
## grid is scrolled (_process): the rows in sight and more, where a full page
## took longer to make than the search took to run.
const FIRST_PAGE := 32


## The results as tiles: each print, sticker and assembly of a part that is
## among them folded under its part's tile, which counts them and opens them
## (_make_cell). A search for 3008 or "slope 45 2 x 4" listed the plain part
## and then dozens of its stickered versions, "Showing 120 of 315" (walk239
## A13); Studio keeps a decorated part behind its plain one. One assembly LDraw
## draws whole is put beside its part instead, as the window with its glass is
## what a house is built of: 60593c01 after 60593. Not when a print or a
## sticker is asked for, nor for a shelf's or a photo's parts, each chosen.
func _fold() -> void:
	_take_fold(_folding(_results, _listed, _listed_as, _listing, _folds_listed(_search.text), _open))


## What _folding worked out, shown.
func _take_fold(folded: Array) -> void:
	_display = folded[0]
	_folds = folded[1]
	_folded = int(folded[2])
	_listing = int(folded[3])


## Whether the results fold (_fold), with [param typed] in the search.
func _folds_listed(typed: String) -> bool:
	var asked: String = " %s " % PartLibrary.in_ldraw_words(typed)
	return _guesses.is_empty() and not _listing_set and _category != RECENT \
		and _category != FAVOURITES and _category != FITS and _category != NEW \
		and not asked.contains(" print ") and not asked.contains(" sticker ")


## What _fold shows of [param results], with [param folds], those of [param
## open] opened: [the tiles in order, part id -> the tiles folded under it,
## how many are, the listing they are marked as]. [param listed] are the parts
## _find marked as [param listed_as]'s, and [param listing] the last listing's
## mark. Of nothing but what it is given, as a search on a worker asks (_seek).
static func _folding(results: Array[PartLibrary.PartInfo], listed: Array[PartLibrary.PartInfo],
		listed_as: int, listing: int, folds: bool, open: Dictionary) -> Array:
	var display: Array[PartLibrary.PartInfo] = []
	var folded_under: Dictionary = {}
	var folded: int = 0
	if not folds:
		display = results.duplicate()
		return [display, folded_under, folded, listing]
	# Each listed part marked as this listing's, and each folded one as its
	# folded, where a dictionary entry for each of twenty thousand took
	# longer than the search.
	listing += 1
	if not is_same(listed, results):
		for info: PartLibrary.PartInfo in results:
			info.listed_in = listing
	else:
		listing = listed_as
	var groups: Dictionary = {}     ## PartInfo -> [its prints and assemblies listed]
	for info: PartLibrary.PartInfo in results:
		var of: PartLibrary.PartInfo = info.folds_under()
		if of == null or of.listed_in != listing:
			continue
		info.listed_in = -listing
		var into: Variant = groups.get(of)
		if into == null:
			into = []
			groups[of] = into
		(into as Array).append(info)
	for info: PartLibrary.PartInfo in results:
		if info.listed_in == -listing:
			continue
		display.append(info)
		if groups.is_empty() or not groups.has(info):
			continue
		var under: Array = groups[info]
		for n: int in under.size():
			var one: PartLibrary.PartInfo = under[n]
			if not one.whole_of.is_empty():
				display.append(one)
				under.remove_at(n)
				break
		if under.is_empty():
			continue
		folded_under[info.id] = under
		folded += under.size()
		if open.has(info.id):
			for one: PartLibrary.PartInfo in under:
				display.append(one)
	return [display, folded_under, folded, listing]


## Open the tiles folded under [param part_id], or fold them again, where the
## grid stands.
func toggle_fold(part_id: String) -> void:
	# A key's search being made on a worker listed first: it marks the parts.
	_settle_seek()
	if not _folds.has(part_id):
		return
	if _open.has(part_id):
		_open.erase(part_id)
	else:
		_open[part_id] = true
	var at: int = _scroll.scroll_vertical
	var keep: int = maxi(_shown, _coming)
	_hold_page(0)
	_keep_tiles()
	_cells.clear()
	_shown = 0
	_fold()
	var through: int = _display.find(library.parts.get(part_id)) + 1
	if _open.has(part_id):
		through += (_folds[part_id] as Array).size()
	_show_more(maxi(keep, through))
	_scroll.set_deferred("scroll_vertical", at)


## Add the next page of cells. Called on first fill and again whenever
## the scroll reaches the end, so the whole result set is reachable
## without ever building 28,000 controls.
func _show_more(most: int = PAGE) -> void:
	var limit: int = mini(_shown + most, _display.size())
	# A tile kept showing a part this page does not list is free to show another.
	if not _reusable.is_empty():
		var wanted: Dictionary = {}
		for n: int in range(_shown, limit):
			wanted[_display[n].id] = true
		for id: String in _reusable.keys():
			if not wanted.has(id):
				_spare.append(_reusable[id])
				_reusable.erase(id)
	while _shown < limit:
		var key: String = _result_keys[_shown] if _listing_set else ""
		var cell: Control = _make_row(_display[_shown], key) if _list.button_pressed \
			else _tile_for(_display[_shown], key)
		if not key.is_empty() and _step_keys.has(key):
			_mark_step(cell)
		if cell.get_parent() != _grid:
			_grid.add_child(cell)
		if cell.get_index() != _shown:
			_grid.move_child(cell, _shown)
		_shown += 1
	_put_by_unused()
	_tell_apart()
	_update_status()


## A tile of the booklet's step, marked: a line of the accent along its
## top (down a row's side), and said first on its tooltip.
func _mark_step(cell: Control) -> void:
	var mark := ColorRect.new()
	mark.color = Look.ACCENT
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _list.button_pressed:
		mark.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		mark.offset_right = _z(3)
	else:
		mark.set_anchors_preset(Control.PRESET_TOP_WIDE)
		mark.offset_bottom = _z(3)
	cell.add_child(mark)
	cell.set_meta("in_step", true)
	if _booklet != null:
		cell.set_meta("plain_tip", "In step %d of %s\n%s" % [_step + 1, _booklet.name,
			str(cell.get_meta("plain_tip", ""))])
		cell.tooltip_text = "In step %d of %s\n%s" % [_step + 1, _booklet.name, cell.tooltip_text]


## Names told apart again (_tell_apart) at the end of the frame, their tiles
## laid out: told apart only as they were made, at the width a tile is made
## at beside tiles laid out at theirs, two read alike with no number after
## them (3660e and 76959, "Slope 45 2×2 …Round Bot…") and others had one they
## did not need (bintiles, 2026-11-05).
func _tell_apart_soon() -> void:
	if _retelling:
		return
	_retelling = true
	_tell_apart_later.call_deferred()


func _tell_apart_later() -> void:
	_retelling = false
	if _grid != null:
		_tell_apart()


## A telling apart asked for at the end of the frame (_tell_apart_soon).
var _retelling: bool = false


## Where each of names [param words] parts from the name nearest it, the word
## its last line goes on from (_tell_apart): of nothing but what it is given,
## as a search on a worker asks (_named_ahead).
static func _parting(words: Array[PackedStringArray]) -> PackedInt32Array:
	var keys := PackedStringArray()
	for each: PackedStringArray in words:
		keys.append("\u0001".join(each))
	var order: Array = range(words.size())
	order.sort_custom(func(a: int, b: int) -> bool: return keys[a] < keys[b])
	var from := PackedInt32Array()
	from.resize(words.size())
	for n: int in range(1, order.size()):
		var a: int = order[n - 1]
		var b: int = order[n]
		var same: int = 0
		while same < mini(words[a].size(), words[b].size()) and words[a][same] == words[b][same]:
			same += 1
		# A name the other runs on from is told by its own end: "Double
		# Convex" beside "Double Convex with 45 Corner" goes on from "Convex",
		# where it parts from "Double Concave".
		if same < words[a].size():
			from[a] = maxi(from[a], same)
		if same < words[b].size():
			from[b] = maxi(from[b], same)
	return from


## Tiles whose names begin alike tell themselves apart: a name cut short
## goes on from the word where it parts from the one nearest it. Searching
## "slope 45 2x2", seven inverted slopes each read "Slope 45 2×2 Inverted
## wit…"; now "…Medium Holes", "…without Inner…". Sorted word by word, the
## name sharing most of a name's words is beside it. Any still alike end
## in their numbers.
func _tell_apart() -> void:
	var labels: Array[Label] = []
	var words: Array[PackedStringArray] = []
	var numbers := PackedStringArray()
	for cell: Node in _grid.get_children():
		if cell.has_meta("name_label"):
			var label: Label = cell.get_meta("name_label")
			labels.append(label)
			words.append(str(label.get_meta("name")).split(" ", false))
			numbers.append(str(cell.get_meta("part", "")))
	# A first page still coming in (_shown_at_once) is told apart whole, as
	# its tiles will be once they are in: a name in sight reads as it will then.
	var coming := PackedStringArray()
	if _coming > labels.size() and not labels.is_empty() and labels.size() == _shown:
		for n: int in range(labels.size(), mini(_coming, _display.size())):
			coming.append(said_name(_display[n]))
			words.append(coming[coming.size() - 1].split(" ", false))
	var from: PackedInt32Array = _parting(words)
	# Each fitted from there, alone; then two that still read alike, "…Round
	# Bot…" from two names, end in their numbers: how a builder tells 3660e
	# from 76959 anyway. Each name fitted here, once, and again only for its
	# number (_name_text keeps what it fitted): a tile bound to a new part
	# was fitted as bound and then once or twice more here, 130 fits a page.
	var alone := PackedStringArray()
	var alike: Dictionary = {}
	for n: int in labels.size():
		labels[n].set_meta("from", from[n])
		var text: String = _name_text(labels[n], _name_width(labels[n]), "")
		alone.append(text)
		alike[text] = int(alike.get(text, 0)) + 1
	for k: int in coming.size():
		var text: String = _fitted_name(coming[k], "", from[labels.size() + k], labels[0],
			_name_width(labels[0]))
		alike[text] = int(alike.get(text, 0)) + 1
	for n: int in labels.size():
		var label: Label = labels[n]
		var number: String = numbers[n] if int(alike[alone[n]]) > 1 else ""
		label.set_meta("number", number)
		var text: String = alone[n] if number.is_empty() \
			else _name_text(label, _name_width(label), number)
		if label.text != text:
			label.text = text


func _update_status() -> void:
	_say_status()
	_fit_foot_line()


func _say_status() -> void:
	var total: int = _display.size()
	# A first page still coming in (_shown_at_once) is said as shown.
	var shown: int = maxi(_shown, _coming)
	if _listing_set:
		_status.text = ("%s, the step's %d first, then the most held" % [Counted.of(total, "kind"),
			_step_keys.size()] if not _step_keys.is_empty()
			and _search.text.strip_edges().is_empty() and _category == "All"
			else "%s, by part and colour, the most first" % Counted.of(total, "kind")
			if _search.text.strip_edges().is_empty() and _category == "All"
			else "%s of the set's match" % Counted.of(total, "kind") if total > 0
			else "none of the set's parts match")
		if shown < total:
			_status.text += " — scroll for more"
		_status.tooltip_text = "All parts, on the line at the top, gives every part again"
		return
	if not _guesses.is_empty():
		_status.text = "From your photo, most likely first, as Brickognize sees it" + (
			"" if _guessed_colour.is_empty() else ", in %s" % _guessed_colour)
		_status.tooltip_text = _guessed_note
		return
	if _category == PALETTES:
		_say_palettes()
		return
	if _category == TECHNIQUES:
		_status.text = "nothing matches" if _techniques_shown == 0 else (
			"%s: choose one to hold it whole" % Counted.of(_techniques_shown, "worked construction"))
		_status.tooltip_text = Keymap.filled("{rotate_held|turns what is held}, a click puts it down, Esc puts it away", true)
		return
	if _category == FITS and _fits_of.is_empty():
		_status.text = "Select a part, or take one in hand, then choose Fits to see what fits it."
		_status.tooltip_text = ""
		return
	if _category == LIKE and _like_of.is_empty():
		_status.text = "Select a part, or take one in hand, then choose Like this to see parts like it."
		_status.tooltip_text = ""
		return
	if _category == LIKE and _like_waiting:
		_status.text = "Reading the parts' sizes and kinds…"
		_status.tooltip_text = ""
		return
	# The words typed there narrow it, and are said with it.
	var words: String = _search.text.strip_edges()
	# None, with nothing else left out (Only parts made in it, Prints cleared).
	var none: bool = total == 0 and not _only_made.button_pressed and _prints.button_pressed
	if _category == LIKE and (total > 0 or none and not words.is_empty()):
		var like: PartLibrary.PartInfo = library.parts.get(_like_of)
		var named: String = tile_name(like) if like != null else _like_of
		if total == 0:
			_status.text = "No part like %s has “%s”" % [named, words]
		elif words.is_empty():
			_status.text = ("Parts like %s: its size and kind first; a tap swaps the selection"
				if by_finger else "Parts like %s: its size and kind first; a click swaps the selection") \
				% named
		else:
			_status.text = ("Parts like %s, with “%s”: its size and kind first; a tap swaps the selection"
				if by_finger
				else "Parts like %s, with “%s”: its size and kind first; a click swaps the selection") \
				% [named, words]
		_status.tooltip_text = ("Five of its size and kind, then the rest of its size by use, nearby kinds "
			+ "among them, then its kind in other sizes; its prints folded under it")
		return
	if _category == FITS and (total > 0 or none and not words.is_empty()):
		var about: PartLibrary.PartInfo = library.parts.get(_fits_of[0])
		var what: String = tile_name(about) if _fits_of.size() == 1 and about != null \
			else "the %d parts selected" % _fits_of.size()
		if total == 0:
			_status.text = "Nothing that fits %s has “%s”" % [what, words]
		elif words.is_empty():
			_status.text = "What fits %s, the best fits first" % what
		else:
			_status.text = "What fits %s, with “%s”, the best fits first" % [what, words]
		_status.tooltip_text = ("A pin in its holes, a bar in its clip, the other half of a hinge, "
			+ "then what sits on its studs, the most used first")
		return
	if total == 0 and _category == RECENT and _search.text.strip_edges().is_empty():
		_status.text = "The parts you choose will be here, newest first."
	elif total == 0 and _category == FAVOURITES and _search.text.strip_edges().is_empty():
		_status.text = "Right-click any part to keep it here."
	elif total > 0 and _category == NEW and not _only_made.button_pressed:
		_status.text = "%s first made in %d or %d, the newest first%s" % [Counted.of(total, "part"),
			_new_latest - NEW_YEARS + 1, _new_latest, "" if shown >= total else " — scroll for more"]
	elif total == 0 and _only_made.button_pressed:
		_status.text = "No part here is known to be made in %s" % library.color(_selected_color).name
	elif total == 0:
		_status.text = "nothing matches"
	elif _only_made.button_pressed:
		_status.text = "%s made in %s%s" % [Counted.of(total, "part"),
			library.color(_selected_color).name, "" if shown >= total else " — scroll for more"]
	elif shown >= total:
		_status.text = Counted.grouped(total, "part")
	else:
		_status.text = "Showing %s of %s — scroll for more" % [
			_comma(shown), _comma(total)]
	# What the tiles hold folded: said where nothing else is, on one line.
	if _folded > 0 and _set_aside == 0:
		_status.text += ("\n1 more folded under its part: press +" if _folded == 1
			else "\n%s more folded under their parts: press +" % _comma(_folded))

	# Where the rest went. Only on the default view, since that is the
	# only place anything is held back.
	if _set_aside > 0:
		# One line: as two it took a row from the parts it is about.
		_status.text += "\nStickers and retired parts: search finds them."
		_status.tooltip_text = "%s stickers and retired parts" % _comma(_set_aside)
	if _set_aside == 0:
		_status.tooltip_text = ("%s parts can be placed in this build"
			% _comma(_offerable))
	# A number typed that names a part this build cannot place: said, or the
	# first tile reads as the answer. A web export without its parts served
	# offered 6157 nowhere, and "6157" led with a minifigure leg whose shop
	# number has it in it (the CAD task test, 2026-10-16).
	var typed: String = _search.text.strip_edges().to_lower()
	var named: PartLibrary.PartInfo = library.parts.get(typed) if library != null else null
	if named != null and not named.reachable:
		_status.text = "%s is not in this build of the app\n%s" % [typed, _status.text]
	# A sub-assembly of the model asked for by its name: the bin holds parts,
	# and "Bumper", just made, found 39 parts called bumper and not it, where
	# Studio's palette lists a model's own sub-models (ux13's walk, p7). Said
	# first, with where another copy of it comes from.
	var own: String = _own_assembly_named(typed)
	_own_named = own
	_own_row.visible = not own.is_empty()
	if not own.is_empty():
		_own_row.text = "“%s”, this model's sub-assembly: put another down" % own
		_own_row.tooltip_text = ("A copy of “%s” in hand: each click puts one down, Esc stops. "
			+ "Each is a copy of it, and an edit inside one changes them all") % own
		_status.text = ("“%s” is a sub-assembly of this model: the row above puts another down\n%s") \
			% [own, _status.text]


## The model's sub-assembly called [param typed] (any case), as it is
## written; "" for none. Read from the parts' paths once a revision, each
## path once: a keystroke after an edit reads every part's two fields and
## no more (timed on Orthanc by ux12_walk_probe's UX13 checks).
func _own_assembly_named(typed: String) -> String:
	var world: BrickWorld = builder.world if builder != null else null
	if typed.is_empty() or world == null:
		return ""
	if _assembly_names_at != world.revision or _assembly_names_of != world.get_instance_id():
		_assembly_names_at = world.revision
		_assembly_names_of = world.get_instance_id()
		_assembly_names = {}
		var seen: Dictionary = {}
		for brick: BrickWorld.Brick in world.bricks():
			var path: String = brick.unit if not brick.unit.is_empty() else brick.group
			if path.is_empty() or seen.has(path):
				continue
			seen[path] = true
			for segment: String in Assemblies.segments(path):
				var def: String = Assemblies.definition(segment)
				if not def.is_empty():
					_assembly_names[def.to_lower()] = def
	return str(_assembly_names.get(typed, ""))


## The sub-assembly the search names now, and the row that puts another down.
var _own_named: String = ""
var _own_row: Button


## The model's sub-assemblies by name, lowercase -> as written, and the
## world and revision they were read at (_own_assembly_named).
var _assembly_names: Dictionary = {}
var _assembly_names_at: int = -1
var _assembly_names_of: int = 0


## A tile for [param info]; for a set's, in its own colour and counting
## what is left of [param key], its part and colour.
func _make_cell(info: PartLibrary.PartInfo, key: String = "") -> Control:
	var button: Button = _new_tile()
	_bind_tile(button, info, key)
	return button


## A tile, made once and bound to a part (_bind_tile) each time a list shows
## one where it stands (_show_more).
func _new_tile() -> Button:
	var button: Button = _new_part_button()
	button.custom_minimum_size = Vector2(_tile_wide(), _z(84))

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 0)
	button.add_child(box)

	# Its size is the cell's, never the picture's, so nothing moves when
	# the picture lands.
	var image := ThumbTile.new()
	image.custom_minimum_size = Vector2(0, _z(52))
	image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(image)
	button.set_meta("tile", image)

	# Its name, in two lines under the picture: a tile said only its number,
	# and a person new to LDraw's numbers hovered each to learn that 3710 is
	# a plate 1 x 4 (appux371 A4). The number is on its tooltip.
	var label := Label.new()
	button.set_meta("name_label", label)
	# Said already, before it is fitted: a line of it is no name of its own.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.clip_text = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# Eleven, not nine: at a laptop's 0.92 nine was eight pixels high.
	label.add_theme_font_size_override("font_size", ceili(_z(11)))
	# Brighter than the number was: words are read, a number glanced at.
	label.modulate = Color(1, 1, 1, 0.86)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.custom_minimum_size.y = _name_tall()
	# Fitted to the tile's width as it is laid out (_bind_tile fits it to the
	# width a tile is made at, so its first frame already reads), and told
	# apart from the names beside it again at that width.
	label.resized.connect(func() -> void:
		_fit_name(label, label.size.x)
		_tell_apart_soon())
	if by_finger:
		# A part with prints folded under it has its "+N" at the foot's right
		# end, a fingertip (_fold_badge): the name keeps to the room beside
		# it, shown only on such a tile (_bind_tile), a word or more
		# (_tile_wide). Hidden, the name has the foot's width, as it had
		# alone under the picture. Over the picture's foot instead, the "+N"
		# was where a finger taps a tile, and a tap on a part unfolded its
		# prints (wide150b).
		var foot := HBoxContainer.new()
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_theme_constant_override("separation", 0)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(label)
		var beside := Control.new()
		beside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beside.custom_minimum_size.x = least + _z(2.0)
		beside.visible = false
		foot.add_child(beside)
		box.add_child(foot)
		button.set_meta("beside", beside)
	else:
		box.add_child(label)

	# A star in the corner for a part kept in Favourites.
	var star: TextureRect = Icons.picture(STAR, _z(14.0), Icons.density(self))
	star.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	star.offset_left = -_z(18.0)
	star.offset_right = -_z(4.0)
	star.offset_top = _z(4.0)
	star.offset_bottom = _z(18.0)
	star.visible = false
	button.add_child(star)
	button.set_meta("star", star)
	button.set_meta("made_as", _tile_kind())
	return button


## What a tile is made for: the bin's zoom, a finger's or the mouse's, and the
## screen's density. A tile made for another is not bound again.
func _tile_kind() -> Array:
	return [zoom, by_finger, least, Icons.density(self)]


## [param button], a tile (_new_tile), showing [param info]; for a set's, in
## its own colour and counting what is left of [param key], its part and
## colour. Whatever part it showed before, it shows this one as a tile made
## for it does.
func _bind_tile(button: Button, info: PartLibrary.PartInfo, key: String = "") -> void:
	var colour: int = Collection.colour_of(key) if not key.is_empty() else _selected_color
	_bind_part_button(button, info, key, colour)
	# A print or sticker made here is drawn with its picture. The face it is
	# on is a surface of its own, which a plain picture leaves out: under My
	# prints every tile was a hole where its print should be.
	var made_print: bool = info.category in [PartPrints.MY_PRINTS, PartPrints.MY_STICKERS]
	var image: ThumbTile = button.get_meta("tile")
	# Until its picture is drawn, the part drawn from what the catalogue
	# says of it: its footprint, height, studs and colour (PartSketch). On
	# the web a picture is a fetch and a render away, and the tiles were
	# grey squares eight seconds in (appux371 A4).
	image.show_part(info.id, colour, made_print)
	image.sketch = info
	image.sketch_colour = _sketch_colour(colour)
	image.plan_sketch(_plans.get(info.id, []), _planned_in, _planned_colour)

	var label: Label = button.get_meta("name_label")
	label.set_meta("name", said_name(info))
	label.set_meta("after", str(button.get_meta("after")))
	# Fitted as it is told apart from the tiles beside it, once (_tell_apart,
	# after every tile of the page is bound: _show_more).
	label.remove_meta("from")
	label.remove_meta("number")
	if button.has_meta("beside"):
		(button.get_meta("beside") as Control).visible = _folds.has(info.id)

	(button.get_meta("star") as Control).visible = PartShelf.is_favourite(info.id)
	# Its "+N", kept hidden while its part has nothing folded under it: made
	# and freed as each list came, a page's held 3 to 5 ms of a key's frame
	# where many parts have prints ("slope", "tile", "wedge"; bintiles,
	# 2026-11-05).
	var badge: Button = button.get_meta("badge") if button.has_meta("badge") else null
	if _folds.has(info.id):
		if badge == null:
			badge = _new_fold_badge()
			button.add_child(badge)
			button.set_meta("badge", badge)
		_bind_fold_badge(badge, info)
		badge.visible = true
	elif badge != null:
		badge.visible = false

	_cells[info.id] = image
	if thumbnails:
		var ready_now: ImageTexture = thumbnails.peek(info.id, colour, made_print)
		if ready_now:
			image.show_picture(ready_now, false)
	# A set's: a palette's tile is a part and colour too, and counts nothing.
	if not key.is_empty() and _listing_set:
		_show_count(button)


## A row of the list for [param info] (List, at the bin's foot), as a details
## view lists files: its picture small, its name, its number, its size in
## studs and how many colours it was made in, a set's count after its name.
## LDCad and a file window list so; a tile shows a dozen where rows show
## twenty and more (appux371 A4's unbuilt half). Everything a tile does, it
## does: a click, a drag, a double-click, a right-click, the "+N" of what is
## folded under it.
func _make_row(info: PartLibrary.PartInfo, key: String = "") -> Control:
	var colour: int = Collection.colour_of(key) if not key.is_empty() else _selected_color
	var button: Button = _part_button(info, key, colour)
	var tall: float = maxf(_z(ROW), least)
	button.custom_minimum_size = Vector2(0, tall)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A table's row, not a stack of buttons: lit as a menu's row is under the
	# pointer, and every other one a shade lighter to follow across.
	var striped: bool = _grid.get_child_count() % 2 == 1
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, _row_look(state, striped))
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = _z(2)
	line.offset_right = -_z(4)
	line.add_theme_constant_override("separation", int(_z(6)))
	button.add_child(line)

	var made_print: bool = info.category in [PartPrints.MY_PRINTS, PartPrints.MY_STICKERS]
	var image := ThumbTile.new(info.id, colour, made_print)
	image.custom_minimum_size = Vector2(tall - _z(2), tall - _z(2))
	image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	image.sketch = info
	image.sketch_colour = _sketch_colour(colour)
	line.add_child(image)
	button.set_meta("tile", image)
	# Its prints' count, in a column of its own so the names line up.
	var fold_wide: float = maxf(least, ceilf(_z(30.0)))
	if _folds.has(info.id):
		var badge: Button = _fold_badge(info)
		badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
		badge.flat = true
		badge.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# No button's margins: a row with prints is as tall as one without.
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			badge.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		badge.add_theme_color_override("font_color", Look.ACCENT)
		badge.add_theme_color_override("font_hover_color", Look.ACCENT_HOVER)
		badge.add_theme_color_override("font_pressed_color", Look.ACCENT_HOVER)
		badge.custom_minimum_size = Vector2(fold_wide, 0)
		badge.size_flags_vertical = Control.SIZE_FILL
		line.add_child(badge)
	else:
		var gap := Control.new()
		gap.custom_minimum_size.x = fold_wide
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(gap)

	var title := Label.new()
	title.set_meta("name", said_name(info))
	title.set_meta("after", str(button.get_meta("after")))
	title.set_meta("lines", 1)
	button.set_meta("name_label", title)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(title)
	var studs: Vector2i = top_studs(info)
	var made: String = "" if info.colors.is_empty() else Counted.of(info.colors.size(), "colour")
	var cells: Array[Label] = [title]
	for words: String in [info.id, "%d×%d" % [studs.x, studs.y], made]:
		var cell := Label.new()
		cell.text = words
		cell.modulate = Color(1, 1, 1, 0.62)
		cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(cell)
		cells.append(cell)
	# Columns that line up down the list: each as wide as its widest likely.
	var font: Font = title.get_theme_font("font")
	for n: int in range(1, cells.size()):
		cells[n].custom_minimum_size.x = ceilf(font.get_string_size(
			["30000pr0001", "16×16", "99 colours"][n - 1], HORIZONTAL_ALIGNMENT_LEFT, -1,
			ceili(_z(11))).x)
	for cell: Label in cells:
		cell.add_theme_font_size_override("font_size", ceili(_z(11)))
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.modulate = Color(1, 1, 1, 0.9)
	_fit_name(title, _name_width(title))
	title.resized.connect(func() -> void: _fit_name(title, title.size.x))

	var star: TextureRect = Icons.picture(STAR, _z(12.0), Icons.density(self))
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star.visible = PartShelf.is_favourite(info.id)
	line.add_child(star)
	button.set_meta("star", star)

	_cells[info.id] = image
	if thumbnails:
		var ready_now: ImageTexture = thumbnails.peek(info.id, colour, made_print)
		if ready_now:
			image.show_picture(ready_now, false)
	# A set's: a palette's tile is a part and colour too, and counts nothing.
	if not key.is_empty() and _listing_set:
		_show_count(button)
	return button


## How tall a row of the list is, in the desktop's units: a line of its
## eleven-point words and no more, so twenty rows and more are in sight in
## a laptop's bin.
const ROW := 17.0

var _row_looks: Dictionary = {}


## A list row's face in [param state]: nothing, a faint stripe on every
## other row, [constant Look.ROW_LIT] edged in the accent under the pointer
## or the keys, and the accent's own tint for the part in hand.
func _row_look(state: String, striped: bool) -> StyleBox:
	var key: String = "%s/%s" % [state, striped]
	if _row_looks.has(key):
		return _row_looks[key]
	var face := StyleBoxFlat.new()
	face.set_content_margin_all(0)
	face.set_corner_radius_all(2)
	face.bg_color = Color(1, 1, 1, 0.035 if striped else 0.0)
	match state:
		"hover", "focus":
			face.bg_color = Look.ROW_LIT if state == "hover" else Color(0, 0, 0, 0)
			face.border_color = Look.ACCENT
			face.set_border_width_all(1)
		"pressed", "hover_pressed":
			face.bg_color = Color(Look.ACCENT, 0.22 if state == "pressed" else 0.3)
			face.border_color = Look.ACCENT
			face.set_border_width_all(1)
	_row_looks[key] = face
	return face


## The button a tile or a row is made on: what it says, what a click, a drag
## and a right-click on it do, and [code]"after"[/code], what its name ends
## in: a set's count, or how sure a photo's answer is.
func _part_button(info: PartLibrary.PartInfo, key: String, colour: int) -> Button:
	var button: Button = _new_part_button()
	_bind_part_button(button, info, key, colour)
	return button


## A part's button, a tile's or a row's, made once: what it does is asked of
## the part it shows (_bind_part_button) as it is pressed, so a tile bound to
## another part by the next key typed does what that part's does.
func _new_part_button() -> Button:
	var button := Button.new()
	button.toggle_mode = true
	# The pointing hand Cursors gives every button, given before it is in the
	# window: given as it came in, each asked the window what the pointer is
	# over, 0.75 ms a "+N" a key made (Control.set_default_cursor_shape).
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# Clicked, a tile kept the keys: the arrows then walked the focus round
	# the grid, and Right never reached the timeline (the CAD task test,
	# 2026-10-16). So a click leaves the keys with the model, and only Tab
	# and the arrows bring them here, where Return takes the part.
	FocusGuard.by_keyboard(button)
	button.add_theme_stylebox_override("focus", FocusGuard.ring())
	button.pressed.connect(_on_cell_pressed.bind(button))
	# Read while the pointer or the keys are on it, off the frame, before it
	# is taken: taken, its first aim read its shape for its hinges on the
	# click's frame, 25 to 60 ms of a Technic beam's (PartLibrary.read_ahead).
	button.mouse_entered.connect(_read_ahead_of.bind(button))
	button.focus_entered.connect(_read_ahead_of.bind(button))
	button.gui_input.connect(func(event: InputEvent) -> void:
		_cell_input(button, str(button.get_meta("part", "")), event))
	return button


## [param button] (_new_part_button) made [param info]'s, in [param colour];
## for a set's, its [param key], its part and colour.
func _bind_part_button(button: Button, info: PartLibrary.PartInfo, key: String,
		colour: int) -> void:
	# The app's one name for the part (PartWords.shown): LDraw's padded
	# "Brick  1 x  2" read as a typo, and its tidied "Brick 1 x 2" was a
	# second spelling beside the tile's "Brick 1×2".
	var named: String = PartWords.shown(info.name, info.id)
	button.tooltip_text = "%s\n%s\n%s" % [info.id, named, size_words(info)]
	# The id, on the button, rather than read back out of the tooltip.
	# The tooltip starts with the id and then a newline, so matching it
	# by prefix lights 30055 when you pick 3005 — and there is no reason
	# for a lookup to go through a string meant for a person.
	button.set_meta("part", info.id)
	# Its title, as a screen reader says it, and its number and size after.
	button.accessibility_name = "%s, %s" % [named, info.id]
	button.accessibility_description = size_words(info)
	button.button_pressed = info.id == _selected_part and colour == _selected_color
	button.tooltip_text += "\nRight-click to keep it in Favourites, or drag it onto the model"

	button.set_meta("after", "")
	# What the part it showed before left on it: a set's key and count, a
	# drag's tooltip put by.
	for left: StringName in [&"key", &"plain_tip", &"left", &"tip", &"entry"]:
		button.remove_meta(left)
	if not key.is_empty():
		var colour_named: PartLibrary.BrickColor = library.color(colour)
		button.tooltip_text = "%s\n%s" % [colour_named.name.replace("_", " ") if colour_named != null
			else "colour %d" % colour, button.tooltip_text]
		button.accessibility_name = "%s, %s" % [button.accessibility_name, colour_named.name.replace("_", " ")
			if colour_named != null else "colour %d" % colour]
		button.set_meta("key", key)
		button.set_meta("plain_tip", button.tooltip_text)
		if _listing_set:
			button.set_meta("after", "  " + count_words(_set_bin.left(key, _used) if _set_bin != null else 0))
	if _guesses.has(info.id):
		button.set_meta("after", "  %d%%" % roundi(float(_guesses[info.id]) * 100.0))
		button.tooltip_text = "Brickognize is %d%% sure of it\n%s" % [
			roundi(float(_guesses[info.id]) * 100.0), button.tooltip_text]


## A tile or a row pressed: its part taken, a set's in its own colour.
func _on_cell_pressed(button: Button) -> void:
	var key: String = str(button.get_meta("key", ""))
	# A palette's tile: the entry Take out and the rest act on (palettes).
	_shelf_chosen = str(button.get_meta("entry", ""))
	if not _shelf_chosen.is_empty():
		_light_entry(_shelf_chosen)
	_on_part(str(button.get_meta("part", "")), Collection.colour_of(key) if not key.is_empty() else -1)


func _read_ahead_of(button: Button) -> void:
	library.read_ahead(str(button.get_meta("part", "")))


## How many lines a tile's name has at most.
const NAME_LINES := 2

## The name a tile shows: what LDraw calls the part, with its padding and
## its brackets taken out, its sizes as builders write them (1×2) and a
## slope called a slope: "Plate 1×2", "Brick 1×1 with Stud on 1 Side",
## "Slope 45 2×2". The whole name and the number are on its tooltip. One
## of your own prints is called what you called it.
static func tile_name(info: PartLibrary.PartInfo) -> String:
	if info.id.begins_with("bw-"):
		var given: String = PartPrints.given_name(info.name)
		if not given.is_empty():
			return given
	# The app's one name for a part (PartWords.english), its brackets left
	# to the tooltip.
	var name: String = PartWords.english(info.name)
	var bare: String = BRACKETED.sub(name, "", true)
	if not bare.strip_edges().is_empty():
		name = bare
	return PartWords.english(name)


## [param info]'s tile name in the language in use, as LEGO's own sites
## word it (PartWords: "Brique 1×2"), or as tile_name has it where the
## glossary cannot say it whole, in English as it is; one a person named,
## as they named it. Said before it is fitted to its tile, as a name cut to
## its tile's lines is no name to translate.
static func said_name(info: PartLibrary.PartInfo) -> String:
	var name: String = tile_name(info)
	if info.id.begins_with("bw-"):
		return name
	var said: String = PartWords.part(name, Language.current())
	return name if said.is_empty() else said


## What a name puts in brackets, "(Thick C-Clip)", which a tile leaves to
## its tooltip.
static var BRACKETED := RegEx.create_from_string("\\s*[(\\[][^)\\]]*[)\\]]")


## [param label]'s name in its lines at [param width]: broken between words,
## and the last line cut with an ellipsis where the name runs on, with the
## set's count or the photo's certainty after it. Worked out here rather than
## by the label's own wrapping, so what a tile shows is its text, word for
## word (bin_names_probe reads it).
func _fit_name(label: Label, width: float) -> void:
	if width <= 1.0:
		return
	var text: String = _name_text(label, width, str(label.get_meta("number", "")))
	if label.text != text:
		label.text = text


## What [param label] reads at [param width], [param number] after its name.
## Fitted once for a name, its end and its width: a part listed again by the
## next key typed reads as it did (fit_lines measures a name a word and then a
## letter at a time, 70 us a tile, three times a tile made).
func _name_text(label: Label, width: float, number: String) -> String:
	var after: String = (" " + number if not number.is_empty() else "") + str(label.get_meta("after", ""))
	return _fitted_name(str(label.get_meta("name", "")), after, int(label.get_meta("from", 0)), label,
		width)


## [param name], [param after] after it, fitted as [param label] fits its own
## at [param width], cut from word [param from] (_name_text): of a tile not
## yet in, as the label of one that is.
func _fitted_name(name: String, after: String, from: int, label: Label, width: float) -> String:
	var font: Font = label.get_theme_font("font")
	var size: int = label.get_theme_font_size("font_size")
	var lines: int = int(label.get_meta("lines", NAME_LINES))
	var asked: String = _fit_key(name, after, width, lines, from, size, font)
	var fitted: Variant = _fitted.get(asked)
	if fitted == null:
		fitted = fit_lines(name, after, font, size, width, lines, from)
		if _fitted.size() >= FITTED_MOST:
			_fitted.clear()
		_fitted[asked] = fitted
	return fitted


## Names fitted (_name_text), and how many are kept.
var _fitted: Dictionary = {}
const FITTED_MOST := 4096


## What a name fitted is kept under (_fitted).
static func _fit_key(name: String, after: String, width: float, lines: int, from: int, size: int,
		font: Font) -> String:
	return "%s\u0001%s\u0001%.6f\u0001%d\u0001%d\u0001%d\u0001%d" % [name, after, width, lines, from, size,
		font.get_instance_id()]


## The width a name is fitted to: its label's, or before it is laid out the
## width a tile is made at, or a row's name about half the bin's.
func _name_width(label: Label) -> float:
	if label.size.x > 1.0:
		return label.size.x
	return _tile_wide() - _z(6) if int(label.get_meta("lines", NAME_LINES)) > 1 \
		else maxf(_scroll.size.x * 0.5, _z(120))


## [param name] broken into at most [param lines] lines of [param width] in
## [param font] at [param size], whole words to a line, the last line cut
## with "…" where the name runs on, and [param after] at the end of it.
## Cut, its last line starts at word [param from] where that is further
## on: where the name parts from a tile's beside it (_tell_apart). Measured
## by [param wide] where it is given, as a worker measures (_named_ahead).
static func fit_lines(name: String, after: String, font: Font, size: int, width: float,
		lines: int, from: int = 0, wide: Callable = Callable()) -> String:
	if not wide.is_valid():
		wide = func(text: String) -> float:
			return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var wrapped := PackedStringArray()
	for word: String in name.split(" ", false):
		var at: int = wrapped.size() - 1
		if at >= 0 and float(wide.call("%s %s" % [wrapped[at], word])) <= width:
			wrapped[at] = "%s %s" % [wrapped[at], word]
		else:
			wrapped.append(word)
	if wrapped.is_empty():
		wrapped.append("")
	var last: int = wrapped.size() - 1
	if wrapped.size() <= lines and float(wide.call(wrapped[last] + after)) <= width:
		wrapped[last] = wrapped[last] + after
		return "\n".join(wrapped)
	if wrapped.size() < lines:
		wrapped.append(after.strip_edges())
		return "\n".join(wrapped)
	var kept: PackedStringArray = wrapped.slice(0, lines - 1)
	var rest: String = " ".join(wrapped.slice(lines - 1))
	var words: PackedStringArray = name.split(" ", false)
	if from > " ".join(kept).split(" ", false).size() and from < words.size():
		rest = "…" + " ".join(words.slice(from))
		if float(wide.call(rest + after)) <= width:
			kept.append(rest + after)
			return "\n".join(kept)
	# The most of it that fits, found by halves: a character at a time
	# measured a long name forty times over.
	var room: float = width - float(wide.call("…" + after))
	var fits: int = 0
	var over: int = rest.length() + 1
	while over - fits > 1:
		var middle: int = (fits + over) / 2
		if float(wide.call(rest.left(middle))) <= room:
			fits = middle
		else:
			over = middle
	rest = rest.left(fits)
	kept.append(rest.strip_edges() + "…" + after)
	return "\n".join(kept)


## The colour a tile's stand-in is drawn in: the one in hand, as its
## picture will be.
func _sketch_colour(code: int = -1) -> Color:
	var colour: PartLibrary.BrickColor = library.color(_selected_color if code < 0 else code) \
		if library != null else null
	return colour.shown if colour != null else Color(0.6, 0.6, 0.6)


## The count in a tile's corner of the prints, stickers and assemblies folded
## under it, which opens them after it and folds them again: a fingertip
## square on a phone or a tablet, in the tile's foot, clear of its picture.
## In the top corner it covered the picture's middle, and the first tap on
## a part with prints folded under it opened them rather than taking the
## part (walk256, T1). Not a stop for the keys, as no tile is (a field gives
## them back at Tab, FocusGuard); typed, "3008 print" and "3008 sticker" list
## them, unfolded, and its tooltip says so.
func _fold_badge(info: PartLibrary.PartInfo) -> Button:
	var badge: Button = _new_fold_badge()
	_bind_fold_badge(badge, info)
	return badge


## How tall a tile's name is: its NAME_LINES lines in eleven-unit type.
func _name_tall() -> float:
	var font: Font = get_theme_font("font", "Label")
	var spacing: float = float(get_theme_constant("line_spacing", "Label"))
	return ceilf(font.get_height(ceili(_z(11))) * NAME_LINES + spacing * (NAME_LINES - 1))


func _new_fold_badge() -> Button:
	var badge := Button.new()
	badge.focus_mode = Control.FOCUS_NONE
	badge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# Eleven by a finger: ten came out under twelve points.
	badge.add_theme_font_size_override("font_size", ceili(_z(11.0 if by_finger else 10.0)))
	if by_finger:
		var across: Vector2 = Vector2(maxf(least, _z(24.0)), maxf(least, _z(18.0)))
		badge.custom_minimum_size = across
		badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.offset_right = -_z(2.0)
		badge.offset_bottom = -_z(2.0)
		badge.offset_left = badge.offset_right - across.x
		badge.offset_top = badge.offset_bottom - across.y
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
		badge.offset_left = _z(2.0)
		badge.offset_top = _z(2.0)
		badge.custom_minimum_size = Vector2(maxf(least, _z(24.0)), maxf(least, _z(18.0)))
	badge.pressed.connect(func() -> void: toggle_fold(str(badge.get_meta("folds_of", ""))))
	return badge


## [param badge] (_new_fold_badge) counting what is folded under [param info].
func _bind_fold_badge(badge: Button, info: PartLibrary.PartInfo) -> void:
	var count: int = (_folds[info.id] as Array).size()
	var opened: bool = _open.has(info.id)
	badge.text = "%s%d" % ["−" if opened else "+", count]
	badge.tooltip_text = Language.count(count,
		"%s %s print, sticker and assembly of %s; typed, \"%s print\" lists them",
		"%s %s prints, stickers and assemblies of %s; typed, \"%s print\" lists them") % [
		"Fold away" if opened else "Show", _comma(count), info.id, info.id]
	badge.set_meta("folds_of", info.id)


## A part pressed and dragged out of the bin: picked up, its ghost after
## the pointer over the model, and put down where it is let go (Main), as
## Studio and Mecabricks have it. A drag did nothing but carry the part's
## tooltip along with the pointer (brickworks.diy, 2026-10-12).
signal part_drag_moved(at: Vector2)
signal part_dropped(at: Vector2)
## How far the pointer goes with the button down before it is a drag.
const DRAG_START := 8.0
var _drag_from: Vector2 = Vector2.INF
var _drag_part: String = ""
## A finger dragged the grid since it came down (by_finger).
var _scrolled: bool = false
## Whose press began it: a finger's moves are taken from it alone.
var _drag_device: int = 0


func is_dragging_part() -> bool:
	return not _drag_part.is_empty()


func _cell_input(button: Button, part_id: String, event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null:
		if press.button_index == MOUSE_BUTTON_RIGHT and press.pressed:
			_toggle_favourite(part_id)
			button.accept_event()
		elif press.button_index == MOUSE_BUTTON_LEFT and press.pressed and press.double_click:
			# The second press is the double-click's, not the tile's: the
			# first click took the part in hand already.
			button.accept_event()
			_drag_from = Vector2.INF
			var key: String = str(button.get_meta("key", ""))
			_double_clicked(part_id, Collection.colour_of(key) if not key.is_empty() else _selected_color)
		elif press.button_index == MOUSE_BUTTON_LEFT and press.pressed:
			# What a double-click would act on, before this click takes the
			# part in hand and the selection out of the bin's sight.
			_pressed_on = PackedInt64Array(builder.selection.keys()) \
				if builder != null and not _chosen_parts.is_empty() else PackedInt64Array()
			_pressed_mode = verbs.mode if verbs != null else ""
			_drag_from = press.global_position
			_drag_device = press.device
			_scrolled = false
		elif press.button_index == MOUSE_BUTTON_LEFT:
			_drag_from = Vector2.INF
			# A finger that scrolled the grid let go: no part is picked.
			if _scrolled:
				_scrolled = false
				button.accept_event()
				return
			if not _drag_part.is_empty():
				_drag_part = ""
				button.tooltip_text = str(button.get_meta("tip", button.tooltip_text))
				part_dropped.emit(press.global_position)
		return
	var motion := event as InputEventMouseMotion
	if motion == null or _drag_from == Vector2.INF \
			or (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		return
	if by_finger:
		_finger_scrolls(button, motion)
		return
	if _drag_part.is_empty():
		if motion.global_position.distance_to(_drag_from) < DRAG_START:
			return
		_drag_part = part_id
		# No tooltip while it is carried: it followed the pointer out.
		button.set_meta("tip", button.tooltip_text)
		button.tooltip_text = ""
		var key: String = str(button.get_meta("key", ""))
		_on_part(part_id, Collection.colour_of(key) if not key.is_empty() else -1)
	part_drag_moved.emit(motion.global_position)
	button.accept_event()


## A finger's move from [param control], once it has gone [constant
## DRAG_START]: the lists round it scroll with it, the innermost that moves.
func _finger_scrolls(control: Control, motion: InputEventMouseMotion) -> void:
	if not _scrolled and motion.global_position.distance_to(_drag_from) < DRAG_START:
		return
	# Its press let go as a ScrollContainer lets go of a row's: a touch's own
	# lift, after the mouse's, tapped the tile still under the finger and
	# took the part.
	if not _scrolled:
		control.propagate_notification(NOTIFICATION_SCROLL_BEGIN)
	_scrolled = true
	# A finger's move once. On the web it comes twice, as the touch's
	# (DEVICE_ID_EMULATION) and as the page's pointermove, read as a
	# mouse's: the grid went 2.09 points for each the finger went.
	if motion.device == _drag_device:
		var up: Node = control.get_parent()
		while up != null and up != self:
			var list := up as ScrollContainer
			if list != null and list.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
				var was: int = list.scroll_vertical
				list.scroll_vertical -= roundi(motion.relative.y)
				if list.scroll_vertical != was:
					break
			up = up.get_parent()
	control.accept_event()


## On a phone or a tablet, anything in the bin that takes a finger's press
## for itself hands the finger's drag to the lists round it, as a tile does
## (_cell_input): the "+N" on a tile, a technique, a category, the buttons
## over the parts. Godot hands a press on to the list round a control only
## through what lets it pass, and a button stops it: a drag begun on a tile's
## "+N" scrolled nothing (uifix). A tap is still the button's.
func _hands_drags(node: Node) -> void:
	var control := node as Control
	if control == null or control.mouse_filter != Control.MOUSE_FILTER_STOP \
			or control.has_meta("part") or not is_ancestor_of(control) \
			or control is LineEdit or control is TextEdit or control is Range \
			or control is ScrollContainer or control is ItemList or control is Tree \
			or control.has_meta(&"hands_drags"):
		return
	# Only in a list: a button anywhere else keeps its drag.
	var up: Node = control.get_parent()
	while up != self and not up is ScrollContainer:
		up = up.get_parent()
	if up == self:
		return
	# Once: a bin moved to another sheet comes into the tree again.
	control.set_meta(&"hands_drags", true)
	control.gui_input.connect(_finger_input.bind(control))


func _finger_input(event: InputEvent, control: Control) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		if press.pressed:
			_drag_from = press.global_position
			_drag_device = press.device
			_scrolled = false
		else:
			_drag_from = Vector2.INF
			# A finger that scrolled let go: the button is not pressed.
			if _scrolled:
				_scrolled = false
				control.accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _drag_from != Vector2.INF and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_finger_scrolls(control, motion)


static func _height_text(info: PartLibrary.PartInfo) -> String:
	# Its body, less the stud on top: a brick's box is 28 LDU, three and a half
	# plates, and read whole every brick said "4 plates" and a plate "2 plates"
	# (words6, 2026-11-07).
	var plates: int = roundi((info.size.y - (STUD_TALL if info.stud_count > 0 else 0.0)) / 8.0)
	if plates <= 1:
		return "1 plate"
	if plates == 3:
		return "1 brick"
	return "%d plates" % plates


# ── words6: the studs on top, and the studs on its sides ──────────────────

## How far a stud stands out of the face it is on, LDU.
const STUD_TALL := 4.0
## A name that says a part has studs on its sides: "Brick 1 x 1 with Stud on
## 1 Side", "with Studs on Four Sides", "with Two Studs on One Side", "with
## Studs on Sides". The number of sides, as a word or a figure, if it says one.
static var ON_SIDES := RegEx.create_from_string(
	"\\b(studs?) on (?:(\\w+) )?(?:adjacent )?(sides?)\\b")
## A name's first size, "1 x 4".
static var FIRST_SIZE := RegEx.create_from_string("(\\d+) x (\\d+)")
## How many sides a name's word says.
const SIDES_SAID: Dictionary = {"1": 1, "one": 1, "2": 2, "two": 2, "3": 3, "three": 3,
	"4": 4, "four": 4}
## What a tile's tooltip says of the studs on a part's sides, by how many
## sides: a stud on one, studs on each.
const ON_SIDES_WORDS: Array[String] = ["", "studs on one side", "studs on two sides",
	"studs on three sides", "studs on four sides"]
const A_STUD_ON_A_SIDE := "a stud on one side"


## [param info]'s size in studs as a builder counts it: the studs on top.
## Where its name says it has studs on its sides, its box counts them in
## (87087, Brick 1 x 1 with Stud on 1 Side, is 1 x 2 by its box; 4733, the
## brick with studs on four sides, 2 x 2), so its name's size is read, each
## side along the axis its box is longer on. Else its box's
## (PartInfo.footprint_studs).
static func top_studs(info: PartLibrary.PartInfo) -> Vector2i:
	var box: Vector2i = info.footprint_studs()
	var name: String = info.name.to_lower()
	if ON_SIDES.search(name) == null:
		return box
	var sized: RegExMatch = FIRST_SIZE.search(" ".join(name.split(" ", false)))
	if sized == null:
		return box
	var small: int = mini(sized.get_string(1).to_int(), sized.get_string(2).to_int())
	var large: int = maxi(sized.get_string(1).to_int(), sized.get_string(2).to_int())
	return Vector2i(large, small) if info.size.x >= info.size.z else Vector2i(small, large)


## What [param info]'s name says of the studs on its sides, as a tile's
## tooltip says it ("a stud on one side", "studs on four sides"), or "".
static func side_words(info: PartLibrary.PartInfo) -> String:
	var found: RegExMatch = ON_SIDES.search(info.name.to_lower())
	if found == null:
		return ""
	var sides: int = int(SIDES_SAID.get(found.get_string(2), 0))
	if sides == 0:
		sides = 2 if found.get_string(3) == "sides" else 1
	if found.get_string(1) == "stud" and sides == 1:
		return A_STUD_ON_A_SIDE
	return ON_SIDES_WORDS[clampi(sides, 1, 4)]


## A tile's size line: "2 × 4 studs, 1 brick"; and for a part with studs on
## its sides, the studs on top and then those: "1 × 1, a stud on one side, 1
## brick" (87087), where its box made it "1 × 2 studs". A size is written
## with "×", as the inspector's and the model's are (ModelSize.studs_words).
static func size_words(info: PartLibrary.PartInfo) -> String:
	var studs: Vector2i = top_studs(info)
	var sides: String = side_words(info)
	# A brick's height is a sentence of its own, so a language says it in
	# bricks (Stein), where "1 brick" alone is a count of parts (Teil).
	if _height_text(info) == "1 brick":
		return "%d × %d studs, 1 brick" % [studs.x, studs.y] if sides.is_empty() \
			else "%d × %d, %s, 1 brick" % [studs.x, studs.y, sides]
	if sides.is_empty():
		return "%d × %d studs, %s" % [studs.x, studs.y, _height_text(info)]
	return "%d × %d, %s, %s" % [studs.x, studs.y, sides, _height_text(info)]


## [param colour], a set's tile's own, is taken in hand with the part.
func _on_part(part_id: String, colour: int = -1) -> void:
	# A click in Like this swaps the selection for the part, as a finger's tap
	# does (a phone has no double-click, and taking the part would close its
	# sheet): the list is what could stand in its place, and Replace… opens
	# it (Shell._replace). A mouse needed a double-click, which nothing on the
	# screen said but the shelf's own line (fullwalk); a double-click still
	# swaps once, its second press finding the swap made (_double_clicked).
	if _category == LIKE and not _chosen_parts.is_empty() and builder != null \
			and not builder.selection.is_empty():
		_pressed_on = PackedInt64Array(builder.selection.keys())
		_pressed_mode = verbs.mode if verbs != null else ""
		_double_clicked(part_id, colour if colour >= 0 else _selected_color)
		return
	var by_keyboard: bool = FocusGuard.keys_with_a_control(get_viewport())
	if colour >= 0 and colour != _selected_color:
		_on_colour(colour)
	_selected_part = part_id
	PartShelf.used(part_id)
	_refresh_shelf()
	# The clicked one stays lit. This set every cell unpressed including
	# the one just pressed, so choosing a part looked like choosing
	# nothing — the only sign anything had happened was the ghost.
	_light(part_id)
	_mark_swatches()
	part_chosen.emit(part_id)
	_keys_to_model(by_keyboard)


## A double-click on a tile, in [param colour] (a set's tile's own): the
## selection it began on made that part where it stands, one step to undo, as
## LDCad's double-click in its bin replaces; under Fits, the part put on a free
## connector of what is selected, as Bricksmith's Insert Related adds the tyre
## a wheel takes (PartFits.put_on), so a beam's holes fill a pin a
## double-click. Then the tool it began in, with the parts swapped selected,
## or still the part a fit went on for the next. With nothing selected, the
## first click's part in hand is all it does.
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
		verbs.say.call("%s could not be fetched: try again in a moment" % part_id)
		return
	if not by.admitted():
		return
	# The selection as the double-click found it.
	var same: bool = builder.selection.size() == alive.size()
	for brick_id: int in alive:
		same = same and builder.selection.has(brick_id)
	if not same:
		builder.selection.clear()
		for brick_id: int in alive:
			builder.selection[brick_id] = true
		builder.selection_changed.emit(builder.selection.size())
	if _category == FITS:
		var eye: Vector3 = verbs.camera.global_position if verbs.camera != null \
			else builder.world.get_brick(alive[0]).transform.origin + Vector3(0.0, 400.0, 400.0)
		var put: Dictionary = PartFits.put_on(builder, library, alive, part_id, colour, eye)
		if int(put["brick"]) != 0:
			verbs.edited.call()
		verbs.say.call(str(put["words"]))
	else:
		builder.held_part = part_id
		if _category == LIKE:
			_swapped_in = part_id
		await verbs.replace()
	if not _pressed_mode.is_empty() and _pressed_mode != "place":
		verbs.set_mode(_pressed_mode)


## Whether [param part_id]'s shape is here to put down: on the web, fetched
## first, a few seconds at most, as a part taken from the bin is.
func _part_here(part_id: String) -> bool:
	if library.is_resident(part_id) or library.mesh_for(part_id) != null:
		return true
	library.request_mesh(part_id, true)
	var asked: int = Time.get_ticks_msec()
	while not library.is_resident(part_id) and Time.get_ticks_msec() - asked < FETCH_WAIT_MS:
		await get_tree().process_frame
	return library.mesh_for(part_id) != null


## How long a double-click waits for a part's shape to be fetched.
const FETCH_WAIT_MS := 8000


## After a part or a construction is chosen from the keyboard: the keys are
## the model's, to aim what is in hand and put it down.
func _keys_to_model(by_keyboard: bool) -> void:
	if not by_keyboard:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	chose_by_keyboard.emit()


## Follow a part and colour that were chosen somewhere else — the
## eyedropper.
##
## Reuses the ordinary colour handler rather than repeating what it
## does, including redrawing the grid: previews are rendered per colour,
## so a palette that changed without them would show the new colour
## selected above a grid of the old one.
func show_held(part_id: String, color_code: int) -> void:
	_selected_part = part_id
	PartShelf.used(part_id)
	_refresh_shelf()
	if color_code != _selected_color:
		_on_colour(color_code)
	_light(part_id)
	_mark_swatches()


## The colours grid about [param part_id], the part in hand, and nothing
## else of the bin changed: under the studio's frame the grid is lent to the
## parts browser's colour popover (Main._open_colours), and a part taken from
## the browser never reached the bin, so the dots and "comes in it, in N sets"
## spoke of whatever part the bin last had (dockfill).
func about_part(part_id: String) -> void:
	if part_id == _selected_part or library == null or not library.parts.has(part_id):
		return
	_selected_part = part_id
	_mark_swatches()


## The tile of [param part_id] lit, and no other: a set's, only in the
## colour in hand.
func _light(part_id: String) -> void:
	for child: Node in _grid.get_children():
		if child is Button:
			var key: String = str(child.get_meta("key", ""))
			(child as Button).button_pressed = str(child.get_meta("part", "")) == part_id \
				and (key.is_empty() or Collection.colour_of(key) == _selected_color)


func selected_color() -> int:
	return _selected_color


static func _comma(value: int) -> String:
	var text: String = str(value)
	var out: String = ""
	var count: int = 0
	for n: int in range(text.length() - 1, -1, -1):
		out = text[n] + out
		count += 1
		if count % 3 == 0 and n > 0:
			out = "," + out
	return out


func focus_search() -> void:
	_search.grab_focus()
	_search.select_all()


## [param text] searched for as if typed in the search box, the box showing
## it: Missing and moved parts' Search, for a number the library has no
## file for (MovedPartsDialog).
func search_for(text: String) -> void:
	_search.text = text
	_search_soon(text)
	focus_search()


# -- worked constructions -----------------------------------------------------


## How many constructions the Techniques show, for what is typed.
var _techniques_shown: int = 0
## What was in sight when the Techniques' tiles were last told (_process).
var _techniques_seen: Array = []
## An assistant of the bin's own that reads a construction as a design's
## words are read (Techniques.as_ldraw): never the one designing, whose
## reading of its own model that would reset.
var _reading: Node


func _reader() -> Node:
	if _reading == null:
		_reading = Later.make(&"Assistant")
		_reading.library = library
		_reading.builder = builder
		add_child(_reading)
	return _reading


## The grid emptied for rows of the bin's own (Techniques, Palettes), and the
## list it showed let go with it: the grid grows into [member _display] as it
## is scrolled or has room under it (_process), each tile at its place in the
## list (bintiles). Left as the last search's, that search's tiles came in
## above the rows: "window in a wall" typed under Techniques showed 30-odd
## parts in sight and its five constructions 2,600 px down, where no click
## reached them, on the live site from rel-m267 (bintech, 2026-11-08); 192
## after "brick" when scrolled (palettes_probe, 2026-11-07).
func _empty_for_rows() -> void:
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_cells.clear()
	_shown = 0
	_display = []
	_folds = {}
	_hold_page(0)
	_to_list_top()
	_techniques_seen = []


## The worked constructions, in the order show_technique lists them: by what
## they are for, and under that one a row, with its picture and why it
## works. What is typed finds them (Techniques.found): the groups the best
## of it is in first, and in each the best first.
func _fill_techniques(query: String) -> void:
	_empty_for_rows()
	_set_columns(false)
	_grid.add_theme_constant_override("v_separation", int(_z(4)))
	_techniques_shown = 0
	var techniques: GDScript = Later.script(&"Techniques")
	var listed: Array = techniques.all()
	var groups: Array = techniques.GROUPS
	if not query.strip_edges().is_empty():
		listed = techniques.found(query).map(func(one: Array) -> Dictionary: return one[1])
		groups = []
		for technique: Dictionary in listed:
			if not groups.has(str(technique.get("group", ""))):
				groups.append(str(technique.get("group", "")))
	for group: String in groups:
		var titled: bool = false
		for one: Variant in listed:
			var technique: Dictionary = one
			if str(technique.get("group", "")) != group:
				continue
			if not titled:
				titled = true
				var title := Label.new()
				title.text = techniques.title(group)
				title.add_theme_font_size_override("font_size", ceili(_z(11)))
				title.modulate = Color(1, 1, 1, 0.7)
				_grid.add_child(title)
			_grid.add_child(_technique_cell(technique))
			_techniques_shown += 1
	_update_status()


func _technique_cell(technique: Dictionary) -> Control:
	var techniques: GDScript = Later.script(&"Techniques")
	var name: String = str(technique["name"])
	var id: String = TECHNIQUE + name
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, _z(64))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.toggle_mode = true
	FocusGuard.by_keyboard(button)
	button.add_theme_stylebox_override("focus", FocusGuard.ring())
	button.set_meta("technique", name)
	button.accessibility_name = techniques.title(name)
	button.accessibility_description = "%s. %d parts" % [techniques.reason(technique),
		(technique["bricks"] as Array).size()]
	button.tooltip_text = "%s: %s.\n\n%s\n\n%d parts: choose it to hold it whole" % [
		techniques.title(name), technique["when"], technique["why"],
		(technique["bricks"] as Array).size()]
	button.pressed.connect(_on_technique.bind(name))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = _z(2)
	row.offset_right = -_z(6)
	row.add_theme_constant_override("separation", int(_z(8)))
	button.add_child(row)
	var image := ThumbTile.new(id, _selected_color)
	image.custom_minimum_size = Vector2(_z(60), _z(60))
	image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(image)
	button.set_meta("tile", image)
	_cells[id] = image

	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var title := Label.new()
	title.text = techniques.title(name)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	title.clip_text = true
	title.add_theme_font_size_override("font_size", ceili(_z(12)))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(title)
	var reason := Label.new()
	reason.text = techniques.reason(technique)
	reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason.max_lines_visible = 2
	reason.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	reason.add_theme_font_size_override("font_size", ceili(_z(11)))
	reason.modulate = Color(1, 1, 1, 0.75)
	reason.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(reason)

	if thumbnails:
		thumbnails.offer_group(id, techniques.parts_of(technique), func(colour: int) -> Array:
			return Carry.from_ldraw(techniques.as_ldraw(technique, _reader(), colour), library))
		var ready_now: ImageTexture = thumbnails.peek(id, _selected_color)
		if ready_now:
			image.show_picture(ready_now, false)
	return button


## The Techniques' tiles, those in sight first and top down, then those
## below and those above. Its rows are not all one height, as a grid of
## parts' are, so ThumbTile.Sight cannot say.
func _technique_tiles() -> Array[ThumbTile]:
	# In the grid's own terms: on a phone the rows above it scroll too.
	var window := Rect2(Vector2(0, _scroll.get_global_rect().position.y
		- _grid.get_global_rect().position.y), _scroll.size)
	var seen: Array[ThumbTile] = []
	var below: Array[ThumbTile] = []
	var above: Array[ThumbTile] = []
	for cell: Node in _grid.get_children():
		if not cell.has_meta("tile"):
			continue
		var tile: ThumbTile = cell.get_meta("tile")
		var box := Rect2((cell as Control).position, (cell as Control).size)
		tile.in_sight = box.intersects(window)
		if tile.in_sight:
			seen.append(tile)
		elif box.position.y >= window.end.y:
			below.append(tile)
		else:
			above.push_front(tile)
	seen.append_array(below)
	seen.append_array(above)
	return seen


## A construction chosen: its parts, in the colour in hand where its main
## colour was, held whole once each one's geometry is here (Main).
func _on_technique(name: String) -> void:
	var by_keyboard: bool = FocusGuard.keys_with_a_control(get_viewport())
	for child: Node in _grid.get_children():
		if child is Button:
			(child as Button).button_pressed = str(child.get_meta("technique", "")) == name
	var parts: Array = await technique_parts(name, _selected_color)
	if parts.is_empty():
		_status.text = "%s could not be had: its parts did not load" % name
		return
	construction_chosen.emit(parts, name)
	_keys_to_model(by_keyboard)


## A construction's parts as Carry holds them, in [param colour] where its
## main colour was: written as LDraw lines and read back, the path a paste
## takes. Waits for any part not here yet, which the web fetches.
func technique_parts(name: String, colour: int) -> Array:
	var techniques: GDScript = Later.script(&"Techniques")
	var technique: Dictionary = techniques.named(name)
	if technique.is_empty():
		return []
	var reader: Node = _reader()
	await reader._ensure_parts(reader._read_model({"bricks": technique["bricks"],
		"sections": technique.get("sections", []),
		"repeat_section": technique.get("repeat_section", [])}))
	return Carry.from_ldraw(techniques.as_ldraw(technique, reader, colour), library)


# -- a part from a photo ------------------------------------------------------


## The camera in the search field.
const PHOTO := "res://assets/ui/tools/photo.svg"
var _photo_button: Button
var _picker: PickImage
var _brickognize: Brickognize
## Its question before the first photo (BwDialog), while it is up.
var _telling: BwDialog
## The parts of a set, or of several, the bin is built from (SetBin), or
## null for the whole library. Chosen by [method build_from]; kept with the
## model ([member ModelStore.bin_sets]) and followed when another is opened.
var _set_bin: SetBin = null
## The records [member _set_bin] was made from, to make it again as the
## person's marks change ([method follow_marks]).
var _set_records: Dictionary = {}
## Main's: what the person owns, "part/colour" -> count
## (CollectionStore.on_hand), the bin's own when From my bricks is on
## (OwnCounts); empty with no collection.
var owned: Callable = func() -> Dictionary: return {}
## Said for the status bar: building from the person's own bricks, the last
## of a part put down, or one past what they own (OwnCounts).
signal said(line: String)
## What the model used at the last count of the person's own bricks, and in
## which of the world's generations (a model opened is a new one), to say the
## last of a part as it goes down, once.
var _left_said: Dictionary = {}
var _left_said_in: int = -1
var _set_line: HBoxContainer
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
## The booklet the set's bin follows (SetBooklet), or null: the step whose
## parts it lists first, whether that step was turned to by hand (kept
## until it is built) or by itself (the first step not yet built), and the
## parts it lists first, by part and colour, in the step's order.
var _booklet: SetBooklet = null
var _step: int = 0
var _step_by_hand: bool = false
var _step_keys := PackedStringArray()
## The repository a set's booklet is fetched from where this checkout has
## no copy of it (Main's ModelLibrary).
var models: ModelLibrary
## What the model uses, by part and colour, as last counted, and at which
## of the world's revisions: worked out again whenever the model changes
## ([method _recount]), never kept apart from it.
var _used: Dictionary = {}
## How long the last count took the frame it was made in, in ms, every tile
## told (brickworksState.bin_recount_ms: the web's cost of a model change).
var recount_ms: float = 0.0
var _counted_at: int = -1
var _counted_msec: int = 0
## The grid lists the set's parts, a tile each part and colour, in
## [member _result_keys]' colours; not while a photo's answer or the
## techniques are shown over them.
var _listing_set: bool = false
var _result_keys := PackedStringArray()
## A set typed into the search ([member SET_TYPED]), offered on the set's
## line once its inventory is found: {"numbers", "bin"}.
var _offer: Dictionary = {}
var _books: SetInventories
## Why [method build_from] found nothing, in words; how long its last
## lookup took (on the web, the inventory's fetch).
var trouble: String = ""
var looked_up_ms: int = 0
## The model the choice is kept with.
var store: ModelStore:
	set(value):
		store = value
		if store != null:
			store.loaded.connect(func(_name: String, _bricks: int) -> void: _follow_model())
			store.begun.connect(func(_name: String) -> void:
				if _set_bin != null:
					store.bin_sets = _set_bin.sets)
## A set's number as a person types it to build from it: "10497-1", or
## "set 10497". A bare number is a part's.
static var SET_TYPED := RegEx.create_from_string(
	"^(?:set\\s+([0-9a-z]{2,12}(?:-[0-9]{1,2})?)|([0-9]{3,8}-[0-9]{1,2}))$")
## How often the counts are worked out at most while the model changes
## frame after frame (a part dragged): once settled, at once.
const RECOUNT_MSEC := 100


## Build from the parts of [param numbers] (set numbers, one a copy): the
## bin becomes those sets' parts by part and colour, each counting how many
## are left, and the model keeps the choice. Returns how many kinds of part
## it shows; 0, the bin as it was and [member trouble] saying why, when no
## set of them is known.
##
## A single set follows the booklet of [param booklet], one of its models'
## files in LDraw's repository ("8841-1_Balance.mpd"); "" its own model's,
## or the one model it has: the bin lists the step's parts first.
func build_from(numbers: PackedStringArray, booklet: String = "") -> int:
	# The person's own bricks (From my bricks): what they own, made again as
	# their collection changes (follow_marks).
	if numbers.size() == 1 and numbers[0] == OwnCounts.WORD:
		var mine: SetBin = OwnCounts.bin(owned.call(), library)
		if mine.have.is_empty():
			trouble = "nothing is in your collection yet: add your sets and parts in My collection"
			return 0
		trouble = ""
		print("set bin: %s, %d kinds of part" % [mine.title, mine.order.size()])
		return await _take_bin(mine, {}, "", "")
	if _books == null:
		_books = SetInventories.new()
		add_child(_books)
	var normal := PackedStringArray()
	for number: String in numbers:
		if not SetInventories.normal(number).is_empty():
			normal.append(SetInventories.normal(number))
	var began: int = Time.get_ticks_msec()
	var records: Dictionary = await _books.lookup(normal)
	looked_up_ms = Time.get_ticks_msec() - began
	var bin: SetBin = SetBin.make(normal, records, library)
	if bin == null:
		trouble = _books.trouble if not _books.trouble.is_empty() \
			else "no set %s is known" % " or ".join(normal)
		return 0
	trouble = ""
	print("set bin: %s, %d kinds of part, looked up in %d ms" % [bin.title, bin.order.size(), looked_up_ms])
	return await _take_bin(bin, records, normal[0] if normal.size() == 1 else "", booklet)


## [param bin] made the bin's, from [param records]; a single set's
## ([param one]) following [param booklet] as [method build_from] says.
func _take_bin(bin: SetBin, records: Dictionary, one: String, booklet: String) -> int:
	_offer = {}
	_set_bin = bin
	set_process(true)
	_set_records = records
	_booklet = null
	_step_keys = PackedStringArray()
	_left_said = {}
	_left_said_in = -1
	if store != null:
		store.bin_sets = bin.sets
	if not one.is_empty():
		await _follow_booklet(one, booklet)
	_count_chips()
	# The whole set in sight: what was typed or chosen is let go.
	_search.text = ""
	_typed_before = ""
	_pending = false
	_category = "All"
	_show_search_hint()
	for child: Node in _category_row.get_children():
		(child as Button).button_pressed = str(child.get_meta("category", "")) == _category
	_recount(false)
	_run_search("")
	return bin.order.size()


## The set's model [param file] (its own, or its only one, where "") found
## among LDraw's official models, read, and its booklet followed from the
## first step not yet built.
func _follow_booklet(number: String, file: String) -> void:
	var chosen: Dictionary = {}
	var its: Array = []
	for model: Dictionary in await _books.official_models():
		if str(model["set"]) == number:
			its.append(model)
	for model: Dictionary in its:
		if (file.is_empty() and str(model["file"]) == number + ".mpd") or str(model["file"]) == file:
			chosen = model
	if chosen.is_empty() and file.is_empty() and its.size() == 1:
		chosen = its[0]
	if chosen.is_empty():
		return
	var text: String = await _booklet_text(str(chosen["file"]))
	if text.is_empty():
		return
	# Read off the frame, as a model opened is: a set's file is a few
	# hundred parts, and the repository's largest tens of thousands.
	var parsed: Array = []
	var reading: int = WorkerTasks.add(func() -> void:
		parsed.append(LdrModel.parse(text, str(chosen["file"]))), false, "read a set's model")
	while not WorkerThreadPool.is_task_completed(reading):
		await get_tree().process_frame
	WorkerTasks.collect(reading)
	_booklet = SetBooklet.make(parsed[0], model_name(chosen), str(chosen["file"]), _set_bin, library)
	_step = 0
	_step_by_hand = false


## A model of a set as a person names it: "Balance" for 8841-1's "Desert
## Racer — Balance", the set's name for its own.
static func model_name(model: Dictionary) -> String:
	var named: String = ModelLibrary.tidy(str(model.get("name", "")))
	return named.get_slice(" — ", 1) if named.contains(" — ") else named


## A model's file from LDraw's repository: this checkout's copy, else the
## library's (ModelLibrary), "" when neither can be had.
func _booklet_text(file: String) -> String:
	if not OS.has_feature("web") and FileAccess.file_exists(ModelLibrary.VENDOR + file):
		return FileAccess.get_file_as_string(ModelLibrary.VENDOR + file)
	if models == null:
		return ""
	var got: Dictionary = await models.model_text({"file": ModelLibrary.ROOT + "omr/" + file,
		"name": file.get_basename()})
	return str(got.get("text", ""))


## The booklet turned [param by] steps by hand: its parts first until that
## step is built, then the bin follows the booklet again.
func turn_step(by: int) -> void:
	if _booklet == null:
		return
	_step = clampi(_step + by, 0, _booklet.steps.size() - 1)
	_step_by_hand = true
	_follow_step(true)


## The booklet let go: the set's parts most held first again.
func stop_booklet() -> void:
	_booklet = null
	_follow_step(true)


## The booklet followed, or [code]{}[/code]: {"name", "file", "step" (from
## 1), "steps", "left" (pieces the step still wants), "first" (the keys
## listed first)}.
func booklet_followed() -> Dictionary:
	if _booklet == null or _set_bin == null:
		return {}
	var pieces: int = 0
	for lot: Array in _booklet.left_in(_step, _used):
		pieces += int(lot[1])
	return {"name": _booklet.name, "file": _booklet.file, "step": _step + 1,
		"steps": _booklet.steps.size(), "left": pieces, "first": _step_keys}


## Which step the booklet is at, worked out from what the model uses: the
## first not yet built, or a step turned to by hand until it is built. Its
## parts are listed first, and the grid listed again when the step turns.
func _follow_step(relist: bool) -> void:
	var keys := PackedStringArray()
	if _booklet != null and _set_bin != null:
		var open: int = _booklet.first_open(_used)
		if not _step_by_hand or _booklet.left_in(_step, _used).is_empty():
			_step_by_hand = false
			_step = mini(open, _booklet.steps.size() - 1)
		# The whole step, as its callout shows it: a part put in keeps its
		# place, so the tiles move only when the step turns.
		if _step_by_hand or open < _booklet.steps.size():
			for lot: Array in _booklet.steps[_step]:
				keys.append(lot[0])
	_say_step()
	if keys == _step_keys:
		return
	_step_keys = keys
	if relist and _listing_set:
		_list_set(_search.text.strip_edges())


## The person's marks changed (CollectionStore.changed: a mark made here, by
## a session, on another device, or read after start-up): a bin built from a
## set is made again from the same sets and records, so what its copies are
## marked missing is left out at once, and recounted (lbfix, lbreview F5).
## The booklet stays: a step still puts in a part that is missing.
func follow_marks() -> void:
	# A model whose bin is the person's own bricks, opened before their
	# collection came (signed in later, or still on its way): made now.
	if _set_bin == null:
		if store != null and store.bin_sets == PackedStringArray([OwnCounts.WORD]) \
				and not (owned.call() as Dictionary).is_empty():
			await build_from(store.bin_sets)
		return
	# Their own bricks: what they own now, whatever changed it.
	var bin: SetBin = OwnCounts.bin(owned.call(), library) if _set_bin.is_mine() \
		else SetBin.make(_set_bin.sets, _set_records, library)
	if bin == null or (bin.have == _set_bin.have and bin.left_out == _set_bin.left_out):
		return
	_set_bin = bin
	set_process(true)
	_count_chips()
	_recount(false)
	if _listing_set:
		_list_set(_search.text.strip_edges())


## Back to the whole library: the set's counts go with it.
func leave_set() -> void:
	_drop_set()
	_search_soon(_search.text)


## The set bin let go, and the model's choice with it.
func _drop_set() -> void:
	_set_bin = null
	_set_records = {}
	_left_said = {}
	_left_said_in = -1
	_booklet = null
	_step_keys = PackedStringArray()
	_used = {}
	if store != null:
		store.bin_sets = PackedStringArray()
	_count_chips()
	_say_set()
	_say_step()


## Each category's count on its button: the library's, or building from a
## set the set's kinds in it, a category it has none of put out of sight.
func _count_chips() -> void:
	var kinds: Dictionary = {}
	if _set_bin != null:
		for key: String in _set_bin.order:
			var info: PartLibrary.PartInfo = library.parts.get(Collection.part_of(key))
			if info != null:
				kinds[info.category] = int(kinds.get(info.category, 0)) + 1
	for child: Node in _category_row.get_children():
		if not child.has_meta("count"):
			continue
		var button: Button = child
		var category: String = str(button.get_meta("category"))
		if category in SHELVES:
			continue
		var count: int = int(kinds.get(category, 0)) if _set_bin != null else int(button.get_meta("count"))
		button.text = "%s %d" % [category, count]
		button.visible = _set_bin == null or count > 0
		button.set_meta("offered", button.visible)
	# A finger's chips folded again over what is offered now.
	_fold_chips()


## Which sets the bin is built from, in words, or "" for the whole library.
func set_showing() -> String:
	return _set_bin.title if _set_bin != null else ""


## The set bin, or null.
func set_bin() -> SetBin:
	return _set_bin


## What the first [param most] of a set's tiles count, in their order:
## [[part/colour, how many are left], ...], for a browser check
## (brickworksState.bin_left; a dictionary's keys went out sorted).
func counts_shown(most: int = 8) -> Array:
	var out: Array = []
	if _set_bin == null or not _listing_set:
		return out
	for n: int in mini(most, _result_keys.size()):
		out.append([_result_keys[n], _set_bin.left(_result_keys[n], _used)])
	return out


## The model opened says which sets its bin was built from, or none.
func _follow_model() -> void:
	if library == null or _category_row == null or _category_row.get_child_count() == 0:
		return   # Not populated yet: populate() follows it.
	var wanted: PackedStringArray = store.bin_sets
	if _set_bin != null and _set_bin.sets == wanted:
		_recount()
		return
	if wanted.is_empty():
		if _set_bin != null:
			_drop_set()
			_search_soon(_search.text)
		return
	if await build_from(wanted) == 0:
		_say_set()


## The counts worked out again from the model, and every tile and the set's
## line told.
func _recount(relist: bool = true) -> void:
	if _set_bin == null:
		return
	var began: int = Time.get_ticks_usec()
	var world: BrickWorld = builder.world if builder != null else null
	_counted_at = world.revision if world != null else -1
	_counted_msec = Time.get_ticks_msec()
	_used = SetBin.used_in(world, builder.scenery, library) if world != null else {}
	if _set_bin.is_mine():
		_say_last(world)
	for cell: Node in _grid.get_children():
		if not str(cell.get_meta("key", "")).is_empty() and _listing_set:
			_show_count(cell as Button)
	_say_set()
	_follow_step(relist)
	recount_ms = (Time.get_ticks_usec() - began) / 1000.0


## How many of a tile's part and colour are left, after its name: "×12",
## "none left" or "1 over", greyed when none are; and on its tooltip.
func _show_count(button: Button) -> void:
	var key: String = button.get_meta("key")
	var left: int = _set_bin.left(key, _used) if _set_bin != null else 0
	# Told again only when it changed: a recount goes over every tile made.
	if button.has_meta("left") and int(button.get_meta("left")) == left:
		return
	button.set_meta("left", left)
	var label: Label = button.get_meta("name_label")
	var words: String = count_words(left)
	if str(label.get_meta("after", "")) != "  " + words:
		label.set_meta("after", "  " + words)
		_fit_name(label, _name_width(label))
	var spent: bool = left <= 0
	(button.get_meta("tile") as Control).modulate = Color(1, 1, 1, 0.38) if spent else Color.WHITE
	label.modulate = Color(1, 1, 1, 0.55) if spent else Color(1, 1, 1, 0.86)
	var held: int = int(_set_bin.have.get(key, 0)) if _set_bin != null else 0
	button.tooltip_text = "%s of the %d in %s%s\n%s" % [
		"None left" if left == 0 else ("%d over" % -left if left < 0 else "%d left" % left), held,
		_set_bin.title if _set_bin != null else "", " — it can still be used" if spent else "",
		str(button.get_meta("plain_tip", ""))]


## Building from the person's own bricks: the last of a part they own put
## down, or one past what they own, said as it happens ([signal said]), once.
## Only what this count used more of than the last one, in the same model:
## not a bin just made, nor a model opened (a new generation of the world),
## whose counts are all new; not an undo, which gives back; and not a change
## to the collection, which moves what they own, not what is put down.
func _say_last(world: BrickWorld) -> void:
	var generation: int = world.generation() if world != null else -1
	var before: Dictionary = _left_said
	var counted: bool = _left_said_in == generation and _left_said_in >= 0
	_left_said = _used
	_left_said_in = generation
	if not counted:
		return
	var last: Array = []
	var past: Array = []
	for key: String in _used:
		var now: int = int(_used[key])
		var was: int = int(before.get(key, 0))
		var held: int = int(_set_bin.have.get(key, 0))
		if now <= was or held == 0:
			continue
		if held - now == 0:
			last.append(key)
		elif held - now < 0 and held - was >= 0:
			past.append(key)
	var lines := PackedStringArray()
	if last.size() == 1:
		lines.append("the last %s in %s you own is down" % _part_and_colour(str(last[0])))
	elif last.size() > 1:
		lines.append("the last you own of %d parts is down: %s" % [last.size(), _keys_named(last)])
	if past.size() == 1:
		var key: String = past[0]
		var named: Array = _part_and_colour(key)
		lines.append("%s in %s: past the %d you own, %d over" % [named[0], named[1],
			int(_set_bin.have.get(key, 0)), -_set_bin.left(key, _used)])
	elif past.size() > 1:
		lines.append("past what you own of %d parts: %s" % [past.size(), _keys_named(past)])
	if not lines.is_empty():
		said.emit("; ".join(lines))


## A key's part and colour, by name: ["Brick 2 x 4", "Red"].
func _part_and_colour(key: String) -> Array:
	var info: PartLibrary.PartInfo = library.parts.get(Collection.part_of(key))
	var colour: PartLibrary.BrickColor = library.color(Collection.colour_of(key))
	return [PartWords.english(info.name) if info != null else Collection.part_of(key),
		colour.name.replace("_", " ") if colour != null else "colour %d" % Collection.colour_of(key)]


## Keys by number and colour, the first three: "3001 Red, 3004 Blue and 2 more".
func _keys_named(keys: Array) -> String:
	var named := PackedStringArray()
	for key: String in keys.slice(0, 3):
		named.append("%s %s" % [Collection.part_of(key), _part_and_colour(key)[1]])
	return ", ".join(named) + (" and %d more" % (keys.size() - 3) if keys.size() > 3 else "")


## A count left as a tile says it.
static func count_words(left: int) -> String:
	if left > 0:
		return "×%d" % left
	return "none left" if left == 0 else "%d over" % -left


## The set's line at the bin's top: the sets and the parts left, with the
## way back to the whole library; or a set typed into the search, offered.
func _say_set() -> void:
	if _set_line == null:
		return
	var offered: SetBin = _offer.get("bin")
	_offer_models()
	_set_line.visible = _set_bin != null or offered != null
	_set_back.visible = _set_bin != null
	_set_go.visible = offered != null
	if offered != null:
		_set_words.text = offered.title
		_set_count.text = "%s pieces" % _comma(offered.pieces)
		# The person's own bricks are never added to: a set offered over them
		# is built from instead.
		var adding: bool = _set_bin != null and not _set_bin.is_mine()
		_set_go.text = "Add its parts" if adding else "Build from it"
		_set_go.tooltip_text = ("Its parts added to the bin's, counted together" if adding
			else "The bin becomes this set's parts, each counting how many are left as you build")
		_set_words.tooltip_text = "%s, %s" % [_set_words.text, _set_count.text]
		_set_count.tooltip_text = _set_words.tooltip_text
		return
	if _set_bin == null:
		return
	var sums: Dictionary = _set_bin.tally(_used, library)
	_set_words.text = _set_bin.title
	_set_count.text = "%s of %s left%s" % [_comma(int(sums["left"])), _comma(_set_bin.pieces),
		", %s over" % _comma(int(sums["over"])) if int(sums["over"]) > 0 else ""]
	if _set_bin.is_mine():
		# The person's own bricks: what they are, and that a set kept built
		# is left out (OwnCounts.BUILT_WORDS, keptbuilt).
		_set_words.tooltip_text = ("Building from the parts you own: your sets' parts, less those "
			+ "marked missing, and your loose parts. Each part put down takes one from its count; undo "
			+ "or a delete gives it back. A part with none left can still be used: the bin says how "
			+ "many over what you own the model is.\n%s%s") % [OwnCounts.BUILT_WORDS,
			"" if _set_bin.unshown == 0 else "\n%s of your pieces are of parts this build cannot show." % _comma(_set_bin.unshown)]
		if _set_bin.have.is_empty():
			_set_count.text = "nothing in your collection"
			_set_words.tooltip_text = "Nothing is in your collection here: sign in, or add your sets and parts in My collection."
	else:
		_set_words.tooltip_text = ("Building from the parts of %s. Each part put down takes one from its "
			+ "count; undo or a delete gives it back. A part with none left can still be used: the bin "
			+ "says how many over the set the model is.%s") % [_set_bin.title,
			"" if _set_bin.unshown == 0 else "\n%s of its pieces are of parts this build cannot show." % _comma(_set_bin.unshown)]
	_set_count.tooltip_text = _set_words.tooltip_text


## A set's number typed into the search: offered on the set's line once its
## inventory is found, for as long as the search still says it.
func _offer_typed(query: String) -> void:
	var said: RegExMatch = SET_TYPED.search(query.strip_edges().to_lower())
	if said == null:
		if not _offer.is_empty():
			_offer = {}
			_say_set()
		return
	var number: String = SetInventories.normal(said.get_string(1) if not said.get_string(1).is_empty()
		else said.get_string(2))
	if _books == null:
		_books = SetInventories.new()
		add_child(_books)
	var records: Dictionary = await _books.lookup(PackedStringArray([number]))
	if _search.text.strip_edges().to_lower() != query.strip_edges().to_lower():
		return
	var bin: SetBin = SetBin.make(PackedStringArray([number]), records, library)
	# Its models in LDraw's repository, whose booklets the bin can follow.
	var its: Array = []
	if bin != null:
		for model: Dictionary in await _books.official_models():
			if str(model["set"]) == number:
				its.append(model)
		if _search.text.strip_edges().to_lower() != query.strip_edges().to_lower():
			return
	_offer = {} if bin == null else {"numbers": PackedStringArray([number]), "bin": bin,
		"models": its}
	_say_set()


func _take_offer(booklet: String = "") -> void:
	if _offer.is_empty():
		return
	var numbers: PackedStringArray = _offer["numbers"]
	if _set_bin != null and not _set_bin.is_mine():
		numbers = _set_bin.sets + numbers
	await build_from(numbers, booklet)


## The offered set's models, each a button that builds from the set and
## follows its booklet: shown where it has two or more, and only when the
## bin is not already a set's (sets added together follow none).
func _offer_models() -> void:
	var its: Array = _offer.get("models", [])
	var shown: bool = _set_bin == null and its.size() >= 2
	_set_models.visible = shown
	var files := PackedStringArray()
	for model: Dictionary in its:
		files.append(str(model["file"]))
	if not shown or str(_set_models.get_meta("files", PackedStringArray())) == str(files):
		return
	_set_models.set_meta("files", files)
	for child: Node in _set_models.get_children():
		_set_models.remove_child(child)
		child.queue_free()
	var words := Label.new()
	words.text = "Follow a booklet:"
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_font_size_override("font_size", ceili(_z(12)))
	_set_models.add_child(words)
	for model: Dictionary in its:
		var button := Button.new()
		button.text = model_name(model)
		button.set_meta("file", str(model["file"]))
		button.tooltip_text = "Build from %s's parts, following the booklet of %s: each step's parts first" % [
			str(model["set"]), ModelLibrary.tidy(str(model["name"]))]
		FocusGuard.by_keyboard(button)
		button.add_theme_font_size_override("font_size", ceili(_z(12)))
		button.custom_minimum_size = Vector2(least, least)
		button.pressed.connect(_take_offer.bind(str(model["file"])))
		_set_models.add_child(button)


## The step line: the booklet followed, its step and what is left of it.
func _say_step() -> void:
	if _step_line == null:
		return
	_step_line.visible = _booklet != null and _set_bin != null
	if not _step_line.visible:
		return
	var total: int = _booklet.steps.size()
	var pieces: int = 0
	for lot: Array in _booklet.left_in(_step, _used):
		pieces += int(lot[1])
	_step_words.text = "%s: every step built" % _booklet.name \
		if _booklet.first_open(_used) >= total and not _step_by_hand \
		else "%s, step %d of %d: %s to put in" % [_booklet.name, _step + 1, total,
			Counted.of(pieces, "part")]
	_step_words.tooltip_text = ("Following the booklet of %s (LDraw's model of it): the step's "
		+ "parts come first in the bin, marked, and the bin turns to the next step as they go "
		+ "in. ‹ and › turn it by hand.") % _booklet.name
	_step_back.disabled = _step <= 0
	_step_on.disabled = _step >= total - 1


## The parts a photo was answered with, by id -> how sure Brickognize is:
## the bin's results while they are shown, and empty once anything else is.
var _guesses: Dictionary = {}
## What of the answer the bin has no part for, said on the status line's tooltip.
var _guessed_note: String = ""
## The colour the photo was seen in, by name, or "".
var _guessed_colour: String = ""
## How sure Brickognize must be of a photo's colour for it to be taken.
const COLOUR_LEAST := 0.3


## A button in the search field, at its end, as the field's own clear button
## is: the field keeps its text clear of it.
func _add_photo_button() -> void:
	_photo_button = Button.new()
	_photo_button.flat = true
	FocusGuard.by_keyboard(_photo_button)
	_photo_button.tooltip_text = "Find a part from a photo of it"
	_photo_button.accessibility_name = "Find a part from a photo"
	_photo_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var wide: float = maxf(_z(26), least)
	_photo_button.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_photo_button.offset_left = -wide
	_photo_button.offset_right = 0
	_photo_button.pressed.connect(_ask_photo)
	_search.add_child(_photo_button)
	var picture: TextureRect = Icons.picture(PHOTO, _z(16.0), Icons.density(self))
	picture.set_anchors_preset(Control.PRESET_CENTER)
	picture.grow_horizontal = Control.GROW_DIRECTION_BOTH
	picture.grow_vertical = Control.GROW_DIRECTION_BOTH
	picture.modulate = Color(1, 1, 1, 0.8)
	_photo_button.add_child(picture)
	for kind: String in ["normal", "read_only"]:
		var style: StyleBox = _search.get_theme_stylebox(kind).duplicate()
		style.content_margin_right = maxf(style.content_margin_right, 0.0) + wide
		_search.add_theme_stylebox_override(kind, style)

	_picker = PickImage.new()
	_picker.camera = by_finger
	_picker.picked.connect(_identify)
	_picker.failed.connect(func(why: String) -> void:
		if why != "no picture chosen":
			_status.text = why)
	add_child(_picker)
	_brickognize = Brickognize.new()
	_brickognize.answered.connect(show_guesses)
	_brickognize.failed.connect(func(why: String) -> void:
		_status.text = why
		_status.tooltip_text = why)
	add_child(_brickognize)


## The camera pressed: the photo goes to Brickognize, a third party, which
## is said before the first one and never sent without one chosen.
func _ask_photo() -> void:
	if bool(ShellPrefs.value("photo_told")):
		# Straight from the press: a browser opens its picker only while a
		# real click is still being handled (PickImage).
		_picker.ask()
		return
	if _telling != null:
		return
	# The words Build mode's "Where does this go?" says too (partstep). Its
	# answer is the picker itself: what is sent is the photo chosen there.
	_telling = BwDialog.create(self, "Find a part from a photo", Brickognize.TERMS,
		"Choose a photo", "Cancel")
	var asked: BwDialog = _telling
	var said: BwDialog.Result = await asked.ask()
	if _telling == asked:
		_telling = null
	if said == BwDialog.Result.PRIMARY:
		ShellPrefs.put("photo_told", true)
		# Still inside the press: the answer is given in the button's own
		# pressed signal, so a browser opens its picker (PickImage).
		_picker.ask()


func _identify(photo: Image) -> void:
	_status.text = "Asking Brickognize what part this is…"
	_status.tooltip_text = ""
	_brickognize.identify(photo)


## A photo's answer as the bin's results: each guess's BrickLink number as
## the part here, most likely first, with how sure Brickognize is.
func show_guesses(guesses: Array) -> void:
	var found: Array[PartLibrary.PartInfo] = []
	var scores: Dictionary = {}
	var none: PackedStringArray = PackedStringArray()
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
	_guessed_note = "" if none.is_empty() else (
		"Also named, and not parts here: BrickLink %s" % ", ".join(none))
	if found.is_empty():
		_status.text = ("Brickognize saw no part it knows in that photo: try another, the part "
			+ "alone on a plain background") if guesses.is_empty() \
			else "Brickognize named parts this build has not got: %s" % ", ".join(none)
		_status.tooltip_text = _status.text
		return
	# Parts, not constructions: what was shown under Techniques gives way.
	if _category == TECHNIQUES:
		_category = "All"
		for child: Node in _category_row.get_children():
			(child as Button).button_pressed = str(child.get_meta("category", "")) == _category
	_listing_set = false
	_results = found
	_guesses = scores
	# In the colour the photo shows, taken in hand as an element number's
	# is: the photo of a black slope was shown in red, the colour that was
	# in hand (walk256 S3). Kept as it is where Brickognize is not sure.
	_guessed_colour = ""
	var seen: Dictionary = _brickognize.colour
	var code: int = int(PartLibrary.by_bricklink.get(int(seen.get("bricklink", -1)), -1)) \
		if not seen.is_empty() and float(seen.get("score", 0.0)) >= COLOUR_LEAST else -1
	if code >= 0 and library.colors.has(code):
		_guessed_colour = library.color(code).name
		if code != _selected_color:
			_on_colour(code)
	_fill_grid()


# ── palettes (APP_UX6 palettes): the person's own, kept for every model ──────
#
# Studio's custom palettes: a palette is named, holds parts in their colours
# and whole sub-assemblies, and is kept apart from any model (PartShelf), so
# what was gathered in one model is two presses away in the next: Palettes,
# then its name. Favourites stays as it was: right-click a part, one list.
#
# Filled from what the person already has in front of them: the part in
# hand, the parts selected in the model each in its colour, or the selection
# as one sub-assembly, named. A part chosen from a palette is taken in hand in
# its own colour, as a set's tile is; a sub-assembly is held whole, as a
# technique is, and put down as an assembly of its own name.

## The person's palettes, as a category beside Favourites.
const PALETTES := "Palettes"
const PALETTES_TIP := ("Your own palettes: parts in their colours and sub-assemblies, "
	+ "named and kept for every model")
const SUBMODEL := "res://assets/ui/tools/submodel.svg"
## Add's rows, and More's.
enum { ADD_HELD, ADD_PARTS, ADD_ASSEMBLY }
enum { MORE_TAKE_OUT, MORE_RENAME, MORE_DELETE }

## The palette open, by its id; "" lists them all.
var _shelf_open: String = ""
## Its entry chosen last, by id: what Take out and Rename act on.
var _shelf_chosen: String = ""
var _shelf_line: HBoxContainer
var _shelf_back: Button
var _shelf_name: LineEdit
var _shelf_new: Button
var _shelf_add: MenuButton
var _shelf_more: MenuButton
## PartShelf.palettes_revision when the view was drawn, and when the file
## was last looked at for another window's change.
var _shelf_seen: int = -1
var _shelf_looked: int = 0
## PartShelf.palettes_revision when the Palettes chip was last counted.
var _chip_seen: int = -1
## A sub-assembly's name asked for (NameQuestion), and a palette's or an
## entry's going asked (BwDialog), while they are up.
var _name_asker: NameQuestion
var _asking: BwDialog
## A sub-assembly's parts read from its lines, by its entry's id.
var _assembly_items: Dictionary = {}


## The line under the chips while Palettes is chosen: New palette over the
## list; an open one's way back, its name to type over, Add and More.
func _build_shelf_line(root: Control) -> void:
	_shelf_line = HBoxContainer.new()
	_shelf_line.visible = false
	_shelf_line.add_theme_constant_override("separation", int(_z(4)))
	root.add_child(_shelf_line)
	_shelf_back = Button.new()
	_shelf_back.text = "‹"
	_shelf_back.tooltip_text = "Every palette"
	_shelf_back.accessibility_name = "Every palette"
	_shelf_back.pressed.connect(func() -> void: _open_palette(""))
	_shelf_line.add_child(_shelf_back)
	_shelf_name = LineEdit.new()
	_shelf_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shelf_name.custom_minimum_size = Vector2(_z(64), least)
	_shelf_name.max_length = PartShelf.NAME_MOST
	_shelf_name.accessibility_name = "The palette's name"
	_shelf_name.tooltip_text = "The palette's name: type over it to rename it"
	# The person's own words, drawn as they are in every language.
	_shelf_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_shelf_name.add_theme_font_size_override("font_size", ceili(_z(12)))
	_shelf_name.text_submitted.connect(func(_text: String) -> void:
		_rename_palette()
		_shelf_name.release_focus())
	_shelf_name.focus_exited.connect(_rename_palette)
	_shelf_line.add_child(_shelf_name)
	_shelf_new = Button.new()
	_shelf_new.text = "New palette"
	_shelf_new.tooltip_text = ("A palette of your own, named: fill it with the part in hand or the "
		+ "parts selected in the model, each in its colour or as one sub-assembly")
	_shelf_new.pressed.connect(_new_palette)
	_shelf_line.add_child(_shelf_new)
	_shelf_add = MenuButton.new()
	_shelf_add.text = "Add"
	_shelf_add.flat = false
	_shelf_add.tooltip_text = "Keep the part in hand, or the parts selected in the model, in this palette"
	var adding: PopupMenu = _shelf_add.get_popup()
	adding.add_item("The part in hand, in its colour", ADD_HELD)
	adding.add_item("The selected parts, each in its colour", ADD_PARTS)
	adding.add_item("The selection, as one sub-assembly…", ADD_ASSEMBLY)
	adding.about_to_popup.connect(_ready_add_rows)
	adding.id_pressed.connect(_on_add)
	_shelf_line.add_child(_shelf_add)
	_shelf_more = MenuButton.new()
	_shelf_more.text = "More"
	_shelf_more.flat = false
	_shelf_more.tooltip_text = "Take the one chosen out, rename a sub-assembly, or delete the palette"
	var more: PopupMenu = _shelf_more.get_popup()
	more.add_item("Take the one chosen out", MORE_TAKE_OUT)
	more.add_item("Rename the sub-assembly chosen…", MORE_RENAME)
	more.add_separator()
	more.add_item("Delete this palette…", MORE_DELETE)
	more.about_to_popup.connect(_ready_more_rows)
	more.id_pressed.connect(_on_more)
	_shelf_line.add_child(_shelf_more)
	for button: Button in [_shelf_back, _shelf_new, _shelf_add, _shelf_more]:
		FocusGuard.by_keyboard(button)
		button.add_theme_font_size_override("font_size", ceili(_z(12)))
		button.custom_minimum_size = Vector2(maxf(least, _z(24)), least)


## The line as the category and the palette open say.
func _show_shelf_line() -> void:
	if _shelf_line == null:
		return
	_shelf_line.visible = _category == PALETTES
	# The line takes room the chips' rows were counted in (_chip_rows_room).
	_fold_soon()
	var open: bool = not _shelf_open.is_empty()
	for control: Control in [_shelf_back, _shelf_name, _shelf_add, _shelf_more]:
		control.visible = open
	_shelf_new.visible = not open
	if open and not _shelf_name.has_focus():
		_shelf_name.text = str(PartShelf.palette(_shelf_open).get("name", ""))


## Every palette, or the one open, its entries narrowed by [param query].
func _fill_palettes(query: String) -> void:
	_empty_for_rows()
	_shelf_seen = PartShelf.palettes_revision
	var open: Dictionary = PartShelf.palette(_shelf_open) if not _shelf_open.is_empty() else {}
	if open.is_empty():
		_shelf_open = ""
	_show_shelf_line()
	var needles: PackedStringArray = PartLibrary.in_ldraw_words(query).split(" ", false)
	if open.is_empty():
		_set_columns(false)
		_grid.add_theme_constant_override("v_separation", int(_z(4)))
		for one: Dictionary in PartShelf.palettes():
			if needles.is_empty() or _palette_answers(one, query, needles):
				_grid.add_child(_palette_row(one))
		_update_status()
		return
	_set_columns(not _list.button_pressed)
	_grid.add_theme_constant_override("v_separation", 0 if _list.button_pressed else int(_z(4)))
	for entry: Dictionary in open["entries"]:
		if entry.has("ldraw"):
			if needles.is_empty() or str(entry["name"]).to_lower().contains(query.to_lower()):
				_grid.add_child(_assembly_cell(entry))
			continue
		var info: PartLibrary.PartInfo = _entry_part(entry)
		if info == null or not needles.is_empty() \
				and PartLibrary.matched(info, needles) == PartLibrary.NOT_MATCHED:
			continue
		var key: String = "%s/%d" % [info.id, int(entry["colour"])]
		var cell: Control = _make_row(info, key) if _list.button_pressed else _make_cell(info, key)
		cell.set_meta("entry", str(entry["id"]))
		_grid.add_child(cell)
	_tell_apart()
	if not _shelf_chosen.is_empty():
		_light_entry(_shelf_chosen)
	_update_status()


## An entry's part as this build has it, or null: a part made on another
## computer, or a build older than the part, has none.
func _entry_part(entry: Dictionary) -> PartLibrary.PartInfo:
	var info: PartLibrary.PartInfo = library.parts.get(library.resolve(str(entry["part"])))
	return info if info != null and info.reachable else null


## Whether a palette's name, or anything in it, answers what is typed.
func _palette_answers(one: Dictionary, query: String, needles: PackedStringArray) -> bool:
	if str(one["name"]).to_lower().contains(query.to_lower()):
		return true
	for entry: Dictionary in one["entries"]:
		if entry.has("ldraw"):
			if str(entry["name"]).to_lower().contains(query.to_lower()):
				return true
			continue
		var info: PartLibrary.PartInfo = _entry_part(entry)
		if info != null and PartLibrary.matched(info, needles) != PartLibrary.NOT_MATCHED:
			return true
	return false


## "12 parts, 1 sub-assembly".
static func palette_counts(one: Dictionary) -> String:
	var parts: int = 0
	var assemblies: int = 0
	for entry: Dictionary in one.get("entries", []):
		if entry.has("ldraw"):
			assemblies += 1
		else:
			parts += 1
	if assemblies == 0:
		return Counted.of(parts, "part")
	if parts == 0:
		return Counted.of(assemblies, "sub-assembly", "sub-assemblies")
	return "%s, %s" % [Counted.of(parts, "part"), Counted.of(assemblies, "sub-assembly", "sub-assemblies")]


## A palette's row in the list: a picture of what it holds first, its name and
## what it holds.
func _palette_row(one: Dictionary) -> Control:
	var name: String = str(one["name"])
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, _z(52))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FocusGuard.by_keyboard(button)
	button.add_theme_stylebox_override("focus", FocusGuard.ring())
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.set_meta("palette", str(one["id"]))
	button.set_meta("palette_name", name)
	button.accessibility_name = name
	button.accessibility_description = palette_counts(one)
	button.tooltip_text = "“%s”: %s\nChoose it to open it" % [name, palette_counts(one)]
	button.pressed.connect(_open_palette.bind(str(one["id"])))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = _z(4)
	row.offset_right = -_z(6)
	row.add_theme_constant_override("separation", int(_z(8)))
	button.add_child(row)
	var image: ThumbTile = _entry_picture((one["entries"] as Array).front() if not (one["entries"] as Array).is_empty()
		else {})
	image.custom_minimum_size = Vector2(_z(44), _z(44))
	image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(image)
	if not image.part_id.is_empty():
		button.set_meta("tile", image)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var title := Label.new()
	title.text = name
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	title.clip_text = true
	title.add_theme_font_size_override("font_size", ceili(_z(12)))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(title)
	var held := Label.new()
	held.text = palette_counts(one)
	held.add_theme_font_size_override("font_size", ceili(_z(11)))
	held.modulate = Color(1, 1, 1, 0.75)
	held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(held)
	return button


## A picture of [param entry]: a part in its colour, or a sub-assembly drawn
## whole; an empty one for none.
func _entry_picture(entry: Dictionary) -> ThumbTile:
	if entry.is_empty():
		return ThumbTile.new()
	if entry.has("ldraw"):
		var id: String = _assembly_picture(entry)
		var whole := ThumbTile.new(id, 16)
		var ready_whole: ImageTexture = thumbnails.peek(id, 16) if thumbnails else null
		if ready_whole:
			whole.show_picture(ready_whole, false)
		return whole
	var info: PartLibrary.PartInfo = _entry_part(entry)
	if info == null:
		return ThumbTile.new()
	var image := ThumbTile.new(info.id, int(entry["colour"]))
	image.sketch = info
	image.sketch_colour = _sketch_colour(int(entry["colour"]))
	var ready_now: ImageTexture = thumbnails.peek(info.id, int(entry["colour"])) if thumbnails else null
	if ready_now:
		image.show_picture(ready_now, false)
	return image


## A sub-assembly's parts as Carry holds them, read from its lines once.
func _assembly_parts(entry: Dictionary) -> Array:
	var id: String = str(entry["id"])
	if not _assembly_items.has(id):
		_assembly_items[id] = Carry.from_kept(entry, library)
	return _assembly_items[id]


## What a sub-assembly's picture is asked for by, offered to the pictures:
## its lines' own, so a sub-assembly kept twice is drawn once.
func _assembly_picture(entry: Dictionary) -> String:
	var id: String = "palette:" + str(entry["ldraw"]).md5_text()
	if thumbnails:
		var ids := PackedStringArray()
		for item: Dictionary in _assembly_parts(entry):
			if not ids.has(str(item["part"])):
				ids.append(str(item["part"]))
		var kept: Dictionary = entry.duplicate()
		thumbnails.offer_group(id, ids, func(_colour: int) -> Array:
			return Carry.from_kept(kept, library))
	return id


## A sub-assembly's tile (or row, under List): its picture whole, its name,
## and the mark the model tree gives a sub-assembly.
func _assembly_cell(entry: Dictionary) -> Control:
	var name: String = str(entry["name"])
	var count: int = int(entry["count"])
	var button := Button.new()
	button.toggle_mode = true
	FocusGuard.by_keyboard(button)
	button.add_theme_stylebox_override("focus", FocusGuard.ring())
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.set_meta("entry", str(entry["id"]))
	button.set_meta("assembly", name)
	# Its own colours: the colour in hand never draws it again (_on_colour).
	button.set_meta("key", "assembly:" + str(entry["id"]))
	button.accessibility_name = "%s, a sub-assembly of %s" % [name, Counted.of(count, "part")]
	button.tooltip_text = "“%s”: a sub-assembly of %s\nChoose it to hold it whole: a click puts it down" % [
		name, Counted.of(count, "part")]
	button.pressed.connect(_on_assembly.bind(str(entry["id"])))
	var image: ThumbTile = _entry_picture(entry)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.set_meta("tile", image)
	var label := Label.new()
	label.text = name
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", ceili(_z(11)))
	label.modulate = Color(1, 1, 1, 0.86)
	var mark: TextureRect = Icons.picture(SUBMODEL, _z(14.0), Icons.density(self))
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _list.button_pressed:
		button.custom_minimum_size = Vector2(0, maxf(_z(ROW + 6.0), least))
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.set_anchors_preset(Control.PRESET_FULL_RECT)
		line.offset_left = _z(4)
		line.offset_right = -_z(6)
		line.add_theme_constant_override("separation", int(_z(6)))
		button.add_child(line)
		image.custom_minimum_size = Vector2(_z(ROW + 4.0), _z(ROW + 4.0))
		line.add_child(image)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		line.add_child(label)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(mark)
		var many := Label.new()
		many.text = Counted.of(count, "part")
		many.mouse_filter = Control.MOUSE_FILTER_IGNORE
		many.add_theme_font_size_override("font_size", ceili(_z(11)))
		many.modulate = Color(1, 1, 1, 0.7)
		many.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(many)
		return button
	button.custom_minimum_size = Vector2(_z(74), _z(84))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 0)
	button.add_child(box)
	image.custom_minimum_size = Vector2(0, _z(52))
	image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(image)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = NAME_LINES
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	label.custom_minimum_size.y = _name_tall()
	box.add_child(label)
	mark.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mark.offset_left = _z(4.0)
	mark.offset_right = _z(18.0)
	mark.offset_top = _z(4.0)
	mark.offset_bottom = _z(18.0)
	button.add_child(mark)
	return button


## The tiles of a palette lit for [param entry_id] alone.
func _light_entry(entry_id: String) -> void:
	for child: Node in _grid.get_children():
		if child is Button and child.has_meta("entry"):
			(child as Button).button_pressed = str(child.get_meta("entry")) == entry_id


## The open palette's entry with [param entry_id], or none.
func _palette_entry(entry_id: String) -> Dictionary:
	for entry: Dictionary in PartShelf.palette(_shelf_open).get("entries", []):
		if str(entry["id"]) == entry_id:
			return entry
	return {}


## A palette opened, or with "" every palette listed.
func _open_palette(id: String) -> void:
	if _category != PALETTES:
		_on_category(PALETTES)
	_shelf_open = id
	_shelf_chosen = ""
	_show_shelf_line()
	_search_soon(_search.text)


func _new_palette() -> void:
	# In the reader's language: once made, the name is theirs, drawn as it is.
	var id: String = PartShelf.make_palette(tr("Palette"))
	_refresh_shelf()
	_open_palette(id)
	# Named at once, by typing: the name is chosen, so any key types over it.
	_shelf_name.grab_focus()
	_shelf_name.select_all()


func _rename_palette() -> void:
	if _shelf_open.is_empty():
		return
	var was: String = str(PartShelf.palette(_shelf_open).get("name", ""))
	if _shelf_name.text.strip_edges().is_empty():
		_shelf_name.text = was
		return
	if PartShelf.rename_palette(_shelf_open, _shelf_name.text):
		_say("Palette renamed “%s”" % str(PartShelf.palette(_shelf_open)["name"]))


## A sub-assembly chosen: held whole once its parts' shapes are here, as an
## assembly of its own name when it is put down.
func _on_assembly(entry_id: String) -> void:
	var by_keyboard: bool = FocusGuard.keys_with_a_control(get_viewport())
	var entry: Dictionary = _palette_entry(entry_id)
	_shelf_chosen = entry_id
	_light_entry(entry_id)
	if entry.is_empty():
		return
	var ids := PackedStringArray()
	for item: Dictionary in _assembly_parts(entry):
		if not ids.has(str(item["part"])):
			ids.append(str(item["part"]))
	if not await _all_here(ids):
		_status.text = "“%s” could not be had: its parts did not load" % str(entry["name"])
		return
	# Read again now every shape is here: its frame is worked out from them.
	var parts: Array = Carry.from_kept(entry, library)
	if parts.is_empty():
		_status.text = "“%s” could not be had: its parts did not load" % str(entry["name"])
		return
	var group: String = _unused_assembly(str(entry["name"]))
	for item: Dictionary in parts:
		item["group"] = group
		item["unit"] = ""
	construction_chosen.emit(parts, str(entry["name"]))
	_keys_to_model(by_keyboard)


## Whether every one of [param ids]'s shapes is here, fetched first on the web.
func _all_here(ids: PackedStringArray) -> bool:
	var waiting: Array[String] = []
	for id: String in ids:
		if not library.is_resident(id) and library.mesh_for(id) == null:
			library.request_mesh(id, true)
			waiting.append(id)
	var asked: int = Time.get_ticks_msec()
	while not waiting.is_empty() and Time.get_ticks_msec() - asked < FETCH_WAIT_MS:
		await get_tree().process_frame
		waiting = waiting.filter(func(id: String) -> bool: return not library.is_resident(id))
	for id: String in ids:
		if library.mesh_for(id) == null:
			return false
	return true


## [param wanted], or with a number after it, where the model has no
## assembly of that name at any depth: put down, a sub-assembly from a
## palette is one of its own, never another copy of one the model has.
func _unused_assembly(wanted: String) -> String:
	return unused_assembly(builder, wanted)


## [method _unused_assembly] for [param builder]'s model: the parts
## browser's palettes put theirs down by it too.
static func unused_assembly(builder: Builder, wanted: String) -> String:
	var taken: Dictionary = {}
	if builder != null and builder.world != null:
		for brick: BrickWorld.Brick in builder.world.bricks():
			taken[brick.group] = true
			for segment: String in brick.unit.split("/", false):
				taken[segment.get_slice("#", 0)] = true
		for path: Variant in builder.world.unit_steps.keys():
			for segment: String in str(path).split("/", false):
				taken[segment.get_slice("#", 0)] = true
	var base: String = wanted.strip_edges() if not wanted.strip_edges().is_empty() else "Sub-assembly"
	if not taken.has(base):
		return base
	var n: int = 2
	while taken.has("%s %d" % [base, n]):
		n += 1
	return "%s %d" % [base, n]


## The part in hand, or the part chosen last: [part, colour], or none.
func _held_pair() -> Array:
	var part: String = builder.held_part if builder != null and not builder.held_part.is_empty() \
		else _selected_part
	return [] if part.is_empty() else [part, _selected_color]


## The bricks selected in the model, the model's own parts (not its floor).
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
func _ready_add_rows() -> void:
	var rows: PopupMenu = _shelf_add.get_popup()
	var none: bool = _selected_bricks().is_empty()
	rows.set_item_disabled(rows.get_item_index(ADD_HELD), _held_pair().is_empty())
	rows.set_item_tooltip(rows.get_item_index(ADD_HELD),
		"Choose a part in the bin first" if _held_pair().is_empty() else "")
	for id: int in [ADD_PARTS, ADD_ASSEMBLY]:
		rows.set_item_disabled(rows.get_item_index(id), none)
		rows.set_item_tooltip(rows.get_item_index(id), "Select parts in the model first" if none else "")


func _on_add(id: int) -> void:
	if _shelf_open.is_empty():
		return
	var name: String = str(PartShelf.palette(_shelf_open).get("name", ""))
	match id:
		ADD_HELD:
			var pair: Array = _held_pair()
			if pair.is_empty():
				_say("Choose a part in the bin first")
				return
			var added: int = PartShelf.keep_parts(_shelf_open, [pair])
			var info: PartLibrary.PartInfo = library.parts.get(str(pair[0]))
			var what: String = tile_name(info) if info != null else str(pair[0])
			_say(("Kept %s in “%s”" if added > 0 else "%s is in “%s” already") % [what, name])
		ADD_PARTS:
			var pairs: Array = []
			for brick: BrickWorld.Brick in _selected_bricks():
				pairs.append([brick.part_id, brick.color_code])
			if pairs.is_empty():
				_say("Select parts in the model first")
				return
			var added: int = PartShelf.keep_parts(_shelf_open, pairs)
			_say("Kept %s in “%s”, each in its colour" % [Counted.of(added, "part"), name] if added > 0
				else "Every part selected is in “%s” already" % name)
		ADD_ASSEMBLY:
			var bricks: Array[BrickWorld.Brick] = _selected_bricks()
			if bricks.is_empty():
				_say("Select parts in the model first")
				return
			var ids: Array = bricks.map(func(brick: BrickWorld.Brick) -> int: return brick.id)
			# As built: a section broken out is kept as it goes in the model.
			var held: Array = Carry.gather(builder.world, library, ids, false, true)
			if held.is_empty():
				return
			var ldraw: String = Carry.as_ldraw(held)
			# Too many to read back is said now, not when it is put down.
			if PartShelf.too_big(ldraw):
				_say("%s are more than a sub-assembly can keep: keep part of it" %
					Counted.of(held.size(), "part"))
				return
			var made: String = Carry.made_text(held, library)
			var palette_id: String = _shelf_open
			_ask_name("Keep as a sub-assembly", "Keep", assembly_named(bricks),
				func(given: String) -> void:
					if PartShelf.keep_assembly(palette_id, given, ldraw, held.size(),
							made).is_empty():
						return
					_say("Kept the sub-assembly “%s”, %s, in “%s”" % [PartShelf.clean_name(given)
						if not PartShelf.clean_name(given).is_empty() else "Sub-assembly",
						Counted.of(held.size(), "part"), name])
					_redraw_palettes(), palette_id)
			return
	_redraw_palettes()


## What a selection kept as a sub-assembly is called first: the assembly it
## all is, when it is one, else "Sub-assembly" (the parts browser's too).
static func assembly_named(bricks: Array[BrickWorld.Brick]) -> String:
	var group: String = bricks[0].group if not bricks.is_empty() else ""
	for brick: BrickWorld.Brick in bricks:
		if brick.group != group:
			return String(TranslationServer.translate("Sub-assembly"))
	return group if not group.is_empty() else String(TranslationServer.translate("Sub-assembly"))


## More's rows greyed where they would do nothing.
func _ready_more_rows() -> void:
	var rows: PopupMenu = _shelf_more.get_popup()
	var chosen: Dictionary = _palette_entry(_shelf_chosen)
	rows.set_item_disabled(rows.get_item_index(MORE_TAKE_OUT), chosen.is_empty())
	rows.set_item_tooltip(rows.get_item_index(MORE_TAKE_OUT),
		"Choose a part or a sub-assembly in the palette first" if chosen.is_empty() else "")
	rows.set_item_disabled(rows.get_item_index(MORE_RENAME), not chosen.has("ldraw"))
	rows.set_item_tooltip(rows.get_item_index(MORE_RENAME),
		"" if chosen.has("ldraw") else "Choose a sub-assembly in the palette first")


func _on_more(id: int) -> void:
	if _shelf_open.is_empty():
		return
	var palette_id: String = _shelf_open
	var one: Dictionary = PartShelf.palette(palette_id)
	var chosen: Dictionary = _palette_entry(_shelf_chosen)
	match id:
		MORE_TAKE_OUT:
			if chosen.is_empty():
				return
			var entry_id: String = str(chosen["id"])
			if not chosen.has("ldraw"):
				PartShelf.take_out(palette_id, entry_id)
				_shelf_chosen = ""
				_say("Took it out of “%s”" % str(one["name"]))
				_redraw_palettes()
				return
			# A sub-assembly is kept nowhere else: asked first.
			_ask("Take the sub-assembly out?", "“%s” goes from “%s”. Models built with it keep their parts." % [
				str(chosen["name"]), str(one["name"])], "Take out", func() -> void:
					PartShelf.take_out(palette_id, entry_id)
					_shelf_chosen = ""
					_redraw_palettes())
		MORE_RENAME:
			if not chosen.has("ldraw"):
				return
			var entry_id: String = str(chosen["id"])
			_ask_name("Rename the sub-assembly", "Rename", str(chosen["name"]), func(given: String) -> void:
				PartShelf.rename_entry(palette_id, entry_id, given)
				_redraw_palettes(), palette_id, entry_id)
		MORE_DELETE:
			_ask("Delete this palette?", "“%s” and the %s in it go. Models built with them keep their parts." % [
				str(one["name"]), palette_counts(one)], "Delete", func() -> void:
					PartShelf.delete_palette(palette_id)
					_say("Deleted the palette “%s”" % str(one["name"]))
					_shelf_open = ""
					_redraw_palettes())


## A sub-assembly's name in the palette [param palette_id] asked for, the
## app's one name question (NameQuestion), [param given] first, and
## [param then] given it. Another sub-assembly of that palette's name is
## said taken as it is typed, the next free one offered; [param own_entry],
## the entry being renamed, may keep its own.
func _ask_name(title: String, ok: String, given: String, then: Callable, palette_id: String,
		own_entry: String = "") -> void:
	if _name_asker != null:
		return
	var asking := NameQuestion.new()
	for entry: Dictionary in PartShelf.palette(palette_id).get("entries", []):
		if entry.has("ldraw") and str(entry["id"]) != own_entry:
			asking.names.append(str(entry["name"]))
	asking.taken_words = "A sub-assembly in this palette is called “%s” already."
	asking.refuse = func(name: String) -> String:
		return (tr("A name is %d letters at most.") % PartShelf.NAME_MOST) \
			if name.length() > PartShelf.NAME_MOST else ""
	_name_asker = asking
	var named: String = await asking.ask(self, title, "Its name in the palette", given, ok)
	if _name_asker == asking:
		_name_asker = null
	if not named.is_empty():
		then.call(named)


## A question with [param ok] to go ahead, and [param then] if it is chosen.
## [param ok] cannot be taken back (Delete, Take out): in the danger role,
## the keys on Cancel.
func _ask(title: String, words: String, ok: String, then: Callable) -> void:
	if _asking != null:
		return
	var asked: BwDialog = BwDialog.create(self, title, words, ok, "Cancel")
	asked.danger = true
	_asking = asked
	var said: BwDialog.Result = await asked.ask()
	if _asking == asked:
		_asking = null
	if said == BwDialog.Result.PRIMARY:
		then.call()


## What was done, on the window's status bar.
func _say(words: String) -> void:
	if verbs != null and verbs.say.is_valid():
		verbs.say.call(words)
	else:
		_status.text = words


## The palettes changed here or in another window: the chip's count, and
## what shows of them.
func _redraw_palettes() -> void:
	_refresh_shelf()
	if _category == PALETTES:
		_search_soon(_search.text)


## Each frame: the line kept to the category, and while a palette shows,
## about once a second, another window's change to them read and shown.
func _watch_palettes() -> void:
	if _shelf_line == null:
		return
	if _shelf_line.visible != (_category == PALETTES):
		_show_shelf_line()
	# The chip's count, whatever shows: a palette the person's Claude made
	# (mcppalettes) left it saying "Palettes 0" beside the palette.
	if PartShelf.palettes_revision != _chip_seen:
		_chip_seen = PartShelf.palettes_revision
		_refresh_shelf()
	if _category != PALETTES or not is_visible_in_tree():
		return
	var now: int = Time.get_ticks_msec()
	if now - _shelf_looked < 1000:
		return
	_shelf_looked = now
	if (PartShelf.palettes_changed() or PartShelf.palettes_revision != _shelf_seen) \
			and not _shelf_name.has_focus():
		_redraw_palettes()


## The status line under a palette, or under the list of them.
func _say_palettes() -> void:
	_status.tooltip_text = ""
	if _shelf_open.is_empty():
		var count: int = PartShelf.palettes().size()
		_status.text = ("No palettes yet: New palette makes one, and Add fills it from the model"
			if count == 0 else "%s, for any model: choose one to open it" % Counted.of(count, "palette"))
		return
	var one: Dictionary = PartShelf.palette(_shelf_open)
	if (one.get("entries", []) as Array).is_empty():
		_status.text = "Empty: select parts in the model, or choose a part in the bin, then Add"
		return
	_status.text = "%s: a part is taken in hand in its colour, a sub-assembly held whole" % palette_counts(one)
	_status.tooltip_text = "Right-click a part to keep it in Favourites too"


## The palettes' controls by name, for a probe and a browser check.
func _palette_controls() -> Dictionary:
	var named: Dictionary = {}
	for child: Node in _category_row.get_children():
		if str(child.get_meta("category", "")) == PALETTES:
			named["palettes"] = child
	if _shelf_line == null:
		return named
	named["palette new"] = _shelf_new
	named["palette back"] = _shelf_back
	named["palette name"] = _shelf_name
	named["palette add"] = _shelf_add
	named["palette more"] = _shelf_more
	for child: Node in _grid.get_children():
		if child.has_meta("palette_name"):
			named["palette row " + str(child.get_meta("palette_name"))] = child
		elif child.has_meta("assembly"):
			named["sub-assembly " + str(child.get_meta("assembly"))] = child
	if _name_asker != null and _name_asker.field != null:
		named["name field"] = _name_asker.field.text_box()
		named["name ok"] = _name_asker.dialog.primary_button()
	if _asking != null:
		named["ask ok"] = _asking.primary_button()
	return named


## The palette open, by its id, or "" (for a probe).
func palette_open() -> String:
	return _shelf_open
