## Tools, Comments…: the comments pinned to this model's parts
## (PinnedComments), and a new one on the part selected.
##
## A panel of the tools' column (uxfixK, uxaudit6 item 7): at a desk the right
## column's Comments tab, on a phone the tools' sheet under the model, the
## model in reach either way. It was a dialog that dimmed the model and held
## the window while it said "Select a part, then write a comment on it", so
## the part it asked for could not be selected; posting was "Pin" where the
## site says "Post"; two thirds of its box stood empty.
##
## What it says follows the selection as it changes: nothing selected, "Click
## a part to comment on it" and the field waits; a part selected, its name
## and the field ready. Then each comment, numbered as its mark on the model
## is, with who wrote it, Show (the view turned to its part, the part
## selected) and Resolve, one click. Resolved ones are kept, listed under Show
## resolved with Open again. Each is one undo. In a session the others see
## them as they are posted (Together), and an account under 13 is told why it
## may not post one there, as with chat.
class_name PinsPanel
extends PanelContainer

var together: Together
var store: ModelStore
var builder: Builder
var world: BrickWorld
var camera: CadCamera

var _title: Label
var _close: Button
var _note: Label
var _field: LineEdit
var _post: Button
var _rows: VBoxContainer
var _show_resolved: CheckBox
var _resolves: Array[Button] = []
## What the list was last drawn from, so it is drawn again only on a change.
var _drawn: String = ""


func _ready() -> void:
	# A panel of the tool column, flat on its ground (ToolPanel), in the
	# app's theme light or dark.
	theme_type_variation = &"ToolPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.theme_type_variation = &"FieldColumn"
	add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	_title = Label.new()
	_title.text = "Comments"
	_title.theme_type_variation = &"PanelTitle"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_close = BwDialog.close_control(close, "Put the comments away: they stay on their parts")
	head.add_child(_close)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_note)
	var row := HBoxContainer.new()
	row.theme_type_variation = &"ButtonRow"
	_field = LineEdit.new()
	_field.placeholder_text = "Say something about this part"
	_field.max_length = PinnedComments.TEXT_MOST
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field.text_submitted.connect(func(_text: String) -> void: _on_post())
	# A comment posted, the next is typed straight on, as Build together's chat
	# does (reds7): let go on Enter, its letters were the studio's keys.
	_field.keep_editing_on_text_submit = true
	_field.set_meta(FocusGuard.KEEP_ON_ENTER, true)
	row.add_child(_field)
	_post = Button.new()
	_post.text = "Post"
	_post.theme_type_variation = &"PrimaryButton"
	_post.focus_mode = Control.FOCUS_NONE
	_post.tooltip_text = "Post it on the part selected, for everyone who builds this model"
	_post.pressed.connect(_on_post)
	row.add_child(_post)
	column.add_child(row)
	_rows = VBoxContainer.new()
	_rows.theme_type_variation = &"FieldColumn"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_rows)
	_show_resolved = CheckBox.new()
	_show_resolved.text = "Show resolved"
	_show_resolved.focus_mode = Control.FOCUS_NONE
	_show_resolved.toggled.connect(func(_on: bool) -> void: fill())
	column.add_child(_show_resolved)


func _process(_delta: float) -> void:
	# A part selected or let go, posted, resolved or taken back by the
	# others, or by Undo: drawn again.
	if visible and _words() != _drawn:
		fill()
	elif not visible:
		Wake.rest(self)


## Open, the field ready for a comment on the part selected.
func open() -> void:
	_field.text = ""
	visible = true
	fill()
	set_process(true)
	if _target() != 0 and not _post.disabled:
		_field.grab_focus.call_deferred()


## Put away: the comments stay on their parts.
func close() -> void:
	visible = false


## The part a new comment goes on: the first selected, or 0.
func _target() -> int:
	var chosen: Array = builder.selection.keys()
	chosen.sort()
	for brick_id: Variant in chosen:
		if world.get_brick(int(brick_id)) != null and not store.scenery.has(int(brick_id)):
			return int(brick_id)
	return 0


func _words() -> String:
	var said := PackedStringArray([str(_target()), str(_show_resolved.button_pressed),
		together.comment_words() if together != null else ""])
	for pin: PinnedComments.Pin in store.pins.list:
		said.append("%s|%s|%s|%s" % [pin.id, pin.text, pin.by, pin.resolved])
	return "\n".join(said)


