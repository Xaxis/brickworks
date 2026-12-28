## The model tree: every sub-assembly by name, inside the ones it is in,
## with how many parts it has and whether it is hidden or locked.
##
## Studio and LDCad both have this, and it is how a model built as a kit
## is found again: "Bag 3", the left wing, the engine. A row selects its
## parts in the view; a double-click edits inside it; its name can be
## typed over; dragging a row onto another puts it inside that one, and
## onto the model puts it back at the top. The eye and the lock on each
## row hide and lock it whole.
##
## Sections suggested (SectionsUi, Suggest sections) are listed under the
## model's own rows, numbered in the order they would be built, with what
## to do with them under the tree: accept one or all (each a sub-assembly,
## one undo), rename (a double-click or F2), merge (drag one onto another,
## or Merge), split, evaluate, break out and the exploded view.
class_name Outliner
extends PanelContainer

const WIDE := 240.0
const TOOLS := "res://assets/ui/tools/"
## The tree's columns: the name, which gives way (an ellipsis on it alone),
## how many (a kind's "×100", an assembly's parts), always whole, and the eye
## and the lock. The count shared the eye's column and the name's: on the
## corner shop "Plate 1×1 Round ×…" and the model's 797 drawn under its eye
## (uxaudit5 item 8). The eye and the lock are at the end of the name's own
## cell, and only on the row under the pointer, or where the row is hidden
## (its eye) or locked (its lock), as Figma's layers show theirs: in a column
## of their own on every row they took the names' room, and the corner shop's
## read "Brick 1×1 ...", "Glass for ..." (the lead, 12-09). On a touch screen,
## which has no pointer over a row, every row has both. A part's name too long
## for its row keeps what tells it apart (PartWords.cut), whole in its tooltip.
const NAME := 0
const COUNT := 1
const TOGGLES := NAME
## Button ids on a row.
const EYE := 0
const LOCK := 1
const ACCEPT := 2
## A suggestion's row and the row over them: never an assembly's path,
## which cannot hold "#" at the start of a name.
const SUGGESTED := "#suggested"
const SUGGESTION := "#suggestion:"
## A kind of part's row under the assembly it is loose in (uxfixG): "#kind:"
## then a number of its own ([member _kinds] holds what it is).
const KIND := "#kind:"
## Someone else's file (FileModels, modeltree): a sub-model the model places
## more than once, "#def:" then its definition, its copies' rows under it; and
## a section of the file nothing places, "#unplaced:" then its key.
const DEF := "#def:"
const UNPLACED := "#unplaced:"
## A part an unplaced section places, listed under its row to be read: no
## part in the model, so nothing to select, carry or rename.
const UNPLACED_PART := "#unplacedpart:"
## A kind's picture beside its name, units: the parts browser's, small.
const KIND_PICTURE := 22
## The row of the sub-assembly being edited, in the tree and in a file's list.
const EDITING_TINT := Color(0.36, 0.6, 1.0, 0.18)

var shell: Shell
var assemblies: Assemblies
## The parts' pictures (Main's), beside each kind's name.
var thumbnails: PartThumbnails
## Each kind's row: its metadata -> {path, part, colour, ids}, worked out with
## the tree; and the rows waiting on a picture, by its key -> their metadata.
var _kinds: Dictionary = {}
var _kind_pictures: Dictionary = {}
## Said in the tree's place while the model has no parts.
var _empty: Label
## Over the tree, where the model's parts and its LDraw lines are not one
## count (a hose drawn in segments is a line each): both, in one place.
var _lines_note: Label
## A "#def:" row's copies, by its metadata -> their paths.
var _def_paths: Dictionary = {}
## How many parts each assembly holds as a builder counts them, by path, the
## model's own by "" ([method _pieces_by_path]), as the tree was last drawn.
var _pieces: Dictionary = {}
## [method _pieces_by_path]'s last answer, and the model it was for.
var _counted: Dictionary = {}
var _counted_at: Array = []
## The opened file's sections nothing places (ModelStore.unplaced_sections),
## and the model they were read for.
var _unplaced: Array = []
var _unplaced_at: Array = []
## Sections (SectionsUi), once the shell has made them (Shell.sections):
## null until something asks for one, and the buttons say what they would do.
var sections: Node = null

var _open: bool = true
## Its header, as every section of a column wears (PanelStack.Head): the
## chevron, "Model tree" and how many sub-assemblies, a click folding it.
var section_head: PanelStack.Head
var _header: Button
var _count: Label
var _tree: Tree
var _shown: String = ""
var _looked_at: int = 0
var _icons: Dictionary = {}
## A row being renamed holds its path here, so a refresh mid-edit does
## not throw the typing away.
var _renaming: bool = false

signal toggled(open: bool)


## What an empty model says, in one wording wherever it is said: the Model
## tab's line while the tab is in sight, else the status line's facts (Main
## says it in one place only, uxfixG), the floor it stands on named.
static func empty_words(on_plate: bool) -> String:
	return "Nothing built yet: pick a part, then click the baseplate" if on_plate \
		else "Nothing built yet: pick a part, then click the ground"


## What an empty model's status line says with [param part] (its name) in
## hand: what a click or a tap does with it, as the first part's card says
## (FirstPart). It said "pick a part" with a part in hand (uxaudit9 #7).
static func hand_words(part: String, on_plate: bool, touch: bool) -> String:
	if touch:
		return ("Tap the baseplate to put the %s down" if on_plate else "Tap the ground to put the %s down") % part
	return ("Click the baseplate to put the %s down" if on_plate else "Click the ground to put the %s down") % part


## Light or dark changed (BwTheme.set_dark): its face laid in the new one.
func retheme() -> void:
	PanelStack.dress_section(self)
	# Its rows drawn again in the new ink: their eyes, locks and counts keep
	# the colours they were made in, and a light tree held the dark theme's
	# pale ink (uxfixG).
	if _tree != null:
		_shown_base = ""
		_refresh.call_deferred(true)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(BwTheme.FOLLOWS)
	PanelStack.dress_section(self)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	section_head = PanelStack.Head.new("Model tree",
		"The model's sub-assemblies by name, inside one another")
	section_head.pressed.connect(func() -> void: set_open(not _open))
	column.add_child(section_head)
	_header = section_head.button
	_count = section_head.count

	_lines_note = Label.new()
	_lines_note.name = "ModelLines"
	_lines_note.theme_type_variation = &"PanelNote"
	_lines_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lines_note.mouse_filter = Control.MOUSE_FILTER_PASS
	_lines_note.visible = false
	column.add_child(_lines_note)

	_tree = Tree.new()
	_tree.accessibility_name = "Model tree"
	_tree.hide_root = false
	_tree.columns = 2
	_tree.set_column_expand(NAME, true)
	_tree.set_column_clip_content(NAME, true)
	_tree.set_column_expand(COUNT, false)
	_tree.select_mode = Tree.SELECT_ROW
	_tree.allow_rmb_select = true
	_tree.focus_mode = Control.FOCUS_CLICK
	# A key pressed with a row chosen is the window's (Y breaks the section
	# out, F fits it), not a search of the rows by their first letters.
	_tree.allow_search = false
	# As tall as the column gives it (PanelStack), and never less than
	# a few rows.
	_tree.custom_minimum_size = Vector2(WIDE - 16.0, 60)
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.add_theme_constant_override("button_margin", 2)
	_tree.drop_mode_flags = Tree.DROP_MODE_ON_ITEM
	# A carry scrolls the tree at its edges by _edge_scroll, not Godot's.
	_tree.add_theme_constant_override("scroll_speed", 0)
	_tree.item_selected.connect(_on_selected)
	# Every press on a row, the one chosen already too (item_selected is not
	# said again for it): an unplaced section's opens or folds.
	_tree.item_mouse_selected.connect(_on_mouse_selected)
	_tree.item_activated.connect(_on_activated)
	_tree.item_edited.connect(_on_edited)
	_tree.button_clicked.connect(_on_button)
	# subexport: a right click on a row, its menu.
	_tree.gui_input.connect(_on_tree_input)
	# The eye and the lock follow the pointer (hover); the names are fitted
	# to the name's cell as it is wide (_fit_names).
	_tree.mouse_exited.connect(func() -> void: hover(null))
	_tree.resized.connect(_fit_soon)
	_tree.set_drag_forwarding(_drag_data, _can_drop, _drop)
	column.add_child(_tree)
	# An empty model says what to do, in one line, where its tree would be
	# (uxfixG): it was a lone row, "Model 0".
	_empty = Label.new()
	_empty.name = "ModelEmpty"
	_empty.theme_type_variation = &"PanelNote"
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Its words the status line's, drawn in the language as a Label's are.
	_empty.text = empty_words(true)
	_empty.visible = false
	column.add_child(_empty)

	# A row's drag begins from the press that chose it (_carry_input), a
	# finger's from its move as the window hears it (_heard).
	_tree.gui_input.connect(_carry_input)
	get_window().window_input.connect(_heard)
	# A name typed over ends in item_edited; Esc ends it with nothing said,
	# and the tree then stood as it was (refreshes held for the typing)
	# until the next rename. Its editor going is heard as well.
	for child: Node in _tree.get_children(true):
		if child is Popup and not child is PopupMenu:
			(child as Popup).popup_hide.connect(_rename_ended, CONNECT_DEFERRED)

	var hint := Label.new()
	_hint = hint
	# A finger lifts a row by holding it first (_carry_input).
	hint.text = "Double-tap to edit inside; hold one, then drag it onto another to nest" \
		if DisplayServer.is_touchscreen_available() \
		else "Double-click to edit inside; drag onto another to nest"
	# The panels' note role (its size and faint ink, light or dark): it was
	# 11 units of white at half strength, unread on a light tree.
	hint.theme_type_variation = &"PanelNote"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(WIDE - 16.0, 0)
	column.add_child(hint)
	_strip = HFlowContainer.new()
	_strip.add_theme_constant_override("h_separation", 4)
	_strip.add_theme_constant_override("v_separation", 4)
	_strip.custom_minimum_size = Vector2(WIDE - 16.0, 0)
	# As tall as it has stood at this width: its buttons come and go with
	# what is chosen (Evaluate, Break out) and wrap to a second line, and the
	# tree above gave up those 34 units the moment a row was chosen, so a row
	# near its foot slid up out from under the pointer (tree_rows, uxfixG:
	# the model's kinds made the tree long enough to reach its foot).
	_strip.sort_children.connect(_keep_strip_height)
	column.add_child(_strip)
	for row: Array in STRIP:
		var button := Button.new()
		button.text = str(row[1])
		button.name = str(row[0])
		Keymap.tell(button, str(row[2]))
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 11)
		var id: String = row[0]
		button.pressed.connect(func() -> void: _strip_pressed(id))
		_strip.add_child(button)
		_buttons[id] = button

	var density: float = Icons.density(self)
	for name: String in ["show_all", "hide", "lock", "unlock", "accept"]:
		var path: String = TOOLS + name + ".svg"
		if FileAccess.file_exists(path):
			_icons[name] = Icons.icon_for(path, 14.0, density)
	assemblies.changed.connect(func() -> void: _refresh(true))
	assemblies.entered_changed.connect(func(_path: String) -> void: _refresh(true))
	shell.world.rebuilt.connect(func(_b: int, _c: int, _t: int) -> void: _refresh(false))
	shell.builder.selection_changed.connect(func(_n: int) -> void: _mark_selected())
	_refresh(true)


