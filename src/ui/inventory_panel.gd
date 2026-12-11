## The parts list, on screen.
##
## Shown over the model rather than beside it, because it is something
## you consult and dismiss rather than work alongside — and because at
## four hundred pieces it wants the room.
##
## Every row carries its colour as a swatch. A list that says "Red" and
## "Dark Red" in the same typeface on the same page is a list that will
## get mis-ordered, and the colour is the half of a lot most easily got
## wrong. And its picture: on a hotel of 3,164 parts the list was 686 rows
## of numbers, and a part is known by its shape before its number.
##
## A row is also the way to the parts in the model. Clicked, it selects every
## one of them and the view frames them; the find field over the rows keeps
## the ones a number, a name or a colour answers ("3004", "1x2 brick", "blue
## 1x2 brick"), and Enter selects all of those. Studio's palette has an "In
## model" view that does this; without it, finding where the one blue 1 x 2
## brick of a hotel was had no route at all (walk180, 2026-10-23).
##
## And a row over them for the lots that are hard to buy (rareswap, APP_UX9
## #12): each lot whose part comes in its colour in three sets or fewer
## (RareSwap), marked on its own row with how many, and the swaps for them
## listed under the row, each a common part or colour, picked or not, put in
## by Find and Replace as one undo step.
##
## And a row for the lots the person owns too few of (ownswap, APP_UX10 #2):
## against their collection, as submit_design mine=true and My bricks count
## it (OwnSwap), how many lots and pieces are short and the share of the
## model that is theirs; pressed, each with the swap from their own parts that
## keeps its look or "none you own", and Use what I own puts them in as one
## undo step, after which the row says what is still missing.
class_name InventoryPanel
extends PanelContainer

## The tallest a row is: its picture's side.
const ROW := 30
## The rows' most height before they scroll: the dialog as tall as it was
## (600) with a long list, and as tall as a short one.
const LIST_MOST := 400.0

var library: PartLibrary
## Draws the rows' pictures, those in sight (main's, the parts bin's own).
var thumbnails: PartThumbnails
## What the parts bin is built from holds, by part and colour
## (Collection.key_of: SetBin.have), and its name; {} for the whole library.
## Set before the list is shown: a part the model has more of than it holds
## is marked over, as the bin's tile says it (From my bricks, ownlimit).
var held: Dictionary = {}
var held_title: String = ""
## What the model uses by the same key, worked out as the list is shown.
var _used: Dictionary = {}
## The app (Main), for a rare lot's swap through Find and Replace; null, and
## no swap offered, in a shared model's viewer (rareswap).
var app: Node = null

var _rows: GridContainer
var _scroll: ScrollContainer
## The height the list hugs its rows by, from the last fill (LIST_MOST at
## most), and whether it is given up while the keyboard is up over Find
## (squeeze_for_keyboard).
var _hug_tall: float = 0.0
var _squeezed: bool = false
var _sight: ThumbTile.Sight
var _find: LineEdit
## Every lot's row, made once a showing: [Inventory.Lot, Button, its place in
## the model's order]. The find
## takes rows out of the list and puts them back rather than making them
## again.
var _made: Array = []
## Where the list was scrolled to, and the stock it was of, for opening it
## again where it was after a row was clicked.
var _was_at: int = 0
var _was_of: String = ""
## Scrolled to once the rows are laid out, or -1.
var _scroll_to: int = -1
var _heading: Label
var _stock: Inventory
var _title: String = "Model"
var _need: Button
## Buy or export (ShopMenu): the parts list as a spreadsheet, a BrickLink
## wanted list (and what it asks of each part, [method ask_bricklink]), a
## Rebrickable parts list or a LEGO® Pick a Brick list, in File › Export's
## words. Five buttons in a row before (uxaudit5 item 6).
var _shops: ShopMenu
## The table's head (PartsTable), over the rows; its Kept in column while
## the person keeps places.
var _table_head: HBoxContainer
## Its question while it is up ([method ask_bricklink]); null otherwise.
var _wants_dialog: BwDialog
var _condition: OptionButton
var _wanted_list: LineEdit
var _notify: CheckBox
## What the last list written said: where it went, and the parts left off it
## by name. Wrapped at the panel's foot, as many lines as it needs.
var _note: Label
# rareswap (APP_UX9 #12): the rare lots' row, and their swaps in its place.
var _world: BrickWorld
var _scenery: Dictionary = {}
var _swapper: RefCounted = null      ## RareSwap
var _finder: FindReplace = null
## The rare lots of the stock shown (RareSwap.Lot), rarest first.
var _rare: Array = []
## How many lots' set counts are still on their way (the web's colours files).
var _rare_waiting: int = 0
## What the last swap did, said on the row once the list is taken again.
var _swapped_words: String = ""
var _rare_row: Button
var _swaps_scroll: ScrollContainer
var _swaps: VBoxContainer
var _swap_bar: HBoxContainer
var _swap_now: Button
var _swap_back: Button
var _swap_note: Label
## Each rare lot's row in the list, by its key: the rows tagged "in 2 sets".
var _rare_rows: Dictionary = {}
## The swap list is being made or put in.
var _swapping: bool = false
## ...made: the offers worked out, which on the web wait for the counts they
## read (up to RareSwap.WAIT_MS), and Back to the list leaves them.
var _offering: bool = false
## The boxes the builder pressed, by lot key: kept when the swaps are worked
## out again as a colours file comes in (the web).
var _own_picks: Dictionary = {}
# end rareswap
# ownswap (APP_UX10 #2): the lots the person owns too few of, and their swaps
# from what they own, in the same list as the rare lots' while it shows them.
var _own_swapper: RefCounted = null  ## OwnSwap
## OwnSwap.short_of's, as the list was shown: its lots (OwnSwap.Lot), the
## biggest shortfall first, the pieces and the share owned, and what is free.
var _own_short: Dictionary = {}
var _own: Array = []
var _own_row: Button
## What the last Use what I own did, said on the row once the list is taken again.
var _own_words: String = ""
## The swaps' list shows the person's own swaps, not the rare lots'.
var _listing_own: bool = false
# end ownswap
## partplaces: the list in the model's order, or by where each part is kept
## (CollectionStore.places), shown while the person keeps any places.
var _sort: OptionButton
## Where each part and colour is kept, as the list was shown with.
var _places: Dictionary = {}

signal closed
## Select these bricks and show them: a row clicked, or Enter in the find.
## [param what] is what they are, said in the bar.
signal chosen(ids: PackedInt64Array, what: String)
## The parts against the person's collection: CollectionDialog.
signal need_wanted
## A shop's list was asked for: "bricklink", "rebrickable" or "pickabrick".
signal shop_wanted(shop: String, skip: Dictionary)
## Where the CSV went, for the status bar too, with its Show in folder.
signal said(line: String)


## The table's head made again for the rows just drawn: Kept in while places
## are kept; none on a phone's sheet, whose rows are a name over a note.
func _head_again() -> void:
	var at: int = _table_head.get_index()
	var parent: Node = _table_head.get_parent()
	parent.remove_child(_table_head)
	_table_head.queue_free()
	_table_head = PartsTable.head(true, not _places.is_empty(), ShopPrices.has_keys())
	_table_head.visible = not (Phone.on() and not Phone.wide())
	parent.add_child(_table_head)
	parent.move_child(_table_head, at)
	PartsTable.follow_scroll(_table_head, _scroll)
	_say_short_head()


func _header_button(header: Container, words: String, tip: String) -> Button:
	var button := Button.new()
	button.text = words
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	header.add_child(button)
	return button


## What a shop's list came to, said where it was asked for: at the panel's
## foot, wrapped, so a list's parts left off are all there to read.
func tell(line: String) -> void:
	if not line.is_empty():
		_note.text = line
		_note.visible = true


## Its controls, for the page to find.
func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	var named: Dictionary = {"parts_need": _need, "parts_find": _find, "parts_export": _shops,
		"parts_head": _table_head}
	# Its close is its dialog's x (BwPanel), by the name a check pressed it by.
	var held: BwPanel = BwPanel.of(self)
	if held != null:
		named["parts_done"] = held.dialog.close_button()
	# Buy or export's rows (parts_csv, parts_bricklink, parts_bricklink_wants,
	# parts_rebrickable, parts_pickabrick): a browser check opens the menu
	# first (parts_export), as a person does.
	named.merge(_shops.named)
	if _sort.visible:
		named["parts_sort"] = _sort
	if _note.visible:
		named["parts_note"] = _note
	if _wants_dialog != null and _wants_dialog.visible:
		named["bricklink_condition"] = _condition
		named["bricklink_list"] = _wanted_list
		named["bricklink_notify"] = _notify
		named["bricklink_save"] = _wants_dialog.primary_button()
	if _rare_row.visible:
		named["parts_rare"] = _rare_row
	if _own_row.visible:
		named["parts_own"] = _own_row
	# buyparts: what it costs and Make it cheaper, with the builder's keys.
	if _cost_row.visible:
		named["parts_cost"] = _cost_row
	if _cheaper_row.visible:
		named["parts_cheaper"] = _cheaper_row
	if _listing_cheap and _swaps_scroll.visible:
		named["parts_cheaper_now"] = _swap_now
	for at: int in _costs_lists.size():
		named["parts_costs_list_%d" % at] = _costs_lists[at]
	if _swaps_scroll.visible:
		named["parts_use_own" if _listing_own else "parts_swap"] = _swap_now
		named["parts_swap_back"] = _swap_back
		var boxes: Array = _swap_boxes()
		if not boxes.is_empty():
			named["parts_swap_row"] = boxes[0]
	# The first row shown, which a click selects in the model.
	if _rows.get_child_count() > 0:
		named["parts_row"] = _rows.get_child(0)
	return named


