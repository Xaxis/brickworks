## The studio's first screen for somebody signed in (studiostart, docs/PLAN.md
## row 1), in place of the example car: where they left off and what came
## back from everyone else, each one tap from the model.
##
##   Continue: the models they saved last, here or on any device the
##     account keeps them from (CloudModels), opened with one tap.
##   This week's quick build (api/_prompts.js): its template opened as their
##     own copy with one tap, as its page's Start does.
##   What came back on their models: comments (one on a part opens the model
##     with the part lit), photos of builds and remixes, newest first, read
##     without marking anything read (api/people.js ?op=studio_start).
##   The gallery: its own first page, and a search, each model opened as a
##     copy of their own (Main._start_copy, as Open in Brickworks makes one).
##
## Studio's start page and Fusion's home do the first two; no CAD tells its
## builder what came back from the people who saw the model, and none opens
## the gallery inside the editor. Every CAD but this one starts a returning
## builder where it starts a stranger.
##
## Over the model, on a scrim: one click on the scrim, Escape, a shortcut or
## the model changed by anyone (a part put down, Claude building) puts it
## away, and it never comes back by itself in that tab. Its own tick says
## whether the studio opens on it (ShellPrefs "studio_start").
class_name StudioStart
extends Control

## The card's widest, and the width under which it is one column, as a
## phone's sheet.
const WIDEST := 960.0
const NARROW := 700.0
const StudioLook := preload("res://src/ui/studio/studio_look.gd")
## How many of each it shows.
const CONTINUE_MOST := 4
const CAME_MOST := 5
const FOUND_MOST := 6
## The models' pictures, 4:3 as the gallery's cards.
const PICTURE := Vector2(176, 132)
const SMALL := Vector2(56, 42)
## A search typed is asked for once the typing stops this long.
const TYPED_WAIT := 0.45
## The most a search says, as the gallery's own (api/share.js ?op=list q).
const SEARCH_MOST := 100
## A file's head read for its link: its metas come before its first part.
const HEAD_LINES := 400
## The line under the title. Somebody here the first time is welcomed by
## FirstWelcome instead (Main._welcome), its three doors.
const BACK_LEAD := "Pick up where you left off, or see what came back from other builders."

## Who, and what everything is asked through (Main sets them).
var shared: SharedModels
var store: ModelStore
var account: Account
## Fetches the models' pictures (ModelLibrary.fetch).
var pictures: ModelLibrary
## The parts' geometry, for a picture of a model with none stored (Main's).
var library: PartLibrary
## What each choice does (Main's): open_saved(path), copy(id), came(item),
## begin_new().
var open_saved: Callable = Callable()
var copy: Callable = Callable()
var came_wanted: Callable = Callable()
## Told what came back as it is listed, the rows' items (Main's: the pins of
## a model a row is on a part of, asked for before the row is pressed).
var came_listed: Callable = Callable()
var begin_new: Callable = Callable()
## The first house this device saved, opened and put in the village (Main's:
## village_wanted(path); FirstBuild.put_in_village_later), for the offer at
## What came back's head while it is not in ([method _house_offer]).
var village_wanted: Callable = Callable()
## The next guided build (nextbuild, docs/APP_UX16.md F4): whether it is
## offered now (Main's: FirstBuild.next_offerable, the house done and the car
## neither done nor skipped), and beginning it (FirstBuild.begin_next), for
## the row at What came back's head ([method _offer_next]).
var next_offered: Callable = Callable()
var next_wanted: Callable = Callable()

## Put away: by a choice made, or by the person ("closed", "chosen").
signal closed(how: String)

## When it was shown, and when it first held three real things (a model of
## theirs, a notice, the week's build, a gallery model), in ticks; -1 till then.
var shown_ms: int = -1
var filled_ms: int = -1
## What the server said ({ready, came, prompt}; signed out {prompt, links}),
## and how asking went: "" not asked, "asking", "ok", "out" (answered for
## somebody signed out: the week's build and this browser's links), "away"
## (it could not be asked, or did not answer).
var answer: Dictionary = {}
var asked: String = ""
## Signed out, What came back's rows: this browser's links (AskedCopy), each
## {id, name, how ("made" its Share made it, "copied" a version made of it),
## views, remixes, counted (the counts read)}.
var links: Array = []
## The gallery's models shown, and what they were found for.
var found: Array = []
var found_for: String = ""
var finding: String = ""
## The models listed in Continue: {name, path, bricks, modified, link}.
var models: Array = []
## The saved models open in this window's tabs with work their files do not
## hold, by the file's path: {"bricks": the parts as the tab holds them,
## "work": the file that work is kept in, its autosave} (Main, as it opens
## this). Continue shows such a model as it was left, never as last saved:
## "My first house · 8 parts" and the saved picture stood over the 12 parts
## left on the plate, which Continue then showed (uxaudit12 #7).
var left_as: Dictionary = {}
## The last choice made, for a check: {what, id, path}.
var chosen: Dictionary = {}

## Each saved file's link as read: path -> [modified, link].
static var _links: Dictionary = {}
## Each picture fetched: address -> Texture2D (null: none there).
static var _covers: Dictionary = {}

var _scrim: Panel
var _card: PanelContainer
var _scroll: ScrollContainer
## What the card holds, in its scroll: its height the card's at a desk (_lay).
var _column: VBoxContainer
## Under the scrolled body on a phone's sheet: New model and Open…
var _foot: VBoxContainer
var _title: Label
## The line under the title: what the screen is for, to whom it is shown.
var _lead: Label
var _close: Button
var _new: Button
var _open_button: Button
## The account's links ([method _ask_mine]), and their title.
var _shared_title: Label
var _shared_grid: GridContainer
## The account's links as api/share.js ?op=mine lists them, newest first:
## {id, name, parts, updated_at}.
var mine: Array = []
## Whom it welcomes back by name ([method show_person]), "" for none.
var person_name: String = ""
## File, Open, and the account's link opened as their own (Main sets them).
var open_file: Callable = Callable()
var open_own: Callable = Callable()
var _continue: GridContainer
## Continue's heading: only over something to continue, or coming. Over
## nothing it headed the line "Nothing saved yet" (uxaudit8 #9).
var _continue_title: Label
## Where Continue says it has nothing (a BwStateRow), under its grid.
var _continue_none: VBoxContainer
var _middle: GridContainer
var _prompt_box: VBoxContainer
var _came_list: VBoxContainer
var _search: LineEdit
var _found_title: Label
var _found_grid: GridContainer
## Where the gallery says it found nothing or could not be reached (a BwStateRow).
var _found_said: VBoxContainer
var _keep: CheckBox
var _typed: Timer
var _named: Dictionary = {}
var _bringing: bool = false
var _finding: bool = false
var _found_ok: bool = false
var _asked_ms: int = -1000000
var _found_ms: int = -1000000
## On a phone or a tablet (Main, by TouchSizing.size_panel, which grows its
## text to points): how much a desktop unit of text has grown, so its tiles
## and rows keep room for their words. 1 on a desktop.
var text_k: float = 1.0
## What was asked before it showed (prepare) is shown as it is when younger
## than this; older, it is asked again.
const FRESH_MS := 60000
## A model with no stored picture is drawn from its file (ModelThumbnail's
## drawing, on a worker), this many pixels square, and kept here by the
## file's hash, so it is drawn once a change and not once a visit.
const DRAWN_AT := "user://thumbnails/"
const DRAWN_SIZE := 176
## How long a tile waits for a model still on its way from the account, and
## for the parts of its drawing still on their way over the wire.
const COMING_MS := 120000
## How often a drawing held for its parts looks whether they have come, beside
## the library's word of each (PartLibrary.fetched).
const HELD_LOOK_S := 3.0
const FACE := 40.0
## Pictures drawn this run, by the file's hash; what waits to be drawn
## ([rect, path, since]), one at a time.
var _drawn: Dictionary = {}
var _drawing: Array = []
var _draw_running: bool = false
var _shapes_read: bool = false
## Drawings held until the parts they lack have come, by the model file:
## path -> {rect, parts (part id -> true), since}. A tile shows its model
## whole, or nothing yet: a drawing with parts still coming was a broken
## house on a phone's return visit (APP_UX13 returnvisit), and the timers
## that drew it again held the tile in a lambda after the tile was gone
## ("Lambda capture at index 0 was freed").
var _held: Dictionary = {}
## Parts the library could not get: a drawing waits for them no longer.
var _not_coming: Dictionary = {}
## Continue's buildings, for the browser checks: how many, and the last few
## (why, when, ms after the screen was shown, and how each tile got its
## picture: "kept" a tile whose model was there already, "at once", "waits").
var _built: int = 0
var _builds: Array = []
var _held_timer: Timer
## The header's pieces, which a phone lays out in two rows (_lay).
var _head: HBoxContainer
var _titles: VBoxContainer
var _head_gap: Control
var _under_head: VBoxContainer
## The one next thing, under the title (returnnext, docs/APP_UX16.md F5): the
## next guided build while one waits (the car's card), else this week's
## quick build (the week's own box, moved up from beside What came back),
## else nothing here, and Continue leads. Its button is the screen's one
## primary. [member lead_is] says which: "next", "prompt" or "continue".
var _lead_slot: VBoxContainer
var lead_is: String = ""
## One quiet line of what this device has made ([method made_line]), under
## the Your models heading in [member _models_head]. Hidden with nothing to
## say, and with the heading where no model is listed.
var _made: Label
var _models_head: VBoxContainer
## The models saved on this device and their parts, as ModelStore last
## listed them ([method set_models]).
var _made_models: int = 0
var _made_parts: int = 0


