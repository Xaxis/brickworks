## File, Open, Rename or delete saved models…: the person's saved models,
## newest first, each to rename or delete (lib219, 2026-10-24).
##
## A saved model could be opened and saved over, and never taken away or
## called anything else. The account keeps 500 models and 64 MB at most
## (CloudModels), so a person who saved a lot came to be unable to save
## with it, with nothing they could do about it. Delete asks first, and
## each delete is kept in this tab for Undo, on its row here
## (ModelStore.delete_saved). Signed in, a delete or a rename reaches the
## account and every browser and computer signed in to it.
##
## Shown as a BwDialog (a BwSheet on a phone) that only lists, so it has no
## answers, only its ×; Rename asks the one name question (NameQuestion),
## the name another saved model has said taken under its field as it is
## typed, and Delete asks with Delete in the danger role. This node keeps
## what the list is of and what this tab deleted, between showings.
##
## Opened by the offer of a full account (AccountFullOffer) oldest first,
## where the models to delete most likely are.
class_name SavedModelsDialog
extends Node

var store: ModelStore
var cloud: CloudModels
var say: Callable = func(_line: String) -> void: pass

## The list while it is up, null otherwise.
var _dialog: BwDialog
var _note: Label
var _rows: VBoxContainer
var _shown: Array[ModelStore.Entry] = []
var _renames: Array[Button] = []
var _deletes: Array[Button] = []
var _undos: Array[Button] = []
## This tab's deletes, the newest last: {name, kept}, kept being the copy
## Undo puts back.
var deleted: Array[Dictionary] = []
var _oldest_first: bool = false
## The saved model a question is about, by name.
var _asked: String = ""

## Delete's question and Rename's, each while it is up.
var _confirm_delete: BwDialog
var _rename: NameQuestion
## What Rename's question says now: its words, or why the name was refused.
var _rename_said: String = ""


## Whether the list is up.
func is_open() -> bool:
	return _dialog != null


## Show the saved models, newest first, or with [param oldest_first] the
## oldest: to make room in a full account.
func open(oldest_first: bool = false) -> void:
	_oldest_first = oldest_first
	if _dialog != null:
		fill()
		return
	_dialog = BwDialog.create(self, tr("Saved models"), "", "")
	_dialog.width = 520.0
	var column := VBoxContainer.new()
	column.theme_type_variation = &"DialogColumn"
	_note = Label.new()
	_note.theme_type_variation = &"DialogBody"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(120, 0)
	column.add_child(_note)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 320)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.theme_type_variation = &"FieldColumn"
	scroll.add_child(_rows)
	_dialog.body().add_child(column)
	fill()
	var shown: BwDialog = _dialog
	await shown.ask()
	if _dialog == shown:
		_dialog = null
		_note = null
		_rows = null
		_renames.clear()
		_deletes.clear()
		_undos.clear()


## The rows again, as the saved models are now.
func fill() -> void:
	if _rows == null:
		return
	for child: Node in _rows.get_children():
		child.queue_free()
	_renames.clear()
	_deletes.clear()
	_undos.clear()
	_shown = store.list_saved()
	if _oldest_first:
		_shown.reverse()
	var words: String = ("No models are saved %s." % CloudModels.here()) if _shown.is_empty() \
		else ("Your saved models, oldest first. Rename one, or delete those you no longer need."
			if _oldest_first
			else "Your saved models, newest first. Rename one, or delete those you no longer need.")
	if _with_account():
		words += " A delete or a rename is made with your account too, in every browser and on every computer you are signed in to."
		var short: String = cloud.short_words()
		if not short.is_empty():
			words += "\n\n" + short
	_note.text = words
	for n: int in _shown.size():
		var row := HBoxContainer.new()
		row.theme_type_variation = &"ButtonRow"
		var said := Label.new()
		said.text = _shown[n].describe()
		said.clip_text = true
		said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(said)
		var rename := _row_button("Rename…", "Call “%s” something else" % _shown[n].name)
		rename.pressed.connect(_ask_rename.bind(_shown[n].name))
		row.add_child(rename)
		_renames.append(rename)
		var delete := _row_button("Delete…", "Delete “%s”, asking first" % _shown[n].name)
		delete.pressed.connect(_ask_delete.bind(_shown[n].name))
		row.add_child(delete)
		_deletes.append(delete)
		_rows.add_child(row)
	# What this tab deleted, newest first, each with Undo.
	for n: int in range(deleted.size() - 1, -1, -1):
		var row := HBoxContainer.new()
		row.theme_type_variation = &"ButtonRow"
		var said := Label.new()
		said.text = "Deleted “%s”" % str(deleted[n]["name"])
		said.theme_type_variation = &"FieldHelp"
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(said)
		var undo := _row_button("Undo", "Put “%s” back" % str(deleted[n]["name"]))
		undo.pressed.connect(_undo.bind(n))
		row.add_child(undo)
		_undos.append(undo)
		_rows.add_child(row)