func _ready() -> void:
	visible = false
	_build()
	visibility_changed.connect(func() -> void:
		if not visible:
			if thumbnails != null:
				thumbnails.watch(self, [])
			# Put away by its dialog's x or Escape as by hide_list (BwPanel).
			if not _hiding:
				hide_list())


func _build() -> void:
	# A dialog's body (BwPanel, Main._make_inventory): its title, "Parts
	# list", and its x are the dialog's, as every panel over the model has
	# them; it drew a face, a title at 15 and a Close of its own (uxaudit).
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	add_child(column)

	# Its words and its seven buttons flow onto a second line where the room
	# is short: one row of them held a phone's sheet 600 points wide, its
	# rows cut at both sides (uxaudit, the parts list at 390).
	var header := HFlowContainer.new()
	header.theme_type_variation = &"ButtonFlow"
	column.add_child(header)

	# What the list comes to (its counts, or what a search found): the
	# dialog's words, under its title.
	_heading = Label.new()
	_heading.theme_type_variation = &"DialogBody"
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_heading)

	_need = _header_button(header, "What do I need?",
		"These parts against your collection: what is short, and what could stand in")
	_need.pressed.connect(func() -> void:
		hide_list()
		need_wanted.emit())
	# The lists a shop or a spreadsheet takes, here as well as under File ›
	# Export, in its words: the list is where somebody decides to buy the
	# parts, and a shared model's viewer has no File menu at all. The
	# BrickLink wanted list's choices (condition, which list, an email) are
	# its row after it; the list itself is written as they were last chosen.
	# One press to BrickLink's own wanted list first (buyparts): the list
	# copied and its upload page opened, as Studio's Add to Wanted List; and
	# Brick Owl's wishlist beside BrickLink's file.
	_shops = ShopMenu.made(["bricklink_add", "csv", "bricklink", "bricklink_wants", "brickowl", "rebrickable",
		"pickabrick"], "parts")
	_shops.chosen.connect(func(shop: String) -> void:
		if shop == "csv":
			_on_csv()
		elif shop == "bricklink_wants":
			ask_bricklink()
		else:
			shop_wanted.emit(shop, {}))
	header.add_child(_shops)

	# Its close is its dialog's x (BwPanel), at the title row's right.

	_find = LineEdit.new()
	_find.placeholder_text = "Find in the model: a part's number, its name, a colour…"
	_find.tooltip_text = ("Only the parts that answer it: 3004, brick 1x2, blue 1x2 brick.\n"
		+ "Enter selects all of them in the model; a row selects its own")
	_find.clear_button_enabled = true
	_find.add_theme_font_size_override("font_size", 12)
	_find.text_changed.connect(func(_text: String) -> void: _filter())
	_find.text_submitted.connect(func(_text: String) -> void: _choose_shown())
	_find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var finding := HBoxContainer.new()
	finding.add_theme_constant_override("separation", 8)
	column.add_child(finding)
	finding.add_child(_find)
	# partplaces: by where each part is kept, a walk round the drawers.
	_sort = OptionButton.new()
	_sort.add_theme_font_size_override("font_size", 12)
	_sort.focus_mode = Control.FOCUS_NONE
	_sort.add_item("As in the model")
	_sort.add_item("By where it's kept")
	_sort.tooltip_text = "By where it's kept: the parts in the order of their places, as a walk round them takes, " \
		+ "those kept nowhere last (My collection, Where it's kept…)"
	_sort.visible = false
	_sort.item_selected.connect(func(at: int) -> void:
		ShellPrefs.put("parts_by_place", at == 1)
		_order()
		_filter())
	finding.add_child(_sort)
	_build_rare(column)
	_build_own(column)
	_build_costs(column)
	# The one table's head (PartsTable), as What do I need? draws it; made
	# again when the list is filled, with Kept in while places are kept.
	_table_head = PartsTable.head(true)
	column.add_child(_table_head)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)

	# One column of a grid rather than a box: a grid's rows are what
	# ThumbTile.Sight reads the rows in sight from, to draw their pictures
	# and no others.
	_rows = GridContainer.new()
	_rows.columns = 1
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("v_separation", 2)
	_scroll.add_child(_rows)
	_sight = ThumbTile.Sight.new(_scroll, _rows)
	_build_swaps(column)

	# At the foot, under the rows: a list written never moves the row under
	# the pointer.
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_font_size_override("font_size", 12)
	_note.modulate = Color(1, 1, 1, 0.8)
	_note.visible = false
	column.add_child(_note)


## Shown, or on its way: a second P while it is taken hides it.
func is_showing() -> bool:
	return visible or _filling


## Whether the rows are still being made (a probe waits on it).
func is_filling() -> bool:
	return _filling


## Take stock and show it: false, with nothing changed, when there is
## nothing to list. A model whose list takes more than a slice of a frame
## (FramePace) is listed a slice at a time, the status bar saying so, and
## shown once it is: on Orthanc and 10179 it was one frame of 0.34 to 0.9 s
## (osfix, smalls9). A small model's is shown in this call, as before.
func show_for(world: BrickWorld, from_library: PartLibrary,
		scenery: Dictionary, title: String) -> bool:
	if not _lists_any(world, from_library, scenery):
		return false
	_fill(world, from_library, scenery, title)
	return true


## [method show_for], for a caller that goes on once the rows are in.
func fill_for(world: BrickWorld, from_library: PartLibrary,
		scenery: Dictionary, title: String) -> bool:
	if not _lists_any(world, from_library, scenery):
		return false
	return await _fill(world, from_library, scenery, title)


## Show it with the find ready to type into (Edit, Select by, Part number
## or name).
func show_finding(world: BrickWorld, from_library: PartLibrary,
		scenery: Dictionary, title: String) -> bool:
	if not _lists_any(world, from_library, scenery):
		return false
	_fill_finding(world, from_library, scenery, title)
	return true


## The find shown and given the keys at once, before the list is taken:
## taking it is many frames on a big model (the hotel's 683 lots), and what
## a person typed meanwhile went to the app's own keys: the 3 and 0 of
## "3004" turned the view, the find had "04" and Enter found nothing, and
## the C of "no such part" painted the four blue parts selected red
## (clickfast2). What is typed while the rows come is kept and found in
## them, and an Enter pressed meanwhile chooses once they are in.
func _fill_finding(world: BrickWorld, from_library: PartLibrary,
		scenery: Dictionary, title: String) -> void:
	_find.text = ""
	_submitted = false
	if not _swapping:
		(_find.get_parent() as Control).visible = true
		if not visible:
			# Not the last list's rows under the new words.
			_scroll.visible = false
			_heading.text = FILL_WORDS
	HudFront.show_panel(self)
	if _find.is_visible_in_tree():
		_find.grab_focus()
	if await _fill(world, from_library, scenery, title, true):
		_scroll_to = -1
		if _find.is_visible_in_tree():
			_find.grab_focus()


## Whether [method show_for] has anything to list: a part of the model's
## not in its scenery that Inventory counts (Inventory.of's pieces).
static func _lists_any(world: BrickWorld, from_library: PartLibrary, scenery: Dictionary) -> bool:
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id) and Inventory.is_piece(brick.part_id, from_library):
			return true
	return false


const FILL_WORDS := "Listing the model's parts…"


## The fill going on ([method _fill]), and how many were begun: one begun
## later, or the list hidden, stops the one before at its next slice.
var _filling: bool = false
var _fills: int = 0
var _fill_job: Working.Job = null
## Enter pressed in the find while the rows were still coming: chosen once
## they are in ([method _choose_shown]).
var _submitted: bool = false


