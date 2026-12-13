## The open models as tabs along the top bar (studioshell, 12-06; documents
## step 5, docedit7), as every modern editor has them and desk.png draws
## them: each model's name, a dot while it has changes not saved, and × to
## close it; + for a new one. More tabs than the bar has room for go into
## the list at the strip's end (⌄ and how many), the tab shown always on the
## strip; a tab dragged along the strip moves there.
##
## The tab shown holds the model bar's own name field (hold_name), so naming
## a model works as it always has: a click takes the whole name, Enter keeps
## it, Escape puts it back. Its dot is the bar's Save. A drag begun on the
## name moves the tab, and a click that does not move names it.
##
## The window's tabs are Main's (DocumentManager); this draws them as Main
## says they stand (show_tabs) and says what the person asked of them.
extends HBoxContainer

const StudioLook := preload("res://src/ui/studio/studio_look.gd")
const DocTabScript := preload("res://src/ui/studio/doc_tab.gd")

signal new_wanted
## The shown tab's × (File › Close tab, Ctrl+W): closing the model shown.
signal close_wanted
## The dot pressed: the model saved, as File › Save and Ctrl+S save it.
signal save_wanted
## Another tab pressed, by its place along the strip ([method show_tabs]):
## the window shows its model (DocumentManager.show_view).
signal tab_picked(index: int)
## The × of the tab at [param index], or the middle button let go over it.
signal tab_close_wanted(index: int)
## The tab at [param from] dragged and let go to stand at [param to].
signal tab_moved(from: int, to: int)

## The tabs, in their order along the strip, each a DocTab; kept between
## showings, so a drag begun on one outlives the press that showed it.
var _tabs: Array[Control] = []
## The tabs' room, laid by hand (_lay): as wide as the bar gives it
## ([method fit]), so tabs past its room never push the bar's other
## controls onto a second line.
var _box: Control
## The tabs the strip has no room for, listed; "⌄ 3" while any is.
var _more: MenuButton
var _new: Button
## The unsaved dot, which is the bar's Save (the lead, 12-06): no Save button
## on the top bar; while the model has changes not saved the dot is there, a
## button that says "Save (Ctrl+S)" under the pointer and saves when pressed.
var _dot: Label
var _name: LineEdit
## Where the tab shown stands.
var _shown: int = 0
var _titles: PackedStringArray = PackedStringArray(["Untitled"])
var _dirty: Array = [false]
## The room the bar gives the tabs, in units ([method fit]); INF until it says.
var _room: float = INF
## Which tabs are on the strip now, from and to (inclusive).
var _from: int = 0
var _to: int = 0
## A press on the name field not yet a click or a drag (_name_input).
var _pressed_at: Vector2 = Vector2.INF
## The frame the name field last took the keys: a press's own, when it is
## this frame's (_name_input).
var _keys_on: int = -1
## The name was being typed in when the middle button went down on it: its
## lift is the field's, not the tab's close.
var _middle_typing: bool = false


func _init() -> void:
	name = "DocTabs"
	theme = StudioLook.header_theme()
	theme_type_variation = &"ToolRow"
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS
	_box = Control.new()
	_box.name = "doc_tab_room"
	_box.clip_contents = true
	_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_box.size_flags_vertical = Control.SIZE_FILL
	_box.resized.connect(_lay)
	add_child(_box)
	# The dot as the words it always was, the size of a letter: as a button
	# it took the button's height, and at 150% the bar's row grew past its
	# slot and the mark stood above the window (app_a11y). A press on it, or
	# Return with the keys on it, saves.
	_dot = Label.new()
	_dot.name = "unsaved"
	_dot.theme_type_variation = &"StatusText"
	# The accent over the status words' grey: the site's yellow for a mark.
	_dot.self_modulate = Color(1.0, 0.95, 0.35)
	_dot.text = "●"
	_dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# "Save (Ctrl+S)", the key as the person's keymap has it.
	_dot.tooltip_text = "Save (%s)" % Keymap.said("save") if not Keymap.said("save").is_empty() \
		else "Save"
	_dot.accessibility_name = "Save"
	_dot.accessibility_description = "Changed since it was saved"
	_dot.focus_mode = Control.FOCUS_ACCESSIBILITY
	_dot.mouse_filter = Control.MOUSE_FILTER_STOP
	_dot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_dot.gui_input.connect(_dot_input)
	_dot.visible = false
	_more = MenuButton.new()
	_more.name = "doc_more"
	_more.theme_type_variation = &"IconButton"
	_more.text = "⌄"
	_more.tooltip_text = "Every open model"
	_more.accessibility_name = "Every open model"
	_more.flat = true
	FocusGuard.by_keyboard(_more)
	_more.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_more.visible = false
	_more.about_to_popup.connect(_fill_more)
	_more.get_popup().id_pressed.connect(func(id: int) -> void: tab_picked.emit(id))
	BwMenu.dress(_more.get_popup())
	add_child(_more)
	_new = Button.new()
	_new.name = "doc_new"
	_new.theme_type_variation = &"IconButton"
	# A picture, never "+" as its words, which a screen reader read after
	# its name, "New tab: +" (uxaudit6 #9).
	Icons.glyph_button(_new, "plus", "New tab", 14.0)
	# A new tab, the model shown kept (ModelBar.new_tab): "New tab (Ctrl+T)"
	# once the commands are known (tell_new_tip).
	_new.tooltip_text = "New tab"
	_new.accessibility_name = "New tab"
	FocusGuard.by_keyboard(_new)
	_new.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_new.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_new.pressed.connect(func() -> void: new_wanted.emit())
	add_child(_new)
	_sync_tabs(1)


