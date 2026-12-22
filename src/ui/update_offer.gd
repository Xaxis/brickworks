## "Brickworks has been updated", with Reload: asked once a newer build is
## live than the one this tab runs (NewerBuild).
##
## People keep a tab open for hours, and after a deploy it went on running
## the old build until they happened to reload it. Nothing else is in the
## way: the tab goes on working, and saves nothing outside its own session
## until it reloads (src/boot/shell.html). Reload writes the model on the
## baseplate first and waits until the browser has stored it, so the page
## that comes back opens it as it was left, under its name.
##
## Said, not asked: nobody needs to answer it, so it is a toast with Reload,
## and the bell's line keeps Reload for as long as the visit lasts
## (docs/APP_DESIGN_SYSTEM.md, Unasked). It was a question (BwDialog) raised
## whenever the site's answer came, and its dim took the press the person
## was making then; before that a strip over the model in a blue of its own.
## Once Reload is pressed, the wait is a question (BwDialog; a BwSheet on a
## phone) that follows it as it goes ("Keeping this tab's model first…",
## "Not in this browser's storage yet" with Reload anyway).
class_name UpdateOffer
extends Node

var store: ModelStore
## The window's documents (Main's): Reload writes every tab's model and waits
## for each, not only the one shown (editrev5 F2). A probe's offer may give
## none: then [member store]'s alone.
var documents: DocumentManager
## Takes the page away and brings the newer build: a probe replaces it.
## To the app's own address, keeping only a shared model being looked at
## (?view=): what opened a model once (?model=, ?copy=) opened it again in
## place of the one kept, which the first browser run of this caught.
var reload_page: Callable = func() -> void:
	JavaScriptBridge.eval("(function () { var at = new URL(location.href);"
		+ " var view = at.searchParams.get('view');"
		+ " at.search = view ? '?view=' + encodeURIComponent(view) : '';"
		+ " location.replace(at.href); })()", true)
## How long Reload waits for the model to be stored. Past it, with the model
## still not in the browser's storage (full, or slow), it says so and the
## reload is the person's to ask again ("Reload anyway"): it went ahead, and
## the tab came back without the latest changes, as Safari asks nothing
## before a page with a write still on its way is reloaded (phonefeel2, the
## sibling of pfrev F2).
var wait_s: float = 120.0
## Whether a file written has reached the browser's storage: a probe stands
## in for it.
var stored_now: Callable = func(path: String) -> bool: return ModelStore.stored(path)

## What the question says now (its title), in English: the words a check reads.
var _words: String = "Brickworks has been updated"
## Its primary's words, and whether it can be pressed.
var _reload_words: String = "Reload"
var _reload_off: bool = false
var _reloading: bool = false
## Past the wait with the model not stored: the next press reloads.
var _anyway: bool = false
## Past the wait, the models' files it waited on, watched from then on: the
## words and the button say whether they are stored now, both ways. Set once,
## a store landing later still said "Not in this browser's storage yet"
## with Reload anyway (pfrev2 L1).
var _watched: PackedStringArray = PackedStringArray()
var _since_look: float = 0.0
## Offered this visit; and Not now chosen, which asks no more this visit.
var _offered: bool = false
var _put_off: bool = false
var _dialog: BwDialog


func offer(commit: String) -> void:
	if _offered or _put_off or commit.is_empty():
		return
	_offered = true
	# In the bell's list (Notices), Reload its one action, for the visit; and
	# said once as a toast with Reload, never a question over the window.
	Notices.post("update", tr(_words), tr(_reload_words), reload, "", "download")
	_toast = BwToast.say(self, tr(_words), tr(_reload_words), reload)


## The toast that said it, while it shows.
var _toast: BwToast
## This tab's build is gone from the site (NewerBuild.gone): said, once.
var _gone: bool = false


## This tab's build is gone from the site, [param file] having found it
## (NewerBuild.gone): what the person just asked for is only in the new
## version and cannot come. Said plainly, as the question with Reload,
## which keeps every tab's model first; not asked again this visit once
## answered Not now, and the bell's line keeps Reload. A release carries
## the last few live builds (tools/web/keep_builds.py), so only a tab
## older than those meets it (oldtabs, 2026-12-22).
func gone(file: String) -> void:
	if _gone or _reloading or file.is_empty():
		return
	_gone = true
	_offered = true
	_put_off = false
	if is_instance_valid(_toast):
		_toast.go()
	Notices.post("update", tr(_words), tr(_reload_words), reload, "", "download")
	print("this tab's build is gone from the site (%s): reload offered" % file)
	_raise()


