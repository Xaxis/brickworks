## Simple's "more" (simplemore, 2026-11-29; docs/SIMPLE_MORE.md, rungs 1 and 2):
## the sheet a tray row's last tile opens over the model, with every part of
## that row's kind in the library, most used first, or every colour. The tray
## stays under it and its tabs change the sheet's kind, so it reads as the
## tray grown taller, not a dialog: Minecraft's creative inventory over the
## hotbar, LEGO's own apps' brick drawer.
##
##   a tap on a part     it is the tray's choice, lit in its row, the sheet
##                       gone: a tap on the model puts one there
##   a drag (a mouse's,  the part rides the pointer out over the model, the
##   a finger's after    sheet see-through under it, and goes down where it
##   it is held still)   is let go, as one dragged out of the tray
##   typing              finds a part by its name, a size ("2x4") or its
##                       number, from every kind, this kind's first
##   a colour            the colour in hand, painting what is chosen, as the
##                       row's swatches do
##
## Opened by a hold on a placed part (rung 3, More like this: [method
## open_like]), it is that part's kind with the part lit first and its
## family beside it, and a tap swaps the placed part for the one tapped
## (SimpleLayer.more_swap), or says why it does not fit there.
##
## What is taken joins its row, first (SimpleTray), so the tray grows into
## the person's own. A part Simple cannot put upright on studs (nothing under
## it takes a stud, or a bendy part laid in Full) is shown, dimmed, and a tap
## or a drag on it says why and takes nothing: Simple never changes what it
## does not handle (SimpleLayer.refuses).
##
## Every part's place in its kind is worked out once, a slice a frame
## (FramePace's light slices), by the parts bin's own score
## (PartsBin._staple_score + _usage_score, as its All sorts): the sheet opens
## at once with what is ready and fills in.
class_name SimpleMore
extends PanelContainer

## The kind that is the colour sheet; 0..4 are the tray's groups.
const COLOUR_SHEET := 5
## Tiles made at a time: a screenful and a little.
const PAGE := 28
const SEARCH_DEBOUNCE := 0.16
## A list shown this long may have a finger on its way to one of its tiles,
## ms: a list made again after it keeps those tiles where they are.
const SEEN_MS := 250
## A finger held still on a part this long lifts it out, ms: a finger's drag
## scrolls the sheet (FlingScroll.HOLD_MS, as long as a hold on a part).
const HOLD_MS := 480
## Points a press goes before it is a drag, not a tap.
const SLOP := 10.0
## A cell's size in points, on a phone and wider.
## Tall enough for the picture and two whole lines of a name: one line cut
## with an ellipsis made three different 2 x 4 bricks read the same.
const CELL_PHONE := Vector2(84.0, 120.0)
const CELL_WIDE := Vector2(104.0, 140.0)
## A part whose name's first word is each kind's own (Brick, Plate, Slope,
## Tile in the language shown): a sheet titled by its kind drops that word.
const KIND_NAMED := ["3001", "3020", "3039", "3069b"]
## Room for a 40-point dot and two lines of a name: at 72 by 84 a wide
## sheet's cells cut Reddish Orange through its second line.
const COLOUR_CELL := Vector2(80.0, 96.0)
const WIDEST := 780.0
## A score and a footprint in one number, as PartsBin._sort_for has them.
const AREA_SPAN := 1 << 20

var layer: Control
var library: PartLibrary
var thumbnails: PartThumbnails

## What is shown: a tray group, or [constant COLOUR_SHEET]; -1 shut.
var kind: int = -1
## A part dragged out of the sheet is riding the pointer: the sheet is
## see-through and covers nothing until it is let go.
var carrying: bool = false
## What a check reads: the ids or colour codes listed, in order, and how many
## tiles are made.
var listed: Array = []
var made: int = 0
## Why the last tap or drag was refused, for a check.
var refused_why: String = ""
## The placed part's own part the sheet is more like ([method open_like]),
## "" for a sheet of every part: a tap swaps the placed one for another.
var like: String = ""

var _k: float = 1.0
## The sheet's grip, where a press began on it (-1: none), and the sheet's
## top at rest.
var _grip: CenterContainer
var _grip_from: float = -1.0
var _rest_y: float = 0.0
## How far down, as a share of its height, a drag on the grip puts it away
## (BwSheet.LET_GO).
const LET_GO := BwSheet.LET_GO
var _title: Label
var _close: Button
var _search: LineEdit
var _line: Label
var _scroll: ScrollContainer
var _grid: GridContainer
var _sight: ThumbTile.Sight
var _debounce: Timer
var _colour: int = 4
var _press: Dictionary = {}
var _cell: Vector2 = CELL_PHONE
## Every colour, in the sheet's order: worked out on the first open.
var _every_colour: Array = []
## The frame the last page of tiles was made on.
var _made_on: int = -1
## When the list was last made again, ms ([method _relist]).
var _listed_ms: int = 0
## The word the sheet's title already says, left off its parts' names.
var _kind_word: String = ""