## The buttons under the tree: name, words, tooltip.
const STRIP: Array = [
	["sections_suggest", "Suggest sections",
		"How a builder would split the model into sections, as a set into bags"],
	["sections_accept_all", "Accept all", "Make every suggested section a sub-assembly: one undo"],
	["sections_accept", "Accept", "Make the chosen suggestion a sub-assembly"],
	["sections_merge", "Merge",
		"Put the chosen suggestion in with the one it is joined to most (or drag it onto another)"],
	["sections_split", "Split", "Part the chosen suggestion in two where it is held least"],
	["sections_dismiss", "Dismiss", "Put the suggestions away"],
	["sections_evaluate", "Evaluate…",
		"The chosen section on its own: parts, weight, whether it holds together and stands, what joins it, its steps"],
	["sections_break_out", "Break out",
		"Pull the chosen section away from the model to work on it ({break_out}); again puts it back"],
	["sections_explode", "Exploded view", "Every section apart, and back together ({explode})"],
]

## The tree's state but for the suggestion, when it was last drawn.
var _shown_base: String = ""
## What the tree was last worked out from (_refresh).
var _made_from: Array = []
var _strip: HFlowContainer
var _buttons: Dictionary = {}
var _hint: Label
## No line of how to use it (the studio's frame, 12-06: no prose in the
## column; the tree's tooltip says it, the ? overlay holds the keys).
var wordless: bool = false:
	set(value):
		wordless = value
		if _hint != null:
			_tree.tooltip_text = _hint.text if value else ""
			_hint.visible = _hint.visible and not value


## Which suggestion's row is chosen, or 0.
func _chosen_suggestion() -> int:
	var row: TreeItem = _tree.get_selected() if _tree != null else null
	if row == null:
		return 0
	var meta: String = str(row.get_metadata(0))
	return meta.trim_prefix(SUGGESTION).to_int() if meta.begins_with(SUGGESTION) else 0


func _strip_pressed(id: String) -> void:
	# Made now if it was not (Shell.sections), and told to this tree.
	if shell.sections == null:
		return
	var number: int = _chosen_suggestion()
	match id:
		"sections_suggest":
			await sections.suggest()
		"sections_accept_all":
			sections.accept()
		"sections_accept":
			if number > 0:
				sections.accept([number])
		"sections_merge":
			if number > 0:
				shell.bar.say(sections.sections.merge(number))
		"sections_split":
			if number > 0:
				shell.bar.say(sections.sections.split(number))
		"sections_dismiss":
			sections.sections.dismiss()
		"sections_evaluate":
			await sections.show_evaluation("", number)
		"sections_break_out":
			sections.break_out_or_back()
		"sections_explode":
			sections.toggle_explode()
	_update_strip()


## The strip's height kept at the most it has needed at its width, and let
## go when its width changes (a resized panel wraps it again). It only rises
## at one width, so the layout settles in a pass.
func _keep_strip_height() -> void:
	var wide: float = _strip.size.x
	if not is_equal_approx(wide, _strip_width):
		_strip_width = wide
		_strip_tallest = 0.0
	_strip_tallest = maxf(_strip_tallest, _strip.size.y)
	if _strip.custom_minimum_size.y < _strip_tallest:
		_strip.custom_minimum_size.y = _strip_tallest


var _strip_width: float = -1.0
var _strip_tallest: float = 0.0


## The buttons that would do something now.
func _update_strip() -> void:
	if _strip == null:
		return
	var suggested: bool = sections != null and not sections.sections.suggested.is_empty()
	var number: int = _chosen_suggestion()
	var target: bool = not shell.section_target().is_empty()
	var out_any: bool = not shell.world.broken_out.is_empty()
	# Only what would do something now, so the row fits under the tree.
	var shown: Dictionary = {
		"sections_suggest": not suggested,
		"sections_accept_all": suggested,
		"sections_accept": number > 0,
		"sections_merge": number > 0,
		"sections_split": number > 0,
		"sections_dismiss": suggested,
		"sections_evaluate": number > 0 or target,
		"sections_break_out": not suggested and (target or out_any),
		"sections_explode": number == 0,
	}
	for id: String in _buttons:
		(_buttons[id] as Button).visible = bool(shown.get(id, true))
	if _hint != null:
		_hint.visible = _open and not suggested and not wordless
	(_buttons["sections_accept"] as Button).disabled = number == 0
	(_buttons["sections_merge"] as Button).disabled = number == 0
	(_buttons["sections_split"] as Button).disabled = number == 0
	(_buttons["sections_evaluate"] as Button).disabled = number == 0 and not target
	var out: bool = not shell.world.broken_out.is_empty()
	var this_out: bool = target and sections != null \
		and not sections.sections.out_record(shell.section_target()).is_empty()
	(_buttons["sections_break_out"] as Button).text = "Put back" if this_out \
		or (not target and out) else "Break out"
	(_buttons["sections_break_out"] as Button).disabled = not target and not out
	(_buttons["sections_explode"] as Button).text = "Together" \
		if sections != null and sections.is_exploded() else "Exploded view"


func is_open() -> bool:
	return _open


## The room under the tree's last row, which shows nothing: what it gives
## Properties as they first fill under it (PanelStack._first_fill). None
## while its rows scroll, every one of them being in that room or under it.
func spare_height() -> float:
	if _tree == null or not _tree.is_visible_in_tree() or _tree.get_root() == null:
		return 0.0
	if _bar == null:
		for child: Node in _tree.get_children(true):
			if child is VScrollBar:
				_bar = child
	if _bar != null and _bar.visible:
		return 0.0
	var last: TreeItem = _tree.get_root()
	var next: TreeItem = last.get_next_visible()
	while next != null:
		last = next
		next = last.get_next_visible()
	var bottom: float = _tree.get_item_area_rect(last).end.y
	var panel: StyleBox = _tree.get_theme_stylebox(&"panel")
	var margin: float = panel.get_margin(SIDE_BOTTOM) if panel != null else 0.0
	return maxf(0.0, _tree.size.y - margin - bottom)


## [param made] the shell's sections, made now: its suggestions shown here.
func use_sections(made: Node) -> void:
	sections = made
	sections.sections.suggested_changed.connect(func() -> void: _refresh(true))
	_update_strip()


func set_open(open: bool) -> void:
	_open = open
	if _tree != null:
		_tree.visible = open
		for child: Node in _tree.get_parent().get_children():
			if child is Label and child != _empty:
				(child as Label).visible = open
		if _strip != null:
			_strip.visible = open
		section_head.show_open(open)
	ShellPrefs.put("outliner_open", open)
	toggled.emit(open)
	# Folded, the tree was not kept up to date.
	_refresh(true)


## Shown (its panel opened, the phone's sheet it is in): the tree filled
## before the frame is drawn. Filled only while it is shown, and looked at
## again only twice a second, it stood empty for up to half a second each
## time its panel opened (se4check).
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and shell != null and is_visible_in_tree():
		_refresh.call_deferred(false)


func _process(_delta: float) -> void:
	if _pressed and _press_finger and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_press_hold.saw()
	if get_viewport().gui_is_dragging() and _tree.is_visible_in_tree():
		_edge_scroll(get_process_delta_time())
	var now: int = Time.get_ticks_msec()
	if now - _looked_at < 500:
		return
	_looked_at = now
	_refresh(false)
	# Asleep once it has looked since the last thing that happened settled
	# (Wake), nothing pressed or dragged: an edit, a press, a drawn frame
	# and a Together peer's change wake it.
	if not _pressed and not get_viewport().gui_is_dragging() and not Wake.owed(_looked_at):
		Wake.rest(self)


## The tree drawn again when its shape, names, counts or toggles changed.
##
## Folded away, as it starts, or off the screen, only the count on its
## header is said, and the tree is worked out when it is opened. It was
## worked out twice a second and at every change to the world whether it
## was open or not: on Orthanc 30 to 40 ms each time on a desktop and a
## browser's frame of a few hundred, the Timeline's first step among them.
##
## And neither is worked out again until what it is made from has changed.
## The header's count is the counts line's, counted once a change; the
## open tree waits on the model, its history, what is hidden and locked.
## Worked out afresh at every redraw and twice a second, the count was 15
## to 60 ms of every move of the cut on Orthanc, and the open tree 26 to 37
## (seeinside, 2026-10-31).
func _refresh(now: bool) -> void:
	if _tree == null or _renaming:
		return
	if sections != null:
		sections.sections.forget_if_stale()
	var builder: Builder = shell.builder
	if not _open or not is_visible_in_tree():
		var total: int = Inventory.pieces_of_model(shell.world, shell.library,
			assemblies.scenery)
		_count.text = Counted.of(total, "part")
		_shown = ""
		_shown_base = ""
		_made_from = []
		return
	# Each hide, show, lock or unlock adds or takes away, so the counts say
	# one happened; a sub-assembly made, renamed or taken apart is a step
	# of the history, and says so itself (Assemblies.changed).
	var made_from: Array = [shell.world.revision, builder.history_depth(),
		builder.lattice.unseen.size(), builder.locked.size(), assemblies.scenery.size(),
		assemblies.entered, shell.world.broken_out.size(), builder.selection.size(),
		_suggested_state()]
	if made_from == _made_from and not now:
		return
	_made_from = made_from
	var root: Assemblies.Item = assemblies.tree()
	# An empty model: one line of what to do, not a lone "Model 0".
	var empty: bool = root.total == 0
	_empty.visible = empty
	if empty:
		_empty.text = empty_words(shell.store == null or shell.store.model_floor.is_plate())
	_tree.visible = not empty
	if _strip != null:
		_strip.visible = not empty
	var loose: Dictionary = _loose_by_kind()
	# Counted again only when the parts or their sub-models changed, as the
	# counts line's (Inventory.pieces_of_model): not for a selection, which
	# draws the tree again (10179-1: 23 ms a count at a load of 80).
	var counted_at: Array = [shell.world.get_instance_id(), shell.world.shape_revision,
		assemblies.scenery.size(), BrickWorld.paths_written]
	if counted_at != _counted_at:
		_counted_at = counted_at
		_counted = _pieces_by_path()
	var counted: Dictionary = _counted
	var file_rows: Array[FileModels.Row] = _file_rows(root)
	var base: String = _state_of(root) + "|" + assemblies.entered \
		+ "|" + str(shell.world.broken_out.size()) + "|" + str(shell.builder.selection.size()) \
		+ "|" + str(loose.hash()) + "|" + str(counted.hash()) \
		+ "|" + _file_state(file_rows)
	var state: String = base + "|" + _suggested_state()
	if state == _shown and not now:
		return
	var folded: Dictionary = {}
	var item: TreeItem = _tree.get_root()
	if item != null:
		_collect_folded(item, folded)
	# Only the suggestion changed: its rows made again, not the model's. On
	# 10179-1's 392 sub-assemblies the whole tree was 62 ms of one frame.
	if base == _shown_base and item != null:
		var old: TreeItem = _find(item, SUGGESTED)
		if old != null:
			old.free()
		_shown = state
		_fill_suggested(item, folded)
		_fit_counts()
		_mark_selected()
		_update_strip()
		return
	_shown = state
	_shown_base = base
	_pieces = counted
	var pieces: int = int(_pieces.get("", 0))
	_count.text = Counted.of(pieces, "part")
	_say_lines(pieces, root.total)
	# Its rows go: the one under the pointer is found again once drawn
	# (_fit_names), never kept as a freed row.
	_hovered = null
	_tree.clear()
	_kinds.clear()
	_kind_pictures.clear()
	_def_paths.clear()
	_loose = loose
	var top: TreeItem = _tree.create_item()
	if file_rows.is_empty():
		_fill(top, root, folded)
	else:
		_fill_file(top, root, file_rows, folded)
	_fill_suggested(top, folded)
	_fit_counts()
	_mark_selected()
	_update_strip()


## A row's count in its own column: right-aligned, in the tree's faint ink.
func _count_cell(row: TreeItem, count: String) -> void:
	row.set_text(COUNT, count)
	row.set_auto_translate_mode(COUNT, Node.AUTO_TRANSLATE_MODE_DISABLED)
	row.set_text_alignment(COUNT, HORIZONTAL_ALIGNMENT_RIGHT)
	row.set_text_overrun_behavior(COUNT, TextServer.OVERRUN_NO_TRIMMING)
	row.set_custom_color(COUNT, _tree.get_theme_color(&"font_disabled_color"))


