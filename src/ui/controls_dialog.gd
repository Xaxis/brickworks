## Two dialogs in one panel, never both at once: the keys sheet (F1, Help,
## Keys and controls), which says what everything does, and Settings (",",
## Tools, Settings…), the things about it you can change: the wheel, the
## navigation preset, the floor new models start on, the interface's size
## and language, and whether the assistant is in the window at all.
##
## They were one sheet, the keys a scroller one row tall over the settings,
## and every key but the first was behind a 6 px scroll bar (APP_UX A1). The
## keys now have the panel to themselves, two columns of them as tall as the
## window, and a box that keeps only the rows that say what is typed.
##
## The strip along the bottom is a reminder, not a reference: it wraps,
## it drops the tail when the window is narrow, and it is deliberately
## faint. Somebody who wants to know what the middle button does needs
## somewhere to look that is none of those things.
##
## The list here is the same list the strip draws, from the same
## function, so the two cannot drift apart. That has gone wrong before —
## the strip went on claiming shift-drag boxed a selection for a while
## after a plain drag started doing it.
##
## Each row is drawn the way the strip draws it — keys as keys, the mouse
## and fingers as pictures of themselves — with the pointer that control
## shows beside it, so the cursor seen over the model can be looked up
## here. Both follow the two settings: change what the middle button does
## and its row changes picture and verb at once.
##
## The keys the menus show and that list does not name (Open, Save as, the
## steps, the cut-away) are on the sheet too, in the menus' own words and
## read from the menus' own table (Shell.key_text), so the sheet never
## leaves out a key a menu shows.
class_name ControlsDialog
extends PanelContainer

## How big Settings would like to be, before the window has its say: its
## list of sections and one section beside it (BwPanel).
const WIDE := 680.0
const TALL := 520.0
## And the keys sheet: two columns of keys, so that more than twenty show at
## once in a 1280 x 720 window, and as tall as the window.
const SHEET_WIDE := 960.0
const SHEET_TALL := 1400.0
## Narrower than this, the sheet's keys are one column.
const TWO_COLUMNS := 760.0

## Interface units: a key or a picture in a row, the column the keys are
## right-aligned in (wide enough for 1 to 7), and the pointer's column.
const KEY_TALL := 20.0
const KEYS_WIDE := 178.0
const POINTER_WIDE := 28.0
## The cursor's own picture is mostly air around a pointer, so it is
## drawn a little larger than a key to read at the same size.
const POINTER_TALL := 26.0

## The sheet's columns of keys, side by side.
var _rows: HBoxContainer
## The menus' commands and their keys (Main gives it once the shell is made).
var shell: Shell

signal changed
## The keys sheet shown in place of Settings, or Settings in place of it:
## the two want different sizes (Main insets it again, at [method wide] and
## [method tall]).
signal face_changed
## Settings, Assistant (AI): shown, or building by hand only.
signal assistant_chosen(on: bool)
## Settings, Interface size: chosen, for the window to be drawn again at it.
signal interface_sized
## Settings, AI: who designs, or with what, changed (AiSettings).
signal ai_changed
## Settings, AI, Design with it: the assistant's brief is wanted.
signal ai_design_wanted
## The keys' preset chosen, or a key set (Keymap): for the account to have
## them too (KeymapSync).
signal keys_set


func _ready() -> void:
	visible = false
	_build()


## Another language chosen: Updates' choices, each said in its own sense
## ("Automatic" here is not the Graphics choice's), said again in it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and updates_choice != null:
		for n: int in mini(updates_choice.item_count, Updater.MODES.size()):
			updates_choice.set_item_text(n, tr(str(Updater.MODE_WORDS[Updater.MODES[n]]), "updates"))


func _build() -> void:
	# A dialog's body (BwPanel): its title and its × are the dialog's.
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(column)

	# The sheet's box: what is typed keeps the rows whose keys or words say
	# it, as Blender's F3 and Studio's shortcut page do. Focused as the sheet
	# opens, so the letters go here and not to the tools they are keys of.
	_find = LineEdit.new()
	_find.placeholder_text = "Find a key, or what it does"
	_find.accessibility_name = "Find a key"
	_find.clear_button_enabled = true
	_find.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_find.text_changed.connect(func(_typed: String) -> void: _fill())
	# Beside it, whose keys these are: the app's, or the program a person
	# comes from (Keymap), and a way back from keys of their own.
	_find_row = HBoxContainer.new()
	_find_row.theme_type_variation = &"ButtonRow"
	_find_row.add_child(_find)
	keys_choice = _keys_like(_find_row)
	keys_reset = Look.link("Back to these keys", 12)
	keys_reset.accessibility_name = "Back to the preset's keys"
	keys_reset.tooltip_text = "Forget the keys set here, and have the preset's alone"
	keys_reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	keys_reset.pressed.connect(func() -> void:
		Keymap.reset()
		_say("every key is the preset's again")
		_keys_changed())
	_find_row.add_child(keys_reset)
	column.add_child(_find_row)
	# What setting a key did, or why it could not.
	_said = Label.new()
	_said.theme_type_variation = &"FieldHelp"
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.text = HOW_TO_SET
	column.add_child(_said)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_keys = scroll

	_rows = HBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 24)
	scroll.add_child(_rows)
	_none = Label.new()
	_none.theme_type_variation = &"DialogBody"
	_none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_none.visible = false
	column.add_child(_none)
	# Two columns or one, as the sheet is wide or narrow.
	scroll.resized.connect(func() -> void:
		if _keys.visible and (_columns() != _rows.get_child_count() or _stacks() != _stacked):
			_fill())

	# Settings (panels, 12-06): its sections listed down the left and one
	# section's controls on the right, as every app's preferences are; on a
	# phone's sheet the list alone, a section pushed over it with a way back
	# (_lay_out_face). Labels and controls only: what a setting does is its
	# tooltip. It was one long form of prose, Escape did nothing on it, and
	# Close sat at its foot.
	_settings_face = BoxContainer.new()
	_settings_face.theme_type_variation = &"DialogColumn"
	_settings_face.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_settings_face)
	# The list scrolls where the window is shorter than it: six rows at a
	# finger's height and 150% stood taller than a phone held sideways, and
	# held the whole dialog taller than the window, Done above its top.
	_nav_scroll = ScrollContainer.new()
	_nav_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_nav_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_face.add_child(_nav_scroll)
	_nav = VBoxContainer.new()
	_nav.theme_type_variation = &"FieldColumn"
	_nav.custom_minimum_size.x = NAV_WIDE
	_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nav_scroll.add_child(_nav)
	_pages = VBoxContainer.new()
	_pages.theme_type_variation = &"DialogColumn"
	_pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_face.add_child(_pages)
	# On a phone, the way back to the list over a pushed section.
	_page_back = Button.new()
	_page_back.text = "Settings"
	_page_back.theme_type_variation = &"QuietButton"
	_page_back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_page_back.accessibility_name = "Back to Settings"
	_page_back.visible = false
	_page_back.pressed.connect(func() -> void: _show_section(""))
	_pages.add_child(_page_back)
	_settings = ScrollContainer.new()
	_settings.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pages.add_child(_settings)
	var lower := VBoxContainer.new()
	lower.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings.add_child(lower)
	var group := ButtonGroup.new()
	for section: Array in SECTIONS:
		var page := VBoxContainer.new()
		page.theme_type_variation = &"DialogColumn"
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.visible = false
		lower.add_child(page)
		_section_pages[section[0]] = page
		var row := Button.new()
		# Its English, which the button says in the language as it draws it:
		# said once here, Settings made in German kept German rows after
		# French or English was chosen (langsweep).
		row.text = str(section[1])
		row.name = "settings_section_" + str(section[0])
		row.theme_type_variation = &"ListRow"
		row.toggle_mode = true
		row.button_group = group
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.pressed.connect(_show_section.bind(str(section[0])))
		_nav.add_child(row)
		_section_rows[section[0]] = row
	# At the list's foot, the other half of a person's settings: the site's
	# (profile, sign-in, notifications, privacy), as its Settings links back
	# here (/app?settings=general, Main._settings_from_address). On the web
	# in a tab of its own.
	_nav.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var foot := Control.new()
	foot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nav.add_child(foot)
	account_settings = Button.new()
	account_settings.text = "Account settings"
	account_settings.name = "settings_account"
	account_settings.theme_type_variation = &"QuietButton"
	account_settings.alignment = HORIZONTAL_ALIGNMENT_LEFT
	account_settings.tooltip_text = "Your profile, sign-in, notifications and privacy, on the site"
	account_settings.pressed.connect(func() -> void: Outside.open_link(Deployment.api_base() + "/settings"))
	_nav.add_child(account_settings)

	var general: VBoxContainer = _section_pages["general"]
	_language(general)
	_new_floor(general)
	_done_note_choice(general)
	_apps_menu_row(general)
	var navigation: VBoxContainer = _section_pages["navigation"]
	_presets(navigation)
	invert_zoom = _toggle(navigation, "Invert zoom direction",
		"Scroll away from you to zoom out instead of in.",
		ViewPrefs.invert_zoom,
		func(on: bool) -> void: ViewPrefs.invert_zoom = on)
	var to_keys := Button.new()
	to_keys.text = "Keys and controls…"
	to_keys.theme_type_variation = &"QuietButton"
	to_keys.alignment = HORIZONTAL_ALIGNMENT_LEFT
	to_keys.tooltip_text = "Every key and what the mouse and fingers do, and keys of your own"
	to_keys.pressed.connect(open_keys)
	navigation.add_child(to_keys)
	var look: VBoxContainer = _section_pages["look"]
	_theme(look)
	_interface(look)
	if not OS.has_feature("web"):
		_graphics(look)
	_assistant(_section_pages["assistant"])
	_updates_page(_section_pages["updates"])

	# Settings, AI: a page of its own in the dialog, in place of the
	# section, with the whole height.
	_ai_page = ScrollContainer.new()
	_ai_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ai_page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_ai_page.visible = false
	_pages.add_child(_ai_page)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.theme_type_variation = &"DialogColumn"
	_ai_page.add_child(page)
	_back = LinkButton.new()
	_back.text = "‹ Assistant"
	_back.accessibility_name = "Back to Settings"
	_back.pressed.connect(func() -> void: _show_ai(false))
	page.add_child(_back)
	ai = AiSettings.new()
	ai.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ai.changed.connect(func() -> void:
		_show_designer()
		ai_changed.emit())
	# What Test found, scrolled into sight: below the fold in a short window.
	# Once laid out: just put in, it had no size, and stayed below the view.
	ai.tested.connect(func(said: Control) -> void: LaidOut.into_view(_ai_page, said))
	ai.design_wanted.connect(func() -> void:
		visible = false
		ai_design_wanted.emit())
	page.add_child(ai)

	# Settings, Sound and touch: its section (SoundSettings), its row in the
	# list saying whether sound is on.
	_sound_page = _section_pages["sound"]
	sound = SoundSettings.new()
	sound.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sound_page.add_child(sound)
	sound_open = _section_rows["sound"]
	sound_open.accessibility_name = "Sound and touch"
	sound_open.tooltip_text = "Each sound of building on or off, how loud, and a phone's buzz"
	_say_sound()
	FeelEvents.hub().changed.connect(_say_sound)
	# Settings › Shops: the builder's own BrickLink keys, which alone bring
	# prices into the app (ShopSettings).
	shops = ShopSettings.new()
	shops.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(_section_pages["shops"] as Control).add_child(shops)
	(_section_rows["shops"] as Button).tooltip_text = "Your own BrickLink keys, to price your models' parts"
	_show_section("general")
	_show_face("settings")