## Whether this tab's build was found gone (the question says why).
func found_gone() -> bool:
	return _gone


## Asked, or put off for this visit: either way not asked again.
func showing() -> bool:
	return _offered or _put_off


## What the question says now.
func words() -> String:
	return _words


## The question up, following the state; raised once no other is up.
func _raise() -> void:
	if _dialog != null:
		_show()
		return
	while is_inside_tree() and BwDialog.newest() != null and _dialog == null:
		await get_tree().process_frame
	if not is_inside_tree() or _dialog != null or not (_offered or _reloading or not _watched.is_empty()):
		return
	_dialog = BwDialog.create(self, tr(_words), _detail(), tr(_reload_words), tr("Not now"))
	# Pressed Reload, the wait follows that press; raised again once the wait
	# ran out (up to wait_s later), it is unasked (BwDialog.unasked).
	_dialog.unasked = not _reloading
	_show()
	var answer: BwDialog.Result = await _dialog.ask()
	_dialog = null
	if answer == BwDialog.Result.PRIMARY:
		reload()
	elif not _reloading:
		# Not now: this tab keeps its build for this visit.
		_put_off = true


## The question's words under its title, as the state says.
func _detail() -> String:
	if _anyway:
		return tr("This tab's latest changes are not in this browser's storage yet (it may be full): reloading now would lose them.")
	if _gone:
		return tr("This tab still runs the version from before, and what you asked for is only in the new one. Reload to go on: the models in your tabs come back as they are.")
	return tr("Load the new version. The model in this tab comes back as it is.")


func _show() -> void:
	if _dialog == null:
		return
	_dialog.reword(tr(_words), _detail())
	var button: Button = _dialog.primary_button()
	button.text = tr(_reload_words)
	button.disabled = _reload_off
	# What cannot be taken back: reloading over changes not stored.
	button.theme_type_variation = &"DangerButton" if _anyway else &"PrimaryButton"


func reload() -> void:
	if _reloading:
		return
	_reloading = true
	_reload_off = true
	if store != null and not _anyway:
		store.touch()
	var paths: PackedStringArray = _write_all()
	if not _anyway and not _stored(paths):
		_words = "Keeping this tab's model first…"
		_raise()
		var waited: float = 0.0
		while not _stored(paths) and waited < wait_s:
			await get_tree().create_timer(0.25).timeout
			waited += 0.25
		if not _stored(paths):
			_watched = paths
			_say_stored(false)
			_reload_off = false
			_reloading = false
			# Asked again even if put away meanwhile: the reload did not happen.
			_raise()
			return
	_words = "Reloading…"
	_show()
	await get_tree().process_frame
	reload_page.call()
	# The page is going: nothing more to ask here.
	_close()


func _process(delta: float) -> void:
	if _watched.is_empty() or _reloading:
		return
	_since_look += delta
	if _since_look < 0.25:
		return
	_since_look = 0.0
	_say_stored(_stored(_watched))


## Every tab's model written now, the files that hold them ([member
## documents]; else [member store]'s alone).
func _write_all() -> PackedStringArray:
	if documents != null:
		return documents.write_all()
	var path: String = store.write_now() if store != null else ""
	return PackedStringArray([path]) if not path.is_empty() else PackedStringArray()


## Whether each of [param paths] is in the browser's storage ([member stored_now]).
func _stored(paths: PackedStringArray) -> bool:
	for path: String in paths:
		if not bool(stored_now.call(path)):
			return false
	return true


func _say_stored(stored: bool) -> void:
	_anyway = not stored
	if stored:
		_words = "Brickworks has been updated"
		_reload_words = "Reload"
	else:
		_words = "Not in this browser's storage yet"
		_reload_words = "Reload anyway"
	_show()


func _close() -> void:
	if _dialog != null:
		var up: BwDialog = _dialog
		_dialog = null
		up.close(BwDialog.Result.DISMISSED)


func _exit_tree() -> void:
	_close()


func controls_by_name() -> Dictionary:
	if _dialog != null:
		return {"update_reload": _dialog.primary_button()}
	if is_instance_valid(_toast) and _toast.staying():
		return {"update_reload": _toast.act_button()}
	return {}