func _ready() -> void:
	name = "StudioStart"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# In the system's theme of the moment, light or dark, as every dialog is
	# (BwDialog): the frame's retheme redresses it with the app. Its card,
	# dim, words, rows, tiles and buttons are the theme's roles; it drew a
	# dark card of its own, which stood dark over a light studio on every
	# return visit (themefaces).
	theme = BwTheme.surface_theme()
	BwTheme.follows(self)
	_scrim = Panel.new()
	_scrim.theme_type_variation = &"Scrim"
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.gui_input.connect(func(event: InputEvent) -> void:
		var press: InputEventMouseButton = event as InputEventMouseButton
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if (press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT) \
				or (touch != null and touch.pressed):
			close("closed"))
	add_child(_scrim)
	_card = PanelContainer.new()
	_card.name = "StudioStartCard"
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.theme_type_variation = &"Dialog"
	add_child(_card)
	# Its body scrolls over its foot: on a phone's sheet New model and Open…
	# stand there, one to a line under the thumb (_lay).
	var outer := VBoxContainer.new()
	outer.theme_type_variation = &"ButtonStack"
	_card.add_child(outer)
	_scroll = BwScroll.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_scroll)
	_foot = VBoxContainer.new()
	_foot.name = "StudioStartFoot"
	_foot.theme_type_variation = &"ButtonStack"
	_foot.visible = false
	outer.add_child(_foot)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 14)
	_scroll.add_child(column)

	# The title beside its two buttons, which stay their own height: on a
	# phone the buttons have the row to themselves and the words go under
	# them, the width of the card (_lay).
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 10)
	column.add_child(_head)
	_titles = VBoxContainer.new()
	_titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titles.add_theme_constant_override("separation", 2)
	_head.add_child(_titles)
	_head_gap = Control.new()
	_head_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head_gap.visible = false
	_head.add_child(_head_gap)
	_under_head = VBoxContainer.new()
	_under_head.visible = false
	column.add_child(_under_head)
	_title = _label("Welcome back", 21, &"DialogTitle")
	_titles.add_child(_title)
	_lead = _label(BACK_LEAD, 13, &"StatusText", true)
	_titles.add_child(_lead)
	_new = _button("New model", false)
	_new.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_new.tooltip_text = "An empty baseplate"
	_new.pressed.connect(func() -> void:
		_chose({"what": "new"})
		if begin_new.is_valid():
			begin_new.call())
	_head.add_child(_new)
	# Open beside New, as File, Open does it: a builder on a new device has
	# a file of theirs to hand more often than a model kept here (uxaudit7 #8:
	# Ctrl+O under the first-visit card did nothing).
	_open_button = _button("Open…", false)
	_open_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_open_button.tooltip_text = "A model saved here, or a file"
	_open_button.pressed.connect(func() -> void:
		_chose({"what": "open"})
		if open_file.is_valid():
			open_file.call())
	_head.add_child(_open_button)
	_name("start_open", _open_button)
	# The system's close, as every dialog's x (BwDialog.close_control): it
	# was a "×" at 22, off the type scale, on faces of its own (uxaudit E1).
	_close = BwDialog.close_control(func() -> void: close("closed"),
		"Put this away (Esc): the model is behind it")
	# Its x in the middle of a phone's 44-point square (_lay).
	_close.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.add_child(_close)
	_name("start_new", _new)
	_name("start_close", _close)

	_lead_slot = VBoxContainer.new()
	_lead_slot.name = "StartLead"
	_lead_slot.theme_type_variation = &"ButtonStack"
	_lead_slot.visible = false
	column.add_child(_lead_slot)

	# Their models, headed "Your models" as File › Open heads them, with the
	# quiet line of what this device has made under the heading as its own
	# line, the way the title has its lead (backpolish: "Continue" over a
	# button "Continue “My first car”" said it twice, and the line, between
	# the lead's card and the heading, read as that card's caption).
	_models_head = VBoxContainer.new()
	_models_head.name = "StartModelsHead"
	_models_head.add_theme_constant_override("separation", 2)
	column.add_child(_models_head)
	_continue_title = _section("Your models")
	_models_head.add_child(_continue_title)
	_made = _label("", 12, &"StatusText", true)
	_made.name = "StartMade"
	_made.visible = false
	_models_head.add_child(_made)
	_continue = GridContainer.new()
	_continue.add_theme_constant_override("h_separation", 12)
	_continue.add_theme_constant_override("v_separation", 12)
	column.add_child(_continue)
	_continue_none = VBoxContainer.new()
	_continue_none.visible = false
	column.add_child(_continue_none)

	# The models they shared, the account's links, each opened as their own
	# with its link (Main._start_own): on a new device the account's models
	# are those it kept and those it shared. Hidden while there are none.
	_shared_title = _section("Shared by you")
	_shared_title.visible = false
	column.add_child(_shared_title)
	_shared_grid = GridContainer.new()
	_shared_grid.add_theme_constant_override("h_separation", 12)
	_shared_grid.add_theme_constant_override("v_separation", 12)
	_shared_grid.visible = false
	column.add_child(_shared_grid)

	_middle = GridContainer.new()
	_middle.add_theme_constant_override("h_separation", 18)
	_middle.add_theme_constant_override("v_separation", 14)
	column.add_child(_middle)
	_prompt_box = VBoxContainer.new()
	_prompt_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The room between a heading and its card as the theme's role, the next
	# build's card and What came back the same (returnnext).
	_prompt_box.theme_type_variation = &"ButtonStack"
	_middle.add_child(_prompt_box)
	var came_side := VBoxContainer.new()
	came_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	came_side.theme_type_variation = &"ButtonStack"
	_middle.add_child(came_side)
	came_side.add_child(_section("What came back on your models"))
	_came_list = VBoxContainer.new()
	_came_list.add_theme_constant_override("separation", 4)
	came_side.add_child(_came_list)

	column.add_child(_section("Find in the gallery"))
	var search_row := HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 8)
	column.add_child(search_row)
	_search = LineEdit.new()
	_search.name = "StudioStartSearch"
	_search.placeholder_text = "Search: a tug, a castle, a 6-wide car…"
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# On the size scale (BwTokens.HEIGHTS) in the field's own words, its
	# Search beside it as tall: given 34 and 14-unit words, both stood 34,
	# off it (lookrules, once a walk reached Welcome back; reds21).
	_search.custom_minimum_size = Vector2(0, BwTokens.HEIGHTS.md)
	_search.clear_button_enabled = true
	_search.text_submitted.connect(func(_words: String) -> void: _find_now())
	_search.text_changed.connect(func(_words: String) -> void: _typed.start())
	search_row.add_child(_search)
	var go := _button("Search", false)
	go.pressed.connect(_find_now)
	search_row.add_child(go)
	_name("start_search", _search)
	_name("start_search_go", go)
	_typed = Timer.new()
	_typed.one_shot = true
	_typed.wait_time = TYPED_WAIT
	_typed.timeout.connect(_find_now)
	add_child(_typed)
	_found_title = _label("", 12, &"StatusText")
	column.add_child(_found_title)
	_found_grid = GridContainer.new()
	_found_grid.add_theme_constant_override("h_separation", 12)
	_found_grid.add_theme_constant_override("v_separation", 12)
	column.add_child(_found_grid)
	_found_said = VBoxContainer.new()
	_found_said.visible = false
	column.add_child(_found_said)

	_keep = CheckBox.new()
	_keep.text = "Open the studio on this screen"
	_keep.focus_mode = Control.FOCUS_NONE
	_keep.add_theme_font_size_override("font_size", 12)
	_keep.button_pressed = str(ShellPrefs.value("studio_start")) != "off"
	_keep.toggled.connect(func(on: bool) -> void: ShellPrefs.put("studio_start", "on" if on else "off"))
	column.add_child(_keep)
	_name("start_keep", _keep)

	resized.connect(_lay)
	# At a desk the card is as tall as what it holds (_lay): laid again as
	# that changes (a skeleton's place filled, a row of models come).
	_column = column
	column.minimum_size_changed.connect(_lay, CONNECT_DEFERRED)
	_fill_prompt()
	_fill_came()


## Shown, with [param saved] (ModelStore.Entry, newest first) in Continue,
## and what the server says asked for at once. [param bringing]: the
## account's models are on their way to this device (CloudModels), and
## set_models lists them when they are here.
func open(saved: Array, bringing: bool = false) -> void:
	shown_ms = Time.get_ticks_msec()
	filled_ms = -1
	visible = true
	_begin_grace()
	# Over whatever was laid out after it (a phone's bars).
	move_to_front()
	_bringing = bringing
	_lay()
	set_models(saved, "shown")
	# The car may have begun, or ended, since it was last up.
	_fill_lead()
	_ask_mine()
	var now: int = Time.get_ticks_msec()
	if (asked == "ok" or asked == "out") and now - _asked_ms < FRESH_MS:
		_fill_prompt()
		_fill_came()
	elif asked != "asking":
		_ask()
	if _finding and finding.is_empty():
		pass
	elif found_for.is_empty() and _found_ok and now - _found_ms < FRESH_MS:
		_fill_found(true)
	else:
		_find("")


## Asked before it shows (Main, as the studio starts): what came back, the
## week's build and the gallery's first page, beside the model's open, so
## they are there when it does.
func prepare() -> void:
	if asked.is_empty():
		_ask()
	if not _finding and found.is_empty():
		_find("")


## Nobody signed in now, or somebody else: what was asked as them goes.
func forget() -> void:
	close("signed out")
	asked = ""
	answer = {}
	links = []
	_asked_ms = -1000000
	mine = []
	_fill_mine()
	show_person(null)


## Somebody signed in while it is up. Since the studio is anybody's (BUILD
## FIRST, 12-09) it can open before anybody is known: asked then as nobody
## ("out"), it shows the week's build and this browser's links, and is asked
## again as them once the account says who it is.
func signed_in() -> void:
	if not visible or account == null or not account.signed_in() or asked == "ok":
		return
	# Their links (Shared by you) asked now, though a signed-out ask is still
	# on its way: that one is asked again as them when it lands (_ask).
	_ask_mine()
	if asked != "asking":
		_ask()


## Welcomed back by name, as the account's profile says it ({name, handle},
## AccountPanel.person): "Welcome back, Ann". With none, "Welcome back".
func show_person(person: Variant) -> void:
	var said: Dictionary = person if person is Dictionary else {}
	person_name = str(said.get("name", said.get("handle", ""))).strip_edges()
	if _title != null:
		_title.text = "Welcome back" if person_name.is_empty() else "Welcome back, %s" % person_name


## The account's links (api/share.js ?op=mine), newest first, for Shared by
## you; nothing signed out or when it cannot be asked.
func _ask_mine() -> void:
	if shared == null or account == null or not account.signed_in():
		mine = []
		_fill_mine()
		return
	var token: String = await account.access_token()
	if token.is_empty():
		return
	var got: Dictionary = await shared.mine(token)
	var body: Variant = got.get("body")
	var listed: Array = []
	if int(got.get("code", 0)) == 200 and body is Dictionary and (body as Dictionary).get("shared") is Array:
		for one: Variant in (body as Dictionary)["shared"]:
			if listed.size() >= CONTINUE_MOST:
				break
			if one is Dictionary and bool((one as Dictionary).get("published", true)) \
					and SharedModels.is_id(str((one as Dictionary).get("id", ""))):
				listed.append(one)
	mine = listed
	_fill_mine()


func _fill_mine() -> void:
	if _shared_grid == null:
		return
	_clear(_shared_grid)
	_shared_title.visible = not mine.is_empty()
	_shared_grid.visible = not mine.is_empty()
	var n: int = 0
	for one: Dictionary in mine:
		var id: String = str(one.get("id", ""))
		var parts: Variant = one.get("parts")
		var facts: String = "%s · %s" % [_parts_words(int(parts) if parts is float or parts is int else 0),
			_ago_iso(str(one.get("updated_at", "")))]
		var tile: Button = _tile(str(one.get("name", "")), facts, "", PICTURE)
		_shared_picture(tile.find_child("Shown", true, false) as TextureRect, one)
		tile.tooltip_text = tr("Open “%s” to build on it: Publish updates its link") % str(one.get("name", ""))
		tile.pressed.connect(func() -> void:
			_chose({"what": "shared", "id": id})
			if open_own.is_valid():
				open_own.call(id))
		_shared_grid.add_child(tile)
		_name("start_shared_%d" % n, tile)
		n += 1
	_counted()
	_lay()


## A share's own picture on its Shared by you tile, as the gallery's card and
## its page show it: its card's (/m/<id>.webp), else its page's (the row's
## image, /m/<id>.png); one with no picture at all, or none to be had, wears
## the quiet brick mark on the card's ground ([method _mark_into]), never an
## empty box (the lead, 12-10: the tiles stood as blank grey boxes).
func _shared_picture(shown: TextureRect, one: Dictionary) -> void:
	if shown == null:
		return
	# The one its row says it has (card_picture): a link with no .webp was asked
	# for one first, a 404, before its page's picture.
	var picture: String = card_picture(one)
	if picture.is_empty():
		_mark_into(shown)
		return
	BwSkeleton.cover(shown.get_parent() as Control, 6.0)
	# Its page's, where its row says it has one: the row names it either way.
	var page: String = _address_of(one.get("image")) if one.get("has_image") != false else ""
	_picture_into(shown, picture, func() -> void:
		if not page.is_empty() and page != picture:
			_picture_into(shown, page, _mark_into.bind(shown))
		else:
			_mark_into(shown))


## How tall the brick mark stands on a tile with no picture, in units.
const MARK_TALL := 40.0


## [param shown]'s tile given the quiet brick mark (BwLineIcons' brick, the
## status words' ink) at its own size in the middle of the card's ground,
## drawn at the window's pixels: a model with no picture to show.
func _mark_into(shown: TextureRect) -> void:
	if not is_instance_valid(shown):
		return
	BwSkeleton.clear(shown.get_parent() as Control)
	var pixels: int = maxi(roundi(MARK_TALL * Icons.density(self)), 1)
	var drawn := Image.new()
	if drawn.load_svg_from_string(BwLineIcons.svg("brick", 24), float(pixels) / 24.0) != OK:
		return
	var mark := ImageTexture.create_from_image(drawn)
	mark.set_size_override(Vector2i(roundi(MARK_TALL), roundi(MARK_TALL)))
	shown.texture = mark
	shown.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	shown.self_modulate = Color(BwTokens.colour("ink_soft", BwTheme.dark), 0.7)
	shown.set_meta("mark", true)


## Continue from the account's list (CloudModels.listed), newest first,
## while its models are on their way to this device: each opens once it is
## here (Main's open_saved waits for it).
func set_listed(listed: Array) -> void:
	if not models.is_empty():
		return
	for one: Variant in listed:
		if models.size() >= CONTINUE_MOST:
			break
		if not one is Dictionary:
			continue
		var name: String = str((one as Dictionary).get("name", ""))
		if name.is_empty():
			continue
		var parts: Variant = (one as Dictionary).get("parts")
		models.append({"name": name, "path": ModelStore.saved_path(name),
			"bricks": int(parts) if parts is float or parts is int else 0,
			"modified": int(Time.get_unix_time_from_datetime_string(str((one as Dictionary).get("saved_at", "")).left(19))),
			"coming": true})
	_fill_continue("listed")


