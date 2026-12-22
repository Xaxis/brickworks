## My collection, on screen: what the person owns, what the open model
## needs that they do not, and what they could build.
##
## Three pages behind three buttons along the top, over the model like the
## parts list (it is consulted and dismissed, and wants the room):
##
##   What I own        bring it in — a Rebrickable account, a Rebrickable
##                     CSV export, a BrickLink XML, sets typed by number,
##                     loose parts one lot at a time — and see it, with
##                     Start over
##   What do I need?   the open model's parts against the collection: what
##                     is short, by part and colour, with what could stand
##                     in (the part in a colour that is spare, two smaller
##                     parts that make the same footprint, the other
##                     moulding), each part's BrickLink page, and the
##                     shortfall as a BrickLink wanted list or a
##                     Rebrickable CSV
##   What can I build? the examples, the person's own saved models and the
##                     official LDraw set models, ranked by how much of each
##                     they own
##
## Loose parts (mybricks, APP_UX5 #2, 2026-11-06): most people own a tub
## of loose bricks, not an inventory. A lot is added in one row — a part
## found by the bin's own search (a colour's name typed with it is taken:
## "red 2x4 brick"), by Like this, or from a photo of the part (the bin's
## Brickognize, which says the colour too), or chosen in the bin itself
## while this page is open; its colour; how many; Add — and listed under
## Loose parts, each lot's count changed or the lot taken out by itself.
## What a session added over MCP (edit_collection) is listed apart, under
## who added it, with Keep them and Take back.
##
## Sets as they really are (mysets, APP_UX6 #6, 2026-11-07): Add sets takes
## a photo, and a set can be marked as having parts missing. See the block
## at the end.
##
## The sums are Collection's; the keeping is CollectionStore's, the one the
## window makes and fetches as the person signs in (Shell.collection_store),
## given to this panel as it is made. Built by Shell, which reaches the app
## the way it does for its own parts, so main.gd only has the parts list's
## new button to pass on.
class_name CollectionDialog
extends PanelContainer

const WIDE := 920.0
const TALL := 660.0
## Rows drawn on a page at most; the rest are counted.
const MOST_ROWS := 150
## Rows' skeletons while What can I build? counts: more than the page shows.
const COUNTING_ROWS := 8
const OMR_PAGE := "https://library.ldraw.org/omr/sets/"

var app: Node
var library: PartLibrary
var world: BrickWorld
var models: ModelStore
var bar: ModelBar
## The window's (Shell.collection_store), set before [method attach].
var store: CollectionStore
var rebrickable: RebrickableAccount

var _picker: TextFilePicker
var _picking: String = ""
var _page: String = "own"
var _tabs: Dictionary = {}
var _pages: Dictionary = {}
var _status: Label
var _controls: Dictionary = {}

var _summary: Label
## Build from my bricks: the bin becomes everything they own (OwnCounts).
var _build_mine: Button
var _typed: LineEdit
var _own_rows: VBoxContainer
var _rb_key: LineEdit
var _rb_token: LineEdit
var _rb_user: LineEdit
var _rb_pass: LineEdit
## Start over's question while it is up (_ask_clear); null otherwise.
var _confirm_clear: BwDialog

## The parts' pictures in the one parts table (Main's PartThumbnails), and
## where the sets' pictures are fetched from (Main's ModelLibrary; a probe's
## stand-in reads them from disk; null shows every card's placeholder).
var thumbnails: PartThumbnails
var pictures: ModelLibrary
## Every set picture asked this run, by number: a texture, or null for none.
static var _set_pictures: Dictionary = {}

var _need_heading: Label
## What is short, as a shop's list or a spreadsheet (ShopMenu).
var _need_shops: ShopMenu
var _need_rows: VBoxContainer
var _need_stock: Inventory
var _need_plan: Array = []
var _need_cover: Dictionary = {}

var _build_heading: Label
var _build_rows: VBoxContainer
var _ranked: Array = []
## What can I build? lists every real set ("sets", setsbuild) or the models
## that open here ("models": saved, examples, official LDraw models).
var _build_view: String = "sets"
var _build_view_sets: Button
var _build_view_models: Button
var _build_find: LineEdit
var _build_size: OptionButton
var _find_wait: Timer
## The real sets ranked against what they own, kept until that changes
## (its hash), the sets listed in order, and how many have rows.
var _sets_ranked: SetRanking.Ranked
var _sets_ranked_for: int = 0
var _sets_busy: bool = false
var _sets_listed := PackedInt32Array()
var _sets_shown: int = 0
var _sets_more: Button
## The ranked sets' cards (_more_sets), in What can I build?'s list.
var _build_grid: HFlowContainer
## From the page asked for to its first rows, in milliseconds; -1 before.
var _sets_first_ms: int = -1
## Rows a press adds, and the smallest sets each size choice lists.
const SETS_PAGE := 50
const SET_SIZES: Array = [[0, "Any size"], [50, "50 pieces or more"], [200, "200 pieces or more"],
	[500, "500 pieces or more"]]
## The size chosen when the panel is made: SetRanking.FEWEST, 50 pieces or
## more, as parts_list's block lists them.
const SETS_FEWEST := 1
## path -> {"modified", "needs"}, so a model is read once until it changes.
var _read: Dictionary = {}
var _busy: bool = false

signal said(text: String)


## Bring in from…'s rows (MenuRows): the Rebrickable account, the files, a
## photo; the sets saved; Start over.
var _bring: MenuRows
## The Rebrickable account's question while it is up ([method
## ask_rebrickable]): its fields, and what happens to a key under them.
var _rb_dialog: BwDialog
## The sets the add field answers, as cards (_show_matches), and its wait.
var _matches: HFlowContainer
var _match_wait: Timer
## The most cards the add field offers.
const MATCHES := 6

# The row a loose lot is added in, and what it has chosen.
var _loose_search: LineEdit
var _loose_colour: OptionButton
var _loose_count: SpinBox
var _loose_found: HFlowContainer
var _loose_picture: TextureRect
var _picture_wait: Timer
var _search_wait: Timer
## The part chosen to add, "" for none; the parts listed beside it; and how
## sure Brickognize was of each, while a photo's answer is listed.
var _loose_part: String = ""
var _loose_listed: Array[PartLibrary.PartInfo] = []
var _loose_sure: Dictionary = {}
## The colour codes the colour list holds, in its order.
var _colour_codes: Array[int] = []
var _photo: PickImage
var _brickognize: Brickognize
## The photo's question (_ask_photo) while it is up; null otherwise.
var _telling: BwDialog
var _likeness: PartLike
## Counts typed into the lots' rows, sent together a moment after the last:
## lot key -> [lot, the count its row shows as kept ({"qty"}), the count
## typed]. Sent, or dropped, before any other change is (mybricks2).
var _counts_typed: Dictionary = {}
var _count_wait: Timer
## A change at the account is being made: the next waits its turn, so each
## says what was shown after the one before it.
var _writing: bool = false
## A name -> LDraw code for every colour, as typed words say them
## (_colour_words): LDraw's, the LEGO Group's and the language's own.
var _colour_names: Dictionary = {}

## The most parts listed beside the chosen one.
const LISTED := 6


## Take the app's parts and put the panel on screen, hidden.
func attach(main: Node) -> void:
	app = main
	library = main.get("_library")
	world = DocumentManager.active_doc(main).world
	models = DocumentManager.active_doc(main).store
	bar = main.get("_bar")
	thumbnails = main.get("_thumbnails")
	if pictures == null:
		pictures = main.get("_model_library")
	rebrickable = RebrickableAccount.new()
	add_child(rebrickable)
	_picker = TextFilePicker.new()
	add_child(_picker)
	_picker.picked.connect(_on_file)
	_picker.failed.connect(func(why: String) -> void: _say(why))
	# A dialog over the model (a sheet on a phone), its title and × the
	# dialog's, Escape closing it as every panel (BwPanel, panels 12-06):
	# Escape did nothing on it, and it had a Close of its own.
	BwPanel.hold(main, "My collection", self, WIDE, TALL)
	store.changed.connect(_on_store_changed)
	# A part chosen in the bin, by its search, Like this or a photo, while
	# What I own is open, is the part the row adds, in the bin's colour.
	var bin: PartsBin = main.get("_bin")
	if bin != null:
		bin.part_chosen.connect(func(id: String) -> void:
			if visible and _page == "own":
				choose_loose(id, int(bin.get("_selected_color"))))


func _ready() -> void:
	visible = false
	_build()


## Open on one page: "own", "need" or "build".
func open(page: String = "own") -> void:
	HudFront.show_panel(self)
	_need_set = {}
	_need_real = {}
	# The loose row's colours, its swatch and name in sight before a part is
	# chosen (an empty list read as a box with no label): the bin's colour.
	if _loose_part.is_empty() and library != null:
		var bin: Variant = app.get("_bin") if app != null else null
		_fill_colours(null, int(bin.get("_selected_color")) if bin != null else 4)
	_show(page)
	# What another device or a session changed since is shown, not a copy
	# read at sign-in (mbreview finding 1).
	if store.account != null and store.account.signed_in():
		store.load_collection()


## What happens to a Rebrickable key and to what a fetch replaces, and,
## with the assistant in the window (Settings, Assistant (AI)), what it can
## do with the collection. A fetch replaces all the person's Rebrickable
## data, fetched or exported, and the loose parts brought in before
## sources were kept (mb2review findings 1 and 5). With the assistant off
## it names no assistant, not even what one added (noai_probe; mosaic3
## found it, 2026-11-08). Each a whole note, one entry for a translator.
static func _rebrickable_note() -> String:
	if ShellPrefs.assistant_shown():
		return ("Your Rebrickable key goes from here to rebrickable.com and nowhere else, and is "
			+ "not kept. What comes back replaces what came from Rebrickable before, fetched or "
			+ "exported, and the loose parts brought in before. What you count here, a BrickLink XML, "
			+ "and what an assistant added stay. Ask the assistant for \"a small house from my "
			+ "collection\" and it builds from what you own.")
	return ("Your Rebrickable key goes from here to rebrickable.com and nowhere else, and is "
		+ "not kept. What comes back replaces what came from Rebrickable before, fetched or "
		+ "exported, and the loose parts brought in before. What you count here, a BrickLink XML "
		+ "and everything else stay.")


func is_showing() -> bool:
	return visible


func close() -> void:
	visible = false
	if thumbnails != null:
		thumbnails.watch(self, [])


## Where each control is, for a browser test to press it as a person does:
## its close the dialog's ×.
func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	var held: BwPanel = BwPanel.of(self)
	if held != null:
		_controls["collection_done"] = held.dialog.close_button()
	return _controls


func _on_store_changed() -> void:
	_read.clear()
	if visible:
		_show(_page)
	_tell_page()


# --- building the panel -------------------------------------------------

func _build() -> void:
	# A dialog's body (BwPanel): its title and its × are the dialog's.
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	add_child(column)

	# Its three pages as chips, the one shown on, as the parts browser's are.
	var header := HBoxContainer.new()
	header.theme_type_variation = &"ButtonRow"
	column.add_child(header)
	for page: Array in [["own", "What I own"], ["need", "What do I need?"],
			["build", "What can I build?"]]:
		var tab := Button.new()
		tab.text = page[1]
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.theme_type_variation = &"Chip"
		var named: String = page[0]
		tab.pressed.connect(func() -> void: _show(named))
		header.add_child(tab)
		_tabs[named] = tab
		_controls["collection_tab_" + named] = tab

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_status.modulate = Color(1, 1, 1, 0.7)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)

	var stack := Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(stack)
	_pages["own"] = _own_page()
	_pages["need"] = _need_page()
	_pages["build"] = _build_page()
	_pages["set"] = _set_page()
	_pages["places"] = _places_page()
	for page: String in _pages:
		var holder: Control = _pages[page]
		# Each page in a scroll of its own, which scrolls only when the page
		# is taller than the room (_fit_pages): on a phone What I own's
		# buttons and fields ran under the screen once Save sets as CSV
		# and XML took their row, and left its list no room at all
		# (keptbuilt, dialogs at 390 x 844).
		var whole := ScrollContainer.new()
		whole.name = "Whole_" + page
		whole.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		whole.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
		whole.add_child(holder)
		stack.add_child(whole)
		whole.resized.connect(_fit_pages_later)
		holder.minimum_size_changed.connect(_fit_pages_later)


## Start over…: asked first, as it cannot be undone (the danger role, the
## keys on Cancel).
func _ask_clear() -> void:
	if _confirm_clear != null:
		return
	_confirm_clear = BwDialog.create(self, "Start over",
		"Forget every set and part in your collection, and where each is kept? This cannot be undone.",
		"Forget it all", "Cancel")
	_confirm_clear.danger = true
	var said: BwDialog.Result = await _confirm_clear.ask()
	_confirm_clear = null
	if said == BwDialog.Result.PRIMARY:
		_on_clear()


func _own_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)

	# What they own, and the bin made of it all (From my bricks, OwnCounts).
	# Flowing: on a phone's sheet its two buttons go under the words rather
	# than past the sheet's edge (they did, before and after uxfixJ's cards).
	var summary := HFlowContainer.new()
	summary.theme_type_variation = &"ButtonFlow"
	page.add_child(summary)
	_summary = Label.new()
	_summary.add_theme_font_size_override("font_size", 13)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.custom_minimum_size.x = 240.0
	summary.add_child(_summary)
	_build_mine = _small(_button(summary, "Build from my bricks",
		_build_from.bind(PackedStringArray([OwnCounts.WORD])), "collection_build_mine",
		"The bin becomes every part you own, your sets' and your loose parts, each counting how "
		+ "many are left as you build. " + OwnCounts.BUILT_WORDS))
	_build_mine.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_build_mine.visible = false
	# partplaces: where each part and colour is kept, a page of its own.
	_places_open = _small(_button(summary, "Where it's kept…", open_places, "collection_places",
		"Where you keep each part and colour: a drawer, a box, a tray. The parts list sorts by it, and the "
		+ "booklet's parts boxes say it"))
	_places_open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_places_open.visible = false

	# One field to add a set, as Brickset's "I have it" (uxaudit5 item 6):
	# its number or its name, the sets it answers offered as cards under it,
	# each with I have it; Enter or I have it with numbers typed adds those.
	# Flowing: on a phone's sheet I have it and Bring in from… go under the
	# field rather than past the sheet's edge.
	var typed: Container = _form_row(page)
	_typed = LineEdit.new()
	_typed.placeholder_text = "Add a set: its number or name, like 10237 or Tower of Orthanc"
	_typed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_typed.custom_minimum_size.x = 0.0 if typed is VBoxContainer else 240.0
	_typed.clear_button_enabled = true
	_typed.text_submitted.connect(func(_t: String) -> void: _add_typed())
	_typed.text_changed.connect(func(_t: String) -> void: _match_wait.start())
	typed.add_child(_typed)
	_controls["collection_sets"] = _typed
	_button(typed, "I have it", _add_typed, "collection_add_sets",
		"Add the set typed, or the first one found, to what you own: one copy a press")
	# Every way in from somewhere else behind one menu, and the sets out
	# again and Start over after them: four file buttons, a row of four
	# Rebrickable fields and a paragraph of fine print before.
	var bring: Button = _button(typed, "Bring in from…", func() -> void: pass, "collection_bring_in",
		"Your Rebrickable account, an export from Rebrickable or BrickLink, or a photo of a set")
	bring.icon = get_theme_icon(&"arrow", &"OptionButton")
	bring.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bring = MenuRows.new()
	bring.add_child(_bring)
	bring.pressed.connect(func() -> void: _bring.open_at(bring, "Bring in from"))
	_controls["collection_rb_open"] = _bring.row("Rebrickable account…",
		"Read your sets and parts lists from your Rebrickable account", ask_rebrickable)
	# Straight from the press into the chooser: see TextFilePicker.
	_controls["collection_csv"] = _bring.row("Rebrickable export (.csv)…",
		"A sets list or a parts list exported from Rebrickable (My LEGO®, Export)", func() -> void:
			_picking = "rebrickable_csv"
			_picker.ask(".csv,.txt"))
	_controls["collection_xml"] = _bring.row("BrickLink XML (.xml)…",
		"A BrickLink wanted list or inventory, as XML", func() -> void:
			_picking = "bricklink_xml"
			_picker.ask(".xml,.txt"))
	_controls["collection_sets_photo"] = _bring.row("Photo of a set…",
		"Find the set from a photo of its box, its booklet's cover or a minifigure", ask_set_photo)
	_bring.rule()
	# keptbuilt: the sets out again, each set's copies kept built with them.
	_controls["collection_save_csv"] = _bring.row("Save my sets (.csv)",
		"Your sets as a Rebrickable sets list, its Built column the copies you keep built. Read back here, it adds "
		+ "to what is there: to restore your collection, read it into an empty one (Start over first)",
		save_sets.bind("csv"))
	_controls["collection_save_xml"] = _bring.row("Save my sets (.xml)",
		"Your sets as a BrickLink XML, the copies you keep built marked Built in their remarks. It does not say "
		+ "which sets' spare parts you kept, as the CSV's Includes Spares does. Read back here, it adds to what is there: "
		+ "to restore your collection, read it into an empty one (Start over first)", save_sets.bind("xml"))
	_bring.rule()
	_controls["collection_clear"] = _bring.row("Start over…",
		"Forget every set and part in your collection, and where each is kept", _ask_clear)
	_match_wait = Timer.new()
	_match_wait.one_shot = true
	_match_wait.wait_time = 0.25
	_match_wait.timeout.connect(_show_matches)
	add_child(_match_wait)
	# The sets the field answers, as cards, hidden while it answers none.
	_matches = HFlowContainer.new()
	_matches.name = "SetMatches"
	_matches.theme_type_variation = &"ButtonFlow"
	_matches.visible = false
	page.add_child(_matches)
	_set_found_row(page)

	_loose_row(page)
	_own_rows = _scrolled(page)
	return page