## The section shown, scrolled where the dialog is shorter than it.
var _settings: ScrollContainer
## Settings' face: the sections' list and the pages beside it (or, on a
## phone, the list alone and a section pushed over it).
var _settings_face: BoxContainer
var _nav: VBoxContainer
var _nav_scroll: ScrollContainer
var _pages: VBoxContainer
var _page_back: Button
## Each section's page and its row in the list, by its id (SECTIONS).
var _section_pages: Dictionary = {}
var _section_rows: Dictionary = {}
## The section shown ("" on a phone: the list).
var section_shown: String = "general"

## The sections, in the list's order: id, name. Appearance is the site's
## word for it; its id stays "look", which checks and links name it by.
const SECTIONS: Array = [["general", "General"], ["navigation", "Navigation"], ["look", "Appearance"],
	["sound", "Sound and touch"], ["shops", "Shops"], ["assistant", "Assistant"], ["updates", "Updates"]]
## Other words a link or a check may name a section by (/app?settings=).
const SECTION_WORDS: Dictionary = {"appearance": "look", "sound-and-touch": "sound"}
## The site's Settings, beside the list's foot.
var account_settings: Button
## The list's width at a desk.
const NAV_WIDE := 168.0
## A control's width beside its label in a section's row.
const CONTROL_WIDE := 200.0
## The same on a phone's sheet and in a dialog with less room than it would
## like (_fit_rows).
const CONTROL_NARROW := 140.0


## [param id]'s section shown: at a desk beside the list, its row chosen; on
## a phone pushed over the list with a way back ("" goes back to the list).
func _show_section(id: String) -> void:
	section_shown = id
	_ai_page.visible = false
	for key: String in _section_pages:
		(_section_pages[key] as Control).visible = key == id
	# Only the section shown is marked. set_pressed_no_signal leaves the
	# group's last row pressed too, so General, Navigation and Look stood
	# chosen at once while Look was shown (uxaudit3 light pictures).
	for key: String in _section_rows:
		(_section_rows[key] as Button).set_pressed_no_signal(key == id)
	_settings.visible = not id.is_empty() or not _on_phone()
	_settings.scroll_vertical = 0
	if id == "sound":
		sound.show_kept()
	elif id == "assistant":
		_show_assistant_choice()
	_lay_out_face()


## Settings laid out for the dialog it is in: the list beside the section
## at a desk; on a phone's sheet the list alone, or a section with Back.
func _lay_out_face() -> void:
	var phone: bool = _on_phone()
	_settings_face.vertical = phone
	var pushed: bool = phone and not section_shown.is_empty()
	_fit_rows(phone, _cramped())
	_nav_scroll.visible = not phone or section_shown.is_empty()
	_nav.custom_minimum_size.x = 0.0 if phone else NAV_WIDE
	_pages.visible = not phone or pushed
	_page_back.visible = pushed
	for key: String in _section_rows:
		var row: Button = _section_rows[key]
		row.toggle_mode = not phone
		row.icon = row.get_theme_icon(&"chevron_right", &"BwIcons") if phone else null
	# One pattern with the section's English in its place, said whole by the
	# title as it is drawn: "Settings: " joined to words already translated
	# was English and German in one line until "%s: %s" happened to take it.
	var words: String = "Keys and controls" if _face == "keys" else "Settings: AI" if _ai_page.visible \
		else ("Settings: %s" % _section_name(section_shown)) if pushed else "Settings"
	_set_title(words)


## Whether it is in a phone's sheet (BwPanel).
func _on_phone() -> bool:
	var held: BwPanel = BwPanel.of(self)
	return held != null and held.on_phone()


## Whether the dialog it is in has less room than it would like (BwDialog's
## width, held 32 units in from the window's edges, as BwDialog._lay_out holds
## it): a phone on its side at Interface size 150%, 692 units across. Its rows
## then fit as a phone's sheet's do, each control no wider than it needs and
## its words wrapped: kept at a desk's 200, General stood 10 units past each
## edge of an 844 x 390 phone, 36 in German (settings_fit_probe, stickerai).
## The window's room decides it, never the dialog's own width.
func _cramped() -> bool:
	var held: BwPanel = BwPanel.of(self)
	if held == null or held.dialog == null or held.on_phone():
		return false
	return held.dialog.room_size().x - 32.0 < held.dialog.width


func _set_title(words: String) -> void:
	var held: BwPanel = BwPanel.of(self)
	if held != null and held.title != words:
		held.set_title(words)


static func _section_name(id: String) -> String:
	for one: Array in SECTIONS:
		if one[0] == id:
			return str(one[1])
	return ""


## A section's on or off: its words on the left and a switch on the right,
## as Sound and touch's are (a CheckButton, which the theme draws as a
## switch); what it does its tooltip. SettingSwitch: its words and switch
## on the lines every row's label and control stand on.
func _switch(page: VBoxContainer, words: String, tip: String, on: bool) -> CheckButton:
	var made := CheckButton.new()
	made.theme_type_variation = &"SettingSwitch"
	made.text = words
	made.tooltip_text = tip
	made.button_pressed = on
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.focus_mode = Control.FOCUS_NONE
	# Its words wrap where the sheet is narrower than they are (150% on a phone).
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(made)
	return made


## A line under a row saying what it means (FieldHelp).
func _help(page: VBoxContainer, words: String = "") -> Label:
	var said := Label.new()
	said.theme_type_variation = &"FieldHelp"
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.text = words
	page.add_child(said)
	return said


