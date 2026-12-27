## The bell's list (menus2, 12-07): what the app has to tell that is not an
## answer to what was just done, kept in one place behind the app bar's bell
## instead of over the model. The owner called the frame "disorganized chaos";
## LAYOUT.md (bench/results/lead-2026-11-05/studio2) keeps the viewport for
## the model alone: a challenge, the tour's offer, a model kept from an
## autosave, an update and "Opened Car" each were a banner or a toast over it.
##
##   Notices.post("update", "Brickworks 0.18 is ready", "Update", _update)
##   Notices.board().changed.connect(_redraw_dot)   # the frame's bell
##   Notices.open_list(bell)                        # the bell pressed
##
## A notice has an id: posted again, it replaces its old self (an update's
## progress, the challenge's days left), never repeats. The newest first;
## each with one action, or a few equal choices (a copy's first acts:
## Recolour a part, Add a part, Build it), any of which runs and takes the
## notice away, laid in a row with its words as every notice's line is
## (NoticeRows). The
## list's look is the menus' (BwPopover in the Menu role's face, the line
## pictures, the muted ink for when and what more). Errors that need an
## answer are a BwDialog, never a notice. The frame (studio2) owns the bell
## and its yellow dot, drawn while [method unread] is more than 0.
class_name Notices
extends RefCounted

## The list changed: a notice posted, acted on, dropped, or all read.
signal changed

## The list holds at most this many, the oldest going first.
const MOST := 20
## The popover's width, in units, and a notice's line's in it: its words
## and its choices (NoticeRows).
const WIDE := 340.0
const WORDS_WIDE := 300.0

var _items: Array[Dictionary] = []
## The list open now, for [method controls_by_name].
var _open: Control


## The one list the app keeps, on its tree (TreeKept): a static's board
## kept main.gd's lambdas past the tree and the app aborted at quit.
static func board() -> Notices:
	return TreeKept.one(&"notices", Notices) as Notices


## Notice [param id] says [param words], with [param act_words] running
## [param act] (none when empty), [param detail] in the muted ink under it,
## and the line picture [param icon] (BwLineIcons; the bell's when "").
## [param read]: listed as seen, no yellow dot for it (what is said again at
## every start, as the month's challenge, after its first telling).
## [param as_written]: [param detail] drawn as given, in no language (a
## release's own notes).
## [param also_words] running [param also]: a second, quieter way, a link
## under the words (a guest's save offer's Download a copy, trystudio); it
## leaves the notice listed, as its main action does not.
## [param more]: equal choices after the first, each [words, Callable], in
## the row with it (the storage offer's two downloads).
static func post(id: String, words: String, act_words: String = "", act: Callable = Callable(),
		detail: String = "", icon: String = "", read: bool = false, as_written: bool = false,
		also_words: String = "", also: Callable = Callable(), more: Array = []) -> void:
	var list: Notices = board()
	list._remove(id)
	list._items.push_front({"id": id, "words": words, "detail": detail, "act_words": act_words,
		"act": act, "more": more.duplicate(), "at_ms": Time.get_ticks_msec(), "read": read, "icon": icon,
		"as_written": as_written, "also_words": also_words, "also": also})
	while list._items.size() > MOST:
		list._items.pop_back()
	list.changed.emit()


## Notice [param id] taken away, if it is there.
static func drop(id: String) -> void:
	if board()._remove(id):
		board().changed.emit()


## Every notice, the newest first: {id, words, detail, act_words, at_ms,
## read, acts}, acts every choice's words in order (act_words the first's).
static func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item: Dictionary in board()._items:
		var copy: Dictionary = item.duplicate()
		copy.erase("act")
		copy.erase("more")
		copy.erase("also")
		copy["acts"] = _acts_of(item).map(func(choice: Array) -> String: return str(choice[0]))
		out.append(copy)
	return out


## [param item]'s choices in order, each [words, Callable]: none when it has
## no action.
static func _acts_of(item: Dictionary) -> Array:
	if str(item["act_words"]).is_empty():
		return []
	return [[item["act_words"], item["act"]]] + (item.get("more", []) as Array)


## Whether notice [param id] is listed and has been seen in the list.
static func is_read(id: String) -> bool:
	for item: Dictionary in board()._items:
		if str(item["id"]) == id:
			return bool(item["read"])
	return false


## How many have not been seen in the list.
static func unread() -> int:
	var count: int = 0
	for item: Dictionary in board()._items:
		if not bool(item["read"]):
			count += 1
	return count


## Every notice seen: the list was opened.
static func mark_read() -> void:
	var any: bool = false
	for item: Dictionary in board()._items:
		any = any or not bool(item["read"])
		item["read"] = true
	if any:
		board().changed.emit()


## Notice [param id]'s action run, its first or its [param which]th choice,
## as its button in the list does, and the notice taken away. False when
## there is no such notice or it has no such choice.
static func act(id: String, which: int = 0) -> bool:
	for item: Dictionary in board()._items:
		if str(item["id"]) == id:
			var choices: Array = _acts_of(item)
			var run: Callable = (choices[which] as Array)[1] if which >= 0 and which < choices.size() \
				else Callable()
			drop(id)
			if run.is_valid():
				run.call()
				return true
			return false
	return false