## Words that are only a size (2x4, 2 x 4, 2×4, 1x2x3), and a size in a
## part's LDraw name (Brick  2 x  4).
static var SIZE_ASKED := RegEx.create_from_string("^(\\d+)\\s*[x×*]\\s*(\\d+)(?:\\s*[x×*]\\s*(\\d+))?$")
static var SIZE_NAMED := RegEx.create_from_string("(\\d+)\\s*x\\s*(\\d+)(?:\\s*x\\s*(\\d+))?")

## Each kind's parts, most used first, for the catalogue of [member
## _order_for] parts: Array of five PackedStringArrays.
static var _order: Array = []
static var _order_for: int = -1
static var _making: bool = false
## Each family's parts, most used first ([method family_key]'s first word
## -> PackedStringArray), and each part's key: made with the order.
static var _families: Dictionary = {}
static var _family_keys: Dictionary = {}

## A size in a part's LDraw name, its height a fraction or a decimal too
## (Slope Brick 31 1 x 1 x 0.667), and a slope's angle just before it.
static var FAMILY_SIZE := RegEx.create_from_string("(\\d+)\\s*x\\s*(\\d+)(?:\\s*x\\s*(\\d+(?:\\.\\d+)?(?:/\\d+)?))?")
static var FAMILY_ANGLE := RegEx.create_from_string("\\s(\\d+)$")
## Words of a name that say how a part is made inside, which no one sees
## from outside: a 65 degree slope with its centre tube is the slope.
const UNSEEN_WORDS: Array[String] = ["with centre tube", "with center tube", "with hollow studs",
	"with hollow stud", "with solid studs", "with solid stud", "with bottom tubes", "with bottom tube",
	"without bottom tubes", "without bottom tube", "with inner stopper ring", "without inner stopper ring",
	"with cross supports", "with inside ridges"]


func _ready() -> void:
	name = "simple_more"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_debounce = Timer.new()
	_debounce.one_shot = true
	_debounce.wait_time = SEARCH_DEBOUNCE
	_debounce.timeout.connect(_relist)
	add_child(_debounce)
	set_process(false)
	visibility_changed.connect(func() -> void:
		if not visible and thumbnails != null:
			thumbnails.watch(self, [] as Array[ThumbTile]))


func p(points: float) -> float:
	return points * _k


## Made again for the window's room: Simple's layer is laid out afresh.
func build(per_point: float) -> void:
	_k = per_point
	for child: Node in get_children():
		if child != _debounce:
			remove_child(child)
			child.queue_free()
	# Simple's theme at Simple's scale (SimpleLook): the design system's
	# sheet (Sheet), opaque, risen from the tray as the tray grown taller,
	# its shadow cast up, off the tray (SimpleSheet).
	theme = layer.get("_look") if layer != null else null
	theme_type_variation = &"SimpleSheet"
	var column := VBoxContainer.new()
	column.theme_type_variation = &"PopoverColumn"
	add_child(column)
	# The sheet's grip (SheetHandle): a drag down on it puts the sheet away
	# once past a third of it, as a BwSheet's does; short of that it settles.
	_grip = CenterContainer.new()
	_grip.name = "simple_more_grip"
	_grip.custom_minimum_size = Vector2(0, p(10))
	_grip.mouse_default_cursor_shape = Control.CURSOR_VSIZE
	_grip.gui_input.connect(_on_grip)
	column.add_child(_grip)
	var handle := Panel.new()
	handle.custom_minimum_size = Vector2(p(36), p(4))
	handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	handle.theme_type_variation = &"SheetHandle"
	_grip.add_child(handle)
	var head := HBoxContainer.new()
	head.theme_type_variation = &"TitleRow"
	column.add_child(head)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.theme_type_variation = &"DialogTitle"
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_title)
	_close = Button.new()
	_close.name = "simple_more_close"
	_close.accessibility_name = atr("Close")
	_close.tooltip_text = atr("Close")
	_close.custom_minimum_size = Vector2(p(44), p(44))
	_close.icon = Icons.icon_for(Toolbar.TOOLS + "close.svg", p(20), Icons.density(self))
	_close.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The dialogs' and sheets' own ×.
	_close.theme_type_variation = &"IconButton"
	_close.pressed.connect(close)
	head.add_child(_close)
	_search = LineEdit.new()
	_search.name = "simple_more_search"
	_search.custom_minimum_size = Vector2(0, p(44))
	_search.theme_type_variation = &"Field"
	_search.clear_button_enabled = true
	_search.right_icon = Icons.icon_for(Toolbar.TOOLS + "search.svg", p(18), Icons.density(self))
	_search.text_changed.connect(func(_text: String) -> void: _debounce.start())
	_search.text_submitted.connect(_take_first)
	_search.gui_input.connect(_search_input)
	column.add_child(_search)
	_line = Label.new()
	_line.name = "simple_more_line"
	_line.theme_type_variation = &"StatusText"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.max_lines_visible = 2
	column.add_child(_line)
	_scroll = ScrollContainer.new()
	_scroll.name = "simple_more_scroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The bar's room kept whether it shows or not: the tiles stretch to the
	# width, and a list grown past the sheet (every part's order come) brought
	# the bar and moved every tile under a finger 5 to 8 points (devicewalk2).
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	column.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.name = "simple_more_grid"
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.theme_type_variation = &"SimpleSheetGrid"
	_scroll.add_child(_grid)
	_sight = ThumbTile.Sight.new(_scroll, _grid)
	if kind >= 0:
		# Made again open (another language chosen): its words in it.
		lay_out()
		_words()
		_relist()


