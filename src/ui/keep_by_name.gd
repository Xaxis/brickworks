## A person's own model, nobody's named yet, kept by a name of its own at
## the first pause once it is a build (loop1, 2026-12-11).
##
## In 28 days 32 studio visits put a part down, and none saved and none
## pressed Share: the studio's offers to keep a model on every device (a
## guest's) and to share it with a link (an account's) came only at a first
## Save, which nobody pressed (1 Save in 28 days). A guest's build was in
## the tab's autosave, called Untitled, and nothing said it was kept: a
## closed tab came back to it in the same browser, with no name and no
## word, and File › Open and Welcome back never listed it.
##
## So once the model on the plate has [constant PARTS] parts of the
## person's own and nothing has changed for [constant STILL_S] seconds (a
## pause, a look at it), it is saved as Save saves it, under "My build"
## (or "My build 2"…, never over a saved model), with no question and no
## chime (ModelBar.keep_by_name); the bar and the tab say its name, the
## status line says where it is kept, and that first save's one offer comes
## in the bell as it always has (Main._offer_share: a guest's Sign in to keep
## it on every device, an account's Share it). From then on, each pause
## after a change keeps it again (ModelBar.keep_again), so the saved model
## is what is on the plate, until another model is opened or the person
## saves or names it themselves. Main decides when it may (keep_wanted).
## The page is told brickworks:kept (ModelStore.KEPT_JS), counted as
## studio.kept_by_name, never as the person's Save. Made by Later.
##
## The guided build's house is kept so too, by its own name ("My first
## house", in the person's language), once the guide is left or ended, or on
## its Save card as the window is left (uxaudit10 #1: [method keepable]);
## never at a pause on that card, whose own Save keeps it and turns it into
## the end card (uxaudit11 #8: a keep there turned it by itself).
class_name KeepByName
extends Node

## Parts of the person's own on the plate before the model is kept.
const PARTS := 8
## Seconds with nothing changed: a pause.
const STILL_S := 12.0
## The name a kept model is given, numbered when a saved model has it.
const NAME := "My build"
## How often it looks, in seconds.
const EVERY_S := 2.0

## Main: its store, its bar, and whether it may keep now (keep_wanted).
var app: Node = null
## The model it kept, by ModelStore.model_now, while it keeps it again; -1
## for none.
var kept_model: int = -1
## The name it kept it under.
var kept_name: String = ""
## How many times it kept a model, and kept one again, this run (probes).
var kept_count: int = 0
var kept_again_count: int = 0

var _revision: int = -1
var _still_since_ms: int = 0
var _busy: bool = false


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = EVERY_S
	timer.timeout.connect(look)
	add_child(timer)
	timer.start()


## The window left (another tab or program in front, the browser's tab
## hidden): as good as a pause, so a build is kept by name as the person
## goes, not only once they have sat still.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		look(true)


## One look: the pause timed from the model's last change, and the model
## kept, or kept again, when it has lasted, or at once when [param now_]
## (the window left).
func look(now_: bool = false) -> void:
	if _busy or app == null:
		return
	var store: ModelStore = app.get("_store")
	if store == null or store.world == null:
		return
	var now: int = Time.get_ticks_msec()
	if store.world.revision != _revision and not now_:
		_revision = store.world.revision
		_still_since_ms = now
		return
	if now - _still_since_ms < int(STILL_S * 1000.0) and not now_:
		return
	if not bool(app.call("keep_wanted", now_)):
		return
	var bar: Node = app.get("_bar")
	_busy = true
	# The guide's house in the file the guide's Save wrote (a run after the
	# one that saved it, or a tab brought back): kept again as it is, under
	# its own name, never as a second house beside it.
	if not _keeps(store) and keepable(store) and store.has_own_file():
		adopt(store.model_now(), store.title)
	# Kept again only while it is the model it kept, under the name it gave:
	# one the person saved or named themselves is theirs to save.
	if _keeps(store):
		if store.has_unsaved_work():
			if await bar.call("keep_again"):
				kept_again_count += 1
				_ask_now()
	elif keepable(store):
		var was: String = store.title
		var name: String = free_name() if was == ModelStore.UNTITLED else free_name(was)
		if not name.is_empty() and await bar.call("keep_by_name", name, was):
			kept_model = store.model_now()
			kept_name = name
			kept_count += 1
			app.call("say_kept", name)
			# A tool's result or a dropped model is real work at its first
			# keep: Brickify's 250-part fox was never asked (uxaudit15 #3).
			_ask_now()
	_busy = false