## A row of a section: [param words] on the left, [param control] on the
## right, what it does the tooltip of both.
func _setting_row(page: VBoxContainer, words: String, control: Control, tip: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	var label := Label.new()
	label.text = words
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.tooltip_text = tip
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(label)
	control.custom_minimum_size.x = CONTROL_WIDE
	control.tooltip_text = tip
	control.accessibility_name = words
	row.add_child(control)
	page.add_child(row)
	_setting_rows.append([label, control])
	return row


## Every row [method _setting_row] made, as its words (a Label) and its
## control: on a phone's sheet each gives way to the window's width
## ([method _fit_rows]). Held by themselves, never by where they sit in the
## row: a phone's sheet lets a row too wide for it flow (TouchSizing.fit_sheet
## moves the row's children into an HFlowContainer inside it), and the row's
## second child was then gone, a script error each time a section was shown at
## Interface size 150% (reds6, phonelook2).
var _setting_rows: Array[Array] = []


## A row's control as wide as its words on a phone's sheet, and the label's
## words wrapping beside it: at Interface size 150% a 390 phone's sheet is
## 260 units across, and the label and a control 200 wide held Settings 59
## units past either side of it, Done off the screen (app_a11y, rel-m396).
## At a desk the controls line up, CONTROL_WIDE each; on a phone's sheet and
## in a dialog with less room than it would like ([param cramped], [method
## _cramped]) CONTROL_NARROW each, their words wrapping beside them. With no
## least at all, the floor's two choices shrank to their arrows beside labels
## that took the row, their values unread, on a 390 phone at 150% and at 844 x
## 390 (settings_fit_probe's "every choice at least 80 units wide", stickerai).
func _fit_rows(phone: bool, cramped: bool = false) -> void:
	for pair: Array in _setting_rows:
		var words: Label = pair[0]
		var control: Control = pair[1]
		control.custom_minimum_size.x = CONTROL_NARROW if phone or cramped else CONTROL_WIDE
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if phone or cramped else TextServer.AUTOWRAP_OFF
	# Settings › AI's page too (stickerai).
	if ai != null:
		ai.fit_rows(phone or cramped)


## The bindings, read from the one place they are written down, and those
## typed into the box: in their sections, each section whole in a column,
## the columns as near one height as whole sections let them be.
func _fill() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var density: float = Icons.density(self)
	var words: PackedStringArray = _find.text.to_lower().split(" ", false)
	var sections: Array[String] = []
	var in_section: Dictionary = {}   # section -> Array[Binding]
	for binding: ControlsHint.Binding in bindings():
		if not _says(binding, words):
			continue
		# A row with no key at all is for whoever looks for it by name, to
		# give it one: a hundred of them would bury the keys there are.
		# A favourite colour's row stays: its colour is chosen there,
		# whatever its key (none under Studio's).
		if words.is_empty() and Array(binding.keys).all(
				func(key: String) -> bool: return key == ControlsHint.NO_KEY) \
				and not str(binding.actions[0]).begins_with(ColourKeys.FAVOURITE):
			continue
		if not in_section.has(binding.section):
			sections.append(binding.section)
			in_section[binding.section] = []
		(in_section[binding.section] as Array).append(binding)
	var count: int = 0
	for section: String in sections:
		count += (in_section[section] as Array).size() + 1
	var columns: Array[VBoxContainer] = []
	_stacked = _stacks()
	for _n: int in _columns():
		var holder := VBoxContainer.new()
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Stacked rows are two lines each: the grid's row gap between them.
		holder.add_theme_constant_override("separation", BwTokens.space("s3") if _stacked else 3)
		_rows.add_child(holder)
		columns.append(holder)
	var at: int = 0
	var placed: int = 0
	for section: String in sections:
		var these: Array = in_section[section]
		# On to the next column once this one holds its share.
		if placed > 0 and at < columns.size() - 1 \
				and placed + these.size() * 0.5 > count * float(at + 1) / columns.size():
			at += 1
		var holder: VBoxContainer = columns[at]
		holder.add_child(_heading(section, holder.get_child_count() > 0))
		for binding: ControlsHint.Binding in these:
			holder.add_child(_row(binding, density))
		placed += these.size() + 1
	_none.visible = sections.is_empty()
	_none.text = "No key says \"%s\". Every command, with or without a key, is in the menus." \
		% _find.text.strip_edges()


## A key pressed while one is being set is that key (Escape keeps the one
## it had); every other Escape is the dialog's, which closes it.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if visible and key != null and key.pressed and not _setting.is_empty():
		get_viewport().set_input_as_handled()
		_take_key(key)


## "Keys like": the app's own keys, or a program's a person comes from
## (Keymap.PRESETS), in [param row].
func _keys_like(row: HBoxContainer) -> OptionButton:
	var words := Label.new()
	words.text = "Keys like"
	row.add_child(words)
	var choice := OptionButton.new()
	choice.focus_mode = Control.FOCUS_NONE
	choice.accessibility_name = "Keys like"
	for name: String in Keymap.PRESETS:
		choice.add_item(str(Keymap.PRESET_NAMES[name]))
	choice.select(Keymap.PRESETS.find(Keymap.preset()))
	choice.item_selected.connect(func(index: int) -> void:
		Keymap.use(Keymap.PRESETS[index])
		_say("keys like %s" % Keymap.PRESET_NAMES[Keymap.preset()])
		_keys_changed())
	row.add_child(choice)
	return choice


## The keys changed here: the sheet, both choices, the strip, the menus.
func _keys_changed() -> void:
	for choice: OptionButton in [keys_choice, keys_choice_settings]:
		if choice != null:
			choice.select(Keymap.PRESETS.find(Keymap.preset()))
	keys_reset.visible = not Keymap.own().is_empty()
	_fill()
	changed.emit()
	keys_set.emit()


func _say(text: String) -> void:
	_said.text = text[0].to_upper() + text.substr(1) + "."


## [param words] with a capital first, as a row and its name say them.
static func _sentence(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


## A key's chip on the sheet that a click (or Return, from the keys) sets:
## the next key pressed is [param action]'s.
func _settable(drawn: Control, action: String, key: String) -> Control:
	var chip := PanelContainer.new()
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color(0, 0, 0, 0)
	plain.set_corner_radius_all(5)
	plain.set_content_margin_all(1)
	var lit: StyleBoxFlat = plain.duplicate()
	lit.border_color = Color(0.45, 0.65, 1.0, 0.9)
	lit.set_border_width_all(1)
	chip.add_theme_stylebox_override("panel", plain)
	chip.add_child(drawn)
	chip.focus_mode = Control.FOCUS_ALL
	# Its press goes on to the sheet's list, and it is set as the press lifts
	# where it came down, as a button is: set as it came down, it took a
	# finger's drag begun on it, and the sheet did not scroll (uifix).
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# Said as every control says its key, "Undo, Ctrl+Z" (Keymap.spoken),
	# the row's words as the row shows them, a capital first (uxaudit6 #9).
	# Said in the window's language as the row is made, each piece found on
	# its own, and kept as it is: a row's words that are two in one ("move
	# the selection away; with none, tilt the view") cannot stand in a
	# pattern's place, so the whole was found in no language.
	var key_said: String = Keymap.written(action) if key != ControlsHint.NO_KEY else ""
	var said: String = tr("%s, %s. Set its key") % [tr(_sentence(Keymap.words(action))),
		key_said if not key_said.is_empty() else tr("no key")]
	Language.keep_name(said)
	chip.accessibility_name = said
	chip.set_meta("action", action)
	chip.focus_entered.connect(func() -> void: chip.add_theme_stylebox_override("panel", lit))
	chip.focus_exited.connect(func() -> void:
		if _setting.get("chip") != chip:
			chip.add_theme_stylebox_override("panel", plain))
	chip.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		var key_press := event as InputEventKey
		if click != null and click.button_index == MOUSE_BUTTON_LEFT:
			if click.pressed:
				chip.set_meta(&"down_at", click.global_position)
				return
			if not chip.has_meta(&"down_at"):
				return
			var went: float = click.global_position.distance_to(chip.get_meta(&"down_at"))
			chip.remove_meta(&"down_at")
			if went > Phone.px(chip.get_viewport(), 8.0) \
					or not chip.get_global_rect().has_point(click.global_position):
				return
		elif key_press == null or not key_press.pressed or key_press.echo \
				or key_press.keycode not in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			return
		chip.accept_event()
		_start_setting(action, chip, lit))
	return chip


func _start_setting(action: String, chip: PanelContainer, lit: StyleBox) -> void:
	_setting = {"action": action, "chip": chip}
	chip.add_theme_stylebox_override("panel", lit)
	for child: Node in chip.get_children():
		chip.remove_child(child)
		child.queue_free()
	chip.add_child(ControlsHint.cap("press a key", KEY_TALL, 12, true))
	_say("press the key for %s; Esc keeps %s" % [Keymap.words(action),
		Keymap.listed(action) if Keymap.key_of(action) != 0 else "it with none"])


## The key pressed while one is being set: that action's, unless it is
## another's or not to be set, which is said and nothing changes.
func _take_key(key: InputEventKey) -> void:
	if key.keycode in [KEY_SHIFT, KEY_CTRL, KEY_META, KEY_ALT, KEY_CAPSLOCK]:
		return
	var action: String = _setting["action"]
	_setting = {}
	# Lines whose own words stand on both sides of the action's, so no other
	# line can be taken for one: "%s kept" took any line ending in "kept",
	# and drew "the style could not be behalten" (langfix).
	if key.keycode == KEY_ESCAPE:
		_say("the key for %s stays as it was" % Keymap.words(action))
		_fill()
		return
	var accel: int = 0 if key.keycode == KEY_BACKSPACE else Keymap.accel_of(key)
	var trouble: String = Keymap.bind(action, accel)
	if not trouble.is_empty():
		var kept: String = Keymap.listed(action)
		_say(("the key for %s stays %s: %s" % [Keymap.words(action), kept, trouble]) if not kept.is_empty()
			else ("there is still no key for %s: %s" % [Keymap.words(action), trouble]))
		_fill()
		return
	_say("%s is now %s" % [Keymap.words(action),
		Keymap.listed_key(accel) if accel != 0 else "with no key"])
	_keys_changed()


## Two columns where the sheet is wide enough for them, else one.
func _columns() -> int:
	return 2 if size.x >= TWO_COLUMNS else 1


## Under this many units across (a phone's sheet), each row is two lines:
## its keys and pointer, then what it does across the whole width. Beside a
## key column 178 wide, the words had 140 points of a 390 phone and "select;
## with a part in hand, put it down" ran to seven or eight lines (polish1).
const STACKED := 600.0
## Whether the rows were laid out stacked ([method _fill]).
var _stacked: bool = false


func _stacks() -> bool:
	return size.x > 0.0 and size.x < STACKED


## Whether [param binding]'s keys, words or section say every one of
## [param words], or the words of the submenus its commands are in: "cut
## away" finds A box, A sphere and A cylinder, in View, Cut away by (words6).
static func _says(binding: ControlsHint.Binding, words: PackedStringArray) -> bool:
	var said: String = (" ".join(binding.keys) + " " + binding.verb + " " + binding.section).to_lower()
	for action: String in binding.actions:
		said += " " + str(_within(action)[0])
	for word: String in words:
		if not said.contains(word):
			return false
	return true


# ── words6: the submenus a command is in ──────────────────────────────────

## A command a submenu holds -> [the words of every submenu it is in, lower
## case ("cut away by"), the words of the one that holds it ("Cut away by")].
## Made at its first read, from the menus as Shell lists them.
static var _submenus_of: Dictionary = {}


static func _within(action: String) -> Array:
	if _submenus_of.is_empty():
		for menu: Array in Shell.MENUS:
			_note_within(menu[1], "", "", _submenus_of)
	return _submenus_of.get(action, ["", ""])


static func _note_within(items: Array, path: String, holder: String, into: Dictionary) -> void:
	for item: String in items:
		if item == "-":
			continue
		if item.begins_with(">"):
			var kind: String = item.substr(1)
			var named: String = str(Shell.SUBMENU_WORDS.get(kind, ""))
			_note_within(Shell.SUBMENUS.get(kind, []), (path + " " + named.to_lower()).strip_edges(),
				named, into)
		elif not holder.is_empty() and not into.has(item):
			into[item] = [path, holder]


## A row's words for a command a submenu holds, said whole where they finish
## the submenu's: "A box", in Cut away by, is "Cut away by a box" on the
## sheet, where no menu above it says what a box does. A command's own words
## everywhere else, "Grow it a plate" too.
static func _said_whole(action: String, words: String) -> String:
	var holder: String = str(_within(action)[1])
	if not holder.ends_with(" by") or not (words.begins_with("A ") or words.begins_with("An ")):
		return words
	return "%s %s" % [holder, words[0].to_lower() + words.substr(1)]


## The list's own sections, for the keys the menus show that it does not
## name, by the menu they are in.
const MENU_SECTIONS: Dictionary = {"File": "Panels", "Edit": "Building", "View": "The view",
	"Build": "Building", "Make": "Building", "Tools": "Building", "Help": "Panels"}

## The colour keys' section (ColourKeys), last.
const COLOURS := "Colours: click a favourite's colour to change it"


## Every row the sheet has: the controls list (ControlsHint.for_keyboard),
## then each key a menu shows that the list does not name, in the menu's
## words, in the list's section for that menu.
func bindings() -> Array[ControlsHint.Binding]:
	var listed: Array[ControlsHint.Binding] = ControlsHint.for_keyboard()
	if shell == null:
		return listed
	var named: Dictionary = {}
	for binding: ControlsHint.Binding in listed:
		for n: int in binding.keys.size():
			named[binding.actions[n] if not binding.actions[n].is_empty()
				else binding.keys[n].to_lower()] = true
	var extra: Dictionary = {}   # section -> Array[Binding]
	for menu: Array in Shell.MENUS:
		for name: String in _commands_in(menu[1]):
			var command: Shell.Command = shell.command(name)
			if command == null or named.has(name):
				continue
			if not shell.assistant_shown and name in Shell.ASSISTANT_COMMANDS:
				continue
			named[name] = true
			var words: String = _said_whole(name, command.words.trim_suffix("…"))
			# A name keeps its capitals: "LEGO® Pick a Brick list", "BrickLink
			# wanted list", never "lEGO®" (keys2).
			var first: String = words.get_slice(" ", 0)
			if first.substr(1) == first.substr(1).to_lower():
				words = words[0].to_lower() + words.substr(1)
			var binding := ControlsHint.keyed([name], words)
			binding.section = MENU_SECTIONS.get(menu[0], "Panels")
			if not extra.has(binding.section):
				extra[binding.section] = []
			(extra[binding.section] as Array).append(binding)
	# Each after the list's own rows of its section.
	var out: Array[ControlsHint.Binding] = []
	var section: String = ""
	for binding: ControlsHint.Binding in listed:
		if binding.section != section and extra.has(section):
			out.append_array(extra[section])
			extra.erase(section)
		section = binding.section
		out.append(binding)
	for rest: String in extra:
		out.append_array(extra[rest])
	for action: String in ColourKeys.ACTIONS:
		var binding := ControlsHint.keyed([action], colour_words(action))
		binding.section = COLOURS
		out.append(binding)
	return out


## What a colour key's row says: the colour it paints, and whose it is.
## "paint Black, favourite 1"; "paint Red, the model's most used (52)".
func colour_words(action: String) -> String:
	var n: int = ColourKeys.place(action) + 1
	if action.begins_with(ColourKeys.FAVOURITE):
		return "paint %s, favourite %d" % [_colour_name(ColourKeys.favourites()[n - 1]), n]
	if shell == null or shell.world == null:
		return ColourKeys.words(action)
	var used: Array = ColourKeys.most_used(shell.world, shell.store.scenery)
	if n > used.size():
		return "the model's %s colour: it has %d" % [ColourKeys.nth(n), used.size()]
	var whose: String = "the model's most used" if n == 1 else "its %s" % ColourKeys.nth(n)
	return "paint %s, %s (%d)" % [_colour_name(int(used[n - 1][0])), whose, int(used[n - 1][1])]


func _colour_name(code: int) -> String:
	if shell == null or shell.library == null or not shell.library.colors.has(code):
		return "colour %d" % code
	return shell.library.color(code).name


## The commands of a menu, its submenus' too.
static func _commands_in(items: Array) -> Array[String]:
	var out: Array[String] = []
	for item: String in items:
		if item == "-":
			continue
		if item.begins_with(">"):
			out.append_array(_commands_in(Shell.SUBMENUS.get(item.substr(1), [])))
		else:
			out.append(item)
	return out


func _heading(text: String, after_something: bool) -> Control:
	var heading := Label.new()
	heading.text = text
	# The theme's, light or dark: drawn in the dark panel's grey, a light
	# Settings showed its words faint on white (panels, 12-06).
	heading.theme_type_variation = &"SectionHeader"
	# Room above every heading but the first, so a section reads as a
	# group rather than as one more row.
	if after_something:
		var spaced := MarginContainer.new()
		spaced.add_theme_constant_override("margin_top", 8)
		spaced.add_child(heading)
		return spaced
	return heading


## Keys, the pointer it shows, and what it does.
func _row(binding: ControlsHint.Binding, density: float) -> Control:
	# At a desk: keys right-aligned in their column, the pointer, the words.
	# Stacked (_stacks): the keys and the pointer on one line from the left,
	# the words under them across the whole width.
	var row: BoxContainer = VBoxContainer.new() if _stacked else HBoxContainer.new()
	row.add_theme_constant_override("separation", BwTokens.space("s1") if _stacked else 10)
	var line: BoxContainer = row
	if _stacked:
		line = HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		row.add_child(line)

	var keys := HBoxContainer.new()
	keys.alignment = BoxContainer.ALIGNMENT_BEGIN if _stacked else BoxContainer.ALIGNMENT_END
	keys.custom_minimum_size = Vector2(0.0 if _stacked else KEYS_WIDE, 0)
	keys.add_theme_constant_override("separation", 6)
	for n: int in binding.keys.size():
		var key: String = binding.keys[n]
		var action: String = binding.actions[n]
		var drawn: Control = ControlsHint.draw_key(key, KEY_TALL, 12, density)
		if not action.is_empty() and Keymap.settable(action):
			drawn = _settable(drawn, action, key)
		# The words are still there for anyone who wants them, under
		# the pointer: a picture of a mouse is quicker to read than
		# "middle-drag" and slower to be sure of.
		drawn.tooltip_text = key
		if drawn.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			drawn.mouse_filter = Control.MOUSE_FILTER_PASS
		keys.add_child(drawn)
	line.add_child(keys)

	var pointer := CenterContainer.new()
	pointer.custom_minimum_size = Vector2(POINTER_WIDE, KEY_TALL)
	var colour_key: String = binding.actions[0] if binding.actions.size() > 0 else ""
	if ColourKeys.owns(colour_key):
		var swatch: Control = _colour_swatch(colour_key)
		if swatch != null:
			pointer.add_child(swatch)
	elif not binding.cursor.is_empty() and Cursors.HOTSPOTS.has(binding.cursor):
		var picture: TextureRect = Icons.picture(
			Icons.CURSORS + binding.cursor + ".svg", POINTER_TALL, density)
		picture.tooltip_text = "the pointer that says so"
		picture.mouse_filter = Control.MOUSE_FILTER_PASS
		pointer.add_child(picture)
	line.add_child(pointer)

	var verb := Label.new()
	# A row a sentence, a capital first: half the list began lowercase, the
	# keys' own actions' words ("turn the other way"), which the hint strip
	# says in grey after its key (uxaudit6 #9).
	verb.text = _sentence(binding.verb)
	verb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	verb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	verb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(verb)
	return row


## A colour key's colour, in the pointer's column: a favourite's a button
## that opens the colours to choose another from ([method _choose_colour]),
## the model's most used only shown. None for a place the model has no
## colour in.
func _colour_swatch(action: String) -> Control:
	if shell == null or shell.library == null:
		return null
	var code: int = ColourKeys.colour_of(action, shell.world, shell.store.scenery)
	if code < 0 or not shell.library.colors.has(code):
		return null
	var swatch := PartsBin.Swatch.new(shell.library.color(code))
	swatch.toggle_mode = false
	# Edged, or Black is lost on the sheet's own near-black.
	var edged := PanelContainer.new()
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(0, 0, 0, 0)
	edge.border_color = Color(1, 1, 1, 0.35)
	edge.set_border_width_all(1)
	edge.set_corner_radius_all(2)
	edged.add_theme_stylebox_override("panel", edge)
	edged.mouse_filter = Control.MOUSE_FILTER_PASS
	edged.add_child(swatch)
	var n: int = ColourKeys.place(action) + 1
	if not action.begins_with(ColourKeys.FAVOURITE):
		swatch.focus_mode = Control.FOCUS_NONE
		swatch.disabled = true
		swatch.tooltip_text = "%s, the model's %s most used" % [_colour_name(code), ColourKeys.nth(n)]
		return edged
	swatch.name = "favourite_%d" % n
	swatch.tooltip_text = "%s: click to choose favourite %d's colour" % [_colour_name(code), n]
	swatch.accessibility_name = "Favourite %d, %s. Choose its colour" % [n, _colour_name(code)]
	swatch.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	swatch.pressed.connect(func() -> void: _choose_colour(n - 1, swatch))
	return edged


## The colours made now (PartLibrary.is_current), as the palette orders
## them, for favourite [param n] (0 to 9): a click on one makes it that.
var _chooser: PopupPanel


func _choose_colour(n: int, beside: Control) -> void:
	if _chooser != null:
		_chooser.queue_free()
	_chooser = PopupPanel.new()
	_chooser.name = "favourite_chooser"
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_chooser.add_child(column)
	var title := Label.new()
	title.text = "Favourite %d" % (n + 1)
	title.add_theme_font_size_override("font_size", 12)
	column.add_child(title)
	var flow := FlowContainer.new()
	flow.custom_minimum_size = Vector2(PartsBin.Swatch.SIZE * 16 + 2 * 15, 0)
	flow.add_theme_constant_override("h_separation", 2)
	flow.add_theme_constant_override("v_separation", 2)
	column.add_child(flow)
	var chosen: int = ColourKeys.favourites()[n]
	var offered: Array[PartLibrary.BrickColor] = []
	for code: int in shell.library.colors:
		if code in ColourKeys.NOT_A_COLOUR or not (shell.library.is_current(code) or code == chosen):
			continue
		offered.append(shell.library.color(code))
	offered.sort_custom(PartsBin._in_palette_order)
	for color: PartLibrary.BrickColor in offered:
		var swatch := PartsBin.Swatch.new(color)
		swatch.set_pressed_no_signal(color.code == chosen)
		swatch.tooltip_text = color.name
		var code: int = color.code
		swatch.pressed.connect(func() -> void:
			_chooser.hide()
			ColourKeys.set_favourite(n, code)
			_say("favourite %d is now %s" % [n + 1, color.name])
			_keys_changed())
		flow.add_child(swatch)
	add_child(_chooser)
	var under: Vector2 = beside.get_screen_position() + Vector2(0.0, beside.size.y + 4.0)
	_chooser.popup(Rect2i(Vector2i(under), Vector2i.ZERO))
	# Its colours wrap once it has its width: then kept inside the window,
	# over the swatch where the window ends under it.
	await LaidOut.settled(self)
	if _chooser == null or not _chooser.visible:
		return
	_chooser.reset_size()
	var room: Vector2 = get_viewport().get_visible_rect().size
	# By its face, the panel it draws: its window reaches past that by its
	# shadow's room, and placed by the window it stood 12 right of and 6
	# below the swatch (BwMenu.face_of, loose410).
	var shade: Array[float] = BwMenu.shade_of(_chooser)
	var tall: Vector2 = BwMenu.face_of(_chooser).size
	var at: Vector2 = under
	at.x = clampf(at.x, 4.0, maxf(room.x - tall.x - 4.0, 4.0))
	if at.y + tall.y > room.y - 4.0:
		at.y = maxf(beside.get_screen_position().y - tall.y - 4.0, 4.0)
	_chooser.position = Vector2i((at - Vector2(shade[0], shade[1])).round())


func _toggle(column: VBoxContainer, text: String, why: String,
		on: bool, set_it: Callable) -> CheckButton:
	var box: CheckButton = _switch(column, text, why, on)
	box.toggled.connect(func(pressed: bool) -> void:
		set_it.call(pressed)
		ViewPrefs.keep()
		# The list above says what the middle button does, so it is
		# wrong the moment that changes.
		_fill()
		changed.emit())
	return box


## Settings, Invert zoom direction (ViewPrefs.invert_zoom).
var invert_zoom: CheckButton


## The navigation preset: how the mouse looks round the model, after the
## program a person comes from (ViewPrefs). Studio's is the default.
var preset_choice: OptionButton


func _presets(column: VBoxContainer) -> void:
	preset_choice = OptionButton.new()
	preset_choice.focus_mode = Control.FOCUS_NONE
	for name: String in ViewPrefs.PRESETS:
		preset_choice.add_item(ViewPrefs.preset_name(name))
	preset_choice.select(ViewPrefs.PRESETS.find(ViewPrefs.preset))
	_setting_row(column, "Navigate like", preset_choice)
	var words: Label = _setting_rows[-1][0]
	# What the mouse does under the preset chosen, as its tooltip.
	var say := func() -> void:
		var tip: String = {
			"studio": "BrickLink Studio: right-drag turns, middle-drag or shift and right-drag slides, the wheel zooms to the pointer.",
			"blender": "Blender: middle-drag turns, shift and middle-drag slides; the right button turns too.",
			"mecabricks": "Mecabricks: a left drag on empty space turns, right-drag slides, middle-drag zooms.",
		}[ViewPrefs.preset]
		preset_choice.tooltip_text = tip
		words.tooltip_text = tip
	say.call()
	preset_choice.item_selected.connect(func(index: int) -> void:
		ViewPrefs.use(ViewPrefs.PRESETS[index])
		ViewPrefs.keep()
		say.call()
		# The list above says what each button does, so it is wrong the
		# moment that changes.
		_fill()
		changed.emit())
	# And the keys, after the same programs (Keymap): the keys sheet has
	# the same choice, and sets single keys.
	var keys_row := HBoxContainer.new()
	keys_choice_settings = _keys_like(keys_row)
	keys_row.remove_child(keys_choice_settings)
	keys_row.free()
	_setting_row(column, "Keys like", keys_choice_settings,
		"Whose keys these are: Brickworks', or those of the program you come from")


## Settings, Look, Theme (ThemeChoice): System, Light or Dark, the site's
## one choice in a browser.
var theme_choice: BwSegmented
## Settings, Interface size and Reduce motion (ShellPrefs): for eyes that
## want the words bigger, and for anyone whom motion on a screen makes ill.
var interface_choice: OptionButton
var reduce_motion: CheckButton
## Settings, Language (Language): English, German, French or Spanish, each
## named in its own words, on Interface size's line.
var language_choice: OptionButton


func _theme(column: VBoxContainer) -> void:
	# In English: each segment says its word as it draws it, in a language
	# chosen later too.
	var words := PackedStringArray(ThemeChoice.WORDS)
	theme_choice = BwSegmented.make(words, ThemeChoice.CHOICES.find(ThemeChoice.chosen()), tr("Theme"))
	theme_choice.names = PackedStringArray(["theme_system", "theme_light", "theme_dark"])
	theme_choice.changed.connect(func(index: int) -> void:
		ThemeChoice.choose(ThemeChoice.CHOICES[index])
		changed.emit())
	# Chosen elsewhere (the command search, the site in another tab): shown.
	# A method, never a lambda: a static's signal holding another script's
	# lambda aborts the app at quit (quitcrash).
	ThemeChoice.kept().changed.connect(_show_theme)
	_setting_row(column, "Theme", theme_choice, "System follows your computer's light or dark; "
		+ "in a browser the site and the app share one choice")


func _show_theme() -> void:
	if theme_choice != null:
		theme_choice.selected = ThemeChoice.CHOICES.find(ThemeChoice.chosen())


func _interface(column: VBoxContainer) -> void:
	interface_choice = OptionButton.new()
	interface_choice.focus_mode = Control.FOCUS_NONE
	for size: float in ShellPrefs.INTERFACE_SIZES:
		interface_choice.add_item("%d%%" % roundi(size * 100.0))
	interface_choice.select(_interface_index())
	interface_choice.item_selected.connect(func(index: int) -> void:
		ShellPrefs.put("interface_size", ShellPrefs.INTERFACE_SIZES[index])
		interface_sized.emit()
		changed.emit())
	_setting_row(column, "Interface size", interface_choice, "The words and the controls drawn smaller or bigger")
	reduce_motion = _toggle(column, "Reduce motion",
		"No build animation, no shimmer, and the view moves without gliding.",
		ShellPrefs.reduce_motion(),
		func(on: bool) -> void: ShellPrefs.put("reduce_motion", on))


## Settings, Language (Language): each named in its own words whatever the
## language in use, as a person looking for theirs reads it.
func _language(column: VBoxContainer) -> void:
	language_choice = OptionButton.new()
	language_choice.focus_mode = Control.FOCUS_NONE
	language_choice.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for choice: Array in Language.CHOICES:
		language_choice.add_item(str(choice[1]))
	language_choice.select(Language.codes().find(Language.current()))
	language_choice.item_selected.connect(func(index: int) -> void:
		Language.choose(Language.codes()[index])
		changed.emit())
	_setting_row(column, "Language", language_choice)


## Settings, Say when a long job is done (DoneNote).
var done_note: CheckButton


func _done_note_choice(column: VBoxContainer) -> void:
	done_note = _switch(column, "Say when a long job is done",
		"A design, a Best render, the render queue or a build video "
		+ "that finishes while you are in another window: the window asks for your "
		+ "attention, or in a browser, a notification says so.", DoneNote.wanted())
	done_note.toggled.connect(func(on: bool) -> void:
		DoneNote.want(on)
		changed.emit())


## Settings › General's Add to apps menu, for an AppImage's or an unpacked
## .tar.xz's copy (DesktopEntry.can_add), with what it does or how it went
## under it. The bell offers it from a first start until it is answered; a
## person who said Not now, or whose menu lost it, had only a terminal flag
## (desktopwalk2 L4). null where it cannot add itself.
var apps_menu: Button
var _apps_menu_said: Label


func _apps_menu_row(column: VBoxContainer) -> void:
	if OS.has_feature("web") or not DesktopEntry.can_add():
		return
	apps_menu = Button.new()
	apps_menu.name = "settings_apps_menu"
	apps_menu.text = "Add to apps menu"
	apps_menu.theme_type_variation = &"QuietButton"
	apps_menu.alignment = HORIZONTAL_ALIGNMENT_LEFT
	apps_menu.tooltip_text = "Your .ldr, .mpd and .io files and brickworks links then open in Brickworks"
	apps_menu.pressed.connect(func() -> void:
		DesktopEntry.offered()
		Notices.drop("apps_menu")
		_say_apps_menu(DesktopEntry.install()))
	column.add_child(apps_menu)
	_apps_menu_said = _help(column)
	_say_apps_menu()


## Under Add to apps menu: why it could not when [param why] says, else
## whether Brickworks is in the menu now, else what it does.
func _say_apps_menu(why: String = "") -> void:
	if apps_menu == null:
		return
	if not why.is_empty():
		_apps_menu_said.text = "%s: %s" % [tr("Couldn't add Brickworks to your apps menu"), why]
	elif DesktopEntry.installed():
		_apps_menu_said.text = tr("Brickworks is in your apps menu")
	else:
		_apps_menu_said.text = tr(apps_menu.tooltip_text)


## Settings, Sound and touch: its row in the list, its section's page.
var sound_open: Button
var sound: SoundSettings
## Settings › Shops: the builder's own BrickLink keys (buyparts).
var shops: ShopSettings
var _sound_page: VBoxContainer


## Whether sound is on, said by its row's tooltip.
func _say_sound() -> void:
	if sound_open != null:
		sound_open.tooltip_text = "Sound and touch: on…" if FeelAudio.on() else "Sound and touch: off…"


## The Sound and touch section shown, or General's.
func _show_sound(on: bool) -> void:
	_show_section("sound" if on else "general")


## Settings opened at its Sound and touch page (Tools, Sound and touch…,
## the status line's speaker).
func open_sound() -> void:
	open()
	_show_sound(true)


## Settings, Updates: Automatic, Ask first or Off (Updater.MODES), on the
## desktop, with Check for updates beside; and on either, which version this
## is and What's new.
var updates_choice: OptionButton
var _updates_said: Label
var check_updates: Button
var whats_new: Button
## Settings, Updates, Send crash reports (CrashReport), on the desktop.
var crash_reports: CheckButton
## What each of Updater.MODES means, in a line under the choice.
const UPDATES_MEAN: Dictionary = {
	"auto": "A new version downloads by itself and goes in as Brickworks quits.",
	"ask": "Says when a new version is out, and asks before it goes in.",
	"off": "Asks nothing: Check for updates looks when you want.",
}


## Which build this is and when it went out. The owner, looking at the live
## site, had no way to tell when it had last been deployed; the deploy writes
## version.json beside the build, and this reads it. A downloaded desktop
## build says its version and the release it came from (BuildInfo), so a
## report about it can say which one. And on the desktop, how it is kept up
## to date (Updater); on the web, that it always is.
func _updates_page(page: VBoxContainer) -> void:
	_version = Label.new()
	_version.text = BuildInfo.version()
	_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_version.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_setting_row(page, "Version", _version)
	_build_said = _help(page, _build_words())
	_build_said.visible = not _build_said.text.is_empty()
	if OS.has_feature("web"):
		_help(page, "The web app is always the newest: it updates as the page loads.")
		_read_version.call_deferred()
	else:
		updates_choice = OptionButton.new()
		updates_choice.focus_mode = Control.FOCUS_NONE
		for chosen: String in Updater.MODES:
			# "Automatic" has an entry of its own here, beside the Graphics choice's.
			updates_choice.add_item(tr(str(Updater.MODE_WORDS[chosen]), "updates"))
		updates_choice.select(Updater.MODES.find(Updater.mode()))
		_setting_row(page, "Updates", updates_choice, "Automatic downloads a new version and puts it in "
			+ "as Brickworks quits. Ask first says it is out. Off asks nothing until Help, Check for updates.")
		_updates_said = _help(page)
		_say_updates()
		updates_choice.item_selected.connect(func(index: int) -> void:
			Updater.choose(Updater.MODES[index])
			_say_updates()
			changed.emit())
		# The web's page tells its crashes as they happen; the desktop app
		# tells its own at the next start (CrashReport).
		crash_reports = _switch(page, "Send crash reports",
			"When Brickworks crashes, the next start sends the error and the app's last lines to the "
			+ "people who make it: never a model, a name or what you typed, and your home folder and "
			+ "user name are taken out first.", bool(ShellPrefs.value("crash_reports")))
		# Said under it too, not only in its tooltip: desktopwalk found the
		# switch with no line saying what it sends (12-15), and the bell's
		# line after a crash points here.
		_help(page, crash_reports.tooltip_text)
		crash_reports.toggled.connect(func(on: bool) -> void:
			ShellPrefs.put("crash_reports", on)
			changed.emit())
	# A flow, so on a phone's sheet at Interface size 150% the two wrap
	# rather than hold Settings past the window (phonelook2).
	var row := HFlowContainer.new()
	row.theme_type_variation = &"ButtonFlow"
	page.add_child(row)
	if not OS.has_feature("web"):
		# Help, Check for updates…, the command itself; Settings put away for
		# what it says.
		check_updates = Button.new()
		check_updates.text = "Check for updates"
		check_updates.tooltip_text = "Ask now whether a newer Brickworks is out"
		check_updates.pressed.connect(func() -> void:
			if shell != null and shell.can("check_updates"):
				visible = false
				shell.run("check_updates"))
		row.add_child(check_updates)
	# The site's changelog, in the browser (a tab of its own on the web).
	whats_new = Button.new()
	whats_new.text = "What's new"
	whats_new.theme_type_variation = &"QuietButton"
	whats_new.tooltip_text = "Every release and what it changed, on the site"
	whats_new.pressed.connect(func() -> void: Outside.open_link(Deployment.api_base() + "/changelog"))
	row.add_child(whats_new)


## The line under Version: the release and its date, or a development build.
## In a browser, the build and when it went out, once version.json is read.
## In English, said by the line as it draws it (and again in a language
## chosen after: said here, German stayed German in French, langsweep2).
static func _build_words() -> String:
	if BuildInfo.is_release():
		return "Released %s (%s)" % [str(BuildInfo.stamp().get("date", "")),
			str(BuildInfo.stamp().get("commit", ""))]
	if OS.has_feature("web"):
		return ""
	return "Development build"


func _say_updates() -> void:
	if _updates_said != null and updates_choice != null:
		_updates_said.text = str(UPDATES_MEAN.get(Updater.mode(), ""))


func _interface_index() -> int:
	var at: float = ShellPrefs.interface_size()
	var best: int = 0
	for index: int in ShellPrefs.INTERFACE_SIZES.size():
		if absf(ShellPrefs.INTERFACE_SIZES[index] - at) \
				< absf(ShellPrefs.INTERFACE_SIZES[best] - at):
			best = index
	return best


## What a new model stands on (ModelFloor.preferred): New, and a file of
## Brickworks' own from before floors. Each model's own floor is View, Floor.
var new_floor: FloorPicker


func _new_floor(column: VBoxContainer) -> void:
	new_floor = FloorPicker.new()
	new_floor.with_part = false
	column.add_child(new_floor)
	# Its kind and its baseplate's colour as this page's rows, each named.
	for row: HBoxContainer in new_floor.as_setting_rows("New models start on", "Baseplate colour"):
		_setting_rows.append([row.get_child(0) as Label, row.get_child(1) as Control])
	var words: Label = _setting_rows[-2][0]
	words.tooltip_text = ("A baseplate, a grid on the ground like Studio's, or nothing, as a car "
		+ "stands on a table. Each model keeps its own: View, Floor.")
	new_floor.show_floor(ModelFloor.preferred(), false)
	new_floor.picked.connect(func(chosen: ModelFloor) -> void:
		ModelFloor.prefer(chosen)
		changed.emit())


## Settings, Assistant (AI): one switch, Show the assistant, kept on this
## device and in a browser shared with the site (ShellPrefs.assistant_shown);
## off, the first visit's, is building by hand only. Off, nothing of AI is
## anywhere in the window but this switch, and the connector is off with it;
## on, its AI page is one link more (NEXTGEN point 6: quiet, opt-in).
## A check and a flow name the switch by what a click on it does: it is
## assistant_on while off and assistant_off while on (controls_by_name).
var assistant_on: CheckButton
var _assistant_note: Label
var _ai_row: HBoxContainer


func _assistant(column: VBoxContainer) -> void:
	assistant_on = _switch(column, "Show the assistant",
		"Claude designs and changes parts when you ask, in a column on the right",
		ShellPrefs.assistant_shown())
	_assistant_note = _help(column)
	_ai_row = HBoxContainer.new()
	_ai(_ai_row)
	column.add_child(_ai_row)
	_show_assistant_choice()
	assistant_on.toggled.connect(func(on: bool) -> void:
		if on != ShellPrefs.assistant_shown():
			assistant_chosen.emit(on)
		_show_assistant_choice())


func _show_assistant_choice() -> void:
	var on: bool = ShellPrefs.assistant_shown()
	assistant_on.set_pressed_no_signal(on)
	_assistant_note.text = ("On your own Claude plan or API key; Brickworks bills nothing." if on
		else "Off, you build by hand only: no assistant and no AI anywhere in the window.")
	# Who designs, and its page: only while the assistant is on.
	_ai_row.visible = on


## Settings, Graphics (GraphicsMode), on the desktop: the full mode, the
## simpler one, or whichever these graphics can run, from the next start.
## On the keys' line, as Language is on Interface size's: a row of its own
## cost the settings their fit at 100% (a11y_size). What each choice means
## is its tooltip; the note under it shows only what a person must see: the
## simpler mode in use, and why, or a choice that waits for the next start.
var graphics_choice: OptionButton
var _graphics_note: Label
var _graphics_at_start: String = ""


func _graphics(column: VBoxContainer) -> void:
	graphics_choice = OptionButton.new()
	graphics_choice.focus_mode = Control.FOCUS_NONE
	for item: String in ["Automatic", "Full", "Simpler"]:
		graphics_choice.add_item(item)
	_graphics_at_start = GraphicsMode.chosen()
	graphics_choice.select(GraphicsMode.CHOICES.find(_graphics_at_start))
	_setting_row(column, "Graphics", graphics_choice)
	_graphics_note = Label.new()
	_graphics_note.theme_type_variation = &"FieldHelp"
	_graphics_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_graphics_note)
	_say_graphics()
	graphics_choice.item_selected.connect(func(index: int) -> void:
		GraphicsMode.choose(GraphicsMode.CHOICES[index])
		_say_graphics()
		changed.emit())