## Placed over the model's room, under the header and over the tray: the
## whole width on a phone, a column of at most [constant WIDEST] points
## wider.
func lay_out() -> void:
	if layer == null:
		return
	var room: Rect2 = layer.call("model_room", get_viewport().get_visible_rect())
	var margin: float = p(8)
	var wide: bool = room.size.x / maxf(_k, 0.001) >= SimpleLayer.ONE_ROW
	var across: float = minf(room.size.x - 2.0 * margin, p(WIDEST)) if wide else room.size.x - 2.0 * margin
	# Its foot on the tray's top, as a sheet stands on what it rose from.
	position = Vector2(room.position.x + (room.size.x - across) * 0.5, room.position.y + margin)
	size = Vector2(across, maxf(room.size.y - margin, p(160)))
	_rest_y = position.y
	_cell = COLOUR_CELL if kind == COLOUR_SHEET else (CELL_WIDE if wide else CELL_PHONE)
	var inner: float = across - p(20) - p(8)
	var gap: float = p(6)
	_grid.columns = maxi(2, floori((inner + gap) / (p(_cell.x) + gap)))


# -- open and shut --------------------------------------------------------------------


func is_open() -> bool:
	return visible and kind >= 0


## Shown for [param what] (a group, or the colours), in [param colour]; with
## [param like_part], more like that placed part ([method open_like]).
func open(what: int, colour: int, like_part: String = "") -> void:
	_colour = colour
	carrying = false
	modulate.a = 1.0
	refused_why = ""
	_press = {}
	var again: bool = visible and kind == what and like == like_part
	kind = what
	like = like_part
	visible = true
	set_process(true)
	lay_out()
	if not again:
		_search.text = ""
		_words()
		_relist()
	# A keyboard's place is the search; a phone's keyboard comes up only for
	# a tap on it.
	if not Phone.on():
		_search.grab_focus()
	if what != COLOUR_SHEET:
		_ensure_order()


## Rung 3: more like a placed part of [param part], pictured in its
## [param colour]: its kind's sheet with it lit first and its family beside
## it ([method family_of]), then the rest of its kind. A tap swaps.
func open_like(part: String, colour: int) -> void:
	var info: PartLibrary.PartInfo = library.parts.get(part) if library != null else null
	if info == null:
		return
	open(kind_of(info), colour, part)


## The title, the search's hint and the word the cells leave off, in the
## language shown.
func _words() -> void:
	if kind < 0:
		return
	_title.text = atr("More like this") if not like.is_empty() else title_of(kind)
	_kind_word = _word_of_kind(kind)
	_search.placeholder_text = atr("Find a colour by name") if kind == COLOUR_SHEET \
		else atr("Find by name, size or number")
	_close.accessibility_name = atr("Close")
	_close.tooltip_text = _close.accessibility_name


