## Help, Check for updates… and Reinstall Brickworks…: asked, and answered in
## a few words. "You're up to date (0.16.0)", or what is new in the version
## that is out with Update and restart; and Reinstall, this same version
## downloaded again to repair a broken install, said as it goes.
##
## A BwDialog (the design system's question, docs/APP_DESIGN_SYSTEM.md), made
## each time it is asked: its words follow the updater while it is up, and
## its primary starts the download and stays up to show it (Update and
## restart, Reinstall and restart). Put away by its ×, Escape or Later while
## it downloads, nothing restarts. What it only shows ("You're up to date")
## has no answers, only its ×: the engine's dialog said OK there, on a button
## that was its Cancel.
class_name UpdateDialog
extends Node

var updater: Updater

## "check" or "reinstall": what was asked.
var _asking: String = ""
## Whether the reinstall was confirmed and is under way.
var _going: bool = false
## The question while it is up, and its words.
var _dialog: BwDialog = null
var _words: Label = null


func _ready() -> void:
	updater.changed.connect(_show)


## Help, Check for updates….
func check() -> void:
	_asking = "check"
	_going = false
	_open("Check for updates")
	updater.check()
	_show()


## Help, Reinstall Brickworks….
func ask_reinstall() -> void:
	_asking = "reinstall"
	_going = false
	_open("Reinstall Brickworks")
	_show()


## Whether it is up.
func showing() -> bool:
	return _dialog != null


## What it says now ("" when it is not up).
func words() -> String:
	return _words.text if _words != null else ""


## Put it away, as its × does.
func close() -> void:
	if _dialog != null:
		_dialog.close(BwDialog.Result.DISMISSED)


func _open(called: String) -> void:
	if _dialog != null:
		_dialog.title = called
		(_dialog.get_node(^"%Title") as Label).text = called
		return
	var dialog: BwDialog = BwDialog.create(self, called, "", "Update and restart", "Cancel")
	dialog.width = 460.0
	_words = Label.new()
	_words.theme_type_variation = &"DialogBody"
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size.x = 120.0
	dialog.body().add_child(_words)
	# Its primary starts the job and the dialog stays up to show it going,
	# as the engine's dialog_hide_on_ok = false kept it: a press answers
	# nothing here, so the dialog's own close on it is let go.
	dialog.ready.connect(func() -> void:
		var primary: Button = dialog.primary_button()
		for link: Dictionary in primary.pressed.get_connections():
			primary.pressed.disconnect(link["callable"])
		primary.pressed.connect(_confirmed))
	_dialog = dialog
	_ask(dialog)


func _ask(dialog: BwDialog) -> void:
	await dialog.ask()
	if _dialog == dialog:
		_dialog = null
		_words = null


func _confirmed() -> void:
	if _asking == "reinstall":
		_going = true
		await updater.reinstall()
		# Put away while it downloaded: nothing restarts.
		if updater.state == Updater.READY and _dialog != null:
			updater.restart("install")
		return
	if updater.state == Updater.FAILED and not updater.shown_file.is_empty():
		Outside.show_in_folder(updater.shown_file)
		close()
		return
	if not updater.can_install():
		Outside.open_link(Updates.DOWNLOAD)
		close()
		return
	updater.update_and_restart()


## What the updater says now, in the dialog.
func _show() -> void:
	if _dialog == null or not _dialog.is_node_ready():
		if _dialog != null:
			_dialog.ready.connect(_show, CONNECT_ONE_SHOT)
		return
	var ok: Button = _dialog.primary_button()
	var cancel: Button = _dialog.secondary_button()
	var mine: String = BuildInfo.version()
	ok.visible = true
	ok.disabled = false
	cancel.visible = true
	cancel.text = "Cancel"
	if _asking == "reinstall" and not _going:
		_words.text = ("Download Brickworks %s again and put it in place of this copy? "
			+ "This repairs a damaged install. Your models and settings are kept.") % mine
		if not updater.can_install():
			_words.text = str(updater.install.get("why_not", ""))
			ok.visible = false
			cancel.visible = false
		ok.text = "Reinstall and restart"
		_buttons_shown()
		return
	match updater.state:
		Updater.CHECKING, Updater.RESTARTING:
			_words.text = updater.said
			ok.visible = false
		Updater.DOWNLOADING:
			_words.text = updater.said if updater.total <= 0 else "%s %d%%" % [updater.said,
				roundi(100.0 * updater.received / maxf(1.0, updater.total))]
			ok.disabled = true
		Updater.OUT, Updater.READY:
			if _asking == "reinstall":
				_words.text = updater.said
				ok.disabled = true
				_buttons_shown()
				return
			var found: Dictionary = updater.manifest
			var notes: String = Updates.whats_new(found, 600)
			_words.text = "Brickworks %s is out. You have %s." % [str(found["version"]), mine]
			if not notes.is_empty():
				_words.text += "\n\n" + notes
			ok.text = "Update and restart" if updater.can_install() else "Download"
			if updater.install.has("moves_to"):
				ok.text = "Move to Applications and update"
			cancel.text = "Later"
		_:
			_words.text = updater.said
			# The .deb apt could not install, offered for the system's own
			# software installer. Otherwise it only says how things are, and
			# closes by its ×.
			ok.visible = updater.state == Updater.FAILED and not updater.shown_file.is_empty()
			ok.text = "Show the file"
			cancel.visible = ok.visible
	_buttons_shown()


## The row of answers only while it holds one.
func _buttons_shown() -> void:
	var row: Control = _dialog.get_node(^"%Buttons") as Control
	row.visible = _dialog.primary_button().visible or _dialog.secondary_button().visible


func controls_by_name() -> Dictionary:
	if _dialog == null:
		return {}
	return {"update_dialog_ok": _dialog.primary_button(), "update_dialog_cancel": _dialog.secondary_button()}