## Continue's models: [param saved] as ModelStore lists them, its first
## few, each tile its file drawn ([method _continue_shown]).
## [param why]: what asked, a look at the account by default (Main, on
## CloudModels.looked, two to four times a return visit).
func set_models(saved: Array, why: String = "looked") -> void:
	if not saved.is_empty():
		_bringing = false
	models.clear()
	_made_models = 0
	_made_parts = 0
	for entry: Variant in saved:
		if not entry is ModelStore.Entry or (entry as ModelStore.Entry).example:
			continue
		var one: ModelStore.Entry = entry
		_made_models += 1
		_made_parts += maxi(0, one.bricks)
		if models.size() < CONTINUE_MOST:
			models.append({"name": one.name, "path": one.path, "bricks": one.bricks, "modified": one.modified})
	_fill_continue(why)
	_fill_lead()


func close(how: String = "closed") -> void:
	if not visible:
		return
	visible = false
	_typed.stop()
	closed.emit(how)


func is_open() -> bool:
	return visible


## It comes up once the account has answered, seconds into the visit and at
## no press of the person's (BwDialog.unasked): for its first moment its
## ground takes no press, so the pointer's hover stays with what is under it,
## and a press beside the card is the person going on with the studio: this
## goes, and the press does what it does (Share pressed as it came up only
## put it away, and opened nothing).
func _begin_grace() -> void:
	_grace_n += 1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().create_timer(BwDialog.UNASKED_GRACE_MS / 1000.0, true, false, true).timeout.connect(
		_end_grace.bind(_grace_n))


func _end_grace(showing: int) -> void:
	while is_inside_tree() and showing == _grace_n and visible and Input.get_mouse_button_mask() != 0:
		await get_tree().process_frame
	if not is_inside_tree() or showing != _grace_n:
		return
	mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP


## Whether a press beside the card goes on to the studio now (its first moment).
func lets_presses_through() -> bool:
	return visible and _scrim.mouse_filter == Control.MOUSE_FILTER_IGNORE


var _grace_n: int = 0


## A press at [param at] (the window's) beside the card in its first moment:
## the person going on with the studio, as a shortcut is.
func _pressed_beside(at: Vector2) -> void:
	var place: Transform2D = _card.get_global_transform_with_canvas()
	if not Rect2(place.origin, _card.size * place.get_scale()).has_point(at):
		close("closed")


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if lets_presses_through():
		var press: InputEventMouseButton = event as InputEventMouseButton
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if press != null and press.pressed:
			_pressed_beside(press.position)
			return
		if touch != null and touch.pressed:
			_pressed_beside(touch.position)
			return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		close("closed")
		get_viewport().set_input_as_handled()
		return
	# A shortcut (Ctrl+O, Ctrl+N, …) is the person going on with the studio:
	# this goes, and the key does what it does.
	if (key.ctrl_pressed or key.meta_pressed) and not _search.has_focus():
		close("closed")


# -- asking ------------------------------------------------------------------------

## Asked as whoever is here: signed in, what came back on their models and
## the week's build; signed out, the week's build and the views and remixes
## of this browser's links (AskedCopy). Signed out was never asked and was
## drawn as a failure, "Brickworks could not be reached just now" twice with
## Retry, on every signed-out return (uxaudit11 #2).
func _ask() -> void:
	if shared == null:
		asked = "away"
		_fill_prompt()
		_fill_came()
		return
	var member: bool = account != null and account.signed_in()
	asked = "asking"
	# Nothing to show meanwhile (the first ask, or Retry after it failed):
	# the skeletons in its places, not the error left up while it asks again.
	if answer.is_empty():
		_fill_prompt()
		_fill_came()
	var got: Dictionary = {}
	if member:
		var token: String = await account.access_token()
		got = await shared.studio_start(token, Language.current()) if not token.is_empty() else {"code": 401}
	else:
		got = await shared.studio_start("", Language.current(), _links_asked())
	# Signed out (forget) while it was asked: not theirs to show.
	if asked != "asking":
		return
	# Signed in or out while it was asked: asked again as they are now.
	if (account != null and account.signed_in()) != member:
		asked = ""
		_ask()
		return
	var body: Variant = got.get("body")
	var answered: bool = int(got.get("code", 0)) == 200 and body is Dictionary
	var out: bool = answered and (body as Dictionary).get("signed_in") == false
	# Answered as asked: a session the server no longer knows is not theirs.
	if answered and out != member:
		answer = body
		asked = "out" if out else "ok"
		_asked_ms = Time.get_ticks_msec()
	else:
		asked = "away"
	_fill_prompt()
	_fill_came()
	if asked == "ok" and came_listed.is_valid() and answer.get("came") is Array:
		came_listed.call((answer["came"] as Array).slice(0, CAME_MOST))


func _find_now() -> void:
	_typed.stop()
	var words: String = plain(_search.text)
	# Said, never cut: the gallery searches at most SEARCH_MOST letters.
	if words.length() > SEARCH_MOST:
		_found_title.text = "Search with fewer words: at most %d letters" % SEARCH_MOST
		return
	_find(words)


## The gallery's models for [param words] (its own first page for none).
func _find(words: String) -> void:
	if shared == null or _finding and finding == words:
		return
	_finding = true
	finding = words
	# The title it will have over the tiles' skeletons in their places, never
	# "Looking…" where the tiles will be.
	_found_title.text = "New in the gallery" if words.is_empty() else "Found for “%s”" % words
	_found_skeletons()
	# Searched as them, so nobody they blocked is in it; the first page as
	# anybody, which the gallery's cache answers at once.
	var token: String = await account.access_token() \
		if not words.is_empty() and account != null and account.signed_in() else ""
	var got: Dictionary = await shared.gallery(words, token)
	if finding != words:
		return
	_finding = false
	finding = ""
	var body: Variant = got.get("body")
	_found_ok = int(got.get("code", 0)) == 200
	_found_ms = Time.get_ticks_msec()
	found.clear()
	if int(got.get("code", 0)) == 200 and body is Dictionary and (body as Dictionary).get("models") is Array:
		var listed: Array = []
		for one: Variant in (body as Dictionary)["models"]:
			if one is Dictionary and SharedModels.is_id(str((one as Dictionary).get("id", ""))):
				listed.append(one)
		# New in the gallery: one a maker, then filled. A search is in the
		# order it was found.
		found = one_a_maker(listed, FOUND_MOST) if words.is_empty() else listed.slice(0, FOUND_MOST)
	found_for = words
	_fill_found(int(got.get("code", 0)) == 200)


# -- what each part shows ----------------------------------------------------------

## Continue built from [member models], [param why] (what asked). Each look at
## the account builds it again (CloudModels.looked, two to four times a return
## visit, 0.2 to 1 s apart), and each building made every tile new: a tile
## shown whole went back to breathing while its picture came again, the
## newest one most, behind whatever was being drawn (returnvisit, 12-18: 7 of
## 10 visits). Now a tile whose model is the same, the same file drawn with the
## same bytes ([method _shows]), is kept as it is, its picture and all, its
## name and line of facts said again; a look that changed nothing changes
## nothing; and only a model new here or changed makes a tile, drawn once.
func _fill_continue(why: String = "") -> void:
	_built += 1
	var built: Dictionary = {"why": why, "ms": Time.get_ticks_msec() - shown_ms if shown_ms >= 0 else -1,
		"tiles": []}
	_builds.append(built)
	if _builds.size() > 8:
		_builds.pop_front()
	var wanted: Array[String] = []
	for one: Dictionary in models:
		wanted.append(_shows(one))
	var there: Dictionary = {}
	for old: Node in _continue.get_children():
		if old.has_meta(&"shows") and not old.is_queued_for_deletion():
			there[str(old.get_meta(&"shows"))] = old
	if not models.is_empty() and _continue.get_child_count() == wanted.size() \
			and wanted.all(func(shows: String) -> bool: return there.has(shows)):
		var at: int = 0
		for shows: String in wanted:
			_continue.move_child(there[shows] as Node, at)
			at += 1
		_said_again(built, {}, true)
		_counted()
		return
	var from_skeleton: bool = BwSkeleton.waiting(_continue)
	BwSkeleton.hold(_continue, from_skeleton and not models.is_empty())
	# Those kept taken out before the rest go, and laid in their new places below.
	var kept: Dictionary = {}
	for shows: String in wanted:
		if there.has(shows):
			kept[shows] = there[shows]
			_continue.remove_child(there[shows] as Node)
	_clear(_continue)
	_clear(_continue_none)
	_continue_none.visible = models.is_empty() and not _bringing
	_continue_title.visible = not models.is_empty() or _bringing
	_models_head.visible = _continue_title.visible
	if models.is_empty():
		if _bringing:
			# Their models on their way from the account: as many tiles as
			# it listed last time, each the tile's own size.
			for _n: int in _seen("continue", CONTINUE_MOST, CONTINUE_MOST):
				_continue.add_child(_tile_skeleton(PICTURE))
		else:
			_continue_none.add_child(BwStateRow.empty(
				"Nothing saved yet: a model you save is here next time, on any device you sign in on."))
		_counted()
		return
	_keep_seen("continue", models.size())
	var n: int = 0
	for one: Dictionary in models:
		var path: String = str(one["path"])
		var shown: Array = _continue_shown(one)
		var tile: Button = kept.get(wanted[n]) as Button
		if tile != null:
			_continue.add_child(tile)
			n += 1
			continue
		tile = _tile(str(one["name"]), str(shown[0]), "", PICTURE, str(shown[1]))
		tile.set_meta(&"shows", wanted[n])
		tile.pressed.connect(func() -> void:
			_chose({"what": "continue", "path": path})
			if open_saved.is_valid():
				open_saved.call(path))
		_continue.add_child(tile)
		if from_skeleton:
			BwSkeleton.reveal(tile)
		n += 1
	_said_again(built, kept)
	_counted()


## What [param one] of Continue's models shows, [facts, drawn]: its parts and
## when it was saved, and the file its tile draws. Open with work its file has
## not got: as it was left, drawn from its autosave. Never its link's picture:
## the file is what the tile opens, and whether its link has a picture is the
## account's to say (Shared by you), which answers after Continue is filled.
## It asked for /m/<link>.webp, guessed, and a model shared from the site has
## none: a 404 a tile a visit, then the file drawn after all (picguess).
func _continue_shown(one: Dictionary) -> Array:
	var path: String = str(one["path"])
	var left: Dictionary = left_as[path] if left_as.get(path) is Dictionary else {}
	if not left.is_empty():
		return ["%s · %s" % [_parts_words(int(left.get("bricks", 0))), tr("not saved")],
			str(left.get("work", path))]
	return ["%s · %s" % [_parts_words(int(one["bricks"])), _ago_unix(int(one["modified"]))], path]


## What a Continue tile of [param one] shows, as one string: the model's file,
## and the file drawn with the sum of its bytes now ("" while it is still on
## its way). Two tiles that say the same show the same picture. Its name and
## facts are not in it: those are said again on a tile kept
## ([method _said_again]), "just now" turning to "2 min ago".
func _shows(one: Dictionary) -> String:
	var drawn: String = str(_continue_shown(one)[1])
	return "%s|%s|%s" % [str(one["path"]), drawn,
		FileAccess.get_md5(drawn) if FileAccess.file_exists(drawn) else ""]


## Each Continue tile, in order, named for the checks and its words said
## again (its name, its facts, its tooltip), and how it got its picture
## written in [param built]: "kept" for a tile of [param kept], or every tile
## where [param all_kept] (a building that changed nothing), else "at once" or
## "waits" (a kept one still waiting for its picture: "kept, waits").
func _said_again(built: Dictionary, kept: Dictionary = {}, all_kept: bool = false) -> void:
	for key: String in _named.keys():
		if key.begins_with("start_continue_"):
			_named.erase(key)
	var n: int = 0
	for tile: Node in _continue.get_children():
		if n >= models.size() or not tile is Button:
			break
		var one: Dictionary = models[n]
		var shown: Array = _continue_shown(one)
		(tile.find_child("NameLine", true, false) as Label).text = str(one["name"])
		(tile.find_child("FactsLine", true, false) as Label).text = str(shown[0])
		(tile as Button).tooltip_text = "Open “%s”" % str(one["name"])
		_name("start_continue_%d" % n, tile as Control)
		var rect: TextureRect = tile.find_child("Shown", true, false) as TextureRect
		var pictured: bool = rect != null and rect.texture != null
		(built["tiles"] as Array).append(("kept" if pictured else "kept, waits")
			if all_kept or kept.values().has(tile) else "at once" if pictured else "waits")
		n += 1