## A press and a drag on the grip: the sheet follows the pointer down, and
## let go past [constant LET_GO] of its height it is put away; short of that
## it settles back (BwSheet's own law).
func _on_grip(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	var drag := event as InputEventMouseMotion
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		_grip.accept_event()
		if press.pressed:
			_grip_from = press.global_position.y
			return
		if _grip_from < 0.0:
			return
		var down: float = maxf(press.global_position.y - _grip_from, 0.0)
		_grip_from = -1.0
		if down > size.y * LET_GO:
			close()
		position.y = _rest_y
	elif drag != null and _grip_from >= 0.0:
		_grip.accept_event()
		position.y = _rest_y + maxf(drag.global_position.y - _grip_from, 0.0)


func close() -> void:
	if not visible:
		return
	_grip_from = -1.0
	position.y = _rest_y
	if _search.has_focus():
		_search.release_focus()
	visible = false
	carrying = false
	modulate.a = 1.0
	_press = {}
	kind = -1
	like = ""
	set_process(false)


## [param words] on the sheet's own line (why a swap waits or was refused).
func say(words: String) -> void:
	if _line != null:
		_line.text = words


## Another group's parts, the tray's tab pressed while the sheet is up.
func show_kind(what: int) -> void:
	if not is_open() or what == kind:
		return
	open(what, _colour)


## The colour the parts are pictured in, changed by the row's swatches.
func recolour(colour: int) -> void:
	if colour == _colour:
		return
	_colour = colour
	if not is_open() or kind == COLOUR_SHEET:
		return
	for cell: Node in _grid.get_children():
		var tile: Variant = cell.get_meta("tile") if cell.has_meta("tile") else null
		if tile is ThumbTile:
			(tile as ThumbTile).show_part((tile as ThumbTile).part_id, colour, false, true)
			ThumbTile.sketch_for(tile, thumbnails)
	_sight.forget()


## Whether a point is on the sheet, for Simple's layer to keep its own: not
## while a part dragged out of it rides over the model.
func covers(point: Vector2) -> bool:
	return is_open() and not carrying and get_global_rect().has_point(point)


static func title_of(what: int) -> String:
	match what:
		0:
			return TranslationServer.translate("Every brick")
		1:
			return TranslationServer.translate("Every plate")
		2:
			return TranslationServer.translate("Every slope")
		3:
			return TranslationServer.translate("Every tile")
		4:
			return TranslationServer.translate("Every other part")
	return TranslationServer.translate("Every colour")


# -- what is listed -------------------------------------------------------------------


## The tray group a part is filed in, by its LDraw category: Bricks, Plates
## (with baseplates), Slopes (with wedges), Tiles, and every other kind
## Specials.
static func kind_of(info: PartLibrary.PartInfo) -> int:
	match info.category:
		"Brick":
			return 0
		"Plate", "Baseplate":
			return 1
		"Slope", "Wedge":
			return 2
		"Tile":
			return 3
	return 4


## Whether the sheets list [param info]: a part this build can draw, not a
## renamed stub, not one LDraw keeps only for old files ([param old], or by
## its name), and none the parts bin buries (stickers, the obsolete).
static func offered(info: PartLibrary.PartInfo, old: Dictionary) -> bool:
	if info == null or info.is_redirect() or not info.reachable:
		return false
	if old.has(info.id) or PartLibrary.is_stale(info):
		return false
	return not PartsBin._is_buried(info.category)


## Every kind's order made, a slice a frame, once a catalogue.
func _ensure_order() -> void:
	if library == null or _making or _order_for == library.ids().size():
		return
	_making = true
	var ids: PackedStringArray = library.ids()
	# The superseded index is a worker's at the start, and the page's thread
	# spins on its lock: waited for, at most a few seconds, never taken.
	for _n: int in 300:
		if library.current_here():
			break
		await get_tree().process_frame
	var old: Dictionary = library.superseded_ids() if library.current_here() else {}
	# Plain arrays as they fill: a packed one inside an Array is copied by
	# each append through it.
	var keys: Array = [[], [], [], [], []]
	var pace := FramePace.new(FramePace.LIGHT_US, FramePace.LIGHT_SHARE)
	for n: int in ids.size():
		if pace.due():
			await pace.next()
		var info: PartLibrary.PartInfo = library.parts.get(ids[n])
		if not offered(info, old):
			continue
		var score: int = PartsBin._staple_score(info) + PartsBin._usage_score(info)
		var studs: Vector2i = info.footprint_studs()
		var place: int = score * AREA_SPAN - mini(studs.x * studs.y, AREA_SPAN - 1)
		# Highest place first, then the catalogue's order: one number each, so
		# the sort is the engine's own and no frame of the script's.
		(keys[kind_of(info)] as Array).append((((1 << 40) - place) << 20) | n)
	var order: Array = []
	# Each family's parts in the kinds' order, most used first.
	var families: Dictionary = {}
	var family_keys: Dictionary = {}
	for k: int in 5:
		var sorted := PackedInt64Array(keys[k])
		sorted.sort()
		var out := PackedStringArray()
		out.resize(sorted.size())
		for n: int in sorted.size():
			var id: String = ids[sorted[n] & ((1 << 20) - 1)]
			out[n] = id
			var key: String = family_key((library.parts.get(id) as PartLibrary.PartInfo).name)
			if not key.is_empty():
				family_keys[id] = key
				if not families.has(key):
					families[key] = []
				(families[key] as Array).append(id)
			if pace.due():
				await pace.next()
		order.append(out)
		if pace.due():
			await pace.next()
	_order = order
	_families = families
	_family_keys = family_keys
	_order_for = ids.size()
	_making = false
	if is_open() and kind != COLOUR_SHEET and StudioStart.plain(_search.text).is_empty():
		_relist(true)


## Whether every kind's order is made, for a check.
static func ordered() -> bool:
	return not _making and _order_for >= 0


## The parts of [param what], most used first, or what is ready of them: the
## tray row's own while the order is being made.
func parts_of(what: int) -> PackedStringArray:
	if library != null and _order_for == library.ids().size() and what < _order.size():
		return _order[what]
	return PackedStringArray(layer.call("row_parts", what)) if layer != null else PackedStringArray()


## What makes parts one family, from a part's LDraw name: the name with its
## size taken out, a slope's angle with it, and the words for what no one
## sees from outside (with centre tube). So Brick 1 x 2, Brick 1 x 6 and
## Brick 2 x 4 are "brick"; Slope Brick 45 2 x 2 and Slope Brick 33 3 x 2
## are "slope brick"; Slope Brick 45 2 x 2 Inverted is another, and Brick
## 1 x 2 with Grille another again. "" for a name with no size: no family.
static func family_key(name: String) -> String:
	var said: String = name.to_lower().strip_edges()
	var size: RegExMatch = FAMILY_SIZE.search(said)
	if size == null:
		return ""
	var before: String = said.substr(0, size.get_start()).strip_edges()
	var after: String = said.substr(size.get_end())
	var angle: RegExMatch = FAMILY_ANGLE.search(" " + before)
	if angle != null:
		before = (" " + before).substr(0, angle.get_start()).strip_edges()
	for words: String in UNSEEN_WORDS:
		after = after.replace(words, " ")
	return " ".join((before + " " + after).split(" ", false))


## A part's size from its name, [a, b, c] (c 0 with none), for nearness.
static func _size_of(name: String) -> Vector3:
	var size: RegExMatch = FAMILY_SIZE.search(name.to_lower())
	if size == null:
		return Vector3.ZERO
	var c: String = size.get_string(3)
	var tall: float = 0.0
	if "/" in c:
		tall = c.get_slice("/", 0).to_float() / maxf(c.get_slice("/", 1).to_float(), 1.0)
	elif not c.is_empty():
		tall = c.to_float()
	return Vector3(size.get_string(1).to_float(), size.get_string(2).to_float(), tall)


## The family of [param part] (the same brick in other lengths and widths,
## the same slope at other angles: [method family_key]), it left out, the
## nearest first: those that differ from it in one size before two, then
## by how far their size is from its, then most used first. Empty before
## the order is made, and for a part with no family.
func family_of(part: String) -> Array:
	var key: String = str(_family_keys.get(part, ""))
	if key.is_empty() or library == null:
		return []
	var own: PartLibrary.PartInfo = library.parts.get(part)
	var mine: Vector3 = _size_of(own.name) if own != null else Vector3.ZERO
	# One number each, so the sort is the engine's: sizes that differ, then
	# how far, then the most used first.
	var keyed := PackedInt64Array()
	var members: Array = _families.get(key, [])
	for n: int in mini(members.size(), 1 << 20):
		if members[n] == part:
			continue
		var info: PartLibrary.PartInfo = library.parts.get(members[n])
		var size: Vector3 = _size_of(info.name) if info != null else Vector3.ZERO
		var differs: int = int(size.x != mine.x) + int(size.y != mine.y) + int(size.z != mine.z)
		var far: int = mini(roundi(absf(size.x * size.y * maxf(size.z, 1.0)
			- mine.x * mine.y * maxf(mine.z, 1.0)) * 8.0), (1 << 28) - 1)
		keyed.append((differs << 50) | (far << 20) | n)
	keyed.sort()
	var out: Array = []
	for one: int in keyed:
		out.append(members[one & ((1 << 20) - 1)])
	return out


## What is listed made again: the kind's parts, or what the words typed
## find, from every kind with this kind's first; or the colours.
## [param ordered_late]: the order of every part has just been made, and the
## tiles shown while it was being made (the tray row's) have been seen.
## Those stay where they are and the rest comes after them. Laid out again,
## the family moved in front of them: a finger on its way to the 1 x 1 met
## a 2 x 2 there and swapped that in (devicewalk2, 2026-12-03).
func _relist(ordered_late: bool = false) -> void:
	if not is_open():
		return
	var shown: Array = listed.slice(0, made) \
		if ordered_late and Time.get_ticks_msec() - _listed_ms >= SEEN_MS else []
	# Pasted words find what typed ones do: a no-break or wide space is a
	# space, a zero-width one nothing.
	var asked: String = StudioStart.plain(_search.text)
	listed = []
	var said: String = ""
	if kind == COLOUR_SHEET:
		listed = _colours_listed(asked)
		said = atr("%d colours") % listed.size() if asked.is_empty() else atr("%d found") % listed.size()
	elif asked.is_empty() and not like.is_empty():
		# The placed part first, lit, its family beside it, then its kind.
		listed = [like]
		var listed_once: Dictionary = {like: true}
		for part: String in family_of(like):
			listed.append(part)
			listed_once[part] = true
		for part: String in parts_of(kind):
			if not listed_once.has(part):
				listed.append(part)
		said = atr("Tap one to swap it in") if ordered() else atr("Finding every part…")
	elif asked.is_empty():
		listed = Array(parts_of(kind))
		said = atr("%d parts, the most used first") % listed.size() if ordered() \
			else atr("Finding every part…")
	else:
		var size: Array = size_asked(asked)
		var found: Array[PartLibrary.PartInfo] = []
		var seen: Dictionary = {}
		# A size asked either way round: 4x2 finds the 2 x 4s too.
		for words: String in ([asked] if size.is_empty() else size_words(size)):
			for info: PartLibrary.PartInfo in PartsBin._named_first(library.search(words, -1, true, true,
					PartWords.spoken(Language.current())), PartLibrary.in_ldraw_words(words).split(" ", false)):
				if not seen.has(info.id):
					seen[info.id] = true
					found.append(info)
		var old: Dictionary = library.superseded_ids() if library.current_here() else {}
		# Of a size: only parts of that size; the plain one first, then
		# those with more after their size, then another system's (Duplo
		# Brick 2 x 4), each this kind's before the rest.
		var lists: Array = [[], [], [], [], [], []]
		for info: PartLibrary.PartInfo in found:
			if not offered(info, old):
				continue
			var fits: int = 2
			if not size.is_empty():
				fits = size_fit(info.name, size)
				if fits < 0:
					continue
			lists[(0 if kind_of(info) == kind else 3) + 2 - fits].append(info.id)
		for one: Array in lists:
			listed.append_array(one)
		said = atr("%d found") % listed.size() if not listed.is_empty() \
			else atr("Nothing found: try a size such as 2x4, or a part's number")
		if not like.is_empty() and not listed.is_empty():
			said = atr("%d found: tap one to swap it in") % listed.size()
	_line.text = said
	if not shown.is_empty():
		var once: Dictionary = {}
		for part: Variant in shown:
			once[part] = true
		var rest: Array = shown.duplicate()
		for part: Variant in listed:
			if not once.has(part):
				rest.append(part)
		listed = rest
		# The tiles made stay; the pages after them come as the sheet scrolls.
		return
	_listed_ms = Time.get_ticks_msec()
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	made = 0
	_scroll.scroll_vertical = 0
	_sight.forget()
	_more_tiles()


## Every colour there is, by group and then as the palette orders them by
## what they look like; or the colours the words typed name.
func _colours_listed(asked: String) -> Array:
	var out: Array = []
	if library == null:
		return out
	if not asked.is_empty():
		for color: PartLibrary.BrickColor in PartsBin.colours_named(library, asked):
			out.append(color.code)
		return out
	if not _every_colour.is_empty():
		return _every_colour.duplicate()
	# Each colour's place in the palette worked out once: sorting by
	# PartsBin's own comparison worked it out twice a comparison, two
	# thousand Oklab conversions, and held the sheet's first frame at 74 ms.
	var later: Array = []
	var placed: Dictionary = {}
	for group: Array in PartsBin.GROUPS:
		var now: Array = []
		for code: int in library.colors:
			var color: PartLibrary.BrickColor = library.colors[code]
			if code in PartsBin.NOT_A_COLOUR or not (group[1] as Array).has(color.drawn_as):
				continue
			if group[2] != null and bool(group[2]) != color.is_transparent():
				continue
			var keyed: Array = [PartsBin._palette_key(color), code]
			if library.is_current(code):
				now.append(keyed)
			elif not placed.has(code):
				placed[code] = true
				later.append(keyed)
		now.sort_custom(_by_palette_key)
		for keyed: Array in now:
			out.append(keyed[1])
	later.sort_custom(_by_palette_key)
	var listed_once: Dictionary = {}
	for code: Variant in out:
		listed_once[code] = true
	for keyed: Array in later:
		if not listed_once.has(keyed[1]):
			out.append(keyed[1])
	_every_colour = out
	return out.duplicate()


static func _by_palette_key(a: Array, b: Array) -> bool:
	return (a[0] as Vector3) < (b[0] as Vector3)


## The next page of tiles made.
func _more_tiles() -> void:
	var until: int = mini(listed.size(), made + PAGE)
	for n: int in range(made, until):
		_grid.add_child(_colour_cell(int(listed[n])) if kind == COLOUR_SHEET else _part_cell(str(listed[n])))
	made = until
	_made_on = Engine.get_process_frames()


## [param asked]'s size when the words are only a size: its numbers.
static func size_asked(asked: String) -> Array:
	var found: RegExMatch = SIZE_ASKED.search(asked.strip_edges().to_lower())
	if found == null:
		return []
	var out: Array = [int(found.get_string(1)), int(found.get_string(2))]
	if not found.get_string(3).is_empty():
		out.append(int(found.get_string(3)))
	return out


## The words to search for [param size], each way round.
static func size_words(size: Array) -> Array:
	var tail: String = "x" + str(size[2]) if size.size() > 2 else ""
	var out: Array = [str(size[0]) + "x" + str(size[1]) + tail]
	if size[0] != size[1]:
		out.append(str(size[1]) + "x" + str(size[0]) + tail)
	return out


## Whether a part named [param name] is [param size] across, either way
## round (and that tall, when a third number is asked): 2 when its name is
## one word and the size (Brick 2 x 4), 1 when it says more after the size,
## 0 when more than one word comes before it, -1 when not that size.
static func size_fit(name: String, size: Array) -> int:
	var found: RegExMatch = SIZE_NAMED.search(name)
	if found == null:
		return -1
	var across: Array = [int(found.get_string(1)), int(found.get_string(2))]
	var asked: Array = [size[0], size[1]]
	across.sort()
	asked.sort()
	if across != asked:
		return -1
	if size.size() > 2 and (found.get_string(3).is_empty() or int(found.get_string(3)) != size[2]):
		return -1
	if name.substr(0, found.get_start()).strip_edges().split(" ", false).size() > 1:
		return 0
	# A height not asked is more to it: a 2 x 4 x 2 after the 2 x 4.
	var plain: bool = name.substr(found.get_end()).strip_edges().is_empty() \
		and (size.size() > 2 or found.get_string(3).is_empty())
	return 2 if plain else 1


## The first word of [param what]'s own parts' names, in the language shown
## (the bricks' Brick), or none for the other parts and the colours.
func _word_of_kind(what: int) -> String:
	if library == null or what < 0 or what >= KIND_NAMED.size():
		return ""
	var info: PartLibrary.PartInfo = library.parts.get(KIND_NAMED[what])
	if info == null:
		return ""
	var words: PackedStringArray = PartsBin.said_name(info).split(" ", false)
	return words[0] if words.size() > 1 else ""


## [param said] as a cell shows it: without the word the title says.
func shown_name(said: String) -> String:
	if not _kind_word.is_empty() and said.begins_with(_kind_word + " "):
		var rest: String = said.substr(_kind_word.length() + 1).strip_edges()
		if not rest.is_empty():
			return rest
	return said


func _part_cell(part: String) -> Button:
	var cell := _new_cell("simple_more_part_" + part)
	var info: PartLibrary.PartInfo = library.parts.get(part) if library != null else null
	var said: String = PartsBin.said_name(info) if info != null else part
	cell.accessibility_name = said
	cell.tooltip_text = "%s (%s)" % [said, part]
	cell.set_meta("part", part)
	var why: String = str(layer.call("refuses", part)) if layer != null else ""
	if not why.is_empty():
		cell.set_meta("refused", why)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.theme_type_variation = &"DockColumn"
	cell.add_child(column)
	# The cell's width for the name, not the picture's.
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, ceili(p(4)))
	var tile := ThumbTile.new(part, _colour)
	var picture: float = p(_cell.x - 16.0)
	tile.custom_minimum_size = Vector2(picture, picture)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ThumbTile.sketch_for(tile, thumbnails)
	if thumbnails != null:
		var ready_now: ImageTexture = thumbnails.peek(part, _colour)
		if ready_now != null:
			tile.show_picture(ready_now, false)
	if not why.is_empty():
		tile.modulate = Color(1, 1, 1, 0.38)
	column.add_child(tile)
	cell.set_meta("tile", tile)
	column.add_child(_name_label(shown_name(said), not why.is_empty()))
	cell.gui_input.connect(_cell_input.bind(cell))
	cell.pressed.connect(_cell_pressed.bind(cell))
	if part == (like if not like.is_empty() else str(layer.call("chosen_brick"))):
		_lit_cell(cell)
	return cell


