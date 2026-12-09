## The library: any of LDraw's models of real sets, or a model the community
## shared, opened in a tab of its own (File, Open, From the library…).
##
## Two shelves behind two buttons along the top, as My collection has its
## pages, over the model like it (consulted and dismissed, and wants the
## room):
##
##   LDraw sets   every model of a real set in LDraw's Official Model
##                Repository (ModelLibrary), searched by name, set
##                number, theme or designer, and by theme, decade and
##                size, sorted
##   Community    the gallery at brickworks.diy/gallery (api/share.js
##                ?op=list), searched by words, kind and size, sorted
##
## The search is first, under the shelves' buttons, edged as a control is
## and marked by a magnifier: below the shelf's note it was a field with no
## edge between two lines of small print, and the owner asked for a search
## (2026-10-29). It asks again as the person types, a moment after the last
## key; its words go with them to the other shelf. Ctrl+F (Cmd+F) comes to
## it while the library shows, Escape clears it, and Enter opens the first
## model found (on a phone, whose screen's keyboard has an Enter for every
## field, Enter only asks). Words that find nothing say so where the covers
## would be, with the ways to find more: the search cleared, the filters
## let go, the other shelf.
##
## Each is a grid of covers, a page at a time. Open puts the model in a new
## tab (TabSession.open_another: a new window on the desktop), so the model
## on this baseplate is never touched. A set opens as the repository has
## it, credited to the LDraw member who made it, under its licence, with
## its LDraw page (ModelStore.credit, in Properties); a community model is
## copied into the person's models as Open in Brickworks on its page does
## (/app?copy=, Main._maybe_copy), all rights reserved ones too, and no
## more than that allows.
class_name LibraryDialog
extends PanelContainer

const WIDE := 980.0
const TALL := 700.0
## A card is at least this wide; the grid fits as many as the room takes.
const CARD := 168.0
const GAP := 10.0
const COVER_TALL := 112.0
## Cards' skeletons laid while a page is asked: three rows of four, more
## than the dialog shows at once.
const SKELETONS := 12
## Covers asked for at once.
const FETCHING := 4
## The gallery's sorts, as its page names them (api/_directory.js SORTS).
const GALLERY_SORTS: Array = [["newest", "Newest"], ["top", "Top builds"], ["builds", "Most built"],
	["likes", "Most liked"], ["views", "Most viewed"], ["remixes", "Most remixed"]]
const DISCLAIMER := ("LEGO® is a trademark of the LEGO Group of companies which does not sponsor, "
	+ "authorize or endorse this app.")
## The magnifier at the search's end while it is empty; its clear button
## takes the place once something is typed.
const MAGNIFIER := "res://assets/ui/tools/search.svg"
const MAGNIFIER_TALL := 14.0

var app: Node
var books: ModelLibrary

var _source: String = "sets"
var _tabs: Dictionary = {}
var _controls: Dictionary = {}
var _status: Label
var _trouble: VBoxContainer
var _note: Label
var _search: LineEdit
var _theme: OptionButton
var _decade: OptionButton
var _size: OptionButton
var _sort: OptionButton
var _kind: OptionButton
var _sets_row: Array[Control] = []
var _community_row: Array[Control] = []
var _scroll: ScrollContainer
var _grid: GridContainer
var _page_words: Label
var _previous: Button
var _next: Button
## The row of Previous, the page and Next (ux14).
var _foot: Control
var _typing: Timer
## Said where the covers would be when the words typed find nothing.
var _none: VBoxContainer
var _none_words: Label
var _none_hint: Label
var _let_go: Button
var _elsewhere: Button
## The dialog's column, and the row of filters the search leads at a desk.
var _column: VBoxContainer
var _filters: HFlowContainer
## On a phone's sheet: what is under the search, in one scroll ([method
## _lay_for_sheet]); null until a sheet first holds the library.
var _sheet_scroll: ScrollContainer
var _sheet_column: VBoxContainer
## What goes into that scroll on a phone, in its order: the filters, the
## shelf's note, the count, the covers, the pages and the trademark line.
var _under_search: Array[Control] = []
## How the covers' own list takes a pointer at a desk, given back when the
## sheet is a desk's dialog again.
var _scroll_filter: Control.MouseFilter = Control.MOUSE_FILTER_STOP

var _page: int = 1
var _pages: int = 1
var _more: bool = false
## What is shown now: {"id", "name", "kind": "set"|"community", "facts",
## "credit", "picture" (a path in the library or an address)}.
var _shown: Array = []
var _covers: Dictionary = {}
var _wanted: Array = []
var _fetchers: int = 0
## Bumped at every fill, so an answer to an older question is dropped.
var _asked: int = 0
## The fill whose answer is shown: [member _asked] once it has come.
var _answered: int = 0
## What the shelf said last, for a probe and the page.
var last: Dictionary = {}

## What Open did, for the status bar: the screen's own line says the rest.
signal said(text: String)


## Put the panel on screen, hidden.
func attach(main: Node) -> void:
	app = main
	books = main.get("_model_library")
	# A dialog over the model (a sheet on a phone), its title and × the
	# dialog's, Escape closing it as every panel (BwPanel, panels 12-06):
	# Escape did nothing on it, and it had a Close of its own.
	BwPanel.hold(main, "Library", self, WIDE, TALL)
	resized.connect(_fit)


func _ready() -> void:
	visible = false
	_build()


