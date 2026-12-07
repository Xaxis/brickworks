## A phone's tabs (documents step 5, docmodel.md 3.4 "Phone"): no strip on a
## phone; the ⌄ beside the model's name in its top bar (phone.png) opens this
## sheet of the open models, each with its dot while it has changes not saved
## and × to close it, the one shown ticked, and New model at its foot. A tap on
## a model shows it; a row dragged up or down the list moves its tab.
##
## The sheet is the design system's (BwDialog.create: a BwSheet on a phone, a
## dialog anywhere wider), its rows ListRow buttons. Main fills it as the tabs
## stand (Main._show_tabs) and acts on what is pressed. No class_name:
## preloaded by Main.
extends Node

const DocTabScript := preload("res://src/ui/studio/doc_tab.gd")

signal picked(index: int)
signal closing(index: int)
signal new_wanted
signal moved(from: int, to: int)

var _dialog: BwDialog
var _list: VBoxContainer
var _rows: Array[Control] = []


## Up over [param host]'s window until it is answered: a model picked, New,
## or put away.
func ask(host: Node) -> void:
	_dialog = BwDialog.create(host, tr("Open models"), "", tr("New model"), "")
	_list = VBoxContainer.new()
	_list.name = "tab_sheet_rows"
	_dialog.body().add_child(_list)
	host.get_viewport().add_child(_dialog)
	_fill_rows()
	var answer: BwDialog.Result = await _dialog.ask(host)
	if answer == BwDialog.Result.PRIMARY:
		new_wanted.emit()


var _titles: PackedStringArray = PackedStringArray()
var _shown: int = 0
var _dirty: Array = []


## The open models as the tabs stand: [param titles] in order, [param shown]
## the one shown, [param dirty] each one's changes not saved.
func fill(titles: PackedStringArray, shown: int, dirty: Array) -> void:
	_titles = titles
	_shown = shown
	_dirty = dirty
	_fill_rows()


func _fill_rows() -> void:
	if _list == null:
		return
	for row: Control in _rows:
		row.queue_free()
	_rows.clear()
	for n: int in _titles.size():
		var line := HBoxContainer.new()
		line.name = "tab_row_%d" % n
		var pick := Button.new()
		pick.name = "tab_sheet_%d" % n
		pick.theme_type_variation = &"ListRow"
		pick.toggle_mode = true
		pick.button_pressed = n == _shown
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.clip_text = true
		var dirty: bool = n < _dirty.size() and bool(_dirty[n])
		pick.text = _titles[n] + ("  ●" if dirty else "")
		pick.accessibility_name = _titles[n] + (" (not saved)" if dirty else "") \
			+ (", shown" if n == _shown else "")
		pick.pressed.connect(func() -> void:
			picked.emit(n)
			_dialog.close(BwDialog.Result.DISMISSED))
		pick.set_drag_forwarding(func(_at: Vector2) -> Variant: return _drag(n, pick),
			_can_drop, func(at: Vector2, data: Variant) -> void: _dropped(n, at, pick, data))
		line.add_child(pick)
		var close := Button.new()
		close.name = "tab_sheet_close_%d" % n
		close.theme_type_variation = &"IconButton"
		close.text = "×"
		close.tooltip_text = "Close %s" % _titles[n]
		close.accessibility_name = "Close %s" % _titles[n]
		close.custom_minimum_size = Vector2(BwTokens.CONTROL_TOUCH, BwTokens.CONTROL_TOUCH)
		close.pressed.connect(func() -> void: closing.emit(n))
		line.add_child(close)
		_list.add_child(line)
		_rows.append(line)


## What a drag of row [param n] carries: its tab's place, its words beside the
## finger as it goes.
func _drag(n: int, row: Control) -> Variant:
	var seen := Label.new()
	seen.text = _titles[n]
	row.set_drag_preview(seen)
	return {DocTabScript.DRAG: n}


func _can_drop(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and (data as Dictionary).has(DocTabScript.DRAG)


func _dropped(onto: int, at: Vector2, row: Control, data: Variant) -> void:
	var from: int = int((data as Dictionary)[DocTabScript.DRAG])
	var to: int = onto if at.y < row.size.y * 0.5 else onto + 1
	if from < to:
		to -= 1
	if to != from and from >= 0 and from < _titles.size():
		moved.emit(from, clampi(to, 0, _titles.size() - 1))


## The controls by the names a check presses them by.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	if _dialog == null or not _dialog.is_shown():
		return out
	for line: Control in _rows:
		if line.is_queued_for_deletion():
			continue
		for child: Node in line.get_children():
			out[String(child.name)] = child
	var new: Button = _dialog.primary_button()
	if new != null:
		out["tab_sheet_new"] = new
	return out
