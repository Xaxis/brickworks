## "Brickworks 0.17.0 is ready", above the model, with What's new, Update
## and restart, and Later: the desktop app's word that a newer version is
## out (Updater), in the look of the web app's "Brickworks has been
## updated" (UpdateOffer).
##
## Quiet: nothing moves and nothing is asked until a person presses. In
## Settings, Updates, Automatic the version is already downloaded by the
## time this shows, and goes in as the app quits if Later is pressed; in
## Ask first it is downloaded on the press. Where this copy cannot update
## itself (installed where it may not write), the press opens the download
## page instead; on a Mac run from Downloads, it moves the app to
## Applications as it updates it. A copy installed from the .deb is updated
## by apt, which asks for the password; where it could not be, the press
## shows the checked .deb instead.
class_name UpdateNotice
extends PanelContainer

## The release notes' first letters on the bell's line: a few lines beside
## its button; Help, Check for updates… says more.
const NOTES_IN_LIST := 140

var updater: Updater

var _words: Label
var _new: LinkButton
var _go: Button
var _later: Button
var _notes: Label
## The version Later was pressed for: not shown again this run.
var _put_off: String = ""
## Whether Update and restart was pressed here: its download is shown.
var _going: bool = false


func _ready() -> void:
	# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
	set_meta(&"notice_title", "Update")
	# Its own line of the bell's list (_show), never copied there by Main.
	set_meta(&"tells_the_bell", true)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A line of the strip in the theme's Notice role, light or dark as the
	# app is (themefaces): it drew a dark blue face of its own, dark in light.
	theme = BwTheme.theme()
	theme_type_variation = &"Notice"

	# The strip's width, as every line of it (Main): its words then its row
	# (NoticeRows), and under them the release's notes once What's new is
	# pressed. Its one link is What's new: Release notes beside it opened the
	# same notes as a page, and the hidden notes' row stood as an empty block.
	size_flags_horizontal = Control.SIZE_FILL
	var column := VBoxContainer.new()
	column.theme_type_variation = &"PopoverColumn"
	add_child(column)
	var row := NoticeRows.new()
	column.add_child(row)
	_words = Label.new()
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_words)
	_new = Look.link("What's new", 13)
	_new.tooltip_text = "What this version changes, from its release notes"
	_new.pressed.connect(func() -> void: _notes.visible = not _notes.visible and not _notes.text.is_empty())
	row.add_child(_new)
	_go = Look.strip_button("Update and restart", true)
	_go.pressed.connect(_pressed)
	row.add_child(_go)
	_later = Look.strip_button("Later", false)
	_later.tooltip_text = "Not now. In Automatic, it goes in as Brickworks quits."
	_later.pressed.connect(later)
	row.add_child(_later)

	# The release's words quieter than the line's: the status words' ink.
	_notes = Label.new()
	_notes.theme_type_variation = &"StatusText"
	_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notes.visible = false
	# The release's own words, as they were written.
	_notes.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	column.add_child(_notes)
	if updater != null:
		updater.changed.connect(_show)
		_show()


## What the updater found, shown or put away.
func _show() -> void:
	var found: Dictionary = updater.manifest
	var version: String = str(found.get("version", ""))
	var shown: bool = not version.is_empty() and version != _put_off and not updater.reinstalling \
		and updater.state in [Updater.OUT, Updater.DOWNLOADING, Updater.READY, Updater.FAILED] \
		and Updates.compare(version, BuildInfo.version()) > 0
	# Ask first says a version is out; Automatic downloads it unseen and says
	# it once it is ready; Off only once asked (Help).
	if updater.state in [Updater.OUT, Updater.DOWNLOADING] and Updater.mode() == "auto" \
			and updater.can_install() and not _going:
		shown = false
	if not shown:
		visible = false
		return
	_notes.text = Updates.whats_new(found)
	_new.visible = not _notes.text.is_empty()
	_go.disabled = false
	match updater.state:
		Updater.DOWNLOADING:
			_words.text = updater.said if updater.total <= 0 else "%s %d%%" % [
				updater.said, roundi(100.0 * updater.received / maxf(1.0, updater.total))]
			_go.disabled = true
		Updater.READY:
			_words.text = "Brickworks %s is ready" % version
		Updater.FAILED:
			_words.text = updater.said
		_:
			_words.text = "Brickworks %s is out" % version
	if updater.state == Updater.FAILED and not updater.shown_file.is_empty():
		_go.text = "Show the file"
		_go.tooltip_text = "The new .deb, checked, in its folder: install it with your software installer, or with sudo apt install"
	elif not updater.can_install():
		_go.text = "Download"
		_go.tooltip_text = str(updater.install.get("why_not", ""))
	elif updater.install.has("moves_to"):
		_go.text = "Move to Applications and update"
		_go.tooltip_text = "Brickworks is running from Downloads or a disk image, where it can't update itself: it goes to %s" % str(updater.install["moves_to"]).get_base_dir()
	elif str(updater.install.get("kind", "")) == "deb":
		_go.text = "Update and restart"
		_go.tooltip_text = "Install Brickworks %s with apt, which asks for your password, then restart into it. The model on the baseplate comes back as it is." % version
	else:
		_go.text = "Update and restart"
		_go.tooltip_text = "Restart into Brickworks %s now. The model on the baseplate comes back as it is." % version
	visible = true
	# In the bell's list too (Notices), reworded as the download goes. Under
	# the studio's frame the list is all a person sees of it (the strip over
	# the model stays down, studio2), so what the version changes goes with
	# it, in the muted ink under the words: the strip's What's new never
	# showed there, and Update and restart was asked blind (reds5).
	Notices.post("update", _words.text, "" if _go.disabled else _go.text, _pressed,
		Updates.whats_new(found, NOTES_IN_LIST), "download", false, true)


func _pressed() -> void:
	if updater.state == Updater.FAILED and not updater.shown_file.is_empty():
		Outside.show_in_folder(updater.shown_file)
		return
	if not updater.can_install():
		Outside.open_link(Updates.DOWNLOAD)
		return
	_going = true
	await updater.update_and_restart()
	_going = false


## Later: put away until the app starts again.
func later() -> void:
	_put_off = str(updater.manifest.get("version", ""))
	visible = false


func showing() -> bool:
	return visible


func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	return {"update_restart": _go, "update_later": _later, "update_whats_new": _new}