## The themes in the language chosen now (ModelLibrary.theme_said).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _theme != null and _theme.item_count > 1:
		var themes := PackedStringArray()
		for n: int in range(1, _theme.item_count):
			themes.append(str(_theme.get_item_metadata(n)))
		_say_themes(themes)


## The theme list after Any, each as the language says it and in its order
## ("Sonstige" among the S's, not where "Other" was); the one chosen stays.
func _say_themes(themes: PackedStringArray) -> void:
	var chosen: String = _picked(_theme)
	var said: Array = []
	for theme: String in themes:
		said.append([ModelLibrary.theme_said(theme), theme])
	said.sort_custom(func(a: Array, b: Array) -> bool: return str(a[0]) < str(b[0]))
	while _theme.item_count > 1:
		_theme.remove_item(_theme.item_count - 1)
	_theme.select(0)
	for pair: Array in said:
		_theme.add_item(str(pair[0]))
		_theme.set_item_metadata(_theme.item_count - 1, pair[1])
		_theme.set_item_auto_translate_mode(_theme.item_count - 1, Node.AUTO_TRANSLATE_MODE_DISABLED)
		if pair[1] == chosen:
			_theme.select(_theme.item_count - 1)


## Open on a shelf: "sets" or "community".
func open(source: String = "") -> void:
	HudFront.show_panel(self)
	# A dialog or a phone's sheet is chosen as it is shown (BwPanel._open).
	_lay_for_sheet(_on_phone())
	# Drawn for the screen it is on now: a browser's ratio is known only
	# once the page is up.
	_search.right_icon = Icons.icon_for(MAGNIFIER, MAGNIFIER_TALL, Icons.density(self))
	_show(source if not source.is_empty() else _source)


func is_showing() -> bool:
	return visible


func close() -> void:
	visible = false
	_tell_page()


## Where each control is, for a browser test to press it as a person does:
## its close the dialog's ×.
func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	var held: BwPanel = BwPanel.of(self)
	if held != null:
		_controls["library_done"] = held.dialog.close_button()
	return _controls


## Ctrl+F (Cmd+F on a Mac) while the library shows: the keys to its search,
## what it says chosen, so the next words replace them. Over the model, the
## engine had no Ctrl+F and the app's own F fitted the view behind.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or not is_visible_in_tree():
		return
	if key.keycode == KEY_F and (key.ctrl_pressed or key.meta_pressed) and not key.alt_pressed \
			and not key.shift_pressed:
		_search.grab_focus()
		_search.select_all()
		get_viewport().set_input_as_handled()


## Its covers laid again for the room its dialog gives it.
func _fit() -> void:
	_lay_grid.call_deferred()


# --- on a phone ---------------------------------------------------------

## Whether a phone's sheet holds it now (BwPanel): laid out for one.
func _on_phone() -> bool:
	var held: BwPanel = BwPanel.of(self)
	return held != null and held.on_phone()


## On a phone's sheet the search stands under the shelves' chips and all
## under it scrolls as one: the filters, the shelf's note, the count, the
## covers at their own height, the pages and the trademark line. The covers'
## own list had what the rest left of the sheet: 117 points of an 844 phone,
## less than one card, its Open under the list's foot; and with the keyboard
## up the sheet could be no shorter than the rest, so the trademark line
## stood under the keys (dialogs_390, phone390). At a desk and on a tablet
## the filters stay over the covers' list, which scrolls.
func _lay_for_sheet(phone: bool) -> void:
	if _column == null or phone == (_sheet_scroll != null and _sheet_scroll.visible):
		return
	if phone and _sheet_scroll == null:
		_sheet_scroll = ScrollContainer.new()
		_sheet_scroll.name = "SheetScroll"
		_sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_sheet_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_sheet_scroll.follow_focus = true
		_sheet_column = VBoxContainer.new()
		_sheet_column.theme_type_variation = &"DialogColumn"
		_sheet_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sheet_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_sheet_scroll.add_child(_sheet_column)
		_column.add_child(_sheet_scroll)
	# The search under the chips, or back at the head of the filters' row.
	if phone:
		_put(_search, _column, 1)
	else:
		_put(_search, _filters, 0)
	var into: Container = _sheet_column if phone else _column
	for part: Control in _under_search:
		_put(part, into, -1)
	if _sheet_scroll != null:
		_column.move_child(_sheet_scroll, -1)
		_sheet_scroll.visible = phone
	# The covers at their own height in the one scroll, a finger's drag over
	# them let through to it.
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if phone \
		else ScrollContainer.SCROLL_MODE_AUTO
	_scroll.size_flags_vertical = Control.SIZE_FILL if phone else Control.SIZE_EXPAND_FILL
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS if phone else _scroll_filter
	_lay_grid.call_deferred()


## On a phone's sheet, the count and the covers under it at the top of what
## scrolls: what the words typed found, under the search as they are typed
## (above the keyboard the filters and the note left them no room), and a
## new page from its first card.
func _to_results() -> void:
	if _sheet_scroll == null or not _sheet_scroll.visible:
		return
	await LaidOut.settled(self)
	if is_instance_valid(_sheet_scroll) and _sheet_scroll.visible:
		_sheet_scroll.scroll_vertical = int(_status.position.y)


## [param node] moved into [param parent], at [param index] (-1: last).
static func _put(node: Control, parent: Container, index: int) -> void:
	if node.get_parent() != parent:
		node.reparent(parent, false)
	parent.move_child(node, index)


# --- building the panel -------------------------------------------------

