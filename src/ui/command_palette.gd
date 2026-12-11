## Find a command by typing: Ctrl+/ (Ctrl+Shift+P on the desktop too), or
## the app's menu, Find a command…, opens a box over the model. What is
## typed filters every command by the words of its name and of the menu it
## is in, in English and in the interface's language (Language: "speichern"
## finds Save); each row says its key and where it lives, and Enter runs it as
## its menu row would (Shell.run). A command that cannot be used now is
## shown greyed with what would let it run, never left out, after every one
## that can run now; in each, the ones run from here last come first. A
## part's number or name lists the part too, under
## the commands: "3001" and Return take a brick into the hand.
##
## Figma's Actions, Blender's F3 and Onshape's tool search do this. Here 71
## of the shell's 122 commands had no key, spread over six menus of up to
## 39 rows (appux371 A9).
##
## It opens where it is meant every time, wholly in the window under the
## menu bar, the toolbar and the model's banners, and stays there as rows
## come and go. Its first open in a browser stood at the window's top over
## the menu bar, as tall as the window (palfix, 2026-11-27): the foot's
## words wrapped at the width of a label never laid out, a letter to a
## line, and the engine moves a popup taller than the room under it up to
## the window's edge. Nothing in it now is taller for being narrow: the
## foot is two lines whatever it says, and the list as tall as the rows the
## room under the box holds. One row is lit, the one the keys or the
## pointer are on (VS Code's, Raycast's); a part is listed only where its
## name or number has the words typed, never a keyword alone ("mirror"
## listed a spoon); a name is cut only when the columns beside it have no
## room left to give.
class_name CommandPalette
extends PopupPanel

var shell: Shell
## How a chosen command is run: Shell.run, unless a probe stands in.
var run_command: Callable

## The box's width, and how many rows show at most before the list scrolls.
const WIDE := 600.0
const ROWS_SHOWN := 10
## Between the box and the window's edges, and under the top of the model's
## part of the window.
const MARGIN := 12.0
const UNDER := 24.0
## The words' sizes: a row's name, and what is beside it (its menu, why it
## is greyed, its key), at the desktop's size; a phone's sizing grows both.
const NAME_SIZE := 13
const BESIDE_SIZE := 12
## The foot says the lit row's tip in at most this many lines, always as
## tall as that: a foot one line for one row and two for the next moved
## the box's edge as the keys went down the rows.
const FOOT_LINES := 2
## The middle column (a row's menu, or why it is greyed) keeps at least this
## share of a row when the names want more than the key leaves them.
const MIDDLE_LEAST := 0.28
## The commands run from here that are kept, the latest first.
const RECENT_KEPT := 8
## Between a menu and its submenu, as the docs write it (Keymap's).
const INTO := Keymap.INTO
## A row that is a part, not a command: "part:3001". At most this many,
## once three letters are typed, of the best this many the part search
## ranks.
const PART := "part:"
const PARTS_SHOWN := 3
const PARTS_LOOKED_AT := 60

var _field: LineEdit
var _list: Tree
var _foot: Label
## The commands in the rows, top to bottom, and which row is lit.
var _names: Array[String] = []
var _lit: int = -1
## The row a press in the list came down on, -1 for none: it runs as the
## press comes up on it (_on_list_input).
var _pressed_row: int = -1
## Where the box opens, its top left in the window, and how wide: kept
## while it is open, so rows coming and going never move it.
var _at := Vector2i.ZERO
var _wide: float = WIDE
## Where each command lives in the menus ("Edit › Select by"), and every
## command in the order the menus have them: made once, the menus being
## fixed.
var _where: Dictionary = {}
var _order: Array[String] = []
## The commands run from here, the latest first.
var recent: Array[String] = []

static var _apart: RegEx
static var _accented: RegEx
## Each text's words as typing compares them (words_of), at most WORDS_KEPT.
static var _words_made: Dictionary = {}
const WORDS_KEPT := 6000