## The row a loose lot is added in: a part (searched for, from a photo, or
## like the one chosen), its colour, how many, Add; and under it, the part
## chosen and the others found.
func _loose_row(page: Container) -> void:
	# Flowing, as the add field's row; on a phone's sheet one to a line, Add
	# at its foot (_form_row).
	var row: Container = _form_row(page)
	var stacked: bool = row is VBoxContainer
	# Its own width: a clipped label beside a field that fills the row had
	# none, and the row went unnamed.
	# Over its fields on a phone's sheet, in full ink as a heading.
	var named: Label = _label("Loose parts", 12, 1.0 if stacked else 0.75)
	named.clip_text = false
	row.add_child(named)
	_loose_search = LineEdit.new()
	_loose_search.placeholder_text = "A part: its number or words, like red 2x4 brick"
	_loose_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loose_search.custom_minimum_size.x = 0.0 if stacked else 200.0
	_loose_search.add_theme_font_size_override("font_size", 12)
	_loose_search.clear_button_enabled = true
	_loose_search.text_submitted.connect(func(text: String) -> void:
		_search_wait.stop()
		search_loose(text)
		if not _loose_part.is_empty():
			_loose_count.get_line_edit().grab_focus()
			_loose_count.get_line_edit().select_all())
	_loose_search.text_changed.connect(func(_text: String) -> void: _search_wait.start())
	row.add_child(_loose_search)
	_controls["collection_loose_search"] = _loose_search
	_search_wait = Timer.new()
	_search_wait.one_shot = true
	_search_wait.wait_time = 0.3
	_search_wait.timeout.connect(func() -> void: search_loose(_loose_search.text))
	add_child(_search_wait)
	_button(row, "Photo…", _ask_photo, "collection_loose_photo",
		"Find the part from a photo of it, as the parts browser's camera does")
	_button(row, "Like this", like_loose, "collection_loose_like",
		"Parts like the one chosen: its other sizes and kinds")
	_loose_colour = OptionButton.new()
	# Its rows' pictures the colours as they are (ColourFace.MARK): a plain
	# drop-down tinted "Red"'s chip near black in the light theme.
	_loose_colour.theme_type_variation = &"ColourOption"
	_loose_colour.add_theme_font_size_override("font_size", 12)
	_loose_colour.custom_minimum_size = Vector2(0 if stacked else 170, 0)
	_loose_colour.fit_to_longest_item = false
	_loose_colour.clip_text = true
	_loose_colour.tooltip_text = "Its colour: the colours the part was made in first"
	# Until a part is found it has no colours to give: it says what it is for
	# and waits, off. Empty and on, it was a blank box only its faint edge
	# showed, opening onto nothing (contrast2: 1.2:1).
	_loose_colour.text = "Colour"
	_loose_colour.disabled = true
	_loose_colour.item_selected.connect(func(_at: int) -> void: _show_chosen())
	row.add_child(_loose_colour)
	_controls["collection_loose_colour"] = _loose_colour
	_loose_count = SpinBox.new()
	_loose_count.min_value = 1
	_loose_count.max_value = 100000
	_loose_count.step = 1
	_loose_count.value = 1
	_loose_count.select_all_on_focus = true
	_loose_count.custom_minimum_size = Vector2(0 if stacked else 76, 0)
	_loose_count.tooltip_text = "How many"
	# The design system's count (BwField's): its arrows inside its box. A
	# plain SpinBox's floated outside it, past the field's edge.
	_loose_count.theme_type_variation = &"FieldSpin"
	_loose_count.get_line_edit().theme_type_variation = &"FieldSpinText"
	_loose_count.get_line_edit().add_theme_font_size_override("font_size", 12)
	_loose_count.get_line_edit().text_submitted.connect(func(text: String) -> void:
		if text.strip_edges().is_valid_int():
			_loose_count.value = clampi(int(text), 1, 100000)
		add_loose())
	row.add_child(_loose_count)
	_controls["collection_loose_count"] = _loose_count
	_button(row, "Add", add_loose, "collection_loose_add",
		"Add these to your loose parts, kept with your account")

	# Flowing, so the parts found go onto a second line rather than widen
	# the page: in one row, six of them pushed Add, Add sets and every
	# Remove past the dialog's edge at 1280 x 720.
	_loose_found = HFlowContainer.new()
	_loose_found.add_theme_constant_override("h_separation", 4)
	_loose_found.add_theme_constant_override("v_separation", 4)
	_loose_found.custom_minimum_size = Vector2(0, 30)
	page.add_child(_loose_found)
	_picture_wait = Timer.new()
	_picture_wait.wait_time = 0.25
	_picture_wait.timeout.connect(_show_picture)
	add_child(_picture_wait)
	_count_wait = Timer.new()
	_count_wait.one_shot = true
	_count_wait.wait_time = 0.6
	_count_wait.timeout.connect(_send_counts)
	add_child(_count_wait)
	_show_chosen()


func _need_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	_need_for_row(page)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	page.add_child(top)
	_need_heading = Label.new()
	_need_heading.add_theme_font_size_override("font_size", 13)
	_need_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_need_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_need_heading)
	# What is short, as the parts list's own Buy or export takes the model's
	# parts: the same menu, in File › Export's words (ShopMenu).
	_need_shops = ShopMenu.made(["csv", "bricklink", "rebrickable", "pickabrick"], "collection",
		"collection_export_")
	_need_shops.chosen.connect(_export)
	top.add_child(_need_shops)
	_controls["collection_export"] = _need_shops
	_controls.merge(_need_shops.named)
	# The one parts table (PartsTable): Count is what it needs, Short of
	# how many of those are short.
	var head: HBoxContainer = PartsTable.head(true)
	page.add_child(head)
	_controls["collection_need_head"] = head
	_need_rows = _scrolled(page)
	PartsTable.follow_scroll(head, _need_rows.get_parent() as ScrollContainer)
	return page


func _build_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	var views := HBoxContainer.new()
	views.add_theme_constant_override("separation", 8)
	page.add_child(views)
	_build_view_sets = _button(views, "Real sets", _view_build.bind("sets"), "collection_build_sets",
		"Every LEGO® set Rebrickable lists, the most of each you own first")
	_build_view_models = _button(views, "Models", _view_build.bind("models"), "collection_build_models",
		"Your saved models, the examples and the official LDraw models of real sets, the most of each you own first")
	for toggle: Button in [_build_view_sets, _build_view_models]:
		toggle.toggle_mode = true
		toggle.focus_mode = Control.FOCUS_NONE
	_build_find = LineEdit.new()
	_build_find.placeholder_text = "Find a set: its number or name"
	_build_find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_find.add_theme_font_size_override("font_size", 12)
	_build_find.clear_button_enabled = true
	views.add_child(_build_find)
	_controls["collection_build_find"] = _build_find
	_find_wait = Timer.new()
	_find_wait.one_shot = true
	_find_wait.wait_time = 0.3
	_find_wait.timeout.connect(_list_sets)
	page.add_child(_find_wait)
	_build_find.text_changed.connect(func(_t: String) -> void: _find_wait.start())
	_build_size = OptionButton.new()
	_build_size.add_theme_font_size_override("font_size", 12)
	_build_size.tooltip_text = "List only sets of this many pieces or more"
	for choice: Array in SET_SIZES:
		_build_size.add_item(str(choice[1]))
	_build_size.select(SETS_FEWEST)
	_build_size.item_selected.connect(func(_at: int) -> void: _list_sets())
	views.add_child(_build_size)
	_controls["collection_build_size"] = _build_size
	_build_heading = Label.new()
	_build_heading.add_theme_font_size_override("font_size", 13)
	_build_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_build_heading)
	_build_rows = _scrolled(page)
	return page


## The least height a page's list is to have: a page whose own controls
## leave it less scrolls whole instead, its list laid out in full in it.
const LIST_LEAST := 150.0

var _fitting: bool = false


func _fit_pages_later() -> void:
	if not _fitting:
		_fitting = true
		_fit_pages.call_deferred()


## Each page shown either still, its list scrolling alone (the desktop's
## and a tablet's, where the controls leave the list room), or scrolled
## whole with its list at full length (a phone's, where they did not: the
## list had no height, and What I own's last line ran under the screen). A
## list in a page that scrolls would have no height of its own, so it
## stops scrolling and the page does. Decided by the controls' height
## alone, which the list's mode does not change, so it settles at once.
func _fit_pages() -> void:
	_fitting = false
	for name: String in _pages:
		var page: Control = _pages[name]
		var whole := page.get_parent() as ScrollContainer
		if whole == null or not whole.is_visible_in_tree() or whole.size.y <= 0.0:
			continue
		var lists: Array[ScrollContainer] = []
		var listed: float = 0.0
		for child: Node in page.get_children():
			var list := child as ScrollContainer
			if list != null and list.visible:
				lists.append(list)
				listed += list.get_combined_minimum_size().y
		var controls: float = page.get_combined_minimum_size().y - listed
		var still: bool = controls + LIST_LEAST * lists.size() <= whole.size.y
		var mode := ScrollContainer.SCROLL_MODE_AUTO if still else ScrollContainer.SCROLL_MODE_DISABLED
		for list: ScrollContainer in lists:
			if list.vertical_scroll_mode != mode:
				list.vertical_scroll_mode = mode


## Whether [param page] ("own", "need", "build", "set") scrolls whole, its
## list at full length in it, rather than its list alone.
func page_scrolls_whole(page: String) -> bool:
	for child: Node in (_pages[page] as Node).get_children():
		if child is ScrollContainer:
			return (child as ScrollContainer).vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
	return false


func _scrolled(into: Control) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	into.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	scroll.add_child(rows)
	return rows


func _button(row: Container, text: String, action: Callable, named: String = "",
		tip: String = "") -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	# Its own height on the size scale, in the middle of its row: beside a
	# heading of two lines it was stretched to 35 (lookrules_probe).
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	row.add_child(button)
	if not named.is_empty():
		_controls[named] = button
	return button


## A row of [param page]'s fields and buttons: flowing at a desk; on a
## phone's sheet one to a line, each the sheet's width, its primary (Add, I
## have it) after its field, as the design system's sheet stacks its answers
## (uxaudit10 #10: the desk's row wrapped where it fell, "Bring in from…"
## alone on a line and Add small at the left).
func _form_row(page: Container) -> Container:
	var row: Container
	if Phone.on() and not Phone.wide():
		row = VBoxContainer.new()
		row.theme_type_variation = &"ButtonStack"
	else:
		row = HFlowContainer.new()
		row.theme_type_variation = &"ButtonFlow"
	page.add_child(row)
	return row