func _build() -> void:
	# A dialog's body (BwPanel): its title and its × are the dialog's.
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	add_child(column)

	var header := HFlowContainer.new()
	header.theme_type_variation = &"ButtonFlow"
	column.add_child(header)
	# The second shelf is the gallery the site names so (brickworks.diy/gallery),
	# where a remix begins: called Community here, it was one place by two names (ux12).
	# Its shelves are chips, the one shown on, as the parts browser's are.
	for shelf: Array in [["sets", "LDraw sets"], ["community", "Gallery"]]:
		var tab := Button.new()
		tab.text = shelf[1]
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.theme_type_variation = &"Chip"
		var named: String = shelf[0]
		tab.pressed.connect(func() -> void: _show(named))
		header.add_child(tab)
		_tabs[named] = tab
		_controls["library_tab_" + named] = tab

	# The search and the filters first, the shelf's note after them.
	var filters := HFlowContainer.new()
	filters.theme_type_variation = &"ButtonFlow"
	column.add_child(filters)
	_search = LineEdit.new()
	_search.custom_minimum_size = Vector2(220, 0)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The system's field, as the choices beside it are (uxaudit): it was the
	# engine's box edged by hand, a second field look in one dialog.
	_search.theme_type_variation = &"Field"
	_search.clear_button_enabled = true
	_search.resized.connect(_fit_search_words)
	_search.accessibility_description = ("%s+F comes here; Escape clears it; Enter opens the first "
		+ "found") % EditVerbs.held_key()
	# Escape clears the words; once there are none it leaves the field, not
	# the dialog (FocusGuard).
	_search.set_meta(FocusGuard.CLEAR_ON_ESCAPE, true)
	_search.text_changed.connect(_typed)
	_search.text_submitted.connect(_entered)
	_search.focus_entered.connect(_tell_page)
	_search.focus_exited.connect(_tell_page)
	filters.add_child(_search)
	_controls["library_search"] = _search
	_typing = Timer.new()
	_typing.one_shot = true
	_typing.wait_time = 0.35
	_typing.timeout.connect(_words_typed)
	add_child(_typing)

	_theme = _choice(filters, "library_theme", "Which theme of sets")
	_decade = _choice(filters, "library_decade", "Which years the sets came out")
	_kind = _choice(filters, "library_kind", "What kind of model")
	for kind: String in ModelKinds.ids():
		_kind.add_item(ModelKinds.label(kind))
		_kind.set_item_metadata(_kind.item_count - 1, kind)
	_size = _choice(filters, "library_size", "How many parts")
	# The sizes in the gallery's own words, short: a list as wide as its
	# longest item pushed Sort onto a line of its own.
	for size: Array in [["small", "Under 200 parts"], ["medium", "200 to 999 parts"],
			["large", "1,000 parts or more"]]:
		_size.add_item(size[1])
		_size.set_item_metadata(_size.item_count - 1, size[0])
	_sort = OptionButton.new()
	_sort.focus_mode = Control.FOCUS_NONE
	_sort.add_theme_font_size_override("font_size", 12)
	_sort.tooltip_text = "Which first"
	_sort.item_selected.connect(func(_at: int) -> void: _refill())
	filters.add_child(_sort)
	_controls["library_sort"] = _sort
	_sets_row = [_theme, _decade]
	_community_row = [_kind]

	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 11)
	_note.modulate = Color(1, 1, 1, 0.6)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_note)

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_status.modulate = Color(1, 1, 1, 0.75)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# How many the words found, said to a screen reader as it changes.
	_status.accessibility_live = AccessibilityServer.LIVE_POLITE
	column.add_child(_status)
	# Where the list says it could not be had, with Retry (BwStateRow), in
	# the cards' place.
	_trouble = VBoxContainer.new()
	_trouble.visible = false
	column.add_child(_trouble)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.resized.connect(_lay_grid)
	column.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", int(GAP))
	_grid.add_theme_constant_override("v_separation", int(GAP))
	_scroll.add_child(_grid)

	_none = VBoxContainer.new()
	_none.visible = false
	_none.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_none.alignment = BoxContainer.ALIGNMENT_CENTER
	_none.add_theme_constant_override("separation", 8)
	column.add_child(_none)
	_none_words = Label.new()
	_none_words.add_theme_font_size_override("font_size", 15)
	_none_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_none_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_none_words.accessibility_live = AccessibilityServer.LIVE_POLITE
	_none.add_child(_none_words)
	_none_hint = Label.new()
	_none_hint.add_theme_font_size_override("font_size", 12)
	_none_hint.modulate = Color(1, 1, 1, 0.75)
	_none_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_none_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_none.add_child(_none_hint)
	var ways := HFlowContainer.new()
	ways.alignment = FlowContainer.ALIGNMENT_CENTER
	ways.add_theme_constant_override("h_separation", 8)
	ways.add_theme_constant_override("v_separation", 6)
	_none.add_child(ways)
	_button(ways, "Clear the search", _clear_search, "library_clear_search")
	_let_go = _button(ways, "", _any_filter, "library_any_filter")
	_elsewhere = _button(ways, "", func() -> void: _show("community" if _source == "sets" else "sets"),
		"library_search_elsewhere")

	# The pages' row, in the middle and only when there is more than one
	# page: greyed Previous and Next round "Page 1 of 1" were three words of
	# nothing to press, squeezed against the trademark line on a phone
	# (ux13, left 4).
	var foot := HFlowContainer.new()
	foot.alignment = FlowContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("h_separation", 8)
	foot.add_theme_constant_override("v_separation", 4)
	column.add_child(foot)
	_foot = foot
	_previous = _button(foot, "‹ Previous", func() -> void: _turn(-1), "library_previous")
	_page_words = Label.new()
	_page_words.add_theme_font_size_override("font_size", 12)
	_page_words.modulate = Color(1, 1, 1, 0.7)
	foot.add_child(_page_words)
	_next = _button(foot, "Next ›", func() -> void: _turn(1), "library_next")
	# Under the pages' row, as wide as the panel: beside it, on a phone, it
	# was a column a third of the width wrapped to six lines, and the cards
	# above lost that height (ux12, the fan's walk at 390).
	var mark := Label.new()
	mark.text = DISCLAIMER
	# Quiet words, the theme's FieldHelp (uxaudit): it was 10, off the type
	# scale, faded by hand.
	mark.theme_type_variation = &"FieldHelp"
	mark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Clear of the pages' row above it.
	var clear := Control.new()
	clear.custom_minimum_size = Vector2(0, 6)
	column.add_child(clear)
	column.add_child(mark)
	_column = column
	_filters = filters
	_under_search = [filters, _note, _status, _trouble, _scroll, _none, foot, clear, mark]
	_scroll_filter = _scroll.mouse_filter


