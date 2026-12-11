## The one colour picker (uxfixD, 12-09). Every place a colour is chosen from
## the whole list shows this: Full's All colours (by the palette's link and
## the inspector's Colour row), Simple's All colours, the phone's and the
## tablet's Colour sheet, and the minifigure builder's colours under its
## parts (polish5), the part in the slot's colours first. Before it there
## were four: a popover of 14-unit squares with an "Older colours too" row
## that had no control, Simple's sheet of named dots, the phone's unnamed
## squares and the minifigure's strip of 14-unit squares with a dot on the
## part's, under three names (All colours, Colour, Every colour; uxaudit4
## item 1).
##
##   search        a colour by its name or number (PartsBin.colours_named),
##                 Enter takes the first
##   Common        the app's Common 20 in their order (PartsBin.COMMON), as
##                 every row of colours shows them (uxaudit6 item 8), the
##                 colour in use before them where it is not one, in sight as
##                 it opens (tabpaint)
##   the part's    what the part in hand (or selected) comes in, each with in
##                 how many sets, then "Also made in"
##   Recent        the colours last taken, from any host (SimpleTray's list)
##   by kind      Solid, Transparent, Chrome metallic pearl, the rest
##                 (PartsBin.GROUPS), the current colours; "Older colours
##                 too" a real switch for the rest
##
## Each swatch is named under its face, drawn as what it is (ColourFace). A
## swatch pressed is [signal picked]: what that does is the host's one rule
## (Main.pick_colour: with parts selected it paints them, one undo; with none
## it is the colour in hand).
class_name ColourPicker
extends VBoxContainer

signal picked(code: int)

## A swatch's box and its face, at a desk and under a finger.
const TILE_DESK := Vector2(64.0, 0.0)
const TILE_FINGER := Vector2(82.0, 0.0)
const FACE_DESK := 28.0
const FACE_FINGER := 40.0
const RECENT_MOST := 10
const PART_MOST := 24
## Recent's most under [member common]: one row of a finger's swatches, so
## the kinds start near.
const RECENT_ROW := 4

var library: PartLibrary
## The part whose colours lead ("" none).
var part: String = ""
## The colour lit as the one in use (-1 none: a selection of several).
var chosen: int = -1
var by_finger: bool = false
## Its own search field (a host with a search of its own drives [method find]).
var own_search: bool = true
## Its own scroll under the search (a host that scrolls already, a phone's
## sheet, holds it whole).
var own_scroll: bool = true
## For a host that is the only palette in sight (a phone's and a tablet's
## Colour sheet): Recent one row, under Common, which every host now opens
## on. tabpaint's own Common under Recent stayed when uxaudit6 item 8 put
## the app's Common first, and a local of the same name read as this
## switch: every picker, the desk's too, listed Common twice and Recent
## four (sideways, 12-09).
var common: bool = false
## The parts browser's "Only parts made in it" (Studio's "Hide unavailable
## parts in the selected colour"), shown under the search and kept in step
## with it where a host lends it (the desk's All colours); null elsewhere.
var only_made: CheckBox

## "Older colours too": remembered for the visit, in every host.
static var older_too: bool = false

var _search: LineEdit
var _scroll: ScrollContainer
var _body: VBoxContainer
var _older: CheckButton
var _asked: String = ""
var _listed: Array[int] = []
var _made: bool = false


func _ready() -> void:
	if not _made:
		build()


## Its rows made: the search, then the lists (made again by [method fill]).
func build() -> void:
	_made = true
	add_theme_constant_override("separation", 8 if by_finger else 6)
	if own_search:
		_search = LineEdit.new()
		_search.name = "colour_find"
		_search.theme_type_variation = &"SearchField"
		_search.placeholder_text = tr("Find a colour by name or number")
		_search.clear_button_enabled = true
		_search.text_changed.connect(find)
		_search.text_submitted.connect(_entered)
		add_child(_search)
	if only_made != null:
		var mirror := CheckBox.new()
		mirror.name = "only_made"
		mirror.text = tr("Only parts made in it")
		mirror.tooltip_text = only_made.tooltip_text
		mirror.set_pressed_no_signal(only_made.button_pressed)
		FocusGuard.by_keyboard(mirror)
		var source: CheckBox = only_made
		mirror.toggled.connect(func(on: bool) -> void:
			if is_instance_valid(source):
				source.button_pressed = on)
		add_child(mirror)
	_body = VBoxContainer.new()
	_body.name = "colour_lists"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6 if by_finger else 4)
	if own_scroll:
		_scroll = ScrollContainer.new()
		_scroll.name = "colour_scroll"
		_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_scroll.add_child(_body)
		add_child(_scroll)
	else:
		add_child(_body)
	fill()