func _ready() -> void:
	name = "command_palette"
	transient = true
	# One popover in the menus' look (menus2): the Menu role's face, the
	# design system's field and rows, from the theme of the moment (open()).
	theme = BwTheme.theme()
	theme_type_variation = &"Menu"
	var column := VBoxContainer.new()
	column.theme_type_variation = &"PopoverColumn"
	add_child(column)
	_field = LineEdit.new()
	_field.name = "palette_field"
	_field.placeholder_text = "Search commands and parts"
	_field.accessibility_name = "Search commands and parts"
	_field.clear_button_enabled = true
	_field.text_changed.connect(func(_text: String) -> void: _fill())
	# Return on a greyed row leaves the box up with the words still being
	# typed: let go of, the field ended its typing and the box went with it
	# in a browser.
	_field.keep_editing_on_text_submit = true
	_field.text_submitted.connect(func(_text: String) -> void: choose(_lit))
	_field.gui_input.connect(_on_key)
	column.add_child(_field)
	_list = Tree.new()
	_list.name = "palette_rows"
	_list.accessibility_name = "Commands"
	_list.columns = 3
	_list.hide_root = true
	_list.select_mode = Tree.SELECT_ROW
	# The keys stay in the field; a click on a row runs it.
	_list.focus_mode = Control.FOCUS_NONE
	_list.scroll_horizontal_enabled = false
	# The name takes what the menu and the key leave, and those are as wide
	# as their words (_fit_columns).
	for beside: int in [1, 2]:
		_list.set_column_expand(beside, false)
		_list.set_column_clip_content(beside, true)
	# The rows as a menu's: the theme's list rows (PaletteRows), one lit row,
	# the one the keys or the pointer are on (_on_list_input), with no box
	# round the keys' row; every row as tall as a menu's.
	_list.theme_type_variation = &"PaletteRows"
	# A row's words in a tooltip sat over the rows under it: the foot says
	# the lit row's, and a part's whole name.
	_list.auto_tooltip = false
	# A row runs as the press comes up on it, as a menu's does. Run on the
	# press, the box went from under the finger and its release fell on the
	# model behind: a click there, which took the selection away before the
	# row's command ran (Hide by finger hid nothing, phonechrome).
	_list.gui_input.connect(_on_list_input)
	column.add_child(_list)
	_foot = Label.new()
	_foot.name = "palette_foot"
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Never taller for being narrow: the box's height was measured with the
	# foot not yet laid out, and wrapped at no width its words were a
	# letter to a line (the header's first open).
	_foot.max_lines_visible = FOOT_LINES
	_foot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_foot.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_foot.theme_type_variation = &"FieldHelp"
	column.add_child(_foot)
	# A phone's sizing (TouchSizing) grows the words, the field and the rows
	# once the box shows: laid out again for them, once it is done.
	for sized: Control in [_field, _list, _foot]:
		sized.theme_changed.connect(_lay_out_soon)
	if not run_command.is_valid():
		run_command = shell.run
	for named: Variant in ShellPrefs.value("palette_recent"):
		if shell.command(str(named)) != null:
			recent.append(str(named))
	_index()


## Open over the model, empty, the keys in the box: under the top of the
## model's part of the window (the menu bar, the toolbar and the banners
## over it are left in sight), in the middle of it across, and wholly in the
## window.
func open() -> void:
	open_under(null)


## Open as the popover of [param control] (the app bar's search field,
## LAYOUT.md): under it, its left edge on the control's, kept in the window;
## over the model's middle as [method open] has it when [param control] is
## null (Ctrl K).
func open_under(control: Control) -> void:
	# Light or dark as the app is now (BwTheme.set_dark).
	theme = BwTheme.theme()
	var room: Rect2 = _room()
	var over: Rect2 = shell.model_area.get_global_rect() if shell.model_area != null else room
	_wide = minf(WIDE, room.size.x - 2.0 * MARGIN)
	(_field.get_parent() as Control).custom_minimum_size.x = _wide - _chrome().x
	var left: float = clampf(over.get_center().x - _wide / 2.0, room.position.x + MARGIN,
		room.end.x - _wide - MARGIN)
	_at = Vector2i(roundi(left), roundi(maxf(over.position.y + UNDER, room.position.y + MARGIN)))
	if control != null and control.is_visible_in_tree():
		var anchor: Rect2 = control.get_global_rect()
		_at = Vector2i(roundi(clampf(anchor.position.x, room.position.x + MARGIN, room.end.x - _wide - MARGIN)),
			roundi(anchor.end.y + 6.0))
	_field.text = ""
	_fill()
	# A window too short for even a row under the model's top: as low as
	# leaves the box whole.
	var bottom: float = room.end.y - MARGIN
	if _at.y + size.y > bottom:
		_at.y = roundi(maxf(room.position.y + MARGIN, bottom - size.y))
	popup(Rect2i(_at, Vector2i(roundi(_wide), size.y)))
	_field.grab_focus()