## The strip as the window's models stand, with document tabs on
## (DocumentManager.tabs_on): one tab each, [param titles] in their order,
## the one at [param shown] the tab holding the name, its dot and ×, each
## with a dot where [param dirty] says it has changes not saved.
func show_tabs(titles: PackedStringArray, shown: int, dirty: Array = []) -> void:
	_titles = titles.duplicate()
	_shown = clampi(shown, 0, maxi(titles.size() - 1, 0))
	_dirty = dirty.duplicate()
	_dirty.resize(titles.size())
	_sync_tabs(titles.size())
	_lay()
	# Its number, where Main gave the shown tab one.
	show_name()


## As many tab controls as there are tabs, the name in the one shown, each told
## how it stands.
func _sync_tabs(count: int) -> void:
	count = maxi(count, 1)
	while _tabs.size() < count:
		var tab: Control = DocTabScript.new()
		tab.name = "doc_tab_%d" % _tabs.size()
		tab.picked.connect(_picked.bind(tab))
		tab.close_pressed.connect(_closing.bind(tab))
		tab.dropped_on.connect(_dropped.bind(tab))
		# A name typed, a dot come: laid again, a frame on.
		tab.minimum_size_changed.connect(_lay_soon)
		_box.add_child(tab)
		_tabs.append(tab)
	# The name field in a tab going: put in the tab shown now, before its tab
	# is freed with it.
	var homeless: bool = false
	while _tabs.size() > count:
		var gone: Control = _tabs.pop_back()
		if _name != null and (gone.is_ancestor_of(_name) or gone.is_ancestor_of(_dot)):
			homeless = true
			_typing_parked = _typing_parked or _name.has_focus()
			_park_name()
		# Off the strip at once: a tab only queued to go kept its name among
		# the live ones' until the frame ended.
		_box.remove_child(gone)
		gone.queue_free()
	# Every other tab named first, then the one shown: "doc_tab" given while
	# the tab that had it still held it came out "doc_tab2" (a sibling's name
	# is its own), and a check pressing "doc_tab" found no tab shown.
	for n: int in _tabs.size():
		var tab: Control = _tabs[n]
		var title: String = _titles[n] if n < _titles.size() else "Untitled"
		if n != _shown:
			tab.name = "doc_tab_%d" % n
			(tab.get("close") as Button).name = "doc_close_%d" % n
		tab.call("show_as", title, n, n == _shown, n < _dirty.size() and bool(_dirty[n]))
	_tabs[_shown].name = "doc_tab"
	(_tabs[_shown].get("close") as Button).name = "doc_close"
	if _name == null:
		return
	if homeless:
		_hold_shown()
	else:
		_hold_soon()


## The name field is owed to the tab shown ([method _hold_soon]).
var _hold_owed: bool = false
## The name had the keys when the tab holding it went: it takes them again
## in the tab shown.
var _typing_parked: bool = false


## The name field and the dot moved to the tab shown once this frame's calls
## have said which it is, at most once a frame. A tab not shown closed is
## shown first, then the one beside it, then taken off the strip
## (Main.close_view, _drop_view): three showings in one frame, and the field
## went into each tab in turn and back into the first, three times into the
## tree in one frame, which the settle guard names a layout that never
## settles (doctabs, redprobes2). Moved here, it goes once, to where the
## strip stands at the end.
func _hold_soon() -> void:
	if _hold_owed:
		return
	_hold_owed = true
	_hold_shown.call_deferred()


