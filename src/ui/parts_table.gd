## One table of parts, the same wherever a list of a model's or a
## collection's parts is drawn (uxaudit5 item 6): the parts list, What do I
## need? and My collection's loose parts each drew theirs another way (with
## pictures and none; heads in lower case and none; a shop link on every
## row). Its columns, in order:
##
##   the part's picture   in its colour (ThumbTile, PartThumbnails draws it)
##   Count                how many
##   Part                 its name, given the room left
##   Number               the part's number, quiet
##   Colour               the colour as a colour (ColourFace) and its name
##   Short of             only where it applies: how many are short
##   Kept in              only where the person keeps places (partplaces)
##   Price                only with the builder's own BrickLink keys
##                        (ShopPrices): what the lot costs there
##
##   var head: HBoxContainer = PartsTable.head(true)
##   var row: HBoxContainer = PartsTable.row(part, colour, "4", library, thumbnails, "2")
##
## Every cell's width is the head's, so the columns line up under it.
class_name PartsTable
extends RefCounted

## The picture's side, and each column's width; Part takes what is left.
const PICTURE := 30.0
const COUNT := 52.0
const NUMBER := 74.0
const COLOUR := 170.0
const SHORT := 92.0
const PLACE := 110.0
const PRICE := 76.0
## The head's words, in order (the picture's column has none).
const HEADS := ["Count", "Part", "Number", "Colour"]
const SHORT_HEAD := "Short of"
const PLACE_HEAD := "Kept in"
const PRICE_HEAD := "Price"


