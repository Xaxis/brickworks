## The one way the app asks for a name: Save's question, Save as, Rename a
## saved model, Name a step, a sub-assembly's name, a palette's and its
## entries' names, a render preset's (owner, 12-05: "a better best practice
## ui/ux for changing the name of the file with confirmation etc used
## consistently across the app").
##
## A BwDialog (a BwSheet on a phone) with one field, the name in it chosen
## whole so typing replaces it. Whether the name will do is said under the
## field while it is typed, never after the press: the primary answer is
## off until it will. A name another thing has already is found by its key
## (NameKey: one Unicode form, one letter case, as Windows and macOS compare
## file names), so "tower" is "Tower"'s and "Café" in either form one name,
## and the next free name is offered on a button under it. Where the holder
## may be replaced (Save over another saved model), Replace it is the third
## answer, in the danger role, live only while the name is that one's.
##
##   var asking := NameQuestion.new()
##   asking.names = PackedStringArray(["Tower", "Bridge"])
##   var name: String = await asking.ask(self, tr("Save as"),
##       tr("What should this copy be called?"), "Tower", tr("Save"))
##   if name.is_empty(): return   # Cancel, Escape, the ×
##
## Return in the field answers as the primary, only while the name will do;
## Escape and Cancel change nothing. The words are the same everywhere.
class_name NameQuestion
extends RefCounted

const NameKey := preload("res://src/parts/name_key.gd")

## The names already had, as they are shown: a name with the key of one of
## them is taken. The thing's own name ([member own]) never is.
var names: PackedStringArray = PackedStringArray()
## The name the thing has now, which it may keep.
var own: String = ""
## Why a name will not do by the site's own rules, or "": Callable(name:
## String) -> String. Asked after the name is trimmed and found not empty.
var refuse: Callable = Callable()
## Said under the field for a taken name, with the holder's name in it.
var taken_words: String = "“%s” is taken."
## The holder of a taken name may be replaced by this one: the third answer,
## in the danger role, says this ("Replace it"). Empty: never.
var replace_words: String = ""
## The one name the question is about (Save refused over that saved model):
## Replace it is up whatever is typed, answering this name and
## [member replaced]. Empty: Replace it follows the name typed.
var replacing: String = ""
## Whether the holder can be replaced by what is typed: Callable(holder:
## String, typed: String) -> bool; always when not given.
var can_replace: Callable = Callable()
## Help under the field while nothing is typed.
var help: String = ""
## Its words when no name is typed and one is needed.
var empty_words: String = "Give it a name."
## The label over the field.
var label: String = "Name"
## What a typed name is compared as: Callable(name: String) -> String; the
## name itself when not given. A model's is its file's name (Tom's House is
## saved as Toms House.ldr), so two names one file is a taken one.
var compared_as: Callable = Callable()

## The question while it is up, and its field: for a probe or a flow.
var dialog: BwDialog
var field: BwField
## The button that takes the free name offered.
var offer: Button
## The answer was Replace it.
var replaced: bool = false

## Key: the name it is the key of.
var _keys: Dictionary = {}
var _holder: String = ""
var _free: String = ""
## Whether the name has been edited since the question opened.
var _edited: bool = false


## Ask it over [param host]'s window, the field holding [param initial]
## all chosen; the name as typed, trimmed, or "" when not answered.
func ask(host: Node, title: String, words: String, initial: String, primary: String) -> String:
	replaced = false
	_keys.clear()
	var own_key: String = NameKey.of(own.strip_edges()) if not own.strip_edges().is_empty() else ""
	for had: String in names:
		var key: String = NameKey.of(had.strip_edges())
		if key != own_key and not _keys.has(key):
			_keys[key] = had.strip_edges()
	dialog = BwDialog.create(host, title, words, primary, host.tr("Cancel"))
	# Words typed are never thrown away by a stray click beside it.
	dialog.close_on_outside = false
	if not replace_words.is_empty():
		dialog.extra_text = replace_words
		dialog.extra_danger = true
	field = BwField.text(host.tr(label), "", help)
	var box: LineEdit = field.text_box()
	box.text = initial
	box.accessibility_name = host.tr(label)
	box.select_all_on_focus = true
	dialog.body().add_child(field)
	offer = Button.new()
	offer.name = "name_offer"
	offer.theme_type_variation = &"QuietButton"
	offer.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	offer.visible = false
	offer.pressed.connect(_take_offer)
	dialog.body().add_child(offer)
	# Whether the name will do is said once it is edited: the name offered
	# opens with the help under it and Save off when it will not do, never an
	# error nobody typed (uxaudit3 item 7: Save as opened red on "Untitled").
	_edited = false
	box.text_changed.connect(func(text: String) -> void:
		_edited = true
		_check(text))
	dialog.ready.connect(func() -> void:
		_check(box.text)
		box.select_all.call_deferred())
	var said: BwDialog.Result = await dialog.ask(host)
	var answer: String = box.text.strip_edges()
	field = null
	offer = null
	dialog = null
	if said == BwDialog.Result.EXTRA and not replacing.is_empty():
		replaced = true
		return replacing
	if said == BwDialog.Result.EXTRA and not _holder.is_empty():
		replaced = true
		return answer
	if said != BwDialog.Result.PRIMARY:
		return ""
	return answer


