## "Brickworks has been updated", with Reload: shown above the model once
## a newer build is live than the one this tab runs (NewerBuild).
##
## People keep a tab open for hours, and after a deploy it went on running
## the old build until they happened to reload it. Nothing else is in the
## way: the tab goes on working, and saves nothing outside its own session
## until it reloads (src/boot/shell.html). Reload writes the model on the
## baseplate first and waits until the browser has stored it, so the page
## that comes back opens it as it was left, under its name.
class_name UpdateOffer
extends PanelContainer

var store: ModelStore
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

var _words: Label
var _reload: Button
var _reloading: bool = false
## Past the wait with the model not stored: the next press reloads.
var _anyway: bool = false
## Past the wait, the model's file it waited on, watched from then on: the
## words and the button say whether it is stored now, both ways. Set once,
## they said "Not in this browser's storage yet" for good after the write
## landed, and a press long after reloaded at once, losing the edits of
## its last moments (pfrev2 L1).
var _watched: String = ""
var _since_look: float = 0.0


func _ready() -> void:
	# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
	set_meta(&"notice_title", "Update")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.12, 0.14, 0.18, 0.96)
	backing.border_color = Color(0.56, 0.74, 1.0, 0.55)
	backing.set_border_width_all(1)
	backing.set_corner_radius_all(8)
	backing.content_margin_left = 14
	backing.content_margin_right = 10
	backing.content_margin_top = 6
	backing.content_margin_bottom = 6
	add_theme_stylebox_override("panel", backing)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	_words = Label.new()
	_words.text = "Brickworks has been updated"
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.add_theme_font_size_override("font_size", 13)
	_words.add_theme_color_override("font_color", Color(0.9, 0.92, 0.96))
	row.add_child(_words)
	_reload = ReloadOffer.button("Reload", true)
	_reload.tooltip_text = "Load the new version. The model in this tab comes back as it is."
	_reload.pressed.connect(reload)
	row.add_child(_reload)


## Say that [param commit] is live.
func offer(commit: String) -> void:
	if visible or commit.is_empty():
		return
	tooltip_text = "Version %s is live; this tab runs the one before it" % commit
	visible = true


func showing() -> bool:
	return visible


## Store the model on the baseplate, then reload: what is on screen, changed
## or not. One a link opened (?model=) and not touched since had never been
## written, so the reloaded tab opened its session's model before it.
func reload() -> void:
	if _reloading:
		return
	_reloading = true
	_reload.disabled = true
	if store != null and not _anyway:
		store.touch()
	var path: String = store.write_now() if store != null else ""
	if not _anyway and not path.is_empty() and not stored_now.call(path):
		_words.text = "Keeping this tab's model first…"
		var waited: float = 0.0
		while not stored_now.call(path) and waited < wait_s:
			await get_tree().create_timer(0.25).timeout
			waited += 0.25
		if not stored_now.call(path):
			_watched = path
			_say_stored(false)
			_reload.disabled = false
			_reloading = false
			return
	_words.text = "Reloading…"
	await get_tree().process_frame
	reload_page.call()


func _process(delta: float) -> void:
	if _watched.is_empty() or _reloading:
		return
	_since_look += delta
	if _since_look < 0.25:
		return
	_since_look = 0.0
	_say_stored(bool(stored_now.call(_watched)))


## The strip as the model's file is now: the offer and Reload once stored,
## which waits for the store again; else what is true, and Reload anyway.
func _say_stored(stored: bool) -> void:
	_anyway = not stored
	if stored:
		_words.text = "Brickworks has been updated"
		_words.tooltip_text = ""
		_reload.text = "Reload"
	else:
		_words.text = "Not in this browser's storage yet"
		_words.tooltip_text = ("This tab's latest changes are not in this browser's storage yet"
			+ " (it may be full): reloading now would lose them.")
		_reload.text = "Reload anyway"


func controls_by_name() -> Dictionary:
	return {"update_reload": _reload} if visible else {}