## The count column as wide as its widest count, measured in the tree's own
## font, so no count is ever cut: the name's column gives way instead.
func _fit_counts() -> void:
	var font: Font = _tree.get_theme_font(&"font")
	var size: int = _tree.get_theme_font_size(&"font_size")
	var widest: float = 0.0
	var rows: Array[TreeItem] = [_tree.get_root()]
	while not rows.is_empty():
		var row: TreeItem = rows.pop_back()
		if row == null:
			continue
		var count: String = row.get_text(COUNT)
		if not count.is_empty():
			widest = maxf(widest, font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		rows.append_array(row.get_children())
	var inner: float = float(_tree.get_theme_constant(&"inner_item_margin_left")
		+ _tree.get_theme_constant(&"inner_item_margin_right"))
	_tree.set_column_custom_minimum_width(COUNT, ceili(widest + inner + 6.0))


## The loose parts of each assembly by kind: path ("" the model's own) ->
## part -> [its bricks' ids], walked once a refresh.
func _loose_by_kind() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in shell.world.bricks():
		if assemblies.scenery.has(brick.id):
			continue
		var path: String = Assemblies.path_of(brick)
		var kinds: Dictionary = out.get(path, {})
		if kinds.is_empty():
			out[path] = kinds
		var ids: Array = kinds.get(brick.part_id, [])
		if ids.is_empty():
			kinds[brick.part_id] = ids
		ids.append(brick.id)
	return out


## What [method _loose_by_kind] gave the tree last drawn.
var _loose: Dictionary = {}


## [param node]'s loose parts under its row, a row a kind of part: its picture
## as the parts browser draws it, its name, how many, and its eye and lock,
## the most first. A row selects them all. The model's own, after its
## sub-assemblies, and the sub-assembly being edited's (a double-click): the
## tree stays the model's shape, its sub-assemblies' rows where a hand left
## them, as Studio's lists a sub-model's parts when it is opened. Every
## sub-assembly's at once put rows of parts between them (7140-1's tree four
## times as long) and 10179-1's 392 sub-assemblies drew 62 ms a tree without.
func _fill_kinds(row: TreeItem, node: Assemblies.Item) -> void:
	if not node.path.is_empty() and node.path != assemblies.entered:
		return
	var kinds: Dictionary = _loose.get(node.path, {})
	if kinds.is_empty():
		return
	var parts: Array = kinds.keys()
	parts.sort_custom(func(a: String, b: String) -> bool:
		var many_a: int = (kinds[a] as Array).size()
		var many_b: int = (kinds[b] as Array).size()
		return many_a > many_b if many_a != many_b else a.naturalnocasecmp_to(b) < 0)
	var builder: Builder = shell.builder
	var pictures: PartThumbnails = _thumbs()
	# At a desk the theme's icon size; on a phone 40 points, its row 56
	# (_finger_sizes). The theme's cap on an icon comes before a row's own,
	# so on a phone the cap is the picture's size.
	var sizes: Dictionary = _finger_sizes()
	var picture_wide: int = KIND_PICTURE
	if not sizes.is_empty():
		picture_wide = roundi(float(sizes["picture"]))
		_tree.add_theme_constant_override("icon_max_width", picture_wide)
	for part: String in parts:
		var ids: Array = kinds[part]
		var meta: String = KIND + str(_kinds.size())
		var colour: int = shell.world.get_brick(int(ids[0])).color_code
		_kinds[meta] = {"path": node.path, "part": part, "colour": colour,
			"ids": PackedInt64Array(ids)}
		var info: PartLibrary.PartInfo = shell.library.parts.get(part)
		var said: String = PartsBin.said_name(info) if info != null else part
		var kind: TreeItem = _tree.create_item(row)
		kind.set_auto_translate_mode(0, Node.AUTO_TRANSLATE_MODE_DISABLED)
		# How many in a column of its own, as a parts list says it: after the
		# name in its cell, the name's ellipsis took the count with it. Its
		# number first, as LDraw names it ("3001 Brick 2×4"): an LDraw builder
		# reads a part by its number, and no row said one (APP_UX15 F6).
		var number: String = part + " " if said != part else ""
		kind.set_text(NAME, number + said)
		# Fitted to its row by _fit_names, whole in its tooltip.
		kind.set_meta(&"lead", number)
		kind.set_meta(&"full", said)
		_count_cell(kind, "×%d" % ids.size())
		kind.set_metadata(0, meta)
		kind.set_tooltip_text(0, "%s (%s): %d. Click to select them" % [said, part, ids.size()])
		kind.set_icon_max_width(0, picture_wide)
		if pictures != null:
			var picture: ImageTexture = pictures.request(part, colour)
			if picture != null:
				kind.set_icon(0, picture)
			else:
				var key: String = PartThumbnails.key_for(part, colour)
				var waiting: Array = _kind_pictures.get(key, [])
				if waiting.is_empty():
					_kind_pictures[key] = waiting
				waiting.append(meta)
		var hidden: bool = ids.all(func(b: int) -> bool: return builder.lattice.unseen.has(b))
		var locked: bool = ids.all(func(b: int) -> bool: return builder.is_locked(b))
		_add_toggles(kind, hidden, locked)


## A row's eye and lock: kept on the row ([method _dress_toggles] shows them
## where they belong now).
func _add_toggles(row: TreeItem, hidden: bool, locked: bool) -> void:
	row.set_meta(&"hidden", hidden)
	row.set_meta(&"locked", locked)
	_dress_toggles(row)
	if hidden:
		row.set_custom_color(0, _tree.get_theme_color(&"font_disabled_color"))
	_finger_row(row)
	_fit_soon()


## The row under the pointer, whose eye and lock show; null where none is.
## Untyped: a row the tree has freed is never cast (gdscript-traps).
var _hovered: Variant = null


## [param row] is the one under the pointer (null: none): its eye and lock
## show, and the last one's go but where it is hidden or locked. Public for a
## check, which has no pointer to move.
func hover(row: Variant) -> void:
	if not is_instance_valid(row):
		row = null
	if row == _hovered:
		return
	var was: Variant = _hovered
	_hovered = row
	for one: Variant in [was, row]:
		if is_instance_valid(one) and (one as TreeItem).get_tree() == _tree:
			_dress_toggles(one as TreeItem)
			_fit_name(one as TreeItem)


## [param row]'s eye and lock as they show now: both on the row under the
## pointer, and on a touch screen on every row (a finger has no pointer to
## bring them); else the eye where the row is hidden and the lock where it is
## locked, each saying so; else none, the name's room. Inked as the row's
## words: the eye always, the lock the words' own when locked and their soft
## role when not (uxfixG: the eye was white on a light tree).
func _dress_toggles(row: TreeItem) -> void:
	if not row.has_meta(&"hidden"):
		return
	for n: int in range(row.get_button_count(TOGGLES) - 1, -1, -1):
		var id: int = row.get_button_id(TOGGLES, n)
		if id == EYE or id == LOCK:
			row.erase_button(TOGGLES, n)
	var hidden: bool = bool(row.get_meta(&"hidden"))
	var locked: bool = bool(row.get_meta(&"locked"))
	var both: bool = row == _hovered or not _finger_sizes().is_empty()
	var icons: Dictionary = _toggle_icons()
	var ink: Color = _tree.get_theme_color(&"font_color")
	var eye: Texture2D = icons.get("hide" if hidden else "show_all")
	if eye != null and (both or hidden):
		row.add_button(TOGGLES, eye, EYE, false, "Show it" if hidden else "Hide it")
		row.set_button_color(TOGGLES, row.get_button_count(TOGGLES) - 1, ink)
	var lock: Texture2D = icons.get("lock")
	if lock != null and (both or locked):
		row.add_button(TOGGLES, lock, LOCK, false, "Unlock it" if locked else "Lock it")
		row.set_button_color(TOGGLES, row.get_button_count(TOGGLES) - 1, ink if locked
			else _tree.get_theme_color(&"font_hovered_dimmed_color"))


## Whether a fit of every name is asked for this frame (_fit_soon).
var _fitting: bool = false


## Every part's name fitted to its row once this frame is done: the tree
## drawn again or made wider or narrower. One fit a frame however often it
## is asked; setting a row's words never changes the tree's size (the name's
## column clips), so a fit asks for no other.
func _fit_soon() -> void:
	if _fitting:
		return
	_fitting = true
	_fit_names.call_deferred()


func _fit_names() -> void:
	_fitting = false
	if _tree == null or _tree.get_root() == null:
		return
	# Drawn again under a pointer that has not moved (an eye pressed): its
	# row's eye and lock stay, as they were before the rows were made again.
	if _hovered == null and _finger_sizes().is_empty() and _tree.is_visible_in_tree() \
			and _tree.get_global_rect().has_point(_tree.get_global_mouse_position()):
		hover(_tree.get_item_at_position(_tree.get_local_mouse_position()))
	var rows: Array[TreeItem] = [_tree.get_root()]
	while not rows.is_empty():
		var row: TreeItem = rows.pop_back()
		_fit_name(row)
		rows.append_array(row.get_children())


## [param row]'s part name as much as its cell has room for after its
## picture and its buttons, by PartWords.cut: "Brick 1×1 Stud on 1 Side",
## not "Brick 1×1 ...".
##
## A kind's part number before its name ("3001 Brick 2×4") and what follows a
## sub-model's name ("×2", "(not placed)", "(editing)") are kept whole; a file
## name gives way in its middle, keeping its end, which is what tells a
## file's sub-models apart ("5540 - Formula … sub04a.ldr").
func _fit_name(row: TreeItem) -> void:
	var is_file: bool = row.has_meta(&"file")
	if not row.has_meta(&"full") and not is_file:
		return
	var lead: String = str(row.get_meta(&"lead", ""))
	var tail: String = str(row.get_meta(&"tail", ""))
	var full: String = str(row.get_meta(&"file" if is_file else &"full"))
	var room: float = _name_room(row)
	var font: Font = _tree.get_theme_font(&"font")
	var size: int = _tree.get_theme_font_size(&"font_size")
	var text: String = lead + full + tail
	if room > 0.0 and font != null:
		var fits: Callable = func(words: String) -> bool:
			return font.get_string_size(lead + words + tail, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room
		if is_file:
			text = lead + cut_middle(full, fits) + tail
		elif not lead.is_empty() and not bool(fits.call(full.get_slice(" ", 0))):
			# A number too long to keep whole (a part the file carries, named
			# after its file): the whole of it gives way in its middle.
			text = cut_middle(lead + full, func(words: String) -> bool:
				return font.get_string_size(words + tail, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room) + tail
		else:
			text = lead + PartWords.cut(full, fits) + tail
	if row.get_text(NAME) != text:
		row.set_text(NAME, text)


## [param name] as long as [param fits] takes, its middle giving way to "…",
## its end kept a little longer than its start: a file's sub-models share
## their start ("5540 - Formula I Racer - ") and differ at their end.
static func cut_middle(name: String, fits: Callable) -> String:
	if bool(fits.call(name)):
		return name
	var low: int = 0
	var high: int = name.length() - 1
	var best: String = "…"
	while low <= high:
		var keep: int = (low + high) / 2
		var start: int = keep / 2
		var tried: String = name.substr(0, start).strip_edges(false, true) + "…" \
			+ name.substr(name.length() - (keep - start)).strip_edges(true, false)
		if bool(fits.call(tried)):
			best = tried
			low = keep + 1
		else:
			high = keep - 1
	return best


## How wide [param row]'s words may be in its name's cell: the column less
## the row's indent (a level's margin each, and the root's fold), the cell's
## inner margins, its picture and the gap after it, and its buttons, each its
## picture, the pressed box round it and the margin between, as Tree draws
## them at the cell's end. 0 before the tree has a width.
func _name_room(row: TreeItem) -> float:
	var room: float = float(_tree.get_column_width(NAME))
	if room <= 0.0:
		return 0.0
	var depth: int = 0
	var up: TreeItem = row.get_parent()
	while up != null:
		depth += 1
		up = up.get_parent()
	room -= float(_tree.get_theme_constant(&"item_margin")) * float(depth + 1)
	room -= float(_tree.get_theme_constant(&"inner_item_margin_left")
		+ _tree.get_theme_constant(&"inner_item_margin_right"))
	var picture: int = row.get_icon_max_width(NAME)
	if picture > 0 or row.get_icon(NAME) != null:
		room -= float(picture if picture > 0 else row.get_icon(NAME).get_width()) \
			+ float(_tree.get_theme_constant(&"h_separation"))
	var box: StyleBox = _tree.get_theme_stylebox(&"button_pressed")
	var boxed: float = box.get_minimum_size().x if box != null else 0.0
	for n: int in row.get_button_count(NAME):
		var shown: Texture2D = row.get_button(NAME, n)
		room -= (float(shown.get_width()) if shown != null else 0.0) + boxed \
			+ float(_tree.get_theme_constant(&"button_margin"))
	# A little to spare: the tree's own ellipsis never cuts a fitted name.
	return room - 4.0


## A finger's sizes for the tree on a phone, in the tree's units (its page is
## drawn in the window's, PhoneShell.Unscaled): a kind's picture 40 points,
## the eye and the lock a 24-point glyph in a 44-point target, a row 56
## points. Empty at a desk, whose rows keep the theme's sizes.
func _finger_sizes() -> Dictionary:
	if not Phone.on() or not is_inside_tree():
		return {}
	var point: float = Phone.per_point(get_tree().root)
	return {"picture": 40.0 * point, "glyph": 24.0 * point, "target": 44.0 * point,
		"row": 56.0 * point}


## The eye's and the lock's pictures: the desk's 14 units, or on a phone the
## theme's touch icon (24 points) on a 44-point target, so a finger has the
## whole square to press (made once a size).
func _toggle_icons() -> Dictionary:
	var sizes: Dictionary = _finger_sizes()
	if sizes.is_empty():
		return _icons
	var key: String = "%d" % roundi(float(sizes["target"]))
	if _touch_icons_for == key:
		return _touch_icons
	_touch_icons_for = key
	_touch_icons = {}
	var density: float = Icons.density(self)
	# The tree pads a button by its pressed box's margins: the picture is the
	# target less those, so the pressable square is 44 points, not 56.
	var box: StyleBox = _tree.get_theme_stylebox(&"button_pressed")
	var padding: float = box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM) if box != null else 0.0
	var square_units: float = maxf(float(sizes["glyph"]), float(sizes["target"]) - padding)
	var glyph: int = maxi(roundi(float(sizes["glyph"]) * density), 1)
	var target: int = maxi(roundi(square_units * density), glyph)
	for name: String in ["show_all", "hide", "lock"]:
		var path: String = TOOLS + name + ".svg"
		var natural: Image = Icons.image(path, 1.0) if FileAccess.file_exists(path) else null
		if natural == null or natural.get_height() <= 0:
			continue
		var drawn: Image = Icons.image(path, float(glyph) / float(natural.get_height()))
		drawn.convert(Image.FORMAT_RGBA8)
		var square := Image.create(target, target, false, Image.FORMAT_RGBA8)
		square.blit_rect(drawn, Rect2i(Vector2i.ZERO, drawn.get_size()), (Vector2i(target, target) - drawn.get_size()) / 2)
		var texture := ImageTexture.create_from_image(square)
		texture.set_size_override(Vector2i(roundi(square_units), roundi(square_units)))
		_touch_icons[name] = texture
	return _touch_icons


var _touch_icons: Dictionary = {}
var _touch_icons_for: String = ""


## A phone's row [code]sizes["row"][/code] tall, whatever it holds: no room
## between rows, each its own least height (TreeItem's), which its picture
## and its 44-point buttons sit inside. A separation reckoned from what a row
## holds missed what the tree adds round it (68 points, then 42).
func _finger_row(row: TreeItem) -> void:
	var sizes: Dictionary = _finger_sizes()
	if sizes.is_empty():
		return
	if _tree.get_theme_constant(&"v_separation") != 0:
		_tree.add_theme_constant_override(&"v_separation", 0)
	row.set_custom_minimum_height(roundi(float(sizes["row"])))


## Main's parts' pictures, once there are any: a kind's row draws its picture
## when it lands.
func _thumbs() -> PartThumbnails:
	if thumbnails == null and shell != null and shell.app != null:
		thumbnails = shell.app.get("_thumbnails") as PartThumbnails
		if thumbnails != null:
			thumbnails.picture_drawn.connect(_kind_picture_came)
	return thumbnails


func _kind_picture_came(key: String) -> void:
	if not _kind_pictures.has(key) or _tree == null or _tree.get_root() == null:
		return
	var picture: ImageTexture = thumbnails.peek(str(key.get_slice(":", 0)), key.get_slice(":", 1).to_int())
	for meta: String in _kind_pictures[key]:
		var row: TreeItem = _find(_tree.get_root(), meta)
		if row != null and picture != null:
			row.set_icon(0, picture)
	_kind_pictures.erase(key)


## The bricks a row stands for: a kind's, an assembly's and everything in it,
## or the whole model's for its own row.
func _ids_of(meta: String) -> PackedInt64Array:
	if meta.begins_with(KIND):
		return (_kinds.get(meta, {}) as Dictionary).get("ids", PackedInt64Array())
	if meta.begins_with(UNPLACED) or meta.begins_with(UNPLACED_PART):
		return PackedInt64Array()
	if meta.begins_with(DEF):
		var every := PackedInt64Array()
		for path: String in _def_paths.get(meta, PackedStringArray()):
			every.append_array(assemblies.ids_under(path))
		return every
	if meta.is_empty():
		var out := PackedInt64Array()
		for brick: BrickWorld.Brick in shell.world.bricks():
			if not assemblies.scenery.has(brick.id):
				out.append(brick.id)
		return out
	return assemblies.ids_under(meta)


func _count_rows(item: TreeItem) -> int:
	var count: int = 1
	if not item.collapsed:
		for child: TreeItem in item.get_children():
			count += _count_rows(child)
	return count


func _suggested_state() -> String:
	if sections == null:
		return ""
	var bits := PackedStringArray()
	for made: RefCounted in sections.sections.suggested:
		bits.append("%d:%s:%d" % [made.number, made.name, made.ids.size()])
	return ",".join(bits)


## The suggested sections, under the model's own rows: numbered as they
## would be built, each with its part count and a tick to accept it.
func _fill_suggested(top: TreeItem, folded: Dictionary) -> void:
	# Room for a few of them whatever the properties under it take: with a
	# suggestion's parts selected, the tree was squeezed to one row.
	var rows: int = _count_rows(top) + (0 if sections == null
		else sections.sections.suggested.size() + 1)
	_tree.custom_minimum_size.y = clampf(rows * 24.0, 60.0, 120.0)
	if sections == null or sections.sections.suggested.is_empty():
		return
	var head: TreeItem = _tree.create_item(top)
	var list: Array = sections.sections.suggested
	head.set_text(0, "Suggested sections (%d)" % list.size())
	head.set_metadata(0, SUGGESTED)
	head.set_tooltip_text(0, "How a builder would split it, in the order they are built. "
		+ "Accept makes each a sub-assembly; drag one onto another to merge them")
	head.set_custom_color(0, Color(0.55, 0.78, 1.0))
	head.collapsed = bool(folded.get(SUGGESTED, false))
	for made: RefCounted in list:
		var row: TreeItem = _tree.create_item(head)
		row.set_text(0, "%d. %s" % [made.number, made.name])
		row.set_metadata(0, SUGGESTION + str(made.number))
		row.set_tooltip_text(0, made.said() + ". Click to select it, double-click to rename it")
		_count_cell(row, str(made.ids.size()))
		row.set_custom_color(0, Color(0.75, 0.87, 1.0))
		var tick: Texture2D = _icons.get("accept")
		if tick != null:
			row.add_button(TOGGLES, tick, ACCEPT, false, "Accept it: make it a sub-assembly")


func _state_of(node: Assemblies.Item) -> String:
	var parts := PackedStringArray(["%s:%d:%d:%d:%d" % [node.path, node.total, node.parts,
		node.hidden, node.locked]])
	for child: Assemblies.Item in node.children:
		parts.append(_state_of(child))
	return ",".join(parts)


## Each row's fold by its metadata, folded or not: a row of copies starts
## folded ([method _fill_file]), and stays open once opened.
func _collect_folded(item: TreeItem, into: Dictionary) -> void:
	into[str(item.get_metadata(0))] = item.collapsed
	for child: TreeItem in item.get_children():
		_collect_folded(child, into)


func _fill(row: TreeItem, node: Assemblies.Item, folded: Dictionary) -> void:
	var is_root: bool = node.path.is_empty()
	var words: String = "Model" if is_root else Assemblies.label(node.path)
	if not is_root:
		# A sub-model's name is its builder's, drawn as it is in any
		# language: a sub-model named Car stays Car (Language), here and
		# where a status line names it.
		row.set_auto_translate_mode(0, Node.AUTO_TRANSLATE_MODE_DISABLED)
		Language.keep_name(words)
		if node.path == assemblies.entered:
			words += "  " + atr("(editing)")
	row.set_text(0, words)
	row.set_metadata(0, node.path)
	var parts: int = int(_pieces.get(node.path, node.total))
	row.set_tooltip_text(0, ("The whole model: %d parts, %d loose" % [parts, node.parts])
		if is_root else "%s: %d parts. Click to select it, double-click to edit inside it, "
		% [Assemblies.label(node.path), parts] + "F2 to rename it in place")
	_count_cell(row, str(parts))
	if not is_root:
		row.set_editable(0, false)
	# Every row hides and locks what it stands for, the model's row all of it.
	_add_toggles(row, node.hidden == node.total and node.total > 0,
		node.locked == node.total and node.total > 0)
	if node.path == assemblies.entered and not is_root:
		row.set_custom_bg_color(0, EDITING_TINT)
	row.collapsed = bool(folded.get(node.path, false))
	for child: Assemblies.Item in node.children:
		_fill(_tree.create_item(row), child, folded)
	_fill_kinds(row, node)


# -- someone else's file: its sub-models (FileModels, modeltree) ----------------


## The rows of the file the model was opened from, its sub-models each once
## (FileModels); none for a model made here, or a file of one model, whose
## tree is its copies inside one another as before.
func _file_rows(root: Assemblies.Item) -> Array[FileModels.Row]:
	var store: ModelStore = shell.store
	var source: SourceFile = store.opened_source() if store != null else null
	if source == null or not FileModels.has_submodels(source):
		return [] as Array[FileModels.Row]
	# Read again only when parts came or went: each read walks every part's
	# place in the file, and a selection draws the tree again.
	var asked: Array = [store.get_instance_id(), shell.world.get_instance_id(),
		shell.world.generation(), shell.world.revision, store.awaited.size()]
	if asked != _unplaced_at:
		_unplaced_at = asked
		_unplaced = store.unplaced_sections()
	return FileModels.rows(root, source, _unplaced, shell.world.section_files)


## What the file's rows say, for the tree's state: their names, copies and
## counts.
static func _file_state(rows: Array[FileModels.Row]) -> String:
	var bits := PackedStringArray()
	for row: FileModels.Row in rows:
		var paths := PackedStringArray()
		for use: Assemblies.Item in row.uses:
			paths.append(use.path)
		bits.append("%s:%s:%d:%s" % [row.name, row.key, row.lines, ",".join(paths)])
	return ";".join(bits)


## How many parts each assembly holds as a builder counts them, as the
## counts line and the inspector count the model's (Inventory.pieces_among): a
## flexible part laid as one item one part, the segments a hose is drawn with
## none, a sticker one; by its path, the model's own by "".
func _pieces_by_path() -> Dictionary:
	var bricks: Array = []
	for brick: BrickWorld.Brick in shell.world.bricks():
		if not assemblies.scenery.has(brick.id):
			bricks.append(brick)
	# Counted where each part is first, then added up into every assembly
	# round it once a path: a path's walk for each of 10179-1's 5,266 parts
	# was most of the count.
	var own: Dictionary = {}
	var in_whole: Dictionary = {}
	var whole: Dictionary = Inventory._sold_whole_among(bricks, shell.library, {})
	for path: String in whole:
		var item: Dictionary = whole[path]
		for brick: BrickWorld.Brick in item["bricks"]:
			in_whole[brick.id] = true
		if not str(item["part"]).is_empty():
			own[path] = int(own.get(path, 0)) + 1
	var piece_of: Dictionary = {}
	for brick: BrickWorld.Brick in bricks:
		if in_whole.has(brick.id):
			continue
		var piece: Variant = piece_of.get(brick.part_id)
		if piece == null:
			piece = Inventory.is_piece(brick.part_id, shell.library)
			piece_of[brick.part_id] = piece
		if piece:
			var path: String = Assemblies.path_of(brick)
			own[path] = int(own.get(path, 0)) + 1
	var counts: Dictionary = {"": 0}
	for path: String in own:
		var many: int = own[path]
		counts[""] = int(counts[""]) + many
		var at: String = ""
		for segment: String in Assemblies.segments(path):
			at = Assemblies.join(at, segment)
			counts[at] = int(counts.get(at, 0)) + many
	return counts


## Over the tree, where the model's parts ([param pieces]) and its LDraw lines
## ([param lines], a part each a file places) are not one count: "252 parts ·
## 358 LDraw lines", and in its tooltip why. The tree said "Model 358" and the
## inspector "252 parts", with nothing saying which was which: 106 of 5540's
## lines are the segments its two hoses are drawn with (APP_UX15 F6).
func _say_lines(pieces: int, lines: int) -> void:
	_lines_note.visible = pieces != lines and lines > 0
	if not _lines_note.visible:
		return
	_lines_note.text = "%s · %s" % [Counted.of(pieces, "part"), Counted.of(lines, "LDraw line")]
	var why: String = tr("A part as a builder counts it; a line as the file places it.")
	if lines > pieces:
		why += " " + tr("%d of the lines place no part a builder counts, such as the segments a hose is drawn with.") \
			% (lines - pieces)
	_lines_note.tooltip_text = why


## The file's rows (FileModels) under the model's: each sub-model once, by the
## name its FILE line gives it, in the file's order, "×2" after a name the
## model places twice with each copy under it (folded, until opened) said by
## where it is placed; a section nothing places "(not placed)"; then the
## model's own loose parts. A sub-model placed once is its copy's row, as
## the tree's rows are: chosen, entered, renamed, carried, hidden and locked
## as ever.
func _fill_file(top: TreeItem, root: Assemblies.Item, rows: Array[FileModels.Row],
		folded: Dictionary) -> void:
	var source: SourceFile = shell.store.opened_source()
	var main: String = FileModels.file_name(source, source.main_key)
	var parts: int = int(_pieces.get("", 0))
	top.set_text(0, main)
	top.set_auto_translate_mode(0, Node.AUTO_TRANSLATE_MODE_DISABLED)
	Language.keep_name(main)
	top.set_metadata(0, "")
	top.set_tooltip_text(0, atr("The whole model: %d parts, %d loose") % [parts, root.parts])
	_count_cell(top, str(parts))
	_add_toggles(top, root.hidden == root.total and root.total > 0,
		root.locked == root.total and root.total > 0)
	top.collapsed = bool(folded.get("", false))
	var names: Dictionary = {}
	for row: FileModels.Row in rows:
		if not row.definition.is_empty():
			names[row.definition] = row.name
	for row: FileModels.Row in rows:
		var item: TreeItem = _tree.create_item(top)
		item.set_auto_translate_mode(0, Node.AUTO_TRANSLATE_MODE_DISABLED)
		Language.keep_name(row.name)
		if row.uses.size() != 1:
			item.set_meta(&"file", row.name)
		if row.uses.is_empty():
			_fill_unplaced(item, row, source, folded)
			continue
		if row.uses.size() == 1:
			_fill_copy(item, row.uses[0], row.name, "")
			continue
		var meta: String = DEF + row.definition
		var paths := PackedStringArray()
		var hidden: bool = true
		var locked: bool = true
		for use: Assemblies.Item in row.uses:
			paths.append(use.path)
			hidden = hidden and use.hidden == use.total and use.total > 0
			locked = locked and use.locked == use.total and use.total > 0
		_def_paths[meta] = paths
		var each: int = int(_pieces.get(row.uses[0].path, row.uses[0].total))
		item.set_metadata(0, meta)
		item.set_meta(&"tail", " ×%d" % row.uses.size())
		item.set_text(0, row.name + str(item.get_meta(&"tail")))
		item.set_tooltip_text(0, atr("%s: %d parts, placed %d times. Click to select every copy, double-click to edit inside it")
			% [row.name, each, row.uses.size()])
		_count_cell(item, str(each))
		_add_toggles(item, hidden, locked)
		item.collapsed = bool(folded.get(meta, true))
		for use: Assemblies.Item in row.uses:
			_fill_copy(_tree.create_item(item), use,
				FileModels.placed_words(source, use.path, names, main, atr), main)
	# The loose parts last: the model's own, then those of the sub-model being
	# edited (a row chosen enters the one its copy is in). Under that one's
	# row, in the file's order, they pushed every row below it down, and the
	# row a click chose went out from under the pointer (tree_rows, treerows).
	_fill_kinds(top, root)
	if not assemblies.entered.is_empty():
		var stack: Array[Assemblies.Item] = []
		stack.append_array(root.children)
		while not stack.is_empty():
			var item: Assemblies.Item = stack.pop_back()
			if item.path == assemblies.entered:
				_fill_kinds(top, item)
				break
			stack.append_array(item.children)
	_fit_soon()


## A section of the file nothing places: "spare parts.ldr (not placed)", how
## many parts its lines place, and folded under it what they are, to read
## (FileModels.unplaced_parts: "3001 Brick 2×4 ×1"). Pressed, it opens or
## folds. Kept in the file as it is, it is no part of the model: nothing of
## it is selected, carried or renamed here.
func _fill_unplaced(item: TreeItem, row: FileModels.Row, source: SourceFile,
		folded: Dictionary) -> void:
	var meta: String = UNPLACED + row.key
	item.set_metadata(0, meta)
	item.set_meta(&"file", row.name)
	item.set_meta(&"tail", " " + atr("(not placed)"))
	item.set_text(0, row.name + str(item.get_meta(&"tail")))
	item.set_custom_color(0, _tree.get_theme_color(&"font_disabled_color"))
	item.set_tooltip_text(0, atr("%s: in the file, placed by nothing. Click to list its parts") % row.name)
	_count_cell(item, str(row.lines))
	# A finger's row as tall as the others, though it has no eye or lock.
	_finger_row(item)
	var faint: Color = _tree.get_theme_color(&"font_disabled_color")
	var n: int = 0
	for one: Dictionary in FileModels.unplaced_parts(source, row.key, shell.library):
		var part: TreeItem = _tree.create_item(item)
		part.set_auto_translate_mode(0, Node.AUTO_TRANSLATE_MODE_DISABLED)
		part.set_metadata(0, UNPLACED_PART + row.key + "/" + str(n))
		n += 1
		part.set_meta(&"lead", str(one["lead"]))
		part.set_meta(&"full", str(one["words"]))
		part.set_text(0, str(one["lead"]) + str(one["words"]))
		part.set_custom_color(0, faint)
		_count_cell(part, "×%d" % int(one["count"]))
		_finger_row(part)
	item.collapsed = bool(folded.get(meta, true))


## A copy's row: [param words] its name, [param main] given where it is one
## copy of many, under its sub-model's row. Its count, its eye and lock, and
## lit while it is being edited (its loose parts are at the list's end).
func _fill_copy(row: TreeItem, node: Assemblies.Item, words: String, main: String) -> void:
	row.set_auto_translate_mode(0, Node.AUTO_TRANSLATE_MODE_DISABLED)
	var parts: int = int(_pieces.get(node.path, node.total))
	row.set_metadata(0, node.path)
	# A sub-model's file name is its author's, drawn as it is in any language.
	if main.is_empty():
		Language.keep_name(words)
	row.set_meta(&"file", words)
	if node.path == assemblies.entered:
		row.set_meta(&"tail", "  " + atr("(editing)"))
		row.set_custom_bg_color(0, EDITING_TINT)
	row.set_text(0, words + str(row.get_meta(&"tail", "")))
	row.set_tooltip_text(0, atr("%s: %d parts. Click to select it, double-click to edit inside it, ")
		% [words, parts] + atr("F2 to rename it in place"))
	_count_cell(row, str(parts))
	row.set_editable(0, false)
	_add_toggles(row, node.hidden == node.total and node.total > 0,
		node.locked == node.total and node.total > 0)


## The rows of what is selected, lit: an assembly whose parts are all in
## the selection.
func _mark_selected() -> void:
	if _tree == null or _tree.get_root() == null:
		return
	var chosen: String = assemblies.selected_assembly()
	var row: TreeItem = _find(_tree.get_root(), chosen) if not chosen.is_empty() else null
	# Every copy of a file's sub-model selected (its row pressed): its row.
	if row == null and not _def_paths.is_empty() and not shell.builder.selection.is_empty():
		var picked_all: Dictionary = shell.builder.selection
		for meta: String in _def_paths:
			var ids: PackedInt64Array = builder_shown(_ids_of(meta))
			if ids.size() == picked_all.size() and Array(ids).all(func(id: int) -> bool:
					return picked_all.has(id)):
				row = _find(_tree.get_root(), meta)
				break
	# A copy chosen in the view whose row is folded under its sub-model's: that
	# row opened, so the one lit is in sight.
	if row != null:
		var up: TreeItem = row.get_parent()
		while up != null:
			if up.collapsed:
				up.collapsed = false
			up = up.get_parent()
	# A suggestion whose parts are what is selected stays chosen, so its
	# Merge, Split and Evaluate stay under the tree.
	if row == null and sections != null:
		var picked: Dictionary = shell.builder.selection
		for made: RefCounted in sections.sections.suggested:
			if made.ids.size() != picked.size() or picked.is_empty():
				continue
			if Array(made.ids).all(func(id: int) -> bool: return picked.has(id)):
				row = _find(_tree.get_root(), SUGGESTION + str(made.number))
				break
	# The row chosen already is left as it is: chosen again, the tree puts
	# away the name being typed into it. A double-click on a row not yet
	# chosen opened its name on the second press, and this, run after the
	# first press's selection, closed it: in a browser both presses come in
	# one frame (sections on the web, uifix).
	_tint_kinds()
	if row != null and row == _tree.get_selected() and row.is_selected(0):
		_update_strip()
		return
	# A kind's row chosen whose parts are what is selected stays chosen.
	var chosen_row: TreeItem = _tree.get_selected()
	if row == null and chosen_row != null and str(chosen_row.get_metadata(0)).begins_with(KIND):
		var ids: PackedInt64Array = _ids_of(str(chosen_row.get_metadata(0)))
		var picked: Dictionary = shell.builder.selection
		if not picked.is_empty() and Array(builder_shown(ids)).all(func(id: int) -> bool: return picked.has(id)):
			_update_strip()
			return
	# Lit to match the view, which is not a person choosing the row: the
	# row's own handler would select again, and round it went.
	_marking = true
	_tree.deselect_all()
	if row != null:
		row.select(0)
		# Scrolled to only when it is out of sight: a row chosen where it is
		# seen stays there, under the pointer that chose it. Brought fully in,
		# one cut by the tree's edge moved 2 to 4 px (treerows).
		if not _in_sight(row):
			_tree.scroll_to_item(row)
	_marking = false
	_update_strip()


## Each kind's row in the selection's tint as much as its parts are selected
## (uxfixG): all of them as a chosen row, some of them fainter, none plain.
## The model's selection shows in the rows, made in the view or here.
func _tint_kinds() -> void:
	if _kinds.is_empty() or _tree.get_root() == null:
		return
	var picked: Dictionary = shell.builder.selection
	var box: StyleBoxFlat = _tree.get_theme_stylebox(&"selected") as StyleBoxFlat
	var tint: Color = box.bg_color if box != null else Color(0.36, 0.6, 1.0, 0.25)
	for row: TreeItem in _kind_rows():
		var ids: PackedInt64Array = _ids_of(str(row.get_metadata(0)))
		var chosen: int = 0
		if not picked.is_empty():
			for id: int in ids:
				if picked.has(id):
					chosen += 1
		for column: int in 2:
			if chosen == 0:
				row.clear_custom_bg_color(column)
			else:
				row.set_custom_bg_color(column, tint if chosen == ids.size() else Color(tint, tint.a * 0.5))


## Every kind's row of the tree.
func _kind_rows() -> Array[TreeItem]:
	var out: Array[TreeItem] = []
	var stack: Array = [_tree.get_root()]
	while not stack.is_empty():
		var row: TreeItem = stack.pop_back()
		if str(row.get_metadata(0)).begins_with(KIND):
			out.append(row)
		stack.append_array(row.get_children())
	return out


## [param ids] as a click takes them at a step of the timeline: those shown.
func builder_shown(ids: PackedInt64Array) -> PackedInt64Array:
	var out := PackedInt64Array()
	for id: int in shell.builder.shown_only(ids):
		if not shell.builder.lattice.unseen.has(id):
			out.append(id)
	return out


## Whether [param row]'s middle is in the tree's room.
func _in_sight(row: TreeItem) -> bool:
	var rect: Rect2 = _tree.get_item_area_rect(row)
	return rect.has_area() and Rect2(Vector2.ZERO, _tree.size).has_point(rect.get_center())


func _find(item: TreeItem, path: String) -> TreeItem:
	if str(item.get_metadata(0)) == path:
		return item
	for child: TreeItem in item.get_children():
		var found: TreeItem = _find(child, path)
		if found != null:
			return found
	return null


var _marking: bool = false
## The row a press of the mouse or a finger was last on, and when.
var _clicked_meta: String = ""
var _clicked_at: int = 0


func _on_selected() -> void:
	if _marking:
		return
	var row: TreeItem = _tree.get_selected()
	if row == null:
		return
	var path: String = str(row.get_metadata(0))
	if path.is_empty() or path == SUGGESTED:
		_update_strip()
		return
	# After the tree's own signal returns: choosing a row in another level
	# enters it, which draws the tree again, and the tree was still walking
	# the rows that freed (assembly_probe crashed on it, 2026-10-30).
	if path.begins_with(SUGGESTION):
		_select_suggestion.call_deferred(path.trim_prefix(SUGGESTION).to_int())
		_update_strip.call_deferred()
		return
	if path.begins_with(KIND):
		_choose_kind.call_deferred(path)
		return
	if path.begins_with(DEF):
		_choose_def.call_deferred(path)
		return
	if path.begins_with(UNPLACED_PART):
		return
	if path.begins_with(UNPLACED):
		# A press opens or folds its list (_on_mouse_selected); the arrow keys
		# passing over it say what it is (Right and Left open and fold it, as
		# on any row).
		if _clicked_meta != path or Time.get_ticks_msec() - _clicked_at > 1500:
			shell.bar.say(row.get_tooltip_text(0))
		return
	_choose.call_deferred(path)


## A kind's row: its parts selected, at the level of the assembly they are
## loose in, as a click on one of them there takes it.
func _choose_kind(meta: String) -> void:
	var kind: Dictionary = _kinds.get(meta, {})
	if kind.is_empty():
		return
	var path: String = str(kind["path"])
	if path != assemblies.entered:
		assemblies.enter(path)
	var builder: Builder = shell.builder
	builder.selection.clear()
	var whole: PackedInt64Array = kind["ids"]
	for brick_id: int in builder_shown(whole):
		builder.selection[brick_id] = true
	builder.selection_changed.emit(builder.selection.size())
	builder.hold_unseen(whole)


## A row's parts selected.
func _choose(path: String) -> void:
	# To the level where this row is one thing to click: the assembly it
	# is in, entered (or the model, for a row at the top).
	if Assemblies.parent_of(path) != assemblies.entered:
		assemblies.enter(Assemblies.parent_of(path))
	var builder: Builder = shell.builder
	builder.selection.clear()
	# At a step of the timeline, the row's parts on so far (Builder.shown_only),
	# the rest held with them for a move to carry (Builder.hold_unseen).
	var whole: PackedInt64Array = assemblies.ids_under(path)
	for brick_id: int in builder.shown_only(whole):
		if not builder.lattice.unseen.has(brick_id):
			builder.selection[brick_id] = true
	builder.selection_changed.emit(builder.selection.size())
	builder.hold_unseen(whole)


## A file's sub-model's row (FileModels): every copy of it selected, at the
## level that holds them all.
func _choose_def(meta: String) -> void:
	var paths: PackedStringArray = _def_paths.get(meta, PackedStringArray())
	if paths.is_empty():
		return
	var level: String = common_level(paths)
	if level != assemblies.entered:
		assemblies.enter(level)
	var builder: Builder = shell.builder
	builder.selection.clear()
	var whole: PackedInt64Array = _ids_of(meta)
	for brick_id: int in builder.shown_only(whole):
		if not builder.lattice.unseen.has(brick_id):
			builder.selection[brick_id] = true
	builder.selection_changed.emit(builder.selection.size())
	builder.hold_unseen(whole)


## The deepest assembly that has every one of [param paths] in it, below its
## own level: the model ("") for copies in two sub-models.
static func common_level(paths: PackedStringArray) -> String:
	var level: String = Assemblies.parent_of(paths[0])
	while not level.is_empty():
		var holds: bool = true
		for path: String in paths:
			if not Assemblies.within(Assemblies.parent_of(path), level):
				holds = false
				break
		if holds:
			return level
		level = Assemblies.parent_of(level)
	return level


## A press of the mouse or a finger on a row: an unplaced section's opens or
## folds its list of parts, whether or not it was the row chosen. A press on
## its fold arrow is the tree's own, and says nothing here.
func _on_mouse_selected(_at: Vector2, button: int) -> void:
	if button != MOUSE_BUTTON_LEFT:
		return
	var row: TreeItem = _tree.get_selected()
	if row != null and str(row.get_metadata(0)).begins_with(UNPLACED):
		row.collapsed = not row.collapsed


func _select_suggestion(number: int) -> void:
	var builder: Builder = shell.builder
	for made: RefCounted in sections.sections.suggested:
		if made.number != number:
			continue
		if not assemblies.entered.is_empty() and not Assemblies.within(made.level,
				assemblies.entered):
			assemblies.enter("")
		builder.selection.clear()
		for brick_id: int in made.ids:
			if not builder.lattice.unseen.has(brick_id) and not builder.is_ahead(brick_id):
				builder.selection[brick_id] = true
		builder.selection_changed.emit(builder.selection.size())
		shell.bar.say(made.said())


## Double-click: edit inside it. On the model's row: back to the top. On a
## suggestion: rename it.
func _on_activated() -> void:
	var row: TreeItem = _tree.get_selected()
	if row == null:
		return
	var path: String = str(row.get_metadata(0))
	if path == SUGGESTED or path.begins_with(KIND):
		return
	if path.begins_with(SUGGESTION):
		rename_selected()
		return
	if path.begins_with(UNPLACED_PART):
		return
	if path.begins_with(UNPLACED):
		# Enter: a double click's presses have opened and folded it already.
		if _clicked_meta != path or Time.get_ticks_msec() - _clicked_at > 1500:
			row.collapsed = not row.collapsed
		return
	# A file's sub-model placed more than once: edited inside its first copy,
	# the others following (Assemblies.after_edit).
	if path.begins_with(DEF):
		var paths: PackedStringArray = _def_paths.get(path, PackedStringArray())
		if paths.is_empty():
			return
		path = paths[0]
	if path.is_empty():
		assemblies.enter("")
	else:
		assemblies.enter(path)
	shell.bar.say("Editing %s — Esc leaves" % assemblies.said(path) if not path.is_empty()
		else "Editing the model")


## The name typed over: the definition renamed in every copy.
func _on_edited() -> void:
	var row: TreeItem = _tree.get_edited()
	_renaming = false
	if row == null:
		return
	var path: String = str(row.get_metadata(0))
	var typed: String = row.get_text(0).strip_edges()
	if path.begins_with(SUGGESTION):
		var called: String = sections.sections.rename(path.trim_prefix(SUGGESTION).to_int(), typed)
		shell.bar.say("It will be called %s" % called if not called.is_empty() else "")
		_refresh(true)
		return
	if path.begins_with(DEF):
		var paths: PackedStringArray = _def_paths.get(path, PackedStringArray())
		if paths.is_empty():
			return
		path = paths[0]
	if path.begins_with("#"):
		return
	var name: String = assemblies.rename(path, typed)
	shell.verbs.edited.call()
	shell.bar.say("Called %s" % name)
	_refresh(true)


## The name's editor put away: by Enter, after item_edited has drawn the
## tree again; by Esc, with the row as it was.
func _rename_ended() -> void:
	if _renaming:
		_renaming = false
		# Every row made again: the one typed in shows its name as typed.
		_shown_base = ""
		_refresh(true)


## Rename the selected row in place, as a second click on it does.
func rename_selected() -> void:
	var row: TreeItem = _tree.get_selected()
	if row == null or str(row.get_metadata(0)).is_empty() or str(row.get_metadata(0)) == SUGGESTED \
			or str(row.get_metadata(0)).begins_with(KIND) \
			or str(row.get_metadata(0)).begins_with(UNPLACED) \
			or str(row.get_metadata(0)).begins_with(UNPLACED_PART):
		return
	_renaming = true
	var meta: String = str(row.get_metadata(0))
	if meta.begins_with(SUGGESTION):
		var number: int = meta.trim_prefix(SUGGESTION).to_int()
		for made: RefCounted in sections.sections.suggested:
			if made.number == number:
				row.set_text(0, made.name)
	elif meta.begins_with(DEF):
		row.set_text(0, meta.trim_prefix(DEF))
	else:
		row.set_text(0, Assemblies.definition(Assemblies.leaf(meta)))
	row.set_editable(0, true)
	_tree.edit_selected(true)


func _gui_input(event: InputEvent) -> void:
	# F2 renames, as it does in every file manager.
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_F2:
		rename_selected()
		accept_event()


func _on_button(row: TreeItem, _column: int, id: int, _mouse: int) -> void:
	var path: String = str(row.get_metadata(0))
	if id == ACCEPT and path.begins_with(SUGGESTION):
		sections.accept([path.trim_prefix(SUGGESTION).to_int()])
		return
	var ids: PackedInt64Array = _ids_of(path)
	var builder: Builder = shell.builder
	match id:
		EYE:
			var hidden: bool = ids.size() > 0 and Array(ids).all(func(b: int) -> bool:
				return builder.lattice.unseen.has(b))
			for brick_id: int in ids:
				if hidden:
					builder.lattice.unseen.erase(brick_id)
				else:
					builder.lattice.unseen[brick_id] = true
			shell.verbs.apply_hidden()
		LOCK:
			var locked: bool = ids.size() > 0 and Array(ids).all(func(b: int) -> bool:
				return builder.is_locked(b))
			for brick_id: int in ids:
				if locked:
					builder.locked.erase(brick_id)
				else:
					builder.locked[brick_id] = true
			builder.clear_selection()
	_refresh(true)


# -- subexport (APP_UX7 #19): the row's menu ------------------------------------


## The menu a right click on a row opens, or a finger held still on it: the
## sub-model as a file of its own, with its own sub-models and steps, and
## each sub-model so in one .zip (Exports.submodel, each_submodel), as
## Studio's and LDCad's model trees export a sub-model. On the model's row,
## each sub-model only. Each is File › Export's, and greyed when Shell.can
## says File › Export's is (a model shared to look at, one still being
## laid): the menu wrote what File › Export refused (sereview F4).
var row_menu: PopupMenu
## The row the menu is for: its path.
var _menu_path: String = ""
const MENU_ONE := 0
const MENU_EACH := 1
## The command each item is File › Export's of.
const MENU_COMMANDS: Dictionary = {MENU_ONE: "export_ldraw", MENU_EACH: "export_submodels"}

## A finger held still on a row opens its menu, as a right click does, a
## finger having no second button (sereview F5): held as long as a finger's
## hold on a part (FlingScroll.HOLD_MS, Main's), moved no further than a
## tap may (CadCamera.TAP_SLOP). The finger, where it came down in the
## tree, and the row there.
var _hold: Timer
var _hold_finger: int = -1
var _hold_at := Vector2.ZERO
var _hold_path: String = ""


## The row under a right click (on a Mac a Ctrl-click too, EditVerbs'
## rule), from the click's own place: the tree's item_mouse_selected gives
## the pointer's place as the system has it, which a click sent to the
## window (a check's, a remote session's) does not move. And a finger held
## still on a row.
func _on_tree_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_held(event)
		return
	var moved: InputEventMouseMotion = event as InputEventMouseMotion
	if moved != null:
		hover(_tree.get_item_at_position(moved.position))
		return
	# The menu key, and Shift+F10, open the chosen row's menu beside it, as
	# they open a file manager's for the item chosen; the keys then choose
	# in it (tdcheck: neither did anything).
	var key: InputEventKey = event as InputEventKey
	if key != null:
		if key.pressed and not key.echo and (key.keycode == KEY_MENU
				or (key.keycode == KEY_F10 and key.shift_pressed and not key.ctrl_pressed
				and not key.alt_pressed and not key.meta_pressed)):
			_tree.accept_event()
			_menu_by_keys()
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or (click.button_index != MOUSE_BUTTON_RIGHT
			and not EditVerbs.mac_right_click(click)):
		return
	var row: TreeItem = _tree.get_item_at_position(click.position)
	if row == null:
		return
	var path: String = _menu_path_of(str(row.get_metadata(0)))
	if path.begins_with("#"):
		return
	# After the tree has chosen the row (allow_rmb_select), as a file
	# manager highlights the row its menu is for.
	open_row_menu.call_deferred(path, _tree.get_global_transform_with_canvas() * click.position)


## What a row's menu is for: its assembly; a file's sub-model's row its
## first copy, whose file is every copy's.
func _menu_path_of(meta: String) -> String:
	if meta.begins_with(DEF):
		var paths: PackedStringArray = _def_paths.get(meta, PackedStringArray())
		return paths[0] if not paths.is_empty() else meta
	return meta


## The chosen row's menu, opened by a key: under the row, at its name.
func _menu_by_keys() -> void:
	var row: TreeItem = _tree.get_selected()
	if row == null:
		return
	var path: String = _menu_path_of(str(row.get_metadata(0)))
	if path.begins_with("#"):
		return
	_tree.scroll_to_item(row)
	var rect: Rect2 = _tree.get_item_area_rect(row)
	var at := Vector2(rect.position.x + minf(24.0, rect.size.x * 0.5), rect.end.y)
	open_row_menu(path, _tree.get_global_transform_with_canvas() * at)


## A finger on the tree: down on a row, its hold begins; moved past a tap's
## slop or lifted, it ends. The tree has the finger's emulated click as
## well, which chooses the row, as a right click does.
func _held(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		if not touch.pressed:
			if touch.index == _hold_finger:
				_end_hold()
			return
		if _hold_finger >= 0:
			# A second finger: a pinch, not a hold.
			_end_hold()
			return
		var row: TreeItem = _tree.get_item_at_position(touch.position)
		var path: String = str(row.get_metadata(0)) if row != null else ""
		if row == null or path.begins_with("#"):
			return
		if _hold == null:
			_hold = Timer.new()
			_hold.one_shot = true
			_hold.wait_time = FlingScroll.HOLD_MS / 1000.0
			_hold.timeout.connect(_on_hold)
			add_child(_hold)
		_hold_finger = touch.index
		_hold_at = touch.position
		_hold_path = path
		_hold.start()
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null and drag.index == _hold_finger \
			and drag.position.distance_to(_hold_at) > CadCamera.TAP_SLOP:
		_end_hold()


func _end_hold() -> void:
	_hold_finger = -1
	if _hold != null:
		_hold.stop()


## Held long enough: the row's menu, beside the finger, never under it, so
## the finger lifting chooses nothing.
func _on_hold() -> void:
	var path: String = _hold_path
	var at: Vector2 = _tree.get_global_transform_with_canvas() * _hold_at
	_hold_finger = -1
	if not _tree.is_visible_in_tree():
		return
	open_row_menu(path, at, true)


## The row menu for the row of [param path] ("" the model's), beside
## [param at] in the window, a finger's when [param by_finger]: none of it
## under the point, at whatever size a phone gives it (TouchSizing.popup_beside).
func open_row_menu(path: String, at: Vector2, by_finger: bool = false) -> void:
	if row_menu == null:
		row_menu = PopupMenu.new()
		row_menu.name = "ModelTreeMenu"
		BwMenu.dress(row_menu)
		row_menu.id_pressed.connect(_on_row_menu)
		add_child(row_menu)
	_menu_path = path
	row_menu.clear()
	if not path.is_empty():
		# Its sub-model's file, whichever copy the row is: by its name alone.
		row_menu.add_item("Export “%s” as its own file…" % assemblies.said(path, true), MENU_ONE)
	row_menu.add_item("Export each sub-model (.zip)…", MENU_EACH)
	for id: int in [MENU_ONE, MENU_EACH]:
		var index: int = row_menu.get_item_index(id)
		if index < 0:
			continue
		var why: String = shell.why_not(MENU_COMMANDS[id])
		row_menu.set_item_disabled(index, not shell.can(MENU_COMMANDS[id]))
		row_menu.set_item_tooltip(index, why if not why.is_empty() else
			"As an LDraw file, with its own sub-models and steps" if id == MENU_ONE
			else "Every sub-model as an LDraw file of its own, with its own sub-models and steps, in one .zip")
	TouchSizing.popup_beside(row_menu, at, by_finger)


## An item chosen: asked again whether File › Export's own may run, as the
## menu may have stood open while the model became one shared to look at.
func _on_row_menu(id: int) -> void:
	# The finger that held the row lifting off an item chooses nothing: a tap does.
	if not TouchSizing.chosen(row_menu):
		return
	var exports: Node = shell.app.get("_exports")
	if exports == null or not MENU_COMMANDS.has(id) or not shell.can(MENU_COMMANDS[id]):
		return
	if id == MENU_ONE and not _menu_path.is_empty():
		await exports.call("submodel", _menu_path, true)
	elif id == MENU_EACH:
		await exports.call("each_submodel", true)


func _drag_data(at: Vector2) -> Variant:
	# The engine's own drag, once the pointer has moved by its relative
	# motion: the row the mouse's press chose, which [param at] (where the
	# press was) may no longer be over (_carry_input, which begins it when
	# that motion is not said). A finger's press is the tree's scroll until
	# it has been held, and AccessKit's drag has no place (an infinite one).
	if not at.is_finite() or not _pressed or _press_finger:
		return null
	_pressed = false
	var lifted: Array = _lift()
	if lifted.is_empty():
		return null
	_tree.set_drag_preview(lifted[1])
	return lifted[0]


func _can_drop(at: Vector2, data: Variant) -> bool:
	if not shell.why_frozen().is_empty():
		return false
	if data is Dictionary and (data as Dictionary).has("suggestion"):
		var onto: TreeItem = _tree.get_item_at_position(at)
		return onto != null and str(onto.get_metadata(0)).begins_with(SUGGESTION) \
			and str(onto.get_metadata(0)).trim_prefix(SUGGESTION).to_int() \
				!= int((data as Dictionary)["suggestion"])
	if not (data is Dictionary) or not (data as Dictionary).has("assembly"):
		return false
	var row: TreeItem = _tree.get_item_at_position(at)
	if row == null:
		return false
	var into: String = str(row.get_metadata(0))
	if into.begins_with("#"):
		return false
	var path: String = str((data as Dictionary)["assembly"])
	if Assemblies.within(into, path) or Assemblies.parent_of(path) == into:
		return false
	# Not inside another copy of itself (Assemblies.into_itself): no drop,
	# and why said once as the row is reached, since no drop comes to say it.
	if assemblies.into_itself(path, into):
		if _refused_onto != into + "\n" + path:
			_refused_onto = into + "\n" + path
			shell.bar.say("Not moved: %s would go inside another copy of itself" % assemblies.said(path))
		return false
	_refused_onto = ""
	return true


## The row a drag was last refused over and what it carried, said once.
var _refused_onto: String = ""


func _drop(at: Vector2, data: Variant) -> void:
	var row: TreeItem = _tree.get_item_at_position(at)
	# Asked again: the model may have become one to look at, or begun
	# opening another, since the drop was last asked about.
	if row == null or not _can_drop(at, data):
		return
	var into: String = str(row.get_metadata(0))
	if (data as Dictionary).has("suggestion"):
		shell.bar.say(sections.sections.merge(int((data as Dictionary)["suggestion"]),
			into.trim_prefix(SUGGESTION).to_int()))
		return
	var moved: String = assemblies.move_into(str((data as Dictionary)["assembly"]), into)
	# Refused: a part going into a section out with no room out with it.
	if not assemblies.builder.regroup_refused.is_empty():
		shell.bar.say(assemblies.builder.regroup_refused)
		return
	shell.verbs.edited.call()
	shell.bar.say("%s is in %s now" % [assemblies.said(moved),
		"the model" if into.is_empty() else assemblies.said(into)])
	_refresh(true)


# -- a row's drag ---------------------------------------------------------------


## A row carried onto another puts it inside that one (onto the model's, at
## the top), a suggestion onto another merges them: begun here, from the row
## the press was on. The engine begins a drag where the press was once the
## pointer has moved, and that place had changed under it: the press chose
## the row, choosing it filled Properties under the tree, and the tree shrank
## from the column's height to its least and scrolled to the row (657 to 120
## px on 7140-1), so the place pressed was under another row or off the tree,
## and every row's drag carried nothing (treedrag, 2026-11-11). It never
## started for a row not already chosen, which is the one a person drags.
##
## The mouse carries it once past the window's drag threshold, as anything
## in the window is dragged. A finger holds it still first, as long as a
## finger's hold on a part, and then moves: a row is lifted from a phone's
## list so (iOS's and Android's lists alike), because a finger that moves at
## once is scrolling the list, in any direction, and one held and lifted
## where it was has the row's own (its menu). As on iOS, a held finger that
## then moves lifts the row even where its hold has put up the row's menu:
## the window hears the finger first (_heard), because a menu, put up in the
## window, takes all of the window's input after it. Moved onto that menu,
## or on its way there, the finger is the menu's (_on_menu).
var _pressed: bool = false
var _press_meta: String = ""
## Where the press came down, in the window.
var _press_at := Vector2.ZERO
var _press_finger: bool = false
## The touch the finger's press is, once the window has heard it; -1 before.
var _press_index: int = -1
## How long the finger has been held still, by what the frames saw: on a
## page drawing a frame a second, a swipe's down and move come a frame
## apart and timed by the clock would read as a hold (PressHold).
const PressHold := preload("res://src/ui/press_hold.gd")
var _press_hold := PressHold.new()


func _carry_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		_pressed = false
		if not click.pressed or click.double_click:
			return
		var row: TreeItem = _tree.get_item_at_position(click.position)
		# Pressed, not reached by the arrow keys: a section nothing places
		# opens on a press (_on_selected).
		_clicked_meta = str(row.get_metadata(0)) if row != null else ""
		_clicked_at = Time.get_ticks_msec()
		if row == null or _carried(str(row.get_metadata(0))) == null \
				or _tree.get_button_id_at_position(click.position) >= 0:
			return
		_pressed = true
		_press_meta = str(row.get_metadata(0))
		_press_at = _tree.get_global_transform_with_canvas() * click.position
		_press_finger = click.device == InputEvent.DEVICE_ID_EMULATION
		_press_index = -1
		_press_hold.start()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null:
		return
	if get_viewport().gui_is_dragging():
		# Where it would land, before the tree draws the row under it: an
		# outline on a row it may go into, none where it may not.
		_tree.drop_mode_flags = Tree.DROP_MODE_ON_ITEM \
			if _can_drop(motion.position, get_viewport().gui_get_drag_data()) else Tree.DROP_MODE_DISABLED
		return
	if not _pressed or _press_finger or motion.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
		return
	var moved: float = _press_at.distance_to(_tree.get_global_transform_with_canvas() * motion.position)
	if moved <= float(get_viewport().gui_drag_threshold):
		return
	_pressed = false
	_carry()


## A finger pressed on a row, as the window hears it, before anything in it:
## moved past a tap's slop, it lifts the row if it was held long enough and
## is the tree's scroll if not; lifted, or joined by a second (a pinch), it
## carries nothing.
func _heard(event: InputEvent) -> void:
	if _following >= 0 and _follow(event):
		return
	if not _pressed or not _press_finger:
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		# The window hears the press after the click made of it (Input
		# sends the emulated click first), so the press is the first touch.
		if touch.pressed and _press_index < 0:
			_press_index = touch.index
		elif touch.index != _press_index or not touch.pressed:
			_pressed = false
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag == null or drag.index != _press_index:
		return
	var at: Vector2 = get_window().get_final_transform().affine_inverse() * drag.position
	if _press_at.distance_to(at) <= CadCamera.TAP_SLOP or _on_menu(at):
		return
	_pressed = false
	if _press_hold.held_ms() >= FlingScroll.HOLD_MS:
		_carry()


## Whether [param at], in the window, is on the menu the finger's hold put
## up or on its way there: the box holding the menu and the place the finger
## came down, a tap's slop around. A finger slid there is choosing from the
## menu, which stays up, its lift there choosing nothing (TouchSizing.chosen);
## the row lifts once the finger leaves the box. The carry put the menu away
## as the finger set off for it, and the keys then had none to choose from
## (subexport F5, after treedrag's carry, 2026-11-11).
func _on_menu(at: Vector2) -> bool:
	for child: Node in get_children():
		var menu: Popup = child as Popup
		if menu != null and menu.visible:
			return Rect2(Vector2(menu.position), Vector2(menu.size)).expand(_press_at) \
				.grow(CadCamera.TAP_SLOP).has_point(at)
	return false


## Escape puts a row being carried back where it was, as every drag is put
## down by it: nothing moved, no undo step, and nothing else Escape does
## (the selection kept). Heard before the window's own Escape (Main._input
## clears the selection), which a descendant's _input is; the window's
## input signal is too, but what it marks handled the window hears anyway.
## tdcheck: the carry went on after it and dropped where it was let go.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed(&"ui_cancel") \
			and get_viewport().gui_is_dragging() and _carried_now():
		get_viewport().gui_cancel_drag()
		_pressed = false
		_following = -1
		get_viewport().set_input_as_handled()


## What a row carries: its assembly, a suggestion's number, or null for one
## that is not carried (the model's row, the suggestions' heading).
func _carried(meta: String) -> Variant:
	if meta.is_empty() or meta == SUGGESTED or meta.begins_with(KIND) \
			or meta.begins_with(DEF) or meta.begins_with(UNPLACED) or meta.begins_with(UNPLACED_PART):
		return null
	if meta.begins_with(SUGGESTION):
		return {"suggestion": meta.trim_prefix(SUGGESTION).to_int()}
	return {"assembly": meta}


## Whether the window's drag under way is a row of this tree's.
func _carried_now() -> bool:
	var data: Variant = get_viewport().gui_get_drag_data()
	return data is Dictionary and ((data as Dictionary).has("assembly")
		or (data as Dictionary).has("suggestion"))


func _carry() -> void:
	var lifted: Array = _lift()
	if lifted.is_empty():
		return
	# A menu of the tree's own that the hold put up (the row's) goes as the
	# row lifts, as iOS's context menu does: put up in the window, it would
	# take every move of the carry.
	for child: Node in get_children():
		if child is Popup and (child as Popup).visible:
			(child as Popup).hide()
	if _press_finger and DisplayServer.is_touchscreen_available():
		# A finger on a touch screen's tree is its scroll, and Godot's Tree
		# takes no drop while that lasts (drag_touching); it ends when the
		# tree is hidden, so it is, for no frame at all.
		var focused: bool = _tree.has_focus()
		_tree.hide()
		_tree.show()
		if focused:
			_tree.grab_focus()
	_tree.force_drag(lifted[0], lifted[1])
	_following = _press_index if _press_finger else -1


## The finger a carry it lifted follows, -1 for none. Godot carries a drag
## by the mouse it makes of a finger (emulate_mouse_from_touch), and lets
## that mouse go, with the finger still down, when a menu put up in the
## window goes: the row's menu a hold put up, put away as the row lifts
## (_carry). The mouse let go is never pressed again and moves no more, so
## the carry stood still at the row it left and the finger's lift dropped
## nothing (treedrag on subexport, 2026-11-11). While it is let go, the
## finger's moves and its lift are given to the window as the mouse's.
var _following: int = -1


## [param event] given as the mouse's while Godot's is let go, the carry's
## (true), or not the carry's: the carry has ended, or it is another touch.
func _follow(event: InputEvent) -> bool:
	if not get_viewport().gui_is_dragging():
		_following = -1
		return false
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	var index: int = drag.index if drag != null else touch.index if touch != null else -2
	if index != _following:
		return false
	if touch != null and not touch.pressed:
		_following = -1
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		# Godot's own mouse still has the finger: it moves and drops it.
		return true
	if drag != null:
		var move := InputEventMouseMotion.new()
		move.device = InputEvent.DEVICE_ID_EMULATION
		move.position = drag.position
		move.global_position = drag.position
		move.relative = drag.relative
		move.screen_relative = drag.screen_relative
		move.velocity = drag.velocity
		move.screen_velocity = drag.screen_velocity
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(move)
	elif touch.canceled:
		get_viewport().gui_cancel_drag()
	elif not touch.pressed:
		var up := InputEventMouseButton.new()
		up.device = InputEvent.DEVICE_ID_EMULATION
		up.button_index = MOUSE_BUTTON_LEFT
		up.position = touch.position
		up.global_position = touch.position
		Input.parse_input_event(up)
	return true


## How deep the tree's top and bottom edges are, where a carry held scrolls
## it, units (at most a sixth of the tree), and how fast it goes at the very
## edge and beyond, units a second (a row a tenth of a second).
const EDGE := 20.0
const EDGE_SPEED := 240.0
var _bar: VScrollBar


## A carry held at the tree's top or bottom scrolls it to the rows out of
## sight, faster the nearer the edge. Once a row is chosen the tree is at
## its least height (Properties fills the column under it), four rows on a
## desktop and two on a tablet, so the row to put it in is most often out
## of sight. Godot's own scroll at a drag's edge is 4 units deep at 12 a
## second, too thin for a finger and too slow for anyone, and never at the
## top of a tree below its header: it compares the pointer in the tree with
## the tree's place in the column (Tree's get_rect).
func _edge_scroll(delta: float) -> void:
	if _bar == null:
		for child: Node in _tree.get_children(true):
			if child is VScrollBar:
				_bar = child
	if _bar == null or not _bar.visible:
		return
	var at: Vector2 = _tree.get_local_mouse_position()
	var tall: float = _tree.size.y
	var edge: float = minf(EDGE, tall / 6.0)
	if at.x < 0.0 or at.x > _tree.size.x or at.y < -edge or at.y > tall + edge:
		return
	var by: float = 0.0
	if at.y < edge:
		by = -minf((edge - at.y) / edge, 1.0)
	elif at.y > tall - edge:
		by = minf((at.y - (tall - edge)) / edge, 1.0)
	if by != 0.0:
		_bar.value += by * EDGE_SPEED * delta


## The pressed row's carry and what is drawn of it by the pointer, or none
## (said why) while the model may not be changed.
func _lift() -> Array:
	var refused: String = shell.why_frozen()
	if not refused.is_empty():
		shell.bar.say(refused)
		return []
	var data: Variant = _carried(_press_meta)
	if data == null or not _tree.is_visible_in_tree():
		return []
	var row: TreeItem = _find(_tree.get_root(), _press_meta)
	var words := Label.new()
	# A sub-model's name as its builder wrote it, in any language (_fill).
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	# A part's name whole, as its row may show it fitted (_fit_name).
	words.text = str(row.get_meta(&"full", row.get_text(0))) if row != null \
		else assemblies.said(_press_meta)
	words.add_theme_font_size_override("font_size", 12)
	# Beside the pointer, and above a finger, which covers what is under it.
	var shown := Control.new()
	shown.add_child(words)
	words.position = Vector2(-24.0, -56.0) if _press_finger else Vector2(14.0, 6.0)
	_tree.drop_mode_flags = Tree.DROP_MODE_ON_ITEM
	return [data, shown]


func controls_by_name() -> Dictionary:
	if not is_visible_in_tree():
		return {}
	var out: Dictionary = {"outliner": _header, "outliner_tree": _tree}
	for id: String in _buttons:
		if (_buttons[id] as Button).is_visible_in_tree():
			out[id] = _buttons[id]
	return out


## Where the rows are on the screen, metadata -> Rect2, walked once: what
## the page is told twice a second. Asked a row at a time, each a search of
## the whole tree, it was 100 to 300 ms of a browser's frame every half
## second on 10179-1's 392 sub-assemblies (2026-10-17).
func row_rects() -> Dictionary:
	var out: Dictionary = {}
	if _tree == null or _tree.get_root() == null or not _tree.is_visible_in_tree():
		return out
	var area: Rect2 = _tree.get_global_rect()
	# The same tree, scrolled and placed the same: the same rows. Walked
	# again only when one of those changed, not twice a second.
	var asked: String = "%s|%s|%s" % [_shown, str(area), str(_tree.get_scroll())]
	if asked == _rows_asked:
		return _rows
	_rows_asked = asked
	# get_item_area_rect is already where the row is drawn, scrolled: taking
	# the scroll off again put every row a scroll too high, and a click at
	# a row's middle in a scrolled tree chose a row above it (subexport,
	# 2026-11-08; main._audit_tree adds none either).
	var shift: Vector2 = area.position
	var stack: Array = [_tree.get_root()]
	while not stack.is_empty():
		var row: TreeItem = stack.pop_back()
		var rect: Rect2 = _tree.get_item_area_rect(row)
		if rect.size != Vector2.ZERO:
			rect.position += shift
			if area.has_point(rect.get_center()):
				out[str(row.get_metadata(0))] = rect
		if not row.collapsed:
			for child: TreeItem in row.get_children():
				stack.append(child)
	_rows = out
	return out


var _rows_asked: String = ""
var _rows: Dictionary = {}