func _say_graphics() -> void:
	var choice: String = GraphicsMode.chosen()
	var text: String
	if choice == "full":
		text = "Always the full mode. Graphics that cannot run it may close Brickworks as it starts."
	elif choice == "simpler":
		text = "Always the simpler mode: no path tracing, and no light bounced between the parts."
	elif not GraphicsMode.simpler():
		text = ("Automatic: the full mode here. Graphics that cannot run it get the simpler one, "
			+ "without path tracing or light bounced between the parts.")
	elif GraphicsMode.why().is_empty():
		text = ("Automatic: the simpler mode, which these graphics need. No path tracing, and no "
			+ "light bounced between the parts.")
	else:
		text = ("Automatic: the simpler mode, which these graphics need (%s). No path tracing, "
			+ "and no light bounced between the parts.") % GraphicsMode.why()
	graphics_choice.tooltip_text = text
	var waits: bool = choice != _graphics_at_start
	if waits:
		text += "\nFrom the next start."
	_graphics_note.text = text
	_graphics_note.visible = waits or GraphicsMode.simpler()


## Settings, AI: the page, and the link to it, which says who designs now.
var ai: AiSettings
var ai_open: LinkButton
var _ai_page: ScrollContainer
var _back: LinkButton
## The keys sheet: its box, its list, and what it says when nothing is found.
var _keys: ScrollContainer
var _find: LineEdit
## The box's row, with whose keys these are beside it, and what setting a
## key did.
var _find_row: HBoxContainer
var _said: Label
## The keys' preset (Keymap) on the sheet, and the way back to it alone.
var keys_choice: OptionButton
var keys_reset: LinkButton
## Settings' own, beside the navigation preset: the same choice.
var keys_choice_settings: OptionButton
## The action whose key is being set, and its chip: empty when none is.
var _setting: Dictionary = {}