## Run the command in row [param row], as its menu row does: one that
## cannot be used now says why there and keeps the box open.
func choose(row: int) -> void:
	if row < 0 or row >= _names.size():
		return
	var chosen: String = _names[row]
	_light(row)
	if chosen.begins_with(PART):
		hide()
		# As a click on its tile in the parts bin (Main._on_part_chosen).
		(shell.app.get("_bin") as PartsBin).part_chosen.emit(chosen.trim_prefix(PART))
		return
	if not shell.can(chosen):
		# A sentence: "Lay out the page: Choose a step on the timeline first."
		_foot.text = "%s: %s." % [_words(chosen).trim_suffix("…"), shell.why_not(chosen)]
		return
	recent.erase(chosen)
	recent.push_front(chosen)
	recent.resize(mini(recent.size(), RECENT_KEPT))
	ShellPrefs.put("palette_recent", recent.duplicate())
	hide()
	run_command.call(chosen)


## The commands for [param asked], best first: every word typed must begin
## a word of the command's name or of its menu's, or be inside its name, or
## at three letters begin a word of its tooltip. A command named by what was
## typed comes before one only found by its tooltip or inside a word
## ([method names_it]): "save" finds Save first, greyed or not, with what
## would let it run. Of those as well named, the ones that can be used now
## come first, then the greyed ones (uxaudit4 item 8: "parts list" on an
## empty model listed nine greyed rows before the one that could run); in
## each, a name that begins with what was typed first, then the recent
## ones, then the menus' order.
func matches(asked: String) -> Array[String]:
	var typed: PackedStringArray = words_of(asked)
	# What this window offers, once (Shell._shown): asked a command at a
	# time it made 235 arrays an open.
	var shown: Dictionary = {}
	for named: String in shell._shown(_order):
		shown[named] = true
	if typed.is_empty():
		return _unasked(shown)
	var scored: Array = []
	for at: int in _order.size():
		var named: String = _order[at]
		if not shown.has(named):
			continue
		var was: int = recent.find(named)
		var lately: int = RECENT_KEPT - was if was >= 0 else 0
		var score: int = _score(typed, named)
		if score <= 0:
			continue
		scored.append([names_it(typed, score), shell.can(named), score, lately, -at, named])
	scored.sort_custom(func(a: Array, b: Array) -> bool:
		for n: int in 5:
			if a[n] != b[n]:
				return a[n] > b[n]
		return false)
	var out: Array[String] = []
	for row: Array in scored:
		out.append(str(row[5]))
	return out


## Whether a command [param score]d for [param typed] is named by it: every
## word typed began a word of its name, its menu's or another program's
## name for it (_score_in: 2 a word at least), not only a word of its
## tooltip or the inside of one (1).
static func names_it(typed: PackedStringArray, score: int) -> bool:
	return score >= 2 * maxi(typed.size(), 1)