## [param text] asked for, as if typed: the colours that answer it, best first.
func find(text: String) -> void:
	_asked = text.strip_edges()
	if _search != null and _search.text != text:
		_search.text = text
	fill()


## The first colour listed taken, as Enter in the search takes it.
func take_first() -> void:
	if not _listed.is_empty():
		_pick(_listed[0])


## Enter in its search: the first colour the words name taken, and the search
## emptied, so the next name typed (Shift+C, then the name) is that name
## alone. The picker in the Parts panel stays as a colour is taken, and kept
## the words: a builder reading colours off a parts list typed dark gray
## after light grey, read as both, and found nothing (reds20). (Unquoted:
## tools/insights_names.py reads this file's quoted words as press names.)
## Words that name nothing stay, to be put right.
func _entered(_text: String) -> void:
	if _listed.is_empty():
		return
	take_first()
	if is_instance_valid(_search) and not _search.text.is_empty():
		_search.clear()


## The colours listed, in order (the first is what Enter takes).
func listed() -> Array[int]:
	return _listed


func search_field() -> LineEdit:
	return _search


## The keys in its search, for a person who opened it to type a name.
func focus_search() -> void:
	if _search != null and _search.is_inside_tree():
		_search.grab_focus()
		# What it says chosen, so the next words replace it (as Ctrl+F in
		# the Library does): words left by an Escape were typed after.
		_search.select_all()


## The swatch of [param code] in sight (the groups' first, a part's colours
## after), or null.
func swatch(code: int) -> Control:
	for one: Node in find_children("swatch_%d" % code, "", true, false):
		return one as Control
	for one: Node in find_children("part_colour_%d" % code, "", true, false):
		return one as Control
	return null


## The lists made again: what was asked, else Common, the part's colours,
## Recent and every kind.
func fill() -> void:
	if _body == null or library == null:
		return
	for child: Node in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_listed.clear()
	if not _asked.is_empty():
		var found: Array[PartLibrary.BrickColor] = PartsBin.colours_named(library, _asked)
		_heading(Counted.of(found.size(), "colour"))
		_body.add_child(_flow_of(found))
		return
	# The app's Common 20 first, in their order (PartsBin.COMMON): the same
	# set and order as every row of colours, the Parts panel's, the
	# inspector's, Simple's (uxaudit6 item 8). The colour in use goes before
	# them where it is not one, as those rows lead with it
	# (PartsBin.common_row), so the picker opens with it in sight. Then what
	# the part in hand comes in: what a builder of it asks first.
	var basic: Array[PartLibrary.BrickColor] = []
	var in_use: PartLibrary.BrickColor = library.colors.get(chosen) if chosen >= 0 else null
	if in_use != null and not PartsBin.COMMON.has(chosen) and PartsBin._in_any_group(in_use) \
			and not chosen in PartsBin.NOT_A_COLOUR:
		basic.append(in_use)
	for code: int in PartsBin.COMMON:
		var each: PartLibrary.BrickColor = library.colors.get(code)
		if each != null:
			basic.append(each)
	if not basic.is_empty():
		_heading(tr("Common")).name = "CommonTitle"
		_body.add_child(_flow_of(basic))
	_part_colours()
	var recent: Array[PartLibrary.BrickColor] = []
	var most: int = RECENT_ROW if common else RECENT_MOST
	for code: int in SimpleTray.colours():
		var colour: PartLibrary.BrickColor = library.colors.get(code)
		if colour != null and recent.size() < most and PartsBin._in_any_group(colour) \
				and not code in PartsBin.NOT_A_COLOUR:
			recent.append(colour)
	if not recent.is_empty():
		_heading(tr("Recent"))
		_body.add_child(_flow_of(recent))
	var rest: int = 0
	for group: Array in PartsBin.GROUPS:
		var now: Array[PartLibrary.BrickColor] = []
		for code: int in library.colors:
			var colour: PartLibrary.BrickColor = library.colors[code]
			if code in PartsBin.NOT_A_COLOUR or not _in(colour, group):
				continue
			if library.is_current(code) or older_too:
				now.append(colour)
			else:
				rest += 1
		if now.is_empty():
			continue
		now.sort_custom(PartsBin._in_palette_order)
		_heading(tr(str(group[0])))
		_body.add_child(_flow_of(now))
	_older = CheckButton.new()
	_older.name = "colour_older"
	_older.text = tr("Older colours too")
	_older.set_pressed_no_signal(older_too)
	_older.focus_mode = Control.FOCUS_ALL
	FocusGuard.by_keyboard(_older)
	if library.recent_since > 0:
		_older.tooltip_text = tr("Also the %d colours not in a set since %d, or in no set inventory") \
			% [rest, library.recent_since] if not older_too else ""
	_older.toggled.connect(func(on: bool) -> void:
		older_too = on
		fill.call_deferred())
	_body.add_child(_older)