## A row's button, as Versions' Open is: quiet, so the rows do not shout.
static func _row_button(words: String, tip: String) -> Button:
	var made := Button.new()
	made.text = words
	made.theme_type_variation = &"QuietButton"
	made.focus_mode = Control.FOCUS_NONE
	made.tooltip_text = tip
	return made


func _with_account() -> bool:
	return cloud != null and cloud._on()


## Delete “name”? It goes from here (and the account): Delete in the danger
## role, the keys on Cancel; Undo on its row puts it back.
func _ask_delete(name: String) -> void:
	if _confirm_delete != null or _rename != null:
		return
	_asked = name
	_confirm_delete = BwDialog.create(self, tr("Delete “%s”?") % name,
		("“%s” is deleted %s%s. Undo, here, puts it back." % [name,
		CloudModels.here(), " and from your account, so from every browser and computer you are signed in to"
		if _with_account() else ""]), tr("Delete"), tr("Cancel"))
	_confirm_delete.danger = true
	_list_shown(false)
	var answer: BwDialog.Result = await _confirm_delete.ask()
	_confirm_delete = null
	if answer == BwDialog.Result.PRIMARY:
		_delete(name)
	_list_shown(true)


## The list put away while its row's question is asked, and back after:
## one surface at a time, never a dialog on a dialog (the design system's
## law; dialogs_flow at 390 found two ×s over each other).
func _list_shown(on: bool) -> void:
	if _dialog != null and is_instance_valid(_dialog):
		_dialog.visible = on


func _delete(name: String) -> void:
	var kept: String = store.delete_saved(name)
	if kept.is_empty():
		say.call("Could not delete “%s”" % name)
		fill()
		return
	deleted.append({"name": name, "kept": kept})
	while deleted.size() > ModelStore.OPENS_KEPT:
		deleted.pop_front()
	say.call("Deleted “%s”" % name)
	fill()


func _undo(n: int) -> void:
	if n < 0 or n >= deleted.size():
		return
	var was: Dictionary = deleted[n]
	var back: String = store.put_back(str(was["kept"]))
	if back.is_empty():
		say.call("Could not put “%s” back" % str(was["name"]))
		return
	deleted.remove_at(n)
	say.call("Put back “%s”" % back if back == str(was["name"])
		else "Put back “%s” as “%s”: a model has its name now" % [str(was["name"]), back])
	fill()


## Rename “name”: the one name question, the name all chosen, another saved
## model's name said taken under the field as it is typed. The rename is
## the store's, as it was (ModelStore.rename_saved); a name it refuses all
## the same is asked again, saying why.
func _ask_rename(name: String) -> void:
	if _confirm_delete != null or _rename != null:
		return
	_asked = name
	var typed: String = name
	_rename_said = tr("What should “%s” be called?") % name
	_list_shown(false)
	while true:
		_rename = NameQuestion.for_saved_models(ModelStore.saved_path(name))
		var wanted: String = await _rename.ask(self, tr("Rename"), _rename_said, typed, tr("Rename"))
		_rename = null
		if wanted.is_empty():
			break
		var why: String = store.rename_saved(_asked, wanted)
		if why.is_empty():
			if wanted != _asked:
				say.call("Renamed “%s” to “%s”" % [_asked, wanted])
			break
		_rename_said = why
		typed = wanted
	_rename_said = ""
	_list_shown(true)
	fill()


## What a browser check presses: each row's Rename and Delete, numbered from
## 1 as listed, and each deleted one's Undo, the newest first; and the
## questions' answers while one is asked.
func controls_by_name() -> Dictionary:
	var out: Dictionary = {}
	if _confirm_delete != null:
		out["saved_delete_ok"] = _confirm_delete.primary_button()
		out["saved_delete_cancel"] = _confirm_delete.secondary_button()
	if _rename != null and _rename.dialog != null:
		out["saved_rename_name"] = _rename.field.text_box()
		out["saved_rename_ok"] = _rename.dialog.primary_button()
	if _dialog == null or not _dialog.is_inside_tree():
		return out
	out["saved_close"] = _dialog.get_node(^"%Close")
	for n: int in mini(_shown.size(), _renames.size()):
		out["saved_rename_%d" % (n + 1)] = _renames[n]
		out["saved_delete_%d" % (n + 1)] = _deletes[n]
	for n: int in _undos.size():
		out["saved_undo_%d" % (n + 1)] = _undos[n]
	return out


## What it says and lists, for a check.
func page_state() -> Dictionary:
	var rows: Array = []
	for entry: ModelStore.Entry in _shown:
		rows.append(entry.name)
	var gone: Array = []
	for one: Dictionary in deleted:
		gone.append(str(one["name"]))
	return {"open": is_open(), "note": _note.text if _note != null else "", "rows": rows,
		"deleted": gone, "asking": _rename_said if _rename != null else ""}