func _choice(row: Container, named: String, tip: String) -> OptionButton:
	var choice := OptionButton.new()
	choice.focus_mode = Control.FOCUS_NONE
	choice.theme_type_variation = &"FieldOption"
	choice.tooltip_text = tip
	choice.add_item("Any " + {"library_theme": "theme", "library_decade": "year",
		"library_kind": "kind", "library_size": "size"}[named])
	choice.set_item_metadata(0, "")
	choice.item_selected.connect(func(_at: int) -> void: _refill())
	row.add_child(choice)
	_controls[named] = choice
	return choice


func _button(row: Container, text: String, action: Callable, named: String = "",
		tip: String = "") -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(action)
	row.add_child(button)
	if not named.is_empty():
		_controls[named] = button
	return button


# --- the shelves --------------------------------------------------------

## What the search says it takes, longest first: the first that fits the
## field whole, in the language drawn. ux12's "Set number or name, theme,
## designer" needed 459 points of a phone's 348 and was cut again (ux13's
## walk); each shorter one keeps the set number first.
const SEARCH_WORDS := {
	"sets": ["Set number or name, theme, designer", "Set number or name", "Set number"],
	"community": ["Model name, designer or tag", "Model name or designer", "Model name"],
}


## The search's words fitted to its width ([constant SEARCH_WORDS]), as the
## shelf changes and as the field is laid out.
func _fit_search_words() -> void:
	if _search == null:
		return
	var choices: Array = SEARCH_WORDS["sets" if _source == "sets" else "community"]
	var font: Font = _search.get_theme_font("font")
	var size: int = _search.get_theme_font_size("font_size")
	var room: float = _search.size.x - _search.get_theme_stylebox("normal").get_minimum_size().x \
		- (_search.right_icon.get_width() if _search.right_icon != null else 0)
	var chosen: String = choices.back()
	for words: String in choices:
		if font == null or room <= 0.0 or font.get_string_size(_search.tr(words),
				HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room:
			chosen = words
			break
	if _search.placeholder_text != chosen:
		_search.placeholder_text = chosen

func _show(source: String) -> void:
	_source = source
	for name: String in _tabs:
		(_tabs[name] as Button).button_pressed = name == source
	var sets: bool = source == "sets"
	for control: Control in _sets_row:
		control.visible = sets
	for control: Control in _community_row:
		control.visible = not sets
	# What each shelf's words are matched against: ModelLibrary.search, and
	# the gallery's directory_words (supabase/directory.sql). Short, the set
	# number first: a phone's field beside Any theme showed "Search sets by
	# na", and a fan with a set's number never read that it takes one (ux12).
	_fit_search_words()
	_search.accessibility_name = "Search the LDraw sets" if sets else "Search the gallery's models"
	_note.text = ("Models of real LEGO® sets from LDraw's Official Model Repository, each made by "
		+ "the LDraw member credited and free to use under its licence. Open puts one in a new %s; "
		+ "the model here stays as it is.") % _tab_word() if sets else ("Models people built in "
		+ "Brickworks and shared in its gallery. Open copies one into your models in a new %s, as Open in "
		+ "Brickworks on its page does: credit its designer and keep to its licence.") % _tab_word()
	_sort.clear()
	if sets:
		for sort: String in ModelLibrary.SORTS:
			_sort.add_item(str(ModelLibrary.SORT_WORDS[sort]))
			_sort.set_item_metadata(_sort.item_count - 1, sort)
	else:
		for sort: Array in GALLERY_SORTS:
			_sort.add_item(str(sort[1]))
			_sort.set_item_metadata(_sort.item_count - 1, sort[0])
	_refill()


static func _tab_word() -> String:
	return "tab" if OS.has_feature("web") else "window"


## Ask again from the first page: the search or a filter changed.
func _refill() -> void:
	_page = 1
	await _fill()


## Words typed: asked a moment after the last key, and at once when the
## field is emptied (its clear button, Escape, Clear the search).
func _typed(text: String) -> void:
	if text.strip_edges().is_empty():
		_typing.stop()
		_refill()
	else:
		_typing.start()


## The words typed asked for, the moment after the last key; on a phone's
## sheet what they found under the search, above the keyboard. Only these:
## the field has the keys as the library opens, and the shelf opened with its
## filters and note scrolled away.
func _words_typed() -> void:
	await _refill()
	if _search.has_focus():
		_to_results()


## Enter: the first model found opened, as its Open does, in the press (a
## browser opens a tab only in answer to one); asked first when the words
## have not been yet. On a phone it only asks: its screen's keyboard has an
## Enter for every field, and the person has not seen what was found.
func _entered(_text: String) -> void:
	_typing.stop()
	if Phone.on():
		await _refill()
		_to_results()
		return
	if not _answers_the_field():
		await _refill()
		if not visible or not _answers_the_field():
			return
	if not _shown.is_empty():
		_open_card(_shown[0])


## Whether what is shown is the answer to the words in the field now.
func _answers_the_field() -> bool:
	return _answered == _asked and last.get("source") == _source \
		and str((last.get("ask", {}) as Dictionary).get("q", "")) == _search.text.strip_edges()


func _clear_search() -> void:
	# Asked again at once: clear() sends text_changed (_typed).
	_search.clear()
	# The keys back in the field for the next words; not on a phone, where
	# that brings its keyboard up over what came back.
	if not Phone.on():
		_search.grab_focus()


## Every filter of the shelf showing back at Any, and asked again.
func _any_filter() -> void:
	for choice: OptionButton in [_theme, _decade, _kind, _size]:
		if choice.visible:
			choice.select(0)
	_refill()


## The filters chosen on the shelf showing, in their own words: Town, 1980s.
func _filtering() -> PackedStringArray:
	var chosen := PackedStringArray()
	for choice: OptionButton in [_theme, _decade, _kind, _size]:
		if choice.visible and choice.selected > 0:
			chosen.append(choice.get_item_text(choice.selected))
	return chosen


func _turn(by: int) -> void:
	_page = maxi(1, _page + by)
	await _fill()
	_scroll.scroll_vertical = 0
	_to_results()


static func _picked(choice: OptionButton) -> String:
	return str(choice.get_item_metadata(choice.selected)) if choice.selected >= 0 else ""


## What the filters ask now, for the shelf showing.
func asking() -> Dictionary:
	var ask: Dictionary = {"q": _search.text.strip_edges(), "size": _picked(_size),
		"sort": _picked(_sort), "page": _page}
	if _source == "sets":
		ask["theme"] = _picked(_theme)
		ask["decade"] = _picked(_decade)
	else:
		ask["kind"] = _picked(_kind)
	return ask


func _fill() -> void:
	_asked += 1
	var asked: int = _asked
	# The cards' skeletons in their places while the page is asked, never
	# "Looking…" over the last page's cards (docs/APP_DESIGN_SYSTEM.md "Loading").
	_say("")
	_show_trouble("")
	_none.visible = false
	_scroll.visible = true
	_lay_skeletons(clampi(_shown.size(), 4, SKELETONS) if not _shown.is_empty() else SKELETONS)
	var found: Dictionary
	if _source == "sets":
		found = await _sets(asking())
	else:
		found = await _community(asking())
	if asked != _asked:
		return
	_answered = asked
	_shown = found.get("models", [])
	_pages = int(found.get("pages", 1))
	_more = bool(found.get("more", false))
	_previous.disabled = _page <= 1
	_next.disabled = not (_page < _pages or _more)
	_page_words.text = ("Page %d of %d" % [_page, _pages]) if _source == "sets" else "Page %d" % _page
	_foot.visible = _page > 1 or _page < _pages or _more
	_say(str(found.get("said", "")))
	# Words that found nothing: said where the covers would be. With no
	# words, the filters alone, the status line says it as it did.
	var words: String = _search.text.strip_edges()
	var none: bool = bool(found.get("answered", false)) and _shown.is_empty() and not words.is_empty()
	if none:
		_say_none(words)
	# Not answered at all: what failed, and Retry, where the cards would be.
	var failed: bool = not bool(found.get("answered", false)) and _shown.is_empty()
	_show_trouble(str(found.get("said", "")) if failed else "")
	if failed:
		_say("")
	_none.visible = none
	_scroll.visible = not none and not failed
	_status.visible = not none and not failed
	last = {"asked": asked, "source": _source, "ask": asking(), "total": int(found.get("total", _shown.size())),
		"shown": _shown.map(func(one: Dictionary) -> String: return str(one["id"])),
		"status": _status.text, "none": _none_words.text if none else ""}
	_lay_cards()
	_tell_page()


## Nothing found for [param words]: what was asked, and the ways to more.
func _say_none(words: String) -> void:
	var sets: bool = _source == "sets"
	var quoted: String = "“%s”" % words.left(60)
	var filtering: PackedStringArray = _filtering()
	_none_words.text = ("No set matches %s" if sets else "Nothing in the gallery matches %s") % quoted
	_none_hint.text = ("Try fewer words or another spelling, or a set number such as 6056 or 10179-1."
		if sets else "Try fewer words or another spelling: a model's name, its designer or a tag.")
	if not filtering.is_empty():
		_none_hint.text += " Searched only within the filters chosen: %s." % " · ".join(filtering)
	_let_go.visible = not filtering.is_empty()
	_let_go.text = "Any theme, year and size" if sets else "Any kind and size"
	_elsewhere.text = "Search the gallery for %s" % quoted if sets else "Search LDraw sets for %s" % quoted
	_say(_none_words.text + ".")


## A page of sets: {"models", "pages", "total", "said"}.
func _sets(ask: Dictionary) -> Dictionary:
	if books == null:
		return {"said": "This app has no library."}
	var every: Array = await books.models()
	if every.is_empty():
		return {"said": books.trouble}
	if _theme.item_count == 1:
		_say_themes(ModelLibrary.themes(every))
		for decade: String in ModelLibrary.decades(every):
			_decade.add_item(decade)
			_decade.set_item_metadata(_decade.item_count - 1, decade)
	var found: Dictionary = ModelLibrary.search(every, ask)
	var cards: Array = []
	for entry: Dictionary in found["models"]:
		var facts := PackedStringArray()
		if not str(entry["set"]).is_empty():
			facts.append(str(entry["set"]))
		if int(entry["year"]) > 0:
			facts.append(str(entry["year"]))
		facts.append(ModelLibrary.parts_words(entry))
		cards.append({"id": entry["id"], "name": ModelLibrary.tidy(str(entry["name"])), "kind": "set",
			"facts": " · ".join(facts), "theme": ModelLibrary.tidy(str(entry["theme"])),
			"credit": _credit_line(str(entry["author"]), str(entry["licence"])),
			"picture": entry["cover"], "entry": entry, "licence": str(entry["licence"])})
	_page = int(found["page"])
	var total: int = int(found["total"])
	return {"models": cards, "pages": int(found["pages"]), "total": total, "answered": true,
		"said": ("%s of %s sets" % [CollectionDialog._comma(total), CollectionDialog._comma(every.size())]
			if total > 0 else "No set matches. Try fewer words, or Any theme.")}


## A page of the gallery: {"models", "more", "said"}.
func _community(ask: Dictionary) -> Dictionary:
	var query := PackedStringArray(["op=list", "page=%d" % int(ask["page"])])
	if not str(ask["q"]).is_empty():
		query.append("q=" + str(ask["q"]).left(100).uri_encode())
	for key: String in ["kind", "size", "sort"]:
		if not str(ask.get(key, "")).is_empty():
			query.append("%s=%s" % [key, str(ask[key])])
	# With the person's session once they are signed in, as the gallery's
	# page asks (mine=1): nobody they blocked is in it (docs/SOCIAL.md
	# section 9).
	var account: Account = app.get("_account") as Account if app != null else null
	var token: String = await account.access_token() if account != null and account.signed_in() else ""
	if not token.is_empty():
		query.append("mine=1")
	var headers := PackedStringArray(["Authorization: Bearer " + token]) if not token.is_empty() else PackedStringArray()
	var got: Dictionary = await books.fetch(Deployment.api_base() + "/api/share?" + "&".join(query),
		512 * 1024, null, headers) if books != null else {"code": 0, "bytes": PackedByteArray()}
	var json := JSON.new()
	if int(got["code"]) != 200 or json.parse((got["bytes"] as PackedByteArray).get_string_from_utf8()) != OK \
			or not json.data is Dictionary:
		var body: Variant = json.data if json.data is Dictionary else null
		return {"said": SharedModels.trouble({"code": got["code"], "body": body},
			"The gallery answered %d." % int(got["code"]))}
	var cards: Array = []
	for one: Variant in (json.data as Dictionary).get("models", []):
		if not one is Dictionary or not SharedModels.is_id(str((one as Dictionary).get("id", ""))):
			continue
		var model: Dictionary = one
		var facts := PackedStringArray(["%s parts" % CollectionDialog._comma(int(model.get("parts", 0)))])
		if model.get("kind") is String:
			facts.append(ModelKinds.label(str(model["kind"])))
		if int(model.get("builds", 0)) > 0:
			facts.append("built %s" % GalleryTool._times(int(model["builds"])))
		var thumb: String = str(model["thumb"]) if model.get("thumb") is String else ""
		cards.append({"id": model["id"], "name": str(model.get("name", "?")), "kind": "community",
			"facts": " · ".join(facts), "theme": "",
			"credit": _credit_line(str(model["author"]) if model.get("author") is String else "",
				GalleryTool._licence_name(model.get("licence"))),
			"licence": str(model["licence"]) if model.get("licence") is String else "",
			"picture": thumb if thumb.begins_with("http") else "%s/m/%s.webp" % [Deployment.api_base(),
				model["id"]]})
	var more: bool = bool((json.data as Dictionary).get("more", false))
	return {"models": cards, "more": more, "total": cards.size(), "answered": true,
		"said": ("Models shared in the gallery" if not cards.is_empty()
			else "Nothing in the gallery matches. Try fewer words, or Any kind.")}


static func _credit_line(by: String, licence: String) -> String:
	return ("by %s · %s" % [by, licence]) if not by.is_empty() else licence


# --- the grid -----------------------------------------------------------

## As many columns as the room takes, each card as wide as they share.
func _lay_grid() -> void:
	if _grid == null or _scroll == null:
		return
	# Its own scroll bar's room kept, where it has one: on a phone's sheet the
	# covers scroll with the rest, and the 12 left two columns no room at 390.
	var bar: float = 0.0 if _scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED else 12.0
	var room: float = _scroll.size.x - bar
	if room <= 0.0:
		return
	# A card is never narrower than what it holds: Open and Put in this
	# model side by side, at a finger's size, made the two columns a phone
	# was given wider than its screen (rel-m296's dialogs, 390 x 844).
	var least: float = CARD
	for card: Control in _grid.get_children():
		least = maxf(least, card.get_minimum_size().x)
	var columns: int = maxi(1, floori((room + GAP) / (least + GAP)))
	if room >= 2.0 * maxf(136.0, least) + GAP:
		columns = maxi(columns, 2)
	_grid.columns = columns
	# The cards share the row by stretching from one least width, never by a
	# width taken from the room: set from the scroll's own width, they widened
	# the scroll that held them wherever its bar is wider than the 12 kept for
	# it (a phone's sheet, the touch theme), the sheet grew to fit, and the
	# layout guard stopped it a hundred rounds on (sheet_fit_probe, designreds).
	for card: Control in _grid.get_children():
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.x = least


func _lay_cards() -> void:
	var from_skeleton: bool = BwSkeleton.waiting(_grid)
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_controls.erase("library_open_first")
	_wanted.clear()
	for n: int in _shown.size():
		var card: Control = _card(_shown[n], n == 0)
		_grid.add_child(card)
		if from_skeleton:
			BwSkeleton.reveal(card)
	_lay_grid()
	for card: Dictionary in _shown:
		if not _covers.has(str(card["picture"])):
			_wanted.append(card)
	while _fetchers < FETCHING and not _wanted.is_empty():
		_fetch_covers()


func _card(card: Dictionary, first: bool) -> Control:
	var panel := PanelContainer.new()
	var face := StyleBoxFlat.new()
	face.bg_color = Color(1, 1, 1, 0.04)
	face.border_color = Color(1, 1, 1, 0.1)
	face.set_border_width_all(1)
	face.set_corner_radius_all(5)
	face.content_margin_left = 8
	face.content_margin_right = 8
	face.content_margin_top = 8
	face.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", face)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)
	var cover := TextureRect.new()
	cover.name = "cover"
	cover.custom_minimum_size = Vector2(0, COVER_TALL)
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cover.texture = _covers.get(str(card["picture"]))
	cover.set_meta("picture", str(card["picture"]))
	column.add_child(cover)
	# Its place breathes until its cover comes (_fetch_covers).
	if not _covers.has(str(card["picture"])) and not str(card["picture"]).is_empty():
		BwSkeleton.cover(cover)
	# A set's name is a name, drawn as it is in any language (Language): a
	# set named Car stays Car. Its theme's names too, and its words in the
	# language ("City > Polizei").
	var named: Label = _label(str(card["name"]), 13, 1.0)
	named.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	named.tooltip_text = str(card["name"])
	named.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(named)
	column.add_child(_label(str(card["facts"]), 11, 0.6))
	if not str(card["theme"]).is_empty():
		var theme: Label = _label(ModelLibrary.theme_said(str(card["theme"])), 11, 0.5)
		theme.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		column.add_child(theme)
	column.add_child(_label(str(card["credit"]), 11, 0.6))
	var go := Button.new()
	go.text = "Open"
	go.add_theme_font_size_override("font_size", 12)
	go.tooltip_text = "Open it in a new %s; the model here stays as it is" % _tab_word()
	go.pressed.connect(_open_card.bind(card))
	# Open and Put in this model side by side, the second under the first
	# where the card is too narrow for both (intomodel).
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 4)
	buttons.add_theme_constant_override("v_separation", 4)
	column.add_child(buttons)
	buttons.add_child(go)
	var put: Button = _put_button(card)
	buttons.add_child(put)
	if first:
		_controls["library_open_first"] = go
		_controls["library_put_first"] = put
	return panel


