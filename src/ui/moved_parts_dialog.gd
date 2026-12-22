## Missing and moved parts: as a person opens a model whose file names parts
## by a number LDraw has moved ("3023", now 3023b) or keeps as an alias of
## another, or has no file for, each is listed with why, the part it points
## to and how many it places in which sub-model (ModelStore.moved).
##
## The model is down already, as it always was: a moved part drawn as the
## part it moved to, an alias as itself, a missing one held and kept in the
## file. Keep as is leaves it so. Replace checked writes each checked number
## in the file as the part it points to, in the model and every sub-model,
## and lays it again (ModelStore.replace_moved): one undo puts back the file
## as it was. A part with no file has nothing to point to; Search looks for
## its number among the parts (StudWorx's Missing and Moved Parts, APP_UX8
## #15).
##
## A BwDialog (a BwSheet on a phone), the design system's question: made each
## time it is asked, its rows built for the model on the baseplate. Shown
## after a person's own open (File, Open; a file; Recent; the library), never
## after a session's, Together's or an undo's.
class_name MovedPartsDialog
extends Node

const TITLE := "Missing and moved parts"
const REPLACE := "Replace checked"
const KEEP := "Keep as is"

var store: ModelStore
## Replace checked: the numbers, replaced as ModelBar.replace_moved does.
var replace: Callable = func(_numbers: Array) -> void: pass
## Search: the parts bin looking for a number (PartsBin.search_for).
var search: Callable = func(_number: String) -> void: pass

var _dialog: BwDialog = null
var _note: Label
var _rows: VBoxContainer
var _scroll: ScrollContainer
## number -> its CheckBox, for a moved or alias part.
var _checks: Dictionary = {}
## number -> its Search, for a part with no file.
var _searches: Dictionary = {}
## number -> what its row says under it.
var _words: Dictionary = {}
## The world's generation the list is of: a list shown for one model is
## never applied to the next.
var _of_generation: int = -1


## Show the list of the model on the baseplate, as its open found it.
## [param unasked]: raised by the open itself, once its file is read, not by
## Review… (BwDialog.unasked).
func open(unasked: bool = false) -> void:
	if _dialog != null:
		_dialog.close(BwDialog.Result.DISMISSED)
	var dialog: BwDialog = BwDialog.create(self, TITLE, "", REPLACE, KEEP)
	dialog.unasked = unasked
	dialog.width = 520.0
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	dialog.body().add_child(column)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	# The note scrolls with the rows: over them, on a phone on its side at
	# 150% (260 points of height) it took the rows' room (sheetsibs).
	var held := VBoxContainer.new()
	held.theme_type_variation = &"DialogColumn"
	held.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(held)
	_note = Label.new()
	_note.theme_type_variation = &"DialogBody"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = 120.0
	held.add_child(_note)
	_rows = VBoxContainer.new()
	_rows.theme_type_variation = &"PopoverColumn"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	held.add_child(_rows)
	held.minimum_size_changed.connect(_fit_rows, CONNECT_DEFERRED)
	fill()
	if _checks.is_empty() and _searches.is_empty():
		dialog.free()
		_note = null
		_rows = null
		_scroll = null
		return
	dialog.ready.connect(_fit_buttons)
	_dialog = dialog
	var answer: BwDialog.Result = await dialog.ask()
	if answer == BwDialog.Result.PRIMARY:
		_replace_checked()
	if _dialog == dialog:
		_dialog = null


## Whether the list is up.
func showing() -> bool:
	return _dialog != null


## Put it away, as Keep as is does.
func close() -> void:
	if _dialog != null:
		_dialog.close(BwDialog.Result.DISMISSED)


## The list's face (its panel), for a probe measuring it in the window.
func face() -> Control:
	return _dialog.get_node(^"%Panel") as Control if _dialog != null else null


## The rows' room as tall as they are, to under half the window: a finger's
## larger words would leave a few rows in a slot sized for the desktop's.
## The window's height in the dialog's own units (BwDialog.room_of): in the
## window's, a phone's sheet drawn by the point was offered 1.9 times its
## room. Never more than the dialog's title and answers leave it in the
## window (BwDialog._fit_height keeps 32 clear): a phone on its side at 150%
## has 260 points of height.
func _fit_rows() -> void:
	if _scroll == null or not is_instance_valid(_scroll) or _scroll.get_child_count() == 0:
		return
	var window: float = BwDialog.room_of(self).y if is_inside_tree() else 900.0
	var most: float = window * 0.45
	var panel: Control = face()
	if panel != null and panel.is_inside_tree():
		most = minf(most, window - 32.0 - (panel.get_combined_minimum_size().y - _scroll.custom_minimum_size.y))
	var natural: float = (_scroll.get_child(0) as Control).get_combined_minimum_size().y
	var tall: float = clampf(natural, minf(60.0, most), maxf(most, 0.0))
	if not is_equal_approx(_scroll.custom_minimum_size.y, tall):
		_scroll.custom_minimum_size.y = tall


