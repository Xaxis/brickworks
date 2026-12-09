## While a sub-assembly is being edited: where you are, as a path at the head
## of the model view, "Orrery › Gear trains", each level above a way back to
## it, then Done (uxaudit6 item 5: inside a sub-model only the status line's
## 12 px "Editing Gear trains — Esc when done" said so, and Esc was the only
## way out). A bar of its own above the model, in the column with it, never
## over it: it sat over the model's top middle once, where a click on a part
## landed on it. On a phone and in Simple it is a line of the notices' strip
## (Main._notices); under the studio's frame that strip is the bell's, so
## Main puts it at the head of the model's column (Main._build_ui).
class_name AssemblyBanner
extends PanelContainer

var assemblies: Assemblies
## The model's name, the path's first step (ModelBar.model_name).
var model_name: Callable = func() -> String: return tr("Model")

var _path: HBoxContainer
var _copies: Label
var _done: Button


func _ready() -> void:
	# Its folded line's words in Simple on a phone (SimpleLayer.NOTICE_TITLE).
	set_meta(&"notice_title", "Sub-assembly")
	mouse_filter = Control.MOUSE_FILTER_STOP
	# The status line's face, its one line at the top: a bar of the frame,
	# not a notice's blue box. Its own theme, so it turns light with the
	# frame (BwTheme.redress): the model's column has none, and the bar
	# stayed dark in the light theme.
	theme = BwTheme.theme()
	theme_type_variation = &"StatusBar"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	_path = HBoxContainer.new()
	_path.name = "AssemblyPath"
	_path.add_theme_constant_override("separation", 6)
	_path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_path.clip_contents = true
	row.add_child(_path)
	_copies = Label.new()
	_copies.theme_type_variation = &"StatusText"
	_copies.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_copies.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(_copies)
	_done = Button.new()
	_done.name = "AssemblyDone"
	_done.theme_type_variation = &"SecondaryButton"
	_done.text = "Done"
	_done.tooltip_text = "Stop editing inside it   Esc"
	_done.focus_mode = Control.FOCUS_ACCESSIBILITY
	_done.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_done.pressed.connect(func() -> void: assemblies.leave())
	row.add_child(_done)
	assemblies.entered_changed.connect(_show)
	assemblies.changed.connect(func() -> void: _show(assemblies.entered))
	_show(assemblies.entered)


## The path to [param path] from the model: a quiet button for each level
## above it, which goes back to it, "›" between, the level being edited
## last in words; how many copies follow its changes; Done.
func _show(path: String) -> void:
	visible = not path.is_empty()
	if not visible or _path == null:
		return
	for child: Node in _path.get_children():
		_path.remove_child(child)
		child.queue_free()
	var top: String = str(model_name.call()).strip_edges()
	_step(top if not top.is_empty() else tr("Model"), "", false)
	var at: String = ""
	for segment: String in Assemblies.segments(path):
		at = Assemblies.join(at, segment)
		_divider()
		_step(Assemblies.label(at), at, at == path)
	var copies: int = assemblies.copies_of(path).size()
	# Whole lines, each with an entry in every language (langsweep).
	_copies.text = "" if copies == 0 else ("its copy follows" if copies == 1 else "%d copies follow" % copies)
	_copies.visible = copies > 0
	tooltip_text = ("What you put down goes into it, and a click takes one part of it. "
		+ "Every other copy is changed with it, mirrored where it is mirrored. "
		+ "Esc or Done when finished.")


## One level of the path: the one being edited in words, any other a button
## back to it ([param to]: "" the model itself).
func _step(words: String, to: String, here: bool) -> void:
	if here:
		var label := Label.new()
		label.name = "AssemblyHere"
		label.theme_type_variation = &"PanelTitle"
		label.text = words
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		label.tooltip_text = tr("Editing %s") % words
		_path.add_child(label)
		_cap(label, words)
		return
	var back := Button.new()
	back.name = "AssemblyBack" if to.is_empty() else "AssemblyUp"
	back.theme_type_variation = &"QuietButton"
	back.text = words
	back.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	back.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	back.clip_text = true
	back.focus_mode = Control.FOCUS_ACCESSIBILITY
	back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back.tooltip_text = tr("Back to %s") % words
	back.pressed.connect(func() -> void: assemblies.leave_to(to))
	_path.add_child(back)
	_cap(back, words)


## A level as wide as its words, up to [constant STEP_MOST]: a long model's
## name ends in "…" rather than pushing Done off a phone. Clipped with no
## width of their own, the levels were drawn nothing wide.
const STEP_MOST := 240.0


func _cap(step: Control, words: String) -> void:
	var font: Font = step.get_theme_font(&"font")
	if font == null:
		return
	var face: StyleBox = step.get_theme_stylebox(&"normal") if step is Button else null
	var pad: float = face.get_minimum_size().x if face != null else 0.0
	var wide: float = ceilf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1,
		step.get_theme_font_size(&"font_size")).x + pad)
	step.custom_minimum_size.x = minf(wide, STEP_MOST)


func _divider() -> void:
	var mark := Label.new()
	mark.theme_type_variation = &"StatusText"
	mark.text = "›"
	mark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path.add_child(mark)


## The path's levels in words, the model first: what a check reads.
func path_words() -> PackedStringArray:
	var out := PackedStringArray()
	if _path == null:
		return out
	for child: Node in _path.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is Button:
			out.append((child as Button).text)
		elif child is Label and (child as Label).text != "›":
			out.append((child as Label).text)
	return out


func controls_by_name() -> Dictionary:
	if not visible:
		return {}
	# Done, the model's step and the level just above the one being edited.
	var out: Dictionary = {"assembly_done": _done}
	for child: Node in _path.get_children():
		if child is Button and not child.is_queued_for_deletion():
			out["assembly_back" if child.name == &"AssemblyBack" else "assembly_up"] = child
	return out