func _field(row: Container, hint: String, secret: bool, named: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.secret = secret
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", 12)
	# As wide as its hint, so a row of them too wide for a phone is let
	# flow onto two lines (TouchSizing._flow_rows), not squeezed till each
	# says half its name: "Rebrickable", "and passwor" at 430 (11-10).
	var font: Font = field.get_theme_font("font")
	if font != null:
		field.custom_minimum_size.x = ceilf(font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 16.0
	row.add_child(field)
	_controls[named] = field
	return field


func _label(text: String, size: int = 12, fade: float = 1.0, wide: float = 0.0) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.modulate = Color(1, 1, 1, fade)
	label.clip_text = true
	if wide > 0.0:
		label.custom_minimum_size = Vector2(wide, 0)
	return label


func _swatch(code: int) -> Panel:
	var swatch := Panel.new()
	swatch.custom_minimum_size = Vector2(15, 15)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	var colour: PartLibrary.BrickColor = library.color(code)
	style.bg_color = colour.shown if colour != null else Color.MAGENTA
	style.set_corner_radius_all(3)
	style.set_border_width_all(1)
	style.border_color = Color(1, 1, 1, 0.3)
	if colour != null and colour.is_transparent():
		style.set_border_width_all(2)
		style.border_color = Color(colour.rgb, 1.0).darkened(0.4)
	swatch.add_theme_stylebox_override("panel", style)
	return swatch


func _clear_rows(rows: Container) -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()


## While every set or model is counted: the heading's two lines and the
## rows' places as skeletons (docs/APP_DESIGN_SYSTEM.md "Loading"), each a
## row's share, its two lines and its button; never "Counting…" over an
## empty list.
func _counting() -> void:
	_clear_rows(_build_rows)
	BwSkeleton.on_lines(_build_heading, [0.94, 0.58])
	for _n: int in COUNTING_ROWS:
		var row := HBoxContainer.new()
		row.name = "RowWaiting"
		row.theme_type_variation = &"ButtonRow"
		row.add_child(BwSkeleton.on_line(_label(" ", 15, 1.0, 54.0), 0.8))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(BwSkeleton.on_line(_label(" ", 13), 0.62))
		words.add_child(BwSkeleton.on_line(_label(" ", 11), 0.42))
		row.add_child(words)
		var button := BwSkeleton.block(112.0, 28.0)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(button)
		_build_rows.add_child(row)


## What can I build?'s heading says [param words], its bones gone.
func _heading(words: String) -> void:
	BwSkeleton.clear(_build_heading)
	_build_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_heading.text = words


func _say(text: String) -> void:
	_status.text = text
	said.emit(text)
	_tell_page()


# --- the pages ----------------------------------------------------------

func _show(page: String) -> void:
	_page = page
	for name: String in _pages:
		var holder: Control = _pages[name]
		holder.visible = name == page
		# The page's scroll with it: a hidden page's, laid over the page
		# shown, would take its presses.
		(holder.get_parent() as Control).visible = name == page
	_fit_pages_later()
	# A set's missing parts are a page of What I own's, with no tab.
	for name: String in _tabs:
		(_tabs[name] as Button).button_pressed = name == page or (page in ["set", "places"] and name == "own")
	match page:
		"own":
			_fill_own()
		"need":
			_fill_need()
		"build":
			_fill_build()
		"set":
			_fill_set()
		"places":
			_fill_places()
	# The parts' pictures of the page shown, once its rows are drawn.
	_watch_pictures.call_deferred(_pages[page])
	_tell_page()


func _fill_own() -> void:
	var mine: Collection = store.collection
	var sets: int = 0
	for entry: Dictionary in mine.sets:
		if not Collection.is_fig(entry):
			sets += int(entry["qty"])
	if mine.is_empty():
		_summary.text = ("Nothing here yet. Add a set by its number or name, or bring in what you own "
			+ "from Rebrickable, BrickLink or a photo.")
	elif _built_pieces() == 0:
		# One sentence for each count of pieces, the sets and the loose pieces
		# each a count of its own in its place (Counted).
		var kept_where: String = " (the copy on this device)" if store.offline else ", kept with your account"
		_summary.text = Language.count(store.pieces_on_hand(), "%s and %s — %s piece in all" + kept_where,
			"%s and %s — %s pieces in all" + kept_where) % [Counted.of(sets, "set"),
			Counted.grouped(mine.loose_pieces(), "loose piece", "loose pieces"), _comma(store.pieces_on_hand())]
	else:
		# keptbuilt: what stands built is not counted as there to build with.
		var kept: Dictionary = mine.kept_built(store.records)
		var copies: int = 0
		for number: String in kept:
			copies += int(kept[number]["built"])
		var kept_where: String = " (the copy on this device)" if store.offline else ", kept with your account"
		_summary.text = Language.count(store.pieces_on_hand(),
			"%s and %s — %s piece to build with, %s more in %s kept built" + kept_where,
			"%s and %s — %s pieces to build with, %s more in %s kept built" + kept_where) % [
			Counted.of(sets, "set"), Counted.grouped(mine.loose_pieces(), "loose piece", "loose pieces"),
			_comma(store.pieces_on_hand()), _comma(_built_pieces()), Counted.of(copies, "set")]
	_build_mine.visible = store.pieces_on_hand() > 0
	_places_open.visible = not mine.is_empty()
	_clear_rows(_own_rows)
	_controls.erase("collection_build_first")
	_controls.erase("collection_mark_first")
	for named: Variant in _controls.keys():
		if str(named).begins_with("collection_built_") or str(named).begins_with("collection_more_"):
			_controls.erase(named)
	_closest_rows()
	# The sets as cards (uxaudit5 item 6; Brickset's collection): the set's
	# picture, its name, number, pieces and year, how many are owned with a
	# press to add a copy, and what each copy can be marked as. Each set's
	# Built mark goes on its first card, every copy together.
	var marked_built: Dictionary = {}
	var grid: HFlowContainer = null
	if sets > 0:
		# As many as there are cards; the copies are each card's own count.
		var kinds: int = mine.sets.filter(func(entry: Dictionary) -> bool: return not Collection.is_fig(entry)).size()
		_own_rows.add_child(_section("Sets", Counted.of(kinds, "set")))
		grid = _card_grid()
		_own_rows.add_child(grid)
	for entry: Dictionary in mine.sets:
		if Collection.is_fig(entry):
			continue
		var number: String = str(entry["set"])
		var record: Dictionary = store.records.get(number, {})
		var pieces: int = 0
		for lot: Variant in record.get("p", []):
			pieces += int((lot as Array)[2])
		var note := PackedStringArray([number])
		if pieces > 0:
			note.append(Counted.of(pieces, "piece"))
		if record.has("y"):
			note.append(str(int(record["y"])))
		var from: String = _from_words(str(entry.get("src", ""))).trim_prefix(" · ")
		if not from.is_empty():
			note.append(from)
		var card: PanelContainer = _set_card_shell(number, str(record.get("n", "")) if not record.is_empty()
			else "No inventory known for this set", " · ".join(note))
		card.set_meta("entry", entry)
		var column: VBoxContainer = card.get_child(0)
		# How many: the count, and a press to add a copy.
		var owned := HBoxContainer.new()
		owned.theme_type_variation = &"ButtonRow"
		column.add_child(owned)
		var counted := Label.new()
		counted.name = "Owned"
		counted.text = Counted.of(int(entry["qty"]), "copy", "copies")
		counted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		owned.add_child(counted)
		var more: Button = _button(owned, "+", func() -> void:
			await add_sets(number)
			_say("Added another %s" % number), "", "Add a copy of %s" % number)
		more.name = "AddCopy"
		more.theme_type_variation = &"StepperButton"
		# What a copy can be marked as, and done with, in one menu on the
		# card (•••): four buttons on every card were a form again.
		var opens := Button.new()
		opens.name = "More"
		opens.text = "•••"
		opens.theme_type_variation = &"StepperButton"
		opens.tooltip_text = "Built, missing parts, build from it, remove"
		opens.focus_mode = Control.FOCUS_NONE
		owned.add_child(opens)
		var acts := MenuRows.new()
		opens.add_child(acts)
		var title: String = str(record.get("n", number))
		opens.pressed.connect(func() -> void: acts.open_at(opens, title))
		_controls["collection_more_" + number] = opens
		if not marked_built.has(number):
			marked_built[number] = true
			_built_mark(acts, number)
		_set_row_marks(acts, entry, pieces)
		if pieces > 0:
			var copies := PackedStringArray()
			for _copy: int in int(entry["qty"]):
				copies.append(number)
			var build: Button = _small(_button(acts, "Build from it", _build_from.bind(copies), "",
				"The bin becomes this set's parts, each counting how many are left as you build"))
			if not _controls.has("collection_build_first"):
				_controls["collection_build_first"] = build
		_small(_button(acts, "Remove", _remove_set.bind(entry), "", "Take this set out of your collection"))
		_as_menu_rows(acts)
		grid.add_child(card)
	_fig_rows(mine)
	# What a session added first, apart, to be looked over: kept as the
	# person's own, or taken back, all at once.
	var added: Array = mine.added_lots()
	_controls.erase("collection_take_back")
	_controls.erase("collection_keep_added")
	if not added.is_empty():
		var pieces: int = 0
		var who: Dictionary = {}
		for lot: Dictionary in added:
			pieces += int(lot["qty"])
			who[str(lot["by"])] = true
		var named: String = str(who.keys()[0]) if who.size() == 1 else "your assistants"
		# With the assistant off, who added them goes unnamed: "Claude" is
		# the one who adds them (noai_probe).
		var shown: bool = ShellPrefs.assistant_shown()
		var heading := HBoxContainer.new()
		heading.add_theme_constant_override("separation", 8)
		var counted: Array = [Counted.of(added.size(), "lot"), Counted.of(pieces, "piece")]
		var said: Label = _label("Added by %s — %s, %s: look them over" % ([named] + counted) if shown
			else "Not added by you — %s, %s: look them over" % counted, 12, 0.85)
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		said.add_theme_color_override("font_color", Look.ACCENT)
		heading.add_child(said)
		_small(_button(heading, "Keep them", _keep_added, "collection_keep_added",
			"Keep these as your own loose parts"))
		_small(_button(heading, "Take back what %s added" % named if shown else "Take back what was added", _take_back,
			"collection_take_back", "Take out exactly the lots listed here; nothing of yours"))
		_own_rows.add_child(heading)
		for lot: Dictionary in added.slice(0, MOST_ROWS):
			_own_rows.add_child(_lot_row(lot))
	# The person's own, under where each came from: what they counted here
	# first, then each import's (a Rebrickable fetch replaces only its own).
	# In the one parts table (PartsTable), under one head.
	var shown: int = 0
	var headed: bool = false
	for from: String in Collection.SOURCES:
		var loose: Array = mine.own_lots(from)
		if loose.is_empty():
			continue
		if not headed:
			headed = true
			_own_rows.add_child(_section("Loose parts", Counted.grouped(mine.loose_pieces(), "piece", "pieces")))
			_own_rows.add_child(PartsTable.head(false))
		var source := Label.new()
		source.theme_type_variation = &"PanelNote"
		source.text = "%s — %s" % [Collection.SOURCES[from], Counted.of(loose.size(), "lot")]
		_own_rows.add_child(source)
		for n: int in loose.size():
			if shown >= MOST_ROWS:
				_own_rows.add_child(_label("…and %d more lots" % (loose.size() - n), 12, 0.5))
				break
			shown += 1
			_own_rows.add_child(_lot_row(loose[n]))
	_watch_pictures(_own_rows)


## The parts' pictures in [param rows] asked for (PartThumbnails), the
## panel's whole list at once: it draws at most MOST_ROWS of them.
func _watch_pictures(rows: Node) -> void:
	if thumbnails != null:
		thumbnails.watch(self, PartsTable.tiles(rows))


## A part's row in the one parts table (PartsTable), as the parts list draws
## it: its picture, [param count], its name, number and colour, and [param
## short] under Short of when it is not null.
func _part_row(part: String, colour: int, count: String, short: Variant = null) -> HBoxContainer:
	return PartsTable.row(part, colour, count, library, thumbnails, short)


## A row's count put in place as [param box] (a SpinBox to change it), in
## the Count column, the box itself the row's "Count" (CollectionDialog
## .count_of reads it).
static func _count_box(row: HBoxContainer, box: SpinBox) -> void:
	var counted: Control = row.get_child(1)
	row.remove_child(counted)
	counted.queue_free()
	box.name = "Count"
	box.custom_minimum_size.x = maxf(box.custom_minimum_size.x, PartsTable.COUNT + 24.0)
	row.add_child(box)
	row.move_child(box, 1)


## The SpinBox a lot's or a set lot's row is counted in, for a probe to set
## as a person does.
static func count_of(row: Control) -> SpinBox:
	# Found inside it, not as its own child: a phone's sheet lets a row too
	# wide for it flow, its children moved into a flow inside it (TouchSizing,
	# reds6).
	return row.find_child("Count", true, false) as SpinBox


## A loose lot on What I own: how many (changed in place), its part and
## colour, and Remove.
func _lot_row(lot: Dictionary) -> HBoxContainer:
	var row: HBoxContainer = _part_row(str(lot["part"]), int(lot["colour"]), "")
	var count := SpinBox.new()
	count.min_value = 1
	count.max_value = 100000
	count.step = 1
	count.value = int(lot["qty"])
	count.select_all_on_focus = true
	count.tooltip_text = "How many you have; changed here, kept with your account"
	# The count this row shows as kept: what a change typed here says it saw.
	var kept: Dictionary = {"qty": int(lot["qty"])}
	count.value_changed.connect(func(value: float) -> void: _count_typed(lot, kept, int(value)))
	_count_box(row, count)
	row.set_meta("lot", lot)
	var drop := Button.new()
	drop.text = "Remove"
	drop.tooltip_text = "Take this lot out of your collection"
	drop.theme_type_variation = &"QuietButton"
	drop.pressed.connect(func() -> void: remove_lot(lot, kept))
	row.add_child(drop)
	return row


## The lots' rows on What I own, in order, each with its lot (meta "lot").
func lot_rows() -> Array[HBoxContainer]:
	var out: Array[HBoxContainer] = []
	for child: Node in _own_rows.get_children():
		if child is HBoxContainer and (child as HBoxContainer).has_meta("lot"):
			out.append(child)
	return out


func _fill_need() -> void:
	_clear_rows(_need_rows)
	if _fill_need_for_set() or _fill_need_for_real():
		return
	_need_stock = Inventory.of(world, library, models.scenery)
	if _need_stock.pieces == 0:
		_need_heading.text = "There is nothing on the baseplate yet to check against your collection."
		_need_plan = []
		_need_cover = {}
		return
	var needs: Dictionary = Collection.needs_of(_need_stock, library)
	_need_cover = Collection.coverage(needs, store.on_hand)
	_need_plan = Collection.plan(needs, store.on_hand, library)
	var short: int = 0
	var left: int = 0
	for row: Dictionary in _need_plan:
		short += int(row["short"])
		left += int(row["left"])
	var title: String = bar.model_name() if bar != null else "This model"
	if store.collection.is_empty():
		# A model's need in parts, as the status line and the Parts list count
		# it ("797 parts"); a set's own size stays in pieces (uxaudit7).
		_need_heading.text = ("%s needs %s parts. Your collection is empty, so all of it is short — "
			+ "add what you own on the first page.") % [title, _comma(int(_need_cover["pieces"]))]
	elif short == 0:
		_need_heading.text = "%s: you own all %s parts it needs." % [title,
			_comma(int(_need_cover["pieces"]))]
	else:
		_need_heading.text = ("%s: %s parts — you own %s (%d%%). Short: %s parts in %d lots%s.") % [
			title, _comma(int(_need_cover["pieces"])), _comma(int(_need_cover["owned"])),
			roundi(100.0 * float(_need_cover["exact"])), _comma(short), _need_plan.size(),
			"" if left == short else ", %s once what could stand in is used" % _comma(left)]
	var shown: int = 0
	for row: Dictionary in _need_plan:
		if shown >= MOST_ROWS:
			_need_rows.add_child(_label("…and %d more lots" % (_need_plan.size() - shown), 12, 0.5))
			break
		shown += 1
		_need_rows.add_child(_need_row(row))


func _need_row(row: Dictionary) -> Control:
	var block := VBoxContainer.new()
	block.theme_type_variation = &"FieldColumn"
	# How many the model needs, and how many of them are short: the one
	# parts table's Count and Short of. A part's BrickLink page is where Buy
	# or export's wanted list goes; a link on every row was 23 blue words.
	var line: HBoxContainer = _part_row(str(row["part"]), int(row["colour"]), str(int(row["need"])),
		int(row["short"]))
	block.add_child(line)
	var could := PackedStringArray()
	for swap: Dictionary in row["swaps"]:
		could.append("%d in %s" % [int(swap["qty"]), _colour(int(swap["colour"]))])
	for combo: Dictionary in row["combos"]:
		var pieces := PackedStringArray()
		for piece: Array in combo["parts"]:
			var info: PartLibrary.PartInfo = library.parts.get(str(piece[0]))
			pieces.append("%s%s" % ["%d × " % int(piece[1]) if int(piece[1]) > 1 else "",
				PartWords.english(info.name) if info != null else str(piece[0])])
		could.append("%d made of %s" % [int(combo["qty"]), " + ".join(pieces)])
	var said: String = ""
	if not could.is_empty():
		said = "could stand in: " + "; ".join(could)
	if not (row["moulds"] as Array).is_empty():
		var other := PackedStringArray()
		for mould: Array in row["moulds"]:
			other.append("%d as %s" % [int(mould[1]), Collection.part_of(str(mould[0]))])
		said += ("; " if not said.is_empty() else "") + "counted as had: " + ", ".join(other)
	if int(row["left"]) > 0 and int(row["left"]) < int(row["short"]):
		said += " — still %d to find" % int(row["left"])
	if not said.is_empty():
		# Under the row, from the name's column on, in the note's ink.
		var under := MarginContainer.new()
		under.add_theme_constant_override("margin_left", int(PartsTable.PICTURE + PartsTable.COUNT) + 16)
		var note := Label.new()
		note.theme_type_variation = &"PanelNote"
		note.text = said.left(1).to_upper() + said.substr(1)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		under.add_child(note)
		block.add_child(under)
	return block


func _export(shop: String) -> void:
	if _need_stock == null or _need_plan.is_empty():
		_say("Nothing is short, so there is nothing to order")
		return
	var short: Inventory = Collection.shortfall_stock(_need_stock, _need_plan, library)
	var made: Dictionary
	var line: String
	if shop == "csv":
		line = await Download.save(short.to_csv(), SubmodelFile.titled(_need_name(), "_wanted.csv"), "text/csv")
		if not line.is_empty():
			_say("%s: %d parts in %d lots" % [line.get_slice(" —", 0), short.pieces, short.lots.size()])
		return
	if shop == "pickabrick":
		var exports: Variant = app.get("_exports") if app != null else null
		if exports != null:
			line = await exports.stock_list("pickabrick", short, _need_name() + "_wanted", true)
			if not line.is_empty():
				_say(line)
		return
	if shop == "bricklink":
		made = ShopLists.bricklink_xml(short, library)
		line = await Download.save(str(made["text"]), SubmodelFile.titled(_need_name(), "_wanted.xml"),
			"application/xml")
	else:
		made = ShopLists.rebrickable_csv(short)
		line = await Download.save(str(made["text"]), SubmodelFile.titled(_need_name(), "_wanted.csv"),
			"text/csv")
	if line.is_empty():
		return
	var notes: String = ""
	if int(made["left_out"]) > 0:
		notes += " — %d lots left off: %s" % [int(made["left_out"]), ShopLists.why_left_off(made, shop)]
	if not ShopLists.stand_in_words(made).is_empty():
		notes += " — " + ShopLists.stand_in_words(made)
	_say("%s: %d parts in %d lots%s" % [line.get_slice(" —", 0), short.pieces, int(made["lots"]), notes])


func _fill_build() -> void:
	_build_view_sets.set_pressed_no_signal(_build_view == "sets")
	_build_view_models.set_pressed_no_signal(_build_view == "models")
	_build_find.visible = _build_view == "sets"
	_build_size.visible = _build_view == "sets"
	if _build_view == "sets":
		await _fill_sets()
	else:
		await _fill_models()


func _view_build(view: String) -> void:
	_build_view = view
	await _fill_build()
	_tell_page()


# --- What can I build?'s real sets (setsbuild, docs/APP_UX8.md #12) ----------
#
# Every set Rebrickable lists, ranked by how much of it the person owns
# (SetRanking over all_sets.bin), counted as What do I need? and the bin
# count it (OwnCounts.set_needs against the pool: a set kept built is left
# out, keptbuilt). The sets they own are left out, as they have them. Each row
# says the share owned in their colours ("92%"), what is short and the share
# in any colour, with What do I need? for that set, and Open (or See it on
# the web) for a set with an official LDraw model. parts_list
# which="buildable" lists the same sets in the same order.

func _fill_sets() -> void:
	_clear_rows(_build_rows)
	_controls.erase("collection_open_first")
	_controls.erase("collection_need_set_first")
	_sets_more = null
	if _sets_busy:
		# Still counting: its skeletons stay in the rows' place.
		_counting()
		return
	var started: int = Time.get_ticks_msec()
	if store.on_hand.is_empty():
		_sets_ranked = null
		_sets_listed = PackedInt32Array()
		_sets_shown = 0
		_heading("Add what you own on the first page, and every set Rebrickable lists is "
			+ "ranked here by how much of it you already have.")
		return
	var pool: int = store.on_hand.hash()
	if _sets_ranked == null or _sets_ranked_for != pool:
		_sets_busy = true
		_counting()
		var ranking: SetRanking = await store.inventories.ranking()
		if ranking == null:
			_sets_busy = false
			# What failed, in the rows' place, and Retry.
			_heading("")
			_clear_rows(_build_rows)
			_build_rows.add_child(BwStateRow.error("Every set's parts could not be read: %s."
				% store.inventories.trouble, _fill_sets))
			_tell_page()
			return
		# The heading drawn before a count that holds the frame.
		await get_tree().process_frame
		_sets_ranked = ranking.rank(store.on_hand)
		_sets_ranked_for = pool
		_sets_busy = false
	if _build_view != "sets":
		return
	_list_sets()
	_sets_first_ms = Time.get_ticks_msec() - started
	_tell_page()


## The rows again, for the words in Find a set and the size chosen.
func _list_sets() -> void:
	_clear_rows(_build_rows)
	_controls.erase("collection_open_first")
	_controls.erase("collection_need_set_first")
	_sets_more = null
	var ranked: SetRanking.Ranked = _sets_ranked
	if ranked == null or _build_view != "sets":
		return
	var own: Dictionary = SetRanking.owned_sets(store.collection)
	# The size chosen: 50 pieces or more at first, so a minifigure, a key
	# chain or a book's two bricks do not fill the top of every list.
	var fewest: int = int(SET_SIZES[maxi(0, _build_size.selected)][0])
	var every: PackedInt32Array = ranked.listed(own, fewest)
	var now: int = ranked.at_least(every, 1.0)
	var lines := PackedStringArray([
		"%s sets of %d pieces or more, the most of each you own first." % [_comma(every.size()), fewest]
			if fewest > 0 else "%s sets, the most of each you own first." % _comma(every.size()),
		"You could build %s of them now, and %s more with 90%% of their pieces or more." % [_comma(now),
			_comma(ranked.at_least(every, 0.9) - now)]])
	var mine: int = 0
	for number: String in own:
		if ranked.of.index_of(number) >= 0:
			mine += 1
	if mine == 1:
		lines.append("The set you own is not listed.")
	elif mine > 1:
		lines.append("The %d sets you own are not listed." % mine)
	var find: String = _build_find.text.strip_edges()
	_sets_listed = every if find.is_empty() else ranked.listed(own, fewest, find)
	if _sets_listed.is_empty():
		lines.append("No set here has “%s” in its number or name." % find)
	elif _sets_listed.size() < every.size():
		lines.append("%s of them are listed." % _comma(_sets_listed.size()))
	_heading(" ".join(lines))
	_sets_shown = 0
	_more_sets()


## The next rows, and a button for those after them.
func _more_sets() -> void:
	if _sets_more != null:
		# The button's own row goes with it.
		var holder: Node = _sets_more.get_parent()
		_build_rows.remove_child(holder)
		holder.queue_free()
		_sets_more = null
	var end: int = mini(_sets_listed.size(), _sets_shown + SETS_PAGE)
	# The ranked sets as cards, in one grid, Show more under it.
	if _build_grid == null or not is_instance_valid(_build_grid) or _build_grid.get_parent() != _build_rows:
		_build_grid = _card_grid()
		_build_rows.add_child(_build_grid)
	for at: int in range(_sets_shown, end):
		_build_grid.add_child(_set_row(_sets_listed[at]))
	_sets_shown = end
	if _sets_shown < _sets_listed.size():
		var row := HBoxContainer.new()
		_build_rows.add_child(row)
		_sets_more = _small(_button(row, "Show %d more" % mini(SETS_PAGE, _sets_listed.size() - _sets_shown),
			_more_sets, "collection_build_more", "%s sets are ranked below these" % _comma(
				_sets_listed.size() - _sets_shown)))
	_tell_page()


func _set_row(n: int) -> Control:
	var ranked: SetRanking.Ranked = _sets_ranked
	var index: SetRanking = ranked.of
	var number: String = index.numbers[n]
	var whole: int = index.pieces[n]
	var short: int = whole - ranked.owned[n]
	# A set's card, as on What I own, ranked: how much of it they own, what
	# is short, and What do I need? and Open under it.
	var card: PanelContainer = _set_card_shell(number, index.names[n], "%s · %s%s" % [number,
		Counted.of(whole, "piece"), " · %d" % index.years[n] if index.years[n] > 0 else ""])
	card.set_meta("ranked", n)
	var column: VBoxContainer = card.get_child(0)
	var share := Label.new()
	share.name = "Share"
	share.theme_type_variation = &"PanelTitle"
	share.text = "%d%% yours" % floori(100.0 * ranked.exact(n))
	column.add_child(share)
	var said := Label.new()
	said.theme_type_variation = &"PanelNote"
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.custom_minimum_size.x = CARD - 24.0
	said.text = "You have all %s pieces" % _comma(whole) if short == 0 else \
		"%s short; %d%% in any colour" % [_comma(short), floori(100.0 * ranked.any_colour(n))]
	column.add_child(said)
	var acts := HFlowContainer.new()
	acts.theme_type_variation = &"ButtonFlow"
	column.add_child(acts)
	if short > 0:
		var need: Button = _small(_button(acts, "What do I need?", need_for_real_set.bind(number), "",
			"The parts you are short of for this set, to find or to order"))
		if not _controls.has("collection_need_set_first"):
			_controls["collection_need_set_first"] = need
	var official: Variant = index.models.get(number)
	if official is Array and (official as Array).size() >= 2:
		var model: Array = official
		var go := Button.new()
		_small(go)
		if FileAccess.file_exists("res://vendor/omr/files/" + str(model[0])):
			go.text = "Open"
			go.tooltip_text = "Open its official LDraw model, and see what is missing"
			go.pressed.connect(_open_candidate.bind({"name": index.names[n], "file": str(model[0])}))
		else:
			go.text = "See it"
			go.tooltip_text = "The official LDraw model of this set, at library.ldraw.org"
			go.disabled = str(model[1]).is_empty()
			go.pressed.connect(func() -> void: Outside.open_link(OMR_PAGE + str(model[1])))
		acts.add_child(go)
	return card


## What do I need? for a set What can I build? ranked: its inventory against
## everything they own, as its row counted it.
func need_for_real_set(number: String) -> void:
	var found: Dictionary = await store.inventories.lookup(PackedStringArray([number]))
	var record: Variant = found.get(number)
	if not record is Dictionary:
		_say("%s's parts could not be read: %s" % [number, store.inventories.trouble])
		return
	_need_set = {}
	_need_real = {"set": number, "record": record}
	_show("need")


## What do I need? for the set What can I build? asked for, when one is.
## False when it is for something else.
func _fill_need_for_real() -> bool:
	if _need_real.is_empty():
		return false
	var record: Dictionary = _need_real["record"]
	var needs: Dictionary = OwnCounts.set_needs(record, library)
	_need_stock = Collection.set_stock({}, record, library)
	_need_cover = Collection.coverage(needs, store.on_hand)
	_need_plan = Collection.plan(needs, store.on_hand, library)
	var short: int = 0
	var left: int = 0
	for row: Dictionary in _need_plan:
		short += int(row["short"])
		left += int(row["left"])
	var title: String = "%s %s" % [str(_need_real["set"]), str(record.get("n", ""))]
	if short == 0:
		_need_heading.text = "%s: you own all %s parts it needs." % [title, _comma(int(_need_cover["pieces"]))]
	else:
		_need_heading.text = ("%s: %s parts — you own %s (%d%%). Short: %s parts in %d lots%s.") % [
			title, _comma(int(_need_cover["pieces"])), _comma(int(_need_cover["owned"])),
			floori(100.0 * float(_need_cover["exact"])), _comma(short), _need_plan.size(),
			"" if left == short else ", %s once what could stand in is used" % _comma(left)]
	var shown: int = 0
	for row: Dictionary in _need_plan:
		if shown >= MOST_ROWS:
			_need_rows.add_child(_label("…and %d more lots" % (_need_plan.size() - shown), 12, 0.5))
			break
		shown += 1
		_need_rows.add_child(_need_row(row))
	return true


# --- What can I build?'s models ------------------------------------------------

func _fill_models() -> void:
	_clear_rows(_build_rows)
	_controls.erase("collection_open_first")
	_controls.erase("collection_need_set_first")
	if _busy:
		_counting()
		return
	_busy = true
	_counting()
	var candidates: Array = []
	for entry: ModelStore.Entry in models.list_saved():
		candidates.append({"name": entry.name, "kind": "Yours", "path": entry.path,
			"needs": _needs_at(entry.path)})
	for entry: ModelStore.Entry in models.list_examples():
		candidates.append({"name": entry.name, "kind": "Example", "path": entry.path,
			"needs": _needs_at(entry.path)})
	for model: Dictionary in await store.inventories.official_models():
		candidates.append({"name": str(model["name"]), "kind": "Official set %s%s" % [
			str(model["set"]), " (%d)" % int(model["year"]) if int(model["year"]) > 0 else ""],
			"file": str(model["file"]), "set": str(model["set"]), "page": str(model["page"]),
			"needs": model["needs"]})
	_ranked = []
	for candidate: Dictionary in candidates:
		if (candidate["needs"] as Dictionary).is_empty():
			continue
		candidate["cover"] = Collection.coverage(candidate["needs"], store.on_hand)
		_ranked.append(candidate)
	_ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x: Dictionary = a["cover"]
		var y: Dictionary = b["cover"]
		if not is_equal_approx(float(x["exact"]), float(y["exact"])):
			return float(x["exact"]) > float(y["exact"])
		if not is_equal_approx(float(x["any_colour"]), float(y["any_colour"])):
			return float(x["any_colour"]) > float(y["any_colour"])
		return int(x["pieces"]) < int(y["pieces"]))
	_busy = false
	_clear_rows(_build_rows)
	if store.collection.is_empty():
		_heading("Add what you own on the first page, and every model here is "
			+ "ranked by how much of it you already have.")
	else:
		_heading(("%d models, most of it owned first: the examples, your own saved "
			+ "models, and the official LDraw models of real sets.") % _ranked.size())
	var shown: int = 0
	for candidate: Dictionary in _ranked:
		if shown >= MOST_ROWS:
			_build_rows.add_child(_label("…and %d more" % (_ranked.size() - shown), 12, 0.5))
			break
		shown += 1
		_build_rows.add_child(_build_row(candidate))
	_tell_page()


func _build_row(candidate: Dictionary) -> Control:
	var cover: Dictionary = candidate["cover"]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var share: Label = _label("%d%%" % roundi(100.0 * float(cover["exact"])), 15, 1.0, 54.0)
	share.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(share)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(_label(str(candidate["name"]), 13))
	words.add_child(_label("%s — %s of %s pieces owned, %s missing; %d%% in any colour" % [
		str(candidate["kind"]), _comma(int(cover["owned"])), _comma(int(cover["pieces"])),
		_comma(int(cover["missing"])), roundi(100.0 * float(cover["any_colour"]))], 11, 0.6))
	row.add_child(words)
	var go := Button.new()
	go.add_theme_font_size_override("font_size", 12)
	if candidate.has("path") or FileAccess.file_exists("res://vendor/omr/files/" + str(candidate.get("file", ""))):
		go.text = "Open"
		go.tooltip_text = "Open it, and see what is missing"
		go.pressed.connect(_open_candidate.bind(candidate))
	else:
		go.text = "See it"
		go.tooltip_text = "The official LDraw model of this set, at library.ldraw.org"
		var page: String = str(candidate.get("page", ""))
		go.disabled = page.is_empty()
		go.pressed.connect(func() -> void: Outside.open_link(OMR_PAGE + page))
	row.add_child(go)
	# The flows' hook is the first row that opens in the app. On the web an
	# official set's model only links out, and since m95 matched them to their
	# sets one often ranks first.
	if go.text == "Open" and not _controls.has("collection_open_first"):
		_controls["collection_open_first"] = go
	return row


func _open_candidate(candidate: Dictionary) -> void:
	# The person's open, of the model open as they pressed (open_text_fetched).
	var by: Builder.Intent = Builder.carry()
	if bar != null and not await bar.ask_to_replace("“%s”" % candidate.get("name",
			str(candidate.get("path", "")).get_file().get_basename()), by):
		return
	var placed: int = 0
	if candidate.has("path"):
		var opened: Variant = await Builder.on_wait(by, models.open_fetched.bind(str(candidate["path"])))
		if opened == null:
			models.not_opened = ModelDocument.last_refusal
		placed = opened if opened is int else 0
	else:
		var text: String = FileAccess.get_file_as_string("res://vendor/omr/files/" + str(candidate["file"]))
		placed = int((await models.open_text_fetched(by, text, str(candidate["name"])))["placed"])
	if not models.not_opened.is_empty():
		_say("Could not open %s: %s" % [candidate.get("name", str(candidate.get("path", "")).get_file()),
			models.not_opened])
		return
	if bar != null:
		bar.opened.emit(placed)
	open("need")


func _needs_at(path: String) -> Dictionary:
	var modified: int = FileAccess.get_modified_time(path)
	var held: Dictionary = _read.get(path, {})
	if not held.is_empty() and int(held["modified"]) == modified:
		return held["needs"]
	var needs: Dictionary = Collection.needs_of_ldraw(FileAccess.get_file_as_string(path), library)
	_read[path] = {"modified": modified, "needs": needs}
	return needs


# --- what the buttons do ------------------------------------------------

## Sets added by their numbers, a copy each, as Add a set adds the ones
## typed: the window's own add, which edit_collection's sets= makes too
## (mcpreach3), after any write of the panel's and the counts typed in it
## ([method _begin]). [method CollectionStore.change]'s answer, its kind
## kept: an add whose reply was lost may have been made, which
## CollectionStore.add's error alone read as nothing changed, and a session
## sent it again (m3review H2).
func add_sets(text: String) -> Dictionary:
	await _begin()
	var done: Dictionary = await store.change({"from": "sets", "text": text, "mode": "add"})
	_end()
	return done


func _add_typed() -> void:
	var text: String = _typed.text.strip_edges()
	if text.is_empty():
		_say("Type a set number first, like 10237-1")
		return
	# A set's name typed: the first set it answers, as its card offers it.
	if not _numbers_only(text):
		var found: PackedInt32Array = await _find_sets(text)
		if found.is_empty():
			_say("No set has “%s” in its number or name" % text)
			return
		var ranking: SetRanking = await store.inventories.ranking()
		text = ranking.numbers[found[0]]
	_say("Adding %s…" % text)
	var done: Dictionary = await add_sets(text)
	if done["kind"] != CollectionStore.DONE:
		_say(str(done["said"]))
		return
	_typed.text = ""
	_show_matches()
	var unknown: PackedStringArray = store.collection.unknown_sets
	_say("Added %s%s" % [text, "" if unknown.is_empty()
		else " — no inventory is known for %s, so it adds no parts" % ", ".join(unknown)])


## Whether [param text] is set numbers alone ("10237-1, 6020"), which Add
## takes as they are, rather than words to find a set by.
static func _numbers_only(text: String) -> bool:
	for one: String in text.replace(";", ",").replace(" ", ",").split(",", false):
		if not one.strip_edges().is_empty() and not one.strip_edges().left(1).is_valid_int():
			return false
	return true


## The sets [param words] answer, by number first, then by name, the bigger
## first among names: at most [constant MATCHES]. Every set's index
## (SetRanking, all_sets.bin) is read the first time.
func _find_sets(words: String) -> PackedInt32Array:
	var ranking: SetRanking = await store.inventories.ranking()
	var out := PackedInt32Array()
	if ranking == null:
		return out
	var word: String = words.strip_edges().to_lower()
	if word.length() < 2:
		return out
	var exact := PackedInt32Array()
	var by_number := PackedInt32Array()
	var by_name: Array = []
	for n: int in ranking.sets:
		var number: String = ranking.numbers[n]
		if number == word or number.get_slice("-", 0) == word:
			exact.append(n)
		elif number.begins_with(word):
			by_number.append(n)
		elif word.length() >= 3 and ranking.names[n].to_lower().contains(word):
			by_name.append(n)
	by_name.sort_custom(func(a: int, b: int) -> bool: return ranking.pieces[a] > ranking.pieces[b])
	out.append_array(exact)
	out.append_array(by_number)
	for n: int in by_name:
		out.append(n)
	return out.slice(0, MATCHES)


## The sets the add field answers, as cards with I have it, under it.
func _show_matches() -> void:
	var words: String = _typed.text.strip_edges()
	for card: Node in _matches.get_children():
		_matches.remove_child(card)
		card.queue_free()
	_controls.erase("collection_match_first")
	if words.length() < 2 or (_numbers_only(words) and words.contains(",")):
		_matches.visible = false
		return
	var found: PackedInt32Array = await _find_sets(words)
	if _typed.text.strip_edges() != words:
		return
	var ranking: SetRanking = await store.inventories.ranking()
	for n: int in found:
		var number: String = ranking.numbers[n]
		var card: PanelContainer = _set_card_shell(number, ranking.names[n],
			"%s · %s%s" % [number, Counted.of(ranking.pieces[n], "piece"),
				" · %d" % ranking.years[n] if ranking.years[n] > 0 else ""], SMALL_CARD)
		var have: Button = _button(card.get_child(0) as Container, "I have it", func() -> void:
			_typed.text = number
			_add_typed(), "", "Add %s to what you own" % number)
		have.theme_type_variation = &"PrimaryButton"
		if not _controls.has("collection_match_first"):
			_controls["collection_match_first"] = have
		_matches.add_child(card)
	_matches.visible = not found.is_empty()


## The Rebrickable account's question: its key and token, or username and
## password, what happens to them under the fields, and Fetch.
func ask_rebrickable() -> void:
	if _rb_dialog != null:
		return
	_rb_dialog = BwDialog.create(self, "Rebrickable account", _rebrickable_note(), "Fetch", "Cancel")
	var key: BwField = BwField.text("API key", "Your Rebrickable API key", "rebrickable.com › Settings › API")
	_rb_key = key.text_box()
	_rb_key.secret = true
	_rb_dialog.body().add_child(key)
	var token: BwField = BwField.text("User token", "Or your username and password below", "")
	_rb_token = token.text_box()
	_rb_token.secret = true
	_rb_dialog.body().add_child(token)
	var user: BwField = BwField.text("Username", "", "")
	_rb_user = user.text_box()
	_rb_dialog.body().add_child(user)
	var password: BwField = BwField.text("Password", "", "Used once to make a token, and not kept")
	_rb_pass = password.text_box()
	_rb_pass.secret = true
	_rb_dialog.body().add_child(password)
	_controls["collection_rb_key"] = _rb_key
	_controls["collection_rb_token"] = _rb_token
	_controls["collection_rb_user"] = _rb_user
	_controls["collection_rb_pass"] = _rb_pass
	_controls["collection_rb_go"] = _rb_dialog.primary_button()
	var said: BwDialog.Result = await _rb_dialog.ask()
	_rb_dialog = null
	for one: String in ["collection_rb_key", "collection_rb_token", "collection_rb_user", "collection_rb_pass",
			"collection_rb_go"]:
		_controls.erase(one)
	if said == BwDialog.Result.PRIMARY:
		await _fetch_rebrickable()


# --- the cards: a set as Brickset shows one ------------------------------------

## A card's width on What I own and What can I build?, and the add field's
## smaller ones.
const CARD := 196.0
const SMALL_CARD := 168.0


## A card (Card) [param wide] across: the set's picture over its name and
## [param note]; what it does goes under them, in its column (child 0).
func _set_card_shell(number: String, named: String, note: String, wide: float = CARD) -> PanelContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.custom_minimum_size.x = wide
	card.tooltip_text = "%s %s" % [number, named]
	var column := VBoxContainer.new()
	column.theme_type_variation = &"FieldColumn"
	card.add_child(column)
	column.add_child(_set_picture(number, wide))
	var title := Label.new()
	title.theme_type_variation = &"PanelTitle"
	title.text = named if not named.is_empty() else number
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.custom_minimum_size.x = wide - 24.0
	column.add_child(title)
	var under := Label.new()
	under.theme_type_variation = &"PanelNote"
	under.text = note
	under.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	under.custom_minimum_size.x = wide - 24.0
	column.add_child(under)
	return card


## A set's picture, 4:3, in a well: the deployment's own picture of it
## (/library/set/N.webp, api/share.js catalog_photo, made from Rebrickable's
## once and kept in our bucket), fetched once a run; while it comes and where
## there is none, the well with the set's number, never a broken box.
func _set_picture(number: String, wide: float) -> Control:
	var well := PanelContainer.new()
	well.name = "Picture"
	well.theme_type_variation = &"Well"
	well.custom_minimum_size = Vector2(wide - 24.0, roundf((wide - 24.0) * 0.75))
	well.clip_contents = true
	var placeholder := Label.new()
	placeholder.name = "Placeholder"
	placeholder.theme_type_variation = &"PanelNote"
	placeholder.text = number
	placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	well.add_child(placeholder)
	var shown := TextureRect.new()
	shown.name = "Shown"
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(shown)
	if number.begins_with("fig-"):
		placeholder.text = "Minifigure"
	if _set_pictures.has(number):
		_picture_came(shown, placeholder, _set_pictures[number])
	elif pictures != null:
		_fetch_picture(number, shown, placeholder)
	return well


func _fetch_picture(number: String, shown: TextureRect, placeholder: Label) -> void:
	# A minifigure's own picture, on one neutral ground (/library/fig/N.webp,
	# collect1), a set's as its card's.
	var kind: String = "fig" if number.begins_with("fig-") else "set"
	var got: Dictionary = await pictures.fetch("%s/library/%s/%s.webp" % [Deployment.api_base(), kind,
		number.uri_encode()], ModelLibrary.MOST_COVER)
	var code: int = int(got.get("code", 0))
	var texture: Texture2D = ModelLibrary.picture(got.get("bytes", PackedByteArray())) if code == 200 else null
	if code != 0:
		_set_pictures[number] = texture
	if is_instance_valid(shown):
		_picture_came(shown, placeholder, texture)


func _picture_came(shown: TextureRect, placeholder: Label, texture: Texture2D) -> void:
	shown.texture = texture
	placeholder.visible = texture == null


## The cards on What I own, each with its entry (meta "entry"), for a probe.
func set_cards() -> Array:
	var out: Array = []
	for card: Node in _own_rows.find_children("*", "PanelContainer", true, false):
		if card.has_meta("entry"):
			out.append(card)
	return out


func _on_file(text: String, file_name: String) -> void:
	_say("Reading %s…" % file_name)
	# partplaces: a places CSV sets places, and is no import of parts.
	if _picking == "places_csv":
		await read_places(text)
		return
	await _begin()
	var result: Dictionary = await store.add({"from": _picking, "text": text, "mode": "add"})
	_end()
	_report(result, file_name)


func _fetch_rebrickable() -> void:
	_say("Asking Rebrickable…")
	var got: Dictionary = await rebrickable.read(_rb_key.text, _rb_token.text, _rb_user.text,
		_rb_pass.text)
	_rb_pass.text = ""
	if not str(got["error"]).is_empty():
		_say(str(got["error"]))
		return
	if (got["sets"] as Array).is_empty() and (got["parts"] as Array).is_empty():
		_say("Rebrickable has no sets or parts lists for that account")
		return
	await _begin()
	var result: Dictionary = await store.add({"from": "rebrickable_api", "sets": got["sets"],
		"parts": got["parts"], "mode": "replace"})
	_end()
	_report(result, "your Rebrickable account")


func _report(result: Dictionary, source: String) -> void:
	if not str(result["error"]).is_empty():
		_say("%s: %s" % [source, str(result["error"])])
		return
	var imported: Dictionary = result["imported"]
	var lots: int = int(imported.get("lots", 0))
	var line: String = Language.count(lots, "From %s: %s and %d lot of parts",
		"From %s: %s and %d lots of parts") % [source, Counted.of(int(imported.get("sets", 0)), "set"), lots]
	var left := PackedStringArray()
	for out: Variant in result["left_out"]:
		left.append("%d %s" % [int((out as Dictionary).get("count", 0)), str((out as Dictionary).get("why", ""))])
	if not left.is_empty():
		line += " — left out: " + "; ".join(left)
	var unknown: PackedStringArray = store.collection.unknown_sets
	if not unknown.is_empty():
		line += " — no inventory is known for %s" % ", ".join(unknown)
	if not str(result.get("clamped", "")).is_empty():
		line += " — " + str(result["clamped"])
	if not str(result.get("marks", "")).is_empty():
		line += " — " + str(result["marks"])
	_say(line)


func _small(button: Button) -> Button:
	button.add_theme_font_size_override("font_size", 11)
	return button


## Build from [param numbers]' parts: the bin becomes theirs (PartsBin
## .build_from), and the panel makes way for it.
func _build_from(numbers: PackedStringArray) -> void:
	var bin: PartsBin = app.get("_bin") if app != null else null
	if bin == null:
		return
	if await bin.build_from(numbers) == 0:
		_say("Could not build from %s: %s" % [" ".join(numbers), bin.trouble])
		return
	var dock: Variant = app.get("_bin_dock")
	if dock != null and not dock.is_open():
		dock.set_open(true)
	close()
	# What the person's copies are marked as missing is not in the bin
	# (SetBin.make, CollectionStore.marks): said, so the counts read right.
	var made: Variant = bin.get("_set_bin")
	var gone: int = int(made.get("left_out")) if made is Object and made.get("left_out") != null else 0
	if bar != null and made is SetBin and (made as SetBin).is_mine():
		bar.say("Building from your own bricks, %s" % Counted.grouped((made as SetBin).pieces, "piece"))
	elif bar != null:
		bar.say("Building from the parts of %s%s" % [bin.set_showing(),
			"" if gone == 0 else ", less the %s marked missing" % Counted.of(gone, "piece")])


# --- a loose part ---------------------------------------------------------

## What is typed into the row: a part by the bin's own search (PartLibrary
## .search, the words a family's first, PartsBin._named_first), the first
## found chosen; a colour named with it ("red 2x4 brick", "3001 light bluish
## grey") is taken as the colour.
func search_loose(text: String) -> void:
	var words: PackedStringArray = text.strip_edges().split(" ", false)
	var named: Array = _colour_in(words)
	var code: int = int(named[0])
	var asked: String = " ".join(named[1] as PackedStringArray)
	_loose_sure = {}
	if asked.is_empty():
		_loose_listed = []
		if code >= 0:
			_pick_colour(code)
		_show_chosen()
		return
	var needles: PackedStringArray = PartLibrary.in_ldraw_words(asked).split(" ", false)
	var found: Array[PartLibrary.PartInfo] = []
	for info: PartLibrary.PartInfo in library.search(asked, 200, true, true,
			PartWords.spoken(Language.current())):
		if info.reachable and Collection.ownable(info.id, library):
			found.append(info)
	found = PartsBin._named_first(found, needles)
	# The part named exactly as asked, first: the search put the Plate 1 x 1
	# Round, used more, before the Plate 1 x 1 to "black plate 1 x 1", and a
	# person counting their own pile then had a fourth action to choose it.
	var said: String = " ".join(needles)
	for n: int in found.size():
		if " ".join(PartLibrary.in_ldraw_words(found[n].name).split(" ", false)) == said:
			found.push_front(found.pop_at(n))
			break
	_loose_listed = found.slice(0, LISTED)
	if found.is_empty():
		_loose_part = ""
		_say("No part answers “%s”" % asked)
		_show_chosen()
		return
	choose_loose(found[0].id, code if code >= 0 else -1, false)


## [param id] is the part the row adds, in [param colour] (-1 keeps the
## colour chosen); with [param relist], the parts listed beside it are it
## alone.
func choose_loose(id: String, colour: int = -1, relist: bool = true) -> void:
	var info: PartLibrary.PartInfo = library.parts.get(library.resolve(id))
	if info == null:
		return
	_loose_part = info.id
	if relist:
		_loose_listed = [info]
		_loose_sure = {}
	_fill_colours(info, colour if colour >= 0 else _chosen_colour())
	_show_chosen()


## Parts like the one chosen (PartLike, as the bin's Like this lists them),
## listed beside it to choose from.
func like_loose() -> void:
	if _loose_part.is_empty():
		_say("Choose a part first, then Like this lists parts like it")
		return
	if _likeness == null:
		_likeness = PartLike.new(library)
	while not _likeness.ready():
		_likeness.read_some(12.0)
		await get_tree().process_frame
	var subject: PartLibrary.PartInfo = library.parts.get(_loose_part)
	var like: Array[PartLibrary.PartInfo] = [subject]
	for info: PartLibrary.PartInfo in _likeness.like(_loose_part):
		if like.size() > LISTED:
			break
		if info.reachable and info.id != _loose_part and Collection.ownable(info.id, library):
			like.append(info)
	_loose_listed = like
	_loose_sure = {}
	_say("Parts like %s: choose one" % PartWords.english(subject.name))
	_show_chosen()


## The camera: the photo goes to Brickognize, a third party, which is said
## before the first one, as the bin says it (the same choice, kept once).
func _ask_photo() -> void:
	if _photo == null:
		_photo = PickImage.new()
		_photo.picked.connect(func(image: Image) -> void:
			_say("Asking Brickognize what part this is…")
			_brickognize.identify(image))
		_photo.failed.connect(func(why: String) -> void:
			if why != "no picture chosen":
				_say(why))
		add_child(_photo)
		_brickognize = Brickognize.new()
		_brickognize.answered.connect(show_guesses)
		_brickognize.failed.connect(func(why: String) -> void: _say(why))
		add_child(_brickognize)
	if bool(ShellPrefs.value("photo_told")):
		_photo.ask()
		return
	if _telling != null:
		return
	_telling = BwDialog.create(self, "Find a part from a photo", ("The photo you choose is sent to Brickognize "
		+ "(brickognize.com), a third party that identifies LEGO® parts. Under its "
		+ "terms it may keep the photo and use it to train its recognition, and it is "
		+ "for personal, non-commercial use: Pro’s licence for commercial use does not "
		+ "cover it.\n\n"
		+ "Nothing is sent until you choose a photo."), "Choose a photo", "Cancel")
	var said: BwDialog.Result = await _telling.ask()
	_telling = null
	# Answered inside the press, so a browser still opens its chooser.
	if said == BwDialog.Result.PRIMARY:
		ShellPrefs.put("photo_told", true)
		_photo.ask()


## A photo's answer: Brickognize's guesses, most likely first, as the part
## here (PartLibrary.by_shop), the first chosen, in the colour the photo
## shows where Brickognize is sure of it (PartsBin.COLOUR_LEAST).
## [param seen] is its colour, {"bricklink", "score"}; the answer's own
## when not given.
func show_guesses(guesses: Array, seen: Dictionary = {}) -> void:
	if seen.is_empty() and _brickognize != null:
		seen = _brickognize.colour
	var found: Array[PartLibrary.PartInfo] = []
	var sure: Dictionary = {}
	for guess: Dictionary in guesses:
		var info: PartLibrary.PartInfo = library.parts.get(library.by_shop(str(guess["bricklink"])))
		if info == null or not info.reachable or sure.has(info.id):
			continue
		sure[info.id] = float(guess["score"])
		found.append(info)
	if found.is_empty():
		_say("Brickognize saw no part it knows in that photo: try another")
		return
	var code: int = int(PartLibrary.by_bricklink.get(int(seen.get("bricklink", -1)), -1)) \
		if float(seen.get("score", 0.0)) >= PartsBin.COLOUR_LEAST else -1
	_loose_listed = found.slice(0, LISTED)
	choose_loose(found[0].id, code if library.colors.has(code) else -1, false)
	_loose_sure = sure
	_show_chosen()
	_say("From your photo, most likely first, as Brickognize sees it")


## Add the row's lot to the collection, at the account.
func add_loose() -> void:
	if _loose_part.is_empty():
		_say("Find the part first: its number or words, or a photo of it")
		return
	var colour: int = _chosen_colour()
	var count: int = int(_loose_count.value)
	var info: PartLibrary.PartInfo = library.parts.get(_loose_part)
	_say("Adding %d × %s…" % [count, PartWords.english(info.name)])
	await _begin()
	var done: Dictionary = await store.change_lots([{"part": _loose_part, "colour": colour, "qty": count}])
	_end()
	if done["kind"] != CollectionStore.DONE:
		_say(str(done["said"]))
		return
	var held: String = CollectionStore.clamped_words(done["body"])
	_say("Added %d × %s in %s" % [count, PartWords.english(info.name), _colour(colour)]
		+ ("" if held.is_empty() else " — " + held))
	_loose_search.text = ""
	_loose_count.value = 1
	_loose_search.grab_focus()


## A change's turn: after the one being made, and after any count still
## being typed is sent, so what it says it saw is what is shown.
func _begin() -> void:
	while _writing:
		await get_tree().process_frame
	_writing = true
	_count_wait.stop()
	await _send_typed()
	await _send_marks()


func _end() -> void:
	_writing = false


## A lot's count typed into its row: sent with any others typed a moment
## after the last, as one change, from the count the row showed.
func _count_typed(lot: Dictionary, kept: Dictionary, count: int) -> void:
	var key: String = _lot_key(lot)
	if count == int(kept["qty"]) and not _counts_typed.has(key):
		return
	_counts_typed[key] = [lot, kept, count]
	_count_wait.start()


func _send_counts() -> void:
	await _begin()
	_end()


## The counts typed, sent: each from the count its row showed as kept.
## Refused when any is no longer that, and the collection shown as it is.
func _send_typed() -> void:
	var asked: Array = []
	var rows: Array = []
	for key: String in _counts_typed:
		var entry: Array = _counts_typed[key]
		if int(entry[2]) == int((entry[1] as Dictionary)["qty"]):
			continue
		var one: Dictionary = (entry[0] as Dictionary).duplicate()
		one["qty"] = int((entry[1] as Dictionary)["qty"])
		one["to"] = int(entry[2])
		asked.append(one)
		rows.append(entry)
	_counts_typed.clear()
	if asked.is_empty():
		return
	var done: Dictionary = await store.set_counts(asked)
	if done["kind"] == CollectionStore.DONE:
		for entry: Array in rows:
			(entry[1] as Dictionary)["qty"] = int(entry[2])
	_say(str(done["said"]) if done["kind"] != CollectionStore.DONE else "Kept: %s" % ", ".join(asked.map(
		func(lot: Dictionary) -> String: return "%d × %s" % [int(lot["to"]), str(lot["part"])])))


## [param lot]'s count, as shown, put at [param count] at once (a probe's
## way; a row's own goes by [method _count_typed]). Returns what went wrong.
func set_lot_count(lot: Dictionary, count: int) -> String:
	await _begin()
	var asked: Dictionary = lot.duplicate()
	asked["to"] = count
	var done: Dictionary = await store.set_counts([asked])
	_end()
	_say(str(done["said"]) if done["kind"] != CollectionStore.DONE else "Kept: %d × %s" % [count, str(lot["part"])])
	return str(done["said"])


## [param lot] taken out, at the count its row shows ([param kept], once a
## count typed there is sent; the lot's own when none). Returns what went
## wrong.
func remove_lot(lot: Dictionary, kept: Dictionary = {}) -> String:
	await _begin()
	var asked: Dictionary = lot.duplicate()
	asked["qty"] = int(kept.get("qty", lot["qty"]))
	asked["to"] = 0
	var done: Dictionary = await store.set_counts([asked])
	_end()
	var info: PartLibrary.PartInfo = library.parts.get(str(lot["part"]))
	_say(str(done["said"]) if done["kind"] != CollectionStore.DONE else "Took out %d × %s in %s" % [int(asked["qty"]),
		PartWords.english(info.name) if info != null else str(lot["part"]), _colour(int(lot["colour"]))])
	return str(done["said"])


func _take_back() -> void:
	await _begin()
	var count: int = store.collection.added_lots().size()
	var done: Dictionary = await store.take_back()
	_end()
	_say(str(done["said"]) if done["kind"] != CollectionStore.DONE
		else "Took back the %s added" % Counted.of(count, "lot"))


func _keep_added() -> void:
	await _begin()
	var count: int = store.collection.added_lots().size()
	var done: Dictionary = await store.keep_added()
	_end()
	if done["kind"] != CollectionStore.DONE:
		_say(str(done["said"]))
		return
	var held: String = CollectionStore.clamped_words(done["body"])
	_say("Kept the %s as your own" % Counted.of(count, "lot") + ("" if held.is_empty() else " — " + held))


static func _lot_key(lot: Dictionary) -> String:
	return JSON.stringify([lot["part"], int(lot["colour"]), lot.get("src", ""), lot.get("by", ""), lot.get("chat", "")])


## The colour the row has chosen: the list's, or the bin's while it has none.
func _chosen_colour() -> int:
	if _loose_colour != null and _loose_colour.selected >= 0 and _loose_colour.selected < _colour_codes.size() \
			and _colour_codes[_loose_colour.selected] >= 0:
		return _colour_codes[_loose_colour.selected]
	var bin: Variant = app.get("_bin") if app != null else null
	return int(bin.get("_selected_color")) if bin != null else 4


func _pick_colour(code: int) -> void:
	var at: int = _colour_codes.find(code)
	if at < 0:
		_fill_colours(library.parts.get(_loose_part), code)
		at = _colour_codes.find(code)
	if at >= 0:
		_loose_colour.select(at)


## The colour list: the colours [param info] was made in first, most used
## first, then every other one in the bin's palette; [param keep] chosen.
func _fill_colours(info: PartLibrary.PartInfo, keep: int) -> void:
	var made: Array = []
	var rest: Array = []
	for code: int in library.colors:
		var colour: PartLibrary.BrickColor = library.colors[code]
		if code in PartsBin.NOT_A_COLOUR or not PartsBin._in_any_group(colour):
			continue
		if info != null and PartsBin.made_in(info, code):
			made.append(colour)
		else:
			rest.append(colour)
	var by_use := func(a: PartLibrary.BrickColor, b: PartLibrary.BrickColor) -> bool:
		return a.sets > b.sets if a.sets != b.sets else a.code < b.code
	made.sort_custom(by_use)
	rest.sort_custom(by_use)
	_loose_colour.clear()
	_colour_codes.clear()
	for colour: PartLibrary.BrickColor in made + rest:
		if _colour_codes.size() == made.size() and not made.is_empty():
			_loose_colour.add_separator()
			_colour_codes.append(-1)
		# The parts browser's swatch: its face as every colour grid draws it.
		_loose_colour.add_icon_item(PartsDock.swatch_icon(colour, 14, 1.0), colour.name.replace("_", " "))
		_colour_codes.append(colour.code)
	var at: int = _colour_codes.find(keep)
	if at < 0:
		at = _colour_codes.find(4)
	_loose_colour.disabled = false
	_loose_colour.select(maxi(at, 0))


## The colour [param words] name at their start or end, longest first, as
## [code, the words left]; -1 and the words when none does.
func _colour_in(words: PackedStringArray) -> Array:
	if _colour_names.is_empty():
		for code: int in library.colors:
			var colour: PartLibrary.BrickColor = library.colors[code]
			if code in PartsBin.NOT_A_COLOUR or not PartsBin._in_any_group(colour):
				continue
			for name: String in [colour.name, colour.lego_name, PartWords.colour(colour.name, Language.current())]:
				var said: String = PartWords.plain(PartsBin._colour_words(name))
				if not said.is_empty() and not _colour_names.has(said):
					_colour_names[said] = code
	for size: int in range(mini(4, words.size()), 0, -1):
		for from: int in [0, words.size() - size]:
			var said: String = PartWords.plain(PartsBin._colour_words(" ".join(words.slice(from, from + size))))
			if _colour_names.has(said):
				var left := PackedStringArray()
				left.append_array(words.slice(0, from))
				left.append_array(words.slice(from + size))
				return [int(_colour_names[said]), left]
	return [-1, words]


## The chosen part's picture, name and colour, and the others found beside
## it, each a button that chooses it.
func _show_chosen() -> void:
	if _loose_found == null:
		return
	for child: Node in _loose_found.get_children():
		_loose_found.remove_child(child)
		child.queue_free()
	_loose_picture = TextureRect.new()
	_loose_picture.custom_minimum_size = Vector2(30, 30)
	_loose_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_loose_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_loose_found.add_child(_loose_picture)
	if _loose_part.is_empty():
		# The line's whole width, wrapped, under the row: beside the empty
		# picture's room it stood indented by it (uxaudit10 #10).
		_loose_picture.visible = false
		var hint: Label = _label("Find a part above, by its number or words, from a photo, or "
			+ "by choosing it in the parts browser; then how many, and Add.", 11, 0.55)
		hint.clip_text = false
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_loose_found.add_child(hint)
		return
	var listed: Array[PartLibrary.PartInfo] = _loose_listed.duplicate()
	if not listed.any(func(info: PartLibrary.PartInfo) -> bool: return info.id == _loose_part):
		listed.push_front(library.parts.get(_loose_part))
	for info: PartLibrary.PartInfo in listed:
		var pick := Button.new()
		pick.toggle_mode = true
		pick.button_pressed = info.id == _loose_part
		pick.focus_mode = Control.FOCUS_NONE
		# A chip, lit while it is the one chosen (the theme's Chip): a box
		# drawn here with no room above or below its words stood the chosen
		# one under a finger's height on a phone's sheet.
		pick.theme_type_variation = &"Chip"
		pick.text = "%s %s%s" % [info.id, PartWords.english(info.name).left(28),
			" · %d%%" % roundi(100.0 * float(_loose_sure[info.id])) if _loose_sure.has(info.id) else ""]
		pick.tooltip_text = "%s %s" % [info.id, PartWords.english(info.name)]
		var id: String = info.id
		pick.pressed.connect(func() -> void:
			var sure: Dictionary = _loose_sure
			choose_loose(id, -1, false)
			_loose_sure = sure
			_show_chosen())
		_loose_found.add_child(pick)
	_picture_wait.start()
	_show_picture()


func _show_picture() -> void:
	var thumbs: Variant = app.get("_thumbnails") if app != null else null
	if thumbs == null or _loose_picture == null or _loose_part.is_empty():
		_picture_wait.stop()
		return
	var drawn: ImageTexture = (thumbs as PartThumbnails).request(_loose_part, _chosen_colour())
	if drawn != null:
		_loose_picture.texture = drawn
		_picture_wait.stop()


## What the row would add now: {"part", "colour", "qty"}, the part "" for
## none, for a probe to read.
func loose_chosen() -> Dictionary:
	return {"part": _loose_part, "colour": _chosen_colour(), "qty": int(_loose_count.value),
		"listed": _loose_listed.map(func(info: PartLibrary.PartInfo) -> String: return info.id)}


## A set taken out, at the count shown: nothing else in the collection is
## written (mbreview finding 1: the whole collection, from a copy read at
## sign-in, was).
func _remove_set(entry: Dictionary) -> void:
	await _begin()
	var done: Dictionary = await store.remove_set(entry)
	_end()
	_say(str(done["said"]) if done["kind"] != CollectionStore.DONE else "Took %s out" % str(entry["set"]))


func _on_clear() -> void:
	await _begin()
	var done: Dictionary = await store.clear()
	_end()
	_say(str(done["said"]) + (": Start over again to forget it all" if done["kind"] == CollectionStore.CONFLICT else "")
		if done["kind"] != CollectionStore.DONE else "Your collection is empty")


## Where a set came from, as its row says it: nothing for one typed here.
static func _from_words(from: String) -> String:
	match from:
		"rebrickable":
			return " · from Rebrickable"
		"bricklink_xml":
			return " · from a BrickLink XML"
	return ""


# --- words --------------------------------------------------------------

func _colour(code: int) -> String:
	var found: PartLibrary.BrickColor = library.color(code)
	return found.name.replace("_", " ") if found != null else "colour %d" % code


static func _comma(value: int) -> String:
	var text: String = str(value)
	var out: String = ""
	for index: int in text.length():
		if index > 0 and (text.length() - index) % 3 == 0:
			out += ","
		out += text[index]
	return out


## What the panel shows, for a browser test to read: window.brickworksCollection.
func _tell_page() -> void:
	if not OS.has_feature("web"):
		return
	var short: int = 0
	for row: Dictionary in _need_plan:
		short += int(row["short"])
	var top: Array = []
	for candidate: Dictionary in _ranked.slice(0, 5):
		top.append({"name": candidate["name"], "kind": candidate["kind"],
			"exact": float((candidate["cover"] as Dictionary)["exact"])})
	# The real sets (setsbuild): how many ranked and listed, the first rows,
	# and the time from the page asked for to them.
	var sets: Dictionary = {"view": _build_view, "listed": _sets_listed.size(), "shown": _sets_shown,
		"first_ms": _sets_first_ms, "read_ms": store.inventories.ranking_took if store.inventories != null else 0}
	if _sets_ranked != null:
		var ranked: SetRanking.Ranked = _sets_ranked
		var first: Array = []
		for n: int in _sets_listed.slice(0, 5):
			first.append({"set": ranked.of.numbers[n], "name": ranked.of.names[n], "exact": ranked.exact(n),
				"owned": ranked.owned[n], "pieces": ranked.of.pieces[n]})
		sets.merge({"ranked": ranked.of.sets, "rank_ms": ranked.took / 1000, "bytes": ranked.of.size,
			"top": first})
	JavaScriptBridge.eval("window.brickworksCollection = %s" % JSON.stringify({
		"open": visible, "page": _page, "status": _status.text if _status != null else "",
		"sets": store.collection.sets.size(), "lots": store.collection.parts.size(),
		"added": store.collection.added_lots().size(),
		"pieces": store.pieces_on_hand(), "offline": store.offline,
		"need": {"pieces": int(_need_cover.get("pieces", 0)), "owned": int(_need_cover.get("owned", 0)),
			"short": short, "lots": _need_plan.size()},
		"need_set": str(_need_real.get("set", _need_set.get("set", ""))),
		"build": {"ranked": _ranked.size(), "top": top, "sets": sets}}), true)


# --- a set as it really is (mysets, APP_UX6 #6, 2026-11-07) ----------------
#
# Most people own old sets mixed in a tub (BrickBack, brick-tidy), and many
# have a set's box or a minifigure in hand rather than its number.
#
# Add sets takes a photo: of a box, a booklet's cover or a minifigure. It
# goes to Brickognize's /predict/sets/ and /predict/figs/ at once (the same
# third party as a part's photo, said before the first the same way, the
# same choice kept), and the top three of each it found are offered under
# the row, most likely first: a set by its number, its name and year as its
# inventory here has them, and its pieces; a minifigure by BrickLink's
# number and name. One press adds it: the press, the photo, the choice.
#
# A set can be marked as having parts missing (Missing parts… on its row):
# a page of its inventory, each lot with how many of it are missing, and
# All missing and None missing for a set put back together from a tub. Kept
# with the account as the set's missing lots (api/collection.js's "missing"
# op, each from the count shown), sent 0.6 s after the last change or at
# once before any other press, as a lot's count is. The pool then counts
# only what is there (Collection.pool), so What do I need? and What can I
# build? do. Closest to whole lists the sets with parts missing by how many
# are still missing once the loose parts are counted towards each, and What
# do I need? can be asked for one of them: its missing parts less what the
# loose parts make up, with what could stand in, each part's BrickLink page
# and the BrickLink and Rebrickable lists.

## The photo's askers, by kind ("sets", "figs"), and what each said of the
## last photo: its guesses, or why it could not.
var _set_eyes: Dictionary = {}
var _set_heard: Dictionary = {}
var _set_photo: PickImage
## The set photo's question while it is up; null otherwise.
var _set_telling: BwDialog
## Where a photo's answers are offered, under the Add sets row, and the
## answers: [{"kind": "set" or "fig", "number", "name", "score", "pieces"}],
## as shown.
var _set_found: HFlowContainer
var _set_offered: Array = []

## The set whose missing parts the "set" page shows, as its entry, and its
## inventory's record.
var _marking: Dictionary = {}
var _marking_record: Dictionary = {}
var _set_title: Label
var _set_filter: LineEdit
var _set_rows: VBoxContainer
var _filter_wait: Timer
## Missing counts typed: lot key -> [{"part", "colour"}, the count its row
## shows as kept ({"qty"}), the count typed]; for [member _marks_for].
var _marks_typed: Dictionary = {}
var _marks_for: Dictionary = {}
var _mark_wait: Timer

## What do I need? asked for a set with parts missing: its entry; {} for
## the open model. The chooser lists the open model, then those sets.
var _need_set: Dictionary = {}
## What do I need? asked for a set What can I build? ranked:
## {"set": its number, "record": its inventory}; {} for none. Listed last
## in the chooser.
var _need_real: Dictionary = {}
var _need_for: OptionButton
var _need_for_row_box: HBoxContainer
var _need_for_sets: Array = []

## The most lots the set's page draws; the rest are found by its search.
const MARK_ROWS := 400


## The row under Add sets where a photo's sets and minifigures are offered,
## hidden until there are some.
func _set_found_row(page: Container) -> void:
	_set_found = HFlowContainer.new()
	_set_found.add_theme_constant_override("h_separation", 4)
	_set_found.add_theme_constant_override("v_separation", 4)
	_set_found.visible = false
	page.add_child(_set_found)
	_mark_wait = Timer.new()
	_mark_wait.one_shot = true
	_mark_wait.wait_time = 0.6
	_mark_wait.timeout.connect(func() -> void:
		await _begin()
		_end())
	add_child(_mark_wait)
	_filter_wait = Timer.new()
	_filter_wait.one_shot = true
	_filter_wait.wait_time = 0.25
	_filter_wait.timeout.connect(func() -> void:
		if _page == "set":
			_fill_set())
	add_child(_filter_wait)


## Add sets' camera: the photo goes to Brickognize, a third party, which is
## said before the first one as the bin and the loose row say it (the same
## choice, kept once). Straight from the press into the chooser, which a
## browser opens only while a press is being handled (PickImage).
func ask_set_photo() -> void:
	if _set_photo == null:
		_set_photo = PickImage.new()
		_set_photo.picked.connect(identify_set)
		_set_photo.failed.connect(func(why: String) -> void:
			if why != "no picture chosen":
				_say(why))
		add_child(_set_photo)
	if bool(ShellPrefs.value("photo_told")):
		_set_photo.ask()
		return
	if _set_telling != null:
		return
	_set_telling = BwDialog.create(self, "Find a set from a photo", ("The photo you choose is sent to Brickognize "
		+ "(brickognize.com), a third party that identifies LEGO® sets, minifigures and parts. "
		+ "Under its terms it may keep the photo and use it to train its recognition, and it is "
		+ "for personal, non-commercial use: Pro’s licence for commercial use does not "
		+ "cover it.\n\n"
		+ "Nothing is sent until you choose a photo."), "Choose a photo", "Cancel")
	var said: BwDialog.Result = await _set_telling.ask()
	_set_telling = null
	if said == BwDialog.Result.PRIMARY:
		ShellPrefs.put("photo_told", true)
		_set_photo.ask()


## The askers, made once: one for sets, one for minifigures. A probe points
## each one's url at a stand-in.
func set_eyes() -> Dictionary:
	if _set_eyes.is_empty():
		for kind: String in ["sets", "figs"]:
			var eye := Brickognize.new()
			eye.kind = kind
			eye.url = Brickognize.BASE + kind + "/"
			eye.answered.connect(func(guesses: Array) -> void: _heard(kind, guesses))
			eye.failed.connect(func(why: String) -> void: _heard(kind, why))
			add_child(eye)
			_set_eyes[kind] = eye
	return _set_eyes


## [param photo] asked about as a set and as a minifigure at once; the
## answers are offered when both are in.
func identify_set(photo: Image) -> void:
	_set_heard = {}
	_set_offered = []
	_show_offered()
	_say("Asking Brickognize what set or minifigure this is…")
	var eyes: Dictionary = set_eyes()
	for kind: String in eyes:
		(eyes[kind] as Brickognize).identify(photo)


func _heard(kind: String, said: Variant) -> void:
	_set_heard[kind] = said
	if _set_heard.size() < _set_eyes.size():
		return
	var offered: Array = []
	var why: String = ""
	var numbers := PackedStringArray()
	for asked: String in ["sets", "figs"]:
		var got: Variant = _set_heard.get(asked, [])
		if got is String:
			why = got
			continue
		for guess: Dictionary in (got as Array).slice(0, Brickognize.MOST_SETS):
			var number: String = str(guess["bricklink"]).strip_edges().to_lower()
			if asked == "sets":
				number = SetInventories.normal(number)
				numbers.append(number)
			offered.append({"kind": "set" if asked == "sets" else "fig", "number": number,
				"name": str(guess["name"]), "score": float(guess["score"]), "pieces": 0})
	# A set as its inventory here names it, with its year and pieces.
	var records: Dictionary = {}
	if not numbers.is_empty():
		records = await store.inventories.lookup(numbers)
	for one: Dictionary in offered:
		var record: Dictionary = records.get(str(one["number"]), {})
		if not record.is_empty():
			one["name"] = str(record.get("n", one["name"])) + (" (%d)" % int(record["y"]) if int(record.get("y", 0)) > 0 else "")
			for lot: Variant in record.get("p", []):
				one["pieces"] = int(one["pieces"]) + int((lot as Array)[2])
	# Whichever kind Brickognize is surer of first, each kind best first,
	# and the top three of them: a box's photo draws a stray minifigure at
	# 0.3 now and then (mysets' live photos), offered after its set's three
	# only to be passed over.
	var best: Dictionary = {}
	for one: Dictionary in offered:
		best[one["kind"]] = maxf(float(best.get(one["kind"], 0.0)), float(one["score"]))
	offered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["kind"] != b["kind"]:
			return float(best[a["kind"]]) > float(best[b["kind"]])
		return float(a["score"]) > float(b["score"]))
	_set_offered = offered.slice(0, Brickognize.MOST_SETS)
	_show_offered()
	if not offered.is_empty():
		_say("Brickognize's guesses, most likely first: choose the one it is")
	elif not why.is_empty():
		_say(why)
	else:
		_say("Brickognize saw no set or minifigure it knows: try the box's front")