func _in(colour: PartLibrary.BrickColor, group: Array) -> bool:
	return ColourPicker.in_group(colour, group)


static func in_group(colour: PartLibrary.BrickColor, group: Array) -> bool:
	if not (group[1] as Array).has(colour.drawn_as):
		return false
	var wanted: Variant = group[2]
	return wanted == null or bool(wanted) == colour.is_transparent()


## Every current colour's code, by kind as the picker lists them (Solid,
## Transparent, …), each kind in palette order: the Parts panel's rows of
## colours after its most built with, as they are pulled taller (PartsDock).
static func current_codes(library: PartLibrary) -> Array[int]:
	var out: Array[int] = []
	if library == null:
		return out
	for group: Array in PartsBin.GROUPS:
		var now: Array[PartLibrary.BrickColor] = []
		for code: int in library.colors:
			var colour: PartLibrary.BrickColor = library.colors[code]
			if code in PartsBin.NOT_A_COLOUR or not in_group(colour, group) or not library.is_current(code):
				continue
			now.append(colour)
		now.sort_custom(PartsBin._in_palette_order)
		for colour: PartLibrary.BrickColor in now:
			out.append(colour.code)
	return out


## The part's own colours, first: those its sets have it in, each with how
## many, then those no set has it in ("Also made in"). Filled in again when
## its counts come over the wire.
func _part_colours() -> void:
	var info: PartLibrary.PartInfo = library.parts.get(part) if not part.is_empty() else null
	if info == null:
		return
	var counts: Variant = library.colour_sets_of(info.id)
	if counts == null and not library.colour_sets_came.is_connected(_counts_came):
		library.colour_sets_came.connect(_counts_came, CONNECT_ONE_SHOT)
	var in_sets: Array = []
	var also: Array = []
	for one: Array in PartsBin.part_colours(library, info, PART_MOST):
		var colour: PartLibrary.BrickColor = library.colors.get(int(one[0]))
		if colour == null:
			continue
		if counts == null or int(one[1]) > 0:
			in_sets.append([colour, int(one[1])])
		else:
			also.append([colour, 0])
	# A part no set inventory counts (a minifigure's plain torso, built into
	# its sets as an assembly) still comes in its colours: they lead under
	# its name, never under "Also made in" with nothing above (polish5).
	if in_sets.is_empty():
		in_sets = also
		also = []
	var marks: Dictionary = _price_marks(info, in_sets + also)
	for pair: Array in [[tr("%s comes in") % PartsBin.said_name(info), in_sets, true],
			[tr("Also made in"), also, false]]:
		var first: bool = bool(pair[2])
		# Hide colours with no sales (Settings › Shops): those BrickLink sold
		# none of in six months, with the builder's own keys.
		if bool(ShellPrefs.value("hide_unsold_colours")):
			pair[1] = (pair[1] as Array).filter(func(each: Array) -> bool:
				return str(marks.get((each[0] as PartLibrary.BrickColor).code, [""])[0]) != "-")
		if (pair[1] as Array).is_empty():
			continue
		_heading(str(pair[0])).name = "PartColoursTitle" if first else "PartColoursAlsoTitle"
		var flow: HFlowContainer = _new_flow("PartColours" if first else "PartColoursAlso")
		for each: Array in pair[1]:
			var colour: PartLibrary.BrickColor = each[0]
			var many: int = int(each[1])
			var tile: Tile = _tile(colour, "part_colour_%d" % colour.code)
			tile.set_meta(&"part_code", colour.code)
			if counts != null and many > 0:
				tile.sub = TranslationServer.translate_plural("%s set", "%s sets", many) % Working.comma(many)
				tile.rare = many <= PartLibrary.RARE_IN
			tile.tooltip_text = PartsBin.swatch_tip(library, colour, info, 1, many if counts != null else -1)
			if marks.has(colour.code):
				var mark: Array = marks[colour.code]
				tile.price_mark = str(mark[0]) if str(mark[0]) != "-" else ""
				tile.tooltip_text += "\n" + str(mark[1])
			flow.add_child(tile)
		_body.add_child(flow)


