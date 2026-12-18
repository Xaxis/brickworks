## The one warning that this browser may clear the person's models, with
## the ways to keep a copy: shown above the model once, where the browser
## would not agree to keep them or is Safari (StorageKeep), and never again
## on this device once it has been seen.
##
## On the web a person's models are in the browser and nowhere else; the
## account keeps none, and this says so rather than offering one. What it
## offers is what there is: every saved model downloaded in one zip of
## LDraw files, and the model on the baseplate as a BrickLink Studio file.
class_name StorageOffer
extends PanelContainer

## Every saved model, downloaded (Exports.all_models).
var download_all: Callable = func() -> void: pass
## The model on the baseplate as a Studio file (Exports.studio_io).
var download_io: Callable = func() -> void: pass

var _words: Label
var _all: Button
var _io: Button
var _close: Button


func _ready() -> void:
	# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
	set_meta(&"notice_title", "Keep a copy")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A line of the strip in the theme's Notice role, light or dark as the
	# app is (themefaces): it drew an amber face of its own, dark in light.
	theme = BwTheme.theme()
	theme_type_variation = &"Notice"

	# The strip's width, as every line of it (Main), its words then its row
	# of buttons at the right (NoticeRows).
	size_flags_horizontal = Control.SIZE_FILL
	var row := NoticeRows.new()
	add_child(row)
	_words = Label.new()
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_words)
	_all = Look.strip_button("Download my models", true)
	_all.tooltip_text = "Every model you have saved here, as LDraw files in one .zip"
	_all.pressed.connect(func() -> void:
		_gone_from_bell()
		download_all.call())
	row.add_child(_all)
	_io = Look.strip_button("This one for Studio", false)
	_io.tooltip_text = "The model on the baseplate as a BrickLink Studio .io file"
	_io.pressed.connect(func() -> void:
		_gone_from_bell()
		download_io.call())
	row.add_child(_io)
	_close = Look.strip_button("Got it", false)
	_close.tooltip_text = "Not shown again on this device"
	_close.pressed.connect(func() -> void: visible = false)
	row.add_child(_close)


## Warn, if there is reason to and it has not been shown on this device.
## [param has_models]: the person has saved models, so there is something
## the browser could clear. True when it showed.
func offer_if_due(has_models: bool) -> bool:
	if visible or not has_models or bool(ShellPrefs.value("storage_warned")):
		return false
	var said: String = StorageKeep.warning()
	if said.is_empty():
		return false
	_words.text = said
	visible = true
	ShellPrefs.put("storage_warned", true)
	return true


func showing() -> bool:
	return visible


func words() -> String:
	return _words.text if visible else ""


func controls_by_name() -> Dictionary:
	return {"storage_download_all": _all, "storage_download_io": _io,
		"storage_got_it": _close} if visible else {}


## Both downloads as choices of its line in the bell's list (Main
## ._notes_to_bell), which kept only the first: "This one for Studio" was
## nowhere under the studio's frame. Got it is the line's own going.
func bell_acts() -> Array[Button]:
	return [_all, _io]


## A download pressed from the bell's line (the strip is not drawn: the
## studio's frame keeps it down) is that line's going, as Got it is the
## strip's: left showing (rel-m499's build), the warning was still said
## after its download, and the next note shown or hidden posted its line
## again (Main._show_notices).
func _gone_from_bell() -> void:
	if not is_visible_in_tree():
		visible = false