## The photo's answers, each a button that adds it.
func _show_offered() -> void:
	if _set_found == null:
		return
	for child: Node in _set_found.get_children():
		_set_found.remove_child(child)
		child.queue_free()
	for n: int in 6:
		_controls.erase("collection_sets_found_%d" % n)
	_set_found.visible = not _set_offered.is_empty()
	if _set_offered.is_empty():
		return
	var said: Label = _label("From your photo:", 11, 0.6)
	said.clip_text = false
	_set_found.add_child(said)
	for n: int in _set_offered.size():
		var one: Dictionary = _set_offered[n]
		var pick := Button.new()
		pick.focus_mode = Control.FOCUS_NONE
		pick.add_theme_font_size_override("font_size", 11)
		var sure: int = roundi(100.0 * float(one["score"]))
		if one["kind"] == "fig":
			pick.text = "Minifigure %s %s · %d%%" % [one["number"], str(one["name"]).left(40), sure]
			pick.tooltip_text = "Add this minifigure; its parts are not counted"
		else:
			pick.text = "%s %s · %d%%" % [one["number"], str(one["name"]).left(40), sure]
			pick.tooltip_text = ("Add this set: %s pieces" % _comma(int(one["pieces"]))) if int(one["pieces"]) > 0 \
				else "Add this set; no inventory of it is here, so it adds no parts"
		pick.pressed.connect(add_offered.bind(n))
		_set_found.add_child(pick)
		_controls["collection_sets_found_%d" % n] = pick