## With the builder's own BrickLink keys (ShopPrices, Settings › Shops),
## each of [param colours]' ([colour, sets]) price for [param info]: code ->
## [mark, words], the mark "$", "$$" or "$$$" by which third of the part's
## priced colours it is in, "-" for no sales. The colours not priced yet are
## asked (a second's worth at a time) and the picker filled again as they
## come. {} without keys: no price anywhere.
func _price_marks(info: PartLibrary.PartInfo, colours: Array) -> Dictionary:
	if not ShopPrices.has_keys() or not is_inside_tree():
		return {}
	var prices: ShopPrices = ShopPrices.of(get_tree())
	# The number BrickLink sells it under, as the wanted list writes it.
	var item: String = library.shop_part(info.id, "BrickLink")
	var out: Dictionary = {}
	var each: Array = []
	var asked: Array = []
	for pair: Array in colours:
		var colour: PartLibrary.BrickColor = pair[0]
		var bricklink: int = library.bricklink_colour(colour.code)
		if bricklink < 0:
			continue
		var found: Dictionary = prices.price(item, bricklink)
		if found.is_empty():
			asked.append([item, bricklink])
		elif found.has("missing") or int(found["sold"]) == 0:
			out[colour.code] = ["-", "BrickLink: no sales in six months"]
		else:
			out[colour.code] = ["", "BrickLink: %s each, the average of %d sold in six months" % [
				ShopPrices.money(float(found["each"])), int(found["sold"])]]
			each.append([colour.code, float(found["each"])])
	each.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) < float(b[1]))
	for at: int in each.size():
		var third: int = mini(2, at * 3 / maxi(1, each.size()))
		(out[each[at][0]] as Array)[0] = "$".repeat(third + 1)
	if not asked.is_empty() and _price_asking != info.id:
		_price_asking = info.id
		_ask_prices(prices, asked, info.id)
	return out


## The part whose colours' prices are being asked, so a fill meanwhile asks
## them once.
var _price_asking: String = ""


func _ask_prices(prices: ShopPrices, asked: Array, of_part: String) -> void:
	await prices.ask(asked)
	if _price_asking == of_part:
		_price_asking = ""
	if is_inside_tree() and part == of_part:
		fill()


func _counts_came() -> void:
	if is_inside_tree():
		fill()


func _heading(words: String) -> Label:
	var label := Label.new()
	label.text = words
	label.theme_type_variation = &"SectionHeader"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(label)
	return label


func _new_flow(called: String) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = called
	var gap: int = 6 if by_finger else 4
	flow.add_theme_constant_override("h_separation", gap)
	flow.add_theme_constant_override("v_separation", gap)
	# A finger dragged over them scrolls the sheet (phone, 2026-10-30).
	flow.mouse_filter = Control.MOUSE_FILTER_PASS
	return flow


func _flow_of(colours: Array[PartLibrary.BrickColor]) -> HFlowContainer:
	var flow: HFlowContainer = _new_flow("Colours")
	for colour: PartLibrary.BrickColor in colours:
		flow.add_child(_tile(colour, "swatch_%d" % colour.code))
	return flow


## A swatch's width where the picker scrolls itself (the popover, the Parts
## panel's colours): the row's room shared out whole, so a name has every unit
## of it; 0 for the base width (a phone's sheet keeps its own).
var _tile_wide: float = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _made and own_scroll:
		_fit_tiles()


## As many swatches across as the base width lets, each as wide as the row
## shares out (288 wide: three of 64 left 60 unused, and "Light Bluish Grey"
## was cut). From the picker's own width, less its scroll bar's whether shown
## or not, never from what the swatches hold, so it cannot change it again.
func _fit_tiles() -> void:
	var base: float = (TILE_FINGER if by_finger else TILE_DESK).x
	var gap: float = 6.0 if by_finger else 4.0
	var bar: float = _scroll.get_v_scroll_bar().get_combined_minimum_size().x if _scroll != null else 0.0
	var room: float = size.x - bar
	if room < base:
		return
	var across: int = maxi(1, floori((room + gap) / (base + gap)))
	var wide: float = floorf((room + gap) / across - gap)
	if is_equal_approx(wide, _tile_wide):
		return
	_tile_wide = wide
	if _body == null:
		return
	for one: Node in _body.find_children("*", "Button", true, false):
		if one is Tile:
			(one as Tile).custom_minimum_size.x = wide
			(one as Tile)._size_up()


