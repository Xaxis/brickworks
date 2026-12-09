## Along the top of the model while a sub-assembly is being edited: which
## one, that what is put down goes into it and that its copies follow, and
## the way out. In the strip above the model (Main's notices), not over
## it: it sat over the model's top middle, where a click on a part landed
## on the banner.
class_name AssemblyBanner
extends PanelContainer

var assemblies: Assemblies

var _words: Label
var _done: Button


func _ready() -> void:
	# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
	set_meta(&"notice_title", "Sub-assembly")
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A line of the strip in the theme's Notice role, light or dark as the
	# app is, its Done the system's (themefaces): it drew a blue face of
	# its own, dark in light, and Done was the engine's grey.
	theme = BwTheme.theme()
	theme_type_variation = &"Notice"
	# The strip's width, as every line of it (Main): its words then Done at
	# the right, the words wrapping at a word where they and Done do not fit
	# side by side (NoticeRows). Done is never pushed off and no word is cut:
	# at 150% on a phone the banner was 264 units in a window of 232
	# (wingreview3 F5), and the strip's width is the window's at most.
	size_flags_horizontal = Control.SIZE_FILL
	var row := NoticeRows.new()
	add_child(row)
	_words = Label.new()
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(_words)
	_done = Look.strip_button("Done", false)
	_done.tooltip_text = "Stop editing inside it   Esc"
	_done.pressed.connect(func() -> void: assemblies.leave())
	row.add_child(_done)
	assemblies.entered_changed.connect(_show)
	assemblies.changed.connect(func() -> void: _show(assemblies.entered))
	_show(assemblies.entered)


func _show(path: String) -> void:
	visible = not path.is_empty()
	if not visible:
		return
	var copies: int = assemblies.copies_of(path).size()
	# Whole lines, each with an entry in every language: "follow%s" with an
	# "s" put after it had none, and German read the banner in English
	# (langsweep). The parts " · " joins are found one by one (Language).
	var editing: String = "Editing %s" % Assemblies.label(path)
	_words.text = editing if copies == 0 else "%s  ·  %s" % [editing,
		"its copy follows" if copies == 1 else "%d copies follow" % copies]
	_words.tooltip_text = ("What you put down goes into it, and a click takes one part of it. "
		+ "Every other copy is changed with it, mirrored where it is mirrored. "
		+ "Esc or Done when finished.")


func controls_by_name() -> Dictionary:
	return {"assembly_done": _done} if visible else {}