## What a photo was answered with, as offered: for a probe to read.
func offered() -> Array:
	return _set_offered.duplicate(true)


## The photo's answer [param at] added: a set by its number, a minifigure
## by BrickLink's. Returns what went wrong, "" when it was added.
func add_offered(at: int) -> String:
	if at < 0 or at >= _set_offered.size():
		return "no such choice"
	var one: Dictionary = _set_offered[at]
	_say("Adding %s…" % one["number"])
	await _begin()
	var result: Dictionary
	if one["kind"] == "fig":
		result = await store.add({"from": "figs", "figs": [{"fig": one["number"], "name": one["name"]}]})
	else:
		result = await store.add({"from": "sets", "text": str(one["number"]), "mode": "add"})
	_end()
	if not str(result["error"]).is_empty():
		_say(str(result["error"]))
		return str(result["error"])
	_set_offered = []
	_show_offered()
	_say("Added %s %s" % [one["number"], one["name"]])
	return ""


## A set's row on What I own: Missing parts… to mark which are, or how many
## are when some are.
func _set_row_marks(row: Container, entry: Dictionary, pieces: int) -> void:
	if pieces <= 0:
		return
	var marked: int = 0
	for lot: Dictionary in Collection.missing_lots(entry):
		marked += int(lot["qty"])
	var mark: Button = _small(_button(row, "%d missing…" % marked if marked > 0 else "Missing parts…",
		mark_set.bind(entry), "collection_mark_" + str(entry["set"]),
		"Mark the parts this set is missing: only what is there is counted"))
	if marked > 0:
		mark.add_theme_color_override("font_color", Look.ACCENT)
	if not _controls.has("collection_mark_first"):
		_controls["collection_mark_first"] = mark