## [param n] cards' skeletons in the grid while a page is asked: each a
## card's own frame and size, its cover, its lines and its two buttons as
## bones, not pressable.
func _lay_skeletons(n: int) -> void:
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_controls.erase("library_open_first")
	_controls.erase("library_put_first")
	for _n: int in n:
		var panel: Control = _card({"id": "", "name": " ", "facts": " ", "theme": "", "credit": " ",
			"picture": "", "kind": "community", "licence": ""}, false)
		panel.name = "CardWaiting"
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lines: int = 0
		for node: Node in panel.find_children("*", "", true, false):
			if node is TextureRect:
				BwSkeleton.cover(node as Control)
			elif node is Label:
				BwSkeleton.on_line(node as Label, [0.8, 0.5, 0.6][mini(lines, 2)])
				lines += 1
			elif node is Button:
				var button: Button = node
				button.disabled = true
				button.focus_mode = Control.FOCUS_NONE
				button.mouse_filter = Control.MOUSE_FILTER_IGNORE
				button.self_modulate = Color(1, 1, 1, 0)
				BwSkeleton.cover(button)
		_grid.add_child(panel)
	_lay_grid()


## [param said] as what failed, with Retry asking again, in the cards'
## place; "" puts it away.
func _show_trouble(said: String) -> void:
	for child: Node in _trouble.get_children():
		_trouble.remove_child(child)
		child.queue_free()
	_trouble.visible = not said.is_empty()
	if said.is_empty():
		return
	var row := BwStateRow.error(said, func() -> void: await _fill())
	_trouble.add_child(row)
	_controls["library_retry"] = row.button