## The stock taken and its rows made and shown, a slice of a frame at a time
## where it takes more than one: true once shown, false when stopped by a
## later fill or by the list being hidden. The panel is as it was until the
## stock is taken (the model changed meanwhile is taken again); then it is
## shown with its counts, and its rows go in a slice at a time, each laid out
## in its own frame: shown at the end, Orthanc's 226 were laid out in one of
## 160 ms (smalls9). [param typed]: the find's words are what was typed
## while it was taken ([method _fill_finding]), kept, and only the rows they
## answer go in. Whatever is in the find once the rows are is found in them.
func _fill(world: BrickWorld, from_library: PartLibrary,
		scenery: Dictionary, title: String, typed: bool = false) -> bool:
	_end_fill()
	_fills += 1
	var mine: int = _fills
	_filling = true
	var pace := FramePace.new()
	var going: Callable = func() -> bool:
		if mine != _fills:
			return false
		_say_filling()
		return true
	var stock: Inventory = null
	var began: int = Engine.get_process_frames()
	while stock == null:
		var at: Array = [world.generation(), world.revision]
		stock = await Inventory.of_paced(world, from_library, scenery, pace, going)
		if mine != _fills:
			return false
		if [world.generation(), world.revision] != at:
			stock = null
	library = from_library
	_title = title
	_world = world
	_scenery = scenery
	_stock = stock
	_note.visible = false
	if not typed:
		_find.text = ""
		_submitted = false
	_made.clear()
	_used = {}
	if not held.is_empty():
		for lot: Inventory.Lot in _stock.lots:
			var key: String = Collection.key_of(lot.part_id, lot.color_code, library)
			_used[key] = int(_used.get(key, 0)) + lot.count
	_rare_rows.clear()
	_places = CollectionStore.places
	var made: Array = []
	for lot: Inventory.Lot in stock.lots:
		made.append([lot, _row(lot), made.size()])
		if pace.due():
			if not going.call():
				return false
			await pace.next()
			if mine != _fills:
				return false
	_made = made
	_head_again()
	_sort.visible = not _places.is_empty()
	_sort.select(1 if _sort.visible and bool(ShellPrefs.value("parts_by_place")) else 0)
	_order()
	_take_rare()
	# What the person owns too few of reads every part of the model again
	# (OwnSwap.short_of, 58 to 65 ms on Orthanc and 10179 at load 66,
	# smalls12i1): a list already taken across frames gives it a frame of its
	# own, and a small model's list is still shown in one.
	if pace.due() or Engine.get_process_frames() != began and not _pool().is_empty():
		if not going.call():
			return false
		await pace.next()
		if mine != _fills:
			return false
	_take_own()
	if pace.due():
		if not going.call():
			return false
		await pace.next()
		if mine != _fills:
			return false
	# Kept out of sight by _fill_finding until the last list's rows are out.
	var rows_hidden: bool = typed and not _scroll.visible and not _swapping
	_show_rows()
	_scroll.visible = _scroll.visible and not rows_hidden
	_heading.text = _counts()
	_scroll.scroll_vertical = 0
	HudFront.show_panel(self)
	# Each row's marks made before it goes in, so they are laid out with it a
	# slice at a time: made once every row was in, 10179's 280 "not yours"
	# went into the last frame with the last rows' layout (72 to 110 ms,
	# smalls12i1).
	_tag_rare()
	_tag_own()
	_take_prices()
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
		if pace.due():
			if not going.call():
				return false
			await pace.next()
			if mine != _fills:
				return false
	_scroll.visible = _scroll.visible or rows_hidden
	# Every row put in under words typed already, most then taken out, was a
	# list that came and went under them.
	var said: String = _find.text.strip_edges()
	var answers: Callable = _answering(said) if typed and not said.is_empty() else Callable()
	for pair: Array in _made:
		if not answers.is_valid() or answers.call(pair[0]):
			_rows.add_child(pair[1])
		if pace.due():
			if not going.call():
				return false
			await pace.next()
			if mine != _fills:
				return false
	_filling = false
	_end_fill()
	# As tall as every row of the model, up to LIST_MOST: the dialog hugs a
	# short list (uxaudit3 item 7: one row in a 600-unit box). By the rows
	# the model has, once a fill; a find narrowing them keeps the height.
	_hug_tall = minf(_rows.get_combined_minimum_size().y, LIST_MOST)
	_hug()
	_sight.forget()
	# Where it was, when it is the same model's list again: the way to find
	# one part, look at it, and come back for the next.
	var of: String = "%s %d %d" % [title, _stock.pieces, _stock.lot_count()]
	var at: int = _was_at if of == _was_of else 0
	_was_of = of
	_scroll_to = at
	# What was typed in the find while the rows came, found in them, and an
	# Enter pressed meanwhile chosen.
	if not _find.text.strip_edges().is_empty():
		_scroll_to = -1
		_filter()
	if _submitted:
		_submitted = false
		_choose_shown()
	return true


func _say_filling() -> void:
	if _fill_job == null:
		_fill_job = Working.begin(FILL_WORDS)


## The fill going on stopped, and the status bar's words for it taken back.
func _end_fill() -> void:
	if _filling:
		_fills += 1
		_filling = false
	if _fill_job != null:
		_fill_job.end()
		_fill_job = null


func hide_list() -> void:
	_hiding = true
	_end_fill()
	_submitted = false
	_was_at = _scroll.scroll_vertical
	_swapped_words = ""
	_own_words = ""
	_cheaper_words = ""
	if _find.has_focus():
		_find.release_focus()
	visible = false
	_hiding = false
	closed.emit()


## Inside hide_list, whose own hiding is not put away a second time.
var _hiding: bool = false


func _counts() -> String:
	return "%s · %s · %s" % [Counted.of(_stock.pieces, "piece"), Counted.of(_stock.lot_count(), "lot"),
		_stock.weight()]


## The rows in the order chosen: the model's (Inventory's), or by where
## each is kept (Collection.place_less), those kept nowhere last in the
## model's order.
func _order() -> void:
	_made.sort_custom(func(a: Array, b: Array) -> bool:
		if _sort.selected == 1:
			var x: String = place_of(a[0])
			var y: String = place_of(b[0])
			if x != y:
				return Collection.place_less(x, y)
		return int(a[2]) < int(b[2]))


## Where [param lot]'s part and colour is kept, as the list was shown with,
## or "".
func place_of(lot: Inventory.Lot) -> String:
	return Collection.place_in(_places, lot.part_id, lot.color_code, library) if not lot.custom else ""


## The rows' lots in the order shown, for a probe: [{"part", "colour",
## "place"}].
func rows_listed() -> Array:
	var out: Array = []
	for child: Node in _rows.get_children():
		for pair: Array in _made:
			if pair[1] == child:
				var lot: Inventory.Lot = pair[0]
				out.append({"part": lot.part_id, "colour": lot.color_code, "place": place_of(lot)})
				break
	return out


## Only the rows the find answers, in the list's own order.
func _filter() -> void:
	if _stock == null or _filling:
		return
	var said: String = _find.text.strip_edges()
	var answers: Callable = _answering(said)
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
	var lots: int = 0
	var pieces: int = 0
	for pair: Array in _made:
		var lot: Inventory.Lot = pair[0]
		if answers.call(lot):
			_rows.add_child(pair[1])
			lots += 1
			pieces += lot.count
	_sight.forget()
	_scroll.scroll_vertical = 0
	if said.is_empty():
		_heading.text = _counts()
	elif lots == 0:
		_heading.text = "Nothing in this model answers “%s”" % said
	else:
		# Said by the pieces, the lots a count in its own place.
		_heading.text = Language.count(pieces, "%d piece in %s answers “%s”: Enter selects it",
			"%d pieces in %s answer “%s”: Enter selects them") % [pieces, Counted.of(lots, "lot"), said]


## Whether a lot answers [param said] ([method _filter]): a Callable of the
## lot.
func _answering(said: String) -> Callable:
	var colours: Dictionary = {}
	for pair: Array in _made:
		colours[(pair[0] as Inventory.Lot).color_code] = true
	var wanted: SelectBy.Wanted = SelectBy.wanted(library, said, colours)
	var lower: String = said.to_lower()
	return func(lot: Inventory.Lot) -> bool:
		# A place's words find what is kept there too ("drawer 3").
		return wanted.takes(lot.part_id, lot.color_code) or (not said.is_empty()
			and not _places.is_empty() and place_of(lot).to_lower().contains(lower))


## Enter in the find: every row it kept; once they are all in when the rows
## are still coming ([method _fill]).
func _choose_shown() -> void:
	var said: String = _find.text.strip_edges()
	if _filling:
		_submitted = not said.is_empty()
		return
	if said.is_empty() or _rows.get_child_count() == 0:
		return
	var ids := PackedInt64Array()
	for pair: Array in _made:
		if (pair[1] as Node).get_parent() == _rows:
			ids.append_array((pair[0] as Inventory.Lot).bricks)
	_choose(ids, "the parts that answer “%s”" % said)


func _choose(ids: PackedInt64Array, what: String) -> void:
	hide_list()
	chosen.emit(ids, what)


func _process(_delta: float) -> void:
	if not visible:
		Wake.rest(self)
		return
	if _scroll_to >= 0 and _rows.size.y > 0.0:
		_scroll.scroll_vertical = _scroll_to
		_scroll_to = -1
	if thumbnails == null or not _sight.changed():
		return
	thumbnails.watch(self, _sight.tiles())


## The on-screen keyboard up over Find, and the dialog still taller than the
## room it leaves (BwDialog._above_keyboard): the lists give up the height
## they hug their rows by, so the title, its × and Find stand above the keys
## and what Find finds shows under it in the room left. Held at LIST_MOST
## under a finger, where a panel has no scroll round it, the Parts list
## stood taller than that room on a tablet, its × above the screen, and the
## × a finger pressed to put it away pressed nothing (dialogs_1024,
## rel-m408). Back as the keyboard goes. True: the dialog fills the room,
## the list taking what the rest leaves it.
func squeeze_for_keyboard(on: bool) -> bool:
	_squeezed = on
	_hug()
	return true


## The lists' least heights: the rows' own up to LIST_MOST, or none while
## squeezed for the keyboard.
func _hug() -> void:
	_scroll.custom_minimum_size.y = 0.0 if _squeezed else _hug_tall
	if _swaps_scroll != null:
		_swaps_scroll.custom_minimum_size.y = 0.0 if _squeezed else LIST_MOST


## A row, which is a button: clicked, it selects its parts in the model.
## A lot's part and colour as the app names them everywhere (PartWords.shown,
## PartWords.colour_shown); the lot keeps LDraw's for the files it writes.
func _named(lot: Inventory.Lot) -> String:
	return PartWords.shown(lot.name, lot.part_id) if not lot.custom else lot.name


func _shade(lot: Inventory.Lot) -> String:
	var colour: PartLibrary.BrickColor = library.color(lot.color_code) if library != null else null
	return PartWords.colour_shown(colour) if colour != null else lot.color_name