## Whether [param store]'s model is the one it keeps, under the name it gave.
func _keeps(store: ModelStore) -> bool:
	return kept_model >= 0 and store.model_now() == kept_model and store.has_own_file() and store.title == kept_name \
		and not file_gone(store)


## Whether [param store]'s own file was deleted, here or elsewhere, and it
## has not been saved since (ModelStore.lost_file): only the person's Save
## makes it again. The guide's house deleted on another computer was kept
## again at the next pause, its unsaved dot taken for work to keep (cloudrev
## F2).
static func file_gone(store: ModelStore) -> bool:
	return store.lost_elsewhere or (store.has_own_file() and not FileAccess.file_exists(store.own_file()))


## A guest's one ask to keep the model with an account, at this pause, once
## it is real work (KeepAsk.look).
func _ask_now() -> void:
	var ask: Node = app.get("_keep_ask")
	if ask != null:
		ask.call("look", kept_model, kept_name)


## Whether [param store]'s model is one to keep by a name now: one with no
## file of its own and [constant PARTS] parts, whatever it is called (an
## Untitled build as "My build", a tool's result or a dropped model by its own
## name: Brickify's fox and a dropped corner_shop were never kept, so never
## asked, uxaudit15 #3); the guided build's house (FirstBuild.MODEL_NAME,
## which the guide named and nobody saved) with any part of theirs (uxaudit10
## #1: a stranger who left at its Save card had a tab with a dot and nothing
## in Open or Welcome back); and the house in the file the guide's own Save
## wrote (FirstBuild.house_file), kept again from then on: its parts built
## after the Save stayed in the tab alone, the account and Continue had the
## 8-part house and the door's "Nothing here is lost" was false (uxaudit15
## #2). Never a file the person opened or named themselves. Main's
## keep_wanted holds it while the guide builds it.
static func keepable(store: ModelStore) -> bool:
	var own: int = store.world.brick_count() - store.scenery.size()
	if file_gone(store):
		return false
	if store.has_own_file():
		return own > 0 and is_guide_house(store.title) and is_guide_file(store.own_file())
	# A file's own name is kept as it is or not at all: 10283-1.mpd opened again
	# was no "10283-1 2", and Untitled.ldr no "My build" (APP_UX15 F1).
	if store.named_by_file() and (store.title == ModelStore.UNTITLED
			or ModelStore.free_name(store.title) != store.title):
		return false
	if store.title == ModelStore.UNTITLED:
		return own >= PARTS
	if is_guide_house(store.title):
		return own > 0
	# Somebody else's model (a library set, a link's model) carries its credit:
	# only what the person made, or brought, is theirs to keep. A name the
	# person typed is kept as typed, never turned into "Castle 2" under their
	# hands: where a saved model has it, their own Save asks.
	if store.named_unsaved and ModelStore.free_name(store.title) != store.title:
		return false
	# A file the person brought is theirs to keep, credited to the Library's
	# modeller or not (Main._credit_from_disk): 10283-1.mpd from disk is.
	return own >= PARTS and (store.credit.is_empty() or store.named_by_file())


## Whether [param path] is the file the guide's own Save wrote the house to
## (ShellPrefs "first_house", FirstBuild._save_it).
static func is_guide_file(path: String) -> bool:
	var house: String = str(ShellPrefs.value("first_house"))
	return not path.is_empty() and not house.is_empty() and path == house


## Whether [param title] is the name of a guided build's model, the house's or
## the car's (nextbuild), numbered or not: left at any step, it is kept as the
## house is.
static func is_guide_house(title: String) -> bool:
	for name: String in [FirstBuild.MODEL_NAME, FirstBuild.CAR_NAME]:
		var said: String = TranslationServer.translate(name)
		if title == said or title == name or title.begins_with(said + " "):
			return true
	return false


## [param base] ([constant NAME] by default), or the first "My build 2",
## "My build 3"… no saved model has (ModelStore.free_name).
static func free_name(base: String = NAME) -> String:
	return ModelStore.free_name(base)


## The model [param model] (ModelStore.model_now), which the studio itself
## saved under [param name], kept from now on as one it kept by a name: a
## link's copy, saved into the person's models as it opened (Main._maybe_copy,
## loop2). Changed, the copy had an unsaved dot and nothing kept it but a
## Save nobody pressed: a stranger who recoloured a shared car and left came
## back to the copy as it was shared.
func adopt(model: int, name: String) -> void:
	kept_model = model
	kept_name = name