func _hold_shown() -> void:
	_hold_owed = false
	if _name != null and not _tabs.is_empty():
		_hold_in(_tabs[clampi(_shown, 0, _tabs.size() - 1)])
	_typing_parked = false


## The name field and the Save dot out of whichever tab held them.
func _park_name() -> void:
	for control: Control in [_name, _dot]:
		if control != null and control.get_parent() != null:
			control.get_parent().remove_child(control)


## The name field and the dot in [param tab]'s row, before its own dot and ×:
## the tab shown. A field being typed in stays where it is.
func _hold_in(tab: Control) -> void:
	var row: HBoxContainer = tab.get("row")
	var holder: Node = _name.get_parent()
	if holder == row:
		return
	# A phone's top bar holds it (PhoneShell): its own there.
	if holder != null and not _box.is_ancestor_of(holder):
		return
	var typing: bool = _name.has_focus() or _typing_parked
	_park_name()
	row.add_child(_name)
	row.move_child(_name, 0)
	row.add_child(_dot)
	row.move_child(_dot, 1)
	if typing:
		_name.grab_focus()
	show_name.call_deferred()


## The room the bar gives the tabs, in units (ModelBar._fit_mark): the tab
## shown is always on the strip; the others stand round it while they fit,
## the rest in the list (⌄).
func fit(room: float) -> void:
	if is_equal_approx(room, _room):
		return
	_room = room
	_lay()


var _lay_owed: bool = false


func _lay_soon() -> void:
	if not _lay_owed:
		_lay_owed = true
		(func() -> void:
			_lay_owed = false
			_lay()).call_deferred()


## Which tabs stand on the strip, and where: a run along the order that holds
## the tab shown, begun as far left as the room lets; the box as wide as they
## are; ⌄ shown while any is left off, saying how many.
func _lay() -> void:
	if _tabs.is_empty():
		return
	var gap: float = float(get_theme_constant(&"separation"))
	var plan: Dictionary = _plan(_room if _room < INF else 1e9)
	for tab: Control in _tabs:
		tab.call("squeeze", float(plan["most"]))
	var from: int = plan["from"]
	var to: int = plan["to"]
	_from = from
	_to = to
	var x: float = 0.0
	var tall: float = _box.size.y
	for n: int in _tabs.size():
		var tab: Control = _tabs[n]
		tab.visible = n >= from and n <= to
		if not tab.visible:
			continue
		var own: Vector2 = tab.get_combined_minimum_size()
		tab.position = Vector2(x, floorf((tall - own.y) * 0.5) if tall > own.y else 0.0)
		tab.size = own
		x += own.x + gap
	var across: float = maxf(x - gap, 0.0)
	if not is_equal_approx(_box.custom_minimum_size.x, across):
		_box.custom_minimum_size.x = across
	var left_off: int = _tabs.size() - (to - from + 1)
	_more.visible = left_off > 0
	_more.text = "⌄ %d" % left_off if left_off > 0 else "⌄"
	_more.accessibility_name = tr("Every open model") + (" (%d more)" % left_off if left_off > 0 else "")
	var high: float = 0.0
	for tab: Control in _tabs:
		high = maxf(high, tab.get_combined_minimum_size().y)
	if not is_equal_approx(_box.custom_minimum_size.y, high):
		_box.custom_minimum_size.y = high
	# Laid again, each on the name's line where it stands now.
	_redraw_tabs()


## The fewest units another tab's words are squeezed to before tabs go into
## ⌄: a tab's fair least, about seven letters and "…" ("Lightho…"), or its
## whole title where that is shorter. At 32 (two letters, "Ca…") a tab said
## nothing a person could pick it by (shots438, 1536 across); the app bar's
## search gives the tabs its room, to its picture alone, before any tab is
## squeezed past this (ModelBar._fit_mark).
const WORDS_LEAST := 56.0