func _tile(colour: PartLibrary.BrickColor, called: String) -> Tile:
	var box: Vector2 = TILE_FINGER if by_finger else TILE_DESK
	if _tile_wide > 0.0:
		box.x = _tile_wide
	var tile := Tile.new(colour, box, FACE_FINGER if by_finger else FACE_DESK)
	tile.name = called
	tile.lit = colour.code == chosen
	tile.tooltip_text = _tip(colour)
	if by_finger:
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.pressed.connect(_pick.bind(colour.code))
	if not _listed.has(colour.code):
		_listed.append(colour.code)
	return tile


## [param colour]'s tooltip: its name and finish, and with a part leading,
## whether that part comes in it and in how many sets, "rare in this colour"
## at three or fewer, as the palette's swatches say it (PartsDock._tip_hand).
## Every swatch, not only the part's first 24: 3001's fourteen colours of one
## to three sets, all past them, said it nowhere (rarity, polish5).
func _tip(colour: PartLibrary.BrickColor) -> String:
	var info: PartLibrary.PartInfo = library.parts.get(part) if not part.is_empty() else null
	if info == null or library.colour_sets_of(info.id) == null:
		return PartsBin.swatch_tip(library, colour, null, 0)
	var sets: int = library.sets_in_colour(info.id, colour.code)
	var made: int = 0
	if info.availability_known():
		made = 1 if info.colors.has(colour.code) else (-1 if info.never_made_in(colour.code) else 0)
	# A set that has it is proof it was made in it.
	if made < 0 and sets > 0:
		made = 1 if colour.plain_code == colour.code else 0
	return PartsBin.swatch_tip(library, colour, info, made, sets)


func _pick(code: int) -> void:
	SimpleTray.used_colour(code)
	chosen = code
	picked.emit(code)


## [param code] lit as the colour in use and every swatch drawn so, the lists
## kept as they are: for a host that stays open as a colour is taken (the
## minifigure builder), where filling them again would scroll them away.
func light(code: int) -> void:
	chosen = code
	if _body == null:
		return
	for one: Node in _body.find_children("*", "Button", true, false):
		if one is Tile:
			(one as Tile).lit = int(one.get_meta("code", -1)) == code
			(one as Tile).queue_redraw()


## A row of swatches' height with its gap, a part's colour with its sets'
## line under its name: for a host that shows a few rows of it at once.
func row_tall() -> float:
	var font: Font = get_theme_font("font", &"StatusText")
	var line: float = font.get_height(get_theme_font_size("font_size", &"StatusText"))
	return ceilf(6.0 + (FACE_FINGER if by_finger else FACE_DESK) + 4.0 + line * 3.0 + 4.0) \
		+ (6.0 if by_finger else 4.0)


## Where a check finds it: the search, the switch, each swatch by its code.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {"colour find": _search, "older colours": _older}
	for code: int in _listed:
		out["colour %d" % code] = swatch(code)
	return out