## The list under [param bell], the newest first, each notice's words, when
## and what more in the muted ink, and its one action; "Nothing new" when
## there is none. Opening it marks every notice read.
static func open_list(bell: Control) -> BwPopover:
	var column := VBoxContainer.new()
	column.name = "notices_list"
	column.theme_type_variation = &"PopoverColumn"
	# As wide as the window has room for: at 320 across its 340 ran past the
	# window's edge and cut each Open off (backpolish). Its lines' words
	# give up what the list does.
	var face: StyleBox = bell.get_theme_stylebox(&"panel", &"Popover")
	var room: float = bell.get_viewport().get_visible_rect().size.x - BwPopover.EDGE * 2.0 \
		- (face.get_minimum_size().x if face != null else 24.0)
	var wide: float = clampf(room, WIDE - WORDS_WIDE + 120.0, WIDE)
	column.custom_minimum_size.x = wide
	var shown: Array[Dictionary] = board()._items
	if shown.is_empty():
		var none := Label.new()
		none.name = "notices_none"
		none.text = "Nothing new"
		none.theme_type_variation = &"FieldHelp"
		column.add_child(none)
	# The popover is made after its rows: held here, as a lambda keeps the
	# value a variable had when it was made.
	var opened: Array[BwPopover] = [null]
	for item: Dictionary in shown:
		column.add_child(_row(item, func(which: int) -> void:
			if is_instance_valid(opened[0]):
				opened[0].close()
			act(str(item["id"]), which), func() -> void:
			if is_instance_valid(opened[0]):
				opened[0].close()
			var also: Callable = item.get("also", Callable())
			if also.is_valid():
				also.call(), wide - (WIDE - WORDS_WIDE)))
	# A line's height is known once it has its width (NoticeRows): the
	# popover fits itself again as it gets it (BwPopover.refit; reds4, 12-09).
	opened[0] = BwPopover.open_at(bell, column, "Notices")
	board()._open = column
	mark_read()
	return opened[0]


## The open list's actions by the name a browser check presses them by,
## "notice_act_<id>" (reload_flow presses the update's), a choice after the
## first "notice_act_<id>_<n>" from 2; {} while it is shut.
static func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	var shown: Control = board()._open
	if not is_instance_valid(shown) or not shown.is_visible_in_tree():
		return out
	for button: Node in shown.find_children("notice_*", "BaseButton", true, false):
		if str(button.name).begins_with("notice_act_") or str(button.name).begins_with("notice_also_"):
			out[str(button.name)] = button
	return out


## One notice's row: its picture, then its words and its choices in one
## NoticeRows over when and what more, and the quieter way's link under
## them. [param pressed] takes which choice.
static func _row(item: Dictionary, pressed: Callable, also_pressed: Callable = Callable(),
		words_wide: float = WORDS_WIDE) -> Control:
	var row := HBoxContainer.new()
	row.name = "notice_" + str(item["id"])
	row.theme_type_variation = &"TitleRow"
	var picture := TextureRect.new()
	var icon: String = str(item["icon"]) if not str(item["icon"]).is_empty() else "bell"
	picture.texture = BwTheme.theme().get_icon(StringName(icon), &"BwLineIcons")
	picture.modulate = BwTokens.colour("ink_soft", BwTheme.dark)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	picture.custom_minimum_size = Vector2(16, 20)
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.theme_type_variation = &"FieldColumn"
	var choices: Array = _acts_of(item)
	# Words that wrap are measured at a width they are given: with none, a
	# line of them was a letter wide and the list as tall as the window.
	words.custom_minimum_size.x = words_wide
	row.add_child(words)
	# Its words and its choices laid as every notice's line is (NoticeRows,
	# the theme pass): the row of buttons beside the words where both fit,
	# under them at the right where not, one under another where the row is
	# wider than the line. A copy's three first acts are one such row.
	var line := NoticeRows.new()
	line.name = "notice_line"
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(line)
	var said := Label.new()
	said.text = str(item["words"])
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.theme_type_variation = &"DialogBody"
	line.add_child(said)
	var more := Label.new()
	var ago: String = _ago(int(item["at_ms"]))
	more.text = ago if str(item["detail"]).is_empty() else "%s · %s" % [str(item["detail"]), ago]
	# What more as it was written ([param as_written]: a release's own notes),
	# never a sentence of it put in the language alone: "… whole.
	# Bauanleitung…" in a German line (reds5). Its when in the language.
	if bool(item.get("as_written", false)) and not str(item["detail"]).is_empty():
		more.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		more.text = "%s · %s" % [str(item["detail"]), TranslationServer.translate(ago)]
	more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	more.theme_type_variation = &"FieldHelp"
	more.custom_minimum_size.x = words.custom_minimum_size.x
	words.add_child(more)
	# The second, quieter way, a link under the words ([method post]'s also).
	if not str(item.get("also_words", "")).is_empty():
		var also: LinkButton = Look.link(str(item["also_words"]), 13)
		also.name = "notice_also_" + str(item["id"])
		also.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		if also_pressed.is_valid():
			also.pressed.connect(also_pressed)
		words.add_child(also)
	for which: int in choices.size():
		var button := Button.new()
		button.name = "notice_act_" + str(item["id"]) + ("" if which == 0 else "_%d" % (which + 1))
		button.text = str((choices[which] as Array)[0])
		button.theme_type_variation = &"SecondaryButton"
		button.pressed.connect(pressed.bind(which))
		line.add_child(button)
	return row


## When, in a few words: "Just now", "4 min ago", "2 h ago".
static func _ago(at_ms: int) -> String:
	var minutes: int = (Time.get_ticks_msec() - at_ms) / 60000
	if minutes < 1:
		return "Just now"
	if minutes < 60:
		return "%d min ago" % minutes
	return "%d h ago" % (minutes / 60)


func _remove(id: String) -> bool:
	for at: int in _items.size():
		if str(_items[at]["id"]) == id:
			_items.remove_at(at)
			return true
	return false