## The strip in [param room]: {most, from, to}, the most units each other
## tab's words take and the run of tabs that stands, the tab shown in it.
## [param shown_wide]: the tab shown across, its name in it, as the bar asks
## it before it gives the room; less than nothing for the tab as it stands.
## One plan for laying the strip ([method _lay]) and for the bar's asking how
## many tabs would stand whole ([method whole_in]): the bar judged two whole
## tabs by a sum of its own while the strip cut the second to its fair least,
## "My first house" beside "Lighth…" and ⌄ 1 at 1180 (polish2).
func _plan(room: float, shown_wide: float = -1.0) -> Dictionary:
	var gap: float = float(get_theme_constant(&"separation"))
	var shown: int = clampi(_shown, 0, _tabs.size() - 1)
	var width_at := func(n: int, most: float) -> float:
		return shown_wide if n == shown and shown_wide >= 0.0 else float(_tabs[n].call("width_with", most))
	# The other tabs' words squeezed, as a browser's tabs are, before any
	# goes into ⌄: each to the same most, no fewer than WORDS_LEAST units.
	var most: float = _words_most(0, _tabs.size() - 1, room, gap, width_at)
	var widths: Array[float] = []
	for n: int in _tabs.size():
		widths.append(float(width_at.call(n, most)))
	# The first place a run holding the tab shown fits from, then as far on
	# as the room lets.
	var from: int = shown
	for start: int in range(0, shown + 1):
		if _run(widths, start, shown, gap) <= room:
			from = start
			break
	var to: int = shown
	while to + 1 < _tabs.size() and _run(widths, from, to + 1, gap) <= room:
		to += 1
	# With tabs gone into ⌄, those that stand share the room the others
	# left: their words as long as it lets, up to whole, not each held at
	# the least that every tab would have needed to stand.
	if to - from + 1 < _tabs.size():
		most = _words_most(from, to, room, gap, width_at)
	return {"most": most, "from": from, "to": to}


## The most units each other tab's words may take for the tabs [param from]
## to [param to] to stand in [param room], each [param width_at] (n, most)
## across: INF where they fit whole; WORDS_LEAST where not even that does.
func _words_most(from: int, to: int, room: float, gap: float, width_at: Callable) -> float:
	var across_at := func(most: float) -> float:
		var total: float = 0.0
		for n: int in range(from, to + 1):
			total += float(width_at.call(n, most)) + (gap if n > from else 0.0)
		return total
	if across_at.call(INF) <= room:
		return INF
	if across_at.call(WORDS_LEAST) > room:
		return WORDS_LEAST
	var low: float = WORDS_LEAST
	var high: float = 0.0
	for n: int in range(from, to + 1):
		high = maxf(high, float(_tabs[n].call("natural_words")))
	while high - low > 1.0:
		var mid: float = floorf((low + high) * 0.5)
		if across_at.call(mid) <= room:
			low = mid
		else:
			high = mid
	return low


## Whether every tab stands on the strip with its words whole in [param room].
func fits_whole(room: float) -> bool:
	var gap: float = float(get_theme_constant(&"separation"))
	var total: float = 0.0
	for n: int in _tabs.size():
		total += float(_tabs[n].call("natural_width")) + (gap if n > 0 else 0.0)
	return total <= room


## Across every tab on the strip, as [method _lay] lays them in the room
## [method fit] gives: each other tab's words at most [param most] units (INF:
## whole; WORDS_LEAST: its fair least) and the shown one with its name
## [param name_box] units wide. For the app bar to ask what the tabs need of
## it before it gives them room (ModelBar._fit_mark).
func across(most: float, name_box: float) -> float:
	var gap: float = float(get_theme_constant(&"separation"))
	var shown: int = clampi(_shown, 0, _tabs.size() - 1)
	var total: float = 0.0
	for n: int in _tabs.size():
		var wide: float = shown_without_name(true) + name_box if n == shown \
			else float(_tabs[n].call("width_with", most))
		total += wide + (gap if n > 0 else 0.0)
	return total


## How many tabs the strip would stand whole in [param room], the shown one's
## name [param name_box] wide: the tab shown and each other on the strip with
## its words whole, as [method _lay] would lay them. For the app bar to fold
## its menus before fewer than two stand (ModelBar._fit_mark).
func whole_in(room: float, name_box: float) -> int:
	if _tabs.is_empty():
		return 0
	var shown: int = clampi(_shown, 0, _tabs.size() - 1)
	var plan: Dictionary = _plan(room, shown_without_name(true) + name_box)
	var whole: int = 0
	for n: int in range(int(plan["from"]), int(plan["to"]) + 1):
		if n == shown or float(plan["most"]) + 0.5 >= float(_tabs[n].call("natural_words")):
			whole += 1
	return whole


## The room the tabs have now (ModelBar._fit_mark), INF before it says.
func room() -> float:
	return _room