func _label(text: String, size: int, fade: float) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.modulate = Color(1, 1, 1, fade)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label


## Covers, a few at a time, each put on whichever card shows it now.
func _fetch_covers() -> void:
	_fetchers += 1
	while not _wanted.is_empty():
		var card: Dictionary = _wanted.pop_front()
		var picture: String = str(card["picture"])
		if _covers.has(picture):
			continue
		var texture: Texture2D = null
		if card["kind"] == "set":
			texture = await books.cover(card["entry"])
		else:
			var got: Dictionary = await books.fetch(picture, ModelLibrary.MOST_COVER)
			texture = ModelLibrary.picture(got["bytes"]) if int(got["code"]) == 200 else null
		_covers[picture] = texture
		for shown: Node in _grid.get_children():
			var rect: TextureRect = shown.find_child("cover", true, false) as TextureRect
			if rect != null and str(rect.get_meta("picture", "")) == picture:
				BwSkeleton.clear(rect)
				rect.texture = texture
				BwSkeleton.reveal(rect)
	_fetchers -= 1
	_tell_page()


# --- opening ------------------------------------------------------------

## Open in a new tab, in the press itself: a browser opens a tab only in
## answer to one (Shell.IN_THE_PRESS).
func _open_card(card: Dictionary) -> void:
	var where: String = _tab_word()
	if card["kind"] == "set":
		TabSession.open_another({"library": str(card["id"])})
		_say("Opening %s in a new %s%s." % [ModelLibrary.title_of(card["entry"]), where,
			"" if OS.has_feature("web") else ": it takes a moment to start"])
	else:
		TabSession.open_another({"copy": str(card["id"])})
		_say("Copying “%s” into your models in a new %s%s." % [card["name"], where,
			"" if OS.has_feature("web") else ": it takes a moment to start"])
	last["opened"] = card["id"]
	said.emit(_status.text)
	_tell_page()


