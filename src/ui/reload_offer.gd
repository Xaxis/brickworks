## The offer to reload the model on the baseplate, made when another tab
## (or, on the desktop, another window) has saved it since this one opened
## it.
##
## Saved models are the person's, shared by every tab on purpose; the model
## each tab is working on is its own (TabSession). So when one tab saves a
## model another has open, the other is told and asked: reload it, and see
## what was saved, or keep its own, after which saving replaces the other's
## — never one over the other in silence (ModelStore.saved_elsewhere).
##
## Asked as the design system asks a question (BwDialog; a BwSheet on a
## phone), once no other question is up: Reload it, the primary (Undo
## brings back this tab's model), or Keep mine. It was a strip over the
## model in a blue of its own. Put away unanswered (Escape, the ×), it
## stays to be answered: the next Save is refused over the other's save
## and asks again ([method offer]); a model opened, begun or saved lets it
## go ([method dismiss]).
class_name ReloadOffer
extends Node

var store: ModelStore
## Opens a saved model as File › Open does (Main).
var reopen: Callable = func(_path: String) -> void: pass
var say: Callable = func(_line: String) -> void: pass

var _name: String = ""
## What the question says, for a check to read ([method words]).
var _words: String = ""
## Raised and not yet answered nor let go of.
var _pending: bool = false
## The question while it is up, and whether one waits for another to go.
var _dialog: BwDialog
var _waiting: bool = false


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
		_words = (tr("“%s” changed since this tab last saw it. Reload it to work on that one, or keep yours — saving then replaces it.")
			if OS.has_feature("web") else
			tr("“%s” changed since this window last saw it. Reload it to work on that one, or keep yours — saving then replaces it.")) % name
	else:
		_words = ("“%s” was saved in %s. Reload it to work on that one, or keep "
			+ "yours — saving then replaces it.") % [name, TabSession.elsewhere()]
	_pending = true
	# Asked once: a second offer while the first waits for another question
	# to go, or while it is up, only brings its words up to date (saverev P5).
	if _dialog != null:
		_dialog.reword(tr("Newer save"), _words)
	elif not _waiting:
		_ask()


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


## The question, once no other is up (one surface at a time); its answer
## acted on unless the offer was let go of meanwhile.
func _ask() -> void:
	_waiting = true
	while is_inside_tree() and _pending and BwDialog.newest() != null:
		await get_tree().process_frame
	_waiting = false
	if not is_inside_tree() or not _pending:
		return
	_dialog = BwDialog.create(self, tr("Newer save"), _words, tr("Reload it"), tr("Keep mine"))
	# Up when another tab's save is seen, not at a press here: a press aimed
	# at the app as it comes goes on to the app (BwDialog.unasked).
	_dialog.unasked = true
	_dialog.primary_button().tooltip_text = tr("Open the model as it was just saved, in place of this tab's")
	_dialog.secondary_button().tooltip_text = tr("Go on with this tab's model; saving it replaces the one saved elsewhere")
	var answer: BwDialog.Result = await _dialog.ask()
	_dialog = null
	if not _pending:
		return
	match answer:
		BwDialog.Result.PRIMARY:
			reload()
		BwDialog.Result.SECONDARY:
			keep()


## Raised and not yet answered: the question up, or put away to be asked
## again at the next Save.
func showing() -> bool:
	return _pending


## What the question says.
func words() -> String:
	return _words


## Whether the model is still the document the offer was raised for, bound to
## the file it was about.
func _still_about() -> bool:
	return store != null and store.doc_id == _doc and store.is_own_file(_path)


func reload() -> void:
	_let_go()
	if store != null and store.doc_id != _doc:
		return
	reopen.call(_path)
	say.call(tr("Reloaded “%s” as it is saved") % _name if _unread
		else "Reloaded “%s” as it was saved in %s" % [_name, TabSession.elsewhere()])


## Keep mine, while the model is still the file the offer was raised for: it
## is dismissed at any Save (Main), so this is only a guard.
func keep() -> void:
	_let_go()
	if not _still_about():
		return
	store.keep_mine(_path, _seen)
	say.call(tr("Kept yours — Save replaces “%s” as it is saved") % _name if _unread
		else "Kept yours — Save replaces “%s” as saved in %s" % [_name, TabSession.elsewhere()])


## The model has changed under the offer (opened, begun again): nothing to ask.
func dismiss() -> void:
	_let_go()


func _let_go() -> void:
	_pending = false
	if _dialog != null:
		var up: BwDialog = _dialog
		_dialog = null
		up.close(BwDialog.Result.DISMISSED)


func controls_by_name() -> Dictionary:
	if _dialog == null:
		return {}
	return {"reload_model": _dialog.primary_button(), "keep_mine": _dialog.secondary_button()}