func _fill_prompt() -> void:
	var from_skeleton: bool = BwSkeleton.waiting(_prompt_box)
	var held: float = _prompt_box.get_child(1).size.y if from_skeleton and _prompt_box.get_child_count() > 1 \
		else 0.0
	var prompt: Variant = answer.get("prompt")
	# The skeleton's height kept for the card that comes, not for a row that
	# says it did not: a one-line row over the card's empty room read as broken.
	BwSkeleton.hold(_prompt_box, from_skeleton and prompt is Dictionary)
	_clear(_prompt_box)
	_prompt_box.add_child(_section("This week's quick build"))
	if not prompt is Dictionary:
		if asked == "asking" or asked.is_empty():
			_prompt_box.add_child(_prompt_card({}))
		elif asked == "ok" or asked == "out":
			_keep_seen("prompt", 0)
			_prompt_box.add_child(BwStateRow.empty("No quick build this week: the month's challenge is on its page."))
		else:
			_prompt_box.add_child(BwStateRow.error("Brickworks could not be reached just now.", _ask))
		_counted()
		_fill_lead()
		return
	_keep_seen("prompt", 1)
	var box: PanelContainer = _prompt_card(prompt)
	# As tall as its skeleton stood where the rest stands under it: a brief of
	# one line leaves the card's room, not a card that shrinks under the eye
	# and moves what is under it ([method _lay]: beside What came back, its own).
	box.set_meta(&"held", held)
	box.custom_minimum_size.y = held
	_prompt_box.add_child(box)
	if from_skeleton:
		BwSkeleton.reveal(box)
	_counted()
	_fill_lead()


## The week's quick build as a card, or with [param week] empty its
## skeleton: the same card, its words' lines and its button as bones.
func _prompt_card(week: Dictionary) -> PanelContainer:
	var waiting: bool = week.is_empty()
	var box := PanelContainer.new()
	box.name = "StartPrompt"
	box.theme_type_variation = &"Card"
	var inside := VBoxContainer.new()
	inside.theme_type_variation = &"ButtonStack"
	box.add_child(inside)
	# One line, its whole on the tooltip; the brief three at most: the card
	# is the same height whatever the week says, so its skeleton is too. Both
	# in the interface's language where the console gave them (uxaudit12 #4:
	# the week named in English under German headings).
	var title := _label(SharedModels.worded(week, "title"), 17)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.tooltip_text = title.text
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	inside.add_child(BwSkeleton.on_line(title, 0.55) if waiting else title)
	var brief := _label(SharedModels.worded(week, "brief").left(240), 13, &"", true)
	brief.max_lines_visible = BRIEF_MOST
	brief.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# The skeleton's brief as many lines as the last week's took here, so the
	# card that comes is the skeleton's size with no room left blank in it
	# (backpolish: three lines held for a brief of one stood empty under its
	# button); its lines counted again once the card has its width.
	if waiting:
		inside.add_child(BwSkeleton.on_lines(brief, BRIEF_SHARES.slice(BRIEF_MOST - _seen("brief", 2, BRIEF_MOST))))
	else:
		inside.add_child(brief)
		brief.resized.connect(func() -> void:
			if brief.size.x > 0.0 and brief.get_line_count() > 0:
				_keep_seen("brief", mini(brief.get_line_count(), BRIEF_MOST)))
	var facts := PackedStringArray()
	var day: String = SharedModels.day_words(str(week.get("ends_on", "")))
	if not day.is_empty():
		facts.append("Publish by %s" % day)
	# People's entries (api/_prompts.js: the house's example is not counted),
	# said once there is one: never "0 entries so far" (oneroom).
	var counted: Variant = week.get("people", week.get("entries", 0))
	var entries: int = int(counted) if counted is float or counted is int else 0
	if entries > 0:
		facts.append("1 entry so far" if entries == 1 else "%d entries so far" % entries)
	var facts_line := _label(" · ".join(facts), 12, &"StatusText")
	facts_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inside.add_child(BwSkeleton.on_line(facts_line, 0.4) if waiting else facts_line)
	if waiting:
		# The button's own size, measured from the button it will be.
		var like := _button("Start from its template", true)
		var tall: Vector2 = like.get_combined_minimum_size()
		like.free()
		var bone := BwSkeleton.block(tall.x, tall.y, 8.0)
		bone.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		bone.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		inside.add_child(bone)
		return box
	var start: String = str(week.get("start", "")) if week.get("start") is String else ""
	var template: String = start.get_slice("copy=", 1).get_slice("&", 0) if start.contains("copy=") else ""
	# A week with no template: its page, with its brief, its entries and how
	# to enter, never a button that does nothing.
	var page: String = str(week.get("page", "")) if week.get("page") is String else ""
	var has_template: bool = SharedModels.is_id(template)
	# The screen's one primary while the week leads; beside a next build
	# that leads, a secondary one ([method _fill_lead] says it again).
	var go := _button("Start from its template" if has_template else "See it and its entries", _lead_now() != "next")
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# At the card's foot: where a new week's brief is shorter than the room
	# kept for it, the room stands over the button, never under it.
	go.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	go.disabled = not has_template and page.is_empty()
	go.tooltip_text = "Your own copy of its template, on the baseplate: publish it to enter" if has_template \
		else "Its page: the brief, what others built, and how to enter"
	go.pressed.connect(func() -> void:
		if not has_template:
			_chose({"what": "prompt page", "page": page})
			Outside.open_link(page if page.begins_with("http") else Deployment.api_base() + page)
			return
		_chose({"what": "prompt", "id": template})
		if copy.is_valid():
			copy.call(template))
	inside.add_child(go)
	_name("start_prompt", go)
	return box


func _fill_came() -> void:
	var from_skeleton: bool = BwSkeleton.waiting(_came_list)
	if asked == "out":
		_fill_links(from_skeleton)
		return
	links = []
	var came: Array = answer.get("came", []) if answer.get("came") is Array else []
	var house: Dictionary = answer.get("village") if answer.get("village") is Dictionary else {}
	BwSkeleton.hold(_came_list, from_skeleton and not came.is_empty())
	_clear(_came_list)
	# Their house in the village leads (uxaudit13 #4: the return said nothing
	# of it, and with the end card gone they were never told at all).
	if int(house.get("plot", 0)) > 0:
		var lead: Button = _village_row(house)
		_came_list.add_child(lead)
		if from_skeleton:
			BwSkeleton.reveal(lead)
	elif asked == "ok":
		_offer_house(from_skeleton)
	if came.is_empty():
		if asked == "asking" or asked.is_empty():
			# As many rows as came back last time, each a row's own size.
			for _n: int in _seen("came", 3, CAME_MOST):
				_came_list.add_child(_came_skeleton())
		elif asked == "ok":
			_keep_seen("came", 0)
			_came_list.add_child(BwStateRow.empty(
				"Nothing yet. Share a model, and comments, builds and remixes of it come back here."))
		else:
			_came_list.add_child(BwStateRow.error("Brickworks could not be reached just now.", _ask))
		_counted()
		return
	var n: int = 0
	for one: Variant in came:
		if n >= CAME_MOST:
			break
		if not one is Dictionary:
			continue
		var item: Dictionary = one
		var row: Button = _came_row(item, n)
		_came_list.add_child(row)
		if from_skeleton:
			BwSkeleton.reveal(row)
		n += 1
	_keep_seen("came", n)
	_counted()


## Their house in the village (api/_notifications.js studioStart's village:
## {plot, founder, neighbours, page}), at the head of What came back: "Your
## house is no. N in the village", the founding mark and the builders who
## moved in after them under it; pressed, the street with their house
## ringed (See the street).
func _village_row(house: Dictionary) -> Button:
	var lead: Control = _house_lead(_address_of(house.get("picture")))
	var made: Array = _row_of("StartVillage", lead)
	var row: Button = made[0]
	var words: VBoxContainer = made[1]
	var head := _label(tr("Your house is no. %d in the village") % int(house["plot"]), 13)
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(head)
	var facts := PackedStringArray()
	var founder: int = int(house.get("founder", 0)) if house.get("founder") is float or house.get("founder") is int else 0
	if founder > 0:
		facts.append(tr("Founding builder no. %d") % founder)
	var neighbours: int = int(house.get("neighbours", 0)) if house.get("neighbours") is float \
		or house.get("neighbours") is int else 0
	if neighbours > 0:
		facts.append(tr("One builder has moved in since") if neighbours == 1
			else tr("%d builders have moved in since") % neighbours)
	facts.append(tr("See the street"))
	var meta := _label(" · ".join(facts), 11, &"StatusText")
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(meta)
	row.tooltip_text = "Opens the village's page with your house ringed on its plot"
	var page: String = str(house.get("page", "")) if house.get("page") is String else ""
	if page.is_empty():
		page = "/village?house=%d" % int(house["plot"])
	row.pressed.connect(func() -> void:
		Outside.open_link(page if page.begins_with("http") else Deployment.api_base() + page))
	_name("start_village", row)
	return row


## The village rows' picture: the person's own house, drawn from the file
## this device's guide saved (FirstBuild's first_house), else [param picture],
## the one its link in the village has as the answer says (api/
## _notifications.js houseOf), else the roof's mark (yourhouse: every house's
## row wore the same mark, as every house was the same). It asked for the
## link's /m/<link>.webp, guessed: a 404 for a house with none, and an empty
## box (picguess).
func _house_lead(picture: String) -> Control:
	var side: float = roundf(FACE * text_k)
	var path: String = str(ShellPrefs.value("first_house"))
	var own: bool = not path.is_empty() and FileAccess.file_exists(path)
	if not own and picture.is_empty():
		var mark := TextureRect.new()
		mark.texture = StudioLook.icon("roof", roundf(side * 0.7), self)
		mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		mark.custom_minimum_size = Vector2.ONE * side
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return mark
	var frame := Panel.new()
	frame.name = "HousePicture"
	frame.theme_type_variation = &"Well"
	frame.custom_minimum_size = Vector2.ONE * side
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shown := TextureRect.new()
	shown.name = "Shown"
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(shown)
	BwSkeleton.cover(frame, 6.0)
	if own:
		_drawn_into(shown, path)
	else:
		_picture_into(shown, picture, _mark_into.bind(shown))
	return frame


## "Your house is not in the village yet: Put it in", at What came back's
## head, for the first house saved here and not in it (uxaudit14 #2): a
## stranger who pressed Share it on the end card first, before, lost the
## village, its sign-up and the founding mark, and nothing brought them back.
## Pressed: the house opened and put in, through the end card's own path.
func _offer_house(from_skeleton: bool) -> void:
	var path: String = MadeHere.house_to_put()
	if path.is_empty() or not village_wanted.is_valid():
		return
	var lead: Control = _house_lead("")
	var made: Array = _row_of("StartVillageOffer", lead)
	var row: Button = made[0]
	var words: VBoxContainer = made[1]
	var head := _label(tr("Your house is not in the village yet"), 13)
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(head)
	var name: String = path.get_file().get_basename()
	Language.keep_name(name)
	var meta := _label("“%s” · %s" % [name, tr("Put it in")], 11, &"StatusText")
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(meta)
	row.tooltip_text = "Opens your house and puts it on the next plot of the one Brickworks village, beside " \
		+ "everyone else's first house"
	row.pressed.connect(func() -> void:
		_chose({"what": "village", "path": path})
		village_wanted.call(path))
	_came_list.add_child(row)
	_name("start_village_offer", row)
	if from_skeleton:
		BwSkeleton.reveal(row)