# --- putting one in this model -----------------------------------------------

## The licences a model may be put in another under, crediting its maker:
## LDraw's (the repository's CCAL 2.0 is CC BY 2.0) and the gallery's own
## (SharedModels.LICENCES). Not all rights reserved, and not none chosen:
## those are opened to build, as Open does, and not made part of anything.
const MAY_BUILD_ON: Array[String] = ["cc-by-4.0", "cc-by-sa-4.0", "cc-by-2.0", "CCAL 2.0",
	"CC BY 2.0", "CC BY 4.0", "CC BY-SA 4.0", "CC0 1.0"]


## Whether a model under [param licence] may be put in another model.
static func may_build_on(licence: String) -> bool:
	return licence in MAY_BUILD_ON


## Put in this model: the model in hand in this tab, as File, Import, Into
## this model… brings one, greyed with why where its licence does not allow it.
func _put_button(card: Dictionary) -> Button:
	var put := Button.new()
	put.text = "Put in this model"
	put.add_theme_font_size_override("font_size", 12)
	put.disabled = not may_build_on(str(card.get("licence", "")))
	put.tooltip_text = ("In your hand in this model as one sub-assembly with its steps, then "
		+ "a click where it goes; its maker credited in it") if not put.disabled \
		else ("Its maker kept every right to it: Open builds it, and it cannot go into "
			+ "another model without their leave")
	put.pressed.connect(func() -> void: await put_card(card))
	return put