## One colour, named: its face drawn as what it is (ColourFace) over its
## name, a second line for how many sets where it says. The one in use is
## ringed in the accent with the panel between ring and face, as the
## palette's and the inspector's. Drawn in one CanvasItem, rectangles and
## words: a few hundred of them stay a handful of draw calls.
class Tile extends Button:
	var colour: PartLibrary.BrickColor
	var face: float
	var lit: bool = false
	var sub: String = ""
	var rare: bool = false
	## "$", "$$" or "$$$": what the part costs in it at BrickLink, against its
	## other colours (ColourPicker._price_marks); "" without the builder's keys.
	var price_mark: String = ""
	var _words: TextParagraph
	var _words_for: String = ""
	## The lines its name is given (two at least).
	var _name_lines: int = 2

	func _init(of: PartLibrary.BrickColor, box: Vector2, face_side: float) -> void:
		colour = of
		face = face_side
		theme_type_variation = &"QuietButton"
		focus_mode = Control.FOCUS_ALL
		FocusGuard.by_keyboard(self)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		set_meta("code", of.code)
		accessibility_name = PartWords.colour_shown(of)
		custom_minimum_size = Vector2(box.x, 0.0)

	func _ready() -> void:
		_size_up()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED and is_inside_tree():
			_words_for = ""
			_size_up()

	## Tall enough for the face, its whole name (two lines at least, so a row
	## lines up, more where a name needs them) and its sets' line. A name was
	## cut at two lines ("Light Bluish ...", "Dark Bluish ..."); the lead,
	## 12-09: never cut a colour's name.
	func _size_up() -> void:
		var line: float = _font().get_height(_font_size())
		_name_lines = maxi(2, _paragraph(custom_minimum_size.x - 4.0).get_line_count())
		var lines: int = _name_lines + (1 if not sub.is_empty() else 0)
		custom_minimum_size.y = ceilf(6.0 + face + 4.0 + line * lines + 4.0)

	## Its name laid out [param width] across, broken at words, and inside a
	## word only where one word is wider than the tile.
	func _paragraph(width: float) -> TextParagraph:
		var words := TextParagraph.new()
		words.add_string(accessibility_name, _font(), _font_size())
		words.width = width
		words.alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		return words

	## Whether its name is drawn whole: every line inside the tile, none
	## left out (a check's).
	func name_whole() -> bool:
		var words: TextParagraph = _paragraph(size.x - 4.0)
		if words.get_line_count() > _name_lines:
			return false
		for at: int in words.get_line_count():
			if words.get_line_width(at) > size.x - 4.0 + 0.5:
				return false
		return true

	func _font() -> Font:
		return get_theme_font("font", &"StatusText")

	func _font_size() -> int:
		return get_theme_font_size("font_size", &"StatusText")

	func _draw() -> void:
		var dark: bool = BwTheme.dark
		var box := Rect2(Vector2(roundf((size.x - face) / 2.0), 6.0), Vector2(face, face))
		ColourFace.paint(self, colour, box)
		# The swatch-edge role, as every swatch: black is told from the dark
		# panel by it (line_strong's 16% hairline was 1.6:1).
		_frame(box, 1.0, BwTokens.SWATCH_EDGE)
		if lit:
			_frame(box.grow(4.0), 2.0, BwTokens.colour("accent_edge", dark))
		if not price_mark.is_empty():
			# At the face's top right, in the quiet ink of a tile's sets line.
			var small: int = maxi(9, _font_size() - 1)
			draw_string(_font(), Vector2(box.end.x + 2.0, box.position.y + _font().get_ascent(small)), price_mark,
				HORIZONTAL_ALIGNMENT_LEFT, -1, small, get_theme_color("font_color", &"StatusText"))
		var width: float = size.x - 4.0
		var key: String = "%s|%d|%d" % [accessibility_name, width, _font_size()]
		if key != _words_for:
			_words_for = key
			_words = _paragraph(width)
		var top: float = box.end.y + 4.0
		_words.draw(get_canvas_item(), Vector2(2.0, top), get_theme_color("font_color", &"Label"))
		if not sub.is_empty():
			var line: float = _font().get_height(_font_size())
			var said: String = sub + (" · " + tr("rare") if rare else "")
			# Where "3 sets · rare" is wider than the tile it read "3 sets · ra":
			# the count alone then, rare still said by its accent and tooltip.
			if _font().get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x > width:
				said = sub
			var ink: Color = BwTokens.colour("accent_edge", dark) if rare \
				else get_theme_color("font_color", &"StatusText")
			draw_string(_font(), Vector2(2.0, top + line * _name_lines + _font().get_ascent(_font_size())), said,
				HORIZONTAL_ALIGNMENT_CENTER, width, _font_size(), ink)

	## An outline as four filled strips: a line between rectangles breaks
	## the 2D batch (PartsBin.Swatch).
	func _frame(area: Rect2, width: float, tint: Color) -> void:
		draw_rect(Rect2(area.position, Vector2(area.size.x, width)), tint)
		draw_rect(Rect2(area.position + Vector2(0, area.size.y - width), Vector2(area.size.x, width)), tint)
		draw_rect(Rect2(area.position + Vector2(0, width), Vector2(width, area.size.y - 2 * width)), tint)
		draw_rect(Rect2(area.position + Vector2(area.size.x - width, width),
			Vector2(width, area.size.y - 2 * width)), tint)