## The part or colour in hand's tile, pressed as the browser's tile in hand is
## (CardButton, on the accent's edge).
static func _lit_cell(cell: Button) -> void:
	cell.toggle_mode = true
	cell.set_pressed_no_signal(true)


func _colour_cell(code: int) -> Button:
	var cell := _new_cell("simple_more_colour_%d" % code)
	var colour: PartLibrary.BrickColor = library.color(code)
	var said: String = colour.name if colour != null else str(code)
	cell.accessibility_name = said
	cell.tooltip_text = said
	cell.set_meta("colour", code)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.theme_type_variation = &"PopoverColumn"
	cell.add_child(column)
	# The cell's width, not the dot's: a column as wide as its 40-point dot
	# broke Orange into Orang and e (a Button lays out no children).
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, ceili(p(4)))
	# The parts browser's swatch, a dot as the tray's (PartsDock.swatch_icon).
	var dot := TextureRect.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# On the tile's ground (CardButton's panel_hi): a dot lost in it rimmed.
	dot.texture = PartsDock.swatch_icon(colour.shown if colour != null else Color.GRAY, p(40),
		Icons.density(self), true, BwTokens.colour("panel_hi", BwTheme.dark))
	column.add_child(dot)
	column.add_child(_name_label(said, false))
	cell.pressed.connect(_colour_pressed.bind(code))
	if code == _colour:
		_lit_cell(cell)
	return cell


