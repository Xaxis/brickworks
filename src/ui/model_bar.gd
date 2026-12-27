## The strip across the top: the menus, what this model is called, and who
## is signed in. It is the app's header (AppHeader), the site's: the mark and
## the name at the left, the app's menu and Account at the right, 60 points
## tall over a line, in every mode. A shared model's viewer and Build it's
## step player keep it, plain (looking): the mark, Menu and Account, their
## own bars under it.
##
## It was a row of a dozen buttons — New, Save, Open, Export, Parts list,
## Timeline, Mosaic, Minifig, Help, Account, Clear — with a status line
## squeezed between them. Those are menu items now (Shell), each with its
## key beside it, and the status line is the status bar along the foot.
## What is left here is what a CAD program's title row holds: the menus and
## the document's name. The work behind each item is still done here.
class_name ModelBar
extends PanelContainer

## The header every mode has, the site's (src/ui/app_header.gd).
const AppHeader := preload("res://src/ui/app_header.gd")
## The model as a tab (studioshell): src/ui/studio/doc_tabs.gd.
const DocTabsScript := preload("res://src/ui/studio/doc_tabs.gd")
const StudioLook := preload("res://src/ui/studio/studio_look.gd")
## What folds as the window narrows (narrowfit): the frame's one table.
const Folds := preload("res://src/ui/studio/folds.gd")
## A guest's one ask to keep the build with an account, after the tabs
## (KeepAsk, uxaudit15 #1).
const KeepPillScript := preload("res://src/ui/keep_pill.gd")

## The open models as tabs, the name field in the first (DocTabs).
var tabs: DocTabsScript
## Finding a command, undo, redo and Share on the studio's bar (studioshell):
## each asks for its command by name ([signal command_wanted]).
var finder: Button
## Its key in a chip at its end (studio3).
var _finder_key: PanelContainer
var undo_button: Button
var redo_button: Button
## The chevron after Redo that opens the History (Full alone).
var history_button: Button
const HISTORY_WIDE := 18.0
## The arrows' tooltips' second line.
const HOLD_FOR_HISTORY := "Hold, or right-click, for the History"
## What Save and Share say on a model with nothing of the person's in it
## (uxaudit7 #2): Save kept an empty model under a name it asked for without a
## word, and Share stood greyed with no reason, or on a phone lit and doing
## nothing when pressed.
const NOTHING_TO_SAVE := "Nothing to save yet: put a part on the baseplate first"
const NOTHING_TO_SHARE := "Nothing to share yet: put a part on the baseplate first"
var share_button: Button
## Share's tooltip with its key (tell_tips), the reason it waits added under
## it while it is greyed (show_unsaved).
var _share_tip: String = ""
## The faces of who is building with you, before Share, while a Build
## together session is live (TogetherFaces); pressed, the session's tab.
var builders: TogetherFaces
signal builders_pressed
## The notices' bell (Notices), before Account.
var bell: Button
## Where the list opens while the bell is out of sight: a phone's Menu, whose
## row Notices opens it (PhoneShell, polish7); null at a desk.
var notices_under: Control = null
## Offline, before the bell, while Brickworks cannot be reached (Online).
var offline_mark: Button
const OFFLINE_WORDS := "You are offline: Brickworks cannot be reached."
const OFFLINE_DETAIL := "Your work is kept on this device. Sharing, the gallery and the Library come back with the connection."
## Save, before Share, in Simple alone (simpleshell): Full saves from its
## File menu and its key, and Simple has no menus.
var save_button: Button
## Whether the studio's frame lays this bar out (Main, a desktop's width):
## then Simple keeps its tab, Undo, Redo and Share ([method set_simple]).
var framed: bool = false
signal command_wanted(name: String)

var store: ModelStore
var world: BrickWorld
var builder: Builder

## The app's own menu (Shell fills it, Shell.APP_MENU). On the desktop it is
## first in the row, the mark and the app's name, the way a CAD program's top
## left has its logo. In a browser the mark and the name are the way home, as
## the site's header has them ([member home]), and this is Menu at the right,
## beside Account, where the site's phone header has its Menu (AppHeader).
var mark: MenuButton
## In a browser, the mark and the app's name at the left, the site's home page
## in this tab (AppHeader.go_home); null on the desktop, where [member mark]
## is there. Where the row has no room for the name on one line, the mark
## alone ([method _fit_mark]).
var home: Button
## Whichever is at the left with the mark on it: [member home] or [member mark].
var brand: Button
## The header plain, for a shared model's viewer, Build it's step player and
## the booklet's page laid out by hand (looking): the menus, the model's name
## and the Claude tab out of sight, the mark, Menu and Account kept.
var plain: bool = false
## Simple | Full (AppHeader.controls_switch): on the studio's header, and
## on the plain one Simple keeps (set_simple); not on the viewer's, Build
## it's or the page laid out by hand.
var controls: PanelContainer
## Simple | Full as one control where the row is narrow (Folds switch_one,
## narrowfit): the mode on now with a chevron, both modes in its menu.
var mode_button: Button
var _mode_menu: PopupMenu
## Simple's header: plain, the switch kept (Main.use_controls).
var simple: bool = false
## Simple | Full put away for a row too narrow for it, Simple a row of "…"
## instead (Shell._fold_into): where the switch would fold a menu or make
## the header smaller ([method _fit_header]). French File went into "…" for
## it at a narrow window (simplereview2 D).
var switch_folded: bool = false
## Simple or Full picked on the switch.
signal controls_picked(layer: StringName)
## Looking at somebody else's model: Account is the site's settings page,
## since the viewer reads nobody's account (Main._enter_view).
var visiting: bool = false
## Where the menus go, between the app's menu and the model's name.
var menus: HBoxContainer
## "…", after the menus, holding those the row has no room for
## ([method _fit_header]); hidden while every menu shows.
var more: MenuButton
## How many of the menus show on the row, the rest folded into [member
## more]: every one until the row runs short.
var menus_shown: int = 1 << 20
## The menus shown on the row changed: Shell's "…" says which it holds.
signal menus_folded

const NAME := "Brickworks"
## The mark (web/icon.svg; this copy is tools/web/make_icons.mjs's), drawn
## AppHeader.MARK points tall.
const MARK := "res://assets/ui/mark.svg"
## The model's name box: its width, and the least it gives way to in a
## narrow window (_fit_mark).
const NAME_WIDE := 200.0
const NAME_NARROW := 120.0
## The command search's width in the app bar (docs/STUDIO_LAYOUT.md: 300),
## and saying "Search" (folded short, or giving the tabs its room).
const FINDER_WIDE := 300.0
const FINDER_SHORT := 200.0
## The Claude chip folded to its dot: the room it keeps, a target to press.
## Its last form at every width (the lead, 12-11: whoever has the assistant
## acting on their model always sees it), counted by the fold table as any
## control is, so the search goes to its picture before the dot would go.
const CHIP_FOLDED := 20.0
## Units kept spare when the fold table measures the row: its least widths are
## worked out, not read, and a row a unit wider than the bar wraps.
const ROW_SPARE := 4.0

var _name: LineEdit
## Written by say(); the status bar shows it (use_status).
var _status: Label = Label.new()
## How many times say() has been called: its timer clears only the last.
var _said: int = 0
var _saves: PopupMenu
## The bar's questions while each is up, null otherwise (BwDialog): Clear
## the baseplate, Start a new model, and an open's Save changes.
var _confirm: BwDialog
var _confirm_new: BwDialog
var _confirm_open: BwDialog
var _account: Button
var _claude_tab: HBoxContainer
## The keep ask's pill after the tabs (KeepPill), hidden while it does not ask.
var ask_pill: KeepPillScript
var _claude_dot: ColorRect
var _claude_words: Button
var _entries: Array[ModelStore.Entry] = []
var _picker: ModelFilePicker
## File › Open's dialog of model cards (Main's, OpenDialog): called with the
## list [member _entries] holds, whether any is saved, and [method _on_pick]
## for what is chosen. Unset, Open is the menu beside the pointer.
var open_dialog: Callable = Callable()

## An id no index can be, for the menu row that is not a saved model.
# A menu id no saved model's index reaches. Not negative: a PopupMenu
# reports a negative id as the item's index, so "From a file…", first in
# the menu, opened whichever model was first after it.
const IMPORT := 1 << 30
## And the row for the library (LibraryDialog), beside it.
const LIBRARY := IMPORT + 1
## And the one to rename or delete the saved models, above them
## (SavedModelsDialog, which Main owns).
const MANAGE := IMPORT + 2

signal cleared()
## A new model: an empty baseplate, no name and a fresh conversation.
signal started_new()
## The model is called something else now: opened, saved, begun or typed.
signal model_named(name: String)
## Someone wants the parts list. The bar does not own the panel — it is
## an overlay across the whole window, not a strip along the top.
signal parts_wanted()
## Someone wants to turn a picture into bricks.
signal mosaic_wanted()
## Someone wants to turn a 3D model into bricks (BrickifyDialog).
signal brickify_wanted()
## Someone wants to make a minifigure.
signal minifig_wanted()
signal controls_wanted()
## Someone wants to see who is signed in, or sign out.
signal account_wanted()
## Someone wants the library: LDraw's models of real sets and the
## community's (LibraryDialog, which Shell owns).
signal library_wanted()
## Someone wants to rename or delete saved models (SavedModelsDialog).
signal saved_models_wanted()
signal opened(bricks: int)
## A file of the person's opened from their disk (From a file…, a drop) into
## [param into], as [param text] read: Main holds it to the Library
## (Main._credit_from_disk).
signal opened_from_file(into: ModelStore, text: String, file_name: String)
## An open found parts its file names by a number LDraw has moved or made an
## alias, or has no file for (ModelStore.moved): Shell offers the renumbered
## ones in a person's [param own] file once, the file named by [param of]
## (MovedOffer), and asks about a part with no file (MovedPartsDialog).
signal moved_found(own: bool, of: String)
## Whatever the bar says (say), for a phone's line over the model.
signal said(text: String)


## How a dialog's button runs its command, said on the status bar first when
## it is slow: Shell.attend. As it is, without a shell.
var attend: Callable = func(_name: String, work: Callable) -> void: await work.call()


## A button's face in each state, faint until pointed at.
const BUTTON_FACES := {"normal": Color(1, 1, 1, 0.06), "hover": Color(1, 1, 1, 0.14),
	"pressed": Color(0.36, 0.6, 1.0, 0.32)}


func _ready() -> void:
	_build()