## Every command with nothing typed, in the order the scores above give it,
## without scoring and sorting 235: those that can be used now, then the
## greyed ones; in each the recent ones first, the latest first, then the
## menus' order. Sorted by a comparison a pair at a time, it was a fifth
## of an open (cmdregistry, command_parity_probe).
func _unasked(shown: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var greyed: Array[String] = []
	for named: String in recent:
		if shown.has(named) and not out.has(named) and not greyed.has(named):
			(out if shell.can(named) else greyed).append(named)
	for named: String in _order:
		if not shown.has(named) or recent.has(named):
			continue
		(out if shell.can(named) else greyed).append(named)
	out.append_array(greyed)
	return out


## Where a command lives in the menus: "Edit › Select by", "Brickworks",
## "Menu on a part", or "" for one only a key reaches.
func where(named: String) -> String:
	return str(_where.get(named, ""))


## The words a command's row shows, a setting's state with them.
func row_words(named: String) -> String:
	var words: String = _words(named)
	return words + "  · on" if shell.ticked(named) == 1 else words


## The parts [param asked] names, by number or name, best first: none
## until three letters are typed, or while the model is not to be changed.
## Only a part whose name or number has every word typed: the part search
## also finds parts by their keywords and builders' names for them, and
## "mirror" listed Minifig Cutlery Spoon, a keyword's alone. Of those, the
## ones with the most words whole: "mirror" lists Hand Mirror, not Thorn
## Mirrored, while "mirr" lists both.
func parts_for(asked: String) -> Array[String]:
	var out: Array[String] = []
	if asked.strip_edges().length() < 3 or shell.read_only or shell.store.laying \
			or not shell.library.search_ready():
		return out
	var typed: PackedStringArray = words_of(asked)
	var said: String = asked.strip_edges().to_lower()
	# A number LDraw keeps for an old part, or an element number as a
	# booklet prints it, names its part (PartLibrary.search).
	var numbered: String = ""
	if shell.library.superseded(said):
		numbered = shell.library.current(said)
	var element: Array = shell.library.part_of_element(said)
	if not element.is_empty():
		numbered = str(element[0])
	var kept: Array = []
	var best: int = -1
	for info: PartLibrary.PartInfo in shell.library.search(asked, PARTS_LOOKED_AT, true):
		if not info.reachable:
			continue
		var whole: int = typed.size() if info.id == numbered else named_by(typed, info.id, info.name)
		if whole < 0:
			continue
		kept.append([whole, info.id])
		best = maxi(best, whole)
	for row: Array in kept:
		if int(row[0]) == best and out.size() < PARTS_SHOWN:
			out.append(PART + str(row[1]))
	return out


## How many of [param typed] are whole words of a part's name or its number,
## each of the others beginning one; -1 when a word is in neither. A size
## typed as one ("2x4") is the name's "2 x 4", and two words a name runs
## together ("air tank") are LDraw's one ("Airtank").
static func named_by(typed: PackedStringArray, part_id: String, part_name: String) -> int:
	var own: PackedStringArray = words_of(part_name)
	var number: String = part_id.to_lower()
	var whole: int = 0
	for n: int in typed.size():
		var how: int = _word_in(typed[n], own, number)
		if how == 0 and n > 0:
			how = mini(_word_in(typed[n - 1] + typed[n], own, number), 1)
		if how == 0:
			return -1
		if how == 2:
			whole += 1
	return whole


## 2 when [param word] is a word of [param own] or the number whole, 1 when
## it begins one (or begins words of it run together), else 0.
static func _word_in(word: String, own: PackedStringArray, number: String) -> int:
	if word == number:
		return 2
	var how: int = 1 if number.begins_with(word) else 0
	for at: int in own.size():
		var run: String = ""
		for next: int in range(at, own.size()):
			run += own[next]
			if run == word:
				return 2
			if run.length() >= word.length():
				if run.begins_with(word):
					how = 1
				break
	return how


## What a browser check reads (Main's page state): whether it is open, what
## is typed, the first rows, and the lit one and why it is greyed, if it is;
## and where the box is (x, y, width, height), the window's size and the
## top of the model's part of it, all in the window's units: wholly in the
## window and under that top is where it is meant (palette_flow).
func page_state() -> Dictionary:
	var lit: String = _names[_lit] if _lit >= 0 and _lit < _names.size() else ""
	var room: Rect2 = _room() if is_inside_tree() else Rect2()
	var over: Rect2 = shell.model_area.get_global_rect() if shell.model_area != null else room
	return {"open": visible, "typed": _field.text if _field != null else "",
		"rows": _names.slice(0, 12), "lit": lit, "foot": _foot.text if _foot != null else "",
		"why": shell.why_not(lit) if not lit.is_empty() and not lit.begins_with(PART) else "",
		"rect": [position.x, position.y, size.x, size.y], "room": [room.size.x, room.size.y],
		"floor": roundi(over.position.y)}


## Its controls by name, for a browser check to press them as a person does:
## the field, and the rows (a check moves the pointer over them).
func controls_by_name() -> Dictionary:
	return {"palette_field": _field, "palette_rows": _list} if visible else {}


## The words of [param text] as typing compares them: lowered, and their
## accents taken off as the part search takes them (PartWords.plain), so
## "stabilitat" finds Stabilität prüfen, as a keyboard without umlauts types
## it, and "écran" and "ecran" are one word (uxaudit9 #3).
static func words_of(text: String) -> PackedStringArray:
	# 235 commands' names, menus and tips, in English and in the language,
	# are compared at every key: each text's words are made once.
	var known: Variant = _words_made.get(text)
	if known != null:
		return known
	if _apart == null:
		# Letters of any language: "öffnen", "écran".
		_apart = RegEx.create_from_string("[^\\p{L}\\p{N}]+")
		_accented = RegEx.create_from_string("[^\\x00-\\x7F]")
	var lowered: String = text.to_lower()
	if _accented.search(lowered) != null:
		lowered = PartWords.plain(lowered)
	var words: PackedStringArray = _apart.sub(lowered, " ", true).split(" ", false)
	if _words_made.size() >= WORDS_KEPT:
		_words_made.clear()
	_words_made[text] = words
	return words


## A key typed as its keys ("ctrl s", "ctrl+shift+z", "f9") lists its
## command over anything its words would: Find a command is where a person
## asks what a key does.
const BY_KEY := 40


func _score(typed: PackedStringArray, named: String) -> int:
	var command: Commands.Command = shell.command(named)
	var others: String = " ".join(command.synonyms)
	var score: int = _score_in(typed, command.words, where(named), command.tip, others)
	# And by the words the interface draws them with, in its language.
	if Language.current() != "en":
		var path := PackedStringArray()
		for menu: String in where(named).split(INTO):
			path.append(atr(menu))
		score = maxi(score, _score_in(typed, atr(command.words), INTO.join(path),
			atr(command.tip), others))
	var key: PackedStringArray = words_of(Keymap.listed(named))
	if not key.is_empty() and key == typed:
		score = maxi(score, BY_KEY)
	return score


func _score_in(typed: PackedStringArray, words: String, where_words: String,
		tip_words: String, other_words: String = "") -> int:
	var own: PackedStringArray = words_of(words)
	var menu: PackedStringArray = words_of(where_words)
	var tip: PackedStringArray = words_of(tip_words)
	# Another program's word for it (Commands.SYNONYMS): "remove" finds Delete.
	var others: PackedStringArray = words_of(other_words)
	var squeezed: String = "".join(own)
	var total: int = 0
	for word: String in typed:
		var best: int = 0
		for n: int in own.size():
			if own[n].begins_with(word):
				best = maxi(best, (4 if n == 0 else 3) + (1 if own[n] == word else 0))
		if best == 0:
			for other: String in others:
				if other.begins_with(word):
					best = 3 if other == word else 2
		if best == 0:
			for of_menu: String in menu:
				if of_menu.begins_with(word):
					best = 2
		# "xray" in X-ray, "lock" in Unlock everything.
		if best == 0 and squeezed.contains(word):
			best = 1
		if best == 0 and word.length() >= 3:
			for of_tip: String in tip:
				if of_tip.begins_with(word):
					best = 1
		if best == 0:
			return 0
		total += best
	if squeezed.begins_with("".join(typed)):
		total += 3
		# Its whole name typed ("parts list" is Parts list) over a name it
		# only begins (Parts list (.csv)): that one came first by the menus'
		# order, and Return downloaded a CSV in place of the list (uxaudit8 #5).
		if own.size() == typed.size():
			total += 2
	return total


## The rows made as the box opens or the words change: the ten it shows and
## two more; the rest a frame later ([method _fill_rest]). Every command's
## three words made and shaped at once, 235 rows with nothing typed, took 34
## to 94 ms of an open on a loaded box, and 24 of them still 12 ms of its
## fill (cmdregistry, command_parity_probe); a person sees the first ten.
const ROWS_AT_ONCE := ROWS_SHOWN + 2

## How many of [member _names]' rows the list holds yet, and which fill they
## are of: a later one's rows are never added to an earlier one's list.
var _filled_to: int = 0
var _fill_round: int = 0


func _fill() -> void:
	_names = matches(_field.text) + parts_for(_field.text)
	_list.clear()
	_list.create_item()
	_filled_to = 0
	_fill_round += 1
	_add_rows(mini(_names.size(), ROWS_AT_ONCE))
	_lay_out()
	_lit = -1
	_light(0)
	if _names.is_empty():
		# Said in the language, the words as they were typed in its place:
		# left to the foot's own translation, a typed "Brick" came back
		# "Stein", and German read the line in English (uxaudit9 #3).
		_foot.text = atr("No command or part has the words “%s”.") % _field.text.strip_edges()
	if _filled_to < _names.size():
		_fill_rest.call_deferred(_fill_round)


## How many more rows a frame makes after the first: 223 in one frame held
## it past its 16 ms.
const ROWS_A_FRAME := 40


## The rows past the first ones, [constant ROWS_A_FRAME] a frame after:
## none if the words changed.
func _fill_rest(round: int) -> void:
	if round != _fill_round or _filled_to >= _names.size():
		return
	_add_rows(mini(_names.size(), _filled_to + ROWS_A_FRAME))
	if _filled_to < _names.size():
		await get_tree().process_frame
		_fill_rest(round)


## [member _names]' rows from the last made up to [param upto].
func _add_rows(upto: int) -> void:
	var top: TreeItem = _list.get_root()
	var beside: int = _beside_size()
	for at: int in range(_filled_to, upto):
		var named: String = _names[at]
		var item: TreeItem = _list.create_item(top)
		for column: int in 3:
			item.set_text_overrun_behavior(column, TextServer.OVERRUN_TRIM_ELLIPSIS)
		item.set_custom_font_size(1, beside)
		item.set_custom_font_size(2, beside)
		if named.begins_with(PART):
			_part_row(item, named.trim_prefix(PART))
			continue
		var why: String = shell.why_not(named)
		item.set_text(0, row_words(named))
		item.set_text(1, why if not why.is_empty() else where(named))
		item.set_text(2, shell.key_words(named))
		item.set_text_alignment(2, HORIZONTAL_ALIGNMENT_RIGHT)
		# Its tip is the foot's when it is lit, as the pointer lights it: a
		# tooltip too sat over the rows under it.
		if why.is_empty():
			item.set_custom_color(1, _ink("ink_soft"))
			item.set_custom_color(2, _ink("ink_soft"))
		else:
			# Greyed, and what it waits for in the colour of a note.
			item.set_custom_color(0, _ink("ink_faint"))
			item.set_custom_color(1, _ink("accent_ink"))
			item.set_custom_color(2, _ink("ink_faint"))
	_filled_to = maxi(_filled_to, upto)


func _part_row(item: TreeItem, part_id: String) -> void:
	var info: PartLibrary.PartInfo = shell.library.parts.get(part_id)
	item.set_text(0, PartWords.english(info.name) if info != null else part_id)
	item.set_text(1, "Part %s" % part_id)
	item.set_custom_color(1, _ink("ink_soft"))


## The rows' words at their sizes, the columns fitted to them, and the list
## as tall as its rows, up to ROWS_SHOWN and what the room under the box
## holds; then the box as tall as that, where it is. Again when a phone's
## sizing grows the words (theme_changed).
func _lay_out() -> void:
	if _list == null or _list.get_root() == null or _foot == null:
		return
	var beside: int = _beside_size()
	for item: TreeItem in _list.get_root().get_children():
		item.set_custom_font_size(1, beside)
		item.set_custom_font_size(2, beside)
	_fit_columns(beside)
	var line: float = _foot.get_theme_font("font").get_height(_foot.get_theme_font_size("font_size"))
	_foot.custom_minimum_size.y = ceilf(line * FOOT_LINES
		+ _foot.get_theme_constant("line_spacing") * (FOOT_LINES - 1))
	var rows: int = clampi(_names.size(), 1, _rows_room())
	_list.custom_minimum_size.y = _list_height(rows)
	reset_size()


## The list's height for [param rows] rows, no scroll bar while they are
## all it holds: its panel's edges, the rows, and one spacing the engine
## counts for the hidden root. Without that spacing one row as tall as the
## list had a scroll bar beside it.
func _list_height(rows: int) -> float:
	return ceilf(_list.get_theme_stylebox("panel").get_minimum_size().y
		+ _row_height(_list.get_root()) * rows + _list.get_theme_constant("v_separation"))


var _laying: bool = false


func _lay_out_soon() -> void:
	if not _laying:
		_laying = true
		(func() -> void:
			_laying = false
			_lay_out()).call_deferred()


## What is beside a row's name, as much smaller than it as on the desktop.
func _beside_size() -> int:
	return maxi(1, roundi(_list.get_theme_font_size("font_size") * float(BESIDE_SIZE) / NAME_SIZE))


## The key column as wide as the widest key; the names as wide as the
## widest of them, if the middle column keeps its least share; the middle
## one the rest, up to its widest words. Names were cut at half the row
## while "Part 96488" beside them had a third to itself, and then while a
## greyed row's reason far down the list kept the middle column wide.
## Measured on the rows in sight as it opens, and the parts (their names
## are the long ones): measuring every command's three words at each key
## took about 10 ms a key on the desktop, more in a browser.
func _fit_columns(beside: int) -> void:
	var font: Font = _list.get_theme_font("font")
	var name_size: int = _list.get_theme_font_size("font_size")
	var pad: float = _list.get_theme_constant("inner_item_margin_left") \
		+ _list.get_theme_constant("inner_item_margin_right") + _list.get_theme_constant("h_separation")
	var widest: Array[float] = [0.0, 0.0, 0.0]
	var in_sight: int = _rows_room()
	for item: TreeItem in _list.get_root().get_children():
		if item.get_index() >= in_sight and not _names[item.get_index()].begins_with(PART):
			continue
		for column: int in 3:
			var words: String = item.get_text(column)
			if not words.is_empty():
				widest[column] = maxf(widest[column], font.get_string_size(_list.atr(words),
					HORIZONTAL_ALIGNMENT_LEFT, -1, name_size if column == 0 else beside).x + pad)
	# The rows' width: the box's, less its edges, the list's own, and a
	# scroll bar's when the rows are more than the room shows.
	var across: float = _wide - _chrome().x - _list.get_theme_stylebox("panel").get_minimum_size().x
	if _names.size() > in_sight:
		for bar: Node in _list.get_children(true):
			if bar is VScrollBar:
				across -= (bar as VScrollBar).get_combined_minimum_size().x
	var keys: float = widest[2]
	var middle: float = minf(widest[1], maxf(across - keys - widest[0], across * MIDDLE_LEAST))
	_list.set_column_custom_minimum_width(2, ceili(keys))
	_list.set_column_custom_minimum_width(1, ceili(maxf(middle, 0.0)))


## How many rows the room under the box's top holds, up to ROWS_SHOWN.
func _rows_room() -> int:
	if not is_inside_tree() or _list.get_root() == null:
		return ROWS_SHOWN
	var room: float = _room().end.y - MARGIN - float(_at.y) - _height_but_list() - _list_height(0)
	return clampi(floori(room / maxf(_row_height(_list.get_root()), 1.0)), 1, ROWS_SHOWN)


## The box's height but its list's: its margins, the field, the foot.
func _height_but_list() -> float:
	var gap: float = float((_field.get_parent() as Control).get_theme_constant("separation"))
	return _chrome().y + _field.get_combined_minimum_size().y + gap * 2.0 \
		+ maxf(_foot.custom_minimum_size.y, _foot.get_minimum_size().y)


## The box's own margins round what it holds, across and down.
func _chrome() -> Vector2:
	var face: StyleBox = get_theme_stylebox("panel")
	return face.get_minimum_size() if face != null else Vector2.ZERO


## The window's part the box is drawn in.
func _room() -> Rect2:
	return get_parent().get_viewport().get_visible_rect()


## Light [param row]: the keys' row, scrolled into sight, or the pointer's
## ([param scroll] false: the list is not moved under the pointer).
func _light(row: int, scroll: bool = true) -> void:
	if _names.is_empty():
		_lit = -1
		return
	_lit = clampi(row, 0, _names.size() - 1)
	# End or a page down before the frame that makes the rest: made now.
	if _lit >= _filled_to:
		_add_rows(_names.size())
	var item: TreeItem = _list.get_root().get_child(_lit)
	item.select(0)
	if scroll:
		_list.scroll_to_item(item)
	var named: String = _names[_lit]
	if named.begins_with(PART):
		# Its whole name here, where a name cut short in its row is read.
		_foot.text = "%s. %s" % [item.get_text(0), atr("Takes it into hand, to put down with a click.")]
		return
	var said: String = shell.command(named).tip
	var why: String = shell.why_not(named)
	if not why.is_empty():
		said = "%s.%s" % [why, (" " + said) if not said.is_empty() else ""]
	_foot.text = said if not said.is_empty() else where(named)


## The pointer over a row lights it: one lit row, which Return runs.
func _on_list_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		var under: TreeItem = _list.get_item_at_position(button.position)
		var row: int = under.get_index() if under != null and under.get_parent() == _list.get_root() else -1
		if button.pressed:
			_pressed_row = row
			return
		var chosen: bool = row >= 0 and row == _pressed_row
		_pressed_row = -1
		if chosen:
			_list.accept_event()
			choose(row)
		return
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	var item: TreeItem = _list.get_item_at_position(motion.position)
	if item != null and item.get_parent() == _list.get_root() and item.get_index() != _lit:
		_light(item.get_index(), false)


func _on_key(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed:
		return
	var by: int = {KEY_DOWN: 1, KEY_UP: -1, KEY_PAGEDOWN: ROWS_SHOWN,
		KEY_PAGEUP: -ROWS_SHOWN}.get(key.keycode, 0)
	if by != 0:
		_light(_lit + by)
		_field.accept_event()


## The ink [param role] (BwTokens) in light or dark as the app is now.
static func _ink(role: String) -> Color:
	return BwTokens.colour(role, BwTheme.dark)


func _words(named: String) -> String:
	var command: Commands.Command = shell.command(named)
	return command.words if command != null else named


## A row's height, its spacing in, as the list lays its first out: right
## before the list has been drawn, as each row is one line at one size.
func _row_height(top: TreeItem) -> float:
	if top.get_child_count() > 0:
		return _list.get_item_area_rect(top.get_child(0)).size.y
	return _list.get_theme_font("font").get_height(_list.get_theme_font_size("font_size")) \
		+ 2.0 * _list.get_theme_constant("v_separation")


## Every command of the registry, in the menus' order, each with its home
## (Commands.home): its menu row, the app's menu, a right-click menu's, or
## none for one only a key or the toolbar reaches. Every command is listed,
## not only those of a menu.
func _index() -> void:
	for menu: Array in Commands.MENUS:
		_walk(menu[1])
	_walk(Commands.APP_MENU)
	for kind: String in Commands.CONTEXT:
		_walk(Commands.CONTEXT[kind])
	for named: String in shell.commands.names():
		if not _order.has(named):
			_order.append(named)
	for named: String in _order:
		_where[named] = Commands.home(named)
	_order.erase("palette")


func _walk(items: Array) -> void:
	for named: String in Commands.named_in(items):
		if not _order.has(named):
			_order.append(named)