const HOW_TO_SET := "Click a key to set your own; Esc keeps it, Backspace leaves it with none."
var _none: Label


func _ai(row: HBoxContainer) -> void:
	ai_open = LinkButton.new()
	ai_open.accessibility_name = "AI: who designs, provider, model and key"
	ai_open.tooltip_text = "Claude, or another AI on your own API key: its provider, model and key"
	ai_open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ai_open.pressed.connect(func() -> void: _show_ai(true))
	row.add_child(ai_open)
	_show_designer()


## The link's words: AI, and who designs ("AI: Claude…", "AI: gpt-6.1-sol…").
func _show_designer() -> void:
	if ai_open == null:
		return
	var kept: Dictionary = ProviderSettings.chosen()
	ai_open.text = "AI: %s…" % ("Claude" if ProviderSettings.who() == ProviderSettings.WHO_CLAUDE
		else str(kept["model"]) if not str(kept["model"]).is_empty() else "no model chosen")


## The AI page in place of the settings, or back.
func _show_ai(on: bool) -> void:
	if not on:
		_show_section("assistant")
		_show_designer()
		return
	if section_shown.is_empty() or not _on_phone():
		section_shown = "assistant"
	BwSegmented.press_only(_section_rows["assistant"] as Button)
	_settings.visible = false
	_ai_page.visible = true
	_lay_out_face()
	ai.show_kept()
	(ai.who_key if ai.who_key.button_pressed else ai.who_claude).grab_focus.call_deferred()