func _build() -> void:
	# The site's ground, 60 points and a line (_fit_header).
	# Wraps onto a second line rather than running off the side, on a
	# phone: the bar sets the width of everything under it, and a row wider
	# than the page once took the assistant's rail off it.
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 2)
	# Centred in the header's height (_fit_header), whatever its tallest
	# control is.
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(row)

	mark = MenuButton.new()
	mark.name = "app_menu"
	mark.flat = true
	# Pointed at with another menu open, it opens in that one's place, as
	# File does from Edit.
	mark.switch_on_hover = true
	mark.set_disable_shortcuts(true)
	# Tab and the arrows reach it (F6 goes in here first); a click leaves
	# the keys with the model.
	FocusGuard.by_keyboard(mark)
	mark.accessibility_name = NAME
	if AppHeader.web_layout:
		home = Button.new()
		home.name = "app_home"
		home.text = NAME
		# Tab reaches it, as the site's mark is a link Tab reaches; a click
		# leaves the keys with the model.
		FocusGuard.by_keyboard(home)
		home.accessibility_name = NAME
		home.tooltip_text = "Brickworks: the home page"
		home.accessibility_description = "The site's home page, in this tab"
		home.pressed.connect(AppHeader.go_home)
		brand = home
		mark.text = "Menu"
	else:
		mark.text = NAME
		brand = mark
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(brand)
	row.sort_children.connect(_fit_soon)
	get_viewport().size_changed.connect(_fit_header)
	_fit_header.call_deferred()

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(8, 0)
	row.add_child(gap)

	menus = HBoxContainer.new()
	menus.add_theme_constant_override("separation", 0)
	menus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(menus)

	# The menus the row has no room for, each folded into this in turn, the
	# last first (_fit_header). Shell fills it and dresses it as a menu.
	more = MenuButton.new()
	more.name = "more_menus"
	more.text = "…"
	more.accessibility_name = "More menus"
	more.tooltip_text = "More menus"
	more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	more.visible = false
	row.add_child(more)

	var gap_two := Control.new()
	gap_two.custom_minimum_size = Vector2(12, 0)
	row.add_child(gap_two)

	_name = LineEdit.new()
	_name.text = "Untitled"
	_name.custom_minimum_size = Vector2(NAME_WIDE, 0)
	_name.tooltip_text = "What this model is called"
	_name.accessibility_name = "Model name"
	_name.add_theme_font_size_override("font_size", 13)
	# Its width is the row's to give (_fit_mark on a desk, PhoneShell's bar on
	# a phone): a field's own least, four M's at its font, held "Car" in 71
	# units where _fitting_pt counted 43, and at 150% Account went to a second
	# line and the mark above the window (app_a11y, 12-06). A phone's bar ran
	# 33 px off a 390 phone the same way (app_a11y, nightly 2026-11-24).
	_name.add_theme_constant_override("minimum_character_width", 0)
	# The store keeps the name, so the autosave keeps it too.
	_name.text_changed.connect(func(text: String) -> void:
		if store != null:
			store.title = text.strip_edges() if not text.strip_edges().is_empty() \
				else ModelStore.UNTITLED
			# Named with no file yet (an example, a new model): a change the
			# next Save keeps, the tab's dot shown (the lead, 12-06). A saved
			# model's file is renamed at once by the name's question.
			if not store.has_own_file():
				store.named_unsaved = true
			store.touch()
			show_unsaved()
		model_named.emit(model_name()))
	# Escape puts back the name it had (FocusGuard).
	_name.set_meta("revert_on_escape", true)
	# A click takes the whole name, so what is typed replaces it. The caret
	# went to the end, and a person who clicked "Untitled" and typed My
	# House had a model called "UntitledMy House" (brickworks.diy at
	# dd5c10c, 2026-10-12). A second click places the caret.
	_name.select_all_on_focus = true
	_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# In a tab, as an editor's document is (studioshell): its dot while it has
	# changes not saved, × to close it, + for a new one. Closing the one model
	# there is starts a new one, asking first as New does.
	tabs = DocTabsScript.new()
	tabs.hold_name(_name)
	tabs.new_wanted.connect(new_tab)
	tabs.close_wanted.connect(close_tab)
	# The unsaved dot is the bar's Save: as File › Save runs it.
	tabs.save_wanted.connect(func() -> void: command_wanted.emit("save"))
	row.add_child(tabs)
	# A guest's one ask, beside the model's name where it is read (KeepAsk):
	# its words the longest the row has room for with the tabs whole, its
	# least counted by the fold table as any control is ([method _fit_mark]).
	ask_pill = KeepPillScript.new()
	row.add_child(ask_pill)
	# A new name wants another width (_fit_header counts it up to
	# NAME_NARROW, _fit_mark gives it the rest), and its words drawn again,
	# cut where they must be (DocTabs.show_name): a name set in code tells
	# the field nothing.
	model_named.connect(func(_named: String) -> void:
		tabs.show_name()
		_fit_header.call_deferred()
		_fit_soon())

	# Finding a command by typing, in the middle of the room the bar leaves,
	# where a modern editor has its search (Figma, Linear, VS Code). The one
	# part of the row that grows, as the push before it was: the controls at
	# the right stay the gutter from the edge.
	var push := CenterContainer.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(push)
	finder = _studio_button(push, "finder", "Search commands and parts", "search", &"AppSearch", "palette")
	finder.custom_minimum_size.x = FINDER_WIDE
	finder.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Its key in a chip at its end (desk.png: "Ctrl K").
	_finder_key = PanelContainer.new()
	_finder_key.name = "finder_key"
	StudioLook.dress_header(_finder_key, &"KeyChip")
	_finder_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key_words := Label.new()
	key_words.theme_type_variation = &"KeyChipText"
	key_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A key, drawn as the keyboard writes it in every language ("Ctrl+S" in a
	# German tooltip too): never looked up as words.
	key_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_finder_key.add_child(key_words)
	finder.add_child(_finder_key)
	finder.resized.connect(_place_finder_key)
	undo_button = _studio_button(row, "undo", "", "undo", &"IconButton", "undo")
	redo_button = _studio_button(row, "redo", "", "redo", &"IconButton", "redo")
	# The History hangs from them (HistoryTimeline): either held, or clicked
	# with the right button, as a browser's Back and Forward open theirs, or
	# this chevron beside them, as Word's Undo has its list's. Simple keeps
	# the hold alone, no new control (set_simple).
	history_button = _studio_button(row, "history", "", "chevron_down", &"IconButton", "history")
	history_button.custom_minimum_size.x = HISTORY_WIDE
	for held: Button in [undo_button, redo_button]:
		HoldOpens.attach(held, func() -> void: command_wanted.emit("history"))

	# This tab as Claude knows it, and whether a Claude chat is working in it
	# (ClaudeTabView.badge): quiet, always there while Claude can reach it.
	# A press opens Account, where the chats are and a new chat for this tab.
	# Its words are the first thing on the row to give way (_fit_mark): short
	# of room it is its dot alone, its words in its tooltip, still pressed for
	# Account. The dot itself never goes while Claude reaches this tab.
	_claude_tab = HBoxContainer.new()
	_claude_tab.name = "claude_tab"
	_claude_tab.add_theme_constant_override("separation", 6)
	_claude_tab.alignment = BoxContainer.ALIGNMENT_CENTER
	_claude_tab.custom_minimum_size = Vector2(CHIP_FOLDED, 0)
	_claude_tab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_claude_tab.mouse_filter = Control.MOUSE_FILTER_STOP
	_claude_tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_claude_tab.gui_input.connect(func(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
			account_wanted.emit())
	_claude_tab.visible = false
	row.add_child(_claude_tab)
	_claude_dot = ColorRect.new()
	_claude_dot.custom_minimum_size = Vector2(7, 7)
	_claude_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_claude_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_claude_tab.add_child(_claude_dot)
	_claude_words = Button.new()
	_claude_words.name = "claude_words"
	_claude_words.flat = true
	_claude_words.focus_mode = Control.FOCUS_NONE
	_claude_words.add_theme_font_size_override("font_size", 12)
	_claude_words.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	_claude_words.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_claude_words.pressed.connect(func() -> void: account_wanted.emit())
	_claude_tab.add_child(_claude_words)

	# Simple | Full, the controls over the model (Main.use_controls), before
	# Menu and Account as a site's mode switch sits before its account.
	controls = AppHeader.controls_switch(1.0, false, func(layer: StringName) -> void:
		controls_picked.emit(layer), &"simple" if simple else &"full")
	row.add_child(controls)
	# The switch as one control in a narrow window (Folds switch_one): the mode
	# on now and a chevron, Simple and Full under it.
	mode_button = Button.new()
	mode_button.name = "mode_one"
	StudioLook.dress_header(mode_button, &"SecondaryButton")
	FocusGuard.by_keyboard(mode_button)
	mode_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mode_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mode_button.icon = StudioLook.icon("chevron_down", 14.0, self)
	mode_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mode_button.visible = false
	mode_button.pressed.connect(_open_mode_menu)
	row.add_child(mode_button)
	# Share, the one strong button, before your account (studioshell).
	save_button = _studio_button(row, "save", "Save", "save", &"SecondaryButton", "save")
	save_button.visible = false
	# Who is building with you, while a Build together session is live: their
	# faces just before Share, as Figma's are (TogetherFaces, uxfixJ).
	builders = TogetherFaces.new()
	StudioLook.dress_header(builders, &"QuietButton")
	builders.pressed.connect(func() -> void: builders_pressed.emit())
	row.add_child(builders)
	share_button = _studio_button(row, "share", "Share", "share", &"PrimaryButton", "share")
	share_button.gui_input.connect(_share_waits)
	# In a browser the app's menu, Menu, before Account: the site's phone
	# header has its Menu there, and your account last at the far right.
	if home != null:
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mark)
	# Offline, said where it is seen before anything fails: a mark before the
	# bell while Brickworks cannot be reached (Online), which opens the bell's
	# line saying what still works and Retry (uxaudit4 item 4: offline had no
	# sign until the gallery or a share failed in words of its own).
	offline_mark = Button.new()
	offline_mark.name = "offline"
	offline_mark.text = "Offline"
	StudioLook.dress_header(offline_mark, &"QuietButton")
	offline_mark.icon = StudioLook.icon("offline", 16.0, self)
	FocusGuard.by_keyboard(offline_mark)
	offline_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	offline_mark.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	offline_mark.tooltip_text = OFFLINE_DETAIL
	offline_mark.accessibility_name = tr("Offline")
	offline_mark.visible = false
	offline_mark.pressed.connect(open_notices)
	row.add_child(offline_mark)
	Online.board().changed.connect(_show_offline)
	_show_offline.call_deferred(Online.is_offline())
	# The bell: what used to be a banner or a toast over the model, listed
	# (Notices; the list is NoticesList's), a yellow dot while one is new.
	# Before your account, as the layout has it (docs/STUDIO_LAYOUT.md).
	bell = BellButton.new()
	bell.name = "bell"
	StudioLook.dress_header(bell, &"IconButton")
	# 16 as the bar's other pictures: an IconButton is 32 with one (lookrules).
	bell.icon = StudioLook.icon("bell", 16.0, self)
	FocusGuard.by_keyboard(bell)
	bell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	bell.tooltip_text = "Notices"
	bell.accessibility_name = tr("Notices")
	bell.pressed.connect(open_notices)
	row.add_child(bell)
	Notices.board().changed.connect(bell.queue_redraw)
	# Who is signed in, and the way out. Everyone using Brickworks is.
	_account = _button(row, "Account", _account_pressed, "Who is signed in, and Sign out")
	_account.name = "account"
	_account.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# What came into the feed: a count over the bell's corner, as the site
	# draws its own (web/site.css .site-head .count), and a line in the
	# bell's list that opens the feed. News has one place: the bell (uxfixC;
	# uxaudit3 item 10: "22" on Account's face beside the bell's own dot).
	# Never in words beside it: "Account · 3" grew as the count came, seconds
	# in, and moved Menu from under the pointer (appchrome's app_menu_flow).
	_count = Label.new()
	_count.name = "bell_count"
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.visible = false
	bell.add_child(_count)
	bell.resized.connect(_place_count)

	# The bar's questions (Clear, Start new, an open's Save changes, Save's
	# name) are BwDialogs made as each is asked: _ask_to_clear, ask_for_new,
	# ask_to_replace, ask_name and ask_name_taken.

	_saves = PopupMenu.new()
	_saves.id_pressed.connect(_on_pick)
	add_child(_saves)


## A Build together session as it is now (Together's people, whether one is
## live): the faces beside Share, and the bar fitted again when they came,
## went or changed its width. Never on the plain header (the viewer, Build it).
func show_builders(people: Array, together: Node, live: bool) -> void:
	if builders == null:
		return
	_builders_told = [people, together, live]
	if builders.show_people(people, together, live and not plain):
		refit()


## What the faces were last told, shown again as the header turns plain or
## whole.
var _builders_told: Array = []


## The bell's list under it (Notices.open_list), which marks every line read
## as it opens.
## The bell's list under it: at its press, or [param unasked] by the app (a
## link's trouble said as the studio starts), when a press beside it in its
## first moment goes on to what is under it (BwPopover.came_unasked).
func open_notices(unasked: bool = false) -> void:
	var under: Control = bell
	if not bell.is_visible_in_tree() and notices_under != null and notices_under.is_visible_in_tree():
		under = notices_under
	var opened: BwPopover = Notices.open_list(under)
	if unasked and opened != null:
		opened.came_unasked()


## Offline began ([param now]) or ended: the mark before the bell, the bell's
## line saying what still works with Retry, and back online said once.
func _show_offline(now: bool) -> void:
	if offline_mark == null:
		return
	offline_mark.visible = now
	if now:
		Notices.post("offline", OFFLINE_WORDS, "Retry", func() -> void:
			Online.check(self), OFFLINE_DETAIL, "refresh")
	elif Notices.items().any(func(item: Dictionary) -> bool: return str(item["id"]) == "offline"):
		Notices.drop("offline")
		_say(tr("Back online."))


## Something a person did that did not happen, said one way everywhere
## (docs/APP_DESIGN_SYSTEM.md, Errors; uxaudit4 item 4): [param words] a
## sentence saying what went wrong, and [param act_words] the way on
## ([param act]: Retry, Choose another file, See the gallery). Kept in the
## bell's list ([param id], replaced if said again) and on the status line
## until something else is said there, never a lowercase fragment gone at the
## next hint. With [param show], the bell's list opens under it at once where
## no dialog is up, so it is read where it is kept (a link opened at the
## start, with nothing else on the screen to say so).
func trouble(id: String, words: String, act_words: String = "", act: Callable = Callable(),
		detail: String = "", show: bool = false) -> void:
	Notices.post(id, words, act_words, act, detail, "info")
	_say(words, true, true)
	if show and bell != null and bell.is_visible_in_tree() and BwDialog.newest() == null:
		open_notices.call_deferred(true)


## What a file the person chose to open said instead of a model
## (ModelFilePicker, ModelStore.open_text_fetched): one sentence of the
## error pattern, its file named.
static func not_opened_words(file_name: String, why: String) -> String:
	var named: String = "“%s”" % file_name.get_file() if not file_name.is_empty() else "That file"
	match why:
		"that is not an LDraw file":
			return "%s is not a model Brickworks can open." % named
		"could not read that file":
			return "%s could not be read." % named
		"that file is too large":
			return "%s is too large to open: up to 16 MB." % named
		"no model chosen":
			return ""
	return "%s could not be opened: %s." % [named, why.trim_suffix(".")]


## A file chosen in Open that did not open: the error pattern (trouble), and
## Open shown again with the sentence at its head and Choose another file,
## where the person was.
func _not_a_model(file_name: String, why: String) -> void:
	var words: String = not_opened_words(file_name, why)
	if words.is_empty():
		return
	var again: Callable = func() -> void: _on_pick(IMPORT)
	trouble("open_file", words, tr("Choose another file"), again,
		tr("Brickworks opens LDraw (.ldr, .mpd), Studio .io and LDD .lxf files."))
	if open_dialog.is_valid():
		_on_open()
		var shown: Control = get_tree().get_first_node_in_group(&"open_dialog") as Control
		if shown != null and shown.has_method(&"trouble"):
			# Open goes first, one surface at a time, as its own From a file… does
			# (Main._open_chose): the chooser is never under it.
			shown.call(&"trouble", words, tr("Choose another file"), func() -> void:
				if is_instance_valid(shown):
					shown.visible = false
				again.call())


## The bell: its picture, and a yellow dot at its corner while a line of the
## list is new (Notices.unread); the feed's count there instead while it has
## something new (its own Label, [method ModelBar.show_feed_count]).
class BellButton extends Button:
	var counting: bool = false

	func _draw() -> void:
		if counting or Notices.unread() <= 0:
			return
		var at := Vector2(size.x - 9.0, 8.0)
		draw_circle(at, 5.5, BwTokens.colour("panel", BwTheme.dark))
		draw_circle(at, 4.0, BwTokens.colour("accent", BwTheme.dark))


## A button of the studio's bar (studioshell), drawn by the frame's theme as
## [param role], its picture assets/ui/tools/[param picture].svg: a press asks
## for [param command] ([signal command_wanted]). Tab and the arrows reach it
## and a click never keeps the keyboard, as the bar's other buttons
## (FocusGuard.by_keyboard; _button).
func _studio_button(row: Container, called: String, words: String, picture: String, role: StringName,
		command: String) -> Button:
	var button := Button.new()
	button.name = called
	StudioLook.dress_header(button, role)
	button.text = words
	FocusGuard.by_keyboard(button)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.icon = StudioLook.icon(picture, 16.0, self)
	button.tooltip_text = words if not words.is_empty() else command.capitalize()
	button.accessibility_name = button.tooltip_text
	button.pressed.connect(func() -> void: command_wanted.emit(command))
	row.add_child(button)
	return button


## Where [method tell_tips] had them, to tell them again in another language.
var _tips: Callable = Callable()


## The studio bar's tooltips with their keys, once the commands are known
## (Shell): [param tip] gives "Undo   Ctrl+Z" for "undo".
func tell_tips(tip: Callable) -> void:
	_tips = tip
	for pair: Array in [[finder, "palette"], [undo_button, "undo"], [redo_button, "redo"],
			[history_button, "history"], [share_button, "share"], [save_button, "save"]]:
		var button: Button = pair[0]
		if button != null:
			button.tooltip_text = str(tip.call(str(pair[1])))
			# Said as every control says its key, "Undo, Ctrl+Z" (Keymap.spoken):
			# the tooltip's "Undo   Ctrl+Z" was read as it is (uxaudit6 #9).
			var told: PackedStringArray = button.tooltip_text.split("   ", false)
			button.accessibility_name = told[0] if told.size() < 2 else "%s, %s" % [told[0], told[1]]
	# The search says its words once: a button's name is read before its
	# words ("Search commands and parts, Ctrl+K: Search commands and parts"),
	# so it has none of its own, and its key is what it says after them.
	if finder != null:
		finder.accessibility_name = ""
		var keyed: PackedStringArray = finder.tooltip_text.split("   ", false)
		finder.accessibility_description = keyed[1] if keyed.size() > 1 else ""
	# The arrows' second act said where a person looks for it.
	for button: Button in [undo_button, redo_button]:
		if button != null:
			button.tooltip_text += "\n" + HOLD_FOR_HISTORY
	# Share's own words, the reason it waits put under them while it does.
	if share_button != null:
		_share_tip = share_button.tooltip_text
		show_unsaved()
	# The tab's dot, "Save (Ctrl+S)" with this keyboard's key.
	if tabs != null:
		var said: PackedStringArray = str(tip.call("save")).split("   ", false)
		if said.size() == 2:
			tabs.tell_save_tip("%s (%s)" % [said[0], said[1]])
		# The +'s, "New tab (Ctrl+T)".
		said = str(tip.call("new_tab")).split("   ", false)
		if said.size() == 2:
			tabs.tell_new_tip("%s (%s)" % [said[0], said[1]])
	if finder != null:
		# "Search commands and parts   Ctrl+K": the words in the field, the
		# key in its chip as desk.png writes it, "Ctrl K".
		var said: PackedStringArray = str(tip.call("palette")).split("   ", false)
		finder.set_meta("words", said[0] if not said.is_empty() else "Search commands and parts")
		finder.text = str(finder.get_meta("words"))
		(_finder_key.get_child(0) as Label).text = said[1].replace("+", " ") if said.size() > 1 else ""
		_finder_key.visible = said.size() > 1
	_fit_studio_buttons()


## The key's chip at the search's right end, in its middle.
func _place_finder_key() -> void:
	if _finder_key == null or finder == null:
		return
	_finder_key.reset_size()
	var chip: Vector2 = _finder_key.get_combined_minimum_size()
	_finder_key.size = chip
	_finder_key.position = Vector2(finder.size.x - chip.x - 8.0, (finder.size.y - chip.y) * 0.5)
	# Only where its words leave the chip room: at 200 across (under 1200, or
	# beside tabs that need the room) it stood over "parts".
	var words: float = finder.get_theme_font("font").get_string_size(finder.atr(finder.text),
		HORIZONTAL_ALIGNMENT_LEFT, -1, finder.get_theme_font_size("font_size")).x
	var picture: float = finder.icon.get_width() + finder.get_theme_constant("h_separation") \
		if finder.icon != null else 0.0
	var room: bool = finder.size.x >= finder.get_theme_stylebox("normal").get_minimum_size().x + picture \
		+ words + chip.x + 12.0
	_finder_key.visible = room and not finder.text.is_empty() \
		and not (_finder_key.get_child(0) as Label).text.is_empty()


## Find a command and Share as the frame's folds say (Folds, narrowfit) and
## the tabs ask ([member _finder_gives]): the search 300 wide in its words, 200
## saying "Search" (finder_short), its picture alone (finder_icon); Share in
## words or its picture (share_icon), the words in their tooltips. Off the
## frame (a phone's top bar is its own), the window's width alone says, as it
## did.
func _fit_studio_buttons() -> void:
	if finder == null or share_button == null:
		return
	var step: int = maxi(_finder_step(), _finder_gives)
	# At 200 wide "Search commands and parts" ran under its "Ctrl K" chip
	# (uxaudit2, 1024 x 768): "Search" there, the whole in its tooltip.
	finder.text = "" if step >= 2 else ("Search" if step == 1
		else str(finder.get_meta("words", "Search commands and parts")))
	finder.custom_minimum_size.x = 0.0 if step >= 2 else (FINDER_SHORT if step == 1 else FINDER_WIDE)
	share_button.text = "" if (Folds.on(&"share_icon") if framed else _narrow()) else "Share"
	_show_history_button()


## The search as the folds alone have it, whatever the tabs ask: 0 in its
## words, 1 saying "Search", 2 its picture alone.
func _finder_step() -> int:
	if Folds.on(&"finder_icon") if framed else _narrow():
		return 2
	return 1 if _finder_short() else 0


## The search's least width at [param step] (as [method _finder_step]),
## worked out rather than read, so a fit can ask it of a step the search is
## not at without setting it: a fit that set its row's widths to measure
## them sorted the row again, and never settled (gdscript-traps).
func _finder_wide(step: int) -> float:
	if step <= 0:
		return maxf(FINDER_WIDE, _wide_with(finder, str(finder.get_meta("words", "Search commands and parts"))))
	if step == 1:
		return maxf(FINDER_SHORT, _wide_with(finder, "Search"))
	return _wide_with(finder, "")


## [param button]'s least width with [param words] on it, its picture kept,
## as a Button works its own out (its stylebox, the picture no wider than the
## theme's icon_max_width, the gap between picture and words, the words).
func _wide_with(button: Button, words: String) -> float:
	var style: StyleBox = button.get_theme_stylebox(&"normal")
	var across: float = style.get_minimum_size().x if style != null else 0.0
	var picture: float = 0.0
	if button.icon != null:
		picture = float(button.icon.get_width())
		var most: int = button.get_theme_constant(&"icon_max_width")
		if most > 0:
			picture = minf(picture, float(most))
	across += picture
	if not words.is_empty():
		across += button.get_theme_font(&"font").get_string_size(button.atr(words), HORIZONTAL_ALIGNMENT_LEFT, -1,
			button.get_theme_font_size(&"font_size")).x
		if picture > 0.0:
			across += float(button.get_theme_constant(&"h_separation"))
	return ceilf(across)


## The History's chevron after Redo: in Full, where the row has room for it.
## Folded with the search's words (finder_short, under 1200 across, where the
## tool bar drops its words): it folded Simple | Full into "…" at 1100
## (fit_check). There the arrows' hold and right click open the History, as
## they do everywhere.
func _show_history_button() -> void:
	if history_button != null:
		# And not while the tabs need the room (_finder_gives), as the search
		# gives them its own: at 1280 with three models it took the room a
		# second tab stood in (docedit7's strip before it came), and every
		# other model was reached through ⌄ alone (docedit8, doctabs_flow).
		history_button.visible = _history_wanted() and _finder_gives == 0


## Whether the History's chevron stands on the row, the tabs' needs aside.
func _history_wanted() -> bool:
	return not plain and not simple and not _finder_short()


## The search short and the History's chevron away whatever the tabs need: as
## the frame's folds say (finder_short, which every later fold of the app bar
## comes after), off the frame under 1200 across or in a narrow window.
func _finder_short() -> bool:
	return Folds.on(&"finder_short") if framed else (Room.across() < 1200.0 or _narrow())


## The room the search and the History's chevron give the tabs now
## ([member _finder_gives]): see [method _given_at].
func _given() -> float:
	return _given_at(_finder_gives)


## The room the search and the History's chevron give the tabs with the
## search at [param step] for them: what it is narrower than the folds alone
## have it, and the chevron with the gap before it where the folds alone show
## it; none at a step the folds have it at anyway. Every judgement of the row
## asks as if nothing were given, whichever it is: the tabs' (_fit_mark), and
## the fold table's (_needs_with), which would otherwise fold less while the
## tabs held the room and leave the row too wide once they gave it back.
func _given_at(step: int) -> float:
	var own: int = _finder_step()
	if step <= own or finder == null:
		return 0.0
	var given: float = _finder_wide(own) - _finder_wide(step)
	if _history_wanted():
		given += float(brand.get_parent().get_theme_constant("h_separation")) \
			+ history_button.get_combined_minimum_size().x
	return given


## The app bar folded to the window (Folds, narrowfit): the table's folds for
## its width, and the next while the row is still wider than the bar, worked
## out from the folds' widths (_needs_with) and then laid out once. Asked at
## every fit of the row, not only as the window changes: the Claude chip's
## words, a face or the offline mark coming changed the row's width with no
## fold taken, and the row wrapped, the account under the mark (shots438).
func _fit_folds() -> void:
	var room: float = get_viewport().get_visible_rect().size.x
	# The keep ask's pill counted with its gift in words, the bar folding for
	# it as for any control (its reason in words: uxaudit15 #1); at its least
	# only where every fold would still leave the row too wide.
	if ask_pill.visible:
		ask_pill.counted = ask_pill.gift_form()
	var held: Dictionary = _folded_for(room)
	if ask_pill.visible and ask_pill.counted != ask_pill.least_form() and _needs_with(held) + ROW_SPARE > room:
		ask_pill.counted = ask_pill.least_form()
		held = _folded_for(room)
	_own_folds = held.duplicate()
	# The tabs' claim (_fit_mark): the menus in one Menu and Simple | Full one
	# toggle, before fewer than two tabs would stand whole.
	if _tabs_take_menus:
		held[&"switch_one"] = true
		held[&"menus_one"] = true
	Folds.hold(&"app", held)
	_apply_folds()


## The table's folds for [param room], in its order, until the row fits.
func _folded_for(room: float) -> Dictionary:
	var held: Dictionary = Folds.forced(&"app", room)
	for fold: Array in Folds.TABLE:
		if fold[1] != &"app" or held.has(fold[0]):
			continue
		if _needs_with(held) + ROW_SPARE <= room:
			break
		held[fold[0]] = true
	return held


## The app bar's folds as the window and the row's own widths have them
## ([method _fit_folds]), before the tabs' claim on the menus: what every
## judgement of the tabs' room is asked against, whatever the tabs took.
var _own_folds: Dictionary = {}
## The tabs have the menus folded into one Menu and Simple | Full into one
## toggle ([method _fit_mark]): with the search its picture alone, fewer than
## two tabs would otherwise stand whole (German at 1180, any language at 1024
## stood one tab and ⌄ 2 beside six menus' words).
var _tabs_take_menus: bool = false


## The search, Share, Simple | Full and the menus as the folds hold now.
func _apply_folds() -> void:
	_fit_studio_buttons()
	switch_folded = false
	_show_switch()
	_fold_menus(0 if Folds.on(&"menus_one") else _menu_buttons().size())


## The app bar's row on one line, in units, as the folds hold now: see
## [method _needs_with].
func row_needs() -> float:
	var held: Dictionary = {}
	for fold: Array in Folds.TABLE:
		if fold[1] == &"app" and Folds.on(fold[0]):
			held[fold[0]] = true
	return _needs_with(held)


## The app bar's row on one line, in units, with the app bar's folds
## [param held] ({fold: true}), whatever it shows now: each control with the
## gap before it, the model's tab at its narrowest (_fit_mark) with its unsaved
## dot counted shown or not, every other
## tab in ⌄ (DocTabs.least_without_name), the search and the History's chevron
## as the folds alone have them (the tabs' asking aside, _given_at), the
## Claude chip at its dot (its words are the first thing to give way, and
## never fold anything), and the bar's own margins. Nothing the row decides
## for itself moves the folds; worked out, never laid out, so the fold table
## can ask it of folds it does not hold. Wider than the window, the row wraps
## (HFlowContainer).
func _needs_with(held: Dictionary) -> float:
	var row: HFlowContainer = brand.get_parent()
	var gap: float = float(row.get_theme_constant("h_separation"))
	var step: int = 2 if held.has(&"finder_icon") else (1 if held.has(&"finder_short") else 0)
	var units: float = 0.0
	var first: bool = true
	for child: Node in row.get_children():
		var control: Control = child as Control
		if control == null:
			continue
		# Its width on the row with these folds, or less than nothing where
		# it is not on it.
		var wide: float = -1.0
		if control == tabs:
			if tabs.visible:
				wide = tabs.least_without_name(true) + maxf(DocTabsScript.NAME_LEAST,
					minf(tabs.name_wants(), NAME_NARROW))
		elif control in [menus, more, controls, mode_button]:
			wide = _folded_wide(control, held)
		elif finder != null and control == finder.get_parent():
			if control.visible:
				wide = _finder_wide(step) if finder.visible else 0.0
		elif control == history_button:
			if not plain and not simple and step == 0:
				wide = history_button.get_combined_minimum_size().x
		elif control == _claude_tab:
			# Its least: its dot (_fold_chip), kept at every width. Its words
			# never fold anything.
			if _chip_wanted():
				wide = CHIP_FOLDED
		elif control == ask_pill:
			# Its shortest words: its longer ones fold nothing (_fit_mark).
			if ask_pill.visible:
				wide = ask_pill.least_wide()
		elif control == share_button:
			if share_button.visible:
				wide = _wide_with(share_button, "" if held.has(&"share_icon") else "Share")
		elif control.visible:
			wide = control.get_combined_minimum_size().x
		if wide < 0.0:
			continue
		units += wide + (0.0 if first else gap)
		first = false
	var ground: StyleBox = get_theme_stylebox("panel")
	return units + (ground.get_minimum_size().x if ground != null else 0.0)


## The menus, "…"/Menu, Simple | Full or its one toggle across with the app
## bar's folds [param held], whatever they show now; less than nothing where
## [param control] is not on the row with them.
func _folded_wide(control: Control, held: Dictionary) -> float:
	var one: bool = held.has(&"switch_one")
	var switched: bool = simple or not plain
	if control == menus:
		if not menus.visible:
			return -1.0
		var wide: float = 0.0
		if not held.has(&"menus_one"):
			for button: MenuButton in _menu_buttons():
				wide += _menu_width(button) + float(menus.get_theme_constant("separation"))
		return wide
	if control == more:
		return _menu_width(more, "Menu") if held.has(&"menus_one") and not plain else -1.0
	if control == controls:
		return controls.get_combined_minimum_size().x if switched and not one else -1.0
	if control == mode_button:
		return mode_button.get_combined_minimum_size().x if switched and one else -1.0
	return -1.0


## Whether a command can be used now (Shell.can), for Undo and Redo greyed
## as the menus grey them.
var can_command: Callable


## The tab's dot as the model is: changes not saved, or none; Undo and Redo
## greyed where there is nothing to take back or put back, and Share while
## nothing is built (the menus' Share… is greyed then too: Simple's own Share
## waited, dimmed, on an empty plate, and the frame's stood lit, simplestart).
func show_unsaved() -> void:
	if tabs != null and store != null:
		tabs.show_unsaved(store.has_unsaved_work())
	if can_command.is_valid():
		for pair: Array in [[undo_button, "undo"], [redo_button, "redo"], [history_button, "history"],
				[save_button, "save"], [share_button, "share"]]:
			var button: Button = pair[0]
			if button != null:
				button.disabled = not bool(can_command.call(str(pair[1])))
	# Share greyed says why, under its own words.
	if share_button != null:
		if _share_tip.is_empty():
			_share_tip = share_button.tooltip_text
		var waits: String = ("\n" + NOTHING_TO_SHARE) if share_button.disabled else ""
		if share_button.tooltip_text != _share_tip + waits:
			share_button.tooltip_text = _share_tip + waits


## Share pressed while it is greyed, which a disabled button answers with
## nothing: why it waits, said as the bar says everything (a phone's Share
## the same: PhoneShell._share_waits).
func _share_waits(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if share_button.disabled and press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		_say(NOTHING_TO_SHARE)


## Whether [method show_unsaved] is asked for already ([method _unsaved_soon]).
var _unsaved_due: bool = false
## How long a change waits for the dot, s: changes within it are one look.
const UNSAVED_AFTER := 0.15


## The dot looked at again a moment after the model was marked changed.
func _unsaved_soon() -> void:
	if _unsaved_due or not is_inside_tree():
		return
	_unsaved_due = true
	get_tree().create_timer(UNSAVED_AFTER).timeout.connect(func() -> void:
		_unsaved_due = false
		show_unsaved())


## Show what say() says in a label of someone else's: the status bar's.
func use_status(label: Label) -> void:
	label.text = _status.text
	_status = label


func _button(row: Container, text: String, action: Callable,
		tip: String) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	# Never keeps the keyboard.
	#
	# Godot does not drop focus for a click that lands on no Control, so
	# a toolbar button stayed focused for the rest of the session — and
	# a focused button eats the keys the app wanted. Tab and the arrows
	# stopped reaching the handler after the first click up here, which
	# is two bindings the strip along the bottom promises.
	#
	# It was worse than that while space slid the view: space is also
	# the key that presses a focused button, so panning after touching
	# this row fired whichever one had been clicked. With Clear, that is
	# the model and its undo history.
	#
	# Every other panel in the app already did this. This row was the
	# one that did not.
	#
	# So a click never keeps it, and Tab and the arrows still reach it
	# (FocusGuard.by_keyboard: the keys are its only while Tab put them
	# there); with no focus at all, a keyboard alone could not reach the
	# bar (toolcolumn, 12-07).
	FocusGuard.by_keyboard(button)
	button.add_theme_font_size_override("font_size", 13)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# A face of its own, faint until pointed at. They were words on the
	# bar with nothing round them, and read as a heading rather than as
	# twelve things to press.
	for state: String in ["normal", "hover", "pressed"]:
		var face := StyleBoxFlat.new()
		face.bg_color = BUTTON_FACES[state]
		# Its edge 3:1 on the bar (Look.OUTLINE): at 10% white it was 1.5:1.
		face.border_color = Look.OUTLINE
		face.set_border_width_all(1)
		face.set_corner_radius_all(5)
		face.content_margin_left = 9
		face.content_margin_right = 9
		face.content_margin_top = 3
		face.content_margin_bottom = 3
		button.add_theme_stylebox_override(state, face)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.pressed.connect(action)
	row.add_child(button)
	return button


func bind(to: ModelStore) -> void:
	store = to
	# The name it was saved under, in the field too: a link's copy is saved
	# under a name of its own, and Save then wrote the field's, the shared
	# model's name, over the person's own model of that name.
	store.saved.connect(func(name: String) -> void:
		_name.text = name
		model_named.emit(name)
		# The file the Save wrote, the model's own now: stall.ldr for "Market
		# Stall". Waited on by the name's file, "saved" was said while
		# stall.ldr was still on its way into the browser's storage (bindrev F3).
		_say_when_stored(name, store.own_file() if not store.own_file().is_empty()
			else store.save_target(name)))
	store.loaded.connect(func(name: String, bricks: int) -> void:
		on_disk = ""
		_name.text = name
		model_named.emit(name)
		# The parts a builder counts, as the counts line and the parts list
		# do: the Cat D11 said 6,793 here, its motors' cable segments each one.
		var parts: int = bricks if store.world == null else Inventory.pieces_in(
			store.world, store.library, store.scenery)
		# A toast's words, whole and short, the count as the interface
		# writes one (the lead, 12-06: "opened Castle — 2497 ..." was cut).
		var opened: String = ("Opened %s · 1 part" % name) if parts == 1 \
			else ("Opened %s · %s parts" % [name, Working.comma(parts)])
		# Said on the status line for a while; a confirmation, so never the
		# bell's (the bell keeps what wants attention later).
		_say(opened))
	store.begun.connect(func(name: String) -> void:
		on_disk = ""
		_name.text = name
		model_named.emit(name))
	# The tab's dot, as each edit lands, a save is made or a model replaces
	# this one: heard, never looked for every frame.
	for told: Signal in [store.saved, store.loaded, store.begun]:
		told.connect(func(_a: Variant = null, _b: Variant = null) -> void: show_unsaved.call_deferred())
	# And every change the close question counts that moves no part (the
	# picture to build over, a view, a light: ModelStore.touched), at most a
	# few times a second while a slider is dragged: has_unsaved_work writes
	# the model out to compare it with its file.
	store.touched.connect(_unsaved_soon)
	if store.world != null:
		store.world.rebuilt.connect(func(_b: int, _batches: int, _t: int) -> void: show_unsaved())


## The bar's own controls, for the page to find (Main._tell_page).
## This tab's line about Claude: [param said] from ClaudeTabView.badge,
## [text, colour, tooltip]; hidden for "".
func show_claude_tab(said: Array) -> void:
	if _claude_tab == null:
		return
	var text: String = str(said[0])
	var was: bool = _claude_tab.visible
	_claude_dot.color = said[1]
	_claude_words.tooltip_text = str(said[2])
	if _claude_words.text != text:
		_claude_words.text = text
		# New words are another width: whether they stand, or the chip is its
		# dot, is the row's to say again (_fit_mark). "Tab k7qd" turning
		# "Claude working · tab k7qd" refitted nothing, and at 1400 the row
		# wrapped, the account under the mark (shots438).
		_fit_soon()
	_claude_tab.visible = _chip_wanted() and _chip_fits > 0
	_say_chip()
	if was != _claude_tab.visible:
		_fit_header.call_deferred()


## Whether the chip has words to show, on the studio's bar.
func _chip_wanted() -> bool:
	return _claude_words != null and not _claude_words.text.is_empty() and not plain


## How much of the chip the row has room for (_fit_mark, _fold_chip).
var _chip_fits: int = 2


## The chip as the row has room for it (_fit_mark): [param shown] 2 its dot
## and words, 1 its dot alone (its words and what they mean its tooltip and
## its name, still pressed for Account). Never less than its dot while Claude
## reaches this tab.
func _fold_chip(shown: int) -> void:
	shown = maxi(shown, 1)
	_chip_fits = shown
	if _claude_words.visible != (shown >= 2):
		_claude_words.visible = shown >= 2
	_claude_tab.visible = _chip_wanted() and shown > 0
	_say_chip()


## How much of the chip shows now, as [method _fold_chip] takes it.
func _chip_shown() -> int:
	if not _claude_tab.visible:
		return 0
	return 2 if _claude_words.visible else 1


func _say_chip() -> void:
	var folded: bool = not _claude_words.visible
	var tip: String = (_claude_words.text + "\n" + _claude_words.tooltip_text).strip_edges() if folded else ""
	if _claude_tab.tooltip_text != tip:
		_claude_tab.tooltip_text = tip
	_claude_tab.accessibility_name = _claude_words.text


## Whether the chip has given way: its dot alone, or off the row (_fold_chip).
func chip_folded() -> bool:
	return _claude_tab != null and _chip_wanted() and _chip_shown() < 2


## What it says now, for probes and the page: the words Claude's line has
## for this tab, shown whole, as the dot's tooltip, or (no room) in Account.
func claude_tab_words() -> String:
	return _claude_words.text if _claude_tab != null and _chip_wanted() else ""


## The header at the site's size in points (AppHeader), and the mark at
## the screen's own density, sharp at 1x and at 2x alike, as the toolbar
## draws its icons (Toolbar._draw_icons): again whenever the window's size
## or density changes.
func _fit_header() -> void:
	if not is_inside_tree():
		return
	# Dressed for a phone (Main._dress_for_phone), the phone's top bar is the
	# header, and this keeps no height of its own.
	if not brand.get_parent().visible:
		return
	var gutter: float = AppHeader.GUTTER_NARROW if Room.across() < 600.0 else AppHeader.GUTTER
	var pt: float = AppHeader.points(self)
	# Capped to keep the studio's row on one line where this bar is ever the
	# studio's: on a phone the studio has its own top bar (PhoneShell), and
	# this one heads only the viewer and Build it, at the full 61 points.
	# Below the toolbar's size the menus give way instead, the last first,
	# into "…": at 150% or in German a narrow window's row was wider than
	# the window, and the whole column with it (wingreview3 F3).
	if framed and not Phone.on():
		# Under the studio's frame the bar keeps its size, its words 12 and 13
		# (docs/STUDIO_LAYOUT.md), at every width: what gives way is the frame's
		# one table of folds (narrowfit), once the bar is dressed below. The
		# header made smaller, and the menus folded one at a time into "…", let
		# a 933-point window's row run off its side.
		if home != null:
			mark.visible = plain
	elif not Phone.on():
		_fit_studio_buttons()
		var least: float = minf(pt, LEAST_PT)
		var shown: int = _shown_at(gutter, least, true)
		var fits: float = _fitting_pt(gutter, shown, true)
		# Simple | Full on the row only where it folds no menu and makes the
		# header no smaller; otherwise Simple is in "…" (switch_folded). The
		# same in every mode, so the header is one size in all of them.
		var without: int = _shown_at(gutter, least, false)
		var fits_without: float = _fitting_pt(gutter, without, false)
		switch_folded = without > shown or minf(pt, fits_without) > minf(pt, fits) + 0.001
		if switch_folded:
			shown = without
			fits = fits_without
		# Below about 900 points across the menus fold into one Menu button
		# whole (docs/NEXTGEN.md 3b), not one at a time.
		if _narrow():
			shown = 0
			fits = _fitting_pt(gutter, 0, not switch_folded)
		_show_switch()
		_fold_menus(shown)
		# In a browser under the studio's frame the app's own menu's rows are
		# Help's (Shell.menu_rows): a separate Menu beside Account stood on a
		# wide window whose menus were on the bar (the lead, 12-06). The one
		# Menu is the menus folded on a narrow window; the plain header (the
		# viewer, Build it) keeps it, having no menus.
		if home != null and framed:
			mark.visible = plain
		pt = minf(pt, maxf(fits, 0.5))
	points = pt
	var density: float = Icons.density(brand)
	# The frame's bars' ground, light or dark as every zone is (studio3):
	# it stayed the site's dark in the light theme.
	add_theme_stylebox_override("panel", AppHeader.ground(pt, gutter))
	custom_minimum_size.y = ((AppHeader.TALL if Phone.on() else AppHeader.SLIM) + AppHeader.LINE) * pt
	AppHeader.dress_mark(brand, pt)
	brand.accessibility_name = NAME
	if home != null:
		AppHeader.dress_button(mark, pt)
	if framed and not Phone.on():
		_dress_framed()
	else:
		AppHeader.dress_button(_account, pt)
		AppHeader.dress_switch(controls, pt, false)
	_dress_face()
	_dress_count(pt)
	if framed and not Phone.on():
		_fit_folds()
	if is_equal_approx(density, _mark_drawn_at) and is_equal_approx(pt, _mark_drawn_pt):
		return
	_mark_drawn_at = density
	_mark_drawn_pt = pt
	brand.icon = Icons.icon_for(MARK, AppHeader.MARK * pt, density)
	brand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Fitted again, once its menus are in (Shell) or anything else on its row
## has changed width.
func refit() -> void:
	_fit_header.call_deferred()


## The bar's own controls under the studio's frame, as desk.png draws them
## (studio3), from the theme of the moment by role: the account a round
## avatar (_dress_face), Simple | Full a track with the chosen side raised.
## The site's header dressed them in its own dark, a yellow edge on the
## chosen side and "Account" in words.
func _dress_framed() -> void:
	AppHeader.theme_switch(controls)
	# The menus' titles took the project's theme, dark, and read pale grey on
	# a light bar; the model's name keeps the colour it was dressed in.
	for part: Control in [menus, more]:
		if part != null:
			part.theme = StudioLook.theme()
	if tabs != null:
		tabs.dress_name()
	_place_finder_key()


var _mark_drawn_at: float = 0.0
var _mark_drawn_pt: float = 0.0
## The interface's units to the header's point it is drawn at now: the
## window's (AppHeader.points), or fewer where the studio's row needs them.
var points: float = 1.0


## The most points to the header that keep the studio's whole row on one
## line. The menus and the model's name (at its narrowest) are in the
## interface's units; the bare mark, Menu, Account and the gutters are in
## points. A window narrower than the menus' 720 units has more units to
## the point (1.85 in a browser 390 across), and the header in points put
## Menu and Account on a second line there. Counted for the studio's row in
## every mode, the plain ones too, so the header is one size in all of them;
## the Claude tab is counted while it shows (the studio's alone, and only
## where Claude reaches this tab). With the first [param shown] menus on the
## row, and "…" where any is folded; less than nothing where the units alone
## are wider than the window.
func _fitting_pt(gutter: float, shown: int, with_switch: bool = true) -> float:
	var row: HFlowContainer = brand.get_parent()
	var gap: float = float(row.get_theme_constant("h_separation"))
	var font: Font = _account.get_theme_font("font")
	# In points: the gutters and the bare mark; Menu and Account as
	# dress_button sizes them (15-point words, 14 points either side), in the
	# words they are drawn in.
	var per_pt: float = 2.0 * gutter + AppHeader.target()
	# In units: every other control the studio's row shows, each with the gap
	# before it; the menus and the model's name (at its narrowest) counted in
	# every mode, so the header is one size in all of them. Counting a few
	# of them by hand missed the 12-unit gap after the menus, and the row
	# still wrapped (app_menu_probe at 720 units).
	var units: float = 0.0
	for child: Node in row.get_children():
		var control: Control = child as Control
		if control == null or control == brand or control == more:
			continue
		var studio: bool = control == menus or control == tabs
		# The switch counted by [param with_switch], shown or not: the row
		# with it and without it, whichever shows now.
		if control == controls:
			if not with_switch:
				continue
		elif not control.visible and not studio:
			continue
		units += gap
		if control == _account and face_shown() and not (framed and not Phone.on()):
			# The plain header's face: round, a target across (_dress_face).
			per_pt += AppHeader.target()
		elif control == _account or (home != null and control == mark):
			var button: Button = control as Button
			per_pt += 28.0 + font.get_string_size(button.atr(button.text), HORIZONTAL_ALIGNMENT_LEFT, -1,
				15 if Phone.on() else 13).x
		elif control == controls:
			per_pt += AppHeader.switch_points(controls, false)
		elif control == tabs:
			# The tab with its name at its narrowest (_fit_mark): its words up to
			# NAME_NARROW, cut past that. Counted at its words, a long name took
			# the header's points below a finger's (phonebar). A short name's
			# box is NAME_LEAST all the same, as _fit_mark gives it: "Car"
			# counted at its 43 units took 48, and at 150% Account wrapped.
			units += _tab_without_name() + maxf(DocTabsScript.NAME_LEAST,
				minf(tabs.name_wants(), NAME_NARROW))
		elif control == menus:
			var buttons: Array[MenuButton] = _menu_buttons()
			for n: int in mini(shown, buttons.size()):
				units += _menu_width(buttons[n]) + float(menus.get_theme_constant("separation"))
			# "…" where it holds a menu, or Simple for want of the switch.
			if shown < buttons.size() or not with_switch:
				units += gap + _menu_width(more)
		else:
			units += control.get_combined_minimum_size().x
	# A few units spare: sizes are rounded to whole units and points.
	var room: float = get_viewport().get_visible_rect().size.x - units - 6.0
	return room / per_pt


## The least points to the header before the menus give way: its buttons
## no smaller than the toolbar's under it.
const LEAST_PT := Toolbar.BUTTON / AppHeader.TARGET


## How many menus the row keeps at no fewer than [param least] points,
## with the switch on it or without.
func _shown_at(gutter: float, least: float, with_switch: bool) -> int:
	var shown: int = _menu_buttons().size()
	while shown > 0 and _fitting_pt(gutter, shown, with_switch) < least:
		shown -= 1
	return shown


## Simple | Full where it is wanted and the row has room: in Simple always
## (the way back), on Full's header unless folded, never on the viewer's,
## Build it's or the page laid out by hand.
func _show_switch() -> void:
	var wanted: bool = simple or (not plain and not switch_folded)
	# One control where the frame's folds say (switch_one, narrowfit).
	var one: bool = framed and not Phone.on() and Folds.on(&"switch_one")
	controls.visible = wanted and not one
	if mode_button != null:
		mode_button.visible = wanted and one
		_name_mode_button()


## The one control's words: the mode on now, its tooltip the switch's.
func _name_mode_button() -> void:
	if mode_button == null:
		return
	var on: Button = null
	for child: Node in (controls.get_child(0) as Container).get_children():
		if child is Button and (child as Button).button_pressed:
			on = child
	if on == null:
		return
	if mode_button.text != on.text:
		mode_button.text = on.text
	mode_button.tooltip_text = on.tooltip_text
	mode_button.accessibility_name = on.text


## Simple and Full under the one control, the mode on now ticked; one picked
## as the switch picks it.
func _open_mode_menu() -> void:
	if _mode_menu == null:
		_mode_menu = PopupMenu.new()
		_mode_menu.name = "mode_menu"
		add_child(_mode_menu)
		_mode_menu.id_pressed.connect(func(id: int) -> void:
			controls_picked.emit(&"simple" if id == 0 else &"full"))
	_mode_menu.clear()
	var n: int = 0
	for child: Node in (controls.get_child(0) as Container).get_children():
		var button := child as Button
		if button == null:
			continue
		_mode_menu.add_radio_check_item(button.text, n)
		_mode_menu.set_item_checked(n, button.button_pressed)
		_mode_menu.set_item_tooltip(n, button.tooltip_text)
		n += 1
	_mode_menu.reset_size()
	var at: Rect2 = mode_button.get_global_rect()
	_mode_menu.popup(Rect2i(Vector2i(roundi(at.position.x), roundi(at.end.y + 4.0)), Vector2i.ZERO))


## The menus on the row, in order (Shell's), "…" not among them.
func _menu_buttons() -> Array[MenuButton]:
	var out: Array[MenuButton] = []
	for each: Node in menus.get_children():
		if each is MenuButton:
			out.append(each as MenuButton)
	return out


## [param button]'s width on the row, in the words it is drawn in (or
## [param said] in its place), whether or not it shows now: a folded menu's
## own least is not kept up to date.
func _menu_width(button: Button, said: String = "") -> float:
	var font: Font = button.get_theme_font("font")
	var words: float = font.get_string_size(button.atr(said if not said.is_empty() else button.text),
		HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
	return ceilf(words + button.get_theme_stylebox("normal").get_minimum_size().x)


## Points across below which every menu is in the one Menu button.
const FOLD_ALL_BELOW := 900.0


## A window too narrow for the studio's bar whole: under FOLD_ALL_BELOW
## points across, or as few of the interface's units (a bigger Interface
## size, a browser zoomed in).
func _narrow() -> bool:
	return Room.across() < FOLD_ALL_BELOW or is_inside_tree() \
		and get_viewport().get_visible_rect().size.x < FOLD_ALL_BELOW


## The first [param shown] menus on the row and the rest in "…", which
## shows only while it holds one; with none on the row it is Menu.
func _fold_menus(shown: int) -> void:
	var buttons: Array[MenuButton] = _menu_buttons()
	shown = clampi(shown, 0, buttons.size())
	more.text = "Menu" if shown == 0 else "…"
	more.tooltip_text = "The menus" if shown == 0 else more.tooltip_text
	for n: int in buttons.size():
		buttons[n].visible = n < shown
	more.visible = (shown < buttons.size() or switch_folded) and not plain
	if shown != menus_shown:
		menus_shown = shown
		menus_folded.emit()


func _notification(what: int) -> void:
	# Other words are other widths: the row is fitted again to them, as
	# Settings, Language changes them. And the tooltips put together from a
	# command's words and its key, told again in the language chosen.
	if what == NOTIFICATION_TRANSLATION_CHANGED and brand != null:
		if _tips.is_valid():
			tell_tips(_tips)
		_fit_header.call_deferred()


## The header plain or whole: plain for a mode that is not the studio's
## (the viewer, Build it, the page laid out by hand), the menus, the model's
## name and the Claude tab out of sight and the mark, Menu and Account kept,
## so the header is the same in each.
func set_plain(yes: bool) -> void:
	plain = yes
	for part: Control in [menus, tabs, finder, undo_button, redo_button, share_button]:
		if part != null:
			part.visible = not yes
	if builders != null and _builders_told.size() == 3:
		builders.show_people(_builders_told[0], _builders_told[1], bool(_builders_told[2]) and not yes)
	_show_history_button()
	_show_switch()
	more.visible = not yes and (menus_shown < _menu_buttons().size() or switch_folded)
	if _claude_tab != null:
		_claude_tab.visible = _chip_wanted() and _chip_fits > 0
	if ask_pill != null:
		ask_pill.visible = ask_pill.asking() and not yes
	_fit_soon()


## A guest's one ask (KeepAsk) after the tabs: [param said] its words,
## longest first, [param tip] more under the pointer, [param act] its press,
## [param no] Not now. Either press puts it away. Not on the plain header (the
## viewer, Build it), where it waits for the studio's.
func show_ask(said: Array[String], tip: String, act: Callable, no: Callable) -> void:
	ask_pill.show_ask(said, tip, func() -> void:
		_ask_shown(false)
		act.call(), func() -> void:
		_ask_shown(false)
		no.call())
	_ask_shown(true)


## The ask taken away unanswered (another model open, an account signed in).
func drop_ask() -> void:
	if ask_pill != null and ask_pill.asking():
		ask_pill.drop()
		_ask_shown(false)


## Whether the ask stands on the bar now.
func asking() -> bool:
	return ask_pill != null and ask_pill.asking() and ask_pill.is_visible_in_tree()


func _ask_shown(yes: bool) -> void:
	var now: bool = yes and not plain
	if ask_pill.visible != now:
		ask_pill.visible = now
		_fit_header.call_deferred()
	_fit_soon()


## Simple's header (Main.use_controls): plain, as Build it's is, the switch
## kept and Simple chosen on it; back in Full, the studio's whole.
## Under the studio's frame ([member framed]) Simple's app bar is Full's,
## every piece of it (studio3, docs/STUDIO_LAYOUT.md: "the same frame"):
## only the tool bar's tools differ. No Save button in one mode alone: Save
## is the tab's unsaved dot and Ctrl+S in both.
func set_simple(yes: bool) -> void:
	simple = yes
	# A name being typed is taken as the mode changes, and the keys are the
	# new mode's: the name stays in sight now, where before it was put away.
	if _name != null and _name.has_focus():
		_name.release_focus()
	set_plain(yes and not framed)
	show_controls(&"simple" if yes else &"full")
	# Simple opens the History by holding its Undo alone: no new control.
	_show_history_button()


## Which of Simple | Full the switch shows chosen.
func show_controls(layer: StringName) -> void:
	AppHeader.show_controls(controls, layer)
	_name_mode_button()


## Account pressed: who is signed in, in the app; on somebody else's model,
## which reads nobody's account, the site's own settings, in a tab of their
## own so the model stays open here.
func _account_pressed() -> void:
	if visiting:
		Outside.open_link(Deployment.api_base() + "/settings")
		return
	account_wanted.emit()


## The row fitted again ([method _fit_mark]) once what changed it has settled:
## one fit queued however many ask (the row's every sort, a name, the strip),
## and past FITS_A_FRAME in one frame the next waits for the frame after. A
## fit changes what it reads (the name's box, the tabs, the search), so the
## row sorts and asks again; each ask queued its own, and a fit that undid
## itself filled the message queue in one frame (siteshots2's saving-tabs).
## Now the worst a fit that never settles costs is a few a frame.
func _fit_soon() -> void:
	if _fit_queued or not is_inside_tree():
		return
	_fit_queued = true
	if _fit_frame == Engine.get_process_frames() and _fits_in_frame >= FITS_A_FRAME:
		get_tree().process_frame.connect(_fit_now, CONNECT_ONE_SHOT)
	else:
		_fit_now.call_deferred()


func _fit_now() -> void:
	_fit_queued = false
	if not is_inside_tree():
		return
	var frame: int = Engine.get_process_frames()
	if frame != _fit_frame:
		_fit_frame = frame
		_fits_in_frame = 0
	_fits_in_frame += 1
	fits += 1
	# The folds first, then what the row has left: both worked out from the
	# row as the folds alone have it, so a fit never undoes its own.
	if framed and not Phone.on() and brand.get_parent().visible:
		_fit_folds()
	_fit_mark()


## A fit, its sort and the one that finds nothing more to change: the most a
## frame needs ([method _fit_soon]).
const FITS_A_FRAME := 3
var _fit_queued: bool = false
var _fit_frame: int = -1
var _fits_in_frame: int = 0
## Every fit of the row so far: a probe counts them a frame (tabfit_probe).
var fits: int = 0


## The app's name beside the mark while the row holds everything on one
## line with it, and the mark alone where it would not: the row wraps
## rather than run off the side, and a second line would push the toolbar
## and the model down. At 720 units across (a narrow browser) the row has
## about 40 to spare without the menu (2026-10-29), so a Claude tab
## showing, or Account's count, takes the name first. Then the model's
## name box gives way, down to NAME_NARROW: the Make menu (keys3) took 50
## of those 40, and a Claude tab put Account on a second line.
func _fit_mark() -> void:
	var row: HFlowContainer = brand.get_parent()
	var gap: int = row.get_theme_constant("h_separation")
	var wide: float = 0.0
	# The name in its tab on this row (a phone's top bar takes it away).
	var mine: bool = tabs.visible and _name.visible and tabs.is_ancestor_of(_name)
	# And the row as it would stand with the search and the History's chevron
	# as the folds alone have them and the Claude chip at its dot: what the
	# tabs and the chip are given is worked out from this, never from what was
	# given last (a fit that undoes its own never leaves the frame).
	var as_if: float = 0.0
	var push: Control = finder.get_parent() as Control if finder != null else null
	var desk: bool = framed and not Phone.on()
	for child: Node in row.get_children():
		var control: Control = child as Control
		if control == null or control == brand:
			continue
		var now: float = -1.0
		if control.visible:
			now = _tab_without_name() if mine and control == tabs else control.get_combined_minimum_size().x
			wide += gap + now
		var would: float = now
		if mine and control == tabs:
			# ⌄ as it reads with every other tab in it, not as it reads now.
			would = tabs.least_without_name(true)
		elif control == push and control.visible and finder.visible:
			would = _finder_wide(_finder_step())
		elif control == history_button:
			would = history_button.get_combined_minimum_size().x if _history_wanted() else -1.0
		elif control == _claude_tab:
			# At its dot, which always stands: its words are decided below.
			would = CHIP_FOLDED if _chip_wanted() else -1.0
		elif control == ask_pill:
			# At its shortest words, which always stand: its longer ones are
			# decided below.
			would = ask_pill.least_wide() if ask_pill.visible else -1.0
		elif desk and control in [menus, more, controls, mode_button]:
			# As the window's folds alone have them, whatever the tabs took.
			would = _folded_wide(control, _own_folds)
		if would >= 0.0:
			as_if += gap + would
	# Account's count comes seconds in, signed in, over its corner
	# (_count), so Account is as wide with it as without: nothing in the row
	# moves when it comes (rel-m223's app_menu_flow found the mark gone when
	# it was in Account's words).
	var word: float = brand.get_theme_font("font").get_string_size(NAME, HORIZONTAL_ALIGNMENT_LEFT,
		-1, brand.get_theme_font_size("font_size")).x + brand.get_theme_constant("h_separation")
	var bare: float = brand.get_combined_minimum_size().x - (0.0 if brand.text.is_empty() else word)
	if mine:
		# The room the row leaves, down to NAME_NARROW (the header's points
		# were fitted to that, _fitting_pt), up to NAME_WIDE, and no wider than
		# the name: past it the tab cuts the name with "…" (DocTabs.show_name).
		var box: float = clampf(floorf(row.size.x - wide - bare), NAME_NARROW, NAME_WIDE)
		if row.size.x <= 0.0:
			box = NAME_WIDE
		box = maxf(DocTabsScript.NAME_LEAST, minf(box, tabs.name_wants()))
		if not is_equal_approx(_name.custom_minimum_size.x, box):
			_name.custom_minimum_size.x = box
		# The other tabs stand in what is left beside the one shown, the rest
		# in its list (DocTabs.fit): they never take the bar's controls' room.
		var tabs_room: float = INF if row.size.x <= 0.0 else floorf(row.size.x - wide - bare) - 2.0 \
			+ tabs.shown_without_name()
		tabs.fit(tabs_room)
		# What gives the tabs room, in turn (appbar, 12-11): the Claude chip's
		# words first (shown only where the row has them to spare with the tabs
		# whole; its dot stays at every width), then the search, to 200 saying "Search" (the History's
		# chevron with it) while the tabs would not all stand whole, and to its
		# picture alone while they would not all stand at their fair least
		# (DocTabs.WORDS_LEAST); only then do tabs go into ⌄. Shots438 saw
		# "Ca..." and ⌄ at 1536 beside a search still 200 wide. Each asked of
		# the row as it stands giving nothing (as_if), whichever it gives now:
		# giving also puts the chevron away, and a rule that counted only the
		# search's room back gave, fitted, took it back and gave again until
		# the message queue ran out of memory (siteshots2, 12-07).
		if row.size.x > 0.0:
			var room: float = floorf(row.size.x - as_if - bare) - 2.0 + tabs.shown_without_name(true)
			var name_box: float = maxf(DocTabsScript.NAME_LEAST, minf(tabs.name_wants(), NAME_WIDE))
			var whole: float = tabs.across(INF, name_box)
			# The dot (and the gap before it) is in as_if already: the words
			# want only what they add to it.
			var spare: float = room - whole
			# The keep ask's longer words first, from the room the tabs leave
			# whole (uxaudit15 #1: its reason in words), then the chip's.
			if ask_pill.visible:
				spare -= ask_pill.fit(spare)
			var chip: int = 2 if spare >= _chip_words_wide() - CHIP_FOLDED else 1
			var step: int = 0
			if tabs.count() > 1 and whole > room:
				step = 1
				if tabs.across(DocTabsScript.WORDS_LEAST, name_box) > room + _given_at(1):
					step = 2
			# Then the menus' words into one Menu (Simple | Full one toggle with
			# them), before fewer than two tabs would stand whole beside the
			# search at its picture (the lead, 12-11: German at 1180 and any
			# language at 1024 stood one tab and ⌄ 2 beside File ... Help),
			# counted as the strip would lay them (DocTabs.whole_in).
			var take: bool = desk and tabs.count() > 1 and not _own_folds.has(&"menus_one") \
				and tabs.whole_in(room + _given_at(2), name_box) < 2
			if take:
				step = 2
			# Nothing to give at a step the folds have the search at already.
			if step <= _finder_step():
				step = 0
			if _chip_wanted() and _chip_shown() != chip:
				_fold_chip(chip)
			if step != _finder_gives:
				_finder_gives = step
				_fit_studio_buttons()
				_fit_soon()
			if take != _tabs_take_menus:
				_tabs_take_menus = take
				_fit_folds()
				_fit_soon()
		wide += box
	# The mark alone, as Figma's and Linear's bars have theirs (studioshell):
	# the bar's room is the model's tab and the tools'. Its name is its
	# tooltip and what a screen reader says.
	if not brand.text.is_empty():
		brand.text = ""


## What the Claude chip takes on the row with its dot and its words.
func _chip_words_wide() -> float:
	var whole: float = _claude_dot.get_combined_minimum_size().x \
		+ float(_claude_tab.get_theme_constant("separation")) + _claude_words.get_combined_minimum_size().x
	return maxf(whole, CHIP_FOLDED)


## The tabs across without the name, whatever other tabs stand beside the one
## shown: its frame, the dot and ×, the list of them all (⌄) and +. The other
## tabs take only the room left (DocTabs.fit). The dot's room is kept while it
## is hidden (DocTabs.dot_room), so a change or a save moves neither the
## name's box nor which tabs stand beside it.
func _tab_without_name() -> float:
	return tabs.least_without_name() + tabs.dot_room()


func controls_by_name() -> Dictionary:
	var out: Dictionary = {"model_name": _name, "account": _account, "app_menu": mark, "app_header": self}
	if home != null:
		out["app_home"] = home
	# The bell, whose list has the feed's line (follows_flow).
	if bell != null and bell.is_visible_in_tree():
		out["bell"] = bell
	# Simple | Full as one control in a narrow window (narrowfit).
	if mode_button != null and mode_button.is_visible_in_tree():
		out["mode_one"] = mode_button
	if tabs != null and tabs.is_visible_in_tree():
		out.merge(tabs.controls_by_name())
		out["studio_finder"] = finder
		out["studio_undo"] = undo_button
		out["studio_redo"] = redo_button
		out["studio_history"] = history_button
		out["studio_share"] = share_button
	if builders != null and builders.is_visible_in_tree():
		out["together_faces"] = builders
	# Simple | Full by the names AppHeader.controls_switch gives them, written
	# out: tools/insights_names.py keeps the names a body here writes, and
	# one read off the node (button.name) it never saw, so the server dropped
	# every press of the switch the studio counted (insights, since 11-26).
	if controls.is_visible_in_tree():
		var row: Node = controls.get_child(0)
		out["controls_simple"] = row.get_node("controls_simple")
		out["controls_full"] = row.get_node("controls_full")
	if _claude_tab != null and _claude_tab.is_visible_in_tree():
		out["claude_tab"] = _claude_words
	# A guest's one ask (KeepAsk): its press and its Not now, by the names the
	# status line's had (web/tally.js counts them).
	if asking():
		out["keep_ask"] = ask_pill.pill
		out["keep_ask_not_now"] = ask_pill.not_now
	# New's question, for tools/web/progress_check.mjs.
	if _confirm_new != null:
		out["new_save"] = _confirm_new.primary_button()
		out["new_discard"] = _confirm_new.extra_button()
	# And the name Save asks for.
	if _ask_name != null and _ask_name.dialog != null:
		out["save_name"] = _ask_name.field.text_box()
		out["save_name_ok"] = _ask_name.dialog.primary_button()
		out["save_name_cancel"] = _ask_name.dialog.secondary_button()
		if _ask_name.dialog.extra_button().visible:
			out["save_name_replace"] = _ask_name.dialog.extra_button()
	# And a tab's close (ask_to_close).
	if _confirm_close != null:
		out["close_save"] = _confirm_close.primary_button()
		out["close_discard"] = _confirm_close.extra_button()
		out["close_cancel"] = _confirm_close.secondary_button()
	# And an open's.
	if _confirm_open != null:
		out["replace_save"] = _confirm_open.primary_button()
		out["replace_discard"] = _confirm_open.extra_button()
		out["replace_cancel"] = _confirm_open.secondary_button()
	return out


## What Save asks of a model nobody has named (ask_name), or of one whose
## name a saved model that is not this one has (ask_name_taken), while it
## asks: null otherwise.
var _ask_name: NameQuestion
var _asking_name: bool = false
const NAME_ASK := "What should this model be called?"
## Asked when Save would go over a saved model that is not this one.
const TAKEN_ASK := "“%s” is a saved model already, and this is not it. Save this one under a name of its own, or replace that model with it."
const REPLACE_WORDS := "Replace it"


## Who the Account button says is signed in, in its tooltip: the bar has
## no room for an address, and a button the width of one pushed Clear off
## a phone.
func show_account(email: String) -> void:
	var was: bool = face_shown()
	_email = email
	_say_account()
	_dress_face()
	if face_shown() != was:
		refit()


## Who is signed in, as the site's header draws them (AccountPanel.person):
## {handle, name, picture}, {} for an account with no profile, null while
## nobody has said. Account wears their face (_dress_face).
func show_person(person: Variant) -> void:
	_person = person.duplicate() if person is Dictionary else null
	_dress_face()
	person_shown.emit()


## Told when Account's face changed person, for what else wears it (More's
## Account on a phone).
signal person_shown()
var _person: Variant = null
var _face: BwFace


## Account's button, the face its menu opens under (AccountPanel.anchor).
func account_button() -> Button:
	return _account


## Whether Account shows a face: somebody is signed in, and has a name to
## draw (an orangecheck account with no profile has only a made-up address,
## never shown as theirs: the person stands for them, as signed out).
func face_shown() -> bool:
	return not _email.is_empty() and not (_person is Dictionary and (_person as Dictionary).is_empty()
		and Account.made_up(_email))


## What Account's face shows, for a probe and the browser flows
## (tools/web/app_face_flow.mjs): {shown} alone while it shows none.
func face_state() -> Dictionary:
	if _face == null or not _face.visible or not face_shown():
		return {"shown": false}
	return {"shown": true, "letter": _face.letter, "pictured": _face.pictured, "address": _face.address,
		"waiting": _face.waiting()}


## [param face] showing whoever Account shows (More's Account row): false,
## and nothing shown, while nobody is signed in.
func dress_face(face: BwFace) -> bool:
	if not face_shown():
		return false
	if _person == null:
		face.show_waiting()
	else:
		face.show_person(_person as Dictionary, _email)
	return true


## Account as who is signed in (the owner, 12-07: "the user account icon
## isnt loading the users account image/minifig in the app"): their face
## (BwFace, as Welcome back's rows and the site's header draw a person),
## round, the button's size, under the studio's frame and in the plain
## header alike (the viewer, Build it, a phone's). Their letter on their
## colour while the picture comes; breathing only until the deployment first
## says who. Signed out, the person under the frame, "Account" in words in
## the plain header, as before.
func _dress_face() -> void:
	if _account == null:
		return
	var desk: bool = framed and not Phone.on()
	var shown: bool = face_shown()
	if desk or shown:
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			_account.remove_theme_stylebox_override(state)
		for colour: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
			_account.remove_theme_color_override(colour)
		_account.remove_theme_font_size_override("font_size")
		StudioLook.dress_header(_account, &"AppAvatar")
		_account.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var across: float = 32.0 if desk else roundf(AppHeader.target() * points)
		_account.custom_minimum_size = Vector2(across, across)
		_account.text = ""
	if not shown:
		if _face != null:
			_face.visible = false
		if desk:
			_account.icon = StudioLook.icon("user", 18.0, self)
		else:
			# The site's header button again (AppHeader.dress_button), as
			# before anyone signed in.
			_account.theme = null
			_account.theme_type_variation = &""
			_account.icon = null
			_account.text = "Account"
		return
	_account.icon = null
	if _face == null:
		_face = BwFace.new()
		_face.name = "account_face"
		# Inside the avatar's fine ring (AppAvatar), under the feed's count.
		_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_face.offset_left = 1.0
		_face.offset_top = 1.0
		_face.offset_right = -1.0
		_face.offset_bottom = -1.0
		_account.add_child(_face)
		_account.move_child(_face, 0)
	_face.visible = true
	dress_face(_face)


## What came into the feed since it was last opened (AccountPanel.ask_feed):
## a small count on the bell, and a line in its list that opens the feed.
func show_feed_count(count: int) -> void:
	var was: int = _feed
	_feed = maxi(count, 0)
	_say_account()
	if _feed == was:
		return
	if _feed == 0:
		Notices.drop(FEED_NOTICE)
	else:
		var feed: String = (Origin.here() if OS.has_feature("web") else Deployment.api_base()) + "/feed"
		Notices.post(FEED_NOTICE, tr("%s new in your feed") % _count.text, tr("Open"),
			func() -> void: Outside.open_link(feed), "", "users")


## The bell's line for the feed (Notices).
const FEED_NOTICE := "feed"

var _email := ""
var _feed := 0


func _say_account() -> void:
	if _account == null:
		return
	_count.text = "99+" if _feed > 98 else str(_feed)
	_count.visible = _feed > 0
	(bell as BellButton).counting = _feed > 0
	bell.queue_redraw()
	bell.accessibility_name = bell_words()
	bell.tooltip_text = "Notices" if _feed == 0 else "Notices: %s new in your feed" % _count.text
	_account.accessibility_name = account_words()
	_place_count.call_deferred()
	# Signed out it is the door (Account.ask_for, trystudio): building needs
	# no account, and what one gives is said here.
	_account.tooltip_text = ("Signed in as %s. Sign out from here." % _email
		if not _email.is_empty() else "Sign in: keep your models on every device and share them")


## What Account says now, for a screen reader and the browser flows: its
## words alone, the feed's count being the bell's ([method bell_words]).
func account_words() -> String:
	if _account == null:
		return ""
	return _account.text if not _account.text.is_empty() else "Account"


## What the bell says now, the feed's count with it ("Notices · 3"), for a
## screen reader and the browser flows (follows_flow).
func bell_words() -> String:
	return "Notices" if _feed == 0 else "Notices · %s" % _count.text


## The count's look: the site's .count, a pill of its accent 18 points
## tall, its micro type in bold.
func _dress_count(pt: float) -> void:
	var face := StyleBoxFlat.new()
	face.bg_color = Color(0.949, 0.804, 0.216)
	face.set_corner_radius_all(roundi(9.0 * pt))
	face.content_margin_left = 5.0 * pt
	face.content_margin_right = 5.0 * pt
	_count.add_theme_stylebox_override("normal", face)
	_count.add_theme_color_override("font_color", Color(0.090, 0.075, 0.039))
	_count.add_theme_font_override("font", AppHeader.word_font(_count))
	_count.add_theme_font_size_override("font_size", roundi(12.0 * pt))
	_count.custom_minimum_size = Vector2(18.0 * pt, 18.0 * pt)
	_count_pt = pt
	_place_count.call_deferred()


var _count: Label
var _count_pt: float = 1.0


## Over Account's top right corner, as the site's sits over its Menu's
## (top -7, right -7): inside the header's 8-point margin above it, and no
## higher than the bar's top. The frame's 44 bar has about 6 above its 32
## avatar, and at 1400 x 900 the count stood half above the window (uxaudit
## C2).
func _place_count() -> void:
	if _count == null or bell == null:
		return
	_count.reset_size()
	var above: float = maxf(bell.get_global_rect().position.y - get_global_rect().position.y, 0.0)
	# Its right edge at most a point past the bell's: Account stands 4 points
	# beside it, and the count stood over Account's edge (uxfixc_probe).
	_count.position = Vector2(bell.size.x - _count.size.x + 1.0 * _count_pt,
		-minf(7.0 * _count_pt, above))


func model_name() -> String:
	var text: String = _name.text.strip_edges()
	return text if not text.is_empty() else "Untitled"


## What the status line says now, for a probe.
func status_text() -> String:
	return _status.text


## Say something in the bar's status line. Public because the parts list
## and the booklet live outside the bar but have nowhere else to report.
func say(text: String) -> void:
	# An edit refused said this frame stands: the command that made it says
	# what it did after the app has taken it back (EditVerbs: "painted 1
	# part" after the copies could not follow).
	if Engine.get_process_frames() == _over_frame:
		return
	_say(text)


## [param text] said, and kept over anything else said this frame: why an
## edit was refused (Assemblies.edit_refused).
func say_over(text: String) -> void:
	_over_frame = Engine.get_process_frames()
	_say(text)


var _over_frame: int = -1


## [param text] back on the status line as it was said a moment ago, kept as
## an error's sentence is, and not said again as news (no second toast): what
## a tab taken away over it cleared (Main._give_back_tab).
func say_again(text: String) -> void:
	_say(text, false, true)


## Whether the words [signal said] last carried named the Undo key in what
## [method without_keys] took off them: a toast of them offers Undo.
var said_undo: bool = false
static var _keys: RegEx
static var _letter_key: RegEx


## [param text] as a toast or a line over the model says it: the keys it
## teaches taken off. The app's lines ended in the keys to press next
## ("copied 3 parts — Ctrl-V to paste", "tipped 2 parts over — T again,
## shift-T back"), each act a sentence of the manual over the model; the
## keys are the ? sheet's and the tooltips' (owner 12-06, step 6 of
## docs/APP_DESIGN_SYSTEM.md). What the line said in full stays the
## record ([method status_text]), for a check and a session to read.
## The tail after " — " goes where it names a key; and a later clause
## ("; Ctrl-D puts another", ", then C paints it") or a bracket of keys
## ("x-ray (Ctrl-shift-X)").
static func without_keys(text: String) -> String:
	if _keys == null:
		# The modifiers in any case ("Ctrl-Z", "alt-H"); the keys that are
		# words too only as the keys are written ("Space", not "no space").
		# A Mac's ⌘, ⌥ and ⇧ by their code points: the glyph check reads every
		# string here as words on screen, and this one is only a pattern.
		_keys = RegEx.create_from_string(
			"\\b([Cc]trl|CTRL|[Cc]md|[Aa]lt|ALT|[Ss]hift|SHIFT|Esc|Escape|Enter|Return|Space|Tab|Backspace|Option)\\b|\\bF\\d{1,2}\\b|\u2318|\u2325|\u21E7")
		# A letter alone as a key: "R turns", "then C paints it", "(X)";
		# never a clause's first word ("A copy of…") nor a number.
		_letter_key = RegEx.create_from_string(
			"[\\s(]([A-Z]([-+][A-Za-z0-9]+)?|[\\[\\]\\\\/=`])(\\s+[a-z]|\\)|$)")
	var out: String = text
	var bracket := RegEx.create_from_string("\\s*\\(([^()]*)\\)")
	for found: RegExMatch in bracket.search_all(out):
		if _keyed(" " + found.get_string(1)):
			out = out.replace(found.get_string(), "")
	var dash: int = out.find(" — ")
	if dash > 0:
		var tail: String = out.substr(dash + 3)
		if _keyed(" " + tail):
			out = out.substr(0, dash)
	for joiner: String in ["; ", ", "]:
		var parts: PackedStringArray = out.split(joiner)
		if parts.size() < 2:
			continue
		var kept := PackedStringArray([parts[0]])
		for n: int in range(1, parts.size()):
			if not _keyed(parts[n]):
				kept.append(parts[n])
		out = joiner.join(kept)
	return out.strip_edges()


static func _keyed(words: String) -> bool:
	return _keys.search(words) != null or _letter_key.search(words) != null


## The Undo key as the lines name it (Keymap.said), "" with none.
static func _undo_key() -> String:
	return Keymap.said("undo")


## A fact that is no news ("3 selected"): kept as what was said last
## ([method status_text]), and no toast. The line along the foot already
## shows how many are selected; a toast at every click said it again, its
## keys after it ("1 selected — Ctrl-C copies, X moves…").
func say_fact(text: String) -> void:
	if Engine.get_process_frames() == _over_frame:
		return
	_say(text, false)


## What is selected and the keys for it, said in the status line only: never
## a note over the model ([signal said]), where the studio's ? overlay holds
## the keys and a toast on every click was noise (ngint's name for
## [method say_fact], which its callers use).
func say_hint(text: String) -> void:
	say_fact(text)


## [param keep]: an error's sentence (trouble), kept until something else is
## said rather than cleared after a moment.
func _say(text: String, news: bool = true, keep: bool = false) -> void:
	_status.text = text
	if news:
		var shown: String = without_keys(text)
		# The keys taught for Undo ("— Ctrl-Z takes it back") are the
		# toast's own Undo instead (StudioFrame.note).
		said_undo = shown != text and not _undo_key().is_empty() and text.substr(shown.length()).contains(_undo_key())
		said.emit(shown)
	_said += 1
	var said: int = _said
	# Clear it after a moment; a status line that never resets stops
	# meaning "just now". Only if nothing has been said since: the same
	# words said again were cleared by the first saying's timer, Check
	# stability pressed twice gone a moment after the second press. A line
	# naming a file just written stays long enough to press its Show in
	# folder (StatusBar). An error's sentence half a minute, kept in the bell
	# after it (trouble).
	var timer: SceneTreeTimer = get_tree().create_timer(30.0 if keep else (20.0 if SaveTo.names(text)
		else 4.0))
	timer.timeout.connect(func() -> void:
		if _said == said and _status.text == text:
			_status.text = "")


## The words being typed into a field that edits the model kept, as leaving
## the field keeps them (its focus_exited), and the keys left with it: Ctrl+S,
## Ctrl+N, an open or Ctrl+Q pressed while typing wrote, or put another model
## in place of, the model without them (hpreview F2: the words of a booklet
## page, the booklet's texts, a motion's name). A click on Save or New ends
## the typing itself (FocusGuard); a key leaves it in the field.
func end_typing() -> void:
	if not is_inside_tree():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if not (focused is LineEdit or focused is TextEdit):
		return
	focused.release_focus()
	if is_instance_valid(focused) and focused.is_visible_in_tree():
		focused.grab_focus()


## Save under the model's name. True when it was saved.
##
## A big model's build order is worked out a slice at a time, the status
## bar counting it with Cancel (ModelStore.save_as_paced): worked out in
## one go it held a browser for seconds on Orthanc, which is what "Save,
## then start new" froze on (2026-10-13).
## [param replace]: the person chose already, in Save as's question, to
## replace the saved model of the name (NameQuestion's Replace it): saved
## over it as ask_name_taken's Replace saves, without asking again.
func _on_save(press: int = -1, replace: bool = false) -> bool:
	if store == null:
		return false
	end_typing()
	# The model the press was made on, its store and its file on the computer
	# taken before any wait: a tab pressed while the save asks or writes shows
	# another model, and the bar's own fields follow that one (DocRebind). Read
	# after the wait, the castle's Save went to the model shown and was dropped
	# as "another model was opened" (editrev5 F5).
	var s: ModelStore = store
	var known: FileBinding = disk
	# Nothing of the person's on the plate, whose baseplate is not theirs:
	# said, and no name asked. Counting the baseplate, it asked a name and
	# kept an empty "Tiny house" without a word (uxaudit7 #2).
	if not s.has_parts() and s.reference.is_empty():
		_say(NOTHING_TO_SAVE)
		return false
	# The model the press was made on ([param press], or now): one opened or
	# begun while the save asks or writes is never written under this one's
	# name (ModelStore.model_now, wholereview2 F1).
	var model: int = s.model_now() if press < 0 else press
	var name: String = model_name()
	# The person's Save, never the studio's keeping (KeepByName), which asks
	# nothing. A Studio .io or an LDD .lxf the model opened from is saved as
	# LDraw beside it, never written over (_save_beside); on the desktop a
	# model in no file of the person's is saved where they say (_save_where).
	if not s.keeping_by_name and known != null \
			and not known.path.get_extension().to_lower() in WRITES_BACK:
		return await _save_beside(known.path, model)
	if not s.keeping_by_name and known == null and asks_where():
		return await _save_where(model)
	# A model nobody has named is asked what to call it first.
	if name == ModelStore.UNTITLED and known == null:
		name = await ask_name()
		if name.is_empty():
			_say("Not saved")
			return false
		if s.model_now() != model:
			_say(ModelStore.ANOTHER_OPENED)
			return false
		_call_model(s, name)
	var saved: bool = false
	var over: bool = replace
	# Saved to the person's file alone: a saved model of the app's that is not
	# this one has its name (below).
	var apart: bool = false
	while true:
		if s.model_now() != model:
			_say(ModelStore.ANOTHER_OPENED)
			return false
		# The model's own file while the name is its own (ModelStore.save_target):
		# opened from stall.ldr and called "Market Stall", Save writes stall.ldr.
		var to: String = s.save_target(name)
		if not s.says_writing():
			saved = s.save_as(name, over, to)
		elif _saving != null:
			return false
		else:
			_saving = Working.begin("Saving “%s”…" % name, 0, true)
			await _saving.shown()
			saved = await s.save_as_paced(name, _saving, over, model, to)
			var stopped: bool = _saving.cancelled
			_saving.end()
			_saving = null
			# Stopped by another model put on the baseplate, not by Cancel.
			if s.model_now() != model:
				_say(ModelStore.ANOTHER_OPENED)
				return false
			if stopped:
				_say("Stopped saving “%s”; nothing was written" % name)
				return false
		# A saved model that is not this one has the name: asked for one of its
		# own, or whether to replace that model, never written over unasked
		# (ModelStore._saved_over_another).
		if saved or s.taken.is_empty() or over:
			break
		# Bound to the person's file under its name: that file is what Save
		# writes, and the app's saved model of the name, another's (the same
		# file opened in an earlier run, saved then), is left as it is with no
		# question. Asked, a reopened Red car.ldr's every Save asked for
		# another name, and the file went unwritten under one.
		if known != null and file_title(known.path) == name:
			apart = true
			break
		var answer: Array = await ask_name_taken(s.taken)
		if str(answer[0]).is_empty():
			_say("Not saved: “%s” is a saved model already" % s.taken)
			return false
		# The name chosen is this model's: never given to one opened while
		# the dialog was up (pubbind), whose title and changed mark it set.
		if s.model_now() != model:
			_say(ModelStore.ANOTHER_OPENED)
			return false
		over = bool(answer[1])
		name = str(answer[0])
		_call_model(s, name)
	if not saved and not apart:
		_say(s.refused if not s.refused.is_empty() else "Could not save that name")
	elif known != null and file_title(known.path) == name:
		# Written only while it holds what the person chose in the save dialog,
		# or what this model wrote there since (ModelStore._export_text,
		# gaterev G3, bindrev F1).
		s.refused = ""
		# Unedited since it was opened from this very file: it holds the model,
		# and is left byte for byte (ModelStore.unedited_from). Else written
		# headed by its own first line, its description, never the file's name
		# the model is called by (ModelStore.heading_for).
		if s.unedited_from(known.path, known) \
				or await s.export_paced(known.path, s.heading_for(name), model, known):
			SaveTo.wrote(known.path)
			if apart:
				s.saved_to_file(known.path, name)
				saved = true
			# The window's tabs kept again (Main._keep_tabs), the file known as
			# written now: kept as it was read, a start after a crash found
			# it "changed on this computer" and refused the next Save.
			if s == store:
				model_named.emit(name)
			_say("%s — wrote %s" % [_saved_words(name, s), SaveTo.said(known.path)])
		elif s.model_now() != model:
			_say(("Not saved: did not write %s: another model was opened" % known.path) if apart
				else "Saved “%s” here, but did not write %s: another model was opened" % [name, known.path])
			return false
		else:
			var why: String = s.refused if not s.refused.is_empty() else "could not write %s" % known.path
			_say(("Not saved: %s" % why) if apart else "Saved “%s” here, but %s" % [name, why])
			return false
	elif saved and known != null and not s.keeping_by_name:
		# Bound to the person's file under another name now (a name typed in
		# the field: a save as; or the model renamed on another computer):
		# saved under the name, and their file left as it was, said so. After a
		# rename elsewhere their Saves stopped reaching castle.ldr with no word
		# (cloudrev case_person).
		_say("%s — %s" % [_saved_words(name, s), tr("%s is left as it was: the model is called “%s” now")
			% [SaveTo.said(known.path), name]])
	# Kept: a quiet chime (FeelEvents), the person's own Save, never the
	# autosave, nor the studio's own keeping (keep_by_name).
	if saved and not s.keeping_by_name:
		FeelEvents.fire(FeelEvents.SAVE, {"name": name})
	return saved


## The model on the bar, nobody's named yet, kept as Save keeps it under
## [param name] (KeepByName, loop1): named in the field as a name typed there
## names it, then the same Save, with no question, no chime, and the page
## told it was the studio's keeping (ModelStore.KEPT_JS). True when it was
## saved. Never over a saved model: [param name] is one nobody has.
func keep_by_name(name: String, was: String = ModelStore.UNTITLED) -> bool:
	if store == null or store.has_own_file() or model_name() != was:
		return false
	# A name being typed in the field (emptied, and thought about) is the
	# person's to give: never typed over.
	if _name.has_focus():
		return false
	var s: ModelStore = store
	var model: int = s.model_now()
	# The name given as the studio's own keeping too: no change of the model
	# (ModelStore.touch), so nothing drawn of it meanwhile stops.
	s.keeping_by_name = true
	_call_model(s, name)
	var saved: bool = await _on_save(model)
	s.keeping_by_name = false
	return saved


## The person's own Save of the model on the bar under [param name], with no
## question: the guided house's Save on its card (FirstBuild._save_it), its
## name one no saved model has (KeepByName.free_name). A chime and a Save,
## as Save's own press.
func save_named(name: String) -> bool:
	if store == null:
		return false
	var s: ModelStore = store
	if not s.has_own_file() and model_name() != name:
		_call_model(s, name)
	return await _on_save(s.model_now())


## The model on the bar saved again under its own name by the studio's
## keeping (KeepByName): what changed since it kept it, kept too.
func keep_again() -> bool:
	if store == null or not store.has_own_file():
		return false
	var s: ModelStore = store
	s.keeping_by_name = true
	var saved: bool = await _on_save(s.model_now())
	s.keeping_by_name = false
	return saved


## [param s]'s model called [param name], as a name typed in the field calls
## it: through the field while it is the model shown, else by its store alone,
## the field being another model's since a tab was pressed (editrev5 F5).
func _call_model(s: ModelStore, name: String) -> void:
	if s == store:
		_name.text = name
		_name.text_changed.emit(name)
		return
	s.title = name.strip_edges() if not name.strip_edges().is_empty() else ModelStore.UNTITLED
	if not s.has_own_file():
		s.named_unsaved = true
	s.touch()


## The name a model nobody has named is saved under, asked as Save as asks
## (Shell); "" when the person cancels. Never one a saved model has: Save
## would write over that model with this one.
func ask_name() -> String:
	if _asking_name:
		return ""
	_asking_name = true
	# Any saved model's name is refused under the field as it is typed
	# (NameQuestion): Save would write over that model with this one.
	_ask_name = NameQuestion.for_saved_models("")
	# The person is the one working now (Working.attend): no "Saving…" bar
	# under the question, and the time they take is not the save's.
	Working.asking += 1
	Working.asked += 1
	var called: String = await _ask_name.ask(self, tr("Save"), tr(NAME_ASK), "", tr("Save"))
	Working.asking -= 1
	_ask_name = null
	_asking_name = false
	return called


## Save refused because a saved model that is not this one is called
## [param name] (ModelStore.taken): asked for a name of this one's own, the
## next free one offered, or to replace that model with it. [name, replace]:
## the name to save under and whether it replaces the model of that name;
## ["", false] when the person cancels. As ask_name asks, so a name a saved
## model has is refused there too: replacing that one is the danger answer,
## live while the field holds its name.
func ask_name_taken(name: String) -> Array:
	if _asking_name:
		return ["", false]
	_asking_name = true
	_ask_name = NameQuestion.for_saved_models(store.known_path() if store != null else "", tr(REPLACE_WORDS))
	# Only the model the save was refused over, as before, one press away
	# whatever the field holds: never another saved model typed into it.
	_ask_name.replacing = name
	Working.asking += 1
	Working.asked += 1
	var called: String = await _ask_name.ask(self, tr("Save"), tr(TAKEN_ASK) % name,
		store.unused_name(name) if store != null else "", tr("Save"))
	Working.asking -= 1
	var replaced: bool = _ask_name.replaced
	_ask_name = null
	_asking_name = false
	if replaced:
		return [name, true]
	return [called, false]


## The save going, while it works out the build order.
var _saving: Working.Job = null
## How many of the bar's opens are under way, from their call to their
## landing (open_with_progress, open_text_with_progress, open_version,
## reopen, a file's import): while any is, a tab pressed waits for it to land
## and be followed ([signal opened]), so what follows an open (its floor, its
## view, Simple's framing) is never done to another model (Main.show_tab).
var opening: int = 0
## The file each of the bar's opens of a file is opening, by the store it
## opens into, from the call to the landing ([method open_with_progress]): a
## tab opening a model holds it as one that has it open does (Main
## ._view_holding).
var _opening_files: Dictionary = {}
## With document tabs on (Main sets it): the tab that holds the saved model at
## a path (the path given), or is opening it, shown instead of opening it a
## second time; true when there was one (Main._show_open).
var show_open: Callable = Callable()
## The longest a tab waits for an open to land, ms: past it the tab is shown
## all the same (an open that never answers holds no tab for good).
const LANDING_WAIT_MS := 60000


## Whether the model shown is being opened: by the bar, or laid over frames
## by an open of any other way in (ModelStore.laying).
func is_opening() -> bool:
	return opening > 0 or (store != null and store.laying)


## Once the model shown is not being opened ([method is_opening]), or after
## [constant LANDING_WAIT_MS]; at once when it is not.
func until_landed() -> void:
	var since: int = Time.get_ticks_msec()
	while is_opening() and is_inside_tree() and Time.get_ticks_msec() - since < LANDING_WAIT_MS:
		await get_tree().process_frame


## The file an open of the bar's is opening into [param into], "" for none.
func opening_file(into: ModelStore) -> String:
	return str(_opening_files.get(into, ""))


## A person's open of the saved model at [param path] (File › Open, Open
## recent, Welcome back's Continue): true when a tab has it already and was
## shown ([member show_open]), so it is not opened a second time.
func shown_if_open(path: String) -> bool:
	return show_open.is_valid() and bool(show_open.call(path))
## The file on the computer that Save as wrote on the desktop, which each
## Save writes again while the model keeps the file's name: null for none.
## Known by its bytes ([FileBinding]): as they were when the person chose it in
## the save dialog, which asked about them, then as this model last wrote
## them. Each Save writes it only while it holds those. Opening or beginning
## another model lets it go; an undo of that puts it back as it was known
## (Main._put_identity).
var disk: FileBinding = null
## [member disk]'s path, "" for none. Given a path alone, nothing is known of
## what the file holds: Save writes it only where no file is.
var on_disk: String:
	get:
		return disk.path if disk != null else ""
	set(value):
		disk = FileBinding.unread_at(value) if not value.is_empty() else null


## [member disk] as plain values, for an undo step (FileBinding.said); null for none.
func disk_said() -> Variant:
	return disk.said() if disk != null else null


## File › Save as on the desktop: the model named after the file the person
## chose in the platform's Save dialog (SaveTo), saved here under that name
## as Save does (Open, Versions), and written to the file. True when both
## were.
## [param model]: the model the press was made on (ModelStore.model_now),
## before the dialog; one opened since is not saved nor written.
func save_to_file(path: String, model: int = -1) -> bool:
	if model >= 0 and store != null and store.model_now() != model:
		_say(ModelStore.ANOTHER_OPENED)
		return false
	if store == null:
		return false
	# This model's store and the file it is bound to, taken before the save's
	# waits: a tab pressed meanwhile shows another (editrev5 F5).
	var s: ModelStore = store
	var mine: int = s.model_now()
	var called: String = path.get_file().get_basename()
	# Known as it is now: the dialog asked the person about what is there, and
	# that is what they chose to replace.
	disk = FileBinding.read(path)
	var bound: FileBinding = disk
	_name.text = called
	_name.text_changed.emit(called)
	if not await _on_save(mine):
		return false
	SaveTo.kept_model_in(path)
	if s.title == called.strip_edges():
		return true
	# A saved model that is not this one had the file's name, and the person
	# gave this one another (ask_name_taken): the file they chose is written
	# all the same, as it is named; Save writes it again only while the model
	# keeps the file's name.
	var name: String = s.title
	if await s.export_paced(path, name, mine, bound):
		SaveTo.wrote(path)
		_say("Saved “%s” — wrote %s" % [name, SaveTo.said(path)])
		return true
	_say("Saved “%s” here, but %s %s" % [name, "did not write" if s.model_now() != mine
		else "could not write", path + (": another model was opened" if s.model_now() != mine else "")])
	return false


## Whether the person's Save of a model in no file on their computer asks where
## ([method _save_where]): on the desktop, as every desktop editor's first
## Save does; never on the web, which keeps models in the browser and the
## account. A probe's run (--script) asks the name as the web does unless it
## sets [member where_asked]: 1 to see the dialog, 0 never.
static func asks_where() -> bool:
	if where_asked >= 0:
		return where_asked == 1 and not OS.has_feature("web")
	return SaveTo.asks() and not OS.get_cmdline_args().has("--script")


## -1: [method asks_where] as the run is; 1 or 0 a probe's choice.
static var where_asked: int = -1


## The desktop's Save of a model in no file of the person's: asked where in
## the system's Save dialog, as File › Save as asks, in the folder the last
## model went to or Documents/Brickworks (SaveTo.models_folder), and bound to
## the file chosen from then on (save_to_file). Until desktopwalk 4 it asked
## only a name and wrote the model into
## ~/.local/share/godot/app_userdata/Brickworks/models, a hidden folder named
## after the engine, which Files, a backup or an attachment never shows.
func _save_where(model: int) -> bool:
	var path: String = await SaveTo.ask(SubmodelFile.named(model_name(), ldraw_extension()), "",
		tr("Save"), PackedStringArray(), SaveTo.models_folder())
	if path.is_empty():
		_say(tr("Not saved"))
		return false
	return await save_to_file(path, model)


## A model opened from a Studio .io or an LDD .lxf ([param path]): saved as
## LDraw, which keeps the model and its steps, in a file the person chooses,
## the Save dialog opening beside that one. Never written over it: Brickworks
## does not write LDD's files, and a Studio file written again would lose
## what only Studio keeps in it (its instruction pages). Asked, the person
## sees where it goes; File › Export writes a Studio file when one is wanted.
## Bound to the LDraw file from then on (save_to_file).
func _save_beside(path: String, model: int) -> bool:
	_say(tr("“%s” is left as it is: Brickworks saves this model as LDraw") % path.get_file())
	var to: String = await SaveTo.ask(SubmodelFile.named(model_name(), ldraw_extension()), "",
		tr("Save as LDraw"), PackedStringArray(), path.get_base_dir())
	if to.is_empty():
		_say(tr("Not saved"))
		return false
	return await save_to_file(to, model)


## "Save, then start new": the new model only once the save has been made, and
## only for the model it was asked about ([param asked], _answer_new).
func _save_then_new(asked: int = -1) -> void:
	if not _still_asked(asked):
		return
	if await _on_save(asked) and _still_asked(asked):
		await _start_new()


## "Saved" once it is: on the web a save is in the browser's storage only
## some seconds after it is written (ModelStore.stored), and saying so
## sooner told a person their work was safe while closing the tab lost it.
func _say_when_stored(name: String, path: String) -> void:
	# A joint of a motion whose part is gone, written as it was.
	var gone: String = " — " + store.motions_gone_words if not store.motions_gone_words.is_empty() else ""
	var said: String = _saved_words(name, store) + gone
	if ModelStore.stored(path):
		_say(said)
		return
	_status.text = "Saving “%s” in this browser…" % name
	for _n: int in 240:
		await get_tree().create_timer(0.5).timeout
		if ModelStore.stored(path):
			break
	_say(said if ModelStore.stored(path)
		else "“%s” is not in this browser's storage yet — keep this tab open" % name)


## What a save of [param s]'s model called [param name] says it did:
## "Saved “Castle”", or, its file deleted elsewhere before it
## ([member ModelStore.made_again]), that this Save made it again, for the
## account and every computer signed in to it: a Ctrl+S out of habit brought
## a model deleted on another computer back with no word (deskwalk026 F1).
func _saved_words(name: String, s: ModelStore) -> String:
	if s != null and s.made_again:
		return tr("Made “%s” again: it was deleted or renamed elsewhere") % name
	return "Saved “%s”" % name


func _on_open() -> void:
	if store == null:
		return
	# Saved models first, then the ones that ship with the app. Their own
	# work belongs at the top; the examples are there so the menu has
	# something in it the first time, when the honest answer to "open
	# what?" used to be "nothing saved yet".
	_entries = store.list_saved()
	var examples: Array[ModelStore.Entry] = store.list_examples()
	_saves.clear()
	# Exporting an .ldr and then having nowhere to put it back was the
	# shape of this before: the app could write the format it reads and
	# could not read the format it writes.
	# "From a file", not "on this computer": on a phone or a tablet, where
	# it opens the device's own files, that was wrong (ux12, the walk at 390).
	# Short, what each holds said in its tooltip: at their length the menu
	# stood 411 wide on a 390 phone (uxaudit2, J5).
	_saves.add_item("From a file…", IMPORT)
	_saves.set_item_tooltip(_saves.item_count - 1, "LDraw, Studio .io or LDD .lxf")
	_saves.add_item("From the library…", LIBRARY)
	_saves.set_item_tooltip(_saves.item_count - 1, "Real sets and the gallery's models")
	# With the other commands, above the saves. Under them, forty saves put
	# it below the window's foot, out of sight until the menu was scrolled,
	# and no tap on a phone found it (fling272b, 2026-10-26).
	if not _entries.is_empty():
		_saves.add_item("Rename or delete saved models…", MANAGE)
	_saves.add_separator()
	if _entries.is_empty() and examples.is_empty():
		_saves.add_item("nothing saved yet")
		_saves.set_item_disabled(_saves.item_count - 1, true)
	else:
		for n: int in _entries.size():
			_saves.add_item(_entries[n].describe(), n)
		if not examples.is_empty():
			if not _entries.is_empty():
				_saves.add_separator("Examples")
			else:
				_saves.add_separator("Try one of these")
			for example: ModelStore.Entry in examples:
				_saves.add_item(example.describe(), _entries.size())
				_entries.append(example)
	# A dialog of the models as cards, in one place at every size, one Escape
	# closing it (uxaudit3 #5: the menu of words opened beside the pointer,
	# and one Escape left it up). The menu above stays the list's ids.
	if open_dialog.is_valid():
		open_dialog.call(_entries, _entries.any(func(entry: ModelStore.Entry) -> bool: return not entry.example),
			_on_pick)
		return
	# Beside the pointer, at whatever size a phone gives it.
	TouchSizing.popup_beside(_saves, get_global_mouse_position(), false)


func _on_pick(id: int) -> void:
	if id == IMPORT:
		_import()
		return
	if id == LIBRARY:
		library_wanted.emit()
		return
	if id == MANAGE:
		saved_models_wanted.emit()
		return
	if id < 0 or id >= _entries.size():
		return
	var entry: ModelStore.Entry = _entries[id]
	# Open in a tab already: that tab, never a second.
	if shown_if_open(entry.path):
		return
	# The person's open, of the model open as they chose it: its question
	# and its save are waits (open_with_progress carries from its start).
	var by: Builder.Intent = Builder.carry()
	if not await ask_to_replace("“%s”" % entry.name, by, true, entry.path):
		return
	var landed: Variant = await Builder.on_wait(by, open_with_progress.bind(entry.path))
	var placed: int = landed if landed is int else -1
	if placed >= 0:
		# A saved model is called as Open lists it, its file's name, which is
		# the account's: "Harbour boat", headed "0 Boat", opened as Boat.
		if not entry.example and entry.path.begins_with(ModelStore.SAVE_DIR):
			store.named_as_saved(entry.path, entry.path.get_file().get_basename(), placed)
		opened.emit(placed)
		offer_moved(not entry.example, entry.path)


## Open a saved model or an example, the status bar saying so first
## (Working) and drawn before the open. How many parts landed, 0 for a model
## of none; -1 when it did not open, said in the status bar, the model on
## the baseplate as it was.
##
## A big model is laid a slice at a time, counted on the bar, with nothing
## of it drawn until it is all down (ModelStore._open_into): drawn as it went
## down, in a browser drawing in software, Orthanc took 16 s, and 8.8 s with
## slices of a tenth of a second, against 3.7 s in one frame (2026-10-13).
func open_with_progress(path: String) -> int:
	# Whoever opens (the person's Open, a session's open_model), carried past
	# the bar's frame to the open (Builder.carry, ModelStore._open_into).
	var by: Builder.Intent = Builder.carry()
	# The store it opens into, taken before the bar's wait: read after it, a
	# tab pressed in the wait sent the castle's open to the model shown, and
	# only the wrong-document check stopped it (editrev5 F5). And counted as
	# under way, so that a tab pressed meanwhile waits for it (Main.show_tab).
	var s: ModelStore = store
	opening += 1
	_opening_files[s] = path
	var job: Working.Job = Working.begin("Opening %s…" % path.get_file())
	await job.shown()
	var opened: Variant = await Builder.on_wait(by, s.open_fetched.bind(path, job))
	opening -= 1
	_opening_files.erase(s)
	if opened == null:
		s.not_opened = ModelDocument.last_refusal
	var placed: int = opened if opened is int else 0
	job.end()
	if not s.not_opened.is_empty():
		trouble("open_saved", not_opened_words(path, s.not_opened), tr("Open another"), _on_open)
		return -1
	# What it could not show, said as a file's open says it.
	if not unshown_words(s).is_empty():
		_say("Opened %s%s" % [s.title, unshown_words(s)])
	return placed


## After a person's open (File, Open; a file; Recent; the library): the parts
## its file names by a moved or alias number, or has no file for, offered to
## them (moved_found: Shell's bar over the model, and the list for a part with
## no file), when it has any. Not a session's open, Together's or an undo's,
## which say it their own way or not at all.
##
## The renumbered ones only in the person's [param own] file, named by [param
## of] (its path or file name; the model's title when not given), and once
## (MovedOffer). An official set from the library or an example opens as it
## is: drawn right already, it is not theirs to renumber, and the strip over
## a set just opened was in the way of every fan who opened one (ux12). So
## does another program's file, a Studio .io or an LDD .lxf (MovedOffer
## .is_ldraw): "5 parts have new numbers in the LDraw library" stood over a
## friend's Studio file through every step of ux13's walk (p6), LDraw's
## history said of a file that is not LDraw's, which Studio opens unasked.
func offer_moved(own: bool = true, of: String = "") -> void:
	if store != null and store.not_opened.is_empty() and not store.moved.is_empty():
		moved_found.emit(own and MovedOffer.is_ldraw(of), of if not of.is_empty() else store.title)


## Missing and moved parts' Update all and Replace checked, and open_model
## replace_moved: [param numbers] written as the parts they point to in every
## sub-model (ModelStore.replace_moved), one step to undo, and the status bar
## saying so. The words said, or why not; "" when there is no model.
func replace_moved(numbers: Array) -> String:
	if store == null:
		return ""
	var done: Dictionary = store.replace_moved(numbers)
	if not str(done["error"]).is_empty():
		_say("Could not replace them: %s" % done["error"])
		return "Could not replace them: %s." % done["error"]
	var said: String = Keymap.filled("%s — {undo|puts them back}") % done["words"]
	_say(said)
	return said


## The biggest file [method open_text_with_progress] reads and opens in one
## frame: a set of a few hundred parts, read in milliseconds.
const OPENED_AT_ONCE_MOST := 32 * 1024


## A model's text opened and called [param name], said first as
## [method open_with_progress] says it: open_text_fetched's answer, with
## "placed" 0 when it could not be read. Called that whatever the file calls
## itself: a set's file from the library calls its model "main"
## (ModelLibrary).
##
## Read on a worker first, and its flexible parts built on workers, the bar
## saying so: the library's biggest file, 8466-1 at 36 MB, took 2.1 s of a
## desktop's frame to read and 2.6 s more to build its 29 hoses, and a
## browser drawing in software is several times slower. Then laid out a
## slice at a time (ModelStore._open_into), the bar counting it.
##
## A file under [constant OPENED_AT_ONCE_MOST] is read and opened in the
## frame it came in, its bar never waited on to be drawn: a set's 8 KB file
## from its page waited eight frames for "Reading" and "Opening" to show (each
## up to three, as the parts bin's pictures held the drawing), and its read
## a frame more on a worker, each frame under the studio's first ones in a
## browser drawing in software a quarter to one and a half seconds, for a
## read of milliseconds (setopen, 2026-11-23).
func open_text_with_progress(text: String, name: String) -> Dictionary:
	# Whoever opens, carried from here past the read on a worker to the open
	# (ModelStore.open_text_fetched), as open_with_progress carries it: taken
	# after the read, it opened over a model a session had opened and changed
	# meanwhile (editrev4 F2). A caller that waits first carries from its own
	# start and enters with Builder.on_wait.
	var by: Builder.Intent = Builder.carry()
	# The store it opens into, taken before any wait, and the open counted as
	# under way (open_with_progress, editrev5 F5).
	var s: ModelStore = store
	opening += 1
	var at_once: bool = text.length() < OPENED_AT_ONCE_MOST
	var job: Working.Job = Working.begin("Reading %s (%s)…" % [name, ModelLibrary.size_words(text.length())])
	var parsed: LdrModel = null
	if at_once:
		parsed = LdrModel.parse(text, name)
	else:
		await job.shown()
		parsed = await read_off_frame(text, name)
	if parsed != null:
		s.ask_geometry(parsed)
	if parsed != null and not parsed.generated.is_empty():
		job.say("Building the flexible parts of %s…" % name)
		await CustomParts.warm_skins(s.library, parsed)
	job.end()
	job = Working.begin("Opening %s…" % name)
	if not at_once:
		await job.shown()
	var result: Dictionary = await s.open_text_fetched(by, text, name, parsed, job)
	opening -= 1
	job.end()
	if not str(result["error"]).is_empty():
		result["placed"] = 0
		return result
	if s.title != name:
		s.title = name
		# The field is the model shown's: another's once a tab was pressed.
		if s == store:
			_name.text = name
			model_named.emit(name)
		s.touch()
	return result


## What [method open_text_with_progress] entered with Builder.on_wait answered:
## its answer, or, refused because the model it was asked over is no longer
## open (null), the same answer saying so, nothing opened.
static func refused_open(answer: Variant) -> Dictionary:
	if answer is Dictionary:
		return answer
	return {"placed": 0, "missing": 0, "waiting": 0, "error": ModelDocument.last_refusal}


## [param text] read as LDraw on a worker, the frames going on meanwhile:
## LdrModel.parse touches nothing but what it makes. Ahead of the pool's
## background work (high priority): somebody is waiting for the model, and
## the web's pool runs the rest on one thread, where an 8 KB set waited
## seconds behind the parts' reading as the app started (sethub, 2026-11-23).
static func read_off_frame(text: String, name: String) -> LdrModel:
	var out: Array = [null]
	var task: int = WorkerTasks.add(func() -> void: out[0] = LdrModel.parse(text, name),
		true, "read a model")
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerTasks.collect(task)
	return out[0]


## What an open left out or is still waiting for, as File, Open from a file
## says it: " — 3 not in the library, left out (3001pr1, …)", and why a part
## the file carries could not be drawn; "" for nothing.
## Parts still on their way are put down as each arrives: [param again]
## says so as the file picker always has, asking for the file again; the
## library's open says nothing of them.
static func left_out_words(result: Dictionary, again: bool = true) -> String:
	var note: String = ""
	if int(result.get("missing", 0)) > 0:
		# Named, as an LDD model's are: a Studio model can use a part
		# Studio made, which nothing else has.
		# Kept in the file when it is someone else's (SourceFile): a save
		# writes them back. A flexible part is named once, by the sub-model
		# it is, not by the pieces it is drawn with.
		var missing: Dictionary = result.get("unshown", result.get("missing_ids", {}))
		var count: int = 0
		for id: String in missing:
			count += int(missing[id])
		note += (" — %d not shown, kept in the file (%s)" if bool(result.get("kept"))
			else " — %d not in the library, left out (%s)") % [count,
			ModelStore.named_counts(missing)]
		# And why, for a part the file carries: a Studio file's own part
		# drawn from an LDraw part that could not be fetched, offline.
		var unbuilt: Dictionary = result.get("unbuilt", {})
		if not unbuilt.is_empty():
			note += " — " + ModelStore.unbuilt_words(unbuilt)
	# A part whose geometry could not be fetched as it opened: held as one on
	# its way is, so kept in the file (ModelStore.lost).
	var lost: Dictionary = result.get("lost", {})
	if not lost.is_empty():
		var count: int = 0
		for id: String in lost:
			count += int(lost[id])
		note += " — %d could not be loaded, kept in the file (%s)" % [count,
			ModelStore.named_counts(lost)]
	if again and int(result.get("waiting", 0)) > 0:
		note += " — %d are still arriving, open it again in a moment" % int(result["waiting"])
	# Light lines this could not read, kept in the file (SceneLights.of_model).
	if not str(result.get("lights_unread", "")).is_empty():
		note += " — " + str(result["lights_unread"])
	# And motion lines (Motions.unread_words), kept in it the same way.
	if not str(result.get("motions_unread", "")).is_empty():
		note += " — " + str(result["motions_unread"])
	# And view lines (SavedViews.unread_words): up to metalines one a later
	# build wrote went at the next save, unsaid.
	if not str(result.get("views_unread", "")).is_empty():
		note += " — " + str(result["views_unread"])
	# And a program for its motors this build cannot run (ProgramLine.unread_words).
	if not str(result.get("program_unread", "")).is_empty():
		note += " — " + str(result["program_unread"])
	return note


## What the open just made left off the baseplate (ModelStore.unshown), the
## light lines it could not read, as [method left_out_words] says a file's,
## and what of its booklet no step shows ([method looks_words]); "" for
## nothing. Kept in the file either way: the app's own writes them back
## (ModelStore._absent), someone else's carries them (SourceFile).
static func unshown_words(store: ModelStore) -> String:
	if not store.not_opened.is_empty():
		return ""
	return left_out_words({"missing": store.unshown.size(), "unshown": store.unshown,
		"kept": true, "lost": store.lost, "lights_unread": store.lights_unread_words,
		"motions_unread": store.motions_unread_words,
		"views_unread": store.views_unread_words,
		"program_unread": store.program_unread_words}, false) + looks_words(store)


## What of the booklet as its designer set it the model just opened shows on
## no step now, kept in the file (BookletLooks.unmatched_words): said where
## an open says what it left out. A pull whose parts had gone into a
## sub-model was dropped from sight without a word (pullkept).
static func looks_words(store: ModelStore) -> String:
	return BookletLooks.unmatched_words(store.world, store.library, store.scenery)


## Who made a model and on what terms, in a line: "LDraw model by Roland
## Dahl, CCAL 2.0" (ModelStore.credit); "" for the person's own.
static func credit_words(credit: Dictionary) -> String:
	if credit.is_empty():
		return ""
	var from: String = str(credit.get("from", ""))
	var by: String = str(credit.get("by", ""))
	var said: String = ("LDraw model" if from == ModelLibrary.FROM else "Model") \
		+ (" by %s" % by if not by.is_empty() else "")
	if not str(credit.get("licence", "")).is_empty():
		said += ", " + str(credit["licence"])
	return said


## A save of a model kept as a version (File, Versions…; open_model over
## MCP), opened in place of what is on the baseplate as Open opens a model,
## under the name it is a save of: [param name], or the model on the
## baseplate's. How many parts landed: -1 when it could not be read, said,
## and then nothing on the baseplate has changed.
func open_version(version: ModelVersions.Version, name: String = "") -> int:
	if name.is_empty():
		name = store.title
	# Whoever opens it, carried past the bar's frame (ModelStore.open_version).
	var by: Builder.Intent = Builder.carry()
	# Its store taken before the wait, the open counted as under way
	# (open_with_progress, editrev5 F5).
	var s: ModelStore = store
	opening += 1
	var job: Working.Job = Working.begin("Opening “%s” as saved %s…" % [name, version.when()])
	await job.shown()
	var landed: Variant = await Builder.on_wait(by, s.open_version.bind(version.path, name, job))
	opening -= 1
	if landed == null:
		s.not_opened = ModelDocument.last_refusal
	var placed: int = landed if landed is int else 0
	job.end()
	if not s.not_opened.is_empty():
		_say("Could not open “%s” as saved %s: %s" % [name, version.when(), s.not_opened])
		return -1
	opened.emit(placed)
	_say("Opened “%s” as saved %s, %d parts — Save makes it the newest save"
		% [name, version.when(), version.parts])
	return placed


# -- a model into this one ------------------------------------------------------

## Puts parts whole in the person's hand, to put down by a click
## (EditVerbs.hold, which Shell sets): (parts, what) -> how many.
var hold_parts: Callable = Callable()
## File, Import, Into this model…'s list, and the saves and examples it lists.
var _into: PopupMenu
var _into_entries: Array[ModelStore.Entry] = []
var _into_picker: ModelFilePicker


## File, Import, Into this model…: the person's saved models and the
## examples, listed as Open lists them, with a file from this computer and
## the library; the one chosen comes in hand as one sub-assembly with its
## own steps, put down by a click and taken out by one undo
## (ModelStore.held_from). Two actions, as LeoCAD's Files category takes:
## here it was open, select all, copy, switch, paste (APP_UX4, intomodel).
func into_model() -> void:
	if store == null:
		return
	if _into == null:
		_into = PopupMenu.new()
		_into.id_pressed.connect(_on_into)
		add_child(_into)
	_into_entries = store.list_saved()
	var examples: Array[ModelStore.Entry] = store.list_examples()
	_into.clear()
	_into.add_item("From a file…", IMPORT)
	_into.set_item_tooltip(_into.item_count - 1, "LDraw, Studio .io or LDD .lxf")
	_into.add_item("From the library…", LIBRARY)
	_into.set_item_tooltip(_into.item_count - 1, "Real sets and the gallery's models")
	_into.add_separator("Put in this model, then click where it goes")
	for n: int in _into_entries.size():
		_into.add_item(_into_entries[n].describe(), n)
	if not examples.is_empty():
		_into.add_separator("Examples")
		for example: ModelStore.Entry in examples:
			_into.add_item(example.describe(), _into_entries.size())
			_into_entries.append(example)
	_into.reset_size()
	_into.position = Vector2i(get_global_mouse_position()) + Vector2i(0, 8)
	_into.popup()


func _on_into(id: int) -> void:
	if id == IMPORT:
		_into_file()
		return
	if id == LIBRARY:
		library_wanted.emit()
		return
	if id < 0 or id >= _into_entries.size():
		return
	var entry: ModelStore.Entry = _into_entries[id]
	var text: String = store._file_text(entry.path)
	if text.is_empty():
		_say("Could not read “%s”: %s" % [entry.name, store.not_opened])
		return
	await hold_text(text, entry.path.get_file(), entry.name)


## A file from this computer into this model. Asked in the click itself, as
## [method _import] is, or a browser opens no picker.
func _into_file() -> void:
	if _into_picker == null:
		_into_picker = ModelFilePicker.new()
		_into_picker.library = store.library
		add_child(_into_picker)
		_into_picker.picked.connect(func(text: String, file_name: String) -> void:
			await hold_text(text, file_name))
		_into_picker.failed.connect(func(why: String) -> void:
			var words: String = not_opened_words(_into_picker.last_name, why)
			if not words.is_empty():
				trouble("into_file", words, tr("Choose another file"), _into_file))
	_into_picker.ask()


## [param text], a model's file, in the person's hand whole, as one
## sub-assembly named [param called] (else as the file calls it), its
## author's steps kept, to put down by a click (ModelStore.held_from).
## [param credited] ({by, licence, page}) says whose it is where its file
## does not, kept in its sub-model's header and said with it. How many
## parts are in hand.
func hold_text(text: String, file_name: String, called: String = "",
		credited: Dictionary = {}) -> int:
	# The model it goes into, taken before the read's waits: the hand it is
	# put in is the model shown's, so with another shown by then it is not
	# put in any (editrev5 F5).
	var s: ModelStore = store
	var job: Working.Job = Working.begin("Reading %s…" % (called if not called.is_empty()
		else file_name.get_file()))
	await job.shown()
	var held: Dictionary = await s.held_from(text, file_name, job, called, credited)
	job.end()
	if not str(held["error"]).is_empty():
		_say("Could not put it in this model: %s" % held["error"])
		return 0
	if s != store:
		_say("Not brought in: another model was shown")
		return 0
	var count: int = int(hold_parts.call(held["items"], str(held["name"]))) \
		if hold_parts.is_valid() else 0
	if count == 0:
		return 0
	s.builder.carrying.bring(held)
	var by: String = str(credited.get("by", "")).strip_edges()
	# What is in hand, said once; its keys are the ? sheet's and the
	# tooltips', never a line's.
	_say("Holding %s, %s" % [held["name"], Builder._many(count)] + held_words(held)
		+ (" — by " + by if not by.is_empty() else ""))
	return count


## What else a model brought in comes with: its steps, what of it is kept
## and not shown, its motions, which its sub-model keeps and this model does
## not play, and the names given to what this model had already.
static func held_words(held: Dictionary) -> String:
	var said: String = ""
	if int(held["steps"]) > 0:
		said += " — " + ("its 1 step kept" if int(held["steps"]) == 1
			else "its %d steps kept" % int(held["steps"]))
	var unshown: Dictionary = held["unshown"]
	if not unshown.is_empty():
		said += " — " + "not shown, kept: %s" % ModelStore.named_counts(unshown)
	var motions: int = int(held.get("motions", 0))
	if motions > 0:
		said += " — " + ("its motion kept in it, played only where it is the model" if motions == 1
			else "its %d motions kept in it, played only where it is the model" % motions)
	var dropped := PackedStringArray()
	if int(held.get("bfc", 0)) > 0:
		dropped.append("its BFC line, which says how a file of its own is wound" if int(held["bfc"]) == 1
			else "its %d BFC lines, which say how a file of its own is wound" % int(held["bfc"]))
	if int(held.get("rotsteps", 0)) > 0:
		dropped.append(("its ROTSTEP" if int(held["rotsteps"]) == 1 else "its %d ROTSTEPs" % int(held["rotsteps"]))
			+ ", as nobody gave it the steps they turn the view after")
	if not dropped.is_empty():
		said += " — not kept: " + "; ".join(dropped)
	var renamed: Dictionary = held.get("renamed", {})
	if not renamed.is_empty():
		var pairs := PackedStringArray()
		for was: Variant in renamed:
			pairs.append("%s as %s" % [was, renamed[was]])
		said += " — " + "named anew, as this model has those names: %s" % ", ".join(pairs)
	return said


## Somebody else's .ldr, from wherever they keep it.
##
## The picker has to be asked while the click that opened the menu is
## still being handled, or a browser will not open the file dialog at
## all — which is why this is called straight from the menu rather than
## after a confirmation.
func _import() -> void:
	if _picker == null:
		_picker = ModelFilePicker.new()
		_picker.library = store.library
		add_child(_picker)
		_picker.picked.connect(func(text: String, file_name: String) -> void:
			_open_file_text(text, file_name, _picker.notes, _picker.last_path))
		_picker.failed.connect(func(why: String) -> void: _not_a_model(_picker.last_name, why))
	_picker.ask()


## A model file dropped on the window (Main), opened as From a file opens
## one: its tab of its own, the same words. The first model file of the
## drop is taken; true when there was one, so anything else dropped (an
## .hdr on Render) is left to whoever wants it. A desktop app opens what is
## dropped on its window; this one let it fall (desktopback, 12-13).
func open_dropped(paths: PackedStringArray) -> bool:
	if store == null:
		return false
	for path: String in paths:
		if path.get_extension().to_lower() in TabSession.MODEL_FILES:
			var made: Dictionary = ModelFilePicker.read(FileAccess.get_file_as_bytes(path),
				path.get_file(), store.library)
			if not str(made["error"]).is_empty():
				_not_a_model(path.get_file(), str(made["error"]))
			else:
				_open_file_text(str(made["text"]), path.get_file(), str(made["note"]), path)
			return true
	return false


## The name a model opened from the file at [param path] has: the file's, as
## Files shows it, without its extension ("Red car" for Red car.ldr), never
## its first line's ("Car") nor recased ("Bay From Studio"). desktopwalk 7.
static func file_title(path: String) -> String:
	return path.get_file().get_basename().strip_edges()


## The extensions Save writes back as they are: LDraw's. A Studio .io or an
## LDD .lxf opened is saved as LDraw beside it ([method _save_beside]).
const WRITES_BACK: Array[String] = ["ldr", "mpd", "dat"]


## The model of [param s], just opened from the file at [param path] on the
## desktop, bound to that file: each Save writes it ([member disk]), and the
## model is called as it is ([method file_title]). Its own document's binding
## when a tab was pressed while it opened ([member bind_elsewhere]). Nothing on
## the web, where a file picked has no path to write back to.
func bind_file(s: ModelStore, path: String) -> void:
	if path.is_empty() or OS.has_feature("web"):
		return
	var bound: FileBinding = FileBinding.read(path)
	s.file_opened = path
	if s == store:
		disk = bound
	elif bind_elsewhere.is_valid():
		bind_elsewhere.call(s, bound)


## Binds the file a model opened from to its document's tab when another tab
## is shown (Main): (store, FileBinding).
var bind_elsewhere: Callable = Callable()


## A model file's text, read by the picker or from a drop, opened over the
## model open as the person chose it (ModelStore.open_text_fetched); [param
## notes]: what reading it said (a Studio file's carried prints). [param path]:
## the file on the desktop, which the model is then bound to ([method
## bind_file]); "" on the web. Named after the file either way ([method
## file_title]).
func _open_file_text(text: String, file_name: String, notes: String, path: String = "") -> void:
	var by: Builder.Intent = Builder.carry()
	# Asked once the file is chosen: the browser opens its picker
	# only in the click itself.
	if not await ask_to_replace("“%s”" % file_name.get_file(), by):
		return
	# The store it opens into (a tab of its own, made by the question),
	# taken before the bar's wait, the open counted as under way
	# (open_with_progress, editrev5 F5).
	var s: ModelStore = store
	opening += 1
	# The status bar says so first (Working), and has been drawn
	# before it begins; a big file is read and laid over frames,
	# counted there (see open_with_progress).
	var job: Working.Job = Working.begin("Opening %s…" % file_name.get_file())
	await job.shown()
	var bound: bool = not path.is_empty() and not OS.has_feature("web")
	# Called as the file is on the web too: "10283-1" of 10283-1.mpd, never its
	# first line, which says "0 main" in 577 of the OMR's 1,576 files, so two
	# of them opened as "main" and "main 2" (APP_UX15 F1).
	var result: Dictionary = await s.open_text_fetched(
		by, text, file_name.get_basename(), null, job, file_title(path if bound else file_name))
	opening -= 1
	job.end()
	if not str(result["error"]).is_empty():
		_not_a_model(file_name, str(result["error"]))
		return
	if bound:
		bind_file(s, path)
		# Said in the log, as a file given at the start says it
		# (Main._open_given): a package's check reads it there when a second
		# start handed its file to this window (DeskHandoff).
		printerr("opened %s: %d parts" % [path, int(result["placed"])])
	opened.emit(int(result["placed"]))
	var note: String = "Opened %d parts" % int(result["placed"]) + left_out_words(result) \
		+ looks_words(s)
	if not notes.is_empty():
		note += " — " + notes
	_say(note)
	# After the open's words: the Library's credit is said after them.
	opened_from_file.emit(s, text, file_name)
	offer_moved(true, file_name)


func _on_export() -> void:
	if store == null:
		return
	var said: String = await export_now("", true)
	if not said.is_empty():
		_say(said)


## The model as LDraw, into [param into] (the Downloads folder when empty;
## a download on the web), or on the desktop where the person chooses when
## [param asking] (SaveTo). What was written, or why not: File, Export, and
## a session over MCP (AppTools).
func export_now(into: String = "", asking: bool = false) -> String:
	if world.brick_count() == 0:
		return "Nothing to export"
	# The model asked for: one opened while it is written, or while the
	# person chooses where, is not written under its name (ModelStore.model_now).
	var model: int = store.model_now()
	# Named as Save as names it, its case and spaces kept (Exports._file).
	var file_name: String = SubmodelFile.named(model_name(), ldraw_extension())
	# A file's own name says no line of the app's (ModelStore.title_given).
	var title: String = store.title_given(model_name())
	if OS.has_feature("web"):
		if await store.export_paced(file_name, title, model):
			return Download.DOWNLOADED % file_name
		return "Not exported: another model was opened" if store.model_now() != model else ""
	# Only the name's last part: a model's title is named by whoever
	# designed it, and "../" in one would put the file somewhere else. With
	# nobody asked (a session's export_model), the next name nothing has
	# there (Download.unused, mcpreach).
	var path: String = await SaveTo.ask(file_name, into) if asking \
		else Download.unused((into if not into.is_empty() else Download.downloads()).path_join(
			file_name.replace("\\", "/").get_file()))
	if path.is_empty():
		return ""
	if await store.export_paced(path, title, model):
		SaveTo.wrote(path)
		return Download.wrote_line(path)
	if store.model_now() != model:
		return "Did not write %s: another model was opened" % path
	return Download.NOT_WRITTEN % path


## ".mpd" for a model in assemblies, which is written as a multi-part
## document, and LDraw names those .mpd so that whatever opens it knows to
## look for them; ".ldr" for the rest.
func ldraw_extension() -> String:
	var grouped: bool = world.bricks().any(func(brick: BrickWorld.Brick) -> bool:
		return not brick.group.is_empty())
	return ".mpd" if grouped else ".ldr"


## Whether to go on with an open that puts [param opening] (its name in
## words: "“Car”") in place of the model on the baseplate: at once when
## nothing of it would be lost; otherwise the person is asked to save it
## first (Save, Don't save, Cancel), and true unless they cancel or the
## save is not made. Whichever, the open keeps what it takes off, and Undo
## brings it back (ModelStore.opened_over). Every way a person opens a
## model over this one asks this: File › Open, the examples, Open recent, a
## file from the computer, Collection › Open and Versions. [param path], the
## saved model's file for a person's open of one (File › Open, Open recent):
## false, and the tab holding it shown, when one does once an open under way
## has landed or failed ([method shown_if_open]).
func ask_to_replace(opening: String, by: Builder.Intent = null, beside: bool = true,
		path: String = "") -> bool:
	# One question at once: a second open while it is asked waits for none.
	if _confirm_open != null:
		return false
	end_typing()
	# With document tabs on, the model opens in a tab of its own, and what is
	# open stays as it is in its own: nothing to ask. Not with [param beside]
	# false: a save of this model put back (Versions…) is its own history, and
	# goes in its place, asked first, as before. Once an open under way has
	# landed: its tab is not left before (opening).
	if beside and new_document.is_valid():
		await until_landed()
		# Asked again once it has: an open in place that failed leaves the
		# file the person asked for where it was, in its tab, and opened
		# beside it too, two tabs were bound to one file (livereview LOW 1;
		# the tab holding it is the file coming while an open is under way,
		# Main._view_holding).
		if not path.is_empty() and shown_if_open(path):
			return false
	if beside and _beside(by):
		return true
	# Half a model being laid is nothing of anybody's.
	if store == null or store.laying or not store.has_unsaved_work():
		return true
	var name: String = model_name()
	# Save, Cancel, and apart from them Don't save, which loses the changes
	# (the danger answer, never the primary's colour).
	_confirm_open = BwDialog.create(self, tr("Save changes to “%s”?") % name,
		(tr("“%s” is not saved as it is now. Opening %s replaces it on the baseplate; Undo brings it back.")
		% [name, opening]), tr("Save"), tr("Cancel"))
	_confirm_open.extra_text = tr("Don't save")
	_confirm_open.extra_danger = true
	var answer: BwDialog.Result = await _confirm_open.ask()
	_confirm_open = null
	match answer:
		BwDialog.Result.PRIMARY:
			return await _on_save()
		BwDialog.Result.EXTRA:
			return true
	_say("Kept “%s” — nothing opened" % name)
	return false


## Edit › Undo with nothing left to undo but an open: what the open took off
## the baseplate put back as it stood (ModelStore.reopen); Redo's with
## [param again]. True when it was, said either way.
func reopen(again: bool = false) -> bool:
	if store == null or not store.can_reopen(again):
		return false
	var words: String = store.reopen_words(again)
	# Whoever takes it back, carried past the bar's frame (ModelStore.reopen).
	var by: Builder.Intent = Builder.carry()
	# Its store taken before the wait, the open counted as under way
	# (open_with_progress, editrev5 F5).
	var s: ModelStore = store
	opening += 1
	var job: Working.Job = Working.begin("Taking back: %s…" % words if not again else "Again: %s…" % words)
	await job.shown()
	var landed: Variant = await Builder.on_wait(by, s.reopen.bind(again, job))
	opening -= 1
	if landed == null:
		s.not_opened = ModelDocument.last_refusal
	var placed: int = landed if landed is int else -1
	job.end()
	if placed < 0:
		_say("Could not %s %s: %s" % ["redo" if again else "take back", words, s.not_opened])
		return false
	opened.emit(placed)
	_say(("Redid: %s" if again else "Undid: %s") % words)
	return true


## With document tabs on (DocumentManager.tabs_on, Main sets it): a new
## document shown, for an open or New to go into beside the one shown, or
## null to go into the one shown in place (nobody's work yet). Given true
## ([method new_tab]), a new document whatever the one shown holds. Unset, a
## window holds one model, replaced in place.
var new_document: Callable = Callable()
## With document tabs on (Main sets it): the tab shown closed, asking first
## when its model has changes not saved (Main.close_view). Unset, the one
## tab's × starts a new model in its place, asking first, as New does.
var close_document: Callable = Callable()
var _confirm_close: BwDialog
## The search narrowed for the tabs (_fit_mark), as [method _finder_step]
## counts: 0 not at all, 1 to 200 saying "Search", 2 to its picture alone.
var _finder_gives: int = 0


## The tab shown closed: its ×, the middle button on it, File › Close tab
## and its key.
func close_tab() -> void:
	if close_document.is_valid():
		close_document.call()
	else:
		ask_for_new(false)


## Closing the tab shown: true to close it. Its model saved, or changes it has
## not saved let go, as the person answers "Save changes to “Castle”?" with
## Save (true once the save is made), Don't save (true) or Cancel (false). Not
## asked when there is nothing it would lose.
func ask_to_close() -> bool:
	if _confirm_close != null:
		return false
	end_typing()
	if store == null or store.laying or not store.has_unsaved_work():
		return true
	var name: String = model_name()
	_confirm_close = BwDialog.create(self, tr("Save changes to “%s”?") % name,
		tr("“%s” has changes not saved. Closing its tab without saving loses them.") % name,
		tr("Save"), tr("Cancel"))
	_confirm_close.extra_text = tr("Don't save")
	_confirm_close.extra_danger = true
	var answer: BwDialog.Result = await _confirm_close.ask()
	_confirm_close = null
	match answer:
		BwDialog.Result.PRIMARY:
			return await _on_save()
		BwDialog.Result.EXTRA:
			return true
	_say("Kept “%s” open" % name)
	return false


## The close question while it is up (a probe answers it).
func close_question() -> BwDialog:
	return _confirm_close


## The tabs laid again to the bar's room (DocTabs.fit), as the strip changes.
func refit_tabs() -> void:
	_fit_soon()


## Whether an open or New goes to a tab of its own ([member new_document]): one
## is made and shown, and [param by], the opener's intent carried from where
## it was asked, moves to it with the open, which is for that document now.
func _beside(by: Builder.Intent) -> bool:
	if not new_document.is_valid():
		return false
	var doc: ModelDocument = new_document.call()
	if doc == null:
		return false
	if by != null:
		by.ticket = doc.ticket()
	return true


## A new tab, as the strip's + opens one (and a phone's sheet's New model, and
## File › New tab): an empty Untitled model in a tab of its own beside the one
## shown, and shown. The model shown stays as it is, whatever it holds, and
## nothing is asked: an untouched Untitled or the first visit's car is kept in
## its tab too, where New takes its place (the owner, 12-07: + "doesn't work
## at all", on a window whose one tab was untouched it emptied that tab).
## With document tabs off, New.
func new_tab() -> void:
	if not new_document.is_valid():
		await ask_for_new()
		return
	end_typing()
	var by: Builder.Intent = Builder.carry()
	await until_landed()
	var doc: ModelDocument = new_document.call(true)
	if doc == null:
		return
	by.ticket = doc.ticket()
	await Builder.on_wait(by, _start_new)


## New, asking first only when there is something it would lose. With
## document tabs on, in a tab of its own; not with [param beside] false (the
## tab's ×, which starts a new model in its place, asking first, until closing
## a tab asks what a dirty one asks).
func ask_for_new(beside: bool = true) -> void:
	end_typing()
	# With document tabs on, a new model in a tab of its own: nothing lost.
	# Begun for that tab's document (the intent moved with it, as an open's):
	# File › New and Ctrl+N run under the tab shown when pressed, and its
	# begin was refused as a write into the wrong document.
	var by: Builder.Intent = Builder.carry()
	if beside and new_document.is_valid():
		await until_landed()
	if beside and _beside(by):
		await Builder.on_wait(by, _start_new)
		return
	if store != null and store.has_unsaved_work():
		# Asked, not waited on: New returns as it did while the question is up.
		if _confirm_new == null:
			_answer_new()
		return
	await _start_new()


## Start a new model? Save, then start new (the primary), Cancel, and apart
## from them Start new without saving, which loses the changes (the danger
## answer).
##
## The answer is for the model it was asked about (as Clear's is,
## _clear_asked_for): one opened in its place or shown in a tab of its own
## while the question is up is never emptied (editrev5 F6: Start new without
## saving, asked of First, emptied the model opened beside it meanwhile).
func _answer_new() -> void:
	var asked: int = store.model_now() if store != null else -1
	_confirm_new = BwDialog.create(self, tr("Start a new model?"),
		tr("“%s” is not saved as it is now. A new model replaces it on the baseplate.") % model_name(),
		tr("Save, then start new"), tr("Cancel"))
	_confirm_new.extra_text = tr("Start new without saving")
	_confirm_new.extra_danger = true
	var answer: BwDialog.Result = await _confirm_new.ask()
	_confirm_new = null
	match answer:
		BwDialog.Result.PRIMARY:
			attend.call("save_new", _save_then_new.bind(asked))
		BwDialog.Result.EXTRA:
			attend.call("new", _new_if_asked.bind(asked))


## Whether the model shown is still the one a question was asked about
## ([param asked], ModelStore.model_now then; -1 for none): said when not.
func _still_asked(asked: int) -> bool:
	if asked < 0 or store == null or store.model_now() == asked:
		return true
	_say("Not started new: another model was opened")
	return false


## Start new without saving, for the model it was asked about only.
func _new_if_asked(asked: int) -> void:
	if _still_asked(asked):
		await _start_new()


## A new model in place of the one shown. Its world, builder and store taken
## before the wait for the bar to be drawn: a tab pressed in that wait shows
## another model, which is never the one emptied (editrev5 F5); the new model
## is not begun then, and said so.
func _start_new() -> void:
	var s: ModelStore = store
	var w: BrickWorld = world
	var b: Builder = builder
	var job: Working.Job = await _say_first("Clearing %s parts…", w)
	if w != world:
		if job != null:
			job.end()
		_say("Not started new: another model was shown")
		return
	ModelDocument.edit_world(w, "new", w.clear)
	b.lattice.clear()
	b.forget_history()
	if s != null:
		s.begin(ModelStore.UNTITLED)
	started_new.emit()
	if job != null:
		job.end()
	_say("New model")


## For taking a big model off the baseplate, one long frame: the status bar
## says so first (Working) and has been drawn before it starts. [param of]:
## the world to be taken off, the one shown when not given.
func _say_first(words: String, of: BrickWorld = null) -> Working.Job:
	var w: BrickWorld = of if of != null else world
	if w.brick_count() < EditVerbs.BIG_CHANGE:
		return null
	var job: Working.Job = Working.begin(words % Working.comma(w.brick_count()))
	await job.shown()
	return job


## Clear the baseplate? Asked, not waited on. It cannot be undone: Clear it
## is the danger answer, and the keys start on Cancel.
func _ask_to_clear() -> void:
	_clear_asked_for = store.model_now() if store != null else -1
	if _confirm != null:
		return
	_confirm = BwDialog.create(self, tr("Clear the baseplate?"),
		tr("Every brick on it goes, and it cannot be undone. Save first if you might want it back."),
		tr("Clear it"), tr("Cancel"))
	_confirm.danger = true
	var answer: BwDialog.Result = await _confirm.ask()
	_confirm = null
	if answer == BwDialog.Result.PRIMARY:
		attend.call("clear", _on_clear)


## The model Clear was asked about (_ask_to_clear): one opened while the
## question is up, or in the frame before it clears, is never emptied in
## its place (pubbind).
var _clear_asked_for: int = -1


func _on_clear() -> void:
	var model: int = _clear_asked_for if _clear_asked_for >= 0 or store == null else store.model_now()
	_clear_asked_for = -1
	var job: Working.Job = await _say_first("Clearing %s parts…")
	if store != null and store.model_now() != model:
		if job != null:
			job.end()
		_say("Not cleared: another model was opened")
		return
	ModelDocument.edit_world(world, "clear", world.clear)
	builder.lattice.clear()
	builder.forget_history()
	# Whatever is built next is not the model that was shared, and
	# publishing it must not replace that one at its link.
	if store != null:
		store.share_id = ""
		store.remixed_from = ""
		store.remixed_from_version = 0
		# The person emptied it: the autosave may keep it empty.
		store.cleared_by_person()
	cleared.emit()
	if job != null:
		job.end()
	_say("Cleared")