## The table's head: its columns' names, sentence case, in the quiet ink of
## a field's help; Short of, Kept in and Price only where asked.
static func head(short: bool, place: bool = false, price: bool = false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "PartsHead"
	row.theme_type_variation = &"ButtonRow"
	row.add_child(_spacer(PICTURE))
	row.add_child(_cell("Count", COUNT, &"FieldHelp", HORIZONTAL_ALIGNMENT_RIGHT))
	row.add_child(_cell("Part", 0.0, &"FieldHelp"))
	# A phone's sheet has no room for Number and the colour's name: its rows
	# keep the colour's square alone (narrow()).
	var number: Label = _cell("Number", NUMBER, &"FieldHelp")
	number.visible = not narrow()
	row.add_child(number)
	var colour: Label = _cell("Colour", COLOUR if not narrow() else 14.0, &"FieldHelp")
	if narrow():
		colour.text = ""
	row.add_child(colour)
	if short:
		var short_head: Label = _cell(SHORT_HEAD, SHORT, &"FieldHelp", HORIZONTAL_ALIGNMENT_RIGHT)
		short_head.name = "ShortHead"
		row.add_child(short_head)
	if place:
		row.add_child(_cell(PLACE_HEAD, PLACE, &"FieldHelp"))
	if price:
		var price_head: Label = _cell(PRICE_HEAD, PRICE, &"FieldHelp", HORIZONTAL_ALIGNMENT_RIGHT)
		price_head.name = "PriceHead"
		row.add_child(price_head)
	return row


## A part's row: [param part] in [param colour], [param count] of it, its
## name ([param named], the library's when empty), and [param short] under
## Short of when it is not null. Its picture asked of [param thumbnails]
## when given ([method tiles] lists them for PartThumbnails.watch).
static func row(part: String, colour: int, count: String, library: PartLibrary,
		thumbnails: PartThumbnails = null, short: Variant = null, named: String = "",
		place: Variant = null, price: Variant = null) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.theme_type_variation = &"ButtonRow"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tile := ThumbTile.new(part, colour)
	tile.name = "Picture"
	tile.custom_minimum_size = Vector2(PICTURE, PICTURE)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if thumbnails != null:
		var ready_now: ImageTexture = thumbnails.peek(part, colour)
		if ready_now != null:
			tile.show_picture(ready_now, false)
	line.add_child(tile)
	line.set_meta("tile", tile)
	line.add_child(_cell(count, COUNT, &"", HORIZONTAL_ALIGNMENT_RIGHT))
	var info: PartLibrary.PartInfo = library.parts.get(part) if library != null else null
	var name: String = named if not named.is_empty() else (
		PartWords.shown(info.name, part) if info != null else "Not in the library")
	var words: Label = _cell(name, 0.0, &"")
	words.name = "Name"
	words.tooltip_text = name
	line.add_child(words)
	var number: Label = _cell(part, NUMBER, &"PanelNote")
	number.visible = not narrow()
	line.add_child(number)
	var shade := HBoxContainer.new()
	shade.theme_type_variation = &"ButtonRow"
	shade.custom_minimum_size.x = COLOUR if not narrow() else 14.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var found: PartLibrary.BrickColor = library.color(colour) if library != null else null
	shade.add_child(Swatch.of(found))
	# Its LDraw code before its name, "4 Red" (PartWords.colour_coded).
	var colour_words: Label = _cell(PartWords.colour_coded(found) if found != null else str(colour), 0.0, &"PanelNote")
	colour_words.visible = not narrow()
	shade.add_child(colour_words)
	shade.tooltip_text = colour_words.text
	line.add_child(shade)
	if short != null:
		var short_cell: Label = _cell(str(short), SHORT, &"", HORIZONTAL_ALIGNMENT_RIGHT)
		short_cell.name = "Short"
		short_cell.add_theme_color_override("font_color", Look.ACCENT)
		line.add_child(short_cell)
	if place != null:
		var kept: Label = _cell(str(place), PLACE, &"PanelNote")
		kept.name = "Place"
		line.add_child(kept)
	if price != null:
		var cost: Label = _cell(str(price), PRICE, &"", HORIZONTAL_ALIGNMENT_RIGHT)
		cost.name = "Price"
		line.add_child(cost)
	return line


## [param head] kept over the rows of [param scroll], where the head is
## outside it: the scroll's bar takes its width from the rows alone, so the
## head gives up the same at its end while the bar shows, and every column
## stays under its name. The bar shows by the rows' height, which the head's
## width does not change: one answer either way, never a loop.
static func follow_scroll(head: HBoxContainer, scroll: ScrollContainer) -> void:
	var room := Control.new()
	room.name = "ScrollRoom"
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(room)
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	# The bar's room is its width and its gutter, kept whether it shows or
	# not on a BwScroll, less any face's margin the scroll reaches into
	# (BwScroll.taken): the head gives up the same.
	var fit := func() -> void:
		if not is_instance_valid(room) or not is_instance_valid(scroll):
			return
		var taken: float = BwScroll.taken(scroll) - float(head.get_theme_constant(&"separation"))
		room.visible = taken > 0.0
		room.custom_minimum_size.x = maxf(0.0, taken)
	bar.visibility_changed.connect(fit)
	bar.resized.connect(fit)
	scroll.resized.connect(fit)
	# A head made again (the parts list's, each fill) lets go of the bar.
	room.tree_exiting.connect(func() -> void:
		if bar.visibility_changed.is_connected(fit):
			bar.visibility_changed.disconnect(fit)
		if bar.resized.is_connected(fit):
			bar.resized.disconnect(fit)
		if is_instance_valid(scroll) and scroll.resized.is_connected(fit):
			scroll.resized.disconnect(fit))
	fit.call()


## A phone's sheet, upright: too narrow for the Number and the colour's
## name beside the part's.
static func narrow() -> bool:
	return Phone.on() and not Phone.wide()


## The pictures in [param rows] (rows made by [method row], or holding one),
## for PartThumbnails.watch.
static func tiles(rows: Node) -> Array[ThumbTile]:
	var out: Array[ThumbTile] = []
	for tile: Node in rows.find_children("Picture", "", true, false):
		if tile is ThumbTile:
			out.append(tile as ThumbTile)
	return out


static func _cell(words: String, wide: float, role: StringName,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = words
	if not role.is_empty():
		label.theme_type_variation = role
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wide > 0.0:
		label.custom_minimum_size.x = wide
	else:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


static func _spacer(wide: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.x = wide
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


## A colour's square, drawn as every colour in the app is (ColourFace).
class Swatch extends Control:
	var colour: PartLibrary.BrickColor

	static func of(found: PartLibrary.BrickColor) -> Swatch:
		var made := Swatch.new()
		made.colour = found
		made.custom_minimum_size = Vector2(14, 14)
		made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		made.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return made

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, size)
		if colour == null:
			draw_rect(box, BwTokens.colour("line_strong", BwTheme.dark), false, 1.0)
			return
		ColourFace.paint(self, colour, box)
		draw_rect(box, ColourFace.edge(colour), false, 1.0)