## The pieces in the copies kept built, of the sets whose inventories are known.
func _built_pieces() -> int:
	var kept: Dictionary = store.collection.kept_built(store.records)
	var pieces: int = 0
	for number: String in kept:
		pieces += int(kept[number]["pieces"])
	return pieces


## A set's Built mark, on its first row on What I own (keptbuilt): one press
## marks it kept built on a shelf, so its parts are left out of My bricks,
## What can I build? and a design from the person's own parts; pressed again,
## it is taken apart and they count again. With more than one copy, each
## press marks one more of them built, and after the last none are: every
## copy of the number together, as edit_collection's built= counts them.
func _built_mark(row: Container, number: String) -> void:
	var copies: int = store.collection.copies_of(number)
	if copies <= 0:
		return
	var built: int = _built_count(number)
	var mark := Button.new()
	mark.toggle_mode = true
	mark.button_pressed = built > 0
	mark.focus_mode = Control.FOCUS_NONE
	mark.text = "Built %d of %d" % [built, copies] if copies > 1 and built > 0 else "Built"
	mark.tooltip_text = ("Kept built on a shelf: its parts are left out of My bricks, What can I build? "
		+ "and a design from your parts. Press again when it is taken apart") if copies == 1 \
		else ("How many of your copies stand built: each press marks one more, and after the last, none. "
		+ "A built copy's parts are left out of My bricks, What can I build? and a design from your parts")
	if built > 0:
		mark.add_theme_color_override("font_color", Look.ACCENT)
		mark.add_theme_color_override("font_pressed_color", Look.ACCENT)
	_small(mark)
	mark.pressed.connect(func() -> void: mark_built(number))
	row.add_child(mark)
	_controls["collection_built_" + number] = mark
	if not _controls.has("collection_built_first"):
		_controls["collection_built_first"] = mark


## How many copies of set [param number] are kept built, as shown.
func _built_count(number: String) -> int:
	var built: int = 0
	for entry: Dictionary in store.collection.entries_of(number):
		built += Collection.built_of(entry)
	return built


## The Built mark of set [param number] pressed: one copy more kept built, or
## none once all were (one copy: built, then apart). Made at the account
## from the count shown; what went wrong is said and returned, "" when done.
## Each press made is kept to take back ([method undo_built]).
func mark_built(number: String) -> String:
	await _begin()
	var copies: int = store.collection.copies_of(number)
	var was: int = _built_count(number)
	var now: int = 0 if was >= copies else was + 1
	var done: Dictionary = await store.set_built([{"set": number, "was": was, "built": now}])
	_end()
	if done["kind"] != CollectionStore.DONE:
		_say(str(done["said"]))
		_fill_own()
		return str(done["said"])
	_built_done.append({"set": number, "was": was, "now": now, "account": _account_id()})
	_say(_built_words(number, now, copies))
	return ""


## The Built presses made here, the last last: {"set", "was", "now",
## "account"} each. Ctrl+Z with My collection open takes back the last
## (kbreview finding 4: Built had no undo).
var _built_done: Array = []


## The last Built press taken back, while My collection is open: the same
## op the other way round at the account ({was: now, built: was}), so the
## counts are as they were before it, and what it says is returned; "" when
## there is no press to take back, or the panel is shut, and Undo is the
## model's. Refused like a press when the marks moved on since (another
## device): said, and the collection shown as it is.
func undo_built() -> String:
	if not is_visible_in_tree() or _built_done.is_empty():
		return ""
	var last: Dictionary = _built_done.pop_back()
	if str(last["account"]) != _account_id():
		_built_done.clear()
		return ""
	var number: String = str(last["set"])
	await _begin()
	var done: Dictionary = await store.set_built([{"set": number, "was": int(last["now"]),
		"built": int(last["was"])}])
	_end()
	if done["kind"] != CollectionStore.DONE:
		var said_back: String = "Undid nothing: somebody else changed %s since" % _named(number) \
			if done["kind"] == CollectionStore.CONFLICT else str(done["said"])
		_say(said_back)
		_fill_own()
		return said_back
	var words: String = "Undid: %s" % _built_words(number, int(last["was"]), store.collection.copies_of(number))
	_say(words)
	return words


## Who is signed in, so a press is never taken back on another account.
func _account_id() -> String:
	return store.account.user_id if store != null and store.account != null else ""


## Set [param number] with its name, as the Built words name it.
func _named(number: String) -> String:
	var record: Dictionary = store.records.get(number, {})
	return "%s %s" % [number, str(record["n"])] if record.has("n") else number


## What a Built mark now says of set [param number]: [param now] of its
## [param copies] kept built.
func _built_words(number: String, now: int, copies: int) -> String:
	var named: String = _named(number)
	if now == 0:
		return "%s taken apart: its parts count as yours to build with again" % named
	if copies == 1:
		return "%s kept built: its parts are left out of what you build with" % named
	return "%s: %d of %d kept built, their parts left out of what you build with" % [named, now, copies]


## Every set in the collection saved as a file a shop reads back: "csv", a
## Rebrickable sets list, or "xml", a BrickLink XML (Collection.sets_csv,
## sets_xml), each with the copies kept built. What was done is said and
## returned.
func save_sets(kind: String) -> String:
	var mine: Collection = store.collection
	if mine.copies_of_all() == 0:
		_say("No sets to save: add them on What I own first")
		return "no sets"
	var text: String = mine.sets_csv() if kind == "csv" else mine.sets_xml()
	var line: String = await Download.save(text, "brickworks_my_sets." + kind,
		"text/csv" if kind == "csv" else "application/xml")
	_say(line)
	return line


## Closest to whole, first on What I own: the sets with parts missing, the
## fewest still missing first once the loose parts are counted towards each.
func _closest_rows() -> void:
	# The rows' buttons by name are this filling's: the last one's are gone.
	for named: Variant in _controls.keys():
		if str(named).begins_with("collection_mark_") or str(named).begins_with("collection_needs_"):
			_controls.erase(named)
	var listed: Array = store.collection.closest_to_whole(store.records, library)
	if listed.is_empty():
		return
	_own_rows.add_child(_label("Closest to whole", 12, 0.6))
	for whole: Dictionary in listed:
		var entry: Dictionary = whole["entry"]
		var record: Dictionary = whole["record"]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		var short: Label = _label(str(int(whole["short"])), 12, 1.0, 40.0)
		short.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		short.add_theme_color_override("font_color", Look.ACCENT)
		row.add_child(short)
		row.add_child(_label(str(entry["set"]), 12, 0.55, 90.0))
		var words: Label = _label("%s — %d of %d pieces missing" % [str(record.get("n", "")),
			int(whole["short"]), int(whole["pieces"])]
			+ ("; your loose parts make up %d of the %d marked" % [int(whole["loose"]), int(whole["marked"])]
				if int(whole["loose"]) > 0 else ""), 12)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.tooltip_text = words.text
		row.add_child(words)
		_small(_button(row, "What it needs", need_for_set.bind(entry), "collection_needs_" + str(entry["set"]),
			"What do I need? for this set: its missing parts, less what your loose parts make up"))
		row.set_meta("whole", whole)
		_own_rows.add_child(row)


## The sets Closest to whole lists, in its order, for a probe to read.
func closest_listed() -> PackedStringArray:
	var out := PackedStringArray()
	for child: Node in _own_rows.get_children():
		if child.has_meta("whole"):
			out.append(str((child.get_meta("whole") as Dictionary)["entry"]["set"]))
	return out


## The minifigures on What I own, by BrickLink's number and name, each with
## its BrickLink page and Remove.
func _fig_rows(mine: Collection) -> void:
	var figs: Array = mine.sets.filter(func(entry: Dictionary) -> bool: return Collection.is_fig(entry))
	if figs.is_empty():
		return
	# A minifigure kept as {"set": "fig-NNNNNN", "fig": true}, as the site's
	# gallery and profile keep one: a figure's card, never a set's. Its parts
	# are not counted: no list of what is in each is here.
	var section: Control = _section("Minifigures", Counted.of(figs.size(), "minifigure", "minifigures"))
	section.tooltip_text = "Their parts are not counted: no list of what is in each is here"
	_own_rows.add_child(section)
	var grid: HFlowContainer = _card_grid()
	_own_rows.add_child(grid)
	for entry: Dictionary in figs:
		var number: String = str(entry["set"])
		var card: PanelContainer = _set_card_shell(number, str(entry.get("name", "")), number)
		card.set_meta("entry", entry)
		card.set_meta("fig", entry)
		var column: VBoxContainer = card.get_child(0)
		var owned := HBoxContainer.new()
		owned.theme_type_variation = &"ButtonRow"
		column.add_child(owned)
		var counted := Label.new()
		counted.name = "Owned"
		counted.text = Counted.of(int(entry["qty"]), "copy", "copies")
		counted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		owned.add_child(counted)
		# Remove in the card's ••• menu, as a set's card has it.
		var opens := Button.new()
		opens.name = "More"
		opens.text = "•••"
		opens.theme_type_variation = &"StepperButton"
		opens.tooltip_text = "Remove"
		opens.focus_mode = Control.FOCUS_NONE
		owned.add_child(opens)
		var acts := MenuRows.new()
		opens.add_child(acts)
		var title: String = str(entry.get("name", number))
		opens.pressed.connect(func() -> void: acts.open_at(opens, title))
		_small(_button(acts, "Remove", _remove_set.bind(entry), "", "Take this minifigure out of your collection"))
		_as_menu_rows(acts)
		grid.add_child(card)


## A section's head on What I own: its name, and how many, quiet.
func _section(title: String, count: String) -> Control:
	var head := HBoxContainer.new()
	head.theme_type_variation = &"TitleRow"
	var named := Label.new()
	named.theme_type_variation = &"SectionHeader"
	named.text = title
	head.add_child(named)
	var counted := Label.new()
	counted.theme_type_variation = &"PanelNote"
	counted.text = count
	counted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(counted)
	return head