## Why [param name] will not do, as the field says it, or "": empty, the
## site's own rule, or taken by a thing of the same key.
func refused(name: String) -> String:
	var called: String = name.strip_edges()
	if called.is_empty():
		return empty_words
	if refuse.is_valid():
		var why: String = str(refuse.call(called))
		if not why.is_empty():
			return why
	var holder: String = holder_of(called)
	if not holder.is_empty():
		return taken_words % holder
	return ""


## The name already had with [param name]'s key, or "".
func holder_of(name: String) -> String:
	var called: String = name.strip_edges()
	if called.is_empty() or _keys.is_empty():
		return ""
	# As typed first: what a model's name is compared as (its file's name)
	# drops a combining mark, so "Café" typed with "e" + U+0301 compared as
	# "Cafe", free beside a saved "Café" that reads the same in File › Open.
	var as_typed: String = str(_keys.get(NameKey.of(called), ""))
	if not as_typed.is_empty() or not compared_as.is_valid():
		return as_typed
	# Trimmed as the keys are: a file the old rule cut at 60 letters can end
	# in a space (ModelStore._safe_name_was).
	return str(_keys.get(NameKey.of(str(compared_as.call(called)).strip_edges()), ""))


## The question for a model's name (Save, Save as, Rename a saved model):
## taken is any saved model's file of the same key, but [param own_file]
## (the file this model was opened from or saved to, "" for none); Replace
## is offered, by [param replace], only over a file of exactly the name's,
## the one ModelStore.save_as writes over when told to. What is written and
## where is the store's, as before: this only asks.
static func for_saved_models(own_file: String, replace: String = "") -> NameQuestion:
	var asking := NameQuestion.new()
	for file: String in DirAccess.get_files_at(ModelStore.SAVE_DIR):
		if file.get_extension() == "ldr" and ModelStore.SAVE_DIR + file != own_file:
			asking.names.append(file.get_basename())
	asking.compared_as = func(name: String) -> String:
		return ModelStore.saved_path(name).get_file().get_basename()
	asking.refuse = func(name: String) -> String:
		if name == ModelStore.UNTITLED or ModelStore._safe_name(name).is_empty():
			return TranslationServer.translate("Give it a name, in letters or numbers, to save it under.")
		return ""
	asking.taken_words = TranslationServer.translate("“%s” is a saved model already.")
	asking.replace_words = replace
	# Only the very file Save would write: one that differs from it in its
	# letters' case alone is another model's on Linux and the web, and is
	# never written over from here.
	asking.can_replace = func(holder: String, typed: String) -> bool:
		return ModelStore.saved_path(typed).get_file().get_basename() == holder \
			and FileAccess.file_exists(ModelStore.SAVE_DIR + holder + ".ldr")
	return asking


## The first of "Name 2", "Name 3", … no thing has.
func free_name(name: String) -> String:
	var stem: String = name.strip_edges()
	# "Tower 2" taken: "Tower 3", not "Tower 2 2".
	var at: int = stem.rfind(" ")
	if at > 0 and stem.substr(at + 1).is_valid_int():
		stem = stem.substr(0, at)
	for n: int in range(2, 1000):
		var tried: String = "%s %d" % [stem, n]
		if holder_of(tried).is_empty() and (not refuse.is_valid() or str(refuse.call(tried)).is_empty()):
			return tried
	return ""


func _check(text: String) -> void:
	if dialog == null or field == null:
		return
	var called: String = text.strip_edges()
	var why: String = refused(text)
	_holder = holder_of(called)
	# Nothing typed yet is not an error, nor a name offered and not yet
	# edited: the help stays, Save is off. A taken name offered is said at
	# once, with the free one beside it (the question asked over a taken name).
	field.error = "" if called.is_empty() or (not _edited and holder_of(called).is_empty()) else why
	dialog.primary_button().disabled = not why.is_empty()
	_free = free_name(called) if not _holder.is_empty() else ""
	offer.visible = not _free.is_empty()
	if offer.visible:
		offer.text = offer.tr("Use “%s”") % _free
	if not replace_words.is_empty():
		var extra: Button = dialog.extra_button()
		# Asked about one name (Save refused over it): Replace it stays up,
		# whatever is typed, and replaces that one.
		var over: String = replacing if not replacing.is_empty() else _holder
		extra.visible = not replacing.is_empty() or (not _holder.is_empty()
			and (not can_replace.is_valid() or bool(can_replace.call(_holder, called))))
		extra.tooltip_text = (extra.tr("Write this model over “%s”: it cannot be undone") % over) if extra.visible else ""


func _take_offer() -> void:
	if field == null or _free.is_empty():
		return
	var box: LineEdit = field.text_box()
	box.text = _free
	box.caret_column = box.text.length()
	_check(box.text)
	box.grab_focus()