## Across the tabs from [param from] to [param to], the gaps between them.
static func _run(widths: Array[float], from: int, to: int, gap: float) -> float:
	var across: float = 0.0
	for n: int in range(from, to + 1):
		across += widths[n] + (gap if n > from else 0.0)
	return across


## What the strip takes whatever else it shows: the tab shown without its
## name, ⌄ where there is more than one tab, and +. With [param at_least], ⌄
## as it reads at the strip's least, every other tab in it ("⌄ 5"), not as it
## reads now: what it reads follows the room the bar gives the tabs (_lay), so
## the bar's fold table (ModelBar.row_needs) measured the row 12 units wider
## while tabs were in ⌄ than while none were, and folded by the tabs' room
## (ahmerge). And with it, the unsaved dot counted whether it shows or not
## ([method dot_room]).
func least_without_name(at_least: bool = false) -> float:
	var gap: float = float(get_theme_constant(&"separation"))
	var across: float = shown_without_name(at_least) + gap + _new.get_combined_minimum_size().x
	if _tabs.size() > 1:
		across += gap + _more.get_combined_minimum_size().x
		if at_least:
			var font: Font = _more.get_theme_font(&"font")
			var size: int = _more.get_theme_font_size(&"font_size")
			across += font.get_string_size("⌄ %d" % (_tabs.size() - 1), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x \
				- font.get_string_size(_more.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return across


## The tab shown across without the name it holds; with [param dot_kept], its
## unsaved dot counted whether it shows or not ([method dot_room]).
func shown_without_name(dot_kept: bool = false) -> float:
	var shown: Control = _tabs[clampi(_shown, 0, _tabs.size() - 1)]
	var held: float = _name.get_combined_minimum_size().x if _name != null and shown.is_ancestor_of(_name) else 0.0
	return shown.get_combined_minimum_size().x - held + (dot_room() if dot_kept else 0.0)


## What the unsaved dot and the gap before it would add to the tab shown,
## while it is hidden: 0 while it shows (the tab's width holds it then) or the
## tab does not hold it (a phone's top bar has it). Every judgement of the
## app bar's room counts it either way, so a change and a save never refold
## the bar: at German 1024 its coming took the six menus into one "Menü" and
## its going gave them back, the tab jumping 350 px at every part put down and
## every save (uxaudit12 #3).
func dot_room() -> float:
	var shown: Control = _tabs[clampi(_shown, 0, _tabs.size() - 1)]
	if _dot.visible or not shown.is_ancestor_of(_dot):
		return 0.0
	var row: Control = _dot.get_parent() as Control
	return _dot.get_combined_minimum_size().x + float(row.get_theme_constant(&"separation"))


## The tabs on the strip now, by their places along it (from, to).
func on_strip() -> Vector2i:
	return Vector2i(_from, _to)


## Every open model, for ⌄: each with its dot, the one shown ticked.
func _fill_more() -> void:
	var popup: PopupMenu = _more.get_popup()
	popup.clear()
	for n: int in _titles.size():
		var dirty: bool = n < _dirty.size() and bool(_dirty[n])
		popup.add_radio_check_item(_titles[n] + ("  ●" if dirty else ""), n)
		popup.set_item_checked(popup.get_item_index(n), n == _shown)
	BwMenu.dress(popup)


func _picked(tab: Control) -> void:
	var n: int = _tabs.find(tab)
	if n >= 0 and n != _shown:
		tab_picked.emit(n)


func _closing(tab: Control) -> void:
	var n: int = _tabs.find(tab)
	if n < 0:
		return
	if n == _shown:
		close_wanted.emit()
	else:
		tab_close_wanted.emit(n)


## A tab dragged from [param from] let go on [param tab], before it or after.
func _dropped(from: int, before: bool, tab: Control) -> void:
	var onto: int = _tabs.find(tab)
	if onto < 0 or from < 0 or from >= _tabs.size():
		return
	var to: int = onto if before else onto + 1
	if from < to:
		to -= 1
	if to != from:
		tab_moved.emit(from, to)


func _can_drop_data(_where: Vector2, data: Variant) -> bool:
	return data is Dictionary and (data as Dictionary).has(DocTabScript.DRAG)


## Let go past the tabs (on ⌄, +, or the strip's end): the last.
func _drop_data(_where: Vector2, data: Variant) -> void:
	var from: int = int((data as Dictionary)[DocTabScript.DRAG])
	if from >= 0 and from < _tabs.size() - 1:
		tab_moved.emit(from, _tabs.size() - 1)


## A model's title short enough for a tab of its own: at most 18 letters.
static func cut_title(title: String) -> String:
	return title if title.length() <= 18 else title.left(17).rstrip(" ,;:-") + "…"


## The tab pressed at [param n] along the strip, as a person's press does: a
## probe's way in.
func pick(n: int) -> void:
	tab_picked.emit(n)


## The model bar's name field, in the tab shown between its words' place and
## its dot.
##
## Its width is the bar's to give (ModelBar._fit_mark, PhoneShell._share_top),
## never its words': a field that grew to its text (expand_to_text_length)
## was as wide as the longest name, and at 390 a 25-letter name put the
## phone's Menu past the screen's edge, at 600 and 768 the studio's row
## onto a second line (phonebar, 12-06). Past its room the name is cut
## with "…" ([method show_name]), the whole of it in its tooltip and in the
## field once it is tapped to rename.
func hold_name(field: LineEdit) -> void:
	_name = field
	field.theme = StudioLook.header_theme()
	# Words on the tab until it is clicked to rename, then a field.
	field.flat = true
	field.custom_minimum_size = Vector2(NAME_LEAST, 0)
	# A drag begun on the name moves the tab; a click that does not, names it.
	field.gui_input.connect(_name_input)
	# Its line is every tab's (words_line): moved, they are drawn on it again.
	field.item_rect_changed.connect(_redraw_tabs)
	field.focus_entered.connect(func() -> void: _keys_on = Engine.get_process_frames())
	field.set_drag_forwarding(Callable(), _can_drop_on_name, _drop_on_name)
	_park_name()
	_hold_in(_tabs[_shown])
	dress_name()


## A press on the name field, not yet typed in: held until it is a click (the
## field takes the keys, and the whole name, as a click always gave it) or a
## drag past a few units (the tab moves, as any other tab's drag). The field's
## own press, let through, took the keys at once and a drag selected words.
##
## Typed in means it had the keys before this press: Godot gives a pressed
## control the keys before it hears the press, so the field always had them
## here and every drag of the shown tab selected its name instead (doctabs_flow,
## "unmoved", in the browser and on a desktop alike; phonefix).
func _name_input(event: InputEvent) -> void:
	if not _name.editable:
		_pressed_at = Vector2.INF
		return
	var press := event as InputEventMouseButton
	# The middle button closes the tab, as on any other tab, unless the name
	# had the keys before it was pressed: the press may give them to the field
	# first (the drag's trap), and its lift, a frame on, read that as typing
	# and was never heard (tabfix).
	if press != null and press.button_index == MOUSE_BUTTON_MIDDLE:
		if press.pressed:
			_middle_typing = _name.has_focus() and _keys_on != Engine.get_process_frames()
		if _middle_typing:
			return
		_name.accept_event()
		if not press.pressed:
			if _name.has_focus():
				_name.release_focus()
			close_wanted.emit()
		return
	if _pressed_at == Vector2.INF and _name.has_focus() and _keys_on != Engine.get_process_frames():
		return
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		_name.accept_event()
		if press.pressed:
			_pressed_at = press.position
		elif _pressed_at != Vector2.INF:
			_pressed_at = Vector2.INF
			_name.grab_focus()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _pressed_at != Vector2.INF:
		_name.accept_event()
		if motion.position.distance_to(_pressed_at) > DRAG_AFTER and _tabs.size() > 1:
			_pressed_at = Vector2.INF
			var tab: Control = _tabs[clampi(_shown, 0, _tabs.size() - 1)]
			# The keys the press gave it go: a tab dragged is not renamed.
			_name.release_focus()
			_name.force_drag(DocTabScript.drag_of(tab), DocTabScript.preview_of(tab))


## Units a press on the name moves before it is a drag of the tab.
const DRAG_AFTER := 6.0


func _can_drop_on_name(_where: Vector2, data: Variant) -> bool:
	return data is Dictionary and (data as Dictionary).has(DocTabScript.DRAG)


func _drop_on_name(where: Vector2, data: Variant) -> void:
	var tab: Control = _tabs[clampi(_shown, 0, _tabs.size() - 1)]
	_dropped(int((data as Dictionary)[DocTabScript.DRAG]), where.x < _name.size.x * 0.5, tab)


## The least a name's field is across, in units: "Untitled" a tab no
## narrower than it was when the field grew to its words.
const NAME_LEAST := 48.0


## The width the name wants, in its field's units: its words and the
## field's margins, a unit for the caret.
func name_wants() -> float:
	var font: Font = _name.get_theme_font("font")
	var words: float = font.get_string_size(_name.atr(_name.text) + _number(), HORIZONTAL_ALIGNMENT_LEFT, -1,
		_name.get_theme_font_size("font_size")).x
	return ceilf(words + _name.get_theme_stylebox("normal").get_minimum_size().x + 1.0)


## " 2" where Main numbers the shown tab "Untitled 2" (Main._title_of) and the
## field holds the model's own name, Untitled; "" otherwise.
func _number() -> String:
	if _name == null or _shown >= _titles.size():
		return ""
	# The tab's number after the model's own name ("House 2" of a House opened
	# beside another, polish6), as "Untitled 2" of an Untitled: never the
	# field's, which keeps the model's name.
	var own: String = _name.text.strip_edges()
	var title: String = _titles[_shown]
	if own.is_empty() or not title.begins_with(own + " ") \
			or not title.substr(own.length() + 1).is_valid_int():
		return ""
	return title.substr(own.length())


## The model's name drawn over its field while nobody types in it: cut at a
## word with "…" where the field is narrower than the name, as a label is,
## and in the language ("Unbenannt"). A field draws its text as it is from
## its start, cut wherever its edge falls: at 320 the bar read "Wide pr"
## (wide150), and "Untitled" in every language. Typing shows the field's
## own. Dressed again whenever the field's look changes (PhoneShell sets a
## finger's size).
func dress_name() -> void:
	var shown: Label = _name.get_node_or_null(^"shown_name") as Label
	if shown == null:
		shown = Label.new()
		shown.name = "shown_name"
		shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name.add_child(shown)
		shown.resized.connect(show_name)
		# And as the field's own room changes, which is what it is cut to: the
		# label is never narrower than the words it holds, so a field made
		# narrower under it (a phone's top bar giving way at 150%) left it
		# drawn at its old width, "Wide prob" over Undo (wide150, reds5).
		_name.resized.connect(show_name)
		_name.text_changed.connect(show_name.unbind(1))
		_name.focus_entered.connect(show_name)
		_name.focus_exited.connect(show_name)
	# The field's colour as its theme gives it, never as the field has it at
	# the moment: show_name makes the field's own words transparent while the
	# label shows them, and a read that met that drew the title blank, once
	# after the label's resize and again as Take the tour put the example
	# car away for "My first house" (firstbuild4: the tab stood empty, its
	# dot and × alone, until the next dressing).
	_name.remove_theme_color_override("font_color")
	var drawn: Color = _name.get_theme_color("font_color")
	if _name.theme != null and _name.theme.has_color(&"font_color", &"LineEdit"):
		drawn = _name.theme.get_color(&"font_color", &"LineEdit")
	shown.add_theme_color_override("font_color", drawn)
	shown.add_theme_font_override("font", _name.get_theme_font("font"))
	shown.add_theme_font_size_override("font_size", _name.get_theme_font_size("font_size"))
	var face: StyleBox = _name.get_theme_stylebox("normal")
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Where the typed words start, and on to the field's edge: the margin at
	# its end is the caret's, and nobody types while the name is drawn.
	shown.offset_left = face.get_margin(SIDE_LEFT)
	shown.offset_right = 0.0
	show_name()


## The strip's one line for its words, in the window's units (a y): where the
## shown tab's name stands, as its Label lays its one line (its margins, the
## half of what is left over taken down to a whole unit, then the font's
## ascent). Every other tab draws its words on it (DocTab._draw_words), so the
## tab that has just given the name up stands on the name's line in the same
## frame: laid on their own boxes, they stood 1 to 3 px lower (tabfix, the
## strip's pixels). NAN while the strip holds no name (a phone's top bar does).
func words_line() -> float:
	if _name == null or not _box.is_ancestor_of(_name):
		return NAN
	var shown: Label = _name.get_node_or_null(^"shown_name") as Label
	if shown == null:
		return NAN
	var font: Font = shown.get_theme_font("font")
	var size: int = shown.get_theme_font_size("font_size")
	var face: StyleBox = shown.get_theme_stylebox("normal")
	var inner: float = shown.size.y - face.get_margin(SIDE_TOP) - face.get_margin(SIDE_BOTTOM)
	return shown.global_position.y + face.get_margin(SIDE_TOP) \
		+ floorf((inner - font.get_height(size)) * 0.5) + font.get_ascent(size)


## Every tab drawn again: the name's line moved (words_line).
func _redraw_tabs() -> void:
	for tab: Control in _tabs:
		tab.queue_redraw()


## The name as it is now, cut where it must be: ModelBar calls it as the
## name changes (model_named), which a field's text set in code does not
## tell its text_changed.
func show_name() -> void:
	if _name == null:
		return
	var shown: Label = _name.get_node_or_null(^"shown_name") as Label
	if shown == null:
		return
	var typing: bool = _name.has_focus()
	# Against the field's room, not the label's size, which grows to its
	# words.
	var room: float = _name.size.x - shown.offset_left + shown.offset_right
	# "Untitled 2" where Main numbers the tab (Main._title_of): the field
	# keeps the model's own name, Untitled, which renaming replaces whole.
	var number: String = _number()
	var whole: String = shown.atr(_name.text) + number
	var cut: bool = _wide(shown, whole) > room
	# Cut by us, at the last letter that leaves room for "…", the one
	# character, right after it: Godot's own cut at a word gave up most of
	# the room ("The H ..." in 118 points at 390, a space and three dots).
	shown.text = cut_to(shown, whole, room) if cut else (_name.text if number.is_empty() else whole)
	# The whole name where the tab shows less of it; what the field is for
	# where it shows all.
	# Untranslated: the tooltip says it in the language of the moment it shows,
	# and a translated one kept the last language's words (studio_words: "Wie
	# dieses Modell heißt" in the French walk).
	_name.tooltip_text = _name.text if cut else "What this model is called"
	shown.visible = not typing
	if typing:
		_name.remove_theme_color_override("font_color")
	else:
		_name.add_theme_color_override("font_color", Color(0, 0, 0, 0))


## [param words] as wide as [param shown] draws them.
static func _wide(shown: Label, words: String) -> float:
	return shown.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1,
		shown.get_theme_font_size("font_size")).x


## The most of [param words] that fits [param room] with "…" after it, no
## space or comma left before the "…"; "…" alone where not a letter fits.
static func cut_to(shown: Label, words: String, room: float) -> String:
	var low: int = 0
	var high: int = words.length()
	while low < high:
		var mid: int = (low + high + 1) >> 1
		if _wide(shown, _ended(words.left(mid))) <= room:
			low = mid
		else:
			high = mid - 1
	return _ended(words.left(low))


static func _ended(kept: String) -> String:
	return kept.rstrip(" ,;:-–—·") + "…"


## The dot, the bar's Save, while the model has changes not saved.
func show_unsaved(unsaved: bool) -> void:
	if _dot.visible != unsaved:
		_dot.visible = unsaved
	if _shown < _dirty.size() and bool(_dirty[_shown]) != unsaved:
		_dirty[_shown] = unsaved


func is_unsaved_shown() -> bool:
	return _dot.visible


## A click on the dot (let go over it), a finger's tap, or Return with the keys
## on it: Save.
func _dot_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT and not press.pressed:
		_dot.accept_event()
		save_wanted.emit()
	elif event.is_action_pressed(&"ui_accept"):
		_dot.accept_event()
		save_wanted.emit()


## Its tooltip with the key as this keyboard writes it: "Save (Ctrl+S)".
func tell_save_tip(words: String) -> void:
	_dot.tooltip_text = words


## The +'s, the same way: "New tab (Ctrl+T)", "New tab (Alt+Shift+N)" in a browser.
func tell_new_tip(words: String) -> void:
	_new.tooltip_text = words


## How many tabs the strip draws.
func count() -> int:
	return _titles.size()


## The tabs' controls by the names a browser check presses them by: the tab
## shown "doc_tab", its × "doc_close"; each other tab on the strip
## "doc_tab_N" and its × "doc_close_N", N its place along the strip; ⌄
## "doc_more" while it shows; the dot as the save control while it shows
## (tabs and firstminute press it).
func controls_by_name() -> Dictionary:
	var out: Dictionary = {"doc_new": _new}
	for n: int in _tabs.size():
		var tab: Control = _tabs[n]
		if tab.is_queued_for_deletion() or not tab.visible:
			continue
		out[String(tab.name)] = tab
		var close: Button = tab.get("close")
		out[String(close.name)] = close
	if _more.visible:
		out["doc_more"] = _more
	if _dot.visible:
		out["save"] = _dot
	return out