## The buttons made into [param menu] (a card's •••) as its rows: the
## menu's row look (ListRow), its words at the left, the menu put away by a
## press. Each keeps its name for a check and its own words (Built 1 of 2,
## 3 missing…).
func _as_menu_rows(menu: MenuRows) -> void:
	for child: Node in menu.get_children():
		var row := child as Button
		if row == null:
			continue
		row.theme_type_variation = &"ListRow"
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.toggle_mode = false
		row.remove_theme_font_size_override("font_size")
		row.size_flags_vertical = Control.SIZE_FILL
		row.pressed.connect(menu.close)


## The cards' grid: as many across as the page has room for.
func _card_grid() -> HFlowContainer:
	var grid := HFlowContainer.new()
	grid.theme_type_variation = &"ButtonFlow"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return grid


# --- a set's missing parts -------------------------------------------------

func _set_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	page.add_child(top)
	_button(top, "‹ What I own", func() -> void: _show("own"), "collection_mark_back")
	_set_title = Label.new()
	_set_title.add_theme_font_size_override("font_size", 13)
	_set_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_set_title)
	_button(top, "All missing", func() -> void: mark_all(true), "collection_mark_all",
		"Every part missing, to count back in what you find")
	_button(top, "None missing", func() -> void: mark_all(false), "collection_mark_none",
		"Nothing missing: the set is whole")
	var note: Label = _label("How many of each part are missing. What do I need? and What can I build? count only "
		+ "what is there, and loose parts you add count towards the set.", 11, 0.55)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.clip_text = false
	page.add_child(note)
	_set_filter = LineEdit.new()
	_set_filter.placeholder_text = "Find a part in the set: its number, name or colour"
	_set_filter.clear_button_enabled = true
	_set_filter.add_theme_font_size_override("font_size", 12)
	_set_filter.text_changed.connect(func(_text: String) -> void: _filter_wait.start())
	page.add_child(_set_filter)
	_controls["collection_mark_search"] = _set_filter
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 9)
	page.add_child(columns)
	var missing: Label = _label("missing", 11, 0.5, 64.0)
	missing.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	columns.add_child(missing)
	columns.add_child(_label("", 11, 0.5, 15.0))
	columns.add_child(_label("part", 11, 0.5, 74.0))
	var named: Label = _label("name", 11, 0.5)
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(named)
	columns.add_child(_label("colour", 11, 0.5, 150.0))
	columns.add_child(_label("in the set", 11, 0.5, 70.0))
	_set_rows = _scrolled(page)
	return page


## Missing parts… pressed: the set's page, its lots each with how many are
## missing.
func mark_set(entry: Dictionary) -> void:
	_marking = entry
	_marking_record = store.records.get(str(entry["set"]), {})
	_set_filter.text = ""
	_show("set")


## The entry [param entry] is now, as the collection keeps it: {} when it
## is no longer there.
func _entry_now(entry: Dictionary) -> Dictionary:
	if entry.is_empty():
		return {}
	for one: Dictionary in store.collection.sets:
		if str(one["set"]) == str(entry["set"]) and str(one.get("src", "")) == str(entry.get("src", "")) \
				and not Collection.is_fig(one):
			return one
	return {}


## The set's lots: [{"part", "colour", "count"}], its copies counted, by name
## then colour, as the parts list puts a part's colours together.
func _set_lots(entry: Dictionary, record: Dictionary) -> Array:
	var times: int = maxi(1, int(entry.get("qty", 1)))
	var lots: Array = []
	for row: Variant in record.get("p", []):
		var lot: Array = row
		var info: PartLibrary.PartInfo = library.parts.get(library.resolve(str(lot[0])))
		# Sorted by the words a person reads: LDraw's marks before a name
		# ("=" a moved part's) left out, and parts the library lacks last
		# (mysets' first picture put two of them, by number, at the top).
		var named: String = PartWords.english(info.name) if info != null else str(lot[0])
		lots.append({"part": str(lot[0]), "colour": int(lot[1]), "count": int(lot[2]) * times,
			"name": named, "known": info != null, "sort": named.to_lower()})
	lots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["known"] != b["known"]:
			return bool(a["known"])
		if a["sort"] != b["sort"]:
			return str(a["sort"]) < str(b["sort"])
		return _colour(int(a["colour"])) < _colour(int(b["colour"])))
	return lots


func _fill_set() -> void:
	_clear_rows(_set_rows)
	var entry: Dictionary = _entry_now(_marking)
	if entry.is_empty() or _marking_record.is_empty():
		_set_title.text = "That set is no longer in your collection."
		return
	_marking = entry
	var whole: Dictionary = store.collection.wholeness(entry, _marking_record, library)
	_set_title.text = "%s %s: %s of %s pieces missing" % [str(entry["set"]), str(_marking_record.get("n", "")),
		_comma(int(whole["marked"])), _comma(int(whole["pieces"]))]
	var words: PackedStringArray = _set_filter.text.strip_edges().to_lower().split(" ", false)
	var shown: int = 0
	var lots: Array = _set_lots(entry, _marking_record)
	for n: int in lots.size():
		var lot: Dictionary = lots[n]
		var said: String = ("%s %s %s" % [lot["part"], lot["name"], _colour(int(lot["colour"]))]).to_lower()
		if not Array(words).all(func(word: String) -> bool: return said.contains(word)):
			continue
		if shown >= MARK_ROWS:
			_set_rows.add_child(_label("…and more lots: find them above", 12, 0.5))
			break
		shown += 1
		_set_rows.add_child(_mark_row(entry, lot))


## A lot of the set: how many are missing (changed in place), its part and
## colour, and how many the set has.
func _mark_row(entry: Dictionary, lot: Dictionary) -> HBoxContainer:
	var row: HBoxContainer = _part_row(str(lot["part"]), int(lot["colour"]), "")
	var kept: Dictionary = {"qty": Collection.missing_count(entry, str(lot["part"]), int(lot["colour"]))}
	var key: String = JSON.stringify([str(lot["part"]), int(lot["colour"])])
	var typed: Array = _marks_typed.get(key, [])
	if not typed.is_empty():
		kept = typed[1]
	var count := SpinBox.new()
	count.min_value = 0
	count.max_value = int(lot["count"])
	count.step = 1
	count.value = int(typed[2]) if not typed.is_empty() else int(kept["qty"])
	count.select_all_on_focus = true
	count.tooltip_text = "How many of this part are missing"
	var asked: Dictionary = {"part": str(lot["part"]), "colour": int(lot["colour"])}
	count.value_changed.connect(func(value: float) -> void: _mark_typed(entry, asked, kept, int(value)))
	_count_box(row, count)
	if int(count.value) > 0:
		(row.get_node(^"Name") as Label).add_theme_color_override("font_color", Look.ACCENT)
	var of: Label = PartsTable._cell("of %d" % int(lot["count"]), 70.0, &"PanelNote")
	row.add_child(of)
	row.set_meta("mark", {"part": lot["part"], "colour": lot["colour"], "count": lot["count"]})
	return row


## The lots' rows on the set's page, each with its lot (meta "mark") and its
## missing count as its first child, for a probe to set as a person does.
func mark_rows() -> Array[HBoxContainer]:
	var out: Array[HBoxContainer] = []
	for child: Node in _set_rows.get_children():
		if child is HBoxContainer and (child as HBoxContainer).has_meta("mark"):
			out.append(child)
	return out


func _mark_typed(entry: Dictionary, lot: Dictionary, kept: Dictionary, count: int) -> void:
	var key: String = JSON.stringify([lot["part"], int(lot["colour"])])
	if count == int(kept["qty"]) and not _marks_typed.has(key):
		return
	# Another set's marks still waiting go first.
	if not _marks_for.is_empty() and not _marks_typed.is_empty() \
			and (str(_marks_for["set"]) != str(entry["set"]) or str(_marks_for.get("src", "")) != str(entry.get("src", ""))):
		await _begin()
		_end()
	_marks_for = entry
	_marks_typed[key] = [lot, kept, count]
	_mark_wait.start()


## The missing counts typed, sent: each from the count its row showed as
## kept. Refused when any is no longer that, and the set shown as it is.
func _send_marks() -> void:
	_mark_wait.stop()
	var lots: Array = []
	var rows: Array = []
	for key: String in _marks_typed:
		var typed: Array = _marks_typed[key]
		if int(typed[2]) == int((typed[1] as Dictionary)["qty"]):
			continue
		lots.append({"part": typed[0]["part"], "colour": int(typed[0]["colour"]),
			"was": int((typed[1] as Dictionary)["qty"]), "qty": int(typed[2])})
		rows.append(typed)
	var entry: Dictionary = _marks_for
	_marks_typed.clear()
	if lots.is_empty():
		return
	var done: Dictionary = await _mark_change(entry, lots)
	if done["kind"] == CollectionStore.DONE:
		for typed: Array in rows:
			(typed[1] as Dictionary)["qty"] = int(typed[2])
	_say_marked(entry, done)


## The account's "missing" op for [param entry]'s set, in changes of at
## most 2,000 lots.
func _mark_change(entry: Dictionary, lots: Array) -> Dictionary:
	var done: Dictionary = {"kind": CollectionStore.DONE, "said": "", "body": {}}
	for from: int in range(0, lots.size(), 2000):
		var body: Dictionary = {"op": "missing", "set": str(entry["set"]), "lots": lots.slice(from, from + 2000)}
		if not str(entry.get("src", "")).is_empty():
			body["src"] = str(entry["src"])
		done = await store.change(body)
		if done["kind"] != CollectionStore.DONE:
			break
	return done


func _say_marked(entry: Dictionary, done: Dictionary) -> void:
	if done["kind"] != CollectionStore.DONE:
		_say(str(done["said"]))
		return
	var now: Dictionary = _entry_now(entry)
	var marked: int = 0
	for lot: Dictionary in Collection.missing_lots(now):
		marked += int(lot["qty"])
	_say("%s is whole: nothing marked missing" % str(entry["set"]) if marked == 0
		else "%s: %s marked missing" % [str(entry["set"]), Counted.of(marked, "piece")])


## All missing ([param missing]), to count back in what is found, or none.
func mark_all(missing: bool) -> String:
	await _begin()
	var entry: Dictionary = _entry_now(_marking)
	if entry.is_empty() or _marking_record.is_empty():
		_end()
		return "that set is no longer in your collection"
	var lots: Array = []
	var listed: Dictionary = {}
	for lot: Dictionary in _set_lots(entry, _marking_record):
		var now: int = Collection.missing_count(entry, str(lot["part"]), int(lot["colour"]))
		var want: int = int(lot["count"]) if missing else 0
		listed[JSON.stringify([str(lot["part"]), int(lot["colour"])])] = true
		if now != want:
			lots.append({"part": lot["part"], "colour": int(lot["colour"]), "was": now, "qty": want})
	# A lot marked that the set's inventory no longer lists goes too.
	for lot: Dictionary in Collection.missing_lots(entry):
		if not missing and not listed.has(JSON.stringify([str(lot["part"]), int(lot["colour"])])):
			lots.append({"part": lot["part"], "colour": int(lot["colour"]), "was": int(lot["qty"]), "qty": 0})
	var done: Dictionary = {"kind": CollectionStore.DONE, "said": "", "body": {}}
	if not lots.is_empty():
		done = await _mark_change(entry, lots)
	_end()
	_say_marked(entry, done)
	return str(done["said"])


# --- What do I need? for a set ---------------------------------------------

func _need_for_row(page: Container) -> void:
	_need_for_row_box = HBoxContainer.new()
	_need_for_row_box.add_theme_constant_override("separation", 8)
	_need_for_row_box.visible = false
	page.add_child(_need_for_row_box)
	_need_for = OptionButton.new()
	_need_for.add_theme_font_size_override("font_size", 12)
	_need_for.tooltip_text = "What to check: the open model, or a set you own with parts missing"
	_need_for.item_selected.connect(func(at: int) -> void:
		_need_set = {} if at <= 0 or at > _need_for_sets.size() else _need_for_sets[at - 1]
		# The set What can I build? asked for is the last row.
		if at <= _need_for_sets.size():
			_need_real = {}
		_fill_need()
		_tell_page())
	_need_for_row_box.add_child(_need_for)
	_controls["collection_need_for"] = _need_for


## What do I need? for [param entry]'s set: Closest to whole's What it needs.
func need_for_set(entry: Dictionary) -> void:
	_need_set = entry
	_show("need")


## The chooser's rows: the open model, then the sets with parts missing,
## closest to whole first; the one asked for chosen.
func _fill_need_for() -> void:
	var listed: Array = store.collection.closest_to_whole(store.records, library)
	_need_for_sets = listed.map(func(whole: Dictionary) -> Dictionary: return whole["entry"])
	_need_for_row_box.visible = not listed.is_empty() or not _need_real.is_empty()
	_need_for.clear()
	var model: String = bar.model_name() if bar != null else ""
	_need_for.add_item("The open model: %s" % model if not model.is_empty() else "The open model")
	var chosen: int = 0
	for n: int in listed.size():
		var whole: Dictionary = listed[n]
		var entry: Dictionary = whole["entry"]
		_need_for.add_item("%s %s: %d missing" % [str(entry["set"]), str((whole["record"] as Dictionary).get("n", "")),
			int(whole["short"])])
		if not _need_set.is_empty() and str(entry["set"]) == str(_need_set["set"]) \
				and str(entry.get("src", "")) == str(_need_set.get("src", "")):
			chosen = n + 1
	if not _need_real.is_empty():
		_need_for.add_item("%s %s" % [str(_need_real["set"]), str((_need_real["record"] as Dictionary).get("n", ""))])
		if _need_set.is_empty():
			chosen = _need_for.item_count - 1
	_need_for.select(chosen)


## What do I need? for the set asked for, when one is: its inventory against
## what is there towards it. False when it is for the open model.
func _fill_need_for_set() -> bool:
	_fill_need_for()
	if _need_set.is_empty():
		return false
	var entry: Dictionary = _entry_now(_need_set)
	var record: Dictionary = store.records.get(str(_need_set["set"]), {})
	if entry.is_empty() or record.is_empty() or Collection.missing_lots(entry).is_empty():
		_need_set = {}
		_fill_need_for()
		return false
	_need_set = entry
	var needs: Dictionary = Collection.set_needs(entry, record, library)
	var there: Dictionary = store.collection.toward_set(entry, record, library)
	_need_stock = Collection.set_stock(entry, record, library)
	_need_cover = Collection.coverage(needs, there)
	_need_plan = Collection.plan(needs, there, library)
	var whole: Dictionary = store.collection.wholeness(entry, record, library)
	var title: String = "%s %s" % [str(entry["set"]), str(record.get("n", ""))]
	if _need_plan.is_empty():
		_need_heading.text = "%s: whole, with your loose parts making up all %d pieces marked missing." % [
			title, int(whole["marked"])]
	else:
		var short: int = 0
		for row: Dictionary in _need_plan:
			short += int(row["short"])
		_need_heading.text = "%s: %s pieces, %s there. Missing: %s pieces in %d lots%s." % [title,
			_comma(int(_need_cover["pieces"])), _comma(int(_need_cover["owned"])), _comma(short), _need_plan.size(),
			"; your loose parts make up %d of the %d marked" % [int(whole["loose"]), int(whole["marked"])]
				if int(whole["loose"]) > 0 else ""]
	var shown: int = 0
	for row: Dictionary in _need_plan:
		if shown >= MOST_ROWS:
			_need_rows.add_child(_label("…and %d more lots" % (_need_plan.size() - shown), 12, 0.5))
			break
		shown += 1
		_need_rows.add_child(_need_row(row))
	return true


## What do I need?'s lists are named for: the set asked for, or the model.
func _need_name() -> String:
	if not _need_set.is_empty():
		return str(_need_set["set"])
	if not _need_real.is_empty():
		return str(_need_real["set"])
	var named: String = bar.model_name() if bar != null else "model"
	return named if not named.is_empty() else "model"


## What What do I need? lists, for a probe to read: [{"part", "colour",
## "short"}], and what it is for ("set": the number, "" for the model).
func need_listed() -> Dictionary:
	var rows: Array = []
	for row: Dictionary in _need_plan:
		rows.append({"part": str(row["part"]), "colour": int(row["colour"]), "short": int(row["short"])})
	return {"set": str(_need_set.get("set", _need_real.get("set", ""))), "rows": rows}


# --- where each part is kept (partplaces, APP_UX9 #14, 2026-11-17) ---------
#
# A page of What I own's, with no tab, as a set's missing parts are: every
# part and colour the collection holds (Collection.held_keys: its loose
# lots, and its sets' inventories, a set kept built too), each with the
# place it is kept, typed into its row. Many at once: the find keeps the
# rows a number, a name, a colour or a place answers ("1x2 plate", "red",
# "drawer 3"), and Put them there gives every one of them, drawn or not, the
# place typed beside it, in one change. A places CSV goes out and comes
# back (Collection.places_csv, read_places_csv), which is how a spreadsheet
# a builder already keeps of their drawers comes in.

var _places_open: Button
var _places_title: Label
var _places_note: Label
var _places_find: LineEdit
var _places_sort: OptionButton
var _places_put: LineEdit
var _places_put_button: Button
## Asked before more than one part is taken off its place: one press of
## the put button with nothing typed would forget them all, and there is
## no undo for a place. Up while asked; null otherwise.
var _confirm_take_off: BwDialog
## Asked before Put them there moves parts already kept somewhere else; its
## third answer puts only those kept nowhere. Up while asked; null otherwise.
var _confirm_move: BwDialog
## Set while the rows are drawn again: a field taken out then is not the
## person leaving it, and sends nothing (ppreview F1).
var _places_refilling: bool = false
var _places_rows: VBoxContainer
var _places_wait: Timer
## The rows the find keeps, in the order shown: [{"key", "part", "colour",
## "count", "place", "name"}].
var _places_shown: Array = []