## Which one next thing leads ([member _lead_slot]), in this order: the next
## guided build while one waits (nextbuild's car: the house done, the car
## neither done nor skipped), "next"; else this week's quick build,
## "prompt"; else "continue". While the server is still asked, or did not
## answer, the week is expected where the last answer had one (start_seen's
## "prompt"), so the card that comes takes the place its skeleton held.
func _lead_now() -> String:
	if next_offered.is_valid() and next_wanted.is_valid() and bool(next_offered.call()):
		return "next"
	if answer.get("prompt") is Dictionary:
		return "prompt"
	if asked == "asking" or asked.is_empty() or _week_unknown():
		var seen: Variant = ShellPrefs.value("start_seen")
		var had: Variant = (seen as Dictionary).get("prompt") if seen is Dictionary else null
		return "continue" if (had is int or had is float) and int(had) == 0 else "prompt"
	return "continue"


## The server did not answer ("away"): whether there is a week's build is not
## known, so the week's place stays, with its Retry, wherever Continue or the
## week leads; the next thing cannot be decided without the answer.
func _week_unknown() -> bool:
	return not asked in ["ok", "out", "asking", ""]


## The one next thing put at the head ([method _lead_now]) and the line of
## what was made under it. The week's box moves up from beside What came back
## when the week leads, and back there (its Start a secondary button) under a
## next build; with Continue leading it is not shown, What came back has the
## width, and the head holds one button, Continue “their newest model”.
func _fill_lead() -> void:
	if _lead_slot == null:
		return
	lead_is = _lead_now()
	var resume: String = str(models[0]["path"]) if lead_is == "continue" and not models.is_empty() \
		and not bool(models[0].get("coming", false)) else ""
	var resume_words: String = _resume_words(models[0]) if not resume.is_empty() else ""
	var car: Node = _lead_slot.find_child("StartNext", false, false)
	if car != null and lead_is != "next":
		_lead_slot.remove_child(car)
		car.queue_free()
		_named.erase("start_next")
	var button: Button = _lead_slot.find_child("StartContinue", false, false) as Button
	if button != null and (str(button.get_meta(&"path", "")) != resume or button.text != resume_words):
		_lead_slot.remove_child(button)
		button.queue_free()
		_named.erase("start_continue")
	var prompt_at: Container = _lead_slot if lead_is == "prompt" else _middle
	if _prompt_box.get_parent() != prompt_at:
		_prompt_box.get_parent().remove_child(_prompt_box)
		prompt_at.add_child(_prompt_box)
		prompt_at.move_child(_prompt_box, 0)
	_prompt_box.visible = lead_is != "continue" or _week_unknown()
	var go: Button = _named.get("start_prompt") as Button if is_instance_valid(_named.get("start_prompt")) else null
	if go != null:
		go.theme_type_variation = &"PrimaryButton" if lead_is == "prompt" else &"SecondaryButton"
	if lead_is == "next" and _lead_slot.find_child("StartNext", false, false) == null:
		_lead_slot.add_child(_next_card())
	if not resume.is_empty() and _lead_slot.find_child("StartContinue", false, false) == null:
		_lead_slot.add_child(_resume_button(models[0]))
	_lead_slot.visible = lead_is != "continue" or not resume.is_empty()
	_made.text = made_line()
	_made.visible = not _made.text.is_empty()
	_lay()


## Continue “[param one]”, the head's one button while Continue leads: their
## newest model opened as its tile opens it (the tile stays in Continue, with
## its picture).
func _resume_button(one: Dictionary) -> Button:
	var path: String = str(one["path"])
	var go := _button(_resume_words(one), true)
	go.name = "StartContinue"
	Language.keep_name(str(one["name"]))
	go.set_meta(&"path", path)
	# As wide as its words: a button that trims its words asks no width, and
	# stood a yellow square with none.
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	go.tooltip_text = "Open “%s”" % str(one["name"])
	go.pressed.connect(func() -> void:
		_chose({"what": "continue", "path": path})
		if open_saved.is_valid():
			open_saved.call(path))
	_name("start_continue", go)
	return go


## Continue “a name”, a long name cut to fit a phone's sheet.
static func _resume_words(one: Dictionary) -> String:
	var name: String = str(one["name"])
	return "Continue “%s”" % (name if name.length() <= RESUME_MOST else name.left(RESUME_MOST - 1).strip_edges() + "…")


## The most of a model's name Continue's button says.
const RESUME_MOST := 28
## The most lines of the week's brief its card shows, and its skeleton's
## lines' lengths, the last one short ([method _prompt_card]).
const BRIEF_MOST := 3
const BRIEF_SHARES: Array = [0.96, 0.9, 0.62]


## The next guided build's card, the week's card's family: its name, what it
## teaches in a sentence, and Start building, the screen's one primary;
## pressed, Welcome back put away and the car begun on a plate of its own
## (nextbuild, docs/APP_UX16.md F4: after the house nothing was next). Under
## its heading, as the week's box has its own.
func _next_card() -> VBoxContainer:
	var held := VBoxContainer.new()
	held.name = "StartNext"
	held.theme_type_variation = &"ButtonStack"
	held.add_child(_section("Next build"))
	var box := PanelContainer.new()
	box.name = "StartNextCard"
	box.theme_type_variation = &"Card"
	held.add_child(box)
	var inside := VBoxContainer.new()
	inside.theme_type_variation = &"ButtonStack"
	box.add_child(inside)
	var title := _label("A small car", 17)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inside.add_child(title)
	inside.add_child(_label("A guided car of nine parts: a part found by Search, wheels under it, and Play",
		13, &"", true))
	var go := _button("Start building", true)
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	go.tooltip_text = "Next build: a small car"
	go.pressed.connect(func() -> void:
		_chose({"what": "next"})
		next_wanted.call())
	inside.add_child(go)
	_name("start_next", go)
	return held


## One quiet line of what this device has made (returnnext): the guided
## builds done, the models saved here and their parts, and the days of the
## last seven a part was put down here, from two ("built on 2 days this
## week"). A count of nothing is left out, never said as 0; no streak, nothing
## to lose. "" with nothing to say.
func made_line() -> String:
	var said := PackedStringArray()
	if str(ShellPrefs.value("first_build")) == "done":
		said.append("First house")
	if str(ShellPrefs.value("next_build")) == "done":
		said.append("First car")
	if _made_models > 0:
		said.append("%d model" % _made_models if _made_models == 1 else "%d models" % _made_models)
	if _made_parts > 0:
		said.append(_parts_words(_made_parts))
	var days: int = MadeHere.days_this_week()
	if days >= 2:
		said.append("built on %d days this week" % days)
	return " · ".join(said)


## A came-back row's skeleton: the row's own frame and height, the face's
## disc and its first two lines (the row with nothing in it).
func _came_skeleton() -> Button:
	return _came_row({}, -1)


## A row of What came back, a card button the rows' height named
## [param row_name]: [param lead] (a face, a picture) at the head of its line
## and a column for its words beside it, as [row, words, line]. Pressable
## unless [param waiting] (a skeleton's).
func _row_of(row_name: String, lead: Control, waiting: bool = false) -> Array:
	var row := Button.new()
	row.name = row_name
	row.focus_mode = Control.FOCUS_NONE
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE if waiting else Control.MOUSE_FILTER_PASS
	row.disabled = waiting
	if not waiting:
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.custom_minimum_size = Vector2(0, 58.0 * text_k)
	row.clip_contents = true
	row.theme_type_variation = &"CardButton"
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 8
	line.offset_right = -8
	line.add_theme_constant_override("separation", 10)
	row.add_child(line)
	line.add_child(lead)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 1)
	line.add_child(words)
	return [row, words, line]


func _came_row(item: Dictionary, n: int) -> Button:
	var waiting: bool = item.is_empty()
	var who: String = str(item.get("who", "")) if item.get("who") is String else ""
	var face: Control = _face_of(item.get("by"), who) if not waiting else BwSkeleton.disc(roundf(FACE * text_k))
	var made: Array = _row_of("StartCame%d" % n if not waiting else "StartCameWaiting", face, waiting)
	var row: Button = made[0]
	var words: VBoxContainer = made[1]
	var line: HBoxContainer = made[2]
	if waiting:
		words.add_child(BwSkeleton.on_line(_label(" ", 13), 0.8))
		words.add_child(BwSkeleton.on_line(_label(" ", 11), 0.45))
		return row
	var said: String = str(item.get("line", "")).replace("{who}", who if not who.is_empty() else "A builder")
	var head := _label(said, 13)
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(head)
	var quote: String = str(item.get("said", "")) if item.get("said") is String else ""
	if not quote.is_empty():
		var quoted := _label("“%s”" % quote, 12, &"StatusText")
		quoted.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(quoted)
	var facts := PackedStringArray([str(item.get("name", ""))])
	var when: String = _ago_iso(str(item.get("at", "")))
	if not when.is_empty():
		facts.append(when)
	if bool(item.get("pinned", false)):
		facts.append("on a part: shows it")
	var meta := _label(" · ".join(facts), 11, &"StatusText")
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(meta)
	if bool(item.get("new", false)):
		# The theme's accent, as the bell's dot for something new.
		var dot := ColorRect.new()
		dot.color = BwTokens.colour("accent", BwTheme.dark)
		dot.custom_minimum_size = Vector2(8, 8)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(dot)
	var kind: String = str(item.get("kind", ""))
	row.tooltip_text = {"comment": "Open the model at this comment's part" if bool(item.get("pinned", false))
		else "Open the model", "photo": "See the photo on its page", "remix": "See the remix on its page"}.get(kind, "")
	row.pressed.connect(func() -> void:
		_chose({"what": "came", "id": str(item.get("model", "")), "comment": int(item.get("comment", 0)),
			"kind": kind})
		if came_wanted.is_valid():
			came_wanted.call(item))
	_name("start_came_%d" % n, row)
	return row


## Signed out, what came back is what this browser knows: under it the
## links its Share made, then those it made a version of.
const OUT_NONE := "Nothing yet. Share a model, and its views and remixes come back here; sign in to hear of comments too."


## The links whose counts are asked for signed out: this browser's own
## (AskedCopy), those its Share made first, at most CAME_MOST.
func _links_asked() -> PackedStringArray:
	var ids := PackedStringArray()
	for one: Dictionary in AskedCopy.links_made(CAME_MOST) + AskedCopy.links_copied(CAME_MOST):
		if ids.size() < CAME_MOST and not ids.has(str(one["id"])):
			ids.append(str(one["id"]))
	return ids


## What came back, signed out: this browser's links, each with its views and
## remixes where the answer counted them, a link taken down left out; one
## quiet line for none. Never a failure: nothing was asked of an account.
func _fill_links(from_skeleton: bool) -> void:
	var counted: Dictionary = {}
	var read: bool = bool(answer.get("links_read", false)) and answer.get("links") is Array
	if read:
		for one: Variant in answer["links"]:
			if one is Dictionary:
				counted[str((one as Dictionary).get("id", ""))] = one
	links = []
	var seen: Dictionary = {}
	for pair: Array in [["made", AskedCopy.links_made(CAME_MOST)], ["copied", AskedCopy.links_copied(CAME_MOST)]]:
		for one: Dictionary in pair[1]:
			var id: String = str(one["id"])
			if links.size() >= CAME_MOST or seen.has(id) or (read and not counted.has(id)):
				continue
			seen[id] = true
			var count: Dictionary = counted.get(id, {})
			var name: String = str(one.get("said", one.get("of", ""))) if pair[0] == "made" \
				else str(one.get("of", ""))
			if name.is_empty():
				name = str(count.get("name", one.get("name", "")))
			# Its picture as its count says it has one (has_thumb, has_image);
			# none with no count.
			links.append({"id": id, "name": name, "how": pair[0], "counted": not count.is_empty(),
				"views": int(count.get("views", 0)), "remixes": int(count.get("remixes", 0)),
				"picture": card_picture(count)})
	BwSkeleton.hold(_came_list, from_skeleton and not links.is_empty())
	_clear(_came_list)
	# Signed out, a first house saved here and not in the village: the
	# village offered at the head (uxaudit14 #2).
	_offer_house(from_skeleton)
	if links.is_empty():
		_keep_seen("came", 0)
		_came_list.add_child(BwStateRow.empty(OUT_NONE))
		_counted()
		return
	for n: int in links.size():
		var row: Button = _link_row(links[n], n)
		_came_list.add_child(row)
		if from_skeleton:
			BwSkeleton.reveal(row)
	_keep_seen("came", links.size())
	_counted()


