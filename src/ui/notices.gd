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
## each with at most one action, which runs and takes the notice away. The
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
## The popover's width, in units, and a notice's words' in it, beside its
## action or alone.
const WIDE := 340.0
const WORDS_WIDE := 300.0
const WORDS_BESIDE_ACT := 180.0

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
static func post(id: String, words: String, act_words: String = "", act: Callable = Callable(),
		detail: String = "", icon: String = "", read: bool = false, as_written: bool = false,
		also_words: String = "", also: Callable = Callable()) -> void:
	var list: Notices = board()
	list._remove(id)
	list._items.push_front({"id": id, "words": words, "detail": detail, "act_words": act_words,
		"act": act, "at_ms": Time.get_ticks_msec(), "read": read, "icon": icon, "as_written": as_written,
		"also_words": also_words, "also": also})
	while list._items.size() > MOST:
		list._items.pop_back()
	list.changed.emit()


## Notice [param id] taken away, if it is there.
static func drop(id: String) -> void:
	if board()._remove(id):
		board().changed.emit()


## Every notice, the newest first: {id, words, detail, act_words, at_ms, read}.
static func items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item: Dictionary in board()._items:
		var copy: Dictionary = item.duplicate()
		copy.erase("act")
		copy.erase("also")
		out.append(copy)
	return out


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


## Notice [param id]'s action run, as its button in the list does, and the
## notice taken away. False when there is no such notice or it has none.
static func act(id: String) -> bool:
	for item: Dictionary in board()._items:
		if str(item["id"]) == id:
			var run: Callable = item["act"]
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
	column.custom_minimum_size.x = WIDE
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
		column.add_child(_row(item, func() -> void:
			if is_instance_valid(opened[0]):
				opened[0].close()
			act(str(item["id"])), func() -> void:
			if is_instance_valid(opened[0]):
				opened[0].close()
			var also: Callable = item.get("also", Callable())
			if also.is_valid():
				also.call()))
	opened[0] = BwPopover.open_at(bell, column, "Notices")
	board()._open = column
	mark_read()
	return opened[0]


## The open list's actions by the name a browser check presses them by,
## "notice_act_<id>" (reload_flow presses the update's); {} while it is shut.
static func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	var shown: Control = board()._open
	if not is_instance_valid(shown) or not shown.is_visible_in_tree():
		return out
	for row: Node in shown.get_children():
		for child: Node in row.find_children("notice_*", "BaseButton", true, false):
			if str(child.name).begins_with("notice_act_") or str(child.name).begins_with("notice_also_"):
				out[str(child.name)] = child
	return out


## One notice's row: its picture, its words over when and what more, and its
## action at the right.
static func _row(item: Dictionary, pressed: Callable, also_pressed: Callable = Callable()) -> Control:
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
	# Words that wrap are measured at a width they are given: with none, a
	# line of them was a letter wide and the list as tall as the window.
	words.custom_minimum_size.x = WORDS_WIDE if str(item["act_words"]).is_empty() else WORDS_BESIDE_ACT
	row.add_child(words)
	var said := Label.new()
	said.text = str(item["words"])
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.theme_type_variation = &"DialogBody"
	said.custom_minimum_size.x = words.custom_minimum_size.x
	words.add_child(said)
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
	if not str(item["act_words"]).is_empty():
		var button := Button.new()
		button.name = "notice_act_" + str(item["id"])
		button.text = str(item["act_words"])
		button.theme_type_variation = &"SecondaryButton"
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(pressed)
		row.add_child(button)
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