## The rows again, for the model on the baseplate.
func fill() -> void:
	if _rows == null:
		return
	for child: Node in _rows.get_children():
		child.queue_free()
	_checks.clear()
	_searches.clear()
	_words.clear()
	_of_generation = store.world.generation() if store != null and store.world != null else -1
	var listed: Dictionary = store.moved if store != null else {}
	var renumbered: int = 0
	var absent: int = 0
	# Moved and alias first, then those with no file, each by its number.
	var numbers: Array = listed.keys()
	numbers.sort_custom(func(a: String, b: String) -> bool:
		var a_missing: bool = str(listed[a]["kind"]) == MovedParts.MISSING
		var b_missing: bool = str(listed[b]["kind"]) == MovedParts.MISSING
		return a < b if a_missing == b_missing else b_missing)
	# Each row its number (checked, or with Search) on a line, and what it is
	# under it across the whole width: a phone's sheet has no room beside.
	for number: String in numbers:
		var row: Dictionary = listed[number]
		var item := VBoxContainer.new()
		item.theme_type_variation = &"FieldColumn"
		var line := HBoxContainer.new()
		line.theme_type_variation = &"ButtonRow"
		item.add_child(line)
		if str(row["kind"]) == MovedParts.MISSING:
			absent += 1
			var named := Label.new()
			named.text = number
			named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(named)
			var look := Button.new()
			look.text = "Search"
			look.theme_type_variation = &"SecondaryButton"
			look.focus_mode = Control.FOCUS_NONE
			look.tooltip_text = "Look for %s among the parts" % number
			look.pressed.connect(_search_for.bind(number))
			line.add_child(look)
			_searches[number] = look
		else:
			renumbered += 1
			var check := CheckBox.new()
			check.text = number
			check.button_pressed = true
			check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			check.toggled.connect(func(_on: bool) -> void: _fit_buttons())
			line.add_child(check)
			_checks[number] = check
		var words := Label.new()
		words.theme_type_variation = &"FieldHelp"
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = 120.0
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.text = row_words(row)
		item.add_child(words)
		_words[number] = words
		_rows.add_child(item)
	_note.text = note_words(renumbered, absent)
	_fit_buttons()


## What a row says after its number (MovedParts.row_words).
static func row_words(row: Dictionary) -> String:
	return "%s · %s" % [MovedParts.why_words(row), MovedParts.used_words(row)]


## What the list says above its rows.
static func note_words(renumbered: int, absent: int) -> String:
	var said := PackedStringArray()
	if renumbered > 0:
		said.append("1 number LDraw has moved or made an alias, drawn as the part it points to: "
			+ "Replace checked writes that part's number in every sub-model, in one undo."
			if renumbered == 1 else ("%d numbers LDraw has moved or made aliases, drawn as the parts "
			+ "they point to: Replace checked writes those parts' numbers in every sub-model, in "
			+ "one undo.") % renumbered)
	if absent > 0:
		said.append("1 number with no file in the library, kept in the file and not shown."
			if absent == 1 else "%d numbers with no file in the library, kept in the file and not shown."
			% absent)
	# A line each: each found whole in a language's words (Language).
	return "\n".join(said)


## The numbers checked.
func checked() -> Array:
	var out: Array = []
	for number: String in _checks:
		if (_checks[number] as CheckBox).button_pressed:
			out.append(number)
	return out


## Replace checked only with something checked; Keep as is always.
func _fit_buttons() -> void:
	var dialog: BwDialog = _dialog
	if dialog == null or not dialog.is_node_ready():
		return
	dialog.primary_button().visible = not _checks.is_empty()
	dialog.primary_button().disabled = checked().is_empty()


func _replace_checked() -> void:
	var numbers: Array = checked()
	# Another model opened meanwhile: this list is not of it.
	if numbers.is_empty() or store == null or store.world == null \
			or store.world.generation() != _of_generation:
		return
	replace.call(numbers)


func _search_for(number: String) -> void:
	close()
	search.call(number)


## What a browser check presses: Replace checked, Keep as is, and each
## row's check box and Search by its number.
func controls_by_name() -> Dictionary:
	if _dialog == null:
		return {}
	var out: Dictionary = {"moved_replace": _dialog.primary_button(), "moved_keep": _dialog.secondary_button()}
	for number: String in _checks:
		out["moved_check_" + number] = _checks[number]
	for number: String in _searches:
		out["moved_search_" + number] = _searches[number]
	return out


## What it says and lists, for a probe.
func page_state() -> Dictionary:
	var rows: Dictionary = {}
	if _dialog != null:
		for number: String in _words:
			rows[number] = {"checked": (_checks[number] as CheckBox).button_pressed if _checks.has(number)
				else false, "words": (_words[number] as Label).text}
	return {"open": _dialog != null, "note": _note.text if _dialog != null and _note != null else "", "rows": rows}
