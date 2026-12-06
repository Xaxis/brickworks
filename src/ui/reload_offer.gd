## The offer to reload the model on the baseplate, made when another tab
## (or, on the desktop, another window) has saved it since this one opened
## it.
##
## Saved models are the person's, shared by every tab on purpose; the model
## each tab is working on is its own (TabSession). So when one tab saves a
## model another has open, the other is told and asked: reload it, and see
## what was saved, or keep its own, after which saving replaces the other's
## — never one over the other in silence (ModelStore.saved_elsewhere).
class_name ReloadOffer
extends PanelContainer

var store: ModelStore
## Opens a saved model as File › Open does (Main).
var reopen: Callable = func(_path: String) -> void: pass
var say: Callable = func(_line: String) -> void: pass

var _words: Label
var _reload: Button
var _keep: Button
var _name: String = ""


func _ready() -> void:
	# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
	set_meta(&"notice_title", "Newer save")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.12, 0.14, 0.18, 0.96)
	backing.border_color = Color(0.56, 0.74, 1.0, 0.55)
	backing.set_border_width_all(1)
	backing.set_corner_radius_all(8)
	backing.content_margin_left = 14
	backing.content_margin_right = 10
	backing.content_margin_top = 8
	backing.content_margin_bottom = 8
	add_theme_stylebox_override("panel", backing)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)

	_words = Label.new()
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size = Vector2(240, 0)
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.add_theme_font_size_override("font_size", 13)
	_words.add_theme_color_override("font_color", Color(0.9, 0.92, 0.96))
	row.add_child(_words)

	_reload = button("Reload it", true)
	_reload.tooltip_text = "Open the model as it was just saved, in place of this tab's"
	_reload.pressed.connect(reload)
	row.add_child(_reload)
	_keep = button("Keep mine", false)
	_keep.tooltip_text = "Go on with this tab's model; saving it replaces the one saved elsewhere"
	_keep.pressed.connect(keep)
	row.add_child(_keep)


## A button of the strip over the model: [param main] is the one to press.
static func button(words: String, main: bool) -> Button:
	var made := Button.new()
	made.text = words
	made.focus_mode = Control.FOCUS_NONE
	made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	made.add_theme_font_size_override("font_size", 13)
	for state: String in ["normal", "hover", "pressed"]:
		var face := StyleBoxFlat.new()
		var base: Color = Color(0.29, 0.5, 0.92) if main else Color(1, 1, 1, 0.08)
		face.bg_color = base.lightened(0.12) if state == "hover" else (
			base.darkened(0.12) if state == "pressed" else base)
		face.set_corner_radius_all(6)
		face.content_margin_left = 12
		face.content_margin_right = 12
		face.content_margin_top = 6
		face.content_margin_bottom = 6
		made.add_theme_stylebox_override(state, face)
	made.add_theme_color_override("font_color", Color.WHITE)
	made.add_theme_color_override("font_hover_color", Color.WHITE)
	return made


## Say that [param name] was saved elsewhere, and ask. Or, bound to its file
## unread at a restore (ModelStore.known_unread), that it changed since this
## tab or window last saw it: nobody is known to have saved it elsewhere, and
## a kill in the middle of this window's own Save leaves it so too.
##
## The offer carries the document it is about (docmodel.md, step 2): its id,
## its own file and the bytes found there now. Keep mine and Reload act on
## that file only while the model is still that document bound to it, never
## on a file the name names (saverev F1: the name's file was another model's).
func offer(name: String) -> void:
	_name = name
	_doc = store.doc_id if store != null else ""
	_path = store.own_file() if store != null and not store.own_file().is_empty() \
		else (store.save_target(name) if store != null else ModelStore.saved_path(name))
	_seen = FileBinding.sha_now(_path)
	_unread = store != null and store.known_unread()
	if _unread:
		_words.text = (tr("“%s” changed since this tab last saw it. Reload it to work on that one, or keep yours — saving then replaces it.")
			if OS.has_feature("web") else
			tr("“%s” changed since this window last saw it. Reload it to work on that one, or keep yours — saving then replaces it.")) % name
	else:
		_words.text = ("“%s” was saved in %s. Reload it to work on that one, or keep "
			+ "yours — saving then replaces it.") % [name, TabSession.elsewhere()]
	visible = true


## Whether the offer showing is of a file bound unread ([method offer]).
var _unread: bool = false
## The file the offer was raised for, the model's own then: Reload and Keep
## mine act on it, never on a file the model's name names by the time they are
## pressed. Rebuilt from the name, Save as "Other" while the offer showed, then
## Keep mine, bound "Other" to the old name's file, and the record kept that
## binding past a restart (rfrev3 L2).
var _path: String = ""
## The document it was raised for (ModelDocument.id), and the SHA-256 of what
## the file held then: what Keep mine keeps the model over, and nothing saved
## there since.
var _doc: String = ""
var _seen: String = ""


func showing() -> bool:
	return visible


## Whether the model is still the document the offer was raised for, bound to
## the file it was about.
func _still_about() -> bool:
	return store != null and store.doc_id == _doc and store.is_own_file(_path)


func reload() -> void:
	visible = false
	if store != null and store.doc_id != _doc:
		return
	reopen.call(_path)
	say.call(tr("reloaded “%s” as it is saved") % _name if _unread
		else "reloaded “%s” as it was saved in %s" % [_name, TabSession.elsewhere()])


## Keep mine, while the model is still the file the offer was raised for: it
## is dismissed at any Save (Main), so this is only a guard.
func keep() -> void:
	visible = false
	if not _still_about():
		return
	store.keep_mine(_path, _seen)
	say.call(tr("kept yours — Save replaces “%s” as it is saved") % _name if _unread
		else "kept yours — Save replaces “%s” as saved in %s" % [_name, TabSession.elsewhere()])


## The model has changed under the offer (opened, begun again): nothing to ask.
func dismiss() -> void:
	visible = false


func controls_by_name() -> Dictionary:
	return {"reload_model": _reload, "keep_mine": _keep} if visible else {}