## [param card]'s model in the person's hand in this model, its maker
## credited in it (ModelBar.hold_text); the library closed first, so the
## click that puts it down lands on the model. How many parts are held.
func put_card(card: Dictionary) -> int:
	if not may_build_on(str(card.get("licence", ""))):
		return 0
	var bar: ModelBar = app.get("_bar") if app != null else null
	if bar == null:
		return 0
	close()
	last["put"] = card["id"]
	var job: Working.Job = Working.begin("Fetching %s from the library…" % card["name"])
	await job.shown()
	var text: String = ""
	var credited: Dictionary = {}
	var why: String = ""
	if card["kind"] == "set":
		var got: Dictionary = await books.model_text(card["entry"], job)
		text = str(got["text"])
		why = str(got["error"])
		credited = ModelLibrary.credit_of(card["entry"])
	else:
		var shared: SharedModels = app.get("_shared")
		var answer: Dictionary = await shared.fetch(str(card["id"])) if shared != null \
			else {"code": 0, "body": null}
		var body: Dictionary = answer["body"] if answer["body"] is Dictionary else {}
		if int(answer["code"]) != 200 or body.is_empty():
			why = SharedModels.trouble(answer, "the gallery did not answer")
		elif GalleryTool.held(body):
			why = "it is kept back while a design is scored"
		elif not may_build_on(str(body.get("licence", ""))):
			why = "its maker kept every right to it"
		else:
			text = str(body.get("model", ""))
			credited = SharedModels.credit_of(body, str(card["id"]))
	job.end()
	if not why.is_empty() or text.is_empty():
		bar._say("Could not put %s in this model: %s" % [card["name"],
			why if not why.is_empty() else "it has no parts"])
		return 0
	return await bar.hold_text(text, "%s.mpd" % card["id"], ModelLibrary.title_of(card["entry"])
		if card["kind"] == "set" else str(card["name"]), credited)


func _say(text: String) -> void:
	_status.text = text


## What the screen shows, for a browser test to read: window.brickworksLibrary.
func _tell_page() -> void:
	if not OS.has_feature("web"):
		return
	var covered: int = 0
	for card: Dictionary in _shown:
		if _covers.get(str(card["picture"])) != null:
			covered += 1
	var told: Dictionary = last.duplicate()
	told["open"] = visible
	told["covers"] = covered
	told["status"] = _status.text if _status != null else ""
	told["typed"] = _search.text
	told["searching"] = _search.has_focus()
	JavaScriptBridge.eval("window.brickworksLibrary = %s" % JSON.stringify(told), true)