func _row(lot: Inventory.Lot) -> Button:
	var button := Button.new()
	# A fingertip tall on a phone or a tablet, in the sheet's points.
	button.custom_minimum_size = Vector2(0, BwTokens.CONTROL_TOUCH if Phone.on() else ROW)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = "Select %s in the model" % (
		"it" if lot.count == 1 else "these %d" % lot.count)
	# The system's row of a list (ListRow, uxaudit): lit under the pointer,
	# a finger tall in a phone's sheet by the touch theme. Its own faces
	# kept it 30 points tall there once it left TouchSizing for a BwPanel.
	button.theme_type_variation = &"ListRow"
	var what: String = "%s in %s" % [lot.name, lot.color_name]
	var ids: PackedInt64Array = lot.bricks
	button.pressed.connect(func() -> void: _choose(ids, what))

	var place: String = place_of(lot)
	# At a desk and on a tablet: the one parts table (PartsTable), its
	# columns under the head, as What do I need? draws them: the picture, how
	# many, the name, the number, the colour, and Kept in while places are.
	if not (Phone.on() and not Phone.wide()):
		# Its Short of cell empty until the collection or a set's bin says
		# what is short (_tag_own, _over_said).
		var line: HBoxContainer = PartsTable.row(lot.part_id, lot.color_code, str(lot.count), library,
			thumbnails, "", _named(lot), place if not _places.is_empty() else null,
			"" if ShopPrices.has_keys() else null)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.add_child(line)
		# Its picture, in its colour: the parts bin's, drawn when it comes
		# into sight (Sight reads it).
		button.set_meta("tile", line.get_meta("tile"))
		# On a tablet the row is a fingertip tall, two lines of its words: the
		# name and the colour wrap there rather than lose their ends. Cut, "Hinge
		# Plate 1 x 4 with Car Roo" and "Trans Very Light Bl" were all a phone
		# showed of them (sizes_probe, every size).
		if Phone.on():
			for words: Node in line.find_children("*", "Label", true, false):
				(words as Label).text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
				(words as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not place.is_empty():
			button.tooltip_text += "\nKept in “%s”" % place
		_over_said(lot, button, line)
		return button

	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var count := Label.new()
	count.text = "%d ×" % lot.count
	count.custom_minimum_size = Vector2(44, 0)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(count)
	var tile := ThumbTile.new(lot.part_id, lot.color_code)
	tile.custom_minimum_size = Vector2(ROW, ROW)
	button.set_meta("tile", tile)
	if thumbnails != null:
		var ready_now: ImageTexture = thumbnails.peek(lot.part_id, lot.color_code)
		if ready_now != null:
			tile.show_picture(ready_now, false)
	row.add_child(tile)
	row.add_child(PartsTable.Swatch.of(library.color(lot.color_code)))

	# A phone's sheet: the name, and under it its number, colour and place
	# as a note. The desk's columns of 74, 150 and 110 left a 390 sheet no
	# room for the name, wrapped one letter a line (uxaudit H3).
	button.custom_minimum_size.y = BwTokens.CONTROL_TOUCH + 12.0
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	var named := Label.new()
	named.text = _named(lot)
	named.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	named.max_lines_visible = 2
	lines.add_child(named)
	var note := Label.new()
	note.theme_type_variation = &"PanelNote"
	note.text = " · ".join(PackedStringArray([lot.part_id, _shade(lot)]
		+ ([place] if not place.is_empty() else [])))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(note)
	if not place.is_empty():
		button.tooltip_text += "\nKept in “%s”" % place
	_over_said(lot, button, row)
	return button


## More of [param lot] than the bin's sets or the person's own bricks hold,
## said at the end of its [param row].
func _over_said(lot: Inventory.Lot, button: Button, row: HBoxContainer) -> void:
	var past: int = over_of(lot)
	if past > 0:
		# In the table's Short of column at a desk (PartsTable), after the
		# words on a phone's two-line row.
		var cell: Label = row.get_node_or_null(^"Short") as Label
		var over: Label = cell if cell != null else Label.new()
		over.text = "%d over" % past
		over.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		over.add_theme_color_override("font_color", Color(1.0, 0.62, 0.3))
		if cell == null:
			_tag_into(row, over)
		button.tooltip_text += "\n%d over the %d in %s" % [past,
			int(held.get(Collection.key_of(lot.part_id, lot.color_code, library), 0)), held_title]


## A row's tag ("3 not yours", "rare: in 2 sets", "2 over") after its name,
## in the name's room, so Number and Colour stay in their columns whether a
## row has one or not; at the row's end where it has no Name (a phone's).
static func _tag_into(line: HBoxContainer, tag: Label) -> void:
	var named: Node = line.get_node_or_null(^"Name")
	line.add_child(tag)
	if named != null:
		line.move_child(tag, named.get_index() + 1)


## How many of [param lot]'s part and colour the model has past what the bin
## holds ([member held]), all its lots of that key together; 0 when within it,
## with no bin, or for a part nobody owns on its own (Collection.ownable).
func over_of(lot: Inventory.Lot) -> int:
	if held.is_empty() or lot.custom or not Collection.ownable(lot.part_id, library):
		return 0
	var key: String = Collection.key_of(lot.part_id, lot.color_code, library)
	return maxi(0, int(_used.get(key, 0)) - int(held.get(key, 0)))


## The BrickLink wanted list's choices, as its upload help names them: the
## condition (CONDITION), which wanted list (WANTEDLISTID) and an email when
## a lot is listed (NOTIFY); kept on this device (ShopLists.Wants), and the
## list written with them.
func ask_bricklink() -> void:
	if _wants_dialog != null:
		return
	_wants_dialog = BwDialog.create(self, "BrickLink wanted list", "", "Save the list", "Cancel")
	# Each a form's question, its word over it and its note under it.
	var condition: BwField = BwField.choice("Condition", PackedStringArray(["New or used", "New only", "Used only"]))
	_condition = condition.control as OptionButton
	_condition.tooltip_text = "The condition BrickLink looks for in each part"
	_wants_dialog.body().add_child(condition)
	# Where its ID is, in sight under it: a tooltip is not read before a
	# list goes to the wrong one.
	var into: BwField = BwField.text("Wanted list", "Main wanted list",
		"Empty for your main list. Another: the number after wantedMoreID= in its address on BrickLink")
	_wanted_list = into.text_box()
	_wanted_list.tooltip_text = ("Another of your wanted lists: its ID, the number after "
		+ "wantedMoreID= in its address on BrickLink. Empty for your main wanted list")
	_wanted_list.max_length = 12
	# Digits only: any other key is not an ID.
	_wanted_list.text_changed.connect(func(text: String) -> void:
		var digits: String = ""
		for character: String in text:
			if character >= "0" and character <= "9":
				digits += character
		if digits != text:
			var at: int = _wanted_list.caret_column
			_wanted_list.text = digits
			_wanted_list.caret_column = mini(at, digits.length()))
	_wants_dialog.body().add_child(into)
	_notify = CheckBox.new()
	_notify.text = "Email me when one is listed for sale"
	_notify.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wants_dialog.body().add_child(_notify)
	var kept: ShopLists.Wants = ShopLists.Wants.kept()
	_condition.select(["", "N", "U"].find(kept.condition))
	_wanted_list.text = kept.wanted_list
	_notify.button_pressed = kept.notify
	# Return in the list's field saves, as the dialog's primary does.
	var said: BwDialog.Result = await _wants_dialog.ask()
	_wants_dialog = null
	if said != BwDialog.Result.PRIMARY:
		return
	var wants := ShopLists.Wants.new()
	wants.condition = ["", "N", "U"][_condition.selected]
	wants.wanted_list = _wanted_list.text.strip_edges().lstrip("0")
	wants.notify = _notify.button_pressed
	wants.keep()
	shop_wanted.emit("bricklink", {})


func _on_csv() -> void:
	if _stock == null:
		return
	var file_name: String = SubmodelFile.titled(_title, "_parts.csv")
	var line: String = await Download.save(_stock.to_csv(), file_name, "text/csv")
	tell(line)
	if not line.is_empty():
		said.emit(line)


# -- rareswap (APP_UX9 #12): the lots hard to buy, and their swaps --------------------


## The row over the list that says how many lots are rare, and opens their
## swaps; hidden while none is.
func _build_rare(column: Container) -> void:
	_rare_row = Button.new()
	_rare_row.theme_type_variation = &"FlatButton"
	_rare_row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_rare_row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rare_row.focus_mode = Control.FOCUS_NONE
	# The theme's words that ask to be looked at, 4.5:1 light and dark: an
	# amber of its own read 2.0:1 on the light list (themefaces).
	_rare_row.theme_type_variation = &"NoticeButton"
	_rare_row.visible = false
	_rare_row.pressed.connect(show_swaps)
	column.add_child(_rare_row)


## The swaps' list, in the rows' place while it is open, and its buttons.
func _build_swaps(column: Container) -> void:
	_swaps_scroll = ScrollContainer.new()
	_swaps_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_swaps_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The rows' whole room while it stands in their place: the dialog hugs
	# the rows, and they are hidden under it.
	_swaps_scroll.custom_minimum_size.y = LIST_MOST
	_swaps_scroll.visible = false
	column.add_child(_swaps_scroll)
	_swaps = VBoxContainer.new()
	_swaps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_swaps.add_theme_constant_override("separation", 6)
	_swaps_scroll.add_child(_swaps)
	_swap_bar = HBoxContainer.new()
	_swap_bar.add_theme_constant_override("separation", 10)
	_swap_bar.visible = false
	column.add_child(_swap_bar)
	_swap_note = Label.new()
	_swap_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_swap_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_swap_note.add_theme_font_size_override("font_size", 11)
	_swap_note.modulate = Color(1, 1, 1, 0.7)
	_swap_bar.add_child(_swap_note)
	_swap_back = _header_button(_swap_bar, "Back to the list", "The parts list, nothing swapped")
	_swap_back.pressed.connect(_show_rows)
	_swap_now = _header_button(_swap_bar, "Swap", "")
	_swap_now.pressed.connect(func() -> void: await swap_picked())


## How far, in points, a press on a swap's row may move and still be a tap.
const ROW_TAP_SLOP := 10.0


## The rare lots of the stock shown, counted again (RareSwap.rare_of), and
## the row that says so.
func _take_rare() -> void:
	if _swapper == null:
		_swapper = RareSwap.new(library)
		library.colour_sets_came.connect(_colour_sets_came)
	(_swapper as RareSwap).library = library
	var rare: Dictionary = (_swapper as RareSwap).rare_of(_stock)
	_rare = rare["lots"]
	_rare_waiting = int(rare["waiting"])
	_say_rare()


## A part's colours file came in on the web: the counts it held, said, and
## the swaps shown worked out again where one of theirs was still to come
## (rsreview F3: a mould's file late, and 3070a was offered nothing).
func _colour_sets_came() -> void:
	# A fill going on counts them at its end.
	if not visible or _stock == null or _swapping or _filling:
		return
	# The person's own swaps shown, or the cheaper ones: the rare counts taken
	# again, kept for the rows, and the list left as it is (ownswap).
	if (_listing_own or _listing_cheap or _costs_shown) and _swaps_scroll.visible:
		if _rare_waiting > 0:
			_take_rare()
			_tag_rare()
			_rare_row.visible = false
		return
	var again: bool = _swaps_scroll.visible and _rare.any(func(lot: RefCounted) -> bool:
		return bool(lot.get("waited")))
	if _rare_waiting > 0:
		_take_rare()
		_tag_rare()
		# The lots taken again are new: the swaps shown were the old ones'.
		again = again or _swaps_scroll.visible
	if again:
		await show_swaps(true)


## The row's words: how many lots are rare and what a press does, what the
## last swap did, or nothing to say.
func _say_rare() -> void:
	var count: int = _rare.size()
	var words: String = ""
	if count > 0:
		words = ("%s in %d sets or fewer, so few sellers have %s" % [
			"1 lot comes" if count == 1 else "%d lots come" % count, RareSwap.RARE_IN,
			"it" if count == 1 else "them"])
		if can_swap():
			words += ": swap for common parts…"
	if not _swapped_words.is_empty():
		words = _swapped_words + (". Still rare: " + words if count > 0 else ". No lot is rare now")
	elif count == 0 and _rare_waiting > 0:
		words = "Counting the sets each part comes in…"
	_rare_row.text = words
	_rare_row.visible = not words.is_empty()
	_rare_row.disabled = count == 0 or not can_swap()
	_rare_row.tooltip_text = ("Each comes in its colour in %d sets or fewer, by Rebrickable's "
		+ "set inventories: each swap is a part or a colour in %d sets or more, picked or not, "
		+ "put in as one undo step") % [RareSwap.RARE_IN, RareSwap.COMMON_IN] if can_swap() \
		else "Each comes in its colour in %d sets or fewer, by Rebrickable's set inventories" \
			% RareSwap.RARE_IN


## Whether the model shown can be changed here: not in a shared model's
## viewer, which has no edits.
func can_swap() -> bool:
	return app != null and app.get("_share_view") == null


## Each rare lot's own row marked "in 2 sets", as a lot over the bin is
## marked over.
func _tag_rare() -> void:
	var sets: Dictionary = {}
	for lot: RefCounted in _rare:
		sets[lot.get("key")] = int(lot.get("sets"))
	_rare_rows.clear()
	for pair: Array in _made:
		var lot: Inventory.Lot = pair[0]
		var button: Button = pair[1]
		var line: HBoxContainer = button.get_child(0)
		var had: Label = button.get_meta("rare_tag") if button.has_meta("rare_tag") else null
		var key: String = "%s/%d" % [lot.part_id, lot.color_code]
		if not sets.has(key):
			if had != null:
				had.queue_free()
				button.remove_meta("rare_tag")
			continue
		_rare_rows[key] = button
		if had == null:
			had = Label.new()
			had.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			had.theme_type_variation = &"NoticeText"
			_tag_into(line, had)
			button.set_meta("rare_tag", had)
		had.text = "rare: " + RareSwap.sets_words(int(sets[key]))


## The rows of the model's parts, the swaps closed.
func _show_rows() -> void:
	if _swapping and not _offering:
		return
	_listing_own = false
	_swaps_scroll.visible = false
	_swap_bar.visible = false
	_scroll.visible = true
	(_find.get_parent() as Control).visible = true
	_listing_cheap = false
	_costs_shown = false
	_swap_now.visible = true
	# The table's head over the rows again (the costs and Make it cheaper are
	# lists of their own, with no Count or Colour column to head).
	_table_head.visible = not (Phone.on() and not Phone.wide())
	if _stock != null:
		_heading.text = _counts()
	_say_rare()
	_say_own()
	_say_costs()


## The rare lots' swaps, in the rows' place: each with what it is, what it
## becomes and in how many sets each comes, picked or not by its box.
## Shown at once and filled once every swap is known (an equal part's shape
## may have to be fetched on the web). Only those that keep the look start
## picked ([method RareSwap.keeps_look]). [param again]: worked out again as
## a colours file came in, the builder's own presses kept.
func show_swaps(again: bool = false) -> void:
	if again and _rare.is_empty() and not _swapping:
		_show_rows()
		return
	if _rare.is_empty() or not can_swap() or _swapping or _filling:
		return
	if _finder == null:
		_finder = FindReplace.new(app)
	if not again:
		_own_picks.clear()
	_listing_own = false
	_listing_cheap = false
	_swapping = true
	_own_row.visible = false
	_scroll.visible = false
	# The find and its sort by place: the swaps are no rows to find or sort.
	(_find.get_parent() as Control).visible = false
	_rare_row.visible = false
	_swaps_scroll.visible = true
	_swap_bar.visible = true
	_heading.text = "Rare lots, and a common swap for each"
	for child: Node in _swaps.get_children():
		_swaps.remove_child(child)
		child.queue_free()
	_swap_note.text = "Finding a common part or colour for each…"
	_swap_now.disabled = true
	_offering = true
	await (_swapper as RareSwap).offer_all(_rare, _finder)
	# The rows put in a few a frame, as the offers are worked out: each
	# row's words are shaped in the frame after it goes in (rsfix F6).
	var slice: int = Time.get_ticks_usec()
	for lot: RefCounted in _rare:
		if not _swaps_scroll.visible:
			break
		if _own_picks.has(lot.get("key")) and bool(lot.call("offered")):
			lot.set("picked", bool(_own_picks[lot.get("key")]))
		_swaps.add_child(_swap_row(lot))
		if Time.get_ticks_usec() - slice > RareSwap.SLICE_US:
			await get_tree().process_frame
			slice = Time.get_ticks_usec()
	_offering = false
	_swapping = false
	if not _swaps_scroll.visible:
		for child: Node in _swaps.get_children():
			_swaps.remove_child(child)
			child.queue_free()
		return
	_swap_note.text = ("A swap is a part or a colour in %d sets or more: the same shape in "
		+ "the lot's colour where there is one, else the nearest colour of its finish. Only a "
		+ "swap that keeps the look starts picked: the same shape, or a close colour of the "
		+ "same finish. Pick any other yourself") % RareSwap.COMMON_IN
	_say_picked()


## One lot's swap: its box (picked or not), the colour it is and the colour
## it becomes, and the words of both.
func _swap_row(lot: RefCounted) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var box := CheckBox.new()
	# Held by the row itself, never found as its first child: a phone's sheet
	# lets a row too wide for it flow (TouchSizing moves its children into a
	# flow inside it), and the first child is then the flow (reds6).
	row.set_meta(&"box", box)
	box.focus_mode = Control.FOCUS_NONE
	box.button_pressed = bool(lot.get("picked"))
	box.disabled = not bool(lot.call("offered"))
	if _listing_own:
		box.tooltip_text = "Swap this lot" if not box.disabled else "None of your parts stands in for it"
	else:
		box.tooltip_text = "Swap this lot" if not box.disabled else "No part or colour of it comes in %d sets" \
			% RareSwap.COMMON_IN
	box.toggled.connect(func(on: bool) -> void:
		lot.set("picked", on)
		_own_picks[lot.get("key")] = on
		_say_picked())
	box.set_meta("lot", lot)
	# Named by its lot's words, said through the translation as the row's
	# label draws them: its tooltip alone is the same on every row, and
	# read in English. What it becomes is its description, read after it
	# (rsreview F11: a reader heard what a box swapped, never into what).
	box.accessibility_name = str(_lister().call("from_words", lot))
	box.accessibility_description = str(_lister().call("into_words", lot))
	row.add_child(box)
	# A touch anywhere on the row is a touch on its box, as a list row's is
	# on a phone (rsreview F10: a finger lands on the words). A drag that
	# scrolls the list is no touch: it lets go away from where it went down.
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.gui_input.connect(func(event: InputEvent) -> void:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button == null or button.button_index != MOUSE_BUTTON_LEFT or box.disabled:
			return
		if button.pressed:
			# A press on the box is the box's: on a touch screen it passes
			# its presses on to the row too (TouchSizing, so a drag from it
			# scrolls the list), and the row toggled it back.
			if box.get_rect().has_point(button.position):
				row.remove_meta("down_at")
				return
			row.set_meta("down_at", button.position)
		elif row.has_meta("down_at"):
			var went: float = button.position.distance_to(row.get_meta("down_at"))
			row.remove_meta("down_at")
			if went <= ROW_TAP_SLOP * Phone.per_point(get_tree().root):
				box.button_pressed = not box.button_pressed
				row.accept_event())
	row.add_child(_swatch(int(lot.get("colour"))))
	var into: int = int(lot.get("into_colour"))
	if bool(lot.call("offered")):
		var arrow := Control.new()
		arrow.custom_minimum_size = Vector2(12, 15)
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arrow.draw.connect(_draw_arrow.bind(arrow))
		row.add_child(arrow)
		row.add_child(_swatch(into if into >= 0 else int(lot.get("colour"))))
	# What it is, and below it what it becomes: each one entry of the words.
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 0)
	for said: String in [str(_lister().call("from_words", lot)), str(_lister().call("into_words", lot))]:
		var line := Label.new()
		line.text = said
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 12)
		if not bool(lot.call("offered")):
			line.modulate = Color(1, 1, 1, 0.6)
		words.add_child(line)
	row.add_child(words)
	return row