## A row of What came back for one of this browser's links: its picture, its
## name, whose it is and what it has had, opening its page.
func _link_row(item: Dictionary, n: int) -> Button:
	var frame := Panel.new()
	frame.theme_type_variation = &"Card"
	frame.custom_minimum_size = SMALL * text_k
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	var shown := TextureRect.new()
	shown.name = "Shown"
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(shown)
	var made: Array = _row_of("StartLink%d" % n, frame)
	var row: Button = made[0]
	var words: VBoxContainer = made[1]
	var id: String = str(item["id"])
	# The picture its count says it has, else the mark with nothing asked: it
	# asked for /m/<id>.webp of every link, a 404 for one with none (picguess).
	var picture: String = str(item.get("picture", ""))
	if picture.is_empty():
		_mark_into(shown)
	else:
		_picture_into(shown, picture, _mark_into.bind(shown))
	var name: String = str(item["name"])
	Language.keep_name(name)
	var head := _label(name if not name.is_empty() else "Untitled", 13)
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(head)
	# The desktop app is no browser (desktopback, 12-13).
	var shared_here: String = "Shared from this browser" if OS.has_feature("web") \
		else "Shared from this computer"
	var facts := PackedStringArray([shared_here if str(item["how"]) == "made"
		else "You made your version of it"])
	if bool(item["counted"]):
		var views: int = int(item["views"])
		var remixes: int = int(item["remixes"])
		if views == 0 and remixes == 0:
			facts.append("No views yet")
		else:
			facts.append(Language.count(views, "%d view", "%d views") % views)
			facts.append(Language.count(remixes, "%d remix", "%d remixes") % remixes)
	var meta := _label(" · ".join(facts), 11, &"StatusText")
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(meta)
	row.tooltip_text = "Its page, as anybody with the link sees it"
	row.pressed.connect(func() -> void:
		_chose({"what": "link", "id": id, "how": str(item["how"])})
		Outside.open_link(SharedModels.link_for(id)))
	_name("start_link_%d" % n, row)
	return row


func _fill_found(answered: bool) -> void:
	var from_skeleton: bool = BwSkeleton.waiting(_found_grid)
	# Its tiles where the skeletons stood; a row in their place when none came.
	BwSkeleton.hold(_found_grid, from_skeleton and not found.is_empty())
	_clear(_found_grid)
	_clear(_found_said)
	_found_title.text = ("New in the gallery" if found_for.is_empty() else "Found for “%s”" % found_for) \
		if not found.is_empty() else ""
	_found_said.visible = found.is_empty()
	if found.is_empty():
		var words: String = found_for
		_found_said.add_child(BwStateRow.empty("Nothing in the gallery matches. Try fewer words.",
			"Clear the search", func() -> void:
				_search.text = ""
				_find("")) if answered and not words.is_empty()
			else (BwStateRow.empty("Nothing is in the gallery yet.") if answered
				else BwStateRow.error("The gallery could not be reached just now.", func() -> void: _find(words))))
	var n: int = 0
	for one: Dictionary in found:
		var id: String = str(one["id"])
		var by: String = str(one.get("author", "")) if one.get("author") is String else ""
		var facts: String = _parts_words(int(one.get("parts", 0)) if one.get("parts") is float
			or one.get("parts") is int else 0)
		if not by.is_empty():
			facts = "by %s · %s" % [by, facts]
		var picture: String = card_picture(one)
		var tile: Button = _tile(str(one.get("name", "?")), facts, picture, PICTURE * 0.82)
		# None to ask for: the quiet brick mark, never an empty box.
		if picture.is_empty():
			_mark_into(tile.find_child("Shown", true, false) as TextureRect)
		tile.tooltip_text = "A copy of “%s” of your own, on the baseplate" % str(one.get("name", "?"))
		tile.pressed.connect(func() -> void:
			_chose({"what": "copy", "id": id})
			if copy.is_valid():
				copy.call(id))
		_found_grid.add_child(tile)
		_name("start_found_%d" % n, tile)
		if from_skeleton:
			BwSkeleton.reveal(tile)
		n += 1
	_whole_rows(_found_grid)
	_counted()


## The gallery's tiles' skeletons in their places while it is asked (its
## first page or a search): as many as it shows, each a tile's own size.
func _found_skeletons() -> void:
	_found_grid.custom_minimum_size.y = 0.0
	_clear(_found_grid)
	_clear(_found_said)
	_found_said.visible = false
	for _n: int in FOUND_MOST:
		_found_grid.add_child(_tile_skeleton(PICTURE * 0.82))
	_whole_rows(_found_grid)


## Only whole rows of [param grid]'s tiles shown, or the one row there is: a
## tile left alone under a full row went (uxaudit8 #9: the gallery's sixth
## under five, its name cut by the card's foot).
## [param models] (the gallery's newest first) cut to [param most]: each
## maker's newest while another maker still has one to show, then filled
## from the rest in their order. uxaudit14 #4: newest first, New in the
## gallery was five of five by one maker, and a stranger asking "is anybody
## here?" was answered "one person", the other 14 makers never reached. A
## model with no maker said counts as its own.
static func one_a_maker(models: Array, most: int) -> Array:
	var picked: Array = []
	var rest: Array = []
	var makers: Dictionary = {}
	for one: Variant in models:
		if not (one is Dictionary):
			continue
		var maker: String = maker_of(one)
		if picked.size() < most and (maker.is_empty() or not makers.has(maker)):
			picked.append(one)
			if not maker.is_empty():
				makers[maker] = true
		else:
			rest.append(one)
	for one: Variant in rest:
		if picked.size() >= most:
			break
		picked.append(one)
	return picked


## Who made a gallery card [param one]: their handle where the card names
## their profile (by), else the name it credits (author); "" for none.
static func maker_of(one: Dictionary) -> String:
	var by: Variant = one.get("by")
	if by is Dictionary and not str((by as Dictionary).get("handle", "")).is_empty():
		return "@" + str((by as Dictionary)["handle"]).to_lower()
	return str(one.get("author", "")).strip_edges().to_lower() if one.get("author") is String else ""


static func _whole_rows(grid: GridContainer) -> void:
	var tiles: Array[Node] = grid.get_children()
	var columns: int = maxi(1, grid.columns)
	var shown: int = tiles.size() if tiles.size() <= columns else tiles.size() - tiles.size() % columns
	for n: int in tiles.size():
		var tile: Control = tiles[n] as Control
		if tile != null and tile.visible != (n < shown):
			tile.visible = n < shown


## Three real things shown (a model of theirs, a notice, the week's build,
## a gallery model): the moment is kept, for the first screen's time.
func _counted() -> void:
	if filled_ms < 0 and visible and real_items() >= 3:
		filled_ms = Time.get_ticks_msec()


func real_items() -> int:
	var came: Array = answer.get("came", []) if answer.get("came") is Array else []
	return models.size() + mini(came.size(), CAME_MOST) + (1 if answer.get("prompt") is Dictionary else 0) \
		+ found.size()


func _chose(what: Dictionary) -> void:
	chosen = what
	close("chosen")


## How many of [param what] ("continue", "came") it showed the last time it
## had an answer (ShellPrefs "start_seen"), at least one and at most
## [param most]: its skeletons hold that many places, so a return visit's
## page holds the size its answer will have. [param otherwise] before then.
static func _seen(what: String, otherwise: int, most: int) -> int:
	var seen: Variant = ShellPrefs.value("start_seen")
	var n: Variant = (seen as Dictionary).get(what) if seen is Dictionary else null
	return clampi(int(n), 1, most) if n is int or n is float else otherwise


static func _keep_seen(what: String, n: int) -> void:
	var seen: Variant = ShellPrefs.value("start_seen")
	var kept: Dictionary = (seen as Dictionary).duplicate() if seen is Dictionary else {}
	if kept.get(what) is int and int(kept[what]) == n:
		return
	kept[what] = n
	ShellPrefs.put("start_seen", kept)


# -- laid out ------------------------------------------------------------------------

func _lay() -> void:
	if _card == null:
		return
	var room: Vector2 = size
	if room.x <= 0.0:
		return
	# A phone is narrow whatever its units: 720 across a portrait one.
	var narrow: bool = room.x < NARROW or text_k > 1.0
	# A phone: the design system's sheet, as its other surfaces (uxaudit10
	# #10), from the window's foot and the width of it, its title beside a
	# 44-point x and New model and Open… at its foot, one to a line. It was the
	# desk's card wrapped, the buttons and an 8-point x over its own title.
	var sheet: bool = narrow and Phone.on() and not Phone.wide()
	var margin: float = 8.0 if narrow else 28.0
	var wide: float = minf(WIDEST, room.x - margin * 2.0)
	var tall: float = room.y - margin * 2.0 if narrow else minf(room.y - margin * 2.0, 760.0)
	# At a desk, no taller than what it holds: at 1440 x 900 its lower
	# third stood empty under the gallery's row (uxaudit10, 1440in_02). A
	# phone's sheet keeps the screen's height, as every sheet does.
	if not narrow and _column != null:
		var held: float = _column.get_combined_minimum_size().y \
			+ _card.get_theme_stylebox("panel").get_minimum_size().y
		tall = minf(tall, ceilf(held))
	_card.position = Vector2(floorf((room.x - wide) * 0.5), floorf((room.y - tall) * 0.5))
	_card.size = Vector2(wide, tall)
	var finger: float = Phone.px(get_viewport(), Phone.TARGET)
	if sheet:
		var top: float = Phone.px(get_viewport(), 12.0)
		wide = room.x
		_card.position = Vector2(0.0, top)
		_card.size = Vector2(room.x, room.y - top)
	var face: StringName = &"Sheet" if sheet else &"Dialog"
	if _card.theme_type_variation != face:
		_card.theme_type_variation = face
	var buttons_at: Container = _foot if sheet else _head
	for button: Button in [_new, _open_button]:
		if button.get_parent() != buttons_at:
			button.get_parent().remove_child(button)
			buttons_at.add_child(button)
			if not sheet:
				_head.move_child(button, _close.get_index())
		button.custom_minimum_size.y = finger if sheet else 0.0
	_foot.visible = sheet
	_close.custom_minimum_size = Vector2(finger, finger) if sheet else Vector2.ZERO
	# Level with the title's line in a sheet, not the middle of title and lead.
	_close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if sheet else Control.SIZE_SHRINK_CENTER
	var inner: float = wide - 44.0
	# Columns as wide as a picture, or as wide as its words grown for a finger.
	_continue.columns = clampi(floori((inner + 12.0) / (PICTURE.x * maxf(1.0, text_k * 0.9) + 12.0)), 2,
		CONTINUE_MOST)
	_shared_grid.columns = _continue.columns
	_found_grid.columns = clampi(floori((inner + 12.0) / (PICTURE.x * 0.82 * maxf(1.0, text_k * 0.75) + 12.0)),
		2, FOUND_MOST)
	_whole_rows(_found_grid)
	# What came back alone, the whole width, once the week's box has gone up
	# to lead or is not shown (_fill_lead).
	_middle.columns = 1 if narrow or _prompt_box.get_parent() != _middle or not _prompt_box.visible else 2
	# Beside What came back the week's card is its own height: its box keeps
	# the row's (BwSkeleton.hold), so nothing under it moves as it lands
	# shorter than its skeleton, and no room stands empty in it. Where it has
	# a column of its own, with the rest under it, it keeps its skeleton's.
	var week: Control = _prompt_box.find_child("StartPrompt", false, false) as Control
	if week != null:
		week.custom_minimum_size.y = 0.0 if _middle.columns == 2 else float(week.get_meta(&"held", 0.0))
	var titles_at: Container = _under_head if narrow and not sheet else _head
	if _titles.get_parent() != titles_at:
		_titles.get_parent().remove_child(_titles)
		titles_at.add_child(_titles)
		if titles_at == _head:
			_head.move_child(_titles, 0)
	_head_gap.visible = narrow and not sheet
	_under_head.visible = narrow and not sheet
	for tile: Control in _continue.get_children() + _shared_grid.get_children() + _found_grid.get_children():
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL


# -- the pieces ----------------------------------------------------------------------