func _new_cell(called: String) -> Button:
	var cell := Button.new()
	cell.name = called
	cell.focus_mode = Control.FOCUS_ALL
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	cell.custom_minimum_size = Vector2(p(_cell.x), p(_cell.y))
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.clip_contents = true
	# The parts browser's tile (CardButton).
	cell.theme_type_variation = &"CardButton"
	return cell


func _name_label(said: String, dim: bool) -> Label:
	var label := Label.new()
	label.text = said
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = 2
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# The browser's tile's name (TileName), faint on a part Simple refuses.
	label.theme_type_variation = &"TileName"
	if dim:
		label.modulate.a = 0.6
	return label


# -- taps, drags and keys -------------------------------------------------------------


func _cell_input(event: InputEvent, cell: Button) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	var part: String = str(cell.get_meta("part", ""))
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_press = {"part": part, "at": button.global_position, "ms": Time.get_ticks_msec(), "travel": 0.0,
				"finger": button.device == InputEvent.DEVICE_ID_EMULATION or Phone.on(),
				"device": button.device, "scrolled": false}
			return
		if carrying and str(_press.get("part", "")) == part:
			cell.accept_event()
			_press = {}
			layer.call("more_drop", button.global_position)
			return
		return
	if motion == null or _press.is_empty() or str(_press.get("part", "")) != part:
		return
	if (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		return
	_press["travel"] = maxf(float(_press["travel"]), motion.global_position.distance_to(_press["at"]))
	if carrying:
		cell.accept_event()
		layer.call("more_carry_to", motion.global_position)
		return
	if float(_press["travel"]) <= p(SLOP):
		return
	cell.accept_event()
	# A mouse's drag lifts the part out at once.
	if not bool(_press["finger"]):
		lift(part, motion.global_position)
		return
	# A finger's scrolls the sheet, by hand as the parts bin's grid does
	# (PartsBin._finger_scrolls): its press let go, so the lift is no tap, and
	# its move taken once (the web sends a touch's as the touch's and as the
	# page's pointer's). It lifts a part only after it was held still
	# (_process).
	if not bool(_press["scrolled"]):
		_press["scrolled"] = true
		cell.propagate_notification(NOTIFICATION_SCROLL_BEGIN)
	if motion.device == int(_press["device"]):
		_scroll.scroll_vertical -= roundi(motion.relative.y)


## [param part] lifted out of the sheet to ride the pointer at [param at],
## or refused and said why.
func lift(part: String, at: Vector2) -> bool:
	var why: String = str(layer.call("refuses", part))
	if not why.is_empty():
		_refuse(why)
		_press = {}
		return false
	carrying = true
	modulate.a = 0.0
	layer.call("more_carry", part, at)
	return true


func _cell_pressed(cell: Button) -> void:
	if carrying or float(_press.get("travel", 0.0)) > p(SLOP):
		_press = {}
		return
	_press = {}
	take(str(cell.get_meta("part", "")))


## [param part] taken by a tap (or Enter): the tray's choice, the sheet shut;
## refused and said why where Simple cannot put it upright on studs.
func take(part: String) -> bool:
	var why: String = str(layer.call("refuses", part))
	if not why.is_empty():
		_refuse(why)
		return false
	refused_why = ""
	if not like.is_empty():
		# More like a placed part: it is swapped for this one, or why not.
		why = str(layer.call("more_swap", part))
		if not why.is_empty():
			_refuse(why)
		return why.is_empty()
	layer.call("more_take", part)
	return true


func _colour_pressed(code: int) -> void:
	layer.call("more_colour", code)


func _refuse(why: String) -> void:
	refused_why = why
	_line.text = why


func _take_first(_text: String) -> void:
	_relist()
	if listed.is_empty():
		return
	if kind == COLOUR_SHEET:
		_colour_pressed(int(listed[0]))
		return
	for one: Variant in listed:
		if str(layer.call("refuses", str(one))).is_empty():
			take(str(one))
			return
	take(str(listed[0]))


func _search_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode == KEY_ESCAPE:
		_search.accept_event()
		close()
	elif key.keycode == KEY_DOWN and _grid.get_child_count() > 0:
		_search.accept_event()
		(_grid.get_child(0) as Control).grab_focus()


## Escape shuts the sheet and only the sheet: heard before Main's ladder,
## which would let go of the tray's choice too (SimpleLayer.reset). With a
## part riding out of it, the ladder's: the part let go of, as a tray drag's.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if is_open() and not carrying and key != null and key.pressed and not key.echo \
			and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _process(_delta: float) -> void:
	if not is_open():
		return
	# A finger held still on a part lifts it out of the sheet.
	if not _press.is_empty() and not carrying and bool(_press.get("finger", false)) \
			and float(_press["travel"]) <= p(SLOP) and Time.get_ticks_msec() - int(_press["ms"]) >= HOLD_MS:
		var part: String = str(_press["part"])
		if not part.is_empty():
			lift(part, _press["at"])
	# Not on the frame a page was made: a wide sheet that one page leaves
	# unfilled took its second on the same frame (Every colour at 1280 made
	# 56 tiles in its first frame, 58 ms); one page a frame halves that.
	if made < listed.size() and Engine.get_process_frames() > _made_on \
			and _scroll.scroll_vertical + _scroll.size.y >= _grid.size.y - p(_cell.y * 2.0):
		_more_tiles()
	if thumbnails != null and kind != COLOUR_SHEET and _sight.changed():
		thumbnails.watch(self, _sight.tiles())


## The tiles by name, for a check.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	if not is_open():
		return out
	out[_search.name] = _search
	out[_close.name] = _close
	for cell: Node in _grid.get_children():
		out[cell.name] = cell
	return out


func search_field() -> LineEdit:
	return _search


func line_said() -> String:
	return _line.text if _line != null else ""


## Words typed into the search, as a keyboard would: listed at once.
func find(words: String) -> void:
	_search.text = words
	_relist()