## A swap row's arrow, drawn: a label of "→" cost 8-23 ms a row at load,
## where a label of the row's words cost under 1 ms (the interface's font has
## no such glyph, so the system's fonts were searched for one each time), and
## it was most of the rare row's first press (rsfix F6).
func _draw_arrow(arrow: Control) -> void:
	var colour: Color = arrow.get_theme_color("font_color", "Label")
	var mid: float = arrow.size.y / 2.0
	var tip := Vector2(arrow.size.x - 1.0, mid)
	arrow.draw_line(Vector2(1.0, mid), tip, colour, 1.5, true)
	arrow.draw_polyline(PackedVector2Array([tip + Vector2(-4.0, -4.0), tip, tip + Vector2(-4.0, 4.0)]),
		colour, 1.5, true)


## A colour's square, as a row shows its lot's.
func _swatch(code: int) -> Panel:
	var swatch := Panel.new()
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.custom_minimum_size = Vector2(15, 15)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	var color: PartLibrary.BrickColor = library.color(code)
	style.bg_color = color.shown if color != null else Color.MAGENTA
	style.set_corner_radius_all(3)
	if color != null and color.is_transparent():
		style.set_border_width_all(2)
		style.border_color = Color(color.rgb, 1.0).darkened(0.4)
	swatch.add_theme_stylebox_override("panel", style)
	return swatch