func _tile(title: String, facts: String, picture: String, picture_size: Vector2,
		model_path: String = "") -> Button:
	var tile := Button.new()
	tile.focus_mode = Control.FOCUS_NONE
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.clip_contents = true
	# As wide as its column, which the grid shares out (_lay): a phone's two
	# columns are narrower than a picture's own width.
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.custom_minimum_size = Vector2(0, picture_size.y + 50.0 * text_k)
	tile.theme_type_variation = &"CardButton"
	var inside := VBoxContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inside.offset_left = 6
	inside.offset_top = 6
	inside.offset_right = -6
	inside.offset_bottom = -6
	inside.add_theme_constant_override("separation", 3)
	tile.add_child(inside)
	var frame := Panel.new()
	frame.name = "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = Vector2(0, picture_size.y - 12.0)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.clip_contents = true
	# A picture's ground, the theme's Well: a light one in light.
	frame.theme_type_variation = &"Well"
	inside.add_child(frame)
	var shown := TextureRect.new()
	shown.name = "Shown"
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(shown)
	# Its stored picture, or, with none or none that comes, its own file
	# drawn: a model is shown as itself, never as a letter. Its place
	# breathes until one lands (_landed).
	if not picture.is_empty() or not model_path.is_empty():
		BwSkeleton.cover(frame, 6.0)
	if not picture.is_empty():
		_picture_into(shown, picture, func() -> void:
			if not model_path.is_empty():
				_drawn_into(shown, model_path)
			else:
				_landed(shown, null))
	elif not model_path.is_empty():
		_drawn_into(shown, model_path)
	var name_line := _label(title, 13)
	name_line.name = "NameLine"
	name_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inside.add_child(name_line)
	var facts_line := _label(facts, 11, &"StatusText")
	facts_line.name = "FactsLine"
	facts_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inside.add_child(facts_line)
	return tile


## A tile's skeleton: the tile's own frame and size, its picture's place
## and its two lines breathing; not pressable.
func _tile_skeleton(picture_size: Vector2) -> Button:
	var tile: Button = _tile("", "", "", picture_size)
	tile.name = "TileWaiting"
	tile.disabled = true
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.mouse_default_cursor_shape = Control.CURSOR_ARROW
	BwSkeleton.cover(tile.find_child("Frame", true, false) as Control, 6.0)
	BwSkeleton.on_line(tile.find_child("NameLine", true, false) as Label, 0.7)
	BwSkeleton.on_line(tile.find_child("FactsLine", true, false) as Label, 0.45)
	return tile


## A tile's picture come, [param texture] (null: none to be had, its file
## not drawn either): its place stops breathing and the picture fades in.
func _landed(rect: TextureRect, texture: Texture2D, whole: bool = true) -> void:
	if not is_instance_valid(rect):
		return
	BwSkeleton.clear(rect.get_parent() as Control)
	if texture == null:
		return
	rect.texture = texture
	rect.set_meta("whole", whole)
	_one_ground(rect.get_parent() as Panel, texture)
	BwSkeleton.reveal(rect)


## A picture with a ground of its own (a gallery's photograph, a shared
## model's picture) laid on that ground: the frame takes the colour at the
## picture's corner, so the tile has one ground, not a pale box inside the
## Well's grey (the lead, 12-09). A model drawn here is see-through round
## the model and stands on the Well as it is.
func _one_ground(frame: Panel, texture: Texture2D) -> void:
	if frame == null:
		return
	# The corner ModelLibrary.picture read from the decoded image; never the
	# texture's own image, a GPU read-back that waits a frame on the web. A
	# picture without one (a model drawn here) is see-through round the model.
	if not texture.has_meta(&"corner"):
		frame.remove_theme_stylebox_override(&"panel")
		return
	var corner: Color = texture.get_meta(&"corner")
	if corner.a < 0.9:
		frame.remove_theme_stylebox_override(&"panel")
		return
	var well := frame.get_theme_stylebox(&"panel", &"Well") as StyleBoxFlat
	if well == null:
		return
	var own := well.duplicate() as StyleBoxFlat
	own.bg_color = Color(corner, 1.0)
	frame.add_theme_stylebox_override(&"panel", own)


## The screen's one strong button ([param main], the theme's primary) or a
## secondary one: they were a blue and a white wash of their own, white
## words on a light card in light.
func _button(words: String, main: bool) -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(36, 0)
	button.theme_type_variation = &"PrimaryButton" if main else &"SecondaryButton"
	return button


func _section(words: String) -> Label:
	return _label(words, 15, &"PanelTitle")


## Words of [param font_size] in [param role]'s colour (the theme's: the ink
## for &"", the status words' for StatusText).
func _label(words: String, font_size: int, role: StringName = &"", wrap: bool = false) -> Label:
	var made := Label.new()
	made.text = words
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.theme_type_variation = role
	made.add_theme_font_size_override("font_size", font_size)
	if wrap:
		made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		made.custom_minimum_size = Vector2(120, 0)
	return made


## [param box] emptied, and the names of what it held let go with it
## (controls_by_name): since loadingux a list is emptied for its skeletons
## when its ask begins, and filled again only when the answer comes, so a
## row's or a tile's name held a freed control the whole round trip.
func _clear(box: Container) -> void:
	var gone: Array[Node] = []
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
		gone.append(child)
	if gone.is_empty():
		return
	for key: String in _named.keys():
		var held: Variant = _named[key]
		if not is_instance_valid(held):
			_named.erase(key)
			continue
		var node: Node = held as Node
		for child: Node in gone:
			if child == node or child.is_ancestor_of(node):
				_named.erase(key)
				break


func _name(key: String, control: Control) -> void:
	_named[key] = control


## Its controls by name, for a browser check (Main._page_controls, twice a
## second on the web): only those on show. Each asked whether it is still
## there before it is cast: a release build casts a freed object without
## asking, and calls into the memory it had (rel-m402: "RuntimeError: null
## function", the 1280 page's app stopped behind Welcome back).
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	if not visible:
		return out
	for key: String in _named.keys():
		var held: Variant = _named[key]
		if not is_instance_valid(held):
			_named.erase(key)
			continue
		var control: Control = held as Control
		if control != null and control.is_visible_in_tree():
			out[key] = control
	return out


## What it shows, for a check (Main._tell_page).
func page_state() -> Dictionary:
	var came: Array = answer.get("came", []) if answer.get("came") is Array else []
	var pins: int = 0
	var items: Array = []
	for one: Variant in came:
		if not one is Dictionary:
			continue
		var item: Dictionary = one
		pins += 1 if bool(item.get("pinned", false)) else 0
		if items.size() < CAME_MOST:
			items.append({"kind": str(item.get("kind", "")), "pinned": bool(item.get("pinned", false)),
				"comment": int(item.get("comment", 0)) if item.get("comment") is float or item.get("comment") is int else 0,
				"model": str(item.get("model", ""))})
	var prompt: Variant = answer.get("prompt")
	var house: Variant = answer.get("village")
	return {"shown": visible, "title": _title.text if _title != null else "",
		# Their house in the village, at What came back's head: its plot (0 none).
		"village": int((house as Dictionary).get("plot", 0)) if house is Dictionary else 0,
		# Or the offer of it for the first house saved here and not in it.
		"village_offer": _came_list != null and _came_list.find_child("StartVillageOffer", false, false) != null,
		# The next guided build offered (nextbuild), at the head since
		# returnnext: which one next thing leads ("next", "prompt",
		# "continue"), and the quiet line of what was made ("" for none).
		"next_offer": lead_is == "next" and _lead_slot.find_child("StartNext", false, false) != null,
		"lead": lead_is, "made": _made.text if _made != null and _made.visible else "",
		"continue": models.size(), "came": mini(came.size(), CAME_MOST), "pins": pins,
		"prompt": SharedModels.worded(prompt as Dictionary, "title") if prompt is Dictionary else "",
		"found": found.size(), "found_for": found_for,
		# The gallery's row as laid out: its columns and the tiles in sight,
		# whole rows only (uxaudit8 #9); and whether Continue is headed.
		"found_columns": _found_grid.columns if _found_grid != null else 0,
		"found_shown": _found_grid.get_children().filter(func(tile: Node) -> bool:
			return (tile as Control).visible).size() if _found_grid != null else 0,
		"continue_headed": _continue_title != null and _continue_title.visible,
		"found_title": _found_title.text if _found_title != null else "", "real": real_items(), "asked": asked,
		"shown_ms": shown_ms, "filled_ms": filled_ms, "chosen": chosen, "items": items,
		"names": models.map(func(one: Dictionary) -> String: return str(one["name"])),
		"files": models.map(func(one: Dictionary) -> String: return str(one["path"]).get_file()),
		# Continue's models shown as left in a tab, their parts as it holds them.
		"left": models.filter(func(one: Dictionary) -> bool: return left_as.get(str(one["path"])) is Dictionary) \
			.map(func(one: Dictionary) -> Dictionary: return {"name": str(one["name"]),
				"bricks": int((left_as[str(one["path"])] as Dictionary).get("bricks", 0))}),
		"pictured": _pictured(_continue), "whole": _pictured(_continue, true), "held": _held.size(),
		# The newest tile's own picture, apart from the rest: a check waiting
		# for it on "pictured" was let go by an older tile's (returnvisit).
		"newest": {"pictured": _continue != null and _continue.get_child_count() > 0
				and _tile_pictured(_continue.get_child(0)),
			"whole": _continue != null and _continue.get_child_count() > 0
				and _tile_pictured(_continue.get_child(0), true)},
		# Continue's buildings (_fill_continue): how many, and the last few.
		"built": _built, "builds": _builds.duplicate(true),
		"faces": _faces(), "skeletons": get_tree().get_nodes_in_group(BwSkeleton.GROUP).filter(
			func(bone: Node) -> bool: return is_ancestor_of(bone) and (bone as Control).is_visible_in_tree()).size()
			if is_inside_tree() else 0}


## How many of [param grid]'s tiles show a picture; with [param whole], a
## picture of the whole model (the gallery's, or its file drawn with every part).
## Shown means drawn in full: a picture still fading in (BwSkeleton.reveal) is
## not yet what a person sees, and a crop of one's first frame was an empty
## frame (returnvisit, 12-18).
func _pictured(grid: Container, whole: bool = false) -> int:
	var n: int = 0
	if grid != null:
		for tile: Node in grid.get_children():
			n += 1 if _tile_pictured(tile, whole) else 0
	return n


## Whether [param tile] shows its picture in full ([method _pictured]).
static func _tile_pictured(tile: Node, whole: bool = false) -> bool:
	var shown: TextureRect = tile.find_child("Shown", true, false) as TextureRect if tile != null else null
	return shown != null and shown.texture != null and shown.modulate.a >= 1.0 \
		and (tile as CanvasItem).modulate.a >= 1.0 and (not whole or bool(shown.get_meta("whole", false)))


## How many came-back rows show whoever it was.
func _faces() -> int:
	var n: int = 0
	if _came_list != null:
		for row: Node in _came_list.get_children():
			n += 1 if row.find_child("Face", true, false) != null else 0
	return n


# -- pictures, links and words ---------------------------------------------------------

## The picture a gallery card or one of the account's links ([param one]) says
## the model has, as web/card.js pictureOf takes it: its small one (thumb, or
## has_thumb), else its page's (image, or has_image), else none (""). Never one
## guessed from its link: a model shared from the site has no .webp, and New in
## the gallery asked /m/S2rNeEU8c4.webp of every stranger's studio, a 404 that
## failed rel-m540's deploy check. An account's link (api/share.js ?op=mine)
## names its page's picture whether it has one or not, so an image beside
## has_image false is none.
static func card_picture(one: Dictionary) -> String:
	var id: String = str(one.get("id", ""))
	var known: bool = SharedModels.is_id(id)
	var thumb: String = _address_of(one.get("thumb"))
	if not thumb.is_empty():
		return thumb
	if known and one.get("has_thumb") == true:
		return "%s/m/%s.webp" % [Deployment.api_base(), id]
	var image: String = _address_of(one.get("image")) if one.get("has_image") != false else ""
	if not image.is_empty():
		return image
	if known and one.get("has_image") == true:
		return "%s/m/%s.png" % [Deployment.api_base(), id]
	return ""


## [param given] as an address to ask: one of the site's paths made whole, an
## address as it is; "" for anything else.
static func _address_of(given: Variant) -> String:
	var address: String = str(given) if given is String else ""
	if address.begins_with("/"):
		address = Deployment.api_base() + address
	return address if address.begins_with("http") else ""