## Settings opened at its AI page.
func open_ai() -> void:
	open()
	_show_ai(true)


## "keys" (the sheet) or "settings".
var _face: String = "settings"


func _show_face(face: String) -> void:
	var keys: bool = face == "keys"
	_find_row.visible = keys
	_said.visible = keys
	_setting = {}
	_keys.visible = keys
	_none.visible = false
	_settings_face.visible = not keys
	_ai_page.visible = false
	var was: String = _face
	_face = face
	_lay_out_face()
	if face != was:
		face_changed.emit()


## How wide and how tall the face showing would like to be (Main._inset).
func wide() -> float:
	return SHEET_WIDE if _face == "keys" else WIDE


func tall() -> float:
	return SHEET_TALL if _face == "keys" else TALL


## Settings, Updates, Version: the number, and the line under it saying which
## build (_build_words).
var _version: Label
var _build_said: Label


func _read_version() -> void:
	# Beside the build, which is not beside the page: brickworks.diy/app is
	# served from /b/<sha>/, and the page names the engine there. Resolved
	# against the page itself, this asked /version.json and found nothing.
	var where: Variant = JavaScriptBridge.eval(
		"new URL('version.json', new URL(GODOT_CONFIG.executable, location.href)).href")
	if typeof(where) != TYPE_STRING:
		return
	var got: Array = await PageFetch.ask(self, str(where))
	if int(got[0]) != HTTPRequest.RESULT_SUCCESS or int(got[1]) != 200:
		return
	var parsed: Variant = JSON.parse_string((got[3] as PackedByteArray).get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	# In the reader's own time zone, which only the browser knows.
	var when: Variant = JavaScriptBridge.eval(
		"new Date(%s).toLocaleString(undefined, {dateStyle: 'medium', timeStyle: 'short'})"
		% JSON.stringify(str(parsed.get("deployed", ""))))
	_build_said.text = "Build %s, out %s." % [str(parsed.get("commit", "?")),
		str(when) if typeof(when) == TYPE_STRING else str(parsed.get("deployed", "?"))]
	_build_said.visible = true


## Settings.
func open() -> void:
	if keys_choice_settings != null:
		keys_choice_settings.select(Keymap.PRESETS.find(Keymap.preset()))
	if new_floor != null:
		new_floor.show_floor(ModelFloor.preferred(), false)
	if assistant_on != null:
		_show_assistant_choice()
	if interface_choice != null:
		interface_choice.select(_interface_index())
		reduce_motion.set_pressed_no_signal(ShellPrefs.reduce_motion())
		done_note.set_pressed_no_signal(DoneNote.wanted())
		language_choice.select(Language.codes().find(Language.current()))
	if updates_choice != null:
		updates_choice.select(Updater.MODES.find(Updater.mode()))
	if crash_reports != null:
		crash_reports.set_pressed_no_signal(bool(ShellPrefs.value("crash_reports")))
	_say_apps_menu()
	_show_face("settings")
	_show_designer()
	_fill()
	HudFront.show_panel(self)
	# General first; on a phone the list first, as a phone's settings open
	# (shown, it is in the dialog or the sheet the window has).
	_show_section("" if _on_phone() else "general")


## Settings opened at the section [param id] ("look", "assistant"…), as a
## person opens it and picks that section in its list: one of SECTIONS' ids
## or SECTION_WORDS (a link's "appearance"), else General.
func open_at(id: String) -> void:
	open()
	id = str(SECTION_WORDS.get(id.to_lower(), id.to_lower()))
	_show_section(id if _section_pages.has(id) else "general")


## The keys sheet, its box empty and the letters typed going into it. Not
## on a touchscreen, where the box would bring up a keyboard over the keys.
func open_keys() -> void:
	_find.text = ""
	_show_face("keys")
	_find.visible = not TouchTools.wanted()
	keys_choice.select(Keymap.PRESETS.find(Keymap.preset()))
	keys_reset.visible = not Keymap.own().is_empty()
	_said.text = HOW_TO_SET
	_fill()
	HudFront.show_panel(self)
	if _find.visible:
		_find.grab_focus.call_deferred()


## Its controls, for the page to find (Main._tell_page).
func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	# Its close is its dialog's ×, by the name a check pressed its Close by.
	var held: BwPanel = BwPanel.of(self)
	var close: Button = held.dialog.close_button() if held != null else null
	if _face == "keys":
		var named: Dictionary = {"keys_find": _find, "settings_done": close,
			"keys_like": keys_choice, "keys_reset": keys_reset}
		# Each key's chip by its action, for a flow to set one by clicking it.
		for chip: Node in _rows.find_children("*", "PanelContainer", true, false):
			if chip.has_meta("action") and (chip as Control).is_visible_in_tree():
				named["key_" + str(chip.get_meta("action"))] = chip
		# Each favourite's colour, and the colours to choose from while open,
		# by code: "colour_378".
		for swatch: Node in _rows.find_children("favourite_*", "Button", true, false):
			if (swatch as Control).is_visible_in_tree():
				named[str(swatch.name)] = swatch
		if _chooser != null and _chooser.visible:
			for swatch: Node in _chooser.find_children("*", "Button", true, false):
				named["colour_%d" % int(swatch.get_meta("code"))] = swatch
		return named
	# Show the assistant's one switch, by what a click on it does now.
	var named: Dictionary = {("assistant_off" if assistant_on.button_pressed else "assistant_on"): assistant_on,
		"interface_size": interface_choice, "reduce_motion": reduce_motion,
		"language": language_choice, "settings_done": close, "ai_settings": ai_open,
		"settings_account": account_settings, "whats_new": whats_new}
	if updates_choice != null:
		named["updates"] = updates_choice
	if check_updates != null:
		named["check_updates"] = check_updates
	if crash_reports != null:
		named["crash_reports"] = crash_reports
	# Each section's row, to show it as a person does: settings_section_look.
	for id: String in _section_rows:
		named["settings_section_" + id] = _section_rows[id]
	# Theme's three: theme_system, theme_light, theme_dark.
	if theme_choice != null and theme_choice.is_node_ready():
		for segment: Button in theme_choice.buttons():
			named[str(segment.name)] = segment
	if _ai_page.visible:
		named.merge(ai.controls_by_name())
		named["ai_back"] = _back
	named["sound_settings"] = sound_open
	if _sound_page.is_visible_in_tree():
		named.merge(sound.controls_by_name())
		if _page_back.visible:
			named["sound_back"] = _page_back
	named["shops_settings"] = _section_rows["shops"]
	if shops != null and shops.is_visible_in_tree():
		named.merge(shops.controls_by_name())
	return named