## The swap boxes shown, in the list's order.
func _swap_boxes() -> Array:
	var out: Array = []
	for row: Node in _swaps.get_children():
		if row.is_queued_for_deletion() or not row.has_meta(&"box"):
			continue
		out.append(row.get_meta(&"box"))
	return out


## The swap button's words: how many lots it swaps.
func _say_picked() -> void:
	var picked: int = 0
	for lot: RefCounted in _listed():
		if bool(lot.get("picked")) and bool(lot.call("offered")):
			picked += 1
	if _listing_cheap:
		_swap_now.text = "Make %s cheaper: save %s" % [Counted.of(picked, "lot"),
			ShopPrices.money(_cheap.picked_saving(_cheap_lots))]
	elif _listing_own:
		_swap_now.text = "Use what I own: 1 lot" if picked == 1 else "Use what I own: %d lots" % picked
	else:
		_swap_now.text = "Swap 1 lot" if picked == 1 else "Swap %d lots" % picked
	_swap_now.disabled = picked == 0
	_swap_now.tooltip_text = "Put the picked swaps in, as one undo step"


## The picked swaps put in as one undo step (RareSwap.swap), said in the
## status bar, and the list taken again: its row says what changed and how
## many lots are still rare. {} when nothing was picked.
func swap_picked() -> Dictionary:
	if _listing_cheap:
		return await use_cheaper()
	if _listing_own:
		return await use_own()
	if _swapping or _rare.is_empty() or not can_swap():
		return {}
	_swapping = true
	_swap_now.disabled = true
	var done: Dictionary = await (_swapper as RareSwap).swap(_rare, _finder)
	_swapping = false
	var stayed: PackedStringArray = done["stayed"]
	var words: String = str(done["words"])
	if int(done["changed"]) == 0:
		said.emit("Nothing swapped" + (": " + "; ".join(stayed) if not stayed.is_empty() else ""))
		_show_rows()
		return done
	said.emit(Keymap.filled("%s — {undo|takes it back}") % (words
		+ ("" if stayed.is_empty() else "; stayed: " + "; ".join(stayed))))
	var picked_at: int = _was_at
	# Said as soon as the list taken again shows its row, a slice of a frame
	# at a time on a big model (smalls9), not the count before the swap.
	_swapped_words = "Swapped " + words.trim_prefix("swapped ")
	await fill_for(_world, library, _scenery, _title)
	_was_at = picked_at
	_say_rare()
	return done
# end rareswap


# -- ownswap (APP_UX10 #2): a model rebuilt from what the person owns -----------------


## The row over the list that says how many lots the person owns too few of,
## and opens their swaps; hidden with no collection, or none short.
func _build_own(column: Container) -> void:
	_own_row = Button.new()
	# A plain line of words that opens the swaps (FlatButton): a boxed
	# sentence over the table read as a second field (uxaudit5 item 6).
	_own_row.theme_type_variation = &"FlatButton"
	_own_row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_own_row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_own_row.focus_mode = Control.FOCUS_NONE
	_own_row.add_theme_color_override("font_color", Look.ACCENT)
	_own_row.visible = false
	_own_row.pressed.connect(show_own)
	column.add_child(_own_row)


## The swaps' lots and their words: the person's own while those are listed.
func _listed() -> Array:
	return _cheap_lots if _listing_cheap else _own if _listing_own else _rare


func _lister() -> RefCounted:
	return _cheap if _listing_cheap else _own_swapper if _listing_own else _swapper


## What the person owns, by part and colour (CollectionStore.on_hand): {} when
## nobody is signed in, the collection is empty, or this is a shared model's
## viewer.
func _pool() -> Dictionary:
	if not can_swap():
		return {}
	var shell: Node = app.get("_shell")
	var store: CollectionStore = shell.get("collection_store") if shell != null else null
	return store.on_hand if store != null else {}


## The lots of the model the person owns too few of, counted again
## (OwnSwap.short_of), and the row that says so.
func _take_own() -> void:
	var pool: Dictionary = _pool()
	if pool.is_empty():
		_own_short = {}
		_own = []
		_say_own()
		return
	if _own_swapper == null:
		_own_swapper = OwnSwap.new(library)
	(_own_swapper as OwnSwap).library = library
	_own_short = (_own_swapper as OwnSwap).short_of(_world, _scenery, pool, _stock)
	_own = _own_short["lots"]
	_say_own()


## The row's words: how many lots are short and the share that is theirs,
## what the last Use what I own did and what is still missing, or nothing.
func _say_own() -> void:
	var words: String = ""
	if not _own_short.is_empty():
		var missing: String = OwnSwap.missing_words(_own_short)
		if not _own_words.is_empty():
			words = _own_words + (". Still missing: %s, which What do I need? lists" % missing
				if not missing.is_empty() else ". Every piece is yours now")
		elif not _own.is_empty():
			# One short sentence and the act (the lead, 12-09: the line was
			# parentheses inside parentheses).
			words = "You're %s short in %s. Rebuild from what you own…" % [
				Counted.of(_short_pieces(), "piece"), Counted.of(_own.size(), "lot")]
	_own_row.text = words
	_own_row.visible = not words.is_empty()
	_own_row.disabled = _own.is_empty()
	_own_row.tooltip_text = ("Against your collection, as My bricks counts it: each lot you own too few "
		+ "of, with a part or colour of yours that keeps its look, put in as one undo step")


func _short_pieces() -> int:
	var pieces: int = 0
	for lot: RefCounted in _own:
		pieces += int(lot.call("short"))
	return pieces


## Each lot short marked on its own row with how many are not the person's,
## as a lot over the bin is marked over (and not twice where it is).
func _tag_own() -> void:
	var short: Dictionary = {}
	for lot: RefCounted in _own:
		short[lot.get("key")] = int(lot.call("short"))
	for pair: Array in _made:
		var lot: Inventory.Lot = pair[0]
		var button: Button = pair[1]
		var line: HBoxContainer = button.get_child(0)
		var had: Label = button.get_meta("own_tag") if button.has_meta("own_tag") else null
		var key: String = "%s/%d" % [lot.part_id, lot.color_code]
		# At a desk the table's own Short of column, as What do I need? has
		# it (PartsTable); a phone's two-line row, after its words.
		var cell: Label = line.get_node_or_null(^"Short") as Label
		if cell != null:
			if over_of(lot) > 0:
				continue
			cell.text = "%d short" % int(short[key]) if short.has(key) else ""
			cell.tooltip_text = "%d not yours" % int(short[key]) if short.has(key) else ""
			continue
		if not short.has(key) or over_of(lot) > 0:
			if had != null:
				had.queue_free()
				button.remove_meta("own_tag")
			continue
		if had == null:
			had = Label.new()
			had.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			had.add_theme_color_override("font_color", Look.ACCENT)
			_tag_into(line, had)
			button.set_meta("own_tag", had)
		had.text = "%d short" % int(short[key])
	_say_short_head()


## The head's Short of named only while a row says something under it.
func _say_short_head() -> void:
	var said: bool = false
	for pair: Array in _made:
		var cell: Label = (pair[1] as Button).get_child(0).get_node_or_null(^"Short") as Label
		if cell != null and not cell.text.is_empty():
			said = true
			break
	var named: Label = _table_head.get_node_or_null(^"ShortHead") as Label
	if named != null:
		named.text = PartsTable.SHORT_HEAD if said else ""


## The lots the person owns too few of, each with its swap from what they own
## or "none you own", in the rows' place, as the rare lots' are shown: worked
## out a slice of a frame at a time (OwnSwap.offer_all, the status bar saying
## so), and the rows put in a slice at a time too (FramePace), each laid out
## in its own frame.
func show_own() -> void:
	if _own.is_empty() or not can_swap() or _swapping or _filling:
		return
	if _finder == null:
		_finder = FindReplace.new(app)
	_listing_own = true
	_listing_cheap = false
	_swapping = true
	_scroll.visible = false
	(_find.get_parent() as Control).visible = false
	_rare_row.visible = false
	_own_row.visible = false
	_swaps_scroll.visible = true
	_swap_bar.visible = true
	_heading.text = "Rebuilt from what you own: %s" % OwnSwap.share_words(_own_short)
	for child: Node in _swaps.get_children():
		_swaps.remove_child(child)
		child.queue_free()
	_swap_note.text = "Finding a part or colour of yours for each…"
	_swap_now.disabled = true
	_offering = true
	await (_own_swapper as OwnSwap).offer_all(_own, _own_short["free"], _finder)
	var pace := FramePace.new()
	for lot: RefCounted in _own:
		if not _swaps_scroll.visible or not _listing_own:
			break
		_swaps.add_child(_swap_row(lot))
		if pace.due():
			await pace.next()
	_offering = false
	_swapping = false
	if not _swaps_scroll.visible or not _listing_own:
		for child: Node in _swaps.get_children():
			_swaps.remove_child(child)
			child.queue_free()
		return
	_swap_note.text = ("Only the pieces you are short change, each to one you have free that the rest "
		+ "do not use: the same shape in its colour, or the same part in a colour within ΔE 10 of its "
		+ "finish. A print's plain part waits for you to tick it")
	_say_picked()