## The picture at [param address] into [param rect]; [param otherwise] called
## when there is none to be had.
func _picture_into(rect: TextureRect, address: String, otherwise: Callable = Callable()) -> void:
	var texture: Texture2D = null
	if _covers.has(address):
		texture = _covers[address]
	elif pictures != null:
		var got: Dictionary = await pictures.fetch(address, ModelLibrary.MOST_COVER)
		texture = ModelLibrary.picture(got["bytes"]) if int(got.get("code", 0)) == 200 else null
		_covers[address] = texture
	if not is_instance_valid(rect):
		return
	if texture == null:
		if otherwise.is_valid():
			otherwise.call()
		else:
			_landed(rect, null)
		return
	_landed(rect, texture, true)


## [param rect] given the picture of the saved model at [param path], as a
## Continue tile gets it, for File › Open's cards (OpenDialog): drawn by this
## screen's drawer and kept in its cache, so a model drawn for one shows at
## once in the other. It asked for its link's /m/<link>.webp first, guessed: a
## 404 for a model shared with none (picguess). [param rect]'s parent breathes
## until it comes (BwSkeleton).
func picture_into(rect: TextureRect, path: String) -> void:
	_drawn_into(rect, path)


## [param rect] given the picture of the model file at [param path], drawn
## when it has none kept: in turn, one model at a time.
func _drawn_into(rect: TextureRect, path: String, since: int = -1) -> void:
	_drawing.append([rect, path, Time.get_ticks_msec() if since < 0 else since])
	if not _draw_running:
		_draw_running = true
		_draw_all()


func _draw_all() -> void:
	while not _drawing.is_empty() and is_inside_tree():
		var job: Array = _drawing.pop_front()
		var rect: TextureRect = job[0] as TextureRect if is_instance_valid(job[0]) else null
		if rect == null:
			continue
		var path: String = job[1]
		var since: int = int(job[2])
		if not FileAccess.file_exists(path):
			# Still on its way from the account (set_listed): drawn once here.
			if Time.get_ticks_msec() - since < COMING_MS:
				_drawing.append(job)
				await get_tree().create_timer(1.0).timeout
			else:
				_landed(rect, null)
			continue
		var waited_out: bool = Time.get_ticks_msec() - since >= COMING_MS
		var drawn: Array = await _drawing_of(path, waited_out)
		if not is_instance_valid(rect):
			continue
		var waiting: Array = drawn[2]
		if waiting.is_empty() or waited_out:
			# Whole, or all it will ever have: what the tile shows.
			_held.erase(path)
			_landed(rect, drawn[0], bool(drawn[1]))
			continue
		# Parts still coming over the wire: nothing shown yet, and drawn again
		# once they have come (_part_came), never as a model with holes in it.
		var parts: Dictionary = {}
		for id: String in waiting:
			parts[id] = true
		_held[path] = {"rect": rect, "parts": parts, "since": since}
		_watch_parts()
	_draw_running = false


## Told of each part the library gets or gives up on, and looking every
## [constant HELD_LOOK_S] beside that, while a drawing is held for its parts.
func _watch_parts() -> void:
	if library != null and not library.fetched.is_connected(_part_came):
		library.fetched.connect(_part_came)
		library.fetch_failed.connect(_part_failed)
	if _held_timer == null:
		_held_timer = Timer.new()
		_held_timer.wait_time = HELD_LOOK_S
		_held_timer.timeout.connect(_look_held)
		add_child(_held_timer)
	if _held_timer.is_stopped():
		_held_timer.start()


func _part_came(part_id: String) -> void:
	for path: String in _held.keys():
		var held: Dictionary = _held.get(path, {})
		if held.is_empty():
			continue
		(held["parts"] as Dictionary).erase(part_id)
		if (held["parts"] as Dictionary).is_empty():
			_draw_held(path)


func _part_failed(part_id: String, _reason: String) -> void:
	_not_coming[part_id] = true
	_part_came(part_id)


## Each held drawing whose parts are here now (one the library has without
## saying so: read from the web build's later part), or that has waited
## [constant COMING_MS], drawn again; the tiles gone, let go.
func _look_held() -> void:
	var now: int = Time.get_ticks_msec()
	for path: String in _held.keys():
		var held: Dictionary = _held.get(path, {})
		if held.is_empty():
			continue
		if not is_instance_valid(held["rect"]):
			_held.erase(path)
			continue
		var parts: Dictionary = held["parts"]
		for id: String in parts.keys():
			var info: PartLibrary.PartInfo = library.parts.get(id) if library != null else null
			if library == null or info == null or _not_coming.has(id) or library.is_resident(id) \
					or not library._on_disk(info.mesh_hash).is_empty():
				parts.erase(id)
		if parts.is_empty() or now - int(held["since"]) >= COMING_MS:
			_draw_held(path)
	if _held.is_empty() and _held_timer != null:
		_held_timer.stop()


func _draw_held(path: String) -> void:
	var held: Dictionary = _held.get(path, {})
	_held.erase(path)
	if not held.is_empty() and is_instance_valid(held["rect"]):
		_drawn_into(held["rect"], path, int(held["since"]))


## The picture of the model file at [param path], whether it has every part,
## and the parts still on their way ([texture or null, whole, waiting]): kept
## by its file's hash, or drawn by ModelThumbnail's drawer on a worker, so the
## frame goes on meanwhile. Not drawn while parts are on their way, unless
## [param partial]: they are asked for and the drawing waits for them.
func _drawing_of(path: String, partial: bool = false) -> Array:
	var key: String = FileAccess.get_md5(path)
	if key.is_empty():
		return [null, true, []]
	if _drawn.has(key):
		return [_drawn[key], true, []]
	var kept: String = DRAWN_AT + key + ".png"
	if FileAccess.file_exists(kept):
		var image: Image = Image.load_from_file(kept)
		if image != null and not image.is_empty():
			_drawn[key] = ImageTexture.create_from_image(image)
			return [_drawn[key], true, []]
	if library == null:
		return [null, true, []]
	var read: Dictionary = ModelThumbnail.model_text(path)
	if not str(read.get("error", "")).is_empty():
		return [null, true, []]
	var placed: Array[LdrModel.Placement] = LdrModel.parse(str(read["text"]), path.get_file()).flatten()
	# Each part's geometry where it lies (the build's or the library's
	# files), read on the worker; a part only in memory (fetched, or one of
	# the person's own) taken from there now.
	var files: Dictionary = {}
	var shapes: Dictionary = {}
	var missing: Array = []
	for placement: LdrModel.Placement in placed:
		var id: String = placement.part_id
		if files.has(id) or shapes.has(id):
			continue
		var info: PartLibrary.PartInfo = library.parts.get(id)
		var on_disk: String = library._on_disk(info.mesh_hash) if info != null else ""
		if not on_disk.is_empty():
			files[id] = on_disk
		elif library.is_resident(id):
			var mesh: Lbm.PartMesh = library.mesh_for(id)
			if mesh != null:
				shapes[id] = ModelThumbnail.Shape.of_part(mesh)
		elif info != null:
			missing.append(id)
	if not missing.is_empty():
		library.want(missing)
	# What may still come; one the library gave up on is drawn without.
	var waiting: Array = []
	for id: String in missing:
		if not _not_coming.has(id):
			waiting.append(id)
	if not waiting.is_empty() and not partial:
		return [null, false, waiting]
	var colours: Dictionary = {}
	for code: Variant in library.colors:
		var colour: PartLibrary.BrickColor = library.colors[code]
		colours[int(code)] = Color(colour.rgb, float(colour.alpha) / 255.0)
	# A function's first run on two threads at once can take the engine
	# down (WorkerTasks.first_here): the first part read here.
	if not _shapes_read and not files.is_empty():
		_shapes_read = true
		var first: String = str(files.keys()[0])
		var shape: ModelThumbnail.Shape = ModelThumbnail.Shape.read(str(files[first]))
		files.erase(first)
		if shape != null:
			shapes[first] = shape
	var out: Dictionary = {}
	var lock := Mutex.new()
	# Through WorkerTasks, which waits for it if the app quits while it is
	# drawn: left in the pool, its lambda outlived the scripts (sheetsibs).
	var task: int = WorkerTasks.add(func() -> void:
		var all: Dictionary = shapes.duplicate()
		for id: String in files:
			var shape: ModelThumbnail.Shape = ModelThumbnail.Shape.read(str(files[id]))
			if shape != null:
				all[id] = shape
		var names: Dictionary = {}
		for id: String in all:
			names[id] = id
		var drawer := ModelThumbnail.Drawer.new()
		drawer.alone = true
		drawer.colours = colours
		var image: Image = drawer.draw(placed, names, all, DRAWN_SIZE)
		lock.lock()
		out["image"] = image
		lock.unlock(), false, "studio start picture")
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerTasks.collect(task)
	lock.lock()
	var image: Image = out.get("image")
	lock.unlock()
	if image == null:
		return [null, missing.is_empty(), waiting]
	var texture := ImageTexture.create_from_image(image)
	if missing.is_empty():
		_drawn[key] = texture
		DirAccess.make_dir_recursive_absolute(DRAWN_AT)
		image.save_png(kept)
	return [texture, missing.is_empty(), waiting]


## Whoever a came-back row names, as the site and the account button show
## them (BwFace): their picture or minifigure over the first letter of their
## name on their colour. [param who] names one the answer gives no person for.
func _face_of(by: Variant, who: String) -> Control:
	var face := BwFace.made(roundf(FACE * text_k))
	face.show_person(by if by is Dictionary else {}, who, pictures)
	return face


## The link a saved model was shared under (its 0 !BRICKWORKS SHARE line,
## ModelStore.SHARE_META), or "": read from its head, once a change.
static func link_of(path: String) -> String:
	var modified: int = FileAccess.get_modified_time(path)
	var kept: Variant = _links.get(path)
	if kept is Array and int((kept as Array)[0]) == modified:
		return str((kept as Array)[1])
	var link: String = ""
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file != null:
		var read: int = 0
		while not file.eof_reached() and read < HEAD_LINES:
			var line: String = file.get_line().strip_edges()
			read += 1
			if line.begins_with(ModelStore.SHARE_META):
				var id: String = line.substr(ModelStore.SHARE_META.length()).strip_edges()
				link = id if SharedModels.is_id(id) else ""
				break
	_links[path] = [modified, link]
	return link


## The saved model shared under [param link]: its path, or "" for none here.
## What a person typed or pasted, as the gallery searches it: a no-break,
## wide or other Unicode space read as a space, the zero-width ones gone,
## runs of spaces made one.
static func plain(typed: String) -> String:
	var out: String = ""
	for i: int in typed.length():
		var c: int = typed.unicode_at(i)
		if c in [0x200B, 0x200C, 0x200D, 0x2060, 0xFEFF, 0xAD]:
			continue
		var space: bool = c < 32 or c == 0x7F or c in [0xA0, 0x1680, 0x202F, 0x205F, 0x3000, 0x2028, 0x2029] \
			or (c >= 0x2000 and c <= 0x200A)
		out += " " if space else String.chr(c)
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges()


static func saved_with(link: String, saved: Array) -> String:
	if not SharedModels.is_id(link):
		return ""
	for entry: Variant in saved:
		if entry is ModelStore.Entry and link_of((entry as ModelStore.Entry).path) == link:
			return (entry as ModelStore.Entry).path
	return ""


static func _parts_words(n: int) -> String:
	if n == 1:
		return "1 part"
	var digits: String = str(n)
	var grouped: String = ""
	while digits.length() > 3:
		grouped = "," + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	return "%s parts" % (digits + grouped)


## "just now", "5 min ago", "3 h ago", "yesterday", "4 days ago" or a date,
## for a time in unix seconds.
static func _ago_unix(at: int) -> String:
	if at <= 0:
		return ""
	var gone: int = maxi(0, int(Time.get_unix_time_from_system()) - at)
	if gone < 60:
		return "just now"
	if gone < 3600:
		return "%d min ago" % (gone / 60)
	if gone < 86400:
		return "%d h ago" % (gone / 3600)
	if gone < 2 * 86400:
		return "yesterday"
	if gone < 30 * 86400:
		return "%d days ago" % (gone / 86400)
	return ModelVersions.when_saved(at).get_slice(" at ", 0)


static func _ago_iso(at: String) -> String:
	if at.is_empty():
		return ""
	return _ago_unix(int(Time.get_unix_time_from_datetime_string(at.left(19))))