func _places_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	page.add_child(top)
	_button(top, "‹ What I own", func() -> void: _show("own"), "collection_places_back")
	_places_title = Label.new()
	_places_title.add_theme_font_size_override("font_size", 13)
	_places_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_places_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_places_title)
	_places_note = _label("", 11, 0.55)
	_places_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_places_note.clip_text = false
	page.add_child(_places_note)

	var finding := HBoxContainer.new()
	finding.add_theme_constant_override("separation", 8)
	page.add_child(finding)
	_places_find = LineEdit.new()
	_places_find.placeholder_text = "Find: a part's number, its name, a colour, or a place"
	_places_find.clear_button_enabled = true
	_places_find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_places_find.add_theme_font_size_override("font_size", 12)
	_places_find.text_changed.connect(func(_text: String) -> void: _places_wait.start())
	finding.add_child(_places_find)
	_controls["collection_places_find"] = _places_find
	_places_sort = OptionButton.new()
	_places_sort.add_theme_font_size_override("font_size", 12)
	_places_sort.add_item("By part")
	_places_sort.add_item("By place")
	_places_sort.tooltip_text = "In the order of the parts, or of the places they are kept, as a walk round them takes"
	_places_sort.item_selected.connect(func(_at: int) -> void: _fill_places())
	finding.add_child(_places_sort)
	_controls["collection_places_sort"] = _places_sort

	var putting := HBoxContainer.new()
	putting.add_theme_constant_override("separation", 8)
	page.add_child(putting)
	_places_put = _field(putting, "drawer 3", false, "collection_places_put")
	# No max_length: one cuts a paste short without a word ("compartment
	# 1234" kept as "…123", another drawer); over MOST_PLACE is said instead,
	# and refused with words as the account refuses it (ppreview F2).
	_places_put.text_submitted.connect(func(_text: String) -> void: put_pressed())
	_places_put.text_changed.connect(func(text: String) -> void:
		_say_put()
		_say_long(text))
	_places_put_button = _button(putting, "Put them there", put_pressed, "collection_places_put_go",
		"Every part the find keeps, shown or not, kept in the place typed; with none typed, taken off their places")
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	putting.add_child(spacer)
	_button(putting, "Save places as CSV", save_places, "collection_places_save",
		"Every place kept, as a spreadsheet: part, colour, place. Read back here with Places CSV…")
	_button(putting, "Places CSV…", func() -> void:
		_picking = "places_csv"
		_picker.ask(".csv,.txt"), "collection_places_read",
		"A spreadsheet of where parts are kept, with a Part, a Colour and a Place column: each place it names is "
		+ "set, and the rest stay")
	var booklet := CheckBox.new()
	booklet.text = "Say where each is kept in the booklet"
	booklet.tooltip_text = ("The booklet's parts boxes name the place under each part (\"from drawer 3\"). "
		+ "Turn it off for a booklet made for others")
	booklet.add_theme_font_size_override("font_size", 12)
	booklet.button_pressed = bool(ShellPrefs.value("booklet_places"))
	booklet.toggled.connect(func(on: bool) -> void: ShellPrefs.put("booklet_places", on))
	page.add_child(booklet)
	_controls["collection_places_booklet"] = booklet

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 9)
	page.add_child(columns)
	var have: Label = _label("to build", 11, 0.5, 64.0)
	have.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	columns.add_child(have)
	columns.add_child(_label("", 11, 0.5, 15.0))
	columns.add_child(_label("part", 11, 0.5, 74.0))
	var named: Label = _label("name", 11, 0.5)
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(named)
	columns.add_child(_label("colour", 11, 0.5, 150.0))
	columns.add_child(_label("kept in", 11, 0.5, PLACE_WIDE))
	_places_rows = _scrolled(page)
	_places_wait = Timer.new()
	_places_wait.one_shot = true
	_places_wait.wait_time = 0.25
	_places_wait.timeout.connect(_fill_places)
	add_child(_places_wait)
	return page


## How wide a row's place is.
const PLACE_WIDE := 150.0


## Where it's kept… pressed: the places page.
func open_places() -> void:
	_places_find.text = ""
	_show("places")


## Every part and colour the collection holds, with its count to build with
## and its place, and every one placed that it holds no more: [{"key",
## "part", "colour", "count", "place", "name", "held"}], by part (name, then
## colour) or by place ([method Collection.place_less], those with none
## last). A place outlives the last lot of its part and colour (taken out,
## its set removed, an import or a Rebrickable fetch that replaced them),
## so it is found again when the part comes back: listed with "held" false,
## to be seen and taken off (ppreview F4).
func places_listed() -> Array:
	var mine: Collection = store.collection
	var rows: Array = []
	var held: Dictionary = mine.held_keys(store.records, library)
	var keys: Dictionary = held.duplicate()
	for key: String in mine.places:
		keys[key] = true
	for key: String in keys:
		var part: String = Collection.part_of(key)
		var info: PartLibrary.PartInfo = library.parts.get(part)
		var named: String = PartWords.english(info.name) if info != null else part
		rows.append({"key": key, "part": part, "colour": Collection.colour_of(key), "held": held.has(key),
			"count": int(store.on_hand.get(key, 0)), "place": str(mine.places.get(key, "")),
			"name": named, "sort": named.to_lower() if info != null else "~" + part})
	var by_place: bool = _places_sort != null and _places_sort.selected == 1
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if by_place and str(a["place"]) != str(b["place"]):
			return Collection.place_less(str(a["place"]), str(b["place"]))
		if str(a["sort"]) != str(b["sort"]):
			return str(a["sort"]) < str(b["sort"])
		return str(a["key"]) < str(b["key"]))
	return rows


## The rows [param said] answers: a part's number, name or colour as the
## parts list's find takes them (SelectBy), or words of the place.
func _places_kept_by(rows: Array, said: String) -> Array:
	var words: String = said.strip_edges()
	if words.is_empty():
		return rows
	var colours: Dictionary = {}
	for row: Dictionary in rows:
		colours[int(row["colour"])] = true
	var wanted: SelectBy.Wanted = SelectBy.wanted(library, words, colours)
	var lower: String = words.to_lower()
	return rows.filter(func(row: Dictionary) -> bool:
		return wanted.takes(str(row["part"]), int(row["colour"])) or str(row["place"]).to_lower().contains(lower))


func _fill_places() -> void:
	if _places_rows == null or _page != "places":
		return
	var mine: Collection = store.collection
	var rows: Array = places_listed()
	_places_shown = _places_kept_by(rows, _places_find.text)
	var placed: int = 0
	var gone: int = 0
	for row: Dictionary in rows:
		if not bool(row["held"]):
			gone += 1
		elif not str(row["place"]).is_empty():
			placed += 1
	var counted: String = Counted.of(rows.size() - gone, "part and colour", "parts and colours")
	_places_title.text = "Where it's kept — %d of %s placed" % [placed, counted] if gone == 0 \
		else "Where it's kept — %d of %s placed, and %d you own none of now" % [placed, counted, gone]
	# An older build's copy on this device keeps no places: said, not shown
	# as none (partplaces' older-build check).
	_places_note.text = ("Where it's kept is not in the copy on this device: a Brickworks from before places wrote it. "
		+ "It comes back from your account once Brickworks can be reached.") if store.offline and not mine.places_read \
		else ("A drawer, a box, a tray: where you keep each part and colour you own, your sets' parts with them. The "
		+ "parts list sorts by it, and the booklet's parts boxes say it.")
	_say_put()
	# The rows are drawn again on every change, a place kept in one of them
	# too: the field the person is in gets the focus back, with what they
	# typed and not yet kept, and taking it out sends nothing (ppreview F1:
	# it sent the place a second time, from the place first shown, and said
	# nothing was changed).
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var typing: Dictionary = {}
	for line: HBoxContainer in place_rows():
		var field: LineEdit = line.get_child(line.get_child_count() - 1)
		if field == focused:
			typing = {"key": str((line.get_meta("place") as Dictionary)["key"]), "text": field.text,
				"shown": str(field.get_meta("shown")), "caret": field.caret_column}
	_places_refilling = true
	_clear_rows(_places_rows)
	_places_refilling = false
	for n: int in _places_shown.size():
		if n >= MOST_ROWS:
			_places_rows.add_child(_label("…and %d more: find them above, or put them all somewhere at once"
				% (_places_shown.size() - n), 12, 0.5))
			break
		_places_rows.add_child(_place_row(_places_shown[n]))
	if not typing.is_empty():
		_refocus_place(typing)
	_tell_page()


## The field of [param typing]'s part and colour given the focus back after
## the rows were drawn again, as the person left it: the place they typed
## and have not kept, from the place it showed then, so a change made
## meanwhile elsewhere is still a conflict and not overwritten.
func _refocus_place(typing: Dictionary) -> void:
	for line: HBoxContainer in place_rows():
		if str((line.get_meta("place") as Dictionary)["key"]) != str(typing["key"]):
			continue
		var field: LineEdit = line.get_child(line.get_child_count() - 1)
		if Collection.place_text(str(typing["text"])) != str(typing["shown"]):
			field.text = str(typing["text"])
			field.set_meta("shown", str(typing["shown"]))
		field.grab_focus()
		# Not all of it chosen, as a click into it chooses it: the person
		# goes on typing where they were.
		field.deselect()
		field.caret_column = mini(int(typing["caret"]), field.text.length())
		return


## Put them there's words: how many it puts where.
func _say_put() -> void:
	if _places_put_button == null:
		return
	var place: String = Collection.place_text(_places_put.text)
	if place.is_empty():
		var placed: int = _placed_shown()
		_places_put_button.text = "Take the %d shown off their places" % placed
		_places_put_button.disabled = placed == 0
	else:
		# Those held: one the collection holds no more takes no new place.
		var holding: int = _places_shown.filter(func(row: Dictionary) -> bool: return bool(row["held"])).size()
		_places_put_button.text = "Put the %d shown there" % holding
		_places_put_button.disabled = holding == 0


## How many of the parts shown are kept somewhere.
func _placed_shown() -> int:
	return _places_shown.filter(func(row: Dictionary) -> bool: return not str(row["place"]).is_empty()).size()


## The rows shown that Put them there gives [param place]: those the
## collection holds, not kept there already (one it holds no more takes no
## new place; the account refuses it).
func _put_rows(place: String) -> Array:
	return _places_shown.filter(func(row: Dictionary) -> bool:
		return bool(row["held"]) and str(row["place"]) != place)


## The put button, or Enter in its field: the parts shown put in the place
## typed, asked first when that moves any already kept somewhere else
## (_confirm_move), unless the one row shown is all it changes; with none
## typed, more than one taken off their places only once the person says so
## (_confirm_take_off).
func put_pressed() -> void:
	var place: String = Collection.place_text(_places_put.text)
	if place.length() > Collection.MOST_PLACE:
		_say(LONG_REFUSED % [Collection.MOST_PLACE, place.length()])
		return
	if _confirm_take_off != null or _confirm_move != null:
		return
	if place.is_empty():
		var placed: int = _placed_shown()
		if placed > 1:
			# No undo for a place: the danger role, the keys on Cancel.
			_confirm_take_off = BwDialog.create(self, "Take them off their places",
				("Forget where these %d parts and colours are kept? Save places as CSV "
				+ "first to keep a copy.") % placed, "Take them off", "Cancel")
			_confirm_take_off.danger = true
			var taking: BwDialog.Result = await _confirm_take_off.ask()
			_confirm_take_off = null
			if taking == BwDialog.Result.PRIMARY:
				put_places_shown()
			return
		put_places_shown()
		return
	var putting: Array = _put_rows(place)
	var moved: int = putting.filter(func(row: Dictionary) -> bool: return not str(row["place"]).is_empty()).size()
	if moved > 0 and _places_shown.size() > 1:
		var nowhere: int = putting.size() - moved
		_confirm_move = BwDialog.create(self, "Move parts kept elsewhere",
			("%d of the %d parts and colours shown are kept somewhere else already. Move "
			+ "them to “%s” too?") % [moved, putting.size(), place], "Move all %d" % putting.size(), "Cancel")
		# The other way on: only those kept nowhere, the others left put.
		if nowhere > 0:
			_confirm_move.extra_text = "Only the %d kept nowhere" % nowhere
		_confirm_move.width = 460.0
		var moving: BwDialog.Result = await _confirm_move.ask()
		_confirm_move = null
		if moving == BwDialog.Result.PRIMARY:
			put_places_shown()
		elif moving == BwDialog.Result.EXTRA:
			put_places_shown(true)
		return
	put_places_shown()


## Over [constant Collection.MOST_PLACE] characters, as the place is typed:
## said at once, not cut short.
func _say_long(text: String) -> void:
	var length: int = Collection.place_text(text).length()
	if length > Collection.MOST_PLACE:
		_say(LONG_TYPED % [Collection.MOST_PLACE, length])


## A place too long, as it is typed, and as Enter or Put them there is
## refused (api/collection.js placeText's words).
const LONG_TYPED := "A place is at most %d characters, and that is %d"
const LONG_REFUSED := "Nothing was kept: a place is at most %d characters, and that is %d"


## A part and colour's row: how many there are to build with, its picture's
## colour, number, name and colour, and its place, typed in and kept when
## Enter is pressed or the field is left. One the collection holds no more
## is drawn faint, its place there to be taken off.
func _place_row(row: Dictionary) -> HBoxContainer:
	var line: HBoxContainer = _part_row(str(row["part"]), int(row["colour"]), str(int(row["count"])))
	var place := LineEdit.new()
	place.text = str(row["place"])
	place.placeholder_text = "—"
	place.custom_minimum_size = Vector2(PLACE_WIDE, 0)
	place.add_theme_font_size_override("font_size", 12)
	place.select_all_on_focus = true
	if bool(row["held"]):
		place.tooltip_text = "Where you keep it: a drawer, a box, a tray. Kept with your account"
	else:
		line.modulate = Color(1, 1, 1, 0.6)
		place.tooltip_text = ("You own none of it now. Its place is kept for when it comes back: empty it and "
			+ "press Enter to take it off")
	# The place this field shows as kept: the place it sends, from the moment
	# it sends it, so Enter and then the field left send it once.
	place.set_meta("shown", str(row["place"]))
	place.text_submitted.connect(func(_text: String) -> void: _keep_place(place, row))
	place.focus_exited.connect(func() -> void: _keep_place(place, row))
	place.text_changed.connect(_say_long)
	line.add_child(place)
	line.set_meta("place", row)
	return line


## [param field]'s place kept, when it says other than the place it shows
## as kept: Enter pressed, or the field left. Not while the rows are drawn
## again (the person did not leave it); over MOST_PLACE characters, or a new
## place on a part the collection holds no more, refused with words.
func _keep_place(field: LineEdit, row: Dictionary) -> void:
	if _places_refilling:
		return
	var typed: String = Collection.place_text(field.text)
	var was: String = str(field.get_meta("shown"))
	# Enter, then the field let go (FocusGuard), is one try: a place refused
	# on Enter is not said again as the field is left.
	if typed == was or str(field.get_meta("refused", "")) == typed:
		return
	if typed.length() > Collection.MOST_PLACE:
		field.set_meta("refused", typed)
		_say(LONG_REFUSED % [Collection.MOST_PLACE, typed.length()])
		return
	if not bool(row["held"]) and not typed.is_empty():
		field.set_meta("refused", typed)
		_say("%s in %s takes no new place: you own none of it now" % [row["part"],
			_colour(int(row["colour"]))])
		return
	field.set_meta("shown", typed)
	var done: Dictionary = await set_place(str(row["part"]), int(row["colour"]), was, typed)
	# Not kept: the field sends it again when next left or Entered, unless
	# the rows were drawn again meanwhile from the account.
	if done["kind"] != CollectionStore.DONE and is_instance_valid(field) and str(field.get_meta("shown")) == typed:
		field.set_meta("shown", was)


## The places' rows, each with its row (meta "place").
func place_rows() -> Array[HBoxContainer]:
	var out: Array[HBoxContainer] = []
	for child: Node in _places_rows.get_children():
		if child is HBoxContainer and (child as HBoxContainer).has_meta("place"):
			out.append(child)
	return out


## One part and colour kept in [param place] ("" takes it off), from the
## place its row showed ([param was]).
func set_place(part: String, colour: int, was: String, place: String) -> Dictionary:
	return await _set_places([{"part": part, "colour": colour, "was": was, "place": Collection.place_text(place)}])


## Put them there: every row the find keeps, drawn or not, kept in the
## place typed (none: taken off), in one change; with [param only_unplaced],
## those kept nowhere alone.
func put_places_shown(only_unplaced: bool = false) -> Dictionary:
	var place: String = Collection.place_text(_places_put.text)
	var asked: Array = []
	for row: Dictionary in _places_shown if place.is_empty() else _put_rows(place):
		if str(row["place"]) == place or (only_unplaced and not str(row["place"]).is_empty()):
			continue
		asked.append({"part": row["part"], "colour": row["colour"], "was": row["place"], "place": place})
	if asked.is_empty():
		_say("Every one shown is kept there already" if not place.is_empty() else "None shown is kept anywhere")
		return {"kind": CollectionStore.DONE, "said": ""}
	return await _set_places(asked)


## Places set at the account, a change at a time in turn with the rest
## (CollectionStore.set_places), [constant MOST_PLACE_CHANGES] a change;
## what was done or refused, said.
func _set_places(asked: Array) -> Dictionary:
	for one: Dictionary in asked:
		if str(one["place"]).length() > Collection.MOST_PLACE:
			_say(LONG_REFUSED % [Collection.MOST_PLACE, str(one["place"]).length()])
			return {"kind": CollectionStore.REFUSED, "said": "too long"}
	await _begin()
	var done: Dictionary = {"kind": CollectionStore.DONE, "said": ""}
	var made: int = 0
	for from: int in range(0, asked.size(), MOST_PLACE_CHANGES):
		done = await store.set_places(asked.slice(from, from + MOST_PLACE_CHANGES))
		if done["kind"] != CollectionStore.DONE:
			break
		made += mini(MOST_PLACE_CHANGES, asked.size() - from)
	_end()
	if done["kind"] != CollectionStore.DONE:
		_say(("%d set, then: " % made if made > 0 else "") + str(done["said"]))
	elif asked.size() == 1:
		var one: Dictionary = asked[0]
		_say("%s in %s kept in “%s”" % [one["part"], _colour(int(one["colour"])), one["place"]]
			if not str(one["place"]).is_empty() else "%s in %s taken off its place" % [one["part"],
			_colour(int(one["colour"]))])
	else:
		var place: String = str(asked[0]["place"])
		var counted: String = Counted.of(asked.size(), "part and colour", "parts and colours")
		_say("%s kept in “%s”" % [counted, place] if not place.is_empty() else "%s taken off their places" % counted)
	return done


## The most places one change sets (api/collection.js MOST_PLACE_CHANGES).
const MOST_PLACE_CHANGES := 5000


## Save places as CSV: every place kept (Collection.places_csv).
func save_places() -> String:
	var mine: Collection = store.collection
	if mine.places.is_empty():
		_say("No places to save: type where parts are kept first")
		return "no places"
	var line: String = await Download.save(mine.places_csv(library), "brickworks_places.csv", "text/csv")
	_say(line)
	return line


## A places CSV read: each place it names set, from the place shown, for the
## parts and colours the collection holds; the rest said and left out. What
## it does not name stays where it is.
func read_places(text: String) -> Dictionary:
	var read: Dictionary = Collection.read_places_csv(text, library)
	var mine: Collection = store.collection
	var held: Dictionary = mine.held_keys(store.records, library)
	var asked: Array = []
	var not_held := PackedStringArray()
	for one: Dictionary in read["places"]:
		var key: String = Collection.key_of(str(one["part"]), int(one["colour"]), library)
		var was: String = str(mine.places.get(key, ""))
		if was == str(one["place"]):
			continue
		# A part held no more takes no new place, but its place comes off
		# with an empty one (ppreview F4).
		if not held.has(key) and not str(one["place"]).is_empty():
			not_held.append("%s in %s" % [one["part"], _colour(int(one["colour"]))])
			continue
		asked.append({"part": Collection.part_of(key), "colour": Collection.colour_of(key), "was": was,
			"place": one["place"]})
	var left := PackedStringArray(read["bad"])
	if not not_held.is_empty():
		left.append("%s not in your collection (%s%s)" % [Counted.of(not_held.size(), "part", "parts"),
			", ".join(not_held.slice(0, 3)), ", …" if not_held.size() > 3 else ""])
	var done: Dictionary = {"kind": CollectionStore.DONE, "said": ""}
	if not asked.is_empty():
		done = await _set_places(asked)
	var words: String = ("%s read: %s set, the rest as they were" % [Counted.of((read["places"] as Array).size(),
		"place"), Counted.of(asked.size(), "place")]) if done["kind"] == CollectionStore.DONE else str(done["said"])
	if not left.is_empty():
		words += " — left out: " + "; ".join(left.slice(0, 4)) + ("; …" if left.size() > 4 else "")
	_say(words)
	return {"done": done, "set": asked.size(), "left": left}