## Said when the collection changed since the swaps shown were worked out.
const STALE_WORDS := "Your collection changed since these were worked out, so they are worked out again from what you own now: nothing was swapped"


## The picked swaps put in as one undo step (OwnSwap.swap), said in the status
## bar, and the list taken again: its row says what changed and what is still
## missing. {} when nothing was picked, or the collection changed since the
## swaps shown were worked out (they are then worked out again).
func use_own() -> Dictionary:
	if _swapping or _own.is_empty() or not can_swap():
		return {}
	# Against the collection as it is now (osreview M1: another tab took the
	# free ones and 4 still went in): swaps that no longer hold are worked
	# out again and shown, and nothing is changed.
	var pool: Dictionary = _pool()
	if pool.is_empty() or OwnSwap.stale(_own, OwnSwap.free_now(_own_short, pool)):
		_take_own()
		if _own.is_empty():
			_show_rows()
		else:
			await show_own()
			if _listing_own and _swaps_scroll.visible:
				_swap_note.text = STALE_WORDS
		said.emit(STALE_WORDS)
		return {}
	_swapping = true
	_swap_now.disabled = true
	var done: Dictionary = await (_own_swapper as OwnSwap).swap(_own, _finder)
	var stayed: PackedStringArray = done["stayed"]
	var words: String = str(done["words"])
	if int(done["changed"]) == 0:
		_swapping = false
		said.emit("Nothing swapped" + (": " + "; ".join(stayed) if not stayed.is_empty() else ""))
		_show_rows()
		return done
	said.emit(Keymap.filled("%s — {undo|takes it back}") % (words
		+ ("" if stayed.is_empty() else "; stayed: " + "; ".join(stayed))))
	# The list taken again as P opens it, in a frame after the change's.
	await get_tree().process_frame
	_swapping = false
	var picked_at: int = _was_at
	_own_words = "Swapped " + words.trim_prefix("swapped ")
	await fill_for(_world, library, _scenery, _title)
	_was_at = picked_at
	_say_own()
	return done
# end ownswap


# -- buyparts (12-10): what it costs at BrickLink, with the builder's own keys ------
#
# Only with keys (ShopPrices, Settings › Shops): without them none of this is
# made visible, and the list is as it was. With them each row's Price cell
# says what its lot costs (count × BrickLink's six-month average), "no sales"
# where none sold, and the row over the list what the model comes to,
# pressed for the cost of each sub-model and step (each sub-model's wanted
# list a press away); Make it cheaper lists the dearest lots' cheaper swaps
# (CheapSwap) as the rare lots' are listed, put in as one undo step. Lots
# not priced yet are asked as the list is shown, a second's worth at a time,
# the row counting them.

var _cost_row: Button
var _cheaper_row: Button
var _cheap: CheapSwap = null
var _cheap_lots: Array = []
var _listing_cheap: bool = false
## The breakdown of costs shown in the swaps' place.
var _costs_shown: bool = false
## Each sub-model's wanted list's button in the breakdown, for a check.
var _costs_lists: Array = []
## ShopPrices.priced_stock of the stock shown.
var _priced: Dictionary = {}
var _pricing: bool = false
var _pricing_done: int = 0
var _pricing_of: int = 0
var _prices_hooked: bool = false
## What the last Make it cheaper did, said on the row.
var _cheaper_words: String = ""


func _build_costs(column: Container) -> void:
	_cost_row = Button.new()
	_cost_row.theme_type_variation = &"FlatButton"
	_cost_row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_cost_row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cost_row.focus_mode = Control.FOCUS_NONE
	_cost_row.visible = false
	_cost_row.tooltip_text = ("BrickLink's average over the last six months, asked with your own keys and kept "
		+ "on this device. Pressed: the cost of each sub-model and step")
	_cost_row.pressed.connect(func() -> void: await show_costs())
	column.add_child(_cost_row)
	_cheaper_row = Button.new()
	_cheaper_row.theme_type_variation = &"FlatButton"
	_cheaper_row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_cheaper_row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cheaper_row.focus_mode = Control.FOCUS_NONE
	_cheaper_row.add_theme_color_override("font_color", Look.ACCENT)
	_cheaper_row.visible = false
	_cheaper_row.tooltip_text = ("The lots that cost the most, each with a colour of the same finish or the "
		+ "plain part under a print that costs less, and the saving; only close colours start picked")
	_cheaper_row.pressed.connect(func() -> void: await show_cheaper())
	column.add_child(_cheaper_row)


## The stock shown priced from what this device keeps, each row's Price
## said, and the lots not asked yet asked. Nothing at all without keys.
func _take_prices() -> void:
	var on: bool = ShopPrices.has_keys() and _stock != null
	_cost_row.visible = on
	_cheaper_row.visible = false
	if not on:
		_priced = {}
		return
	var prices: ShopPrices = ShopPrices.of(get_tree())
	if not _prices_hooked:
		_prices_hooked = true
		prices.priced.connect(func() -> void:
			if visible and not _filling and _stock != null:
				_show_prices.call_deferred())
	_show_prices()
	if int(_priced.get("unpriced", 0)) > 0 and not _pricing:
		_ask_prices()


func _show_prices() -> void:
	if _stock == null or not ShopPrices.has_keys():
		return
	var prices: ShopPrices = ShopPrices.of(get_tree())
	_priced = prices.priced_stock(_stock, library)
	var per_lot: Dictionary = _priced["per_lot"]
	for pair: Array in _made:
		var lot: Inventory.Lot = pair[0]
		var button: Button = pair[1]
		var line: Node = button.get_child(0)
		var cell: Label = line.get_node_or_null(^"Price") as Label
		if cell == null:
			# A phone's two-line row: the price after its words.
			cell = button.get_meta("price_tag") if button.has_meta("price_tag") else null
			if cell == null:
				cell = Label.new()
				cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				cell.theme_type_variation = &"PanelNote"
				_tag_into(line as HBoxContainer, cell)
				button.set_meta("price_tag", cell)
		var key: String = "%s/%d" % [lot.part_id, lot.color_code]
		if per_lot.has(key):
			var cost: float = float(per_lot[key])
			cell.text = ShopPrices.money(cost) if cost >= 0.0 else "no sales"
			# No price in the quiet ink of a note (the theme's role), a price in the row's.
			cell.theme_type_variation = &"" if cost >= 0.0 else &"PanelNote"
		elif ShopPrices.item_of(lot, library).is_empty():
			cell.text = "not sold"
			cell.theme_type_variation = &"PanelNote"
			cell.tooltip_text = "BrickLink has no number for it: a part made here, or a colour it does not list"
		else:
			cell.text = "…"
	var head: Label = _table_head.get_node_or_null(^"PriceHead") as Label
	if head != null:
		head.tooltip_text = "Each lot at BrickLink: how many × the average of the last six months, %s, %s" % [
			"used" if ShopPrices.condition() == "U" else "new", ShopPrices.currency()]
	_say_costs()


## The row's words: what it all comes to, or how far the asking is.
func _say_costs() -> void:
	if _cost_row == null or _priced.is_empty() or not ShopPrices.has_keys() or _swaps_scroll.visible:
		if _cost_row != null and _swaps_scroll.visible:
			_cost_row.visible = false
			_cheaper_row.visible = false
		return
	_cost_row.visible = true
	var lots: int = _stock.lots.size()
	var known: int = int(_priced["priced"]) + int(_priced["none"]) + int(_priced["cannot"])
	var words: String = "%s at BrickLink" % ShopPrices.money(float(_priced["total"]))
	if _pricing:
		words = "Pricing at BrickLink… %d of %s, %s so far" % [known, Counted.of(lots, "lot"),
			ShopPrices.money(float(_priced["total"]))]
	else:
		var notes := PackedStringArray()
		if int(_priced["unpriced"]) > 0:
			notes.append("%s not priced yet" % Counted.of(int(_priced["unpriced"]), "lot"))
		if int(_priced["none"]) > 0:
			notes.append("%s with no sales" % Counted.of(int(_priced["none"]), "lot"))
		if int(_priced["cannot"]) > 0:
			notes.append("%s BrickLink has no number for" % Counted.of(int(_priced["cannot"]), "lot"))
		words += ", %s average of six months" % ("used," if ShopPrices.condition() == "U" else "new,")
		if not notes.is_empty():
			words += " (%s)" % ", ".join(notes)
		words += ". Each sub-model and step…"
	_cost_row.text = words
	_cost_row.disabled = _pricing
	var can_cheaper: bool = not _pricing and int(_priced["priced"]) > 0 and can_swap()
	_cheaper_row.visible = can_cheaper
	_cheaper_row.text = (_cheaper_words + ". " if not _cheaper_words.is_empty() else "") + "Make it cheaper…"