## What it says and lists, as the model's comments and the selection are now.
func fill() -> void:
	_drawn = _words()
	for child: Node in _rows.get_children():
		child.queue_free()
	_resolves.clear()
	var target: int = _target()
	var why: String = together.comment_words() if together != null else ""
	if why.contains("13"):
		why = "Comments in a session are for people 13 and over, as chat is."
	var brick: BrickWorld.Brick = world.get_brick(target) if target != 0 else null
	if not why.is_empty():
		_note.text = why
	elif brick != null:
		_note.text = "On the %s. Kept with the model and seen by whoever builds it with you." \
			% _part_name(brick.part_id)
	else:
		_note.text = "Click a part to comment on it."
	_field.editable = brick != null and why.is_empty()
	_field.placeholder_text = "Say something about this part" if _field.editable \
		else "Select a part first"
	_post.disabled = not _field.editable
	var shown: int = 0
	var resolved: int = 0
	var n: int = 0
	for pin: PinnedComments.Pin in store.pins.list:
		n += 1
		if pin.resolved:
			resolved += 1
			if not _show_resolved.button_pressed:
				continue
		_rows.add_child(_row(pin, n, why))
		shown += 1
	if shown == 0:
		var none := Label.new()
		none.text = "No comments yet." if store.pins.list.is_empty() else "Every comment is resolved."
		none.theme_type_variation = &"PanelNote"
		_rows.add_child(none)
	_show_resolved.text = "Show resolved (%d)" % resolved
	_show_resolved.visible = resolved > 0


func _row(pin: PinnedComments.Pin, number: int, why: String) -> Control:
	var row := VBoxContainer.new()
	row.theme_type_variation = &"FieldColumn"
	var words := Label.new()
	words.text = "%d.  %s%s" % [number, (pin.by + ": ") if not pin.by.is_empty() else "", pin.text]
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if pin.resolved:
		words.modulate = Look.GREYED
	elif not pin.tint.is_empty():
		words.add_theme_color_override("font_color", Color(pin.tint).lightened(0.35))
	row.add_child(words)
	var acts := HBoxContainer.new()
	acts.theme_type_variation = &"ButtonRow"
	row.add_child(acts)
	var show := Button.new()
	show.text = "Show"
	show.theme_type_variation = &"SecondaryButton"
	show.focus_mode = Control.FOCUS_NONE
	show.tooltip_text = "Turn the view to its part, and select it"
	show.pressed.connect(func() -> void: _show(pin.id))
	acts.add_child(show)
	var settle := Button.new()
	settle.text = "Open again" if pin.resolved else "Resolve"
	settle.theme_type_variation = &"SecondaryButton"
	settle.focus_mode = Control.FOCUS_NONE
	settle.disabled = not why.is_empty()
	settle.tooltip_text = why if not why.is_empty() else ("Back on the model" if pin.resolved
		else Keymap.filled(PinsView.RESOLVE_TIP, true))
	settle.pressed.connect(func() -> void:
		together.resolve_comment(pin.id, not pin.resolved)
		fill())
	acts.add_child(settle)
	if not pin.resolved:
		_resolves.append(settle)
	return row


func _part_name(part: String) -> String:
	var info: PartLibrary.PartInfo = builder.library.parts.get(part) if builder.library != null else null
	return PartWords.english(info.name) if info != null else part


func _on_post() -> void:
	var target: int = _target()
	if target == 0 or _field.text.strip_edges().is_empty() or _post.disabled:
		return
	if together.pin_comment(target, _field.text) != null:
		_field.text = ""
		fill()


## The view turned to [param id]'s part, as it stands, and the part selected.
func _show(id: String) -> void:
	var pin: PinnedComments.Pin = store.pins.named(id)
	if pin == null:
		return
	var point: Vector3 = PinnedComments.point_of(pin, world, store.lift())
	var aim: Dictionary = camera.aim()
	aim["focus"] = [point.x, point.y, point.z]
	camera.aim_at(aim)
	if pin.brick != 0:
		builder.clear_selection()
		builder.select_brick(pin.brick, false)


## Whether it shows now.
func is_up() -> bool:
	return is_visible_in_tree()


## What a check presses.
func controls_by_name() -> Dictionary:
	if not is_visible_in_tree():
		return {}
	var out: Dictionary = {"pins_close": _close, "pins_field": _field, "pins_post": _post}
	for n: int in _resolves.size():
		out["pins_resolve_%d" % (n + 1)] = _resolves[n]
	return out