## The lots not priced yet asked of BrickLink, the row counting them.
func _ask_prices() -> void:
	var prices: ShopPrices = ShopPrices.of(get_tree())
	var items: Array = []
	for lot: Inventory.Lot in _stock.lots:
		var item: Array = ShopPrices.item_of(lot, library)
		if not item.is_empty() and prices.price(str(item[0]), int(item[1])).is_empty():
			items.append(item)
	if items.is_empty():
		return
	_pricing = true
	_say_costs()
	var said: Dictionary = await prices.ask(items)
	_pricing = false
	if not is_inside_tree():
		return
	_show_prices()
	if not str(said.get("why", "")).is_empty():
		tell(str(said["why"]))
	elif int(said.get("failed", 0)) > 0:
		tell("%s could not be priced just now: BrickLink did not answer. Open the list again to ask again."
			% Counted.of(int(said["failed"]), "lot"))


## What the model costs, sub-model by sub-model and step by step, in the
## swaps' place: each sub-model with its wanted list a press away.
func show_costs() -> void:
	if _priced.is_empty() or _swapping or _filling or _pricing:
		return
	_costs_shown = true
	_listing_cheap = false
	_listing_own = false
	_table_head.visible = false
	_scroll.visible = false
	(_find.get_parent() as Control).visible = false
	_rare_row.visible = false
	_own_row.visible = false
	_cost_row.visible = false
	_cheaper_row.visible = false
	_swaps_scroll.visible = true
	_swap_bar.visible = true
	_swap_now.visible = false
	_heading.text = "%s at BrickLink, part by part" % ShopPrices.money(float(_priced["total"]))
	for child: Node in _swaps.get_children():
		_swaps.remove_child(child)
		child.queue_free()
	_costs_lists.clear()
	_swap_note.text = "Laying out the steps to price each…"
	var per_lot: Dictionary = _priced["per_lot"]
	var each: Dictionary = {}           ## lot key -> the price of one
	for lot: Inventory.Lot in _stock.lots:
		var key: String = "%s/%d" % [lot.part_id, lot.color_code]
		if float(per_lot.get(key, -1.0)) > 0.0:
			# A part's share by the bricks it is drawn as (a hose is one piece
			# of many), so the steps' costs add to the lot's.
			each[key] = float(per_lot[key]) / maxi(1, lot.bricks.size())
	# Sub-models: each brick's group, "" for the model's own.
	var groups: Dictionary = {}         ## group -> [cost, pieces, brick ids]
	var key_of: Dictionary = {}         ## brick id -> its lot key
	for lot: Inventory.Lot in _stock.lots:
		for id: int in lot.bricks:
			key_of[id] = "%s/%d" % [lot.part_id, lot.color_code]
	for id: int in key_of:
		var brick: BrickWorld.Brick = _world.get_brick(id)
		if brick == null:
			continue
		var group: String = brick.group
		var row: Array = groups.get_or_add(group, [0.0, 0, {}])
		row[0] = float(row[0]) + float(each.get(key_of[id], 0.0))
		row[1] = int(row[1]) + 1
		(row[2] as Dictionary)[id] = true
	_swaps.add_child(_costs_heading("Sub-models"))
	var names: Array = groups.keys()
	names.sort()
	for group: String in names:
		var row: Array = groups[group]
		var line: HBoxContainer = _cost_line(group if not group.is_empty() else "%s itself" % _title,
			Counted.of(int(row[1]), "piece"), float(row[0]))
		if groups.size() > 1:
			var list := Button.new()
			list.text = "Wanted list"
			list.theme_type_variation = &"QuietButton"
			list.focus_mode = Control.FOCUS_NONE
			list.tooltip_text = "This sub-model's parts as a BrickLink wanted list: copied, and BrickLink's upload page opened"
			var keep: Dictionary = row[2]
			list.pressed.connect(func() -> void:
				var skip: Dictionary = {}
				for id: int in key_of:
					if not keep.has(id):
						skip[id] = true
				shop_wanted.emit("bricklink_add", skip))
			line.add_child(list)
			_costs_lists.append(list)
		_swaps.add_child(line)
	# Steps, as the booklet lays them out (the author's where the model has them).
	var job: Working.Job = Working.begin("Pricing each step…")
	var steps: Array[Instructions.Step] = await Instructions.plan_paced(_world, library, _scenery, {}, job, true)
	job.end()
	if not _costs_shown or not _swaps_scroll.visible:
		return
	if not steps.is_empty():
		_swaps.add_child(_costs_heading("Steps"))
		var pace := FramePace.new()
		for step: Instructions.Step in steps:
			var cost: float = 0.0
			for id: int in step.brick_ids:
				cost += float(each.get(key_of.get(id, ""), 0.0))
			_swaps.add_child(_cost_line("Step %d" % step.number if step.number > 0 else "Step %d" % (step.index + 1),
				Counted.of(step.brick_ids.size(), "piece"), cost))
			if pace.due():
				await pace.next()
				if not _costs_shown or not _swaps_scroll.visible:
					return
	_swap_note.text = ("Each at BrickLink's average of six months, %s. A lot with no sales counts nothing."
		% ("used" if ShopPrices.condition() == "U" else "new"))


func _costs_heading(words: String) -> Label:
	var heading := Label.new()
	heading.text = words
	heading.theme_type_variation = &"SectionHeader"
	return heading


func _cost_line(words: String, note: String, cost: float) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.theme_type_variation = &"ButtonRow"
	var named := Label.new()
	named.text = words
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	named.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(named)
	var counted := Label.new()
	counted.text = note
	counted.theme_type_variation = &"PanelNote"
	line.add_child(counted)
	var price := Label.new()
	price.text = ShopPrices.money(cost)
	price.custom_minimum_size.x = PartsTable.PRICE
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(price)
	return line


## Make it cheaper asked by name (Find a command, Build › My collection;
## uxaudit8 #5), the list just opened: its swaps once the lots shown are
## priced, as the row's press lists them; or, where none could be priced,
## why. A minute at most for BrickLink to answer.
func cheaper_asked() -> void:
	var until: int = Time.get_ticks_msec() + 60000
	while is_inside_tree() and (_filling or _pricing) and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	if not can_swap():
		tell("Make it cheaper changes the model's parts: open the model in the studio to use it")
	elif _priced.is_empty() or int(_priced.get("priced", 0)) == 0:
		tell("Nothing could be priced at BrickLink just now, so nothing to make cheaper yet: open the list again "
			+ "to ask again")
	else:
		await show_cheaper()


## Make it cheaper: the dearest lots' cheaper swaps in the rows' place,
## worked out once their swaps are priced (CheapSwap.cheaper_of).
func show_cheaper() -> void:
	if _priced.is_empty() or not can_swap() or _swapping or _filling or _pricing:
		return
	if _finder == null:
		_finder = FindReplace.new(app)
	if _cheap == null:
		_cheap = CheapSwap.new(library, ShopPrices.of(get_tree()))
	_cheap.library = library
	_listing_cheap = true
	_listing_own = false
	_costs_shown = false
	_table_head.visible = false
	_swapping = true
	_scroll.visible = false
	(_find.get_parent() as Control).visible = false
	_rare_row.visible = false
	_own_row.visible = false
	_cost_row.visible = false
	_cheaper_row.visible = false
	_swaps_scroll.visible = true
	_swap_bar.visible = true
	_swap_now.visible = true
	_heading.text = "Make it cheaper"
	for child: Node in _swaps.get_children():
		_swaps.remove_child(child)
		child.queue_free()
	_swap_note.text = "Pricing the colours each costly lot comes in…"
	_swap_now.disabled = true
	_offering = true
	var made: Dictionary = await _cheap.cheaper_of(_stock, _priced["per_lot"], func(done: int, of: int) -> void:
		if _listing_cheap:
			_swap_note.text = "Pricing the colours each costly lot comes in… %d of %d" % [done, of])
	_cheap_lots = made["lots"]
	var pace := FramePace.new()
	for lot: RefCounted in _cheap_lots:
		if not _swaps_scroll.visible or not _listing_cheap:
			break
		_swaps.add_child(_swap_row(lot))
		if pace.due():
			await pace.next()
	_offering = false
	_swapping = false
	if not _swaps_scroll.visible or not _listing_cheap:
		return
	var most: float = _cheap.most_saving(_cheap_lots)
	_heading.text = "Make it cheaper: up to %s off %s" % [ShopPrices.money(most),
		ShopPrices.money(float(_priced["total"]))] if most > 0.0 else "Make it cheaper"
	_swap_note.text = ("The %s that cost the most, each with a colour of its finish or the plain part under its "
		+ "print that costs less at BrickLink. Only a close colour starts picked: pick any other yourself%s") % [
		Counted.of(_cheap_lots.size(), "lot"), (". " + str(made["why"])) if not str(made["why"]).is_empty() else ""]
	_say_picked()


## The picked cheaper swaps put in as one undo step, and the list taken
## again: its row says what it saved.
func use_cheaper() -> Dictionary:
	if _swapping or _cheap_lots.is_empty() or not can_swap():
		return {}
	_swapping = true
	_swap_now.disabled = true
	var saving: float = _cheap.picked_saving(_cheap_lots)
	var done: Dictionary = await _cheap.swap(_cheap_lots, _finder)
	_swapping = false
	var stayed: PackedStringArray = done["stayed"]
	if int(done["changed"]) == 0:
		said.emit("Nothing swapped" + (": " + "; ".join(stayed) if not stayed.is_empty() else ""))
		_show_rows()
		return done
	said.emit(Keymap.filled("%s — {undo|takes it back}") % (str(done["words"])
		+ ("" if stayed.is_empty() else "; stayed: " + "; ".join(stayed))))
	_cheaper_words = "Saved %s" % ShopPrices.money(saving)
	var picked_at: int = _was_at
	await fill_for(_world, library, _scenery, _title)
	_was_at = picked_at
	return done
